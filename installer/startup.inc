// Mod Engine can call this export when Emma is its configured DirectInput chain.
extern "C" __declspec(dllexport) HRESULT WINAPI DirectInput8Create(
 HINSTANCE instance,DWORD version,REFIID id,void** result,IUnknown* outer){
 using Create=HRESULT (WINAPI*)(HINSTANCE,DWORD,REFIID,void**,IUnknown*);
 static Create create=[]()->Create {
  wchar_t library[MAX_PATH];
  UINT length=GetSystemDirectoryW(library,MAX_PATH);
  if(!length||length>=MAX_PATH-14)return nullptr;
  wcscat_s(library,L"\\dinput8.dll");
  HMODULE system=LoadLibraryW(library);
  return system?reinterpret_cast<Create>(GetProcAddress(system,"DirectInput8Create")):nullptr;
 }();
 return create?create(instance,version,id,result,outer):E_FAIL;
}

// Preserve an existing Mod Engine chain on standalone installations.
static bool loadPrevious(const wchar_t* root){
 wchar_t path[MAX_PATH];
 if(swprintf_s(path,L"%sEmma-data\\chain.txt",root)<0)return false;
 FILE* file=nullptr;
 if(_wfopen_s(&file,path,L"rb")!=0)return GetFileAttributesW(path)==INVALID_FILE_ATTRIBUTES;
 wchar_t lines[MAX_PATH*2+2]={};
 size_t count=fread(lines,sizeof(wchar_t),_countof(lines)-1,file);
 bool complete=feof(file)!=0;
 fclose(file);
 if(!complete||!count)return false;
 wchar_t* context=nullptr;
 for(auto item=wcstok_s(lines,L"\n",&context);item;item=wcstok_s(nullptr,L"\n",&context)){
  if(wcsstr(item,L"..")||wcschr(item,L':')||*item==L'\\'||*item==L'/')return false;
  if(wcslen(root)+wcslen(item)>=MAX_PATH)return false;
  swprintf_s(path,L"%s%s",root,item);
  if(!LoadLibraryW(path))return false;
 }
 return true;
}

// Same metadata as StartupCache.cs. Only the standard complete set can skip
// the managed helper. Extra historical mod directories force the full check.
#include <string>
static bool cachedStartup(const wchar_t* root){
 std::wstring base(root);
 auto pending=base+L"Emma-backups\\pending.xml";
 if(GetFileAttributesW(pending.c_str())!=INVALID_FILE_ATTRIBUTES)return false;
 DWORD err=GetLastError();
 if(err!=ERROR_FILE_NOT_FOUND && err!=ERROR_PATH_NOT_FOUND)return false;
 FILE* file=nullptr;
 if(_wfopen_s(&file,(base+L"Emma-data\\startup.cache").c_str(),L"rb")!=0)return false;
 wchar_t data[8192]={};
 size_t bytes=fread(data,1,sizeof(data),file);
 bool ok=feof(file) && !ferror(file) && bytes%sizeof(wchar_t)==0;
 fclose(file);
 if(!ok || bytes>=sizeof(data))return false;
 std::wstring cache(data,bytes/sizeof(wchar_t));
 if(cache.find(L'\0')!=std::wstring::npos || cache.find(L"emma-4\n")!=0)return false;
 size_t pos=7;
 auto match=[&](const std::wstring& path){
  std::wstring full=base+path;
  if(full.size()>=MAX_PATH)return false;
  for(size_t at=base.size();;at++){
   at=full.find(L'\\',at);
   DWORD attr=GetFileAttributesW(full.substr(0,at).c_str());
   if(attr!=INVALID_FILE_ATTRIBUTES && (attr&FILE_ATTRIBUTE_REPARSE_POINT))return false;
   if(at==std::wstring::npos)break;
  }
  HANDLE h=CreateFileW(full.c_str(),FILE_READ_ATTRIBUTES,FILE_SHARE_READ|FILE_SHARE_WRITE|FILE_SHARE_DELETE,
                      nullptr,OPEN_EXISTING,FILE_ATTRIBUTE_NORMAL,nullptr);
  std::wstring line=path+L"|";
  if(h==INVALID_HANDLE_VALUE){
   DWORD error=GetLastError();
   if(error!=ERROR_FILE_NOT_FOUND && error!=ERROR_PATH_NOT_FOUND)return false;
   line+=L"-";
  }else{
   FILE_BASIC_INFO info={};
   LARGE_INTEGER length={};
   bool read=GetFileInformationByHandleEx(h,FileBasicInfo,&info,sizeof(info)) && GetFileSizeEx(h,&length);
   CloseHandle(h);
   if(!read || !info.ChangeTime.QuadPart)return false;
   line+=std::to_wstring(length.QuadPart)+L"/"+std::to_wstring(info.CreationTime.QuadPart)+L"/"+
         std::to_wstring(info.LastWriteTime.QuadPart)+L"/"+std::to_wstring(info.ChangeTime.QuadPart);
  }
  line+=L"\r\n";
  if(cache.compare(pos,line.size(),line)!=0)return false;
  pos+=line.size();
  return true;
 };
 for(auto path:{L"Emma-data\\install.xml",L"Emma-data\\Emma.exe",L"dinput8_Emma.dll",L"dinput8.dll",
                L"dinput8_modengine.dll",L"modengine.ini",L"Emma-data\\chain.txt",L"Emma-data\\previous.dll",
                L"BI-Setup.exe",L"BI-install.json",L"oo2core_6_win64.dll"})
  if(!match(path))return false;
 // Merge may reorder entries after a partial repair.
 const wchar_t* tails[]={L"\\script\\aicommon.luabnd.dcx",L"\\script\\m11_01_00_00.luabnd.dcx",
                         L"\\script\\m11_02_00_00.luabnd.dcx",L"\\chr\\c7400.anibnd.dcx",L"\\chr\\c7400.behbnd.dcx",
                         L"\\sfx\\sfxbnd_commoneffects.ffxbnd.dcx",L"\\.emma-instance"};
 unsigned mask=0;
 std::wstring dir;
 while(pos<cache.size()){
  auto end=cache.find(L'|',pos);
  if(end==std::wstring::npos)return false;
  auto path=cache.substr(pos,end-pos);
  if(path.empty() || path[0]==L'\\' || path.find_first_of(L":/\r\n")!=std::wstring::npos ||
     path.find(L"..")!=std::wstring::npos)return false;
  int i=0;
  for(;i<7;++i){
   auto n=wcslen(tails[i]);
   if(path.size()<=n || path.compare(path.size()-n,n,tails[i])!=0)continue;
   if(!mask)dir=path.substr(0,path.size()-n);
   if(path!=dir+tails[i] || (mask&(1u<<i)))return false;
   mask|=1u<<i;
   break;
  }
  if(i==7 || !match(path))return false;
 }
 return mask==127;
}

