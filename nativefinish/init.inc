template<size_t N> static bool install(const char *name,Ptr rva,const unsigned char(&sig)[N],void* fn,void** orig){
 auto p=(unsigned char*)(base+rva);
 if(memcmp(p,sig,N)!=0){
  record("INIT,%s=signature_mismatch;actual=%02x%02x%02x%02x%02x%02x",name,p[0],p[1],p[2],p[3],p[4],p[5]);return false;
 }
 auto st=MH_CreateHook(p,fn,orig);
 if(st==MH_OK)st=MH_EnableHook(p);
 record("INIT,%s=%s",name,MH_StatusToString(st));
 return st==MH_OK;
}
using Dispatch=Ptr(*)(Ptr,Cursor*);
static Dispatch normal0,extra0;
static Ptr normal(Ptr ctx,Cursor* c){inspectEvent(c);return normal0(ctx,c);}
static Ptr extra(Ptr ctx,Cursor* c){inspectEvent(c);return extra0(ctx,c);}
#ifdef EMMA_SETUP
#include "startup.inc"
#endif
static DWORD WINAPI init(void*){
#ifdef EMMA_SETUP
 if(!checkResources())return 0;
#endif
 QueryPerformanceFrequency(&freq); QueryPerformanceCounter(&startQ);
 wchar_t path[MAX_PATH]={};
 if(GetModuleFileNameW(nullptr,path,MAX_PATH)>=MAX_PATH-24)return 0;
 auto sep=wcsrchr(path,L'\\');if(!sep)return 0;
 wcscpy_s(sep+1,24,L"EmmaCombat.csv");logfile=_wfsopen(path,L"a",_SH_DENYNO);
 if(!logfile)return 0;
 SYSTEMTIME time;GetLocalTime(&time);
 base=(Ptr)GetModuleHandleW(nullptr);
 fprintf(logfile,"# session %04u-%02u-%02u %02u:%02u:%02u.%03u pid=%lu base=%p\nus,thread,event,details\n",time.wYear,time.wMonth,time.wDay,time.wHour,time.wMinute,time.wSecond,time.wMilliseconds,GetCurrentProcessId(),(void*)base);
 fflush(logfile);
 for(int i=0;i<8;++i)speeds[i]={float(i+1),float(i+1),{0,0}};
 // The loader can run before the game has finished mapping its executable code.
 Sleep(3000);
 for(int attempt=0;attempt<120;attempt++){
  bool ready=true;
  for(Ptr offset:{0xb5c920u,0x5e3f60u,0xbd64e0u,0x25e5640u}){
   MEMORY_BASIC_INFORMATION info{};
   if(!VirtualQuery((void*)(base+offset),&info,sizeof info) || info.State!=MEM_COMMIT ||
      (info.Protect&PAGE_GUARD) || !(info.Protect&(PAGE_EXECUTE_READ|PAGE_EXECUTE_READWRITE|PAGE_EXECUTE_WRITECOPY)))ready=false;
  }
  if(ready){record("INIT,ready_after_ms=%d",3000+attempt*250);break;}
  if(attempt==119){record("INIT,timeout=code_not_ready");drain();return 0;}
  Sleep(250);
 }
 auto mh=MH_Initialize();
 if(mh!=MH_OK){record("INIT,minhook=%s",MH_StatusToString(mh));drain();return 0;}
 const unsigned char tickSig[]={0x48,0x8b,0x44,0x24,0x28,0x8b,0xd1,0x48,0x85,0xc0,0x74,0x21,0x48,0x8b,0x80,0xf8};
 const unsigned char numSig[]={0x40,0x53,0x48,0x83,0xec,0x20,0x48,0x63,0xda,0xe8,0x32,0xf7,0xfd,0xff,0x83,0xfb};
 const unsigned char hpSig[]={0x48,0x89,0x5c,0x24,0x18,0x89,0x54,0x24,0x10,0x57,0x48,0x83,0xec,0x20,0x8b,0xb9};
 const unsigned char eventSig[]={0x48,0x89,0x5c,0x24,8,0x48,0x89,0x7c,0x24,0x10,0x33,0xdb,0x0f,0x28,0xe2,0x0f};
 install("frame",0xb5c920,tickSig,(void*)tick,(void**)&tick0);
 install("decision",0x5e3f60,numSig,(void*)number,(void**)&number0);
 healReady=install("hp",0xbd64e0,hpSig,(void*)setHP,(void**)&set0);
 if(!install("events",0x25e5640,eventSig,(void*)next,(void**)&original)){
  const unsigned char s1[]={0x48,0x8b,1,0xff,0x60,8},s2[]={0x48,0x8b,1,0xff,0x60,0x10};
  install("dispatch1",0x654a8c,s1,(void*)normal,(void**)&normal0);
  install("dispatch2",0xb4fd9c,s2,(void*)extra,(void**)&extra0);
 }
 for(;;){drain();Sleep(120);}
}
