// Protected by chainLock. Treat planning and actual playback separately.
struct OpeningBreath {
 bool used=false,pending=false,live=false;
 ULONGLONG until=0;
 float previous=0;
 bool started=false;
 ULONGLONG last=0,elapsed=0;
 int pulses=0;
 int advance(bool opening,float a,float b,ULONGLONG now,int cap){
  if(b<=a || pulses>=60)return 0;
  if(!started){
   if(!opening || b+.00002f<2.056f)return 0;
   started=true;last=now;
   record("PERSIMMON,regen=60;percent=2");
   return 0;
  }
  if(now<=last)return 0;
  auto dt=now-last;last=now;
  if(dt>250)return 0; // Same pause handling as ordinary breath.
  elapsed+=dt;
  if(elapsed<1000)return 0;
  elapsed-=1000;
  int gain=Recovery::part(cap,2,++pulses);
  record("PERSIMMON,pulse=%d;sp=%d",pulses,gain);
  return gain;
 }
 bool busy(ULONGLONG now){
  if(pending && now>until)pending=false;
  return pending || (live && now<=until);
 }
 bool request(ULONGLONG now){
  if(!used){
   used=pending=true;until=now+3500;
   record("PERSIMMON,queued=3040");
  }
  return busy(now) && pending;
 }
 bool frame(int id,float a,float b,ULONGLONG now){
  if(id!=3040){
   if(live && id<40000 && b>a && (previous>=3.f || now>until))live=false;
   return false;
  }
  if(b<=a)return live;
  if(pending && busy(now)){
   pending=false;live=true;
   record("PERSIMMON,start=3040");
  }else if(live && b+.001f<previous)live=false;
  if(live){previous=b;until=now+120;}
  return live;
 }
};
static OpeningBreath opener;
// Replace only the event returned for this actor. Never edit the shared TAE.
// 73 (guard) spans 0..3.128. 4066 has two distinct cues at 2.024 and 2.056.
static void openingEvent(Cursor* c){
 if(!c->params)return;
 static const int armor[4]={24},activate[4]={3070},noop[4]={0};
 auto p=(const int*)c->params;
 if(c->type==0 && p[0]==73)c->params=armor;
 else if(c->type==128 && p[0]==5 && p[1]==4066){c->type=401;c->params=activate;}
 // Keep 3070 activation only. Applying 3071 would stack the stock regen.
 else if(c->type==96 && p[0]==4066 && p[1]==220){c->type=0;c->params=noop;return;}
 else return;
 if(c->begin)record("PERSIMMON,type=%u;id=%d",c->type,*(const int*)c->params);
}
