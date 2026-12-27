@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0trace\deploy.ps1" -Mode Install
pause
