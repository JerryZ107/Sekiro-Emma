#include <vector>
static void traceTest(){
 QueryPerformanceFrequency(&freq);QueryPerformanceCounter(&startQ);
 logfile=fopen("sample.csv","w");assert(logfile);
 std::vector<unsigned char> player(0x2100),actor(0x2100),bag(0x100),ta(0x110),data(0x200),table(0x100),rows(72*5),payload(48*5),world(0x100);
 Ptr w=(Ptr)world.data();base=(Ptr)&w-0x3D7A1E0;
 *(Ptr*)(w+0x88)=(Ptr)player.data();
 *(Ptr*)(actor.data()+0x1ff8)=(Ptr)bag.data();
 *(Ptr*)(bag.data()+0x10)=(Ptr)ta.data();
 *(Ptr*)(bag.data()+0x18)=(Ptr)data.data();
 *(Ptr*)(ta.data()+0x10)=(Ptr)table.data();
 *(int*)(data.data()+0x130)=*(int*)(data.data()+0x134)=1000;
 *(int*)(table.data()+0x68)=5;*(Ptr*)(table.data()+0x70)=(Ptr)rows.data();
 int ids[]={3040,3061,3080,5202,5203},sizes[]={29,77,72,31,30};
 for(int i=0;i<5;i++){
  *(int*)(rows.data()+72*i+48)=ids[i];*(Ptr*)(rows.data()+72*i+8)=(Ptr)(payload.data()+48*i);
  *(int*)(payload.data()+48*i+32)=sizes[i];
 }
 number0=[](Ptr,int){return 0.f;};
 tick0=[](int id,float a,float b,float,Ptr){int jt=8;Cursor c={id==5202?0u:1u,0,&jt,a,b,1,0};inspectEvent(&c);};
 set0=[](Ptr d,int v){*(int*)(d+0x130)=v;};
 for(int effect:{109974,110200,110212,110230,110294})number(1,760000+effect);
 number(1,740000);number(1,740106);number(1,755202);
 tick(5202,0,.0167f,1.8f,(Ptr)actor.data());tick(3001,.1f,.1167f,1.f,(Ptr)player.data());
 setHP((Ptr)data.data(),900);
 tick(8000,0,.0167f,.7f,(Ptr)actor.data());
 assert(previousHP==900 && !lost && count>=10);
 drain();fclose(logfile);
}
static void chainTest(){
 for(int id:{3060,3080}){
  int first=id==3060?50:46,end=id==3060?66:61;
  for(int fps:{30,60,90,120}){
   for(int i=1;i<fps*3;i++){
    Chain x;
    x.frame(id,(i-1.f)/fps,float(i)/fps,2000);
    bool open=i*30>=first*fps && i*30<end*fps;
    assert(!x.route(2001,2001,true,1990));
    assert(!x.route(2001,1990,false));
    assert(!x.route(2001,0,false));
    assert(x.route(2001,2001,false,2001)==open);
    assert(!x.route(2002,2002,true,2002));
   }
  }
  float point=(first+4)/30.f;
  chain={};wolfWindup=wolfStrike=0;
  auto t=GetTickCount64();
  chain.frame(id,point-.06f,point-.02f,t);
  assert(chain.read(t)==0);
  assert(number(1,740088)==1);
  chain.frame(id,point-.02f,point+.01f,t);
  assert(chain.read(t)==-1);
  chain={};chain.frame(id,point-.02f,point+.01f,t);
  assert(chain.read(t)==3080 && chain.read(t+301)==0);
  number(1,740089);assert(!number(1,740088));
  chain={};chain.frame(id,point-.02f,point+.01f,t);
  assert(number(1,740088)==1 && chain.read(t)==-1);
  chain={};wolfWindup=wolfStrike=0;
  auto now=GetTickCount64();
  chain.frame(id,1.70f,1.72f,now);
  assert(number(1,740092)==0 && number(1,740088)==1);
  assert(number(1,740088)==0);
  chain.frame(3019,0,.01f,now);
  assert(!number(1,740088));
 }
 chain={};chain.frame(3080,1.54f,1.56f,GetTickCount64());
 assert(number(1,740088)==1);
 chain.frame(3080,1.66f,1.68f,GetTickCount64());
 assert(chain.read(GetTickCount64())==-1);
 chain={};chain.frame(3080,1.66f,1.68f,GetTickCount64());
 number(1,740089);assert(!number(1,740088));
 chain={};chain.frame(3060,1.7f,1.72f,GetTickCount64());
 chain.frame(8010,0,.01f,GetTickCount64());assert(!number(1,740088));
 chain={};
 puts("3060/3080 boundaries, stale attacks, single slash and breath priority passed");
 for(int reason:{1,2,3}){
  PendingBreath p;
  p.request(reason,100);
  assert(p.check(120,false)==-1 && p.check(280,false)==reason);
  assert(p.check(290,true)==reason);
  p.frame(310);assert(!p.check(540,true));
  p.request(reason,600);assert(!p.check(4200,false));
 }
 puts("breath retry, replan, acknowledgment and timeout passed");
 for(int fps:{30,60,90,120}){
  for(int ms:{600,800,1150}){
   Chain v;
   v.frame(3061,0,.01f,100);
   v.frame(3061,ms/1000.f,ms/1000.f+1.f/fps,100+ms);
   assert(!v.route(100+ms,99,false));
   assert(!v.route(100+ms,0,false));
   assert(v.route(100+ms,100+ms,false));
   assert(!v.route(101+ms,100+ms,true));
   int draws=0;
   for(int n=0;n<fps*3;n++){
    float a=float(n)/fps,b=float(n+1)/fps;
    v.frame(3075,a,b,1500+n*1000/fps);
    assert(!v.route(1500+n*1000/fps,0,true));
    if(v.stage){
     float target=draws ? 1.8f:29.f/30;
     assert(v.stage==3061 && a<=target+.0001f && b>=target-.0001f);
     draws++;v.stage=0;
    }
   }
   assert(draws==2);
  }
 }
 Chain probe;
 probe.frame(3061,0,.016f,100);
 assert(!probe.route(105,0,true));
 probe.frame(3061,.58f,.599f,680);
 assert(!probe.route(680,680,false) && !probe.route(680,0,true));
 probe.frame(3061,.599f,.6f,700);
 assert(!probe.route(701,680,false));
 assert(!probe.route(702,702,true,680) && !probe.route(702,702,false,680));
 assert(probe.route(703,0,true,701));
 for(int fps:{30,60,90,120}){
  for(int i=1;i<=fps*2;i++){
   Chain v;float t=float(i)/fps;
   v.frame(3061,float(i-1)/fps,t,5000);
   assert(v.route(5000,5000,true)==(t>=.6f && t<1.2f));
   Chain w;w.frame(3061,float(i-1)/fps,t,5000);
   assert(w.route(5000,5000,false)==(t>=.6f && t<1.2f));
  }
 }
 probe.frame(3061,1.19f,1.20f,1284);
 assert(!probe.route(1290,1290,true));
 probe.frame(3061,.7f,.716f,3000);
 probe.frame(8010,0,.016f,3016);
 assert(!probe.route(3020,3020,true));
 probe.upper=-1;probe.upperUntil=7000;
 probe.frame(3075,1.8f,1.82f,4000);
 probe.frame(3015,0,.01f,4050);
 assert(probe.continuation(4060)==3015);
 puts("short dance opening, cutoff, interruption, single route and both branches passed");
 Chain c;
 c.frame(3061,2.15f,2.17f,10);assert(c.read(11)==3061);
 c.frame(3061,2.27f,2.3f,20);c.frame(8604,0,.016f,36);assert(!c.pending);
 c.frame(3061,3.09f,3.11f,100);c.frame(8601,0,.016f,116);assert(!c.pending);
 c.frame(3061,3.09f,3.11f,200);c.frame(8604,0,.016f,216);assert(c.pending);
 c.frame(5202,0,.016f,500);c.frame(3061,0,.016f,800);
 c.frame(3061,2.99f,3.01f,3000);assert(c.read(3005)==3067 && !c.read(3200));
 c.frame(3061,0,.016f,5000);c.frame(3061,2.99f,3.01f,7500);assert(c.read(7505)==3061);
 c.frame(3080,1.66f,1.68f,9500);assert(c.read(9501)==3080);
 FILE* f=fopen("../../../EmmaCombat.csv","r");
 if(f){
  char line[512];int id,hits=0,armed=0;long long us;float a,b;
  c={};
  while(fgets(line,sizeof line,f)){
   if(line[0]=='#')c={};
   if(sscanf(line,"%lld,%*d,FRAME,id=%d;a=%f;b=%f",&us,&id,&a,&b)!=4)continue;
   bool was=c.pending;c.frame(id,a,b,us/1000);
   hits+=!was&&c.pending;armed+=was&&c.armed&&!c.pending;
  }
  fclose(f);printf("Replay deflects=%d next dances=%d\n",hits,armed);
 }
}
static void recoveryTest(){
 Recovery r;
 assert(!r.advance(3040,1.01f,1.03f,50,12345) && r.pulses==15);
 assert(!r.advance(3040,2.01f,2.023f,70,12345) && r.pulses==15);
 int total=0;
 for(int j=0;j<2;++j){
  assert(!r.advance(3040,2.01f,2.03f,100,12345));
  for(int i=1;i<=3200;++i){
   int x=r.advance(3000,0,.01f,100+10*i,12345);
   assert((x>0)==(i%200==0 && i<=3000));
   assert(!r.advance(41010,0,.01f,100+10*i,12345));
   total+=x;
  }
  assert(total==12345*15/100);total=0;
 }
 r.advance(3040,2.01f,2.03f,40000,1000);
 for(int j=1;j<=19;++j)assert(!r.advance(0,0,.1f,40000+j*100,1000));
 r.advance(3040,2.01f,2.03f,42000,1000);
 assert(!r.advance(0,0,.1f,42100,1000));
 assert(!r.advance(0,0,.1f,65000,1000));
 assert(r.elapsed==100 && !r.pulses);
 int mock[128]={};Ptr d=(Ptr)mock;emmaData=d;
 mock[0x130/4]=995;mock[0x134/4]=1000;
 healReady=true;restorePulse(d,10);assert(mock[0x130/4]==1000);
 mock[0x130/4]=0;restorePulse(d,10);assert(!mock[0x130/4]);
 for(int id:{5201,5202,5203}){
  Chain state;state.frame(id,0,.01f,100);
  state.frame(id,.49f,.61f,200);assert(state.read(220)==id);
 }
 Chain forced;forced.reserveUntil=600;forced.frame(5201,0,.01f,100);
 forced.frame(5201,.59f,.61f,700);assert(forced.read(710)==5204);
 puts("15 ticks, overwrite, pause, HP cap, death and step reservations passed");
}
static void sixTest(){
 Retreat r;
 for(int n=0;n<40;n++){
  r.sample(3,0,-n*.1f,0,0,0,1000+n*40);
  assert(!r.take(1000+n*40));
 }
 r={};
 for(int n=0;n<40;n++){
  r.sample(3+n*.08f,0,0,0,1,0,3000+n*40);
  assert(r.take(3000+n*40)==(n==1));
 }
 for(int n=0;n<10;n++)r.sample(6.12f,0,0,0,0,0,4600+n*40);
 r.sample(6.2f,0,0,0,1,0,5000);assert(r.take(5000));
 r={};r.sample(3,0,0,0,0,0,1000);
 r.sample(3.3f,0,0,0,0,0,1040);assert(!r.take(1040));
 r.sample(3.5f,0,.3f,0,1,0,1080);assert(!r.take(1080));
 r.sample(3.5f,0,0,0,1,0,1120);assert(!r.take(1120));
 puts("Emma retreat, forced motion, pursuit, continuous retreat and restart passed");
 Chain c;
 c.frame(3015,.79f,.81f,10);assert(c.read(15)==-1);
 c.frame(3016,.99f,1.01f,570);assert(c.read(580)==-1);
 c.upper=-1;c.upperUntil=5500;
 c.frame(3061,3.01f,3.03f,800);
 c.frame(3015,0,.0167f,810);
 c.frame(3015,.78333f,.80000f,1610);
 assert(c.read(1620)==3015);
 c.frame(3015,1.f,1.01666f,1826);
 assert(c.continuation(1826)==3015);
 c.frame(3016,0,.01667f,1830);
 c.frame(3016,.99f,1.01f,2830);
 assert(c.read(2840)==3016 && c.continuation(2840)==3016);
 c.frame(3019,0,.0167f,2850);assert(!c.continuation(2851));
 c.upper=-1;c.frame(3015,0,.01f,2900);c.frame(8010,0,.01f,3000);
 assert(!c.continuation(3001));
 puts("dance-only continuation, interruption and normal uppercut isolation passed");
}

