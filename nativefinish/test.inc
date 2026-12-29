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
 std::vector<unsigned char> pb(0x100),pd(0x200);
 *(Ptr*)(player.data()+0x1ff8)=(Ptr)pb.data();
 *(Ptr*)(pb.data()+0x18)=(Ptr)pd.data();
 *(int*)(pd.data()+0x130)=*(int*)(pd.data()+0x134)=700;
 int params[]={0,0,71};
 Cursor blade={1,0,params,.667f,.767f,1,0};
 currentActor=2;currentAnim=3019;inspectEvent(&blade);
 assert(sampledHP==700 && strstr(lines[count-2],"EMMA_ATTACK,id=3019;judge=71;"));
 currentActor=1;currentAnim=190000;
 int effect=110125;
 Cursor status={67,0,&effect,0,2,1,0};inspectEvent(&status);
 assert(strstr(lines[count-1],"WOLF_BREAK_TAE"));
 setHP((Ptr)pd.data(),700);assert(strstr(lines[count-1],"loss=0"));
 setHP((Ptr)pd.data(),540);assert(strstr(lines[count-1],"loss=160"));
 currentAnim=191000;status.type=950;status.params=nullptr;inspectEvent(&status);
 assert(strstr(lines[count-1],"WOLF_PROTECT_TAE"));
 vitals("frame",191000);assert(sampledHP==540 && previousHP==900);
 healReady=true;
 Ptr emma=(Ptr)actor.data(),wolf=(Ptr)player.data(),d=(Ptr)data.data();
 {
  float phy[40]={},wp[40]={};
  *(Ptr*)(bag.data()+0x68)=(Ptr)phy;
  *(Ptr*)(pb.data()+0x68)=(Ptr)wp;
  phy[32]=10;phy[33]=2;phy[34]=20;wp[32]=13;wp[34]=24;
  unsigned initial=count;
  petalPosition(emma,0,.15f);
  petalPosition(emma,5.7f,5.8f);
  assert(count==initial);
  petalPosition(emma,.15f,5.f/30);
  assert(strstr(lines[count-2],"PETAL_POS,") && strstr(lines[count-2],"centerEst=9.9277/4.0620/19.9695"));
  assert(strstr(lines[count-1],"PETAL_WOLF,") && strstr(lines[count-1],"range=5.0000"));
  phy[29]=1.570796327f;phy[32]=11;
  petalPosition(emma,.15f,5.f/30);
  assert(strstr(lines[count-2],"centerEst=10.9695/4.0620/20.0723"));
  auto mid=petalAt(1.f/60);
  assert(fabsf(mid.x-.073035f)<.00001f && fabsf(mid.z-.019085f)<.00001f);
  assert(petalAt(6).seconds==3.f);
  assert(fabsf(petalAt(3).x-.0535775f)<.000001f && fabsf(petalAt(3).z-.0826075f)<.000001f);
  petalPosition(emma,3.15f,3.18f);
  assert(strstr(lines[count-2],"PETAL_POS,t=3.1667;"));
  unsigned atEnd=count;
  petalPosition(emma,95.f/30,3.2f);
  petalPosition(emma,5.65f,5.7f);
  assert(count==atEnd);
  int fx[]={300953,203};
  Cursor cue={96,0,fx,5.f/30,95.f/30,1,0};
  currentActor=2;currentAnim=20160;inspectEvent(&cue);
  assert(strstr(lines[count-1],"PETAL_FX,fx=300953;dummy=203;begin=1"));
  currentActor=0;currentAnim=-1;
  *(Ptr*)(bag.data()+0x68)=0;*(Ptr*)(pb.data()+0x68)=0;
  puts("Petal cue, movement, yaw, world estimate and Wolf range passed");
 }
 *(int*)(d+0x148)=400;*(int*)(d+0x14c)=500;
 tick(20160,0,.15f,5.7f,emma);
 tick(20160,0,.2f,5.7f,wolf);
 assert(at<int>(d+0x130)==900 && at<int>(d+0x148)==400 && at<int>((Ptr)pd.data()+0x130)==540);
 tick(20160,.15f,5.f/30,5.7f,emma);
 assert(at<int>(d+0x130)==600 && at<int>(d+0x148)==100);
 tick(41040,0,.016f,.033f,emma);
 tick(20160,.15f,5.f/30,5.7f,emma);
 assert(at<int>(d+0x130)==600 && at<int>(d+0x148)==100);
 for(int hp:{302,301,300,120,1}){
  *(int*)(d+0x130)=hp;*(int*)(d+0x148)=hp==1?500:90;
  tick(20160,0,.01f,5.7f,emma);
  tick(20160,.01f,.25f,5.7f,emma);
  assert(at<int>(d+0x130)==(hp==302?2:1));
  assert(at<int>(d+0x148)==(hp==1?200:0));
 }
 setHP(d,0);
 tick(20160,0,.25f,5.7f,emma);
 assert(!at<int>(d+0x130) && at<int>(d+0x148)==200);
 assert(at<int>(d+0x134)==1000 && at<int>(d+0x14c)==500);
 // Reproduce the last 09:09 breath: 28 + 27 extra SP between stages.
 recovery={};chain={};pendingBreath={};
 *(int*)(d+0x130)=2267;*(int*)(d+0x134)=8971;
 int& sp=*(int*)(d+0x148);sp=1299;*(int*)(d+0x14c)=4218;
 tick(3040,0,.016f,3,emma);
 sp+=6;tick(3040,.016f,1,3,emma);assert(sp==1720);
 sp+=28;tick(41010,0,.016f,.033f,emma);
 tick(3040,1,2,3,emma);assert(sp==2142);
 sp+=27;tick(3040,2,89.f/30,3,emma);
 assert(sp==2774 && at<int>(d+0x130)==3612);
 sp+=2;tick(3040,89.f/30,3,3,emma);assert(sp==2774);
 sp+=6;tick(3000,0,.016f,3,emma);assert(sp==2780);
 breathUntil=0; // During cooldown normal plans and parries remain available.
 assert(number(1,740073)==1 && !number(1,740094));
 for(int key:{740081,740082,740083,740070,740071})assert(!number(1,key));
 forceBreath(5,GetTickCount64(),false);assert(!pendingBreath.reason);
 pendingBreath.request(1,GetTickCount64());
 assert(!number(1,740085) && !number(1,740084));
 number(1,740086);assert(!pendingBreath.reason);
 // Damage, overlay regen, early exit and a new attempt with different posture.
 recovery={};sp=700;tick(3040,0,.1f,3,emma);
 sp-=160;tick(3040,.1f,.2f,3,emma);assert(sp==540);
 auto now=GetTickCount64();
 recovery.last=now-20;recovery.elapsed=1999;recovery.pulses=0;
 tick(41010,0,.016f,.033f,emma);assert(sp==582);
 sp+=7;tick(3040,.2f,.3f,3,emma);assert(sp==582);
 tick(3100,0,.01f,2,emma);sp+=30;
 tick(3040,0,.01f,3,emma);assert(sp==612 && !recovery.breathReadyAt);
 breathUntil=0;assert(!number(1,740073));
 healReady=false;recovery={};chain={};
 puts("3040 posture pause, damage, overlay regen, cooldown and interruption passed");
 puts("20160 Emma-only cost, duplicate, replay, lower bounds and caps passed");
 currentActor=0;emmaData=0;
 puts("Emma judge 71, collapse, protection, zero and nonzero HP writes passed");
 drain();fclose(logfile);
}
static void chainTest(){
 for(int id:{3006,3011,3012,3021,3022,3015,3016,3013,3008,3010,3017}){
  for(int fps:{30,60,120}){
   Chain v;
   int count=0;
   for(int i=0;i<2*fps;i++){
    v.frame(id,float(i)/fps,float(i+1)/fps,100+i);
    int result=v.takeFollow(100+i);
    if(result){assert(result==id && i+1==(id==3015?fps*4/5:id==3013?55*fps/30:fps));++count;}
    assert(!v.takeFollow(100+i));
   }
   assert(count==int(id!=3008 && id!=3010 && id!=3017));
  }
 }
 Chain interrupted;
 interrupted.frame(3011,.98f,1.01f,100);
 interrupted.frame(8010,0,.02f,101);
 assert(!interrupted.takeFollow(102));
 interrupted.frame(3006,.98f,1.01f,110);
 assert(!interrupted.takeFollow(231));
 puts("follow timing and cancellation passed");
 for(int id:{3060,3080}){
  float point=(id==3060?54.f:50.f)/30;
  for(int fps:{30,60,90,120}){
   for(int i=1;i<fps*3;i++){
    Chain x;
    x.frame(id,(i-1.f)/fps,float(i)/fps,2000);
    bool open=i*5>=4*fps && i<2*fps;
    assert(x.keepAttack(2001)==(open?id:0));
    assert(!x.keepAttack(2100));
    Chain interrupt=x;
    assert(interrupt.route(2001,0,true,1990)==open);
    assert(!interrupt.route(2002,2002,false));
    assert(!x.route(2001,1990,false));
    assert(!x.route(2001,0,false));
    assert(x.route(2001,2001,false,1990)==open);
    assert(!x.route(2002,2002,true,2002));
   }
  }
  Chain boundary;
  boundary.frame(id,.76f,.79f,1000);
  assert(!boundary.route(1000,1000,true));
  boundary.frame(id,.79f,.8f,1010);
  assert(!boundary.route(1011,1000,false)); // no buffered strike from before 0.8
  Chain fresh=boundary;
  assert(fresh.route(1011,1011,false));
  boundary.frame(id,1.98f,1.99f,2200);
  assert(boundary.opening==1010);
  boundary.frame(id,1.99f,2.f,2210);
  assert(!boundary.route(2211,2211,true) && !boundary.route(2211,2211,false));
  chain={};wolfWindup=wolfStrike=0;
  auto t=GetTickCount64();
  chain.frame(id,.19f,.2f,t);
  assert(number(1,740038)==1);
  chain.frame(id,2.95f,2.97f,t);
  assert(number(1,740038)==0);
  chain={};
  chain.frame(id,point-.06f,point-.02f,t);
  assert(chain.read(t)==0);
  assert(number(1,740088)==1);
  chain.frame(id,point-.02f,point+.01f,t);
  assert(chain.read(t)==-1);
  chain={};chain.frame(id,point-.02f,point+.01f,t);
  assert(chain.read(t)==3080 && chain.read(t+301)==0);
  number(1,740089);assert(number(1,740088)==1 && !number(1,740088));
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
 number(1,740089);assert(number(1,740088)==1 && !number(1,740088));
 chain.frame(3040,0,.016f,GetTickCount64());assert(!number(1,740088));
 chain={};chain.frame(3060,1.7f,1.72f,GetTickCount64());
 chain.frame(8010,0,.01f,GetTickCount64());assert(!number(1,740088));
 chain={};
 for(int fps:{30,60,120}){
  for(int id:{3061,3019}){
   Chain x;
   for(int i=1;i<=fps*3/2;i++){
    x.frame(id,(i-1.f)/fps,float(i)/fps,3000);
    bool keep=id==3019?i*30<23*fps:(i*5>=3*fps && i*5<6*fps);
    assert(x.keepAttack(3001)==(keep?id:0));
   }
  }
 }
 chain={};chain.frame(3019,.06f,.08f,GetTickCount64());
 assert(number(1,740037)==1);
 chain.frame(3100,0,.01f,GetTickCount64());assert(!number(1,740037));
 for(int id:{8704,8705}){
  Chain v;v.frame(id,1.05f,1.067f,1000);
  assert(v.read(1001)==8704 && v.read(1300)==0);
 }
 puts("3060/3080 boundaries, stale attacks, single slash and breath priority passed");
 for(int reason:{1,2,3,4,5}){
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
     float target=draws ? 1.519f:29.f/30;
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
 for(int fps:{30,60,120})for(int dance:{3061,3075}){
  float offset=dance==3075?1.2f:0.f;
  Chain v;
  for(int k=0;k<7;k++){
   int totals[11]={};
   assert(v.moved==(std::min)(k,5));
   for(int j=1;j<=10;j++){
    int route=v.resolve(j);
    if(j>=6 && j<6+v.moved)assert(route>=1 && route<=5);
    else assert(route==j);
    ++totals[route];
   }
   for(int j=1;j<=5;j++)assert(totals[j]>=1 && totals[j]<=2);
   if(v.moved==5)assert(totals[5]==2);
   v.frame(dance,0,.01f,100);
   v.frame(dance,3.09f-offset,3.12f-offset,500);
   v.frame(8604,0,.016f,516);
   v.frame(dance,3.12f-offset,3.14f-offset,520);
   v.frame(8605,0,.016f,530);
  }
  for(int mask=0;mask<4;mask++){
   int decisions=0;
   for(int i=0;i<fps*4;i++){
    float a=float(i)/fps,b=float(i+1)/fps;
    auto now=1000+i*1000/fps;
    float t=b+offset;
    bool attack=((mask&1) && t>=2.01f && t<2.05f) || ((mask&2) && t>=2.4f && t<2.45f);
    v.frame(dance,a,b,now,attack?now:999);
    if(v.stage){
     float point=decisions?2.719f:65.f/30;
     assert(a+offset<=point+.0001f && t>=point-.0001f);
     assert(v.stage==((mask&(1<<decisions))?-2:3061));
     v.stage=0;decisions++;
    }
   }
   assert(decisions==2);
  }
  v={};assert(v.moved==0);
  v.frame(dance,2.f-offset,2.03f-offset,100);
  assert(v.parryDance(115));
  v.frame(dance,2.15f-offset,2.18f-offset,250);
  assert(v.read(251)==-2 && !v.parryDance(251));
 }
 puts("Dance slots, duplicate deflect, both counter windows and reset passed");
 c.frame(3061,2.15f,2.17f,10);assert(c.read(11)==3061);
 c.frame(3061,2.27f,2.3f,20);c.frame(8604,0,.016f,36);assert(!c.moved);
 c.frame(3061,3.09f,3.11f,100);c.frame(8601,0,.016f,116);assert(!c.moved);
 c.frame(3061,3.09f,3.11f,200);c.frame(8604,0,.016f,216);assert(c.moved==1);
 c.frame(5202,0,.016f,500);c.frame(3061,0,.016f,800);
 c.frame(3061,2.70f,2.718f,2999);assert(!c.read(2999));
 c.frame(3061,2.718f,2.719f,3000);assert(c.read(3005)==3061 && !c.read(3200));
 c.frame(3061,2.99f,3.01f,3300);assert(!c.read(3301));
 c.frame(3061,0,.016f,5000);c.frame(3061,2.71f,2.73f,7500);assert(c.read(7505)==3061);
 c.frame(3080,1.66f,1.68f,9500);assert(c.read(9501)==3080);
 FILE* f=fopen("../../../EmmaCombat.csv","r");
 if(f){
  char line[512];int id,hits=0,armed=0;long long us;float a,b;
  c={}; Recovery replay;int blocks=0,stages[4]={},starts=0,costs=0;
  while(fgets(line,sizeof line,f)){
   if(line[0]=='#'){c={};replay={};stages[1]=stages[2]=stages[3]=0;}
   if(sscanf(line,"%lld,%*d,FRAME,id=%d;a=%f;b=%f",&us,&id,&a,&b)!=4)continue;
   int was=c.moved;c.frame(id,a,b,us/1000);
   if(c.lastBlocked){blocks++;c.lastBlocked=false;}
   auto gain=replay.advance(id,a,b,us/1000,8971,1000);
   if(id==20160 && a<.001f && b>a)++starts;
   if(gain.hp<0)++costs;
   if(id==3040 && gain.hp>=448)++stages[replay.paid];
   hits+=c.moved>was;armed+=was && id==3061 && a<.001f;
  }
  printf("20160 replay starts=%d costs=%d\n",starts,costs);
  printf("Guarded finals=%d, latest session stages=%d/%d/%d\n",blocks,stages[1],stages[2],stages[3]);
  fclose(f);printf("Replay deflects=%d next dances=%d\n",hits,armed);
 }
}
static void recoveryTest(){
 for(int fps:{30,60,90,120}){
  Recovery r;
  for(int run=0;run<2;++run)for(int i=1;i<=5*fps;++i){
   float a=float(i-1)/fps,b=float(i)/fps;
   auto x=r.advance(20160,a,b,1000+i,8971,1377);
   bool trigger=i*6==fps;
   assert(x.hp==(trigger?-2691:0) && x.sp==(trigger?-826:0));
   auto dup=r.advance(20160,a,b,1000+i,8971,1377);
   assert(!dup.hp && !dup.sp);
  }
 }
 Recovery overlap;
 overlap.advance(3040,0,3,3000,1000,500);
 for(int i=1;i<=9;++i)overlap.advance(41040,0,.01f,3000+200*i,1000,500);
 auto net=overlap.advance(20160,0,.2f,5000,1000,500);
 assert(net.hp==-290 && net.sp==-295 && overlap.pulses==1);
 puts("20160 petal timing at 30/60/90/120 fps and concurrent regen passed");
 for(int fps:{30,60,90,120}){
  Recovery v;
  assert(v.advance(3040,0,1,1000,1000,500).sp==50);
  assert(v.advance(3040,1,2,2000,1000,500).sp==50);
  assert(!v.advance(3040,2,2.96f,2960,1000,500).hp && v.pulses==15);
  assert(!v.advance(8010,0,.02f,3000,1000,500).hp && v.pulses==15);
  assert(!v.cooling(3000));
 }
 puts("No bonus or regen on interrupted finish passed");
 for(int fps:{30,60,90,120}){
  Recovery r;int hp=0,sp=0;
  for(int i=1;i<=fps*3;i++){
   float a=float(i-1)/fps,b=float(i)/fps;
   auto x=r.advance(3040,a,b,i*1000/fps,8971,1377);
   hp+=x.hp;sp+=x.sp;
   bool finished=i*30>=89*fps;
   int early=(std::min)(2,i/fps);
   assert(hp==8971*(finished?15:early*5)/100 && sp==1377*10*early/100+(finished?1377*15/100:0));
   if(finished)assert(x.sp==(i*30==89*fps?1377*15/100:0));
   if(i*30==89*fps)assert(x.hp==448);
   assert(!r.advance(3040,a,b,i*1000/fps,8971,1377).hp);
   if(!finished)assert(r.pulses==15);
  }
  assert(!r.pulses);
  assert(r.cooling(3000) && r.cooling(3999) && !r.cooling(4000));
  for(int i=1;i<=3200;i++){
   auto x=r.advance(3000,0,.01f,3000+10*i,8971,1377);
   int elapsed=3000+10*i-int((89*fps+29)/30*1000/fps);
   assert((x.hp>0)==(elapsed%2000<10 && elapsed/2000<=15));
   assert((x.hp>0)==(x.sp>0));
   assert(!r.advance(41010,0,.01f,3000+10*i,8971,1377).hp);
   hp+=x.hp;sp+=x.sp;
  }
  assert(hp==2*(8971*15/100) && sp==1377*20/100+2*(1377*15/100));
 }
 Recovery r;
 assert(r.advance(3040,0,1,1000,1000,500).hp==50);
 assert(!r.advance(8010,0,.1f,1100,1000,500).hp && r.pulses==15);
 r.advance(3040,0,2.99999f,4200,1000,500);
 assert(!r.pulses && r.paid==3);
 Recovery skipped;
 auto total=skipped.advance(3040,0,3,3000,1000,500);
 assert(total.hp==150 && total.sp==175);
 assert(!skipped.advance(3040,2.97f,3,3016,1000,500).sp);
 for(int i=1;i<=10;i++)r.advance(3040,(i-1)*.1f,i*.1f,4200+i*100,1000,500);
 assert(r.paid==1 && r.elapsed==1000 && !r.pulses);
 r.advance(3040,1,3,5300,1000,500);
 assert(!r.elapsed && !r.pulses);
 r.advance(0,0,.1f,65000,1000,500);assert(!r.elapsed);
 int mock[128]={};Ptr d=(Ptr)mock;emmaData=d;
 mock[0x130/4]=995;mock[0x134/4]=1000;mock[0x148/4]=490;mock[0x14c/4]=500;
 healReady=true;applyPulse(d,{10,20});assert(mock[0x130/4]==1000 && mock[0x148/4]==500);
 mock[0x130/4]=0;mock[0x148/4]=0;applyPulse(d,{10,20});assert(!mock[0x130/4] && !mock[0x148/4]);
 for(int dance:{3061,3075})for(int id:{8604,8605,8704,8705}){
  Chain v;
  float t=dance==3061?3.1f:1.9f;
  v.frame(dance,t-.01f,t+.01f,1000);v.frame(id,0,.016f,1017);
  assert(v.lastBlocked==(id>=8704) && v.moved==(id<8704));
  Chain w;w.frame(dance,t-.8f,t-.7f,1000);w.frame(id,0,.016f,1017);assert(!w.lastBlocked);
 }
 chain={};breathUntil=0;pendingBreath={};
 number(1,740071);assert(number(1,740084)==4);
 pendingBreath.frame(1);number(1,740071);assert(number(1,740084)==0);
 number(1,740072);assert(number(1,740070)==1);assert(number(1,740070)==0);
 pendingBreath.frame(1);forceBreath(5,GetTickCount64(),false);assert(number(1,740084)==5);
 puts("3 stages, HP/SP, 15 ticks, interrupts, collapse and guarded final hit passed");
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

