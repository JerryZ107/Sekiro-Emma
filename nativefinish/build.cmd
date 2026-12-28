@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
set "MH=%USERPROFILE%\.cargo\registry\src\index.crates.io-1949cf8c6b5b557f\minhook-0.9.0\minhook"
cl /nologo /c /O2 /MT "%MH%\src\*.c" "%MH%\src\hde\hde64.c" || exit /b 1
cl /nologo /std:c++17 /O2 /MT /I"%MH%\include" /DTEST_EMMA Emma.cpp hook.obj buffer.obj trampoline.obj hde64.obj /Fe:test.exe || exit /b 1
test.exe || exit /b 1
if /i "%~1"=="setup" (
 cl /nologo /std:c++17 /O2 /MT /I"%MH%\include" /DEMMA_SETUP /LD Emma.cpp hook.obj buffer.obj trampoline.obj hde64.obj user32.lib /Fe:managed.dll || exit /b 1
 exit /b
)
cl /nologo /std:c++17 /O2 /MT /I"%MH%\include" /LD Emma.cpp hook.obj buffer.obj trampoline.obj hde64.obj /Fe:dinput8_Emma.dll
