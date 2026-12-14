@echo off
setlocal
cd /d "%~dp0"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS%" goto missing
if not exist "%~dp0LARP-Studio.ps1" goto missing
if not exist "%~dp0studio.xaml" goto missing
if not exist "%~dp0studio-validate.ps1" goto missing
echo LARP Studio V22.2 - autotest sans lancer le jeu...
"%PS%" -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0studio-validate.ps1" -All > "%~dp0studio-console.log" 2>&1
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" goto failed
"%PS%" -NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0LARP-Studio.ps1" -SelfTest >> "%~dp0studio-console.log" 2>&1
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" (
  type "%~dp0studio-console.log"
  echo Autotest termine. Ouvre launcher_cmd.cmd.
  pause
  exit /b 0
)
:failed
echo.
echo Echec du launcher (code %RC%).
type "%~dp0studio-console.log"
if exist "%~dp0studio-startup-error.log" type "%~dp0studio-startup-error.log"
echo.
echo Envoie studio-console.log et studio-startup-error.log pour diagnostic.
pause
exit /b %RC%
:missing
echo Fichier de demarrage ou Windows PowerShell introuvable.
echo Verifie que le ZIP a ete entierement extrait.
pause
exit /b 1
