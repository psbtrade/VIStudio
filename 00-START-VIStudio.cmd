@echo off
setlocal
set "APP=%~dp0launcher"
if not exist "%APP%\VI Studio.exe" set "APP=%~dp0VIStudio"
if not exist "%APP%\VI Studio.exe" goto missing
if not exist "%APP%\VI Studio\hub-embedded.ps1" goto missing
if not exist "%APP%\studio-bootstrap.ps1" goto missing
start "" /D "%APP%" "%APP%\VI Studio.exe"
if errorlevel 1 goto missing
exit /b 0
:missing
echo FR: Extrayez tout le ZIP dans un dossier accessible en ecriture.
echo EN: Extract the entire ZIP into a writable folder first.
pause
exit /b 1
