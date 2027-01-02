static bool isSheath(int id){return id==3060 || id==3080;}
#include "sheath.inc"
struct Chain {
 Sheath hold;
 int followSource=0;
 bool ichimonjiSpent=false;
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
 bool lastBlocked=false,collapsed=false;
 // Exclude only the last actual draw, across cuts and separate dances.
 int lastSlot=0,deflects=0;
 int resolve(int slot)const{
  // Keep physical slot identity for exclusion even when two slots share a route.
  constexpr int routes[]={2,4,1,3};
  return slot>=7 && slot<7+deflects?routes[slot-7]:slot;
 }
 int drawSize()const{return lastSlot?9:10;}
 int draw(int rank){
  if(rank<1 || rank>drawSize())return 0;
  lastSlot=rank+(lastSlot && rank>=lastSlot);
  stage=0;
  return lastSlot;
 }
 bool window=false;
 ULONGLONG since=0,latest=0;
 bool counter=false,settled=false;
 bool parryDance(ULONGLONG now){
  if(!window || now-latest>65)return false;
  counter=true;
  return true;
 }
 void danceFrame(float a,float b,ULONGLONG now,ULONGLONG strike){
  if(a<59.f/30 && b>=59.f/30){
   stage=3061;expires=now+150;
   record("DANCE,cut=3;counter=0");
  }
  if(b<71.f/30 || a>=2.719f)return;
  if(!window){window=true;since=now;counter=false;}
  latest=now;
  if(strike && strike>=since && strike<=now)counter=true;
  if(b>=2.719f){
   stage=counter?-2:3061;
   expires=now+150;
   record("DANCE,cut=4;counter=%d",int(counter));
   window=false;
  }
 }
 int stage=0;
 ULONGLONG hit=0,expires=0;
 void frame(int id,float a,float b,ULONGLONG now,ULONGLONG strike=0) {
  if(id>=40000 || b<=a)return;
  if((id<9000 || id>=10000) && (!isSheath(id) || source!=id || (a<.001f && hold.decided))){
   if(hold.decided)record("HOLD_END,source=%d;next=%d;ms=%d;reason=%d",source,id,hold.elapsed,hold.reason);
   hold={};
  }
  bool extended=isSheath(id) && hold.enabled && b<Sheath::close(id);
  if(id<9000 || id>=10000){
   if(followSource!=id || a<.001f)followSource=0;
   // Both openers spend the same follow-up at their own combo flag 23.
   if(id!=3017 && id!=3010)ichimonjiSpent=false;
   else {
    float point=id==3017?1.3f:1.5f;
    if(!ichimonjiSpent && a<point && b>=point){
     ichimonjiSpent=true;followSource=id;followUntil=now+120;
    }
   }
   if(id==3006 || id==3011 || id==3012 || id==3021 || id==3022 ||
      id==3015 || id==3016 || id==3013){
    // 3013 opens combo input only after the grab attempt.
    float point=id==3006?20.f/30:id==3015?.8f:id==3013?55.f/30:1.f;
    if(a<point && b>=point){followSource=id;followUntil=now+120;}
   }
  }
  if(id<9000 || id>=10000){
   // Only suppress AI parry replanning. Damage, posture breaks and native
   // hit reactions are still handled by the game.
   bool keep=(id==3019 && b<23.f/30) ||
             (id==3061 && b>=.6f-.00001f && b<1.2f-.00001f) ||
             (isSheath(id) && b>=.8f-.00001f && (extended || b<2.f-.00001f));
   committed=keep?id:0;
   commitUntil=keep?now+65:0;
   bool winding=isSheath(id) && b<(id==3060?82.f:77.f)/30+(hold.enabled?3.f:0.f);
   sheathStartupUntil=winding?now+80:0;
  }
  if(id==3061 || isSheath(id)){
   // Animation clock: sheath [0.8,2), dance pause [0.6,1.2).
   int first=id==3061?18:24;
   int end=id==3061?36:60;
   if(source!=id || a<.001f){opening=0;switched=false;slashChosen=false;source=id;}
   if(b<first/30.f-.00001f || (!extended && b>=end/30.f-.00001f))opening=0;
   else {
    if(!opening)opening=now;
    seen=now;
   }
  }else if(id<9000 || id>=10000){
   if(id==3019 && slashChosen)record("DRAW,started=1;source=%d",source);
   source=0;opening=0;slashChosen=false;
  }
  if(id==3061 || id==3075){
   if(a<.001f){window=false;hit=0;settled=false;}
  }else if(id<9000 || id>=10000)window=false;
  if(id==3075){
   // Map the short clip to the full dance clock for both late decisions.
   if(a<.001f){stage=0;record("SHORT,started=1");}
   id=3061;a+=1.2f;b+=1.2f;
  }
  if((id==8604||id==8605) && a<.035f && hit && now-hit<=100){
   settled=true;hit=0;
   if(deflects<4){
    ++deflects;
    record("DANCE,moved=%d;slot=%d;route=%d",deflects,6+deflects,resolve(6+deflects));
   }
   record("COUNTER,last_deflected=1");
  }
  if((id==8704||id==8705) && a<.035f && hit && now-hit<=120){
   lastBlocked=true;settled=true;hit=0;
   record("COUNTER,last_blocked=1");
  }
  if(id!=3061 && id<9000)hit=0;
  if(a<.001f)stage=0;
  // The new event must not trigger vanilla 5025 -> 3020 on ordinary uppercuts.
  if(id==3015 || id==3016){
   float point=id==3015?.8f:1.f;
   if(a<point && b>=point){stage=-1;expires=now+300;}
  }
  // 8705 references 8704. This is the only stock 5025 in c7400.tae.
  if((id==8704 || id==8705) && a<1.234f && b>=32.f/30.f-.00001f){
   stage=8704;expires=now+150;
  }
  if(id==3061){
   if(!settled && a<3.2f && b>=3.0999f)hit=now;
   danceFrame(a,b,now,strike);
  }
  if(id>=5201 && id<=5203){
   float point=id==5201?.6f:.5f;
   if(a<point && b>=point){stage=id;expires=now+200;}
  }
  // Legacy Lua only. New AI owns this event as the speed interval.
  if(isSheath(id)){
   float point=(id==3060?54.f:50.f)/30;
   if(a<point && b>=point){
    stage=hold.enabled || slashChosen?-1:3080;expires=now+300;
    record("SHEATH,source=%d;stage=%d",id,stage);
   }
  }
 }
 int read(ULONGLONG now)const{return now<=expires?stage:0;}
};
static Chain chain;
static SRWLOCK chainLock=SRWLOCK_INIT;

