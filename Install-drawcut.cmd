@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0drawcut\deploy.ps1" -Mode Install
pause

