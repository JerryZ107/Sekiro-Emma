struct Retreat {
 float px=0,pz=0,range=0;
 ULONGLONG last=0,outward=0;
 bool used=false;
 void sample(float x,float z,float ex,float ez,float ix,float iz,ULONGLONG now){
  float dx=x-ex,dz=z-ez,d=sqrtf(dx*dx+dz*dz);
  if(!std::isfinite(d)||!std::isfinite(ix)||!std::isfinite(iz)||d<.1f||d>150){*this={};return;}
  if(last && now-last<32)return;
  if(!last || now-last>200){*this={};}
  else {
   float mx=x-px,mz=z-pz,travel=sqrtf(mx*mx+mz*mz);
   float radial=(mx*dx+mz*dz)/d;
   float intent=(ix*dx+iz*dz)/d;
   if(travel>1.8f){*this={};}
   else if(intent>.12f && radial>.012f && radial>.25f*travel && d>range+.005f){
    if(now-outward>240)used=false;
    outward=now;
   }else if(now-outward>240 || radial<-.045f){used=false;outward=0;}
  }
  px=x;pz=z;range=d;last=now;
 }
 bool take(ULONGLONG now){
  if(used||!outward||now-outward>90)return false;
  used=true;return true;
 }
};
static Retreat retreat;
static Ptr physicsOf(Ptr actor){
 Ptr bag=actor?at<Ptr>(actor+0x1ff8):0;
 return bag?at<Ptr>(bag+0x68):0;
}
static void sampleRetreat(Ptr chr,ULONGLONG now){
 if(retreat.last && now-retreat.last<32)return;
 __try {
  Ptr world=at<Ptr>(base+0x3D7A1E0);
  Ptr wolf=world?at<Ptr>(world+0x88):0;
  Ptr e=physicsOf(chr),p=physicsOf(wolf),m=wolf?at<Ptr>(wolf+0x58):0;
  if(!e||!p||!m){retreat={};return;}
  retreat.sample(at<float>(p+0x80),at<float>(p+0x88),at<float>(e+0x80),at<float>(e+0x88),
                 at<float>(m+0x380),at<float>(m+0x388),now);
 }__except(EXCEPTION_EXECUTE_HANDLER){retreat={};}
}
