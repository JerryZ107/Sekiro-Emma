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
 bool pending=false,armed=false;
 bool fixedStep=false;
 ULONGLONG reserveUntil=0;
 int stage=0;
 ULONGLONG hit=0,expires=0;
 void frame(int id,float a,float b,ULONGLONG now) {
  if(id>=40000 || b<=a)return;
  if(id<9000 || id>=10000){
   if(followSource!=id || a<.001f)followSource=0;
   if(id==3006 || id==3011 || id==3012 || id==3021 || id==3022 || id==3015){
    float point=id==3015?.8f:1.f;
    if(a<point && b>=point){followSource=id;followUntil=now+120;}
   }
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
  if(id==3075){
   // Map the short clip to the full dance clock for both late decisions.
   if(a<.001f){stage=0;record("SHORT,started=1");}
   id=3061;a+=1.2f;b+=1.2f;
  }
  if((id==8604||id==8605) && a<.035f && hit && now-hit<=100){
   pending=true;hit=0;
   record("COUNTER,last_deflected=1");
  }
  if((id==8704||id==8705) && a<.035f && hit && now-hit<=120){
   lastBlocked=true;hit=0;
   record("COUNTER,last_blocked=1");
  }
  if(id!=3061 && id<9000)hit=0;
  if(a<.001f){
   stage=0;
   fixedStep=id==5201 && reserveUntil && now<=reserveUntil;
   if(id==5201)reserveUntil=0;
   if(id==3061){
    armed=pending;pending=false;hit=0;
    record("DANCE,armed=%d",int(armed));
   }
  }
  // The new event must not trigger vanilla 5025 -> 3020 on ordinary uppercuts.
  if(id==3015 || id==3016){
   float point=id==3015?.8f:1.f;
   if(a<point && b>=point){stage=-1;expires=now+300;}
  }
  upperFrame(id,a,b,now);
  if(id==3061 && a<3.2f && b>=3.0999f)hit=now;
  if(id==3061 && a<65.f/30 && b>=65.f/30){stage=3061;expires=now+150;record("DANCE,draw=3");}
  if(id==3061 && a<3.f && b>=3.f){stage=armed?3067:3061;expires=now+150;}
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
struct Gain { int hp=0,sp=0; };
struct Recovery {
 ULONGLONG last=0,elapsed=0;
 int pulses=15,paid=0;
 float previous=0;
 static int part(int cap,int percent,int index){
  const long long step=1LL*cap*percent;
  return int(step*index/100-step*(index-1)/100);
 }
 Gain advance(int id,float a,float b,ULONGLONG now,int hpCap,int spCap){
  Gain gain;
  if(b<=a || hpCap<=0)return gain;
  if(id==3040){
   if(a<.001f || b+.001f<previous)paid=0;
   previous=b;
   while(paid<3 && b+.00002f>=(paid==2?89.f/30:paid+1.f)){
    ++paid;
    if(paid==3){
     gain.hp+=part(hpCap,10,2);
     gain.sp+=part(spCap,15,1);
    }
    else {
     gain.hp+=part(hpCap,5,paid);
     gain.sp+=part(spCap,10,paid);
    }
    record("BREATH,stage=%d;hp=%d;sp=%d",paid,gain.hp,gain.sp);
    if(paid==3){last=now;elapsed=0;pulses=0;return gain;}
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
