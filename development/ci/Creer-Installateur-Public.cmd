@echo off
setlocal
echo VIStudio - fabricant de ZIP public (59.0.16)
echo Selectionne un dossier propre et un manifeste relu. Aucun jeu, torrent, moteur ou save.
echo Inno Setup 6 et Microsoft Defender actif sont requis.
set /p "SOURCE=Dossier launcher propre : "
set /p "MANIFEST=Chemin du manifeste TXT : "
set /p "OUTPUT=Chemin du nouveau ZIP final : "
if "%SOURCE%"=="" goto invalid
if "%MANIFEST%"=="" goto invalid
if "%OUTPUT%"=="" goto invalid
powershell.exe -NoProfile -File "%~dp0Build-ShareInstaller.ps1" -LauncherSource "%SOURCE%" -Manifest "%MANIFEST%" -OutputZip "%OUTPUT%" -PublicDistribution
if errorlevel 1 (echo Echec : consulte le message. Aucun ZIP public valide garanti.) else (echo ZIP cree. Analyse le ZIP final et teste sur un PC propre.)
pause
exit /b
:invalid
echo Trois chemins sont requis.
pause
exit /b 1
