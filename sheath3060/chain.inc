static bool isSheath(int id){return id==3060 || id==3080;}
struct Chain {
 ULONGLONG opening=0,seen=0;
 bool switched=false;
 int source=0;
 bool slashChosen=false;
 bool route(ULONGLONG now,ULONGLONG strike,bool parry,ULONGLONG windup=0){
  if(!opening || switched || now-seen>65)return false;
  if(windup && windup<opening && now-windup<1200)return false;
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
 bool pending=false,armed=false;
 bool fixedStep=false;
 ULONGLONG reserveUntil=0;
 int stage=0;
 ULONGLONG hit=0,expires=0;
 void frame(int id,float a,float b,ULONGLONG now) {
  if(id>=40000 || b<=a)return;
  if(id==3061 || isSheath(id)){
   // Close when 3019 would no longer land earlier than the native cut.
   int first=id==3061?18:id==3060?50:46;
   int end=id==3061?36:id==3060?66:61;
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
  if(id!=3061)hit=0;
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
  // Both 5025 events share Lua stage 3080, four frames into the draw window.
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

// The one-shot 5% heal and its visual are native effect 106066.
// Count only intervals with a running character animation. Multiple layers
// in one frame share a clock, so they cannot multiply periodic healing.
struct Recovery {
 ULONGLONG last=0,elapsed=0;
 int pulses=15,carry=0;
 int advance(int id,float a,float b,ULONGLONG now,int maxHp){
  if(b<=a || maxHp<=0)return 0;
  if(id==3040 && a<2.024f && b>=2.024f){
   last=now;elapsed=0;pulses=0;carry=0;
   record("BREATH,refresh=1;effect=106066");
   return 0;
  }
  if(pulses==15 || now<=last)return 0;
  auto dt=now-last;last=now;
  if(dt>250)return 0;
  elapsed+=dt;
  if(elapsed<2000)return 0;
  elapsed-=2000;++pulses;
  carry+=maxHp%100;
  int amount=maxHp/100+carry/100;
  carry%=100;
  record("REGEN,pulse=%d;amount=%d",pulses,amount);
  return amount;
 }
};
static Recovery recovery;

