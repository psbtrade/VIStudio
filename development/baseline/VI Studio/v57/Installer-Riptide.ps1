param([string]$Base=(Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),[switch]$Restore)
$ErrorActionPreference='Stop'
$Base=[IO.Path]::GetFullPath($Base)
$ps=Join-Path $PSHOME 'powershell.exe'
function Run-Method([string]$name,[switch]$Back){
 $script=Join-Path $PSScriptRoot $name
 if(!(Test-Path -LiteralPath $script -PathType Leaf)){throw ('Script absent : '+$name)}
 $arguments=@('-NoLogo','-NoProfile','-ExecutionPolicy','Bypass','-File',$script,'-Base',$Base)
 if($Back){$arguments+='-Restore'}
 & $ps @arguments
 if($LASTEXITCODE -ne 0){Write-Host ('Operation interrompue (code '+$LASTEXITCODE+'). Consulter le message ci-dessus.') -ForegroundColor Yellow}
}
try{
 if($Restore){Run-Method 'Installer-Precompile.ps1' -Back;return}
 while($true){
  Write-Host ''
  Write-Host 'VI STUDIO - RIPTIDE V58' -ForegroundColor Cyan
  Write-Host '1. GitHub psbtrade - telecharger le mod precompile (sans compilateur)'
  Write-Host '2. PC - compiler et installer (Visual C++ deja installe)'
  Write-Host '3. Restaurer le mod precedent'
  Write-Host '0. Quitter'
  $choice=Read-Host 'Choix'
  switch($choice){
   '1' {Run-Method 'Installer-Riptide-GitHub.ps1'}
   '2' {Run-Method 'Installer-Riptide-Local.ps1'}
   '3' {Run-Method 'Installer-Precompile.ps1' -Back}
   '0' {return}
   default {Write-Host 'Choisis 1, 2, 3 ou 0.'}
  }
 }
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
