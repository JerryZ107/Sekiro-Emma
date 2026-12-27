@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0instant\deploy.ps1" -Mode OriginalPause
pause

