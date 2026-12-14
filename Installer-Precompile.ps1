param([string]$Base='',[switch]$Restore)
$ErrorActionPreference='Stop'
function StopIfGame {if(Get-Process -Name 'larp','game_scarlett_master','darner','vodka','foxhound','victory' -ErrorAction SilentlyContinue){throw 'Ferme le jeu avant de modifier le mod.'}}
function IsX64([string]$p){if(!(Test-Path -LiteralPath $p -PathType Leaf)){return $false};$b=[IO.File]::ReadAllBytes($p);if($b.Length -lt 256 -or $b[0] -ne 77 -or $b[1] -ne 90){return $false};$o=[BitConverter]::ToInt32($b,60);return ($o -ge 64 -and $o -lt $b.Length-6 -and [BitConverter]::ToUInt32($b,$o) -eq 0x4550 -and [BitConverter]::ToUInt16($b,$o+4) -eq 0x8664)}
function NoLink([string]$p){if(Test-Path -LiteralPath $p){if((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}}}
function Atomic([string]$s,[string]$d){$tmp=$d+'.'+[guid]::NewGuid().ToString('N')+'.tmp';$bak=$tmp+'.bak';try{[IO.File]::Copy($s,$tmp,$false);if(Test-Path -LiteralPath $d){[IO.File]::Replace($tmp,$d,$bak)}else{[IO.File]::Move($tmp,$d)}}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}};if(Test-Path -LiteralPath $bak){Remove-Item -LiteralPath $bak -Force}}
try{
 if(!$Base){Add-Type -AssemblyName System.Windows.Forms; $dlg=New-Object Windows.Forms.FolderBrowserDialog; $dlg.Description='Selectionne le dossier NEW LAUNCHER'; if($dlg.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){return}; $Base=$dlg.SelectedPath}; $Base=[IO.Path]::GetFullPath($Base);$mods=Join-Path $Base 'Larp\mods';$rip=Join-Path $mods 'Riptide.asi';$hook=Join-Path $Base 'Larp\bin\ViceHook.dll';$oldPlace=Join-Path $mods 'VIPlaceLab.asi';$data=Join-Path $mods 'Riptide';$thumb=Join-Path $data 'thumbnails';$store=Join-Path $Base 'VI57-Riptide-backups'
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
 $built=Join-Path $PSScriptRoot 'Riptide.asi'
 $hashFile=Join-Path $PSScriptRoot 'Riptide.sha256'
 if(!(IsX64 $built) -or !(Test-Path -LiteralPath $hashFile)){throw 'Binaire compile ou empreinte manquante.'}
 $expected=(Get-Content -LiteralPath $hashFile -Raw).Trim()
 if($expected -notmatch '^[A-Fa-f0-9]{64}$' -or (Get-FileHash -LiteralPath $built -Algorithm SHA256).Hash -ne $expected){throw 'Empreinte invalide.'}
  # The build is not a game test. Replace only after explicit approval and backup.
  if((Read-Host 'Binaire GitHub verifie. Installer le mod experimental et desactiver VIPlaceLab pour eviter le conflit manette (O/N)') -notmatch '^[Oo]$'){return}
  StopIfGame;[void][IO.Directory]::CreateDirectory($store);$b=Join-Path $store ('backup-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($b)
  $hadPlace=Test-Path -LiteralPath $oldPlace -PathType Leaf
  Copy-Item -LiteralPath $rip -Destination (Join-Path $b 'Riptide.asi');if($hadPlace){Copy-Item -LiteralPath $oldPlace -Destination (Join-Path $b 'VIPlaceLab.asi')}
  $oldHash=(Get-FileHash -LiteralPath $rip).Hash;$newHash=(Get-FileHash -LiteralPath $built).Hash
  @{old=$oldHash;new=$newHash;hadPlace=$hadPlace}|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $b 'state.json') -Encoding UTF8
  try{Atomic $built $rip;if((Get-FileHash -LiteralPath $rip).Hash -ne $newHash){throw 'Copie non conforme'};if($hadPlace){Remove-Item -LiteralPath $oldPlace -Force};[void][IO.Directory]::CreateDirectory($thumb)}catch{Atomic (Join-Path $b 'Riptide.asi') $rip;if($hadPlace){Atomic (Join-Path $b 'VIPlaceLab.asi') $oldPlace};throw}
  Write-Host "Riptide V57 installe. Miniatures : $thumb. Sauvegarde : $b" -ForegroundColor Green
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
