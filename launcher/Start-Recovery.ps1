param([string]$Base)
$ErrorActionPreference='Stop'
try{
 Add-Type -AssemblyName System.Windows.Forms
 if(!$Base){
  $d=New-Object Windows.Forms.FolderBrowserDialog;$d.Description='Selectionne le dossier NEW LAUNCHER (VI Studio.exe)';$d.ShowNewFolderButton=$false
  $guess=Join-Path ([Environment]::GetFolderPath('Desktop')) 'NEW LAUNCHER';if(Test-Path -LiteralPath $guess -PathType Container){$d.SelectedPath=$guess}
  try{if($d.ShowDialog() -ne 'OK'){return};$Base=$d.SelectedPath}finally{$d.Dispose()}
 }
 $Base=[IO.Path]::GetFullPath($Base);$core=Join-Path $Base 'VI Studio\v58\Update-Core.ps1'
 if(!(Test-Path -LiteralPath $core -PathType Leaf) -or !(Test-Path -LiteralPath (Join-Path $Base 'VI Studio.exe') -PathType Leaf)){throw 'Dossier VIStudio non reconnu.'}
 . $core
 VIIdle $Base
 $temp=Join-Path ([IO.Path]::GetTempPath()) ('VIStudio-recovery-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($temp)
 try{
  Copy-Item -LiteralPath $core -Destination (Join-Path $temp 'Update-Core.ps1')
  Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Update-Recovery.ps1') -Destination (Join-Path $temp 'Update-Recovery.ps1')
  Write-Host 'Recuperation VIStudio : telechargement, sauvegarde, autotest, redemarrage.'
  & (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $temp 'Update-Recovery.ps1') -Base $Base -Recovery
  $code=$LASTEXITCODE
  if(Test-Path -LiteralPath (Join-Path $Base 'VIStudio-update.log')){Get-Content -LiteralPath (Join-Path $Base 'VIStudio-update.log') -Tail 12}
  if($code -ne 0){throw 'La mise a jour a echoue. Conserve VIStudio-update.log et les journaux selftest dans le dossier VI58-backup recent.'}
 }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue}}
}catch{Write-Host $_.Exception.Message -ForegroundColor Red;exit 1}
