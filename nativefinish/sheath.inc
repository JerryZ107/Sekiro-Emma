// All state below is serialized by chainLock. Odds are in basis points.
static int sheathRoll(int size){
 static uint32_t x=uint32_t(GetTickCount64())^GetCurrentProcessId()^0x97bd4531u;
 if(!x)x=1;
 x^=x<<13;x^=x>>17;x^=x<<5;
 return int((uint64_t(x)*size)>>32);
}
struct Sheath {
 bool enabled=false,decided=false,slow=false,claimed=false;
 static constexpr int limit=3000;
 int elapsed=0,next=300,reason=0,lastAction=-1,lastId=-1;
 struct Layer {int id=0,seen=-1000;};
 Layer layers[16]{};
 int sampled=-1;
 float x=0,z=0,dx=0,dz=0;
 bool moving=false;
 void motion(float px,float pz){
  if(sampled>=0 && elapsed-sampled<65)return;
  if(sampled>=0){
   float u=px-x,v=pz-z,d=u*u+v*v;
   if(d>.0016f){
    if(!moving || u*dx+v*dz<.7071f*sqrtf(d*(dx*dx+dz*dz))){
     activity(-3,expected,maximum);
     dx=u;dz=v;
    }
    moving=true;
   }else moving=false;
  }
  x=px;z=pz;sampled=elapsed;
 }
 void animation(int id,bool start){
  if(id<=0 || !slow || reason)return;
  Layer* slot=layers;
  for(auto& layer:layers){
   if(layer.id==id){slot=&layer;break;}
   if(layer.seen<slot->seen)slot=&layer;
  }
  bool fresh=slot->id!=id || elapsed-slot->seen>100;
  *slot={id,elapsed};
  if(start && fresh)activity(id,expected,maximum);
 }
 int expected=-1,maximum=0;
 static float point(int id){return (id==3060?54.f:50.f)/30;}
 static float close(int id){return (id==3060?66.f:62.f)/30+3.f;}
 static int longOdds(int sp,int cap){
  return cap>0?8500-int(7500LL*std::clamp(sp,0,cap)/cap):0;
 }
 int odds(int sp,int cap,bool action)const{
  double f=cap>0?double(std::clamp(sp,0,cap))/cap:0;
  return 20+int(80*f*f)+30*(elapsed/300)+(action?200:0);
 }
 void decide(int id,int sp,int cap,int roll){
  if(decided)return;
  decided=true;
  int chance=longOdds(sp,cap);
  slow=roll<chance;
  expected=sp;maximum=cap;
  record("SHEATH,source=%d;long=%d;bp=%d;roll=%d;limit=%d;sp=%d;cap=%d",id,int(slow),chance,roll,limit,sp,cap);
 }
 void card(bool action,int sp,int cap,int roll){
  int bp=odds(sp,cap,action);
  if(roll<bp)reason=action?2:1;
  if(detailed || reason)record("CARD,ms=%d;action=%d;bp=%d;roll=%d;reason=%d",elapsed,int(action),bp,roll,reason);
 }
 void activity(int id,int sp,int cap){
  if(!slow || reason || cap<=0 || sp<0)return;
  // Merge simultaneous animation layers, item interrupts and locomotion edges.
  if(lastAction>=0 && elapsed-lastAction<120)return;
  lastAction=elapsed;lastId=id;
  if(detailed)record("WOLF_ACTION,id=%d;ms=%d",id,elapsed);
  card(true,sp,cap,sheathRoll(10000));
 }
 // The animation clock freezes on pause. Each nine frames owns one
 // recovery pulse. Input-triggered cards never advance the pulse counter.
 int advance(int id,float b,int sp,int cap,int pulse,int testRoll=-1){
  if(!decided || reason)return 0;
  if(!slow){
   // Align 3019's first hit (frame 16) with the original 82/77.
   if(b>=(id==3060?66.f:61.f)/30-.00001f)reason=5;
   return 0;
  }
  elapsed=std::clamp(int((b-point(id))*1000+.01f),elapsed,limit);
  int gain=0;
  while(next<=elapsed && !reason){
   int n=next/300;
   next+=300;
   if(cap>0 && sp>=0 && sp<=cap){
    int part=int(3LL*cap*n/100-3LL*cap*(n-1)/100);
    gain+=(std::min)(part,cap-sp-gain);
    record("HOLD_SP,source=%d;tick=%d;ms=%d;before=%d;gain=%d;cap=%d",id,n,elapsed,sp,gain,cap);
   }
   if(n==10)reason=3;
   else if(cap>0)card(false,sp+gain,cap,testRoll<0?sheathRoll(10000):testRoll);
  }
  maximum=cap;
  expected=cap>0?std::clamp(sp+gain+pulse,0,cap):0;
  return gain;
 }
};
