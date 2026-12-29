#include <windows.h>
#include <cstdio>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <cassert>
#include "MinHook.h"

#include <atomic>
#include <random>
static std::atomic<ULONGLONG> attackUntil{},guardUntil{},breathUntil{},sheathUntil{};
static std::atomic<ULONGLONG> wolfStrike{};
static void observeWolf(int id,ULONGLONG now){
 // Sword windups. Other weapons are covered by live attack events.
 if((id>=50300000&&id<=50300111)||(id>=50301000&&id<=50302111)||
    (id>=50313000&&id<=50315100))attackUntil=now+65;
 if((id>=50203000&&id<=50203007)||id==50002000||
    (id>=50002200&&id<=50002203)||id==50203300||id==50203310||id==76405010||id==76405020)guardUntil=now+65;
}
struct State {
 float last=-1; bool fired=false;
 int step(bool combat,float from,float to) {
   if(last<0 || to<last-0.001f || from>last+0.08f)fired=false;
   last=to;
   if(combat)fired=true;
   if(!fired||to>=1.2f||to<=from)return 0;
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
#include "trace.inc"
static bool marker(Cursor* c){
 __try {
  return c && c->type==608 && c->params && *(const uint64_t*)c->params==0x3f8001743f800306ULL;
 } __except(EXCEPTION_EXECUTE_HANDLER){return false;}
}
static void* next(void* anim,float a,float b,Cursor* c){
 void* result=original(anim,a,b,c);
 if(result)inspectEvent(c);
 if(!result || !marker(c) || !(b>=0.59f&&b<1.4f&&a<=b))return result;
 auto now=GetTickCount64();
 AcquireSRWLockExclusive(&lock);
 bool initial=state.last<0||b<state.last-0.001f;
 bool before=state.fired;float prev=state.last;
 int rate=state.step(now<=attackUntil.load()||now<=guardUntil.load(),a,b);
 c->params=&speeds[rate];
 if(logfile && (initial||(!before&&state.fired)||c->finish||b-prev>0.045f)){
  record("RELEASE,a=%.5f;b=%.5f;rate=%d;combat=%d",a,b,rate+1,int(state.fired));
 }
 ReleaseSRWLockExclusive(&lock);
 return result;
}
#include "init.inc"
#ifdef TEST_EMMA
#include "test.inc"
int main(){traceTest();logfile=nullptr;chainTest();recoveryTest();sixTest();
 State st;
 for(int i=0;i<36;++i)assert(!st.step(false,.59f+i/60.f,.6067f+i/60.f));
 attackUntil=guardUntil=0;
 observeWolf(110000,1000);assert(attackUntil<1000 && guardUntil<1000);
 observeWolf(50203000,1100);assert(guardUntil>=1100);
 assert(st.step(true,.59f,.61f)==7 && st.step(false,.61f,.71f)==7);
 assert(!st.step(true,1.19f,1.21f) && !st.step(false,.59f,.61f));
 observeWolf(50300020,1200);assert(attackUntil>=1200);
 puts("attack, guard, movement, cutoff and replay passed");
}
#else
BOOL WINAPI DllMain(HINSTANCE h,DWORD reason,LPVOID){
 if(reason==DLL_PROCESS_ATTACH){DisableThreadLibraryCalls(h);HANDLE worker=CreateThread(nullptr,0,init,nullptr,0,nullptr);if(worker)CloseHandle(worker);}
 return TRUE;
}
#endif




