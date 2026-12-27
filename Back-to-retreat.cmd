@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0originalpause\deploy.ps1" -Mode Retreat
pause


