struct Chain {
 bool pending=false,armed=false;
 bool fixedStep=false;
 ULONGLONG reserveUntil=0;
 int stage=0;
 ULONGLONG hit=0,expires=0;
 void frame(int id,float a,float b,ULONGLONG now) {
  if(id>=40000 || b<=a)return;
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
  if(id==3061 && a<3.2f && b>=3.0999f)hit=now;
  if(id==3061 && a<3.f && b>=3.f){stage=armed?3067:3061;expires=now+150;}
  if(id>=5201 && id<=5203){
   float point=id==5201?.6f:.5f;
   if(a<point && b>=point){stage=fixedStep?5204:id;expires=now+200;}
  }
  if(id==3080 && a<50.f/30 && b>=50.f/30){stage=3080;expires=now+300;}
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
  if(id==3040 && a<1.024f && b>=1.024f){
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
