@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0weights\deploy.ps1" -Mode Install
pause

