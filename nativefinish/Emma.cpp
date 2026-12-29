#include <windows.h>
#include <cstdio>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <cassert>
#include "MinHook.h"

#include <atomic>
static std::atomic<ULONGLONG> breathUntil{},sheathUntil{},wolfStrike{};
struct Cursor {uint32_t type,pad; const void *params; float from,to; unsigned char begin,finish;};
using Next=void*(*)(void*,float,float,Cursor*);
static Next original;
static uintptr_t base;
#include "trace.inc"
static void* next(void* anim,float a,float b,Cursor* c){
 void* result=original(anim,a,b,c);
 if(result)inspectEvent(c);
 return result;
}
#include "init.inc"
#ifdef TEST_EMMA
#include "test.inc"
int main(){
 traceTest();chainTest();recoveryTest();sixTest();
}
#else
BOOL WINAPI DllMain(HINSTANCE h,DWORD reason,LPVOID){
 if(reason==DLL_PROCESS_ATTACH){DisableThreadLibraryCalls(h);HANDLE worker=CreateThread(nullptr,0,init,nullptr,0,nullptr);if(worker)CloseHandle(worker);}
 return TRUE;
}
#endif




