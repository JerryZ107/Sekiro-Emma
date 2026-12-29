// The startup/flush worker owns the stream. Hooks only enqueue records.
static constexpr size_t logLimit=5*1024*1024;
static std::atomic<bool> logging{false};
static FILE* logfile=nullptr;
static wchar_t logPath[MAX_PATH],previousLog[MAX_PATH];
static char sessionHeader[192];
static size_t logBytes=0;

static void closeCombatLog(){
 logging=false;
 if(logfile)fclose(logfile);
 logfile=nullptr;
 logBytes=0;
}

static bool writeSessionHeader(){
 if(!logfile || fputs(sessionHeader,logfile)<0 || fflush(logfile)){
  closeCombatLog();
  return false;
 }
 logBytes+=strlen(sessionHeader);
 return true;
}

static bool rotateCombatLog(){
 // Keep producers active during a normal rollover. Never append past the limit
 // if a viewer has locked either file. Retry on the next game launch.
 bool closed=fclose(logfile)==0;
 logfile=nullptr;
 logBytes=0;
 if(closed && MoveFileExW(logPath,previousLog,MOVEFILE_REPLACE_EXISTING))
  logfile=_wfsopen(logPath,L"wb",_SH_DENYWR);
 return writeSessionHeader();
}

static void openCombatLog(const wchar_t* executable){
 detailed=false;
 wcscpy_s(logPath,executable);
 auto name=wcsrchr(logPath,L'\\');
 if(!name)return;
 ++name;
 size_t room=MAX_PATH-(name-logPath);
 if(room<sizeof(L"EmmaCombat.csv.1")/sizeof(wchar_t))return;
 wcscpy_s(name,room,L"EmmaDebug.flag");
 DWORD flags=GetFileAttributesW(logPath);
 wcscpy_s(name,room,L"EmmaCombat.csv");
 wcscpy_s(previousLog,logPath);
 wcscat_s(previousLog,L".1");
 logfile=_wfsopen(logPath,L"ab",_SH_DENYWR);
 if(!logfile)return;
 auto size=_fseeki64(logfile,0,SEEK_END)==0?_ftelli64(logfile):-1;
 if(size<0){closeCombatLog();return;}
 if(size>logLimit){
  // A pre-limit installation may have a much larger file. Don't archive it.
  closeCombatLog();
  logfile=_wfsopen(logPath,L"wb",_SH_DENYWR);
  if(!logfile)return;
 }else logBytes=size_t(size);
 bool debug=flags!=INVALID_FILE_ATTRIBUTES && !(flags&FILE_ATTRIBUTE_DIRECTORY);
 SYSTEMTIME time;GetLocalTime(&time);
 sprintf_s(sessionHeader,"# session %04u-%02u-%02u %02u:%02u:%02u.%03u pid=%lu base=%p mode=%s\r\nus,thread,event,details\r\n",
           time.wYear,time.wMonth,time.wDay,time.wHour,time.wMinute,time.wSecond,time.wMilliseconds,
           GetCurrentProcessId(),(void*)base,debug?"debug":"key");
 // The same start time must accompany relative timestamps in each part.
 bool ready=logBytes+strlen(sessionHeader)>logLimit ? rotateCombatLog() : writeSessionHeader();
 detailed=ready && debug;
 logging=ready;
}
