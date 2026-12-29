static bool isSheath(int id){return id==3060 || id==3080;}
struct Chain {
 int followSource=0;
 ULONGLONG followUntil=0;
 int takeFollow(ULONGLONG now){
  int id=now<=followUntil?followSource:0;
  followSource=0;
  return id;
 }
 ULONGLONG opening=0,seen=0;
 bool switched=false;
 int source=0;
 bool slashChosen=false;
 ULONGLONG sheathStartupUntil=0,commitUntil=0;
 int committed=0;
 int keepAttack(ULONGLONG now)const{
  if(window && now-latest<=65)return 3061;
  return now<commitUntil?committed:0;
 }
 bool route(ULONGLONG now,ULONGLONG strike,bool parry,ULONGLONG windup=0){
  if(!opening || switched || now-seen>65)return false;
  if(!isSheath(source) && windup && windup<opening && now-windup<1200)return false;
  if(!parry && (!strike || strike<opening || now-strike>100))return false;
  switched=true;
  return true;
 }
 // Arm only from the dance variant. Ordinary 3015/3016 never own this chain.
 int upper=0;
 ULONGLONG upperUntil=0;
 int continuation(ULONGLONG now)const{
  return now<=upperUntil && (upper==3015||upper==3016)?upper:0;
 }
 void upperFrame(int id,float a,float b,ULONGLONG now){
  if(!upper)return;
  if(now>upperUntil){upper=0;return;}
  if(id==3061 && upper==-1)return;
  if(id==3015 && upper==-1)upper=3015;
  if(id==3016 && upper==3015)upper=3016;
  if(id!=upper){upper=0;return;}
  float point=id==3015?24.f/30:1.f;
  if(a<point && b>=point){stage=id;expires=now+150;}
 }
 bool lastBlocked=false,collapsed=false;
 // Slots 1..5 stay fixed. Each deflect gives one of them a second slot in 6..10.
 int moved=0, routes[5]={1,2,3,4,5};
 int resolve(int slot)const{return slot>=6 && slot<6+moved?routes[slot-6]:slot;}
 void migrate(){
  if(moved==5)return;
  static std::mt19937 rng(static_cast<unsigned>(GetTickCount64()));
  int i=std::uniform_int_distribution<int>(moved,4)(rng);
  std::swap(routes[moved],routes[i]);
  ++moved;
  record("DANCE,moved=%d;route=%d",moved,routes[moved-1]);
 }
 int window=0;
 ULONGLONG since=0,latest=0;
 bool counter=false,settled=false;
 bool parryDance(ULONGLONG now){
  if(!window || now-latest>65)return false;
  counter=true;
  return true;
 }
 void danceFrame(float a,float b,ULONGLONG now,ULONGLONG strike){
  for(int cut:{3,4}){
   float start=(cut==3?59.f:71.f)/30, end=cut==3?65.f/30:2.719f;
   if(b<start || a>=end)continue;
   if(window!=cut){window=cut;since=now;counter=false;}
   latest=now;
   if(strike && strike>=since && strike<=now)counter=true;
   if(b>=end){
    stage=counter?-2:3061;
    expires=now+150;
    record("DANCE,cut=%d;counter=%d",cut,int(counter));
    window=0;
   }
  }
 }
 bool fixedStep=false;
 ULONGLONG reserveUntil=0;
 int stage=0;
 ULONGLONG hit=0,expires=0;
 void frame(int id,float a,float b,ULONGLONG now,ULONGLONG strike=0) {
  if(id>=40000 || b<=a)return;
  if(id<9000 || id>=10000){
   if(followSource!=id || a<.001f)followSource=0;
   if(id==3006 || id==3011 || id==3012 || id==3021 || id==3022 ||
      id==3015 || id==3016 || id==3013){
    // 3013 opens combo input only after the grab attempt.
    float point=id==3015?.8f:id==3013?55.f/30:1.f;
    if(a<point && b>=point){followSource=id;followUntil=now+120;}
   }
  }
  if(id<9000 || id>=10000){
   // Only suppress AI parry replanning. Damage, posture breaks and native
   // hit reactions are still handled by the game.
   bool keep=(id==3019 && b<23.f/30) ||
             (id==3061 && b>=.6f-.00001f && b<1.2f-.00001f) ||
             (isSheath(id) && b>=.8f-.00001f && b<2.f-.00001f);
   committed=keep?id:0;
   commitUntil=keep?now+65:0;
   bool winding=isSheath(id) && b<(id==3060?82.f:77.f)/30;
   sheathStartupUntil=winding?now+80:0;
  }
  if(id==3061 || isSheath(id)){
   // Animation clock: sheath [0.8,2), dance pause [0.6,1.2).
   int first=id==3061?18:24;
   int end=id==3061?36:60;
   if(source!=id || a<.001f){opening=0;switched=false;slashChosen=false;source=id;}
   if(b<first/30.f-.00001f || b>=end/30.f-.00001f)opening=0;
   else {
    if(!opening)opening=now;
    seen=now;
   }
  }else if(id<9000 || id>=10000){
   if(id==3019 && slashChosen)record("DRAW,started=1;source=%d",source);
   source=0;opening=0;slashChosen=false;
  }
  if(id==3061 || id==3075){
   if(a<.001f){window=0;hit=0;settled=false;}
  }else if(id<9000 || id>=10000)window=0;
  if(id==3075){
   // Map the short clip to the full dance clock for both late decisions.
   if(a<.001f){stage=0;record("SHORT,started=1");}
   id=3061;a+=1.2f;b+=1.2f;
  }
  if((id==8604||id==8605) && a<.035f && hit && now-hit<=100){
   settled=true;hit=0;migrate();
   record("COUNTER,last_deflected=1");
  }
  if((id==8704||id==8705) && a<.035f && hit && now-hit<=120){
   lastBlocked=true;settled=true;hit=0;
   record("COUNTER,last_blocked=1");
  }
  if(id!=3061 && id<9000)hit=0;
  if(a<.001f){
   stage=0;
   fixedStep=id==5201 && reserveUntil && now<=reserveUntil;
   if(id==5201)reserveUntil=0;
  }
  // The new event must not trigger vanilla 5025 -> 3020 on ordinary uppercuts.
  if(id==3015 || id==3016){
   float point=id==3015?.8f:1.f;
   if(a<point && b>=point){stage=-1;expires=now+300;}
  }
  // 8705 references 8704. This is the only stock 5025 in c7400.tae.
  if((id==8704 || id==8705) && a<1.234f && b>=32.f/30.f-.00001f){
   stage=8704;expires=now+150;
  }
  upperFrame(id,a,b,now);
  if(id==3061){
   if(!settled && a<3.2f && b>=3.0999f)hit=now;
   danceFrame(a,b,now,strike);
  }
  if(id>=5201 && id<=5203){
   float point=id==5201?.6f:.5f;
   if(a<point && b>=point){stage=fixedStep?5204:id;expires=now+200;}
  }
  // Keep the original 5025 breath decisions independent of the draw window.
  if(isSheath(id)){
   float point=(id==3060?54.f:50.f)/30;
   if(a<point && b>=point){
    stage=slashChosen?-1:3080;expires=now+300;
    record("SHEATH,source=%d;stage=%d",id,stage);
   }
  }
 }
 int read(ULONGLONG now)const{return now<=expires?stage:0;}
};
static Chain chain;
static SRWLOCK chainLock=SRWLOCK_INIT;

