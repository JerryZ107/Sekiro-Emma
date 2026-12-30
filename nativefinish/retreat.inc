struct Standoff {
 ULONGLONG since=0;
 int poll(int band,ULONGLONG now,ULONGLONG attack){
  if(!band){since=0;return 0;}
  if(!since)since=now;
  if(attack>since)since=attack;
  if(now<since || now-since<(band==1?1000:700))return 0;
  since=now;
  return band==1?60:80;
 }
};
static Standoff standoff;
static Ptr physicsOf(Ptr actor){
 Ptr bag=actor?at<Ptr>(actor+0x1ff8):0;
 return bag?at<Ptr>(bag+0x68):0;
}
static float debugRange(Ptr chr){
 __try {
  Ptr world=at<Ptr>(base+0x3D7A1E0);
  Ptr wolf=world?at<Ptr>(world+0x88):0;
  Ptr e=physicsOf(chr),p=physicsOf(wolf);
  if(!e||!p)return -1.f;
  float dx=at<float>(p+0x80)-at<float>(e+0x80);
  float dz=at<float>(p+0x88)-at<float>(e+0x88);
  return sqrtf(dx*dx+dz*dz);
 }__except(EXCEPTION_EXECUTE_HANDLER){return -1.f;}
}
