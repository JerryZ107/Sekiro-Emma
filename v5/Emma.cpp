#include <windows.h>
#include <cstdio>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <cassert>
#include "MinHook.h"

struct Vec {float x,y,z;};
struct State {
 uintptr_t player=0; Vec origin{}; float last=-1; bool fired=false;
 int step(uintptr_t id, Vec p, float from, float to) {
   bool reset=player!=id || last<0 || to<last-0.001f || from>last+0.08f;
   if(reset){origin=p;player=id;fired=false;}
   last=to;
   float x=p.x-origin.x,y=p.y-origin.y,z=p.z-origin.z;
   float d=x*x+y*y+z*z;
   if(d>16.f){origin=p;fired=false;return 0;}
   if(d>=0.04f*0.04f) fired=true;
   if(!fired||to>=1.2f||to<=from)return 0;
   // Use the measured game step to approach the release boundary without skipping the first hit.
   float dt=std::clamp(to-from,1.f/120,1.f/30);
   return std::clamp(int((1.2f-to)/dt),1,8)-1;
 }
};
struct Speed {float start,end; int pad[2];};
static Speed speeds[8];
struct Cursor {uint32_t type,pad; const void *params; float from,to; unsigned char begin,finish;};
using Next=void*(*)(void*,float,float,Cursor*);
static Next original;
static uintptr_t base;
static SRWLOCK lock=SRWLOCK_INIT;
static State state;
static FILE* logfile;
static bool wolf(uintptr_t &id,Vec &p) {
 __try {
  auto w=*(uintptr_t*)(base+0x3D7A1E0);
  if(!w || !(id=*(uintptr_t*)(w+0x88)))return false;
  auto bag=*(uintptr_t*)(id+0x1ff8);
  if(!bag)return false;
  auto physics=*(uintptr_t*)(bag+0x68);
  if(!physics)return false;
  p=*(Vec*)(physics+0x80);
  return std::isfinite(p.x)&&std::isfinite(p.y)&&std::isfinite(p.z);
 } __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
static bool marker(Cursor* c){
 __try {
  return c && c->type==608 && c->params && *(const uint64_t*)c->params==0x3f8001743f800306ULL;
 } __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
static void* next(void* anim,float a,float b,Cursor* c){
 void* result=original(anim,a,b,c);
 if(!result || !marker(c) || !(b>=0.59f&&b<1.4f&&a<=b))return result;
 Vec pos{};uintptr_t id=0;
 if(!wolf(id,pos))return result;
 AcquireSRWLockExclusive(&lock);
 bool initial=state.player!=id||state.last<0||b<state.last-0.001f;
 bool before=state.fired;float prev=state.last;
 int rate=state.step(id,pos,a,b);
 c->params=&speeds[rate];
 if(logfile && (initial||(!before&&state.fired)||c->finish||b-prev>0.045f)){
  fprintf(logfile,"3061 t=%.4f->%.4f rate=%d moved=%d end=%d xyz=%.3f %.3f %.3f\n",a,b,rate+1,int(state.fired),int(c->finish),pos.x,pos.y,pos.z);
  fflush(logfile);
 }
 ReleaseSRWLockExclusive(&lock);
 return result;
}
static DWORD WINAPI init(void*){
 wchar_t path[MAX_PATH]={};
 if(GetModuleFileNameW(nullptr,path,MAX_PATH)<MAX_PATH-24){
  auto sep=wcsrchr(path,L'\\');
  if(sep){wcscpy_s(sep+1,24,L"EmmaReaction.log");_wfopen_s(&logfile,path,L"a");}
 }
 base=(uintptr_t)GetModuleHandleW(nullptr);
 for(int i=0;i<8;++i)speeds[i]={float(i+1),float(i+1),{0,0}};
 auto target=(void*)(base+0x25e5640);
 const unsigned char prefix[]={0x48,0x89,0x5c,0x24,8,0x48,0x89,0x7c,0x24,0x10,0x33,0xdb,0x0f,0x28,0xe2,0x0f};
 bool ok=false;
 if(base==0x140000000 && !memcmp(target,prefix,sizeof prefix) && MH_Initialize()==MH_OK &&
   MH_CreateHook(target,(void*)&next,(void**)&original)==MH_OK)ok=MH_EnableHook(target)==MH_OK;
 if(logfile){fprintf(logfile,"V5 init %s\n",ok?"ready":"disabled");fflush(logfile);}
 return 0;
}
#ifdef TEST_EMMA
int main(){
 State st;
 for(int i=0;i<36;++i)assert(!st.step(1,{0,0,0},.59f+i/60.f,.6067f+i/60.f));
 for(auto p:{Vec{.05f,0,0},Vec{-.05f,0,0},Vec{0,0,.05f},Vec{0,0,-.05f},Vec{0,.05f,0}}){
 assert(!st.step(1,{0,0,0},.59f,.61f));assert(!st.step(1,{.01f,0,0},.61f,.63f));
 assert(st.step(1,p,.63f,.65f)==7);assert(st.step(1,p,.65f,.78f)==7);
 assert(!st.step(1,p,1.19f,1.21f));}
 assert(!st.step(2,{0,0,0},.65f,.67f));
 assert(!st.step(2,{100,0,0},.67f,.69f));
 puts("motion, jitter, camera-only, replay, cutoff, reload and teleport checks passed");
}
#else
BOOL WINAPI DllMain(HINSTANCE h,DWORD reason,LPVOID){
 if(reason==DLL_PROCESS_ATTACH){DisableThreadLibraryCalls(h);HANDLE worker=CreateThread(nullptr,0,init,nullptr,0,nullptr);if(worker)CloseHandle(worker);}
 return TRUE;
}
#endif
