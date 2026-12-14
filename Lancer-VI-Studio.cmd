@echo off
cd /d "%~dp0"
if not exist "%~dp0VI Studio.exe" (echo VI Studio.exe absent. & pause & exit /b 1)
start "" "%~dp0VI Studio.exe"
