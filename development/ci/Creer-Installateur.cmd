@echo off
setlocal
echo VIStudio - fabricant de ZIP prive
echo Utilise uniquement une distribution propre du launcher, sans jeu ni donnees personnelles.
set /p "SOURCE=Dossier launcher propre : "
set /p "MANIFEST=Chemin du manifeste TXT : "
set /p "OUTPUT=Chemin du nouveau ZIP final : "
set /p "SAVE=ZIP de progression facultatif (Entree pour ignorer) : "
if "%SAVE%"=="" (
 powershell.exe -NoProfile -File "%~dp0Build-ShareInstaller.ps1" -LauncherSource "%SOURCE%" -Manifest "%MANIFEST%" -OutputZip "%OUTPUT%"
) else (
 powershell.exe -NoProfile -File "%~dp0Build-ShareInstaller.ps1" -LauncherSource "%SOURCE%" -Manifest "%MANIFEST%" -OutputZip "%OUTPUT%" -ProgressionZip "%SAVE%"
)
if errorlevel 1 echo Echec de la fabrication. Consulte le message.
pause
