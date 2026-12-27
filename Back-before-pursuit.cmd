@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0six\deploy.ps1" -Mode Previous
pause