static void startupLog(const wchar_t* root,const char* status){
 FILE* log=nullptr;
 if(!_wfopen_s(&log,(std::wstring(root)+L"EmmaStartup.log").c_str(),L"a")){
  SYSTEMTIME t;GetLocalTime(&t);
  fprintf(log,"%04u-%02u-%02u %02u:%02u:%02u pid=%lu %s\n",t.wYear,t.wMonth,t.wDay,t.wHour,t.wMinute,t.wSecond,GetCurrentProcessId(),status);
  fclose(log);
 }
}

// Called on the existing worker, outside DllMain and before combat initialization.
static bool checkResources(){
 static constexpr wchar_t modName[]=L"\u6740\u6b7b\u4e00\u53ea\u77e5\u66f4\u9e1f";
 wchar_t path[MAX_PATH];
 DWORD length=GetModuleFileNameW(nullptr,path,MAX_PATH);
 if(!length||length>=MAX_PATH-32)return false;
 auto name=wcsrchr(path,L'\\');
 if(!name)return false;
 name[1]=0;
 if(!loadPrevious(path)){
  MessageBoxW(nullptr,L"Failed to load a previous mod. Check Emma-data\\chain.txt.",modName,MB_ICONERROR);
  return false;
 }
 if(cachedStartup(path)){startupLog(path,"cache matched");return true;}
 startupLog(path,"full check required");
 std::wstring root(path);
 wcscpy_s(name+1,32,L"Emma-data\\Emma.exe");
 wchar_t args[]=L"Emma.exe startup";
 STARTUPINFOW si={sizeof(si)};
 PROCESS_INFORMATION process={};
 if(CreateProcessW(path,args,nullptr,nullptr,FALSE,CREATE_NO_WINDOW,nullptr,nullptr,&si,&process)){
  CloseHandle(process.hThread);
  if(WaitForSingleObject(process.hProcess,15000)!=WAIT_OBJECT_0){
   startupLog(root.c_str(),"helper timeout, combat not initialized");
   CloseHandle(process.hProcess);
   MessageBoxW(nullptr,L"Startup check timed out. Exit Sekiro and run Emma-Setup.exe.",modName,MB_ICONERROR);
   return false;
  }
  DWORD result=1;
  GetExitCodeProcess(process.hProcess,&result);
  CloseHandle(process.hProcess);
  if(result==13){startupLog(root.c_str(),"inactive folder");return false;}
  startupLog(root.c_str(),result==0?"full check passed":"full check failed");
  return result==0;
 }
 MessageBoxW(nullptr,L"Emma-data\\Emma.exe is unavailable. Run Emma-Setup.exe again.",modName,MB_ICONERROR);
 return false;
}
