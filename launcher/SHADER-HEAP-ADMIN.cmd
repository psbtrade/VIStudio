@echo off
setlocal
cd /d "%~dp0Larp"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "$id=[guid]::NewGuid().ToString('N'); & '.\v32-elevated.ps1' -Size 2048 -Ticket $id -Deadline ([DateTime]::UtcNow.AddMinutes(2).Ticks)"
"bin\larp.exe" nv-profile
pause
