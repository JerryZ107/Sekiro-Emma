@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0pauseonly\deploy.ps1" -Mode Breath45
pause

