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

// Called on the existing worker, outside DllMain and before combat initialization.
static bool checkResources(){
 wchar_t path[MAX_PATH];
 DWORD length=GetModuleFileNameW(nullptr,path,MAX_PATH);
 if(!length||length>=MAX_PATH-32)return false;
 auto name=wcsrchr(path,L'\\');
 if(!name)return false;
 name[1]=0;
 if(!loadPrevious(path)){
  MessageBoxW(nullptr,L"Failed to load a previous mod. Check Emma-data\\chain.txt.",L"\u4fee\u7f57\u65a9\u00b7\u5176\u4e00",MB_ICONERROR);
  return false;
 }
 wcscpy_s(name+1,32,L"Emma-data\\Emma.exe");
 wchar_t args[]=L"Emma.exe startup";
 STARTUPINFOW si={sizeof(si)};
 PROCESS_INFORMATION process={};
 if(CreateProcessW(path,args,nullptr,nullptr,FALSE,CREATE_NO_WINDOW,nullptr,nullptr,&si,&process)){
  CloseHandle(process.hThread);
  WaitForSingleObject(process.hProcess,INFINITE);
  DWORD result=1;
  GetExitCodeProcess(process.hProcess,&result);
  CloseHandle(process.hProcess);
  return result==0;
 }
 MessageBoxW(nullptr,L"Emma-data\\Emma.exe is unavailable. Run Emma-Setup.exe again.",L"\u4fee\u7f57\u65a9\u00b7\u5176\u4e00",MB_ICONERROR);
 return false;
}
