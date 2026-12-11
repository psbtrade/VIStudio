param([string]$Base=(Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),[switch]$Restore)
$ErrorActionPreference='Stop'
function StopIfGame {if(Get-Process -Name 'larp','game_scarlett_master','darner','vodka','foxhound','victory' -ErrorAction SilentlyContinue){throw 'Ferme le jeu avant de modifier le mod.'}}
function IsX64([string]$p){if(!(Test-Path -LiteralPath $p -PathType Leaf)){return $false};$b=[IO.File]::ReadAllBytes($p);if($b.Length -lt 256 -or $b[0] -ne 77 -or $b[1] -ne 90){return $false};$o=[BitConverter]::ToInt32($b,60);return ($o -ge 64 -and $o -lt $b.Length-6 -and [BitConverter]::ToUInt32($b,$o) -eq 0x4550 -and [BitConverter]::ToUInt16($b,$o+4) -eq 0x8664)}
function NoLink([string]$p){if(Test-Path -LiteralPath $p){if((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}}}
function Atomic([string]$s,[string]$d){$tmp=$d+'.'+[guid]::NewGuid().ToString('N')+'.tmp';$bak=$tmp+'.bak';try{[IO.File]::Copy($s,$tmp,$false);if(Test-Path -LiteralPath $d){[IO.File]::Replace($tmp,$d,$bak)}else{[IO.File]::Move($tmp,$d)}}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}};if(Test-Path -LiteralPath $bak){Remove-Item -LiteralPath $bak -Force}}
try{
 $Base=[IO.Path]::GetFullPath($Base);$mods=Join-Path $Base 'Larp\mods';$rip=Join-Path $mods 'Riptide.asi';$hook=Join-Path $Base 'Larp\bin\ViceHook.dll';$oldPlace=Join-Path $mods 'VIPlaceLab.asi';$data=Join-Path $mods 'Riptide';$thumb=Join-Path $data 'thumbnails';$store=Join-Path $Base 'VI57-Riptide-backups'
 foreach($p in $Base,(Join-Path $Base 'Larp'),$mods,$rip,$hook,$oldPlace,$data,$thumb,$store){NoLink $p};StopIfGame
 if(!(IsX64 $rip) -or !(IsX64 $hook)){throw 'Riptide et ViceHook existants requis. Installer Riptide officiel depuis Construction.'}
 if($Restore){
  $b=Get-ChildItem -LiteralPath $store -Directory -ErrorAction SilentlyContinue|Where-Object {$_.Name -match '^backup-[a-f0-9]{32}$'}|Sort-Object LastWriteTime -Descending|Select-Object -First 1
  if(!$b){throw 'Aucune sauvegarde V57.'};NoLink $b.FullName
  $old=Join-Path $b.FullName 'Riptide.asi';$meta=Get-Content -LiteralPath (Join-Path $b.FullName 'state.json') -Raw|ConvertFrom-Json
  if((Get-FileHash -LiteralPath $rip).Hash -ne $meta.new -or (Get-FileHash -LiteralPath $old).Hash -ne $meta.old){throw 'Empreinte inconnue. Restauration automatique bloquee.'}
  if($meta.hadPlace -and (Test-Path -LiteralPath $oldPlace)){throw 'VIPlaceLab deja present. Aucun changement.'}
  Atomic $old $rip;if($meta.hadPlace){Atomic (Join-Path $b.FullName 'VIPlaceLab.asi') $oldPlace}
  Write-Host 'Riptide original restaure.' -ForegroundColor Green;return
 }
 # V57.1: Microsoft toolchain, explicit consent; never install Python or winget.
 function FindCompiler {
  $vs=Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
  if(Test-Path -LiteralPath $vs -PathType Leaf){
   $locations=@(& $vs -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
   foreach($location in $locations){if($location -and (Test-Path -LiteralPath (Join-Path $location 'VC\Auxiliary\Build\vcvars64.bat') -PathType Leaf)){return $location}}
  }
  foreach($edition in 'Community','Professional','Enterprise','BuildTools'){
   $location=Join-Path $env:ProgramFiles ('Microsoft Visual Studio\2022\'+$edition)
   if(Test-Path -LiteralPath (Join-Path $location 'VC\Auxiliary\Build\vcvars64.bat') -PathType Leaf){return $location}
  }
  return $null
 }
 function HasWindowsSdk {
  $kits=Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10'
  foreach($v in @(Get-ChildItem -LiteralPath (Join-Path $kits 'Include') -Directory -ErrorAction SilentlyContinue)){
   if((Test-Path -LiteralPath (Join-Path $v.FullName 'um\Windows.h')) -and (Test-Path -LiteralPath (Join-Path $kits ('Lib\'+$v.Name+'\um\x64\kernel32.lib'))) -and (Test-Path -LiteralPath (Join-Path $kits ('Lib\'+$v.Name+'\ucrt\x64\ucrt.lib')))){return $true}
  };return $false
 }
 $compiler=FindCompiler
 if(!$compiler -or !(HasWindowsSdk)){
  Write-Host 'Build Tools C++ x64/x86 et/ou SDK Windows manquant(s).' -ForegroundColor Yellow
  Write-Host 'Installation Microsoft officielle : plusieurs Go, connexion Internet et autorisation administrateur requises.'
  if((Read-Host 'Installer les composants C++ automatiquement puis compiler Riptide (O/N)') -notmatch '^[Oo]$'){return}
  if(Get-Process -Name 'vs_installer','vs_installershell','vs_buildtools' -ErrorAction SilentlyContinue){throw 'Ferme Visual Studio Installer ou termine son installation en cours, puis relance ce bouton.'}
  StopIfGame
  $setupDir=Join-Path $env:TEMP ('VI57-toolchain-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($setupDir)
  try{
   $setup=Join-Path $setupDir 'vs_buildtools.exe';[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
   Invoke-WebRequest -UseBasicParsing -Uri 'https://aka.ms/vs/17/release/vs_buildtools.exe' -OutFile $setup
   $signature=Get-AuthenticodeSignature -LiteralPath $setup
   if($signature.Status -ne 'Valid' -or !$signature.SignerCertificate -or $signature.SignerCertificate.Subject -notmatch '(?i)(^|,\s*)O=Microsoft Corporation(,|$)'){throw 'Signature Microsoft non valide : installation refusee.'}
   # Bootstrapper runs with UAC approval, not the launcher or mod installer.
   $arguments='--wait --passive --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
   $vswhere=Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
   if(Test-Path -LiteralPath $vswhere -PathType Leaf){
    $existing=@(& $vswhere -latest -products Microsoft.VisualStudio.Product.BuildTools -version '[17.0,18.0)' -property installationPath)
    if($existing.Count -gt 0 -and $existing[0]){$arguments='modify --installPath "'+$existing[0]+'" '+$arguments}
   }
   $process=Start-Process -FilePath $setup -ArgumentList $arguments -Verb RunAs -PassThru
   $process.WaitForExit();$process.Refresh();$code=$process.ExitCode;$process.Dispose()
   if($code -in 3010,1641){throw 'Installation C++ terminee : redemarre Windows puis clique de nouveau sur Riptide V57.'}
   if($code -ne 0){throw "Installation Microsoft non terminee (code $code). Riptide conserve."}
  }finally{if(Test-Path -LiteralPath $setupDir){Remove-Item -LiteralPath $setupDir -Recurse -Force -ErrorAction SilentlyContinue}}
  $compiler=FindCompiler
  if(!$compiler -or !(HasWindowsSdk)){throw 'Composants non detectes apres installation. Termine la configuration C++ x64/x86 et SDK Windows dans Visual Studio Installer. Riptide conserve.'}
 }
 Write-Host 'Compilateur x64 et SDK Windows detectes.' -ForegroundColor Green
 Write-Host 'V57 : compilation experimentale de Riptide 1.5.6. Aucun test GTA realise.'
 if((Read-Host 'Telecharger et compiler le correctif (O/N)') -notmatch '^[Oo]$'){return}
 $stage=Join-Path $env:TEMP ('VI57-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($stage)
 try{
  $zip=Join-Path $stage 'source.zip';[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
  Invoke-WebRequest -UseBasicParsing -Uri 'https://codeload.github.com/Dev-gu/Riptide/zip/aae539fdd650d60de25a70258be27c0e8875ed30' -OutFile $zip
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $archive=[IO.Compression.ZipFile]::OpenRead($zip);try{
   $total=0L;foreach($e in $archive.Entries){$total+=$e.Length;if($total -gt 300MB){throw 'Archive source trop grande'};if($e.FullName -match '(^[/\\]|[:\\]|(^|/)\.\.(/|$))'){throw 'Chemin archive invalide'};if((($e.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000){throw 'Lien archive refuse'}}
  }finally{$archive.Dispose()};[IO.Compression.ZipFile]::ExtractToDirectory($zip,$stage)
  $source=Join-Path $stage 'Riptide-aae539fdd650d60de25a70258be27c0e8875ed30'
  & (Join-Path $PSScriptRoot 'Patch-Riptide.ps1') -SourceRoot $source
  # Run upstream build outside the live launcher. Supply a newline in case build.bat pauses.
  Push-Location $source;try{cmd.exe /d /c 'echo. | call build.bat';$rc=$LASTEXITCODE}finally{Pop-Location}
  $built=Join-Path $source 'build\Riptide.asi';if($rc -ne 0 -or !(IsX64 $built)){throw 'Compilation echouee : Riptide actuel conserve.'}
  if((Get-FileHash -LiteralPath $rip).Hash -eq (Get-FileHash -LiteralPath $built).Hash){Write-Host 'Cette version est deja installee.' -ForegroundColor Green;return}
  # The build is not a game test. Replace only after explicit approval and backup.
  if((Read-Host 'Compiler OK. Installer le mod experimental et desactiver VIPlaceLab pour eviter le conflit manette (O/N)') -notmatch '^[Oo]$'){return}
  StopIfGame;[void][IO.Directory]::CreateDirectory($store);$b=Join-Path $store ('backup-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($b)
  $hadPlace=Test-Path -LiteralPath $oldPlace -PathType Leaf
  Copy-Item -LiteralPath $rip -Destination (Join-Path $b 'Riptide.asi');if($hadPlace){Copy-Item -LiteralPath $oldPlace -Destination (Join-Path $b 'VIPlaceLab.asi')}
  $oldHash=(Get-FileHash -LiteralPath $rip).Hash;$newHash=(Get-FileHash -LiteralPath $built).Hash
  @{old=$oldHash;new=$newHash;hadPlace=$hadPlace}|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $b 'state.json') -Encoding UTF8
  try{Atomic $built $rip;if((Get-FileHash -LiteralPath $rip).Hash -ne $newHash){throw 'Copie non conforme'};if($hadPlace){Remove-Item -LiteralPath $oldPlace -Force};[void][IO.Directory]::CreateDirectory($thumb)}catch{Atomic (Join-Path $b 'Riptide.asi') $rip;if($hadPlace){Atomic (Join-Path $b 'VIPlaceLab.asi') $oldPlace};throw}
  Write-Host "Riptide V57 installe. Miniatures : $thumb. Sauvegarde : $b" -ForegroundColor Green
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
