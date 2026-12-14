param([string]$Base)
$ErrorActionPreference='Stop'
try{
 Add-Type -AssemblyName System.Windows.Forms
 if(!$Base){$d=New-Object Windows.Forms.FolderBrowserDialog;$d.Description='Choisis le dossier NEW LAUNCHER';$d.ShowNewFolderButton=$false;try{if($d.ShowDialog() -ne 'OK'){return};$Base=$d.SelectedPath}finally{$d.Dispose()}}
 $Base=[IO.Path]::GetFullPath($Base);$core=Join-Path $Base 'VI Studio\v58\Update-Core.ps1'
 if(!(Test-Path -LiteralPath $core -PathType Leaf)){throw 'VIStudio V58 ou V59 requis.'}
 . $core
 VIIdle $Base
 $version=(Get-Content -LiteralPath (VISafe $Base 'VI Studio/v58/version.txt') -Raw).Trim()
 if($version -notin '58.0.0','59.0.0'){throw 'Version non prise en charge par ce correctif initial.'}
 $src=Join-Path $PSScriptRoot 'Update-Private.ps1';$meta=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'bootstrap.json') -Raw|ConvertFrom-Json
 $dst=VISafe $Base 'VI Studio/v58/Update-Studio.ps1';$hash=VIHash $dst
 if((VIHash $src) -ne $meta.sha){throw 'Correctif altere.'}
 if($hash -eq $meta.sha){Write-Host 'Connexion deja installee.';return}
 if($hash -notin @($meta.allowed)){throw 'Gestionnaire local inconnu. Aucun fichier modifie.'}
 VISyntax $src
 $lock=[IO.File]::Open((VISafe $Base 'VI58-update.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 try{
  $backup=VISafe $Base ('VI59-connexion-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($backup)
  VIAtomic $dst (Join-Path $backup 'Update-Studio.ps1')
  VIAtomic $src $dst
  Write-Host 'Connexion privee installee. Ouvre VIStudio puis Mise a jour, Entree (beta).' -ForegroundColor Green
 }finally{$lock.Dispose()}
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
