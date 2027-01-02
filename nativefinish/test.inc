#include <vector>
#include <string>
#include <filesystem>
#include <fstream>
static bool logged(const char* tag){
 for(unsigned i=0;i<count;i++)if(strstr(lines[i],tag))return true;
 return false;
}
static void rotationTest(const std::filesystem::path& dir){
 namespace fs=std::filesystem;
 const auto current=dir/L"EmmaCombat.csv",prior=dir/L"EmmaCombat.csv.1";
 auto read=[](const fs::path& file){
  std::ifstream in(file,std::ios::binary);
  assert(in);
  return std::string(std::istreambuf_iterator<char>(in),{});
 };
 // Leave too little room for another session header at startup.
 fs::resize_file(current,logLimit-1);
 openCombatLog((dir/L"sekiro.exe").c_str());
 assert(logging && detailed && fs::file_size(prior)==logLimit-1);
 std::string header=sessionHeader;
 assert(read(current)==header);
 for(int part=1;part<=2;++part){
  const std::string tag="PART"+std::to_string(part);
  record("%s",tag.c_str());drain();
  // Force the next full flush to rotate without splitting records.
  while(logBytes<logLimit-200000){
   for(int i=0;i<512;i++)record("TEST,%0170d",i);
   drain();
   assert(logfile && fs::file_size(current)==logBytes && logBytes<=logLimit);
  }
  for(int i=0;i<4097;i++)record("NEXT,%0170d",i);
  drain();
  assert(logfile && fs::file_size(prior)<=logLimit && fs::file_size(current)==logBytes);
  auto archive=read(prior),latest=read(current);
  assert(archive.find(header)==0 && archive.find(tag)!=std::string::npos);
  assert(latest.find(header)==0 && latest.find(tag)==std::string::npos);
  assert(latest.find("# lost=1\r\n")!=std::string::npos && latest.back()=='\n');
 }
 closeCombatLog();
 assert(fs::remove(prior));
 // Oversize input from an older build must not be kept as an oversize backup.
 fs::resize_file(current,logLimit+1);
 openCombatLog((dir/L"sekiro.exe").c_str());
 assert(logging && fs::file_size(current)==strlen(sessionHeader) && !fs::exists(prior));
 closeCombatLog();
 // A blocked rename must not allow unbounded writes or affect combat.
 assert(fs::create_directory(prior));
 fs::resize_file(current,logLimit);
 openCombatLog((dir/L"sekiro.exe").c_str());
 assert(!logging && !logfile && fs::file_size(current)==logLimit);
 assert(fs::remove(prior));
 puts("Combat log startup, two live rotations, header, overflow and locked backup passed");
}
static void logModeTest(){
 namespace fs=std::filesystem;
 const auto dir=fs::temp_directory_path()/(L"EmmaLog-"+std::to_wstring(GetCurrentProcessId()));
 assert(fs::create_directory(dir));
 wchar_t path[MAX_PATH];
 wcscpy_s(path,(dir/L"sekiro.exe").c_str());
 openCombatLog(path);
 assert(logfile && !detailed);
 closeCombatLog();
 const auto flag=dir/L"EmmaDebug.flag";
 FILE* f=_wfopen(flag.c_str(),L"w");assert(f);fclose(f);
 openCombatLog(path);
 assert(logfile && detailed);
 closeCombatLog();
 rotationTest(dir);
 const auto current=dir/L"EmmaCombat.csv";
 assert(fs::remove(current) && fs::create_directory(current));
 openCombatLog(path);
 assert(!logfile && !detailed);
 record("IGNORED");assert(count==0);
 assert(fs::remove(current) && fs::remove(flag) && fs::remove(dir));
}
static void traceTest(){
 QueryPerformanceFrequency(&freq);QueryPerformanceCounter(&startQ);
 logModeTest();
 logfile=fopen("sample.csv","wb");assert(logfile);logging=true;
 detailed=true;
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
 tick0=[](int id,float a,float b,float,Ptr){int jt[]={8,0,0};Cursor c={id==5202?0u:1u,0,jt,a,b,1,0};inspectEvent(&c);};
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
 currentActor=0;currentAnim=-1;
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
 // Check both native FX boundaries, the separate sound cue, and extra SP.
 currentActor=2;currentAnim=3040;
 int cueParams[]={5,4066};
 Cursor cue={128,0,cueParams,2.02f,2.03f,1,0};inspectEvent(&cue);
 assert(strstr(lines[count-1],"BREATH_CUE,type=128;param0=5;param1=4066;begin=1"));
 cue.type=96;cueParams[0]=4066;cueParams[1]=220;cue.begin=0;cue.finish=1;
 inspectEvent(&cue);
 assert(strstr(lines[count-1],"BREATH_CUE,type=96;param0=4066;param1=220;begin=0;end=1"));
 currentActor=0;currentAnim=0;
 recovery={};chain={};pendingBreath={};
 *(int*)(d+0x130)=2267;*(int*)(d+0x134)=8971;
 int& sp=*(int*)(d+0x148);sp=1299;*(int*)(d+0x14c)=4218;
 // Full posture still allows exactly one opener. Test with logging off.
 auto savedTick=tick0;
 detailed=false;
 tick0=[](int id,float a,float b,float,Ptr){
  if(id!=3040)return;
  int guard[]={73,0},sound[]={5,4066},flash[]={4066,220},start[]={4065,220};
  Cursor c={0,0,guard,a,b,1,0};
  inspectEvent(&c);assert(c.type==0 && *(const int*)c.params==24 && guard[0]==73);
  c={96,0,start,a,b,1,0};inspectEvent(&c);assert(c.params==start && c.type==96);
  c={128,0,sound,a,b,1,0};inspectEvent(&c);assert(c.type==401 && *(const int*)c.params==3070);
  c={96,0,flash,a,b,1,0};inspectEvent(&c);assert(c.type==0 && *(const int*)c.params==0);
 };
 sp=4218;
 assert(number(1,740074)==1 && number(1,740074)==1);
 tick(3040,0,.2f,3,emma);
 assert(!number(1,740074) && number(1,740075)==1);
 sp-=300;
 tick(41010,0,.01f,1,emma);
 tick(3040,.2f,2.216f,3,emma);
 sp+=10;tick(3040,2.216f,3,3,emma);
 assert(sp==3928 && at<int>(d+0x130)==2267 && recovery.pulses==30 && !recovery.paid);
 tick(3000,0,.01f,1,emma);
 assert(!number(1,740074) && !number(1,740075));
 assert(opener.started && !opener.pulses);
 tick0=savedTick;
 opener.elapsed=999;opener.last=GetTickCount64()-1;
 tick(3000,.01f,.02f,1,emma);
 assert(sp==4012 && opener.pulses==1 && at<int>(d+0x130)==2267);
 OpeningBreath timed;
 assert(!timed.advance(true,0,2.055f,50,4218) && !timed.started);
 assert(!timed.advance(true,2.055f,2.056f,100,4218) && timed.started);
 int total=0;
 for(int i=1;i<=610;i++){
  auto time=5100+i*100;
  if(i==1)assert(!timed.advance(false,0,.1f,5100,4218));
  total+=timed.advance(false,0,.1f,time,4218);
  assert(!timed.advance(false,0,.1f,time,4218));
  int ticks=(std::min)(60,i/10);
  assert(timed.pulses==ticks && total==4218*2*ticks/100);
 }
 opener={};
 puts("Persimmon: 60 one-second ticks at 2%, pause, overlay, rounding and expiry passed");
 detailed=true;sp=1299;
 tick(3040,0,.167f,3,emma);assert(sp==1299 && at<int>(d+0x130)==2267);
 sp+=6;tick(3040,.167f,.168f,3,emma);assert(sp==1720 && at<int>(d+0x130)==2715);
 sp+=28;tick(41010,0,.016f,.033f,emma);
 tick(3040,.168f,2.055f,3,emma);assert(sp==1720 && at<int>(d+0x130)==2715);
 sp+=27;tick(3040,2.055f,2.056f,3,emma);
 assert(sp==2563 && at<int>(d+0x130)==2715);
 tick(3040,2.056f,2.215f,3,emma);
 assert(sp==2563 && at<int>(d+0x130)==2715 && recovery.pulses==30);
 tick(3040,2.215f,2.216f,3,emma);
 assert(sp==2563 && at<int>(d+0x130)==3612 && !recovery.pulses);
 sp+=2;tick(3040,2.216f,3,3,emma);assert(sp==2563);
 sp+=6;tick(3000,0,.016f,3,emma);assert(sp==2569);
 breathUntil=0; // During cooldown normal plans and parries remain available.
 assert(number(1,740073)==1 && !number(1,740094));
 for(int key:{740081,740082,740083,740070,740071})assert(!number(1,key));
 forceBreath(5,GetTickCount64(),false);assert(!pendingBreath.reason);
 pendingBreath.request(1,GetTickCount64());
 assert(!number(1,740085) && !number(1,740084));
 number(1,740086);assert(!pendingBreath.reason);
 // Damage, overlay regen, early exit and a new attempt with different posture.
 recovery={};sp=700;tick(3040,0,.1f,3,emma);
 sp-=160;tick(3040,.1f,.2f,3,emma);assert(sp==961);
 auto now=GetTickCount64();
 recovery.last=now-20;recovery.elapsed=1999;recovery.pulses=0;
 tick(41010,0,.016f,.033f,emma);assert(sp==1045);
 sp+=7;tick(3040,.2f,.3f,3,emma);assert(sp==1045);
 tick(3100,0,.01f,2,emma);sp+=30;
 tick(3040,0,.01f,3,emma);assert(sp==1075 && !recovery.breathReadyAt);
 breathUntil=0;assert(!number(1,740073));
 assert(logged(",FRAME,") && logged(",WOLF,") && logged(",EVENT8,") && logged(",BREATH_CUE,"));
 drain();detailed=false;
 // Exercise identical combat callbacks in default mode and with no writable log.
 for(bool writable:{true,false}){
  if(!writable){drain();closeCombatLog();}
  recovery={};chain={};pendingBreath={};breathUntil=0;
  *(int*)(d+0x130)=600;*(int*)(d+0x134)=1000;
  sp=100;*(int*)(d+0x14c)=500;
  tick(3040,0,.168f,3,emma);
  assert(at<int>(d+0x130)==650 && sp==150);
  tick(20160,0,.17f,5.7f,emma);
  assert(at<int>(d+0x130)==350 && sp==0);
  tick(5202,0,.01f,1,emma);
  tick(3068,0,.01f,1,emma);
  tick(3061,.59f,.61f,4,emma);
  wolfStrike=0;
  tick(3001,0,.016f,1,wolf);
  assert(wolfStrike.load() && number(1,740091)==1);
  number(1,740000);number(1,740106);number(1,755202);
  currentActor=2;currentAnim=3040;inspectEvent(&cue);currentActor=0;
  setHP((Ptr)pd.data(),500);
  if(writable){
   assert(logged(",ACTION,id=20160") && logged(",REVIVE_COST,") && logged(",BREATH,") && logged(",CHOICE,") && logged(",SHORT,"));
   for(auto tag:{",FRAME,",",WOLF,",",EVENT8,",",BREATH_CUE,",",ARC3068,",",WOLF_WRITE,",",WOLF_ATTACK,",",EMMA_ATTACK,",",WOLF_VITALS,",",PARRY,",",ROLL,"})assert(!logged(tag));
  }else assert(!count && !lost);
 }
 puts("Default, debug and unavailable log modes preserve attack timing and combat effects");
 healReady=false;recovery={};chain={};
 puts("3040 posture pause, damage, overlay regen, cooldown and interruption passed");
 puts("20160 Emma-only cost, duplicate, replay, lower bounds and caps passed");
 currentActor=0;emmaData=0;
 puts("Emma judge 71, collapse, protection, zero and nonzero HP writes passed");
 assert(!logfile);
}
static void sheathTest(){
 assert(Sheath::longOdds(0,1000)==8500 && Sheath::longOdds(1000,1000)==1000);
 for(int id:{3060,3080}){
  for(int fps:{30,60,90,120}){
   Sheath x;x.decide(id,200,4218,0);
   int sp=200;
   for(int i=0;i<=fps*3;i++){
    int pulse=i==fps?20:0;
    if(i==fps)sp-=50;
    float b=Sheath::point(id)+float(i)/fps;
    sp+=x.advance(id,b,sp,4218,pulse,9999)+pulse;
    assert(sp==200+(i>=fps?-30:0)+(i*10/(3*fps))*3*4218/100);
    assert(x.reason==(i==fps*3?3:0));
    assert(!x.advance(id,b,sp,4218,0,9999));
   }
   assert(x.elapsed==3000 && x.next==3300);
  }
  Sheath plain;plain.decide(id,1000,1000,9999);
  float release=(id==3060?66.f:61.f)/30;
  plain.advance(id,release-.01f,90,100,0);assert(!plain.reason);
  plain.advance(id,release,90,100,0);assert(plain.reason==5);
  Sheath hit;hit.decide(id,990,1000,0);
  assert(hit.advance(id,Sheath::point(id)+.3f,990,1000,0,0)==10 && hit.reason==1);
 }
 Sheath h;h.decide(3060,200,1000,0);
 assert(h.slow && h.limit==3000);
 assert(h.odds(0,1000,false)==20 && h.odds(1000,1000,true)==300);
 h.advance(3060,2.09f,200,1000,0,9999);assert(h.next==300);
 assert(h.advance(3060,2.1f,200,1000,0,9999)==30 && h.next==600);
 assert(h.odds(0,1000,false)==50);
 h.reason=0;h.animation(50100010,true);
 assert(h.lastAction==300);
 h.reason=0;h.elapsed+=80;h.activity(-2,300,1000);assert(h.lastAction==300);
 h.elapsed+=10;h.animation(50100010,false);
 h.elapsed+=90;h.animation(50100010,true);assert(h.lastAction==300);
 h.motion(0,0);h.elapsed+=70;h.motion(.2f,0);assert(h.lastId==-3);
 h.reason=0;h.elapsed+=140;h.motion(.4f,0);assert(h.lastAction==550);
 h.motion(.4f,0);h.elapsed+=70;h.motion(.4f,.2f);assert(h.lastAction==760);
 for(int id:{3060,3080}){
  auto now=GetTickCount64();chain={};sheathUntil=now+1000;
  chain.frame(id,0,.016f,now);pendingBreath.reason=4;
  assert(number(1,740096)==1 && !pendingBreath.reason);
  postureBlocked=false;assert(number(1,740073)==1);
  chain.frame(id,1.64f,1.81f,now);chain.hold.decide(id,100,1000,0);
  chain.frame(id,3.98f,4.f,now);
  assert(chain.keepAttack(now)==id && number(1,740038)==1 && number(1,740096)==1);
  assert(number(1,740114)==1 && !number(1,740114));
  Chain restarted=chain;restarted.frame(id,0,.016f,now);
  assert(!restarted.hold.decided && !restarted.hold.slow && !restarted.opening);
  assert(number(1,740088)==1 && !number(1,740087));
  chain.frame(8010,0,.02f,now);assert(!chain.hold.slow && !number(1,740096));
  chain={};chain.frame(id,1.72f,1.73f,now);chain.hold.reason=3;
  assert(number(1,740087)==1 && !number(1,740088));
 }
 chain={};sheathUntil=0;postureBlocked=true;
 puts("Sheath: odds, 300ms cadence, cap, movement, restart, interruption and 10 x 3% passed");
}
static void chainTest(){
 sheathTest();
 for(int id:{3006,3011,3012,3021,3022,3015,3016,3013,3008,3010,3017}){
  for(int fps:{30,60,90,120}){
   Chain v;
   int count=0;
   int expectedFrame=fps;
   if(id==3006)expectedFrame=2*fps/3;
   if(id==3015)expectedFrame=4*fps/5;
   if(id==3013)expectedFrame=55*fps/30;
   if(id==3017)expectedFrame=13*fps/10;
   if(id==3010)expectedFrame=3*fps/2;
   for(int i=0;i<2*fps;i++){
    v.frame(id,float(i)/fps,float(i+1)/fps,100+i);
    int result=v.takeFollow(100+i);
    if(result){assert(result==id && i+1==expectedFrame);++count;}
    assert(!v.takeFollow(100+i));
   }
   assert(count==int(id!=3008));
   if(id==3017 || id==3010){
    v.frame(9001,0,.02f,400);
    for(int i=0;i<2*fps;i++){
     v.frame(3010,.5f+float(i)/fps,.5f+float(i+1)/fps,500+i);
     assert(!v.takeFollow(500+i));
    }
    v.frame(3015,0,.02f,800);
    v.frame(id,0,.02f,900);
    float point=float(expectedFrame)/fps;
    v.frame(id,point-.02f,point+.01f,1000);
    assert(v.takeFollow(1001)==id);
   }
  }
 }
 Chain interrupted;
 interrupted.frame(3017,1.28f,1.31f,50);
 interrupted.frame(8010,0,.02f,51);
 assert(!interrupted.takeFollow(52));
 interrupted.frame(3010,1.49f,1.51f,60);
 interrupted.frame(8010,0,.02f,61);
 assert(!interrupted.takeFollow(62));
 interrupted.frame(3011,.98f,1.01f,100);
 interrupted.frame(8010,0,.02f,101);
 assert(!interrupted.takeFollow(102));
 interrupted.frame(3006,.65f,.68f,110);
 assert(interrupted.followSource==3006);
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
 for(int reason:{1,2,4,5}){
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
     float target=draws ? 1.519f:23.f/30;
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
 puts("short dance opening, cutoff, interruption and single route passed");
 Chain c;
 for(int previous=1;previous<=10;previous++){
  for(int rank=1;rank<=9;rank++){
   chain={};
   assert(number(1,740040)==10 && number(1,740040+previous)==previous);
   chain.frame(3061,0,.01f,100);
   chain.frame(3061,1.95f,59.f/30,200,200);
   assert(chain.read(200)==3061 && number(1,740040)==9);
   int slot=rank+(rank>=previous);
   assert(number(1,740040+rank)==slot && !chain.read(200));
   chain.frame(3061,2.39f,2.42f,600,600);
   chain.frame(3061,2.71f,2.73f,900);
   assert(chain.read(900)==-2 && chain.lastSlot==slot);
   chain.frame(3061,3.09f,3.12f,1300);
   chain.frame(8604,0,.016f,1316);
   chain.frame(3075,0,.01f,2000);
   assert(chain.lastSlot==slot && number(1,740040)==9);
   assert(number(1,740040+previous-(previous>slot))==(previous==7?2:previous));
   assert(chain.lastSlot==previous);
  }
 }
 chain={};
 for(int dance:{3061,3075}){
  Chain v;
  const int shifted[]={2,4,1,3};
  float end=dance==3061?3.1f:1.9f;
  for(int n=0;n<=6;n++){
   assert(v.deflects==(std::min)(n,4));
   for(int previous=0;previous<=10;previous++){
    for(int rank=1;rank<=(previous?9:10);rank++){
     chain=v;chain.lastSlot=previous;
     int slot=rank+(previous && rank>=previous);
     int expected=slot>=7 && slot<7+n?shifted[slot-7]:slot;
     assert(number(1,740040+rank)==expected && chain.lastSlot==slot);
    }
   }
   auto now=1000+n*5000;
   v.frame(dance,0,.01f,now);
   v.frame(dance,end-.01f,end+.01f,now+3100);
   v.frame(n%2?8604:8605,0,.016f,now+3116);
   v.frame(dance,end+.01f,end+.03f,now+3120);
   v.frame(8604,0,.016f,now+3130);
  }
  v={};assert(!v.deflects && !v.lastSlot);
 }
 chain={};
 puts("Ordered 7/8/9/10 migration, physical exclusions, duplicate deflect and cap passed");
 for(int fps:{30,60,90,120})for(int dance:{3061,3075}){
  float offset=dance==3075?1.2f:0.f;
  Chain v;
  for(int mask=0;mask<4;mask++){
   int decisions=0;
   for(int i=0;i<fps*4;i++){
    float a=float(i)/fps,b=float(i+1)/fps;
    auto now=1000+i*1000/fps;
    float t=b+offset;
    bool attack=((mask&1) && t>=1.9f && t<2.17f) || ((mask&2) && t>=2.4f && t<2.45f);
    v.frame(dance,a,b,now,attack?now:999);
    if(v.stage){
     float point=decisions?2.719f:59.f/30;
     assert(a+offset<=point+.0001f && t>=point-.0001f);
     assert(v.stage==((decisions && (mask&2))?-2:3061));
     v.stage=0;decisions++;
    }
   }
   assert(decisions==2);
  }
  v={};assert(!v.lastSlot);
  v.frame(dance,2.f-offset,2.03f-offset,100);
  assert(!v.parryDance(115) && !v.keepAttack(115));
  v.frame(dance,2.15f-offset,2.18f-offset,250);
  assert(!v.read(251));
  v.frame(dance,2.38f-offset,2.4f-offset,500);
  assert(v.parryDance(515) && v.keepAttack(515)==3061);
  v.frame(dance,2.71f-offset,2.73f-offset,800);
  assert(v.read(801)==-2 && !v.parryDance(801));
 }
 puts("Dance one-draw exclusion, immediate third decision and fourth counter passed");
 c.frame(3061,1.95f,1.966f,10);assert(!c.read(11));
 c.frame(3061,1.966f,59.f/30,20,20);assert(c.read(21)==3061);
 c.frame(3061,2.27f,2.3f,30);c.frame(8604,0,.016f,46);assert(!c.settled);
 c.frame(3061,3.09f,3.11f,100);c.frame(8601,0,.016f,116);assert(!c.settled);
 c.frame(3061,3.09f,3.11f,200);c.frame(8604,0,.016f,216);assert(c.settled);
 c.frame(5202,0,.016f,500);c.frame(3061,0,.016f,800);
 c.frame(3061,2.70f,2.718f,2999);assert(!c.read(2999));
 c.frame(3061,2.718f,2.719f,3000);assert(c.read(3005)==3061 && !c.read(3200));
 c.frame(3061,2.99f,3.01f,3300);assert(!c.read(3301));
 c.frame(3061,0,.016f,5000);c.frame(3061,2.71f,2.73f,7500);assert(c.read(7505)==3061);
 c.frame(3080,1.66f,1.68f,9500);assert(c.read(9501)==3080);
 FILE* f=fopen("../../../EmmaCombat.csv","r");
 if(f){
  char line[512];int id;long long us;float a,b;
  c={}; Recovery replay;int blocks=0,stages[4]={},starts=0,costs=0;
  while(fgets(line,sizeof line,f)){
   if(line[0]=='#'){c={};replay={};stages[1]=stages[2]=stages[3]=0;}
   if(sscanf(line,"%lld,%*d,FRAME,id=%d;a=%f;b=%f",&us,&id,&a,&b)!=4)continue;
   c.frame(id,a,b,us/1000);
   if(c.lastBlocked){blocks++;c.lastBlocked=false;}
   int before=(a<.001f || b+.001f<replay.previous)?0:replay.paid;
   auto gain=replay.advance(id,a,b,us/1000,8971,1000);
   if(id==20160 && a<.001f && b>a)++starts;
   if(gain.hp<0)++costs;
   if(id==3040 && b>a)for(int j=before+1;j<=replay.paid;++j)++stages[j];
  }
  printf("20160 replay starts=%d costs=%d\n",starts,costs);
  printf("Guarded finals=%d, latest session stages=%d/%d/%d\n",blocks,stages[1],stages[2],stages[3]);
  fclose(f);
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
 assert(net.hp==-290 && net.sp==-290 && overlap.pulses==1);
 puts("20160 petal timing at 30/60/90/120 fps and concurrent regen passed");
 {
  Recovery v;
  auto first=v.advance(3040,0,.168f,168,1000,500);
  assert(first.hp==50 && first.sp==50);
  auto second=v.advance(3040,.168f,2.056f,2056,1000,500);
  assert(!second.hp && second.sp==100);
  auto interrupted=v.advance(3040,2.056f,2.215f,2215,1000,500);
  assert(!interrupted.hp && !interrupted.sp && v.pulses==30);
  assert(!v.advance(8010,0,.02f,3000,1000,500).hp && v.pulses==30 && !v.cooling(3000));
  auto restart=v.advance(3040,0,2.1f,5100,1000,500);
  assert(restart.hp==50 && restart.sp==150);
  auto finish=v.advance(3040,2.1f,2.216f,5216,1000,500);
  assert(finish.hp==100 && !finish.sp && !v.pulses && v.cooling(5216));
  for(int j=1;j<=30;++j){
   for(int i=1;i<10;++i){
    auto idle=v.advance(3000,0,.01f,5216+(j-1)*2000+200*i,1000,500);
    assert(!idle.hp && !idle.sp);
   }
   auto pulse=v.advance(3000,0,.01f,5216+2000*j,1000,500);
   assert(pulse.hp==10 && pulse.sp==10 && v.pulses==j);
  }
 }
 puts("3040 native cues, interruption, restart and 60s regen passed");
 for(int fps:{30,60,90,120}){
  Recovery r;int hp=0,sp=0;
  for(int i=1;i<=fps*3;i++){
   float a=float(i-1)/fps,b=float(i)/fps;
   auto x=r.advance(3040,a,b,i*1000/fps,8971,1377);
   hp+=x.hp;sp+=x.sp;
   bool first=i*1000>=168*fps,second=i*1000>=2056*fps,finished=i*1000>=2216*fps;
   assert(hp==(first?8971*5/100:0)+(finished?8971*10/100:0));
   assert(sp==(first?1377*10/100:0)+(second?1377*20/100:0));
   auto duplicate=r.advance(3040,a,b,i*1000/fps,8971,1377);
   assert(!duplicate.hp && !duplicate.sp);
   assert(r.pulses==(finished?0:30));
  }
  assert(r.cooling(3000) && r.cooling(3999) && !r.cooling(4000));
  int origin=((2216*fps+999)/1000)*1000/fps;
  for(int i=1;i<=6400;i++){
   auto x=r.advance(3000,0,.01f,3000+10*i,8971,1377);
   int elapsed=3000+10*i-origin;
   assert((x.hp>0)==(elapsed%2000<10 && elapsed/2000<=30));
   assert((x.hp>0)==(x.sp>0));
   auto overlay=r.advance(41010,0,.01f,3000+10*i,8971,1377);
   assert(!overlay.hp && !overlay.sp);
   hp+=x.hp;sp+=x.sp;
  }
  assert(r.pulses==30 && hp==8971*5/100+8971*10/100+8971*30/100);
  assert(sp==1377*10/100+1377*20/100+1377*60/100);
 }
 Recovery r;
 assert(r.advance(3040,0,1,1000,1000,500).hp==50);
 assert(!r.advance(8010,0,.1f,1100,1000,500).hp && r.pulses==30);
 r.advance(3040,0,2.99999f,4200,1000,500);
 assert(!r.pulses && r.paid==3);
 Recovery skipped;
 auto total=skipped.advance(3040,0,3,3000,1000,500);
 assert(total.hp==150 && total.sp==150);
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
  assert(v.lastBlocked==(id>=8704) && v.settled && !v.lastSlot && v.deflects==(id<8704));
  Chain w;w.frame(dance,t-.8f,t-.7f,1000);w.frame(id,0,.016f,1017);assert(!w.lastBlocked);
 }
 chain={};breathUntil=0;pendingBreath={};updateBreathPosture(79,100);
 number(1,740071);assert(number(1,740084)==4);
 pendingBreath.frame(1);number(1,740071);assert(number(1,740084)==0);
 number(1,740072);assert(number(1,740070)==1);assert(number(1,740070)==0);
 pendingBreath.frame(1);forceBreath(5,GetTickCount64(),false);assert(number(1,740084)==5);
 puts("3 stages, HP/SP, 30 ticks, interrupts, collapse and guarded final hit passed");
 for(int id:{5201,5202,5203}){
  Chain state;state.frame(id,0,.01f,100);
  state.frame(id,.49f,.61f,200);assert(state.read(220)==id);
 }
 puts("30 ticks, overwrite, pause, HP cap, death and step routes passed");
}
static void sixTest(){
 Standoff idle;
 assert(!idle.poll(1,1000,0) && !idle.poll(1,1999,0));
 assert(idle.poll(1,2000,0)==60 && idle.poll(1,3000,0)==60);
 assert(!idle.poll(2,3700,3500) && !idle.poll(2,4199,3500));
 assert(idle.poll(2,4200,3500)==80 && idle.poll(2,4900,3500)==80);
 assert(!idle.poll(0,5600,0) && !idle.poll(2,6000,0));
 assert(idle.poll(2,6700,0)==80);
 recovery={};breathUntil=0;chain={};pendingBreath={};
 for(int sp:{799,800,801,1000}){
  updateBreathPosture(799,1000);
  number(1,740081);assert(pendingBreath.reason==1);
  updateBreathPosture(sp,1000);
  assert(number(1,740073)==(sp>=800?1.f:0.f));
  assert(number(1,740085)==(sp<800?1.f:0.f));
  if(sp>=800){
   assert(!pendingBreath.reason);
   number(1,740072);assert(!number(1,740070));
   number(1,740082);forceBreath(5,GetTickCount64(),false);
   assert(!pendingBreath.reason && !number(1,740084));
   updateBreathPosture(799,1000);assert(!number(1,740085));
  }
  pendingBreath={};
 }
 number(1,740083);assert(!pendingBreath.reason && !number(1,740098));
 puts("3040 posture threshold, pending cancellation and retired retreat passed");
 Chain c;
 c.frame(3015,.79f,.81f,10);assert(c.read(15)==-1);
 c.frame(3016,.99f,1.01f,570);assert(c.read(580)==-1);
 assert(c.takeFollow(580)==3016 && !c.takeFollow(581));
 puts("Ordinary uppercut follow-up and single consumption passed");
}

