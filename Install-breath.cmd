@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0breath\deploy.ps1" -Mode Install
pause

