@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0quick\deploy.ps1" -Mode Install
pause

