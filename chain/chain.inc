struct Chain {
 bool pending=false,armed=false;
 int stage=0;
 ULONGLONG hit=0,expires=0;
 void frame(int id,float a,float b,ULONGLONG now) {
  if(id>=40000 || b<=a)return;
  if(id==8604 && a<.035f && hit && now-hit<=100){
   pending=true;hit=0;
   record("COUNTER,last_deflected=1");
  }
  if(id!=3061)hit=0;
  if(a<.001f){
   stage=0;
   if(id==3061){
    armed=pending;pending=false;hit=0;
    record("DANCE,armed=%d",int(armed));
   }
  }
  if(id==3061 && a<3.2f && b>=3.0999f)hit=now;
  if(id==3061 && a<3.f && b>=3.f){stage=armed?3067:3061;expires=now+150;}
  if(id==3080 && a<50.f/30 && b>=50.f/30){stage=3080;expires=now+300;}
 }
 int read(ULONGLONG now)const{return now<=expires?stage:0;}
};
static Chain chain;
static SRWLOCK chainLock=SRWLOCK_INIT;
