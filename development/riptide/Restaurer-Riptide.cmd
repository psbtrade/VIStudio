@echo off
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Installer-Precompile.ps1" -Restore
pause
