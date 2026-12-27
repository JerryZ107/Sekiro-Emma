@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0retreat\deploy.ps1" -Mode Install
pause

