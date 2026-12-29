#include <windows.h>
#include <cstdio>
#include "startup.inc"

int wmain(int argc,wchar_t** argv){
 if(argc!=2)return 2;
 std::wstring root=std::wstring(argv[1])+L"\\";
 return cachedStartup(root.c_str())?0:1;
}
