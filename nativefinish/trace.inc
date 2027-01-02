#include <share.h>
#include <atomic>
#include <cstdarg>
#include <cstring>
#include <cstddef>
// Set once before installing hooks. Skip sampling as well as formatting in key mode.
static bool detailed=false;
#include "combat_log.inc"
static LARGE_INTEGER freq,startQ;
static SRWLOCK qlock=SRWLOCK_INIT;
static char lines[4096][224],pending[4096][224];
static unsigned count=0,lost=0;
static void record(const char *fmt,...){
 if(!logging.load(std::memory_order_relaxed))return;
 LARGE_INTEGER t;QueryPerformanceCounter(&t);
 long long us=(t.QuadPart-startQ.QuadPart)*1000000LL/freq.QuadPart;
 AcquireSRWLockExclusive(&qlock);
 if(count<4096){
  char* line=lines[count++];
  int n=sprintf_s(line,224,"%lld,%lu,",us,GetCurrentThreadId());
  va_list args;va_start(args,fmt);_vsnprintf_s(line+n,224-n,_TRUNCATE,fmt,args);va_end(args);
 }else lost++;
 ReleaseSRWLockExclusive(&qlock);
}
static void drain(){
 AcquireSRWLockExclusive(&qlock);
 unsigned n=count,drop=lost;count=lost=0;
 memcpy(pending,lines,n*sizeof(lines[0]));
 ReleaseSRWLockExclusive(&qlock);
 if(!logfile || (!n&&!drop))return;
 // Rotate between batches, outside the combat lock. Count actual bytes in binary mode.
 char loss[48]={};
 if(drop)sprintf_s(loss,"# lost=%u\r\n",drop);
 size_t bytes=strlen(loss);
 for(unsigned i=0;i<n;i++)bytes+=strlen(pending[i])+2;
 static_assert(sizeof(pending)+4096+sizeof(loss)+sizeof(sessionHeader)<logLimit);
 if(logBytes+bytes>logLimit && !rotateCombatLog())return;
 for(unsigned i=0;i<n;i++)fprintf(logfile,"%s\r\n",pending[i]);
 if(drop)fputs(loss,logfile);
 if(fflush(logfile) || ferror(logfile))closeCombatLog();
 else logBytes+=bytes;
}
#include "chain.inc"
#include "pending.inc"
using Ptr=uintptr_t;
template<class T> static T at(Ptr a){return *(const T*)a;}
#include "retreat.inc"
static std::atomic<Ptr> emmaData{0},activeTable{0};
static std::atomic<int> previousHP{-1};
static thread_local int currentActor=0,currentAnim=-1;
static thread_local bool saw8=false,openingFrame=false;
#include "opening.inc"
static Ptr lookup(Ptr table,int id){
 int l=0,r=at<int>(table+0x68)-1;
 Ptr rows=at<Ptr>(table+0x70);
 if(!rows||r<0||r>100000)return 0;
 while(l<=r){
  int m=(l+r)/2;Ptr p=rows+m*0x48;
  int key=at<int>(p+0x30);
  if(key==id)return at<Ptr>(p+8);
  if(key<id)l=m+1;else r=m-1;
 }
 return 0;
}
static bool fingerprint(Ptr table){
 Ptr a=lookup(table,3061),b=lookup(table,3040),c=lookup(table,3080);
 if(!a||!b||!c||!lookup(table,5202)||!lookup(table,5203))return false;
 int na=at<int>(a+32),nb=at<int>(b+32),nc=at<int>(c+32);
 if(na==77&&nb==29&&nc==72)return true;
 return at<int>(table+0x68)==186 && lookup(table,3102)&&lookup(table,8500);
}
static int identify(Ptr chr,int id,Ptr &data,int &hp,int &maxhp){
 __try{
  if(!chr)return 0;
  Ptr w=at<Ptr>(base+0x3D7A1E0);
  if(w && chr==at<Ptr>(w+0x88))return 1;
  Ptr bag=at<Ptr>(chr+0x1ff8);
  if(!bag)return 0;
  Ptr ta=at<Ptr>(bag+0x10);
  if(!ta)return 0;
  Ptr table=at<Ptr>(ta+0x10);
  if(!table)return 0;
  data=at<Ptr>(bag+0x18);
  if(!data)return 0;
  if(table!=activeTable.load()||data!=emmaData.load()){
   if(!fingerprint(table))return 0;
   AcquireSRWLockExclusive(&chainLock);if(!opener.pending)opener={};chain={};recovery={};postureBlocked=true;standoff={};pendingBreath={};ReleaseSRWLockExclusive(&chainLock);
   wolfStrike=breathUntil=sheathUntil=0;activeTable=table;emmaData=data;previousHP=-1;
   record("EMMA,table=%d;events3061=%d",at<int>(table+0x68),at<int>(lookup(table,3061)+32));
  }
  hp=at<int>(data+0x130);maxhp=at<int>(data+0x134);
  return 2;
 }__except(EXCEPTION_EXECUTE_HANDLER){return 0;}
}
#include "settlement.inc"
static void health(int hp,int maxhp,const char* src){
 int old=previousHP.exchange(hp);
 if(old!=hp)record("HP,source=%s;old=%d;new=%d;max=%d",src,old,hp,maxhp);
}
using SetHP=void(*)(Ptr,int);
static SetHP set0;
static std::atomic<bool> healReady{false};
static void applyPulse(Ptr data,VitalDelta amount){
 if((!amount.hp && !amount.sp)||!healReady.load()||data!=emmaData.load())return;
 __try{
  int hp=at<int>(data+0x130),cap=at<int>(data+0x134);
  if(hp<=0 || hp>cap)return;
  // The 20160 cost cannot kill Emma. Normal damage bypasses applyPulse.
  int nextHp=hp+std::clamp(amount.hp,1-hp,cap-hp);
  if(nextHp!=hp)set0(data,nextHp);
  int sp=at<int>(data+0x148),maxSp=at<int>(data+0x14c);
  if(sp>=0 && sp<=maxSp){
   int next=sp+std::clamp(amount.sp,-sp,maxSp-sp);
   if(next!=sp)*(int*)(data+0x148)=next;
   if(next>sp && (detailed || !isSheath(currentAnim)))record("SP_HEAL,old=%d;new=%d;max=%d",sp,next,maxSp);
   if(amount.hp<0 || amount.sp<0)
    record("REVIVE_COST,id=20160;hp=%d;newHp=%d;sp=%d;newSp=%d",hp,at<int>(data+0x130),sp,next);
  }
 }__except(EXCEPTION_EXECUTE_HANDLER){}
}
using Tick=void(*)(int,float,float,float,Ptr);
static Tick tick0;
static std::atomic<bool> tickSeen{false};
static std::atomic<ULONGLONG> wolfWindup{};
static void sampleMotion(Sheath& h){
 __try{
  Ptr w=at<Ptr>(base+0x3D7A1E0);
  Ptr p=w?physicsOf(at<Ptr>(w+0x88)):0;
  if(p)h.motion(at<float>(p+0x80),at<float>(p+0x88));
 }__except(EXCEPTION_EXECUTE_HANDLER){}
}
static void tick(int id,float a,float b,float duration,Ptr chr){
 if(detailed && !tickSeen.exchange(true))record("TICK_FIRST,id=%d",id);
 Ptr data=0;int hp=-1,maximum=-1;
 int who=identify(chr,id,data,hp,maximum);
 int parent=currentActor,oldAnim=currentAnim;bool old8=saw8;
 bool parentOpening=openingFrame;openingFrame=false;
 currentActor=who;currentAnim=id;saw8=false;
 if(who==1 && b>a && emmaData.load()){
  auto now=GetTickCount64();
  if(detailed)vitals("frame",id);
  if(now<sheathUntil.load()){
   AcquireSRWLockExclusive(&chainLock);
   if(!chain.switched)chain.hold.animation(id,a<.001f);
   ReleaseSRWLockExclusive(&chainLock);
  }
  if(a<.001f && id>=50300000 && id<50400000)wolfWindup=now;
  if(a<.001f && ((id>=50300000&&id<=50300111)||(id>=50301000&&id<=50302111)||
       (id>=50313000&&id<=50315100)))wolfStrike=now;
 }
 if(who==2){
  AcquireSRWLockExclusive(&chainLock);
  VitalDelta amount;
  if(hp<=0){opener={};chain={};recovery={};postureBlocked=true;standoff={};pendingBreath={};breathUntil=0;}
  else {
   auto now=GetTickCount64();
   openingFrame=opener.frame(id,a,b,now);
   if(b>a && id<40000){
    if(id==3040){breathUntil=now+120;pendingBreath.frame(now);}
    if(id<9000 || id>=10000)
     sheathUntil=isSheath(id) && b<(id==3060?82.f:77.f)/30+(chain.hold.enabled?3.f:0.f)?now+150:0;
   }
   int spCap=(std::max)(0,at<int>(data+0x14c));
   updateBreathPosture(at<int>(data+0x148),spCap);
   if(postureBlocked || now<=breathUntil.load())standoff={};
   if(detailed && id==3068 && b>a && (a<.001f || (a<14.f/30 && b>=14.f/30)
       || (a<23.f/30 && b>=23.f/30) || (a<.9f && b>=.9f))){
    record("ARC3068,frame=%.4f;range=%.3f",b,debugRange(chr));
   }
   chain.frame(id,a,b,now,wolfStrike.load());
   if(chain.lastBlocked){chain.lastBlocked=false;forceBreath(5,now,false);}
   if(!openingFrame)amount=recovery.advance(id,a,b,now,maximum,spCap);
   amount.sp+=opener.advance(openingFrame,a,b,now,spCap);
   auto& h=chain.hold;
   if(h.enabled && isSheath(id) && b>a && !chain.switched && chain.opening){
    int sp=at<int>(data+0x148);
    if(!h.decided && b>=Sheath::point(id)-.00001f){
     h.decide(id,sp,spCap,sheathRoll(10000));
     if(h.slow)record("HOLD,source=%d;limit=3000",id);
    }
    int gain=h.advance(id,b,sp,spCap,amount.sp);
    if(healReady.load())amount.sp+=gain;
    if(h.slow)sampleMotion(h);
   }else if(h.expected>=0 && amount.sp){
    h.expected=std::clamp(h.expected+amount.sp,0,h.maximum);
   }
   if(!openingFrame && healReady.load())recovery.pausePosture(id,a,b,(volatile LONG*)(data+0x148),spCap,amount.sp);
  }
  ReleaseSRWLockExclusive(&chainLock);
  if(!detailed && a<.001f && b>a && ((id>=3000 && id<4000) || (id>=5201 && id<=5203) || id==20160))
   record("ACTION,id=%d",id);
  health(hp,maximum,"frame");
  applyPulse(data,amount);
 }
 tick0(id,a,b,duration,chr);
 if(detailed && who==2)record("FRAME,id=%d;a=%.5f;b=%.5f;dur=%.4f;hp=%d;event8=%d",id,a,b,duration,hp,int(saw8));
 if(detailed && who==1 && emmaData.load() && (a<0.04f||id>=3000))record("WOLF,id=%d;a=%.4f;b=%.4f",id,a,b);
 openingFrame=parentOpening;currentActor=parent;currentAnim=oldAnim;saw8=old8;
}
static void setHP(Ptr data,int value){
 bool wolf=detailed && data && emmaData.load() && data==playerModule();
 bool match=data && data==emmaData.load();
 int before=detailed && (match||wolf)?at<int>(data+0x130):0;
 set0(data,value);
 if(wolf && data==playerModule()){
  int after=at<int>(data+0x130);
  record("WOLF_WRITE,old=%d;requested=%d;new=%d;loss=%d",before,value,after,before-after);
 }
 if(match){
  int now=at<int>(data+0x130);
  if(detailed && before!=now)record("HP_WRITE,old=%d;new=%d;requested=%d",before,now,value);
  health(now,at<int>(data+0x134),"setter");
 }
}
using GetNum=float(*)(Ptr,int);
static GetNum number0;
static float number(Ptr ai,int key){
 if(key==740074 || key==740075){
  AcquireSRWLockExclusive(&chainLock);
  auto now=GetTickCount64();
  bool result=key==740074?opener.request(now):opener.busy(now);
  ReleaseSRWLockExclusive(&chainLock);
  return result?1.f:0.f;
 }
 if(key==760160){
  record("REVIVE,queued=3098;event=W_SpecialPoisonReaction;target=20160");
  return 0.f;
 }
 unsigned effect=unsigned(key)-760000u;
 if(effect==109974 || effect==110200 || effect==110212 || effect==110230 || effect==110294){
  record("SWEEP,effect=%u",effect);
  return 0.f;
 }
 if(key>=740070 && key<=740072){
  AcquireSRWLockExclusive(&chainLock);
  auto now=GetTickCount64();
  bool first=key!=740072 && !chain.collapsed;
  chain.collapsed=key!=740072;
  if(first)record("WOLF_BREAK,key=%d",key);
  bool eligible=first && !breathBlocked(now);
  if(eligible)forceBreath(4,now,key==740070);
  ReleaseSRWLockExclusive(&chainLock);
  return eligible?1.f:0.f;
 }
 if(key==740073){
  AcquireSRWLockShared(&chainLock);
  bool blocked=breathBlocked(GetTickCount64());
  ReleaseSRWLockShared(&chainLock);
  return blocked?1.f:0.f;
 }
 if(key>=740081 && key<=740086){
  AcquireSRWLockExclusive(&chainLock);
  auto now=GetTickCount64();
  int result=0;
  if(key<=740082){
   if(!breathBlocked(now))pendingBreath.request(key-740080,now);
  }else if(key==740086)pendingBreath={};
  else if(key!=740083 && !breathBlocked(now))result=pendingBreath.check(now,key==740085);
  ReleaseSRWLockExclusive(&chainLock);
  return float(result);
 }
 // New Lua explicitly opts in per action. Other installed instances share the DLL.
 if(key==740114){
  AcquireSRWLockExclusive(&chainLock);
  auto& h=chain.hold;
  bool claim=h.slow && !h.claimed && !chain.switched && GetTickCount64()<sheathUntil.load();
  if(claim)h.claimed=true;
  ReleaseSRWLockExclusive(&chainLock);
  return claim?1.f:0.f;
 }
 if(key==740096 || key==740097){
  AcquireSRWLockExclusive(&chainLock);
  bool live=isSheath(chain.source) && GetTickCount64()<sheathUntil.load();
  if(live){
   chain.hold.enabled=true;
   pendingBreath={};standoff={};
   if(key==740097)chain.hold.activity(-2,chain.hold.expected,chain.hold.maximum);
  }
  ReleaseSRWLockExclusive(&chainLock);
  return live?1.f:0.f;
 }
 if(key==740087 || key==740088 || key==740089){
  AcquireSRWLockExclusive(&chainLock);
  bool draw=isSheath(chain.source);
  bool selected=false;
  if(key==740089){
   // Consume the breath roll, but a fresh attack may preempt it until 3040 starts.
   if(draw)chain.stage=-1;
  }else if(draw && !pendingBreath.reason){
   auto& h=chain.hold;
   auto now=GetTickCount64();
   auto strike=wolfStrike.load();
   bool attack=key==740088 || (strike>=chain.opening && now-strike<=100);
   selected=chain.route(now,strike,attack || h.reason!=0,wolfWindup.load());
   if(selected && attack)h.reason=4;
   if(selected && h.enabled)record("DRAW,reason=%d;ms=%d;source=%d",attack?4:h.reason,h.elapsed,chain.source);
   if(selected){
    chain.slashChosen=true;
    if(chain.stage==3080)chain.stage=-1;
    record("DRAW,source=%d;parry=%d",chain.source,int(key==740088));
   }
  }
  ReleaseSRWLockExclusive(&chainLock);
  return selected?1.f:0.f;
 }
 if(key==740091 || key==740092){
  AcquireSRWLockExclusive(&chainLock);
  bool selected=chain.source==3061 && chain.route(GetTickCount64(),wolfStrike.load(),key==740092,wolfWindup.load());
  ReleaseSRWLockExclusive(&chainLock);
  if(selected)record("SHORT,requested=1;parry=%d",int(key==740092));
  return selected?1.f:0.f;
 }
 if(key>=740111 && key<=740113){
  AcquireSRWLockExclusive(&chainLock);
  auto now=GetTickCount64();
  int chance=breathBlocked(now)?0:standoff.poll(key-740111,now,(std::max)(wolfStrike.load(),wolfWindup.load()));
  ReleaseSRWLockExclusive(&chainLock);
  return float(chance);
 }
 if(key==740098)return 0.f; // Older AI packs must not trigger retreat breaths.
 if(key==740093){
  auto now=GetTickCount64();
  AcquireSRWLockExclusive(&chainLock);
  bool keep=chain.parryDance(now);
  ReleaseSRWLockExclusive(&chainLock);
  return keep?1.f:0.f;
 }
 if(key==740040){
  AcquireSRWLockShared(&chainLock);
  int size=chain.drawSize();
  ReleaseSRWLockShared(&chainLock);
  return float(size);
 }
 if(key>=740041 && key<=740050){
  AcquireSRWLockExclusive(&chainLock);
  int previous=chain.lastSlot;
  int slot=chain.draw(key-740040);
  int route=chain.resolve(slot);
  ReleaseSRWLockExclusive(&chainLock);
  record("DANCE,slot=%d;previous=%d;route=%d",slot,previous,route);
  return float(route);
 }
 if(key==740094)return GetTickCount64()<=breathUntil.load()?1.f:0.f;
 if(key==740095)return GetTickCount64()<=sheathUntil.load()?1.f:0.f;
 if(key==740099 || key==740079){
  AcquireSRWLockExclusive(&chainLock);
  int id=0;
  if(key==740099)id=chain.takeFollow(GetTickCount64());
  else {chain.stage=-1;chain.expires=GetTickCount64()+300;}
  ReleaseSRWLockExclusive(&chainLock);
  if(id)record("FOLLOW,source=%d",id);
  return float(id);
 }
 if(key==740037){
  AcquireSRWLockShared(&chainLock);
  int keep=chain.keepAttack(GetTickCount64());
  ReleaseSRWLockShared(&chainLock);
  if(detailed && keep)record("ATTACK,keep=%d",keep);
  return keep?1.f:0.f;
 }
 if(key==740038){
  AcquireSRWLockShared(&chainLock);
  int source=chain.source;
  bool keep=isSheath(source) && GetTickCount64()<chain.sheathStartupUntil;
  ReleaseSRWLockShared(&chainLock);
  if(detailed && keep)record("SHEATH,prevent_restart=%d",source);
  return keep?1.f:0.f;
 }
 if(key==740090){
  AcquireSRWLockShared(&chainLock);
  int stage=chain.read(GetTickCount64());
  ReleaseSRWLockShared(&chainLock);
  if(detailed)record("BRANCH,stage=%d",stage);
  return float(stage);
 }
 if(key>=740000&&key<=755211){
  if(key>=750000)record("CHOICE,id=%d",key-750000);
  else if(key>=743000&&key<744000)record("QUEUED,id=%d",key-740000);
  else if(detailed){
   if(key>=740101&&key<=740110)record("ROLL,value=%d",key-740100);
   else if(key==740000)record("PARRY,check=1");
   else record("SKIP,reason=%d",key-740000);
  }
 }
 return number0(ai,key);
}
static void inspectEvent(Cursor* c){
 __try{
  if(!c||!currentActor)return;
  if(openingFrame && currentActor==2 && currentAnim==3040)openingEvent(c);
  // Attack timing drives real counter decisions even with all logging disabled.
  if(currentActor==1 && c->type==1 && c->begin && !c->finish)wolfStrike=GetTickCount64();
  if(!detailed)return;
  if(currentActor==2 && currentAnim==3040 && c->params && (c->begin||c->finish) &&
     (c->type==96 || c->type==128 || c->type==131)){
   record("BREATH_CUE,type=%u;param0=%d;param1=%d;begin=%d;end=%d;from=%.5f;to=%.5f",
          c->type,at<int>((Ptr)c->params),at<int>((Ptr)c->params+4),
          int(c->begin),int(c->finish),c->from,c->to);
  }
  if(emmaData.load())settlementEvent(c);
  if(currentActor==2 && c->type==0 && c->params && *(int*)c->params==8){
   saw8=true;
   record("EVENT8,id=%d;a=%.5f;b=%.5f;begin=%d;end=%d",currentAnim,c->from,c->to,int(c->begin),int(c->finish));
  }
  if(currentActor==1 && emmaData.load() && c->type==1 && (c->begin||c->finish))
   record("WOLF_ATTACK,id=%d;t=%.4f;begin=%d;end=%d",currentAnim,c->to,int(c->begin),int(c->finish));
 }__except(EXCEPTION_EXECUTE_HANDLER){}
}
