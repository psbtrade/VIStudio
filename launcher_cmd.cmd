@echo off
setlocal
cd /d "%~dp0"
if not exist "%~dp0LARP-Studio.vbs" goto missing
start "" "%SystemRoot%\System32\wscript.exe" "%~dp0LARP-Studio.vbs"
exit /b
:missing
echo Correctif V24 incomplet.
pause
exit /b 1
