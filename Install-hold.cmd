@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0hold\deploy.ps1" -Mode Install
pause

