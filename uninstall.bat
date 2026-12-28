@echo off
rem Optional: drag the Aragami game folder onto this file.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0patcher.ps1" -Action uninstall -GameDir "%~1"
pause
