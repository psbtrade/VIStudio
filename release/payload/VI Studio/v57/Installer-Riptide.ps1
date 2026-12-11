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
  Write-Host 'VISTUDIO - RIPTIDE HOME STUDIO' -ForegroundColor Cyan
  Write-Host '1. GitHub psbtrade - telecharger le mod precompile (sans compilateur)'
  Write-Host '2. Installer un ZIP precompile telecharge depuis GitHub'
  Write-Host '3. Restaurer le mod precedent'
  Write-Host '0. Quitter'
  $choice=Read-Host 'Choix'
  switch($choice){
   '1' {Run-Method 'Installer-Riptide-GitHub.ps1'}
   '2' {
    Add-Type -AssemblyName System.Windows.Forms,System.IO.Compression.FileSystem
    $dialog=New-Object System.Windows.Forms.OpenFileDialog;$dialog.Filter='ZIP Riptide (*.zip)|*.zip';$dialog.CheckFileExists=$true
    try{if($dialog.ShowDialog() -ne 'OK'){continue};$file=$dialog.FileName}finally{$dialog.Dispose()}
    $tmp=Join-Path ([IO.Path]::GetTempPath()) ('VI-Riptide-local-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($tmp)
    try{
     if((Get-Item -LiteralPath $file).Length -gt 50MB){throw 'Archive trop volumineuse.'}
     $archive=[IO.Compression.ZipFile]::OpenRead($file)
     try{foreach($name in 'Riptide.asi','Riptide.sha256'){
      $e=@($archive.Entries|Where-Object {$_.FullName -ceq $name});$limit=if($name -eq 'Riptide.asi'){50MB}else{1024}
      if($e.Count -ne 1 -or $e[0].Length -le 0 -or $e[0].Length -gt $limit){throw 'Archive Riptide non valide.'}
      [IO.Compression.ZipFileExtensions]::ExtractToFile($e[0],(Join-Path $tmp $name),$false)
     }}finally{$archive.Dispose()}
     Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Installer-Precompile.ps1') -Destination $tmp
     & $ps -NoLogo -NoProfile -ExecutionPolicy Bypass -File (Join-Path $tmp 'Installer-Precompile.ps1') -Base $Base
    }finally{Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue}
   }
   '3' {Run-Method 'Installer-Precompile.ps1' -Back}
   '0' {return}
   default {Write-Host 'Choisis 1, 2, 3 ou 0.'}
  }
 }
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
