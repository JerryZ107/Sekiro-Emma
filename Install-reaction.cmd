@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0reaction\deploy.ps1" -Mode Install
pause

