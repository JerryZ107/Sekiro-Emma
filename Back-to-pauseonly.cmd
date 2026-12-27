@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0confirm\deploy.ps1" -Mode PauseOnly
pause

