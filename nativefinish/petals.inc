struct PetalKey { float seconds,x,z; };
#include "petalpath.inc"

// Local +Z points forward on dummy 203. Only the horizontal origin follows
// the animation. This estimate excludes the individual airborne petals.
static PetalKey petalAt(float seconds) {
 const auto end=petalKeys+sizeof(petalKeys)/sizeof(*petalKeys);
 const auto next=std::lower_bound(petalKeys,end,seconds,
  [](const PetalKey& p,float t){return p.seconds<t;});
 if(next==petalKeys)return *next;
 if(next==end)return end[-1];
 const auto& prev=next[-1];
 float t=(seconds-prev.seconds)/(next->seconds-prev.seconds);
 return {seconds,prev.x+t*(next->x-prev.x),prev.z+t*(next->z-prev.z)};
}
static void petalPosition(Ptr chr,float a,float b){
 constexpr float cue=5.f/30.f, finish=cue+petalKeys[sizeof(petalKeys)/sizeof(*petalKeys)-1].seconds;
 if(!(b>a && b>=cue && a<finish))return;
 __try {
  Ptr e=physicsOf(chr);
  if(!e){record("PETAL_MISSING,t=%.4f",b);return;}
  float x=at<float>(e+0x80),y=at<float>(e+0x84),z=at<float>(e+0x88);
  float yaw=at<float>(e+0x74);
  if(!std::isfinite(x)||!std::isfinite(y)||!std::isfinite(z)||!std::isfinite(yaw)){
   record("PETAL_INVALID,t=%.4f",b);return;
  }
  float t=(std::min)(b,finish);
  const auto local=petalAt(t-cue);
  const float c=cosf(yaw),s=sinf(yaw);
  float dx=-c*local.x-s*local.z,dz=s*local.x-c*local.z;
  record("PETAL_POS,t=%.4f;emma=%.4f/%.4f/%.4f;yaw=%.5f;centerEst=%.4f/%.4f/%.4f;localXZ=%.4f/%.4f;gapXZ=%.4f",
         t,x,y,z,yaw,x+dx,y+petalCenterHeight,z+dz,local.x,local.z,sqrtf(dx*dx+dz*dz));
  Ptr world=at<Ptr>(base+0x3D7A1E0);
  Ptr wolf=world?physicsOf(at<Ptr>(world+0x88)):0;
  if(wolf){
   float wx=at<float>(wolf+0x80),wz=at<float>(wolf+0x88);
   if(std::isfinite(wx)&&std::isfinite(wz))
    record("PETAL_WOLF,t=%.4f;wolfXZ=%.4f/%.4f;range=%.4f",t,wx,wz,hypotf(wx-x,wz-z));
  }
 }__except(EXCEPTION_EXECUTE_HANDLER){record("PETAL_MISSING,t=%.4f",b);}
}
