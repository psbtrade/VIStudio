# Windows PowerShell 5.1; Inno Setup 6 must already be installed.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$LauncherSource,
 [Parameter(Mandatory=$true)][string]$Manifest,
 [Parameter(Mandatory=$true)][string]$OutputZip,
 [string]$ProgressionZip,
 [string]$Compiler,
 [switch]$PublicDistribution,
 [string]$Version
)
$ErrorActionPreference='Stop'
if($PublicDistribution -and $ProgressionZip){throw 'Public package cannot contain private saves.'}
Add-Type -AssemblyName System.Drawing,System.IO.Compression.FileSystem,System.IO.Compression
function Assert-NoLink([string]$p){
 $item=Get-Item -LiteralPath $p -Force
 if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}
 $dir=if($item.PSIsContainer){$item}else{$item.Directory}
 while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $($dir.FullName)"};$dir=$dir.Parent}
}
$source=(Get-Item -LiteralPath $LauncherSource).FullName.TrimEnd('\')
if(!(Test-Path -LiteralPath $source -PathType Container)){throw 'Dossier launcher invalide.'}
Assert-NoLink $source
$v=Join-Path $source 'VI Studio\v58\version.txt'
if(Test-Path -LiteralPath $v -PathType Leaf){
 $actual=(Get-Content -LiteralPath $v -Raw).Trim()
 if($actual -notmatch '^\d+\.\d+\.\d+
$output=[IO.Path]::GetFullPath($OutputZip)
if([IO.Path]::GetExtension($output) -ine '.zip' -or (Test-Path -LiteralPath $output)){throw 'Choisis un nouveau fichier ZIP.'}
Assert-NoLink (Split-Path -Parent $output)
if(!$Compiler){
 $candidates=@()
 foreach($dir in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles)){if($dir){$candidates+=Join-Path $dir 'Inno Setup 6\ISCC.exe'}}
 $Compiler=$candidates|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf}|Select-Object -First 1
}
if(!$Compiler -or !(Test-Path -LiteralPath $Compiler -PathType Leaf)){throw 'Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php, puis relance.'}
# Explicit manifest of reviewed, redistributable files only. No recursive copy of an installation.
$paths=@(Get-Content -LiteralPath $Manifest -Encoding UTF8|ForEach-Object {$_.Trim()}|Where-Object {$_ -and !$_.StartsWith('#')})
if(!$paths.Count -or $paths.Count -gt 10000){throw 'Manifeste vide ou trop grand.'}
if('VI Studio.exe' -cnotin $paths -or 'LARP-Studio.ps1' -cnotin $paths -or 'VI Studio\core.ps1' -cnotin $paths){throw 'Launcher complet manquant : VI Studio.exe, LARP-Studio.ps1 et VI Studio\core.ps1 requis.'}
if($PublicDistribution){
 foreach($required in @('VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\version.txt','VI Studio\v58\Update-Core.ps1','VI Studio\v58\Update-Studio.ps1')){
  if($required -cnotin $paths){throw "Required public launcher dependency missing from manifest: $required"}
 }
}
$work=Join-Path ([IO.Path]::GetTempPath()) ('VI-setup-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$tempZip=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 $stage=Join-Path $work 'launcher';$pack=Join-Path $work 'package'
 [void][IO.Directory]::CreateDirectory($stage);[void][IO.Directory]::CreateDirectory($pack)
 $seen=@{};$rows=New-Object 'System.Collections.Generic.List[string]'
 foreach($relative in $paths){
  if([IO.Path]::IsPathRooted($relative) -or $relative.Contains('/') -or $relative -match '[:{}";*?]' -or $relative -match '(^|\\)(\.{1,2}|)(\\|$)'){throw "Chemin non autorise : $relative"}
  if($relative -match '(?i)(^|\\)(saves|storage|data|cache|logs?|operations|sessions|credentials|secrets|\.git|\.env|Larp|engines|versions|mods)(\\|$)' -or $relative -match '(?i)(game-dir\.txt|studio\.json|settings\.json|prefs\.json|game_scarlett|\.torrent$|\.magnet$|\.rpf$|\.zip$|\.7z$|\.rar$|\.key$|\.pfx$)'){throw "Donnee personnelle, jeu, runtime ou archive exclus : $relative"}
  if($seen.ContainsKey($relative)){throw "Doublon : $relative"};$seen[$relative]=$true
  $from=[IO.Path]::GetFullPath((Join-Path $source $relative))
  if(!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $from -PathType Leaf)){throw "Fichier absent : $relative"}
  Assert-NoLink $from
  $to=Join-Path $stage $relative;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
  if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw "Copie incorrecte : $relative"}
  $parent=Split-Path -Parent $relative
  $dest=if($parent){'{app}\'+$parent}else{'{app}'}
  $rows.Add(('Source: "'+$to.Replace('{','{{')+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'))
 }
 $iconFile=Join-Path $work 'VIStudio.ico'
 $icon=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'))
 if(!$icon){throw 'Icone originale introuvable.'}
 $stream=[IO.File]::Create($iconFile);try{$icon.Save($stream)}finally{$stream.Dispose();$icon.Dispose()}
 $iss=Join-Path $work 'VIStudio.iss'
 $setup=@(
  '[Setup]',
  'AppId={{D2852478-DA51-41BA-B76A-187E008CD608}',
  'AppName=VIStudio',
  ('AppVersion='+$Version),
  'DefaultDirName={localappdata}\Programs\VIStudio',
  'DefaultGroupName=VIStudio',
  'PrivilegesRequired=lowest',
  'DisableProgramGroupPage=yes',
  'WizardStyle=modern',
  'Compression=lzma2',
  'SolidCompression=yes',
  'CloseApplications=yes',
  'RestartApplications=no',
  'UninstallDisplayIcon={app}\VI Studio.exe',
  ('SetupIconFile='+$iconFile),
  ('OutputDir='+$pack),
  'OutputBaseFilename=VIStudio-Setup',
  '[Languages]',
  'Name: "french"; MessagesFile: "compiler:Languages\French.isl"',
  '[Tasks]',
  'Name: "desktopicon"; Description: "Creer un raccourci sur le Bureau"; Flags: unchecked',
  '[Files]'
 )+@($rows.ToArray())+@(
  '[Icons]',
  'Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"',
  'Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Tasks: desktopicon',
  '[Run]',
  'Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent'
 )
 [IO.File]::WriteAllLines($iss,[string[]]$setup,[Text.UTF8Encoding]::new($true))
 & $Compiler $iss
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Compilation Inno Setup echouee.'}
 @('VIStudio - Installation Windows','1. Extrais le ZIP.','2. Lance VIStudio-Setup.exe. Ce logiciel n''est pas signe tant qu''un certificat editeur n''est pas fourni.','3. Ouvre VIStudio puis choisis une copie autorisee et compatible du jeu.','4. Si VI-Progression.zip est present, ferme le jeu, choisis le moteur compatible et utilise Importer un ZIP dans le launcher.','5. Ne publie pas la progression privee. Aucun jeu ni moteur tiers inclus.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
 if($ProgressionZip){
  Assert-NoLink $ProgressionZip
  $arc=[IO.Compression.ZipFile]::OpenRead((Get-Item -LiteralPath $ProgressionZip).FullName)
  try{
   if(!$arc.Entries.Count -or @($arc.Entries|Where-Object {$_.FullName -cnotmatch '^(saves|storage)/' -or $_.FullName -match '(^|/)\.\.(/|$)|[:\\]'}).Count){throw 'Utilise un ZIP exporte depuis VIStudio.'}
  }finally{$arc.Dispose()}
  Copy-Item -LiteralPath $ProgressionZip -Destination (Join-Path $pack 'VI-Progression.zip')
 }
 if($PublicDistribution){
  @('VIStudio - Guide rapide','1. Extrais le ZIP dans un dossier de ton choix.','2. Verifie SHA256.txt et analyse VIStudio-Setup.exe avant execution.','3. Lance le setup et ouvre VIStudio. Le logiciel est independant et non signe.','4. Dans le menu gauche, ouvre Guide d''installation. Suis les sept etapes, selectionne une copie autorisee et compatible du jeu et un moteur compatible.','5. Rejoins Community avec un pseudo.','Le jeu, les moteurs tiers et les sauvegardes ne sont pas inclus. Aucune compatibilite avec une edition officielle n''est garantie.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
  if(!(Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) -or !(Get-Command Start-MpScan -ErrorAction SilentlyContinue)){throw 'Microsoft Defender unavailable; public package not produced.'}
  $status=Get-MpComputerStatus
  if(!$status.AntivirusEnabled -or !$status.RealTimeProtectionEnabled -or $status.AntivirusSignatureAge -gt 3){throw 'Defender inactive or signatures outdated.'}
  Start-MpScan -ScanType CustomScan -ScanPath $stage -ErrorAction Stop
  Start-MpScan -ScanType CustomScan -ScanPath $pack -ErrorAction Stop
  $hits=@(Get-MpThreatDetection -ErrorAction Stop|Where-Object {($_.Resources -join ' ') -like ('*'+$work+'*')})
  if($hits.Count -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Defender detection or missing installer; publication blocked.'}
  @('Local Microsoft Defender custom scans completed without matching detections.','UTC: '+[datetime]::UtcNow.ToString('o'),'Signature: '+$status.AntivirusSignatureVersion,'No antivirus guarantees safety. Installer unsigned unless independently signed.')|Set-Content -LiteralPath (Join-Path $pack 'SECURITY.txt') -Encoding UTF8
 }
 $hashes=Get-ChildItem -LiteralPath $pack -File|ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
 $hashes|Set-Content -LiteralPath (Join-Path $pack 'SHA256.txt') -Encoding ASCII
 [IO.Compression.ZipFile]::CreateFromDirectory($pack,$tempZip)
 [IO.File]::Move($tempZip,$output)
 Write-Host "ZIP cree : $output"
}finally{if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force};if(Test-Path -LiteralPath $work){Remove-Item -LiteralPath $work -Recurse -Force}}
){throw 'Invalid installed version.'}
 if($Version -and $Version -cne $actual){throw 'Requested version differs from installed version.'}
 $Version=$actual
}elseif($PublicDistribution){throw 'Installed version file missing.'}
elseif(!$Version){$Version='59.0.17'}
if($Version -notmatch '^\d+\.\d+\.\d+
$output=[IO.Path]::GetFullPath($OutputZip)
if([IO.Path]::GetExtension($output) -ine '.zip' -or (Test-Path -LiteralPath $output)){throw 'Choisis un nouveau fichier ZIP.'}
Assert-NoLink (Split-Path -Parent $output)
if(!$Compiler){
 $candidates=@()
 foreach($dir in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles)){if($dir){$candidates+=Join-Path $dir 'Inno Setup 6\ISCC.exe'}}
 $Compiler=$candidates|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf}|Select-Object -First 1
}
if(!$Compiler -or !(Test-Path -LiteralPath $Compiler -PathType Leaf)){throw 'Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php, puis relance.'}
# Explicit manifest of reviewed, redistributable files only. No recursive copy of an installation.
$paths=@(Get-Content -LiteralPath $Manifest -Encoding UTF8|ForEach-Object {$_.Trim()}|Where-Object {$_ -and !$_.StartsWith('#')})
if(!$paths.Count -or $paths.Count -gt 10000){throw 'Manifeste vide ou trop grand.'}
if('VI Studio.exe' -cnotin $paths -or 'LARP-Studio.ps1' -cnotin $paths -or 'VI Studio\core.ps1' -cnotin $paths){throw 'Launcher complet manquant : VI Studio.exe, LARP-Studio.ps1 et VI Studio\core.ps1 requis.'}
if($PublicDistribution -and 'VI Studio\v58\version.txt' -cnotin $paths){throw 'Version file missing from public manifest.'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('VI-setup-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$tempZip=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 $stage=Join-Path $work 'launcher';$pack=Join-Path $work 'package'
 [void][IO.Directory]::CreateDirectory($stage);[void][IO.Directory]::CreateDirectory($pack)
 $seen=@{};$rows=New-Object 'System.Collections.Generic.List[string]'
 foreach($relative in $paths){
  if([IO.Path]::IsPathRooted($relative) -or $relative.Contains('/') -or $relative -match '[:{}";*?]' -or $relative -match '(^|\\)(\.{1,2}|)(\\|$)'){throw "Chemin non autorise : $relative"}
  if($relative -match '(?i)(^|\\)(saves|storage|data|cache|logs?|operations|sessions|credentials|secrets|\.git|\.env|Larp|engines|versions|mods)(\\|$)' -or $relative -match '(?i)(game-dir\.txt|studio\.json|settings\.json|prefs\.json|game_scarlett|\.torrent$|\.magnet$|\.rpf$|\.zip$|\.7z$|\.rar$|\.key$|\.pfx$)'){throw "Donnee personnelle, jeu, runtime ou archive exclus : $relative"}
  if($seen.ContainsKey($relative)){throw "Doublon : $relative"};$seen[$relative]=$true
  $from=[IO.Path]::GetFullPath((Join-Path $source $relative))
  if(!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $from -PathType Leaf)){throw "Fichier absent : $relative"}
  Assert-NoLink $from
  $to=Join-Path $stage $relative;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
  if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw "Copie incorrecte : $relative"}
  $parent=Split-Path -Parent $relative
  $dest=if($parent){'{app}\'+$parent}else{'{app}'}
  $rows.Add(('Source: "'+$to.Replace('{','{{')+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'))
 }
 $iconFile=Join-Path $work 'VIStudio.ico'
 $icon=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'))
 if(!$icon){throw 'Icone originale introuvable.'}
 $stream=[IO.File]::Create($iconFile);try{$icon.Save($stream)}finally{$stream.Dispose();$icon.Dispose()}
 $iss=Join-Path $work 'VIStudio.iss'
 $setup=@(
  '[Setup]',
  'AppId={{D2852478-DA51-41BA-B76A-187E008CD608}',
  'AppName=VIStudio',
  'AppVersion=59.0.17',
  'DefaultDirName={localappdata}\Programs\VIStudio',
  'DefaultGroupName=VIStudio',
  'PrivilegesRequired=lowest',
  'DisableProgramGroupPage=yes',
  'WizardStyle=modern',
  'Compression=lzma2',
  'SolidCompression=yes',
  'CloseApplications=yes',
  'RestartApplications=no',
  'UninstallDisplayIcon={app}\VI Studio.exe',
  ('SetupIconFile='+$iconFile),
  ('OutputDir='+$pack),
  'OutputBaseFilename=VIStudio-Setup',
  '[Languages]',
  'Name: "french"; MessagesFile: "compiler:Languages\French.isl"',
  '[Tasks]',
  'Name: "desktopicon"; Description: "Creer un raccourci sur le Bureau"; Flags: unchecked',
  '[Files]'
 )+@($rows.ToArray())+@(
  '[Icons]',
  'Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"',
  'Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Tasks: desktopicon',
  '[Run]',
  'Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent'
 )
 [IO.File]::WriteAllLines($iss,[string[]]$setup,[Text.UTF8Encoding]::new($true))
 & $Compiler $iss
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Compilation Inno Setup echouee.'}
 @('VIStudio - Installation Windows','1. Extrais le ZIP.','2. Lance VIStudio-Setup.exe. Ce logiciel n''est pas signe tant qu''un certificat editeur n''est pas fourni.','3. Ouvre VIStudio puis choisis une copie autorisee et compatible du jeu.','4. Si VI-Progression.zip est present, ferme le jeu, choisis le moteur compatible et utilise Importer un ZIP dans le launcher.','5. Ne publie pas la progression privee. Aucun jeu ni moteur tiers inclus.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
 if($ProgressionZip){
  Assert-NoLink $ProgressionZip
  $arc=[IO.Compression.ZipFile]::OpenRead((Get-Item -LiteralPath $ProgressionZip).FullName)
  try{
   if(!$arc.Entries.Count -or @($arc.Entries|Where-Object {$_.FullName -cnotmatch '^(saves|storage)/' -or $_.FullName -match '(^|/)\.\.(/|$)|[:\\]'}).Count){throw 'Utilise un ZIP exporte depuis VIStudio.'}
  }finally{$arc.Dispose()}
  Copy-Item -LiteralPath $ProgressionZip -Destination (Join-Path $pack 'VI-Progression.zip')
 }
 if($PublicDistribution){
  @('VIStudio - Guide rapide','1. Extrais le ZIP dans un dossier de ton choix.','2. Verifie SHA256.txt et analyse VIStudio-Setup.exe avant execution.','3. Lance le setup et ouvre VIStudio. Le logiciel est independant et non signe.','4. Dans le menu gauche, ouvre Guide d''installation. Suis les sept etapes, selectionne une copie autorisee et compatible du jeu et un moteur compatible.','5. Rejoins Community avec un pseudo.','Le jeu, les moteurs tiers et les sauvegardes ne sont pas inclus. Aucune compatibilite avec une edition officielle n''est garantie.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
  if(!(Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) -or !(Get-Command Start-MpScan -ErrorAction SilentlyContinue)){throw 'Microsoft Defender unavailable; public package not produced.'}
  $status=Get-MpComputerStatus
  if(!$status.AntivirusEnabled -or !$status.RealTimeProtectionEnabled -or $status.AntivirusSignatureAge -gt 3){throw 'Defender inactive or signatures outdated.'}
  Start-MpScan -ScanType CustomScan -ScanPath $stage -ErrorAction Stop
  Start-MpScan -ScanType CustomScan -ScanPath $pack -ErrorAction Stop
  $hits=@(Get-MpThreatDetection -ErrorAction Stop|Where-Object {($_.Resources -join ' ') -like ('*'+$work+'*')})
  if($hits.Count -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Defender detection or missing installer; publication blocked.'}
  @('Local Microsoft Defender custom scans completed without matching detections.','UTC: '+[datetime]::UtcNow.ToString('o'),'Signature: '+$status.AntivirusSignatureVersion,'No antivirus guarantees safety. Installer unsigned unless independently signed.')|Set-Content -LiteralPath (Join-Path $pack 'SECURITY.txt') -Encoding UTF8
 }
 $hashes=Get-ChildItem -LiteralPath $pack -File|ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
 $hashes|Set-Content -LiteralPath (Join-Path $pack 'SHA256.txt') -Encoding ASCII
 [IO.Compression.ZipFile]::CreateFromDirectory($pack,$tempZip)
 [IO.File]::Move($tempZip,$output)
 Write-Host "ZIP cree : $output"
}finally{if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force};if(Test-Path -LiteralPath $work){Remove-Item -LiteralPath $work -Recurse -Force}}
){throw 'Invalid package version.'}
$output=[IO.Path]::GetFullPath($OutputZip)
if([IO.Path]::GetExtension($output) -ine '.zip' -or (Test-Path -LiteralPath $output)){throw 'Choisis un nouveau fichier ZIP.'}
Assert-NoLink (Split-Path -Parent $output)
if(!$Compiler){
 $candidates=@()
 foreach($dir in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles)){if($dir){$candidates+=Join-Path $dir 'Inno Setup 6\ISCC.exe'}}
 $Compiler=$candidates|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf}|Select-Object -First 1
}
if(!$Compiler -or !(Test-Path -LiteralPath $Compiler -PathType Leaf)){throw 'Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php, puis relance.'}
# Explicit manifest of reviewed, redistributable files only. No recursive copy of an installation.
$paths=@(Get-Content -LiteralPath $Manifest -Encoding UTF8|ForEach-Object {$_.Trim()}|Where-Object {$_ -and !$_.StartsWith('#')})
if(!$paths.Count -or $paths.Count -gt 10000){throw 'Manifeste vide ou trop grand.'}
if('VI Studio.exe' -cnotin $paths -or 'LARP-Studio.ps1' -cnotin $paths -or 'VI Studio\core.ps1' -cnotin $paths){throw 'Launcher complet manquant : VI Studio.exe, LARP-Studio.ps1 et VI Studio\core.ps1 requis.'}
if($PublicDistribution -and 'VI Studio\v58\version.txt' -cnotin $paths){throw 'Version file missing from public manifest.'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('VI-setup-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$tempZip=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 $stage=Join-Path $work 'launcher';$pack=Join-Path $work 'package'
 [void][IO.Directory]::CreateDirectory($stage);[void][IO.Directory]::CreateDirectory($pack)
 $seen=@{};$rows=New-Object 'System.Collections.Generic.List[string]'
 foreach($relative in $paths){
  if([IO.Path]::IsPathRooted($relative) -or $relative.Contains('/') -or $relative -match '[:{}";*?]' -or $relative -match '(^|\\)(\.{1,2}|)(\\|$)'){throw "Chemin non autorise : $relative"}
  if($relative -match '(?i)(^|\\)(saves|storage|data|cache|logs?|operations|sessions|credentials|secrets|\.git|\.env|Larp|engines|versions|mods)(\\|$)' -or $relative -match '(?i)(game-dir\.txt|studio\.json|settings\.json|prefs\.json|game_scarlett|\.torrent$|\.magnet$|\.rpf$|\.zip$|\.7z$|\.rar$|\.key$|\.pfx$)'){throw "Donnee personnelle, jeu, runtime ou archive exclus : $relative"}
  if($seen.ContainsKey($relative)){throw "Doublon : $relative"};$seen[$relative]=$true
  $from=[IO.Path]::GetFullPath((Join-Path $source $relative))
  if(!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $from -PathType Leaf)){throw "Fichier absent : $relative"}
  Assert-NoLink $from
  $to=Join-Path $stage $relative;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
  if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw "Copie incorrecte : $relative"}
  $parent=Split-Path -Parent $relative
  $dest=if($parent){'{app}\'+$parent}else{'{app}'}
  $rows.Add(('Source: "'+$to.Replace('{','{{')+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'))
 }
 $iconFile=Join-Path $work 'VIStudio.ico'
 $icon=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'))
 if(!$icon){throw 'Icone originale introuvable.'}
 $stream=[IO.File]::Create($iconFile);try{$icon.Save($stream)}finally{$stream.Dispose();$icon.Dispose()}
 $iss=Join-Path $work 'VIStudio.iss'
 $setup=@(
  '[Setup]',
  'AppId={{D2852478-DA51-41BA-B76A-187E008CD608}',
  'AppName=VIStudio',
  'AppVersion=59.0.17',
  'DefaultDirName={localappdata}\Programs\VIStudio',
  'DefaultGroupName=VIStudio',
  'PrivilegesRequired=lowest',
  'DisableProgramGroupPage=yes',
  'WizardStyle=modern',
  'Compression=lzma2',
  'SolidCompression=yes',
  'CloseApplications=yes',
  'RestartApplications=no',
  'UninstallDisplayIcon={app}\VI Studio.exe',
  ('SetupIconFile='+$iconFile),
  ('OutputDir='+$pack),
  'OutputBaseFilename=VIStudio-Setup',
  '[Languages]',
  'Name: "french"; MessagesFile: "compiler:Languages\French.isl"',
  '[Tasks]',
  'Name: "desktopicon"; Description: "Creer un raccourci sur le Bureau"; Flags: unchecked',
  '[Files]'
 )+@($rows.ToArray())+@(
  '[Icons]',
  'Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"',
  'Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Tasks: desktopicon',
  '[Run]',
  'Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent'
 )
 [IO.File]::WriteAllLines($iss,[string[]]$setup,[Text.UTF8Encoding]::new($true))
 & $Compiler $iss
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Compilation Inno Setup echouee.'}
 @('VIStudio - Installation Windows','1. Extrais le ZIP.','2. Lance VIStudio-Setup.exe. Ce logiciel n''est pas signe tant qu''un certificat editeur n''est pas fourni.','3. Ouvre VIStudio puis choisis une copie autorisee et compatible du jeu.','4. Si VI-Progression.zip est present, ferme le jeu, choisis le moteur compatible et utilise Importer un ZIP dans le launcher.','5. Ne publie pas la progression privee. Aucun jeu ni moteur tiers inclus.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
 if($ProgressionZip){
  Assert-NoLink $ProgressionZip
  $arc=[IO.Compression.ZipFile]::OpenRead((Get-Item -LiteralPath $ProgressionZip).FullName)
  try{
   if(!$arc.Entries.Count -or @($arc.Entries|Where-Object {$_.FullName -cnotmatch '^(saves|storage)/' -or $_.FullName -match '(^|/)\.\.(/|$)|[:\\]'}).Count){throw 'Utilise un ZIP exporte depuis VIStudio.'}
  }finally{$arc.Dispose()}
  Copy-Item -LiteralPath $ProgressionZip -Destination (Join-Path $pack 'VI-Progression.zip')
 }
 if($PublicDistribution){
  @('VIStudio - Guide rapide','1. Extrais le ZIP dans un dossier de ton choix.','2. Verifie SHA256.txt et analyse VIStudio-Setup.exe avant execution.','3. Lance le setup et ouvre VIStudio. Le logiciel est independant et non signe.','4. Dans le menu gauche, ouvre Guide d''installation. Suis les sept etapes, selectionne une copie autorisee et compatible du jeu et un moteur compatible.','5. Rejoins Community avec un pseudo.','Le jeu, les moteurs tiers et les sauvegardes ne sont pas inclus. Aucune compatibilite avec une edition officielle n''est garantie.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
  if(!(Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) -or !(Get-Command Start-MpScan -ErrorAction SilentlyContinue)){throw 'Microsoft Defender unavailable; public package not produced.'}
  $status=Get-MpComputerStatus
  if(!$status.AntivirusEnabled -or !$status.RealTimeProtectionEnabled -or $status.AntivirusSignatureAge -gt 3){throw 'Defender inactive or signatures outdated.'}
  Start-MpScan -ScanType CustomScan -ScanPath $stage -ErrorAction Stop
  Start-MpScan -ScanType CustomScan -ScanPath $pack -ErrorAction Stop
  $hits=@(Get-MpThreatDetection -ErrorAction Stop|Where-Object {($_.Resources -join ' ') -like ('*'+$work+'*')})
  if($hits.Count -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Defender detection or missing installer; publication blocked.'}
  @('Local Microsoft Defender custom scans completed without matching detections.','UTC: '+[datetime]::UtcNow.ToString('o'),'Signature: '+$status.AntivirusSignatureVersion,'No antivirus guarantees safety. Installer unsigned unless independently signed.')|Set-Content -LiteralPath (Join-Path $pack 'SECURITY.txt') -Encoding UTF8
 }
 $hashes=Get-ChildItem -LiteralPath $pack -File|ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
 $hashes|Set-Content -LiteralPath (Join-Path $pack 'SHA256.txt') -Encoding ASCII
 [IO.Compression.ZipFile]::CreateFromDirectory($pack,$tempZip)
 [IO.File]::Move($tempZip,$output)
 Write-Host "ZIP cree : $output"
}finally{if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force};if(Test-Path -LiteralPath $work){Remove-Item -LiteralPath $work -Recurse -Force}}
