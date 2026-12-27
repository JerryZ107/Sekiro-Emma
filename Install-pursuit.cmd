@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0pursuit\deploy.ps1" -Mode Install
pause
