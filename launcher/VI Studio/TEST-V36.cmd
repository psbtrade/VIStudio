@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0test-v36.ps1" > "%~dp0test-v36.log" 2>&1
set "CODE=%ERRORLEVEL%"
type "%~dp0test-v36.log"
echo Code : %CODE%
pause
exit /b %CODE%