// Pay posture alongside HP on each FX frame. Native 300200 is outside the clip.
struct VitalDelta { int hp=0,sp=0; };
struct Recovery {
 ULONGLONG last=0,elapsed=0;
 int pulses=15,paid=0;
 float previous=0;
 bool reactionPaid=false;
 ULONGLONG breathReadyAt=0;
 bool cooling(ULONGLONG now) const {return now<breathReadyAt;}
 // Track only consecutive live 3040 frames. Other animation layers can pay
 // a previous regen pulse, which belongs in the next frame's allowance.
 int posture=-1,postureCap=0,blockedSp=0;
 void pausePosture(int id,float a,float b,volatile LONG* current,int cap,int delta){
  if(b<=a)return;
  if(id!=3040 && id<40000){posture=-1;return;}
  if(id!=3040 && (posture<0 || !delta))return;
  int sp=*current;
  if(cap<=0 || sp<0 || sp>cap){posture=-1;return;}
  if(id==3040){
   if(postureCap!=cap){posture=-1;blockedSp=0;}
   if(posture>=0 && sp>posture){
    // Never overwrite a hit that arrived after the read.
    int seen=InterlockedCompareExchange(current,posture,sp);
    if(seen==sp){blockedSp+=sp-posture;sp=posture;}
    else {if(seen<0 || seen>cap){posture=-1;return;}sp=seen;}
   }
   posture=sp;postureCap=cap;
   if(delta || b>=3.f){
    record("BREATH_SP,frame=%.5f;before=%d;blocked=%d",b,sp,blockedSp);
    blockedSp=0;
   }
  }
  // Preserve damage and count only the part of our own heal that fits.
  posture=(std::min)(posture,sp)+std::clamp(delta,-sp,cap-sp);
 }
 static int part(int cap,int percent,int index){
  const long long step=1LL*cap*percent;
  return int(step*index/100-step*(index-1)/100);
 }
 VitalDelta advance(int id,float a,float b,ULONGLONG now,int hpCap,int spCap){
  VitalDelta gain;
  if(b<=a || hpCap<=0)return gain;
  if(id==20160){
   // Match the first frame of FX 300953. Ignore interleaved animation layers.
   if(b+.00002f<5.f/30)reactionPaid=false;
   else if(!reactionPaid){
    reactionPaid=true;
    gain.hp=-part(hpCap,30,1);
    gain.sp=-part(spCap,60,1);
   }
  }
  if(id==3040){
   if(a<.001f || b+.001f<previous){paid=0;posture=-1;blockedSp=0;}
   // The last reward is at 89/30 s. Cool down through the end of the
   // three-second clip, including when playback skips the exact last frame.
   if(paid==3 && previous<3.f && b>=3.f)breathReadyAt=now+1000;
   previous=b;
   while(paid<3 && b+.00002f>=(paid==2?89.f/30:paid+1.f)){
    ++paid;
    gain.hp+=part(hpCap,5,paid);
    gain.sp+=paid==3?part(spCap,15,1):part(spCap,10,paid);
    record("BREATH,stage=%d;hp=%d;sp=%d",paid,gain.hp,gain.sp);
    if(paid==3){
     breathReadyAt=now+1000+ULONGLONG(std::ceil((std::max)(0.f,3.f-b)*1000.f));
     record("BREATH_COOLDOWN,frame=%.5f;ready=%llu",b,breathReadyAt);
     last=now;elapsed=0;pulses=0;return gain;
    }
   }
  }
  if(pulses==15 || now<=last)return gain;
  auto dt=now-last;last=now;
  if(dt>250)return gain;
  elapsed+=dt;
  if(elapsed<2000)return gain;
  elapsed-=2000;++pulses;
  int hp=part(hpCap,1,pulses),sp=part(spCap,1,pulses);
  record("REGEN,pulse=%d;hp=%d;sp=%d",pulses,hp,sp);
  gain.hp+=hp;gain.sp+=sp;
  return gain;
 }
};
static Recovery recovery;