// Follow the native 4065 start and 4066 start/end, in animation seconds.
struct VitalDelta { int hp=0,sp=0; };
struct Recovery {
 ULONGLONG last=0,elapsed=0;
 static constexpr int pulseCount=30;
 int pulses=pulseCount,paid=0;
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
    if(seen==sp){if(detailed)blockedSp+=sp-posture;sp=posture;}
    else {if(seen<0 || seen>cap){posture=-1;return;}sp=seen;}
   }
   posture=sp;postureCap=cap;
   if(detailed && (delta || b>=3.f)){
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
   // Regen starts on reward 3. The cooldown still extends past clip exit.
   if(paid==3 && previous<3.f && b>=3.f)breathReadyAt=now+1000;
   previous=b;
   struct Reward { float at; int hp,sp; };
   static constexpr Reward rewards[]={{.168f,5,10},{2.056f,0,20},{2.216f,10,0}};
   while(paid<3 && b+.00002f>=rewards[paid].at){
    const auto& reward=rewards[paid++];
    int hp=part(hpCap,reward.hp,1),sp=part(spCap,reward.sp,1);
    gain.hp+=hp;
    gain.sp+=sp;
    if(detailed && paid==2)record("BREATH_POSTURE,frame=%.5f;sp=%d",b,sp);
    record("BREATH,stage=%d;hp=%d;sp=%d;frame=%.5f",paid,hp,sp,b);
    if(paid==3){
     breathReadyAt=now+1000+ULONGLONG(std::ceil((std::max)(0.f,3.f-b)*1000.f));
     record("BREATH_COOLDOWN,frame=%.5f;ready=%llu",b,breathReadyAt);
     last=now;elapsed=0;pulses=0;return gain;
    }
   }
  }
  if(pulses==pulseCount || now<=last)return gain;
  auto dt=now-last;last=now;
  if(dt>250)return gain;
  elapsed+=dt;
  if(elapsed<2000)return gain;
  elapsed-=2000;++pulses;
  int hp=part(hpCap,1,pulses),sp=part(spCap,2,pulses);
  record("REGEN,pulse=%d;hp=%d;sp=%d",pulses,hp,sp);
  gain.hp+=hp;gain.sp+=sp;
  return gain;
 }
};
static Recovery recovery;
