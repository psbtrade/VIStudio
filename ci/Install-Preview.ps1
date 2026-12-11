param([string]$Base)
$ErrorActionPreference='Stop'
$lock=$null;$tmp=$null
try{
 Add-Type -AssemblyName System.Windows.Forms,System.IO.Compression.FileSystem
 if(!$Base){
  $dlg=New-Object Windows.Forms.FolderBrowserDialog;$dlg.Description='Selectionne le dossier NEW LAUNCHER (VIStudio V58)';$dlg.ShowNewFolderButton=$false
  $default=Join-Path ([Environment]::GetFolderPath('Desktop')) 'NEW LAUNCHER';if(Test-Path -LiteralPath $default -PathType Container){$dlg.SelectedPath=$default}
  try{if($dlg.ShowDialog() -ne 'OK'){return};$Base=$dlg.SelectedPath}finally{$dlg.Dispose()}
 }
 $Base=[IO.Path]::GetFullPath($Base);$core=Join-Path $Base 'VI Studio\v58\Update-Core.ps1'
 if(!(Test-Path -LiteralPath $core -PathType Leaf)){throw 'Installer V58 avant cette mise a jour.'}
 . $core
 $lock=[IO.File]::Open((VISafe $Base 'VI58-update.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 $metaFile=Join-Path $PSScriptRoot 'release.json';$zip=Join-Path $PSScriptRoot 'VI-Studio-update.zip'
 if((Get-Item -LiteralPath $metaFile).Length -gt 131072 -or (Get-Item -LiteralPath $zip).Length -gt 25MB){throw 'Paquet trop volumineux.'}
 $meta=Get-Content -LiteralPath $metaFile -Raw|ConvertFrom-Json
 $current=(Get-Content -LiteralPath (VISafe $Base 'VI Studio/v58/version.txt') -Raw).Trim()
 if($meta.schema -ne 1 -or $meta.baseVersion -ne $current -or [version]$meta.version -le [version]$current){throw 'Version locale incompatible.'}
 if($meta.archiveSha256 -cnotmatch '^[a-f0-9]{64}$' -or (VIHash $zip) -ne $meta.archiveSha256){throw 'Archive alteree.'}
 $tmp=Join-Path ([IO.Path]::GetTempPath()) ('VI-preview-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($tmp)
 $archive=[IO.Compression.ZipFile]::OpenRead($zip)
 try{
  $seen=@{};$total=0
  if(@($meta.files).Count -lt 1 -or @($meta.files).Count -gt $script:VI58Allowed.Count -or $archive.Entries.Count -ne @($meta.files).Count){throw 'Nombre de fichiers inattendu.'}
  foreach($r in $meta.files){
   if($r.path -cnotin $script:VI58Allowed -or $seen.ContainsKey([string]$r.path)){throw 'Chemin interdit.'};$seen[[string]$r.path]=$true
   $entry=@($archive.Entries|Where-Object {$_.FullName -ceq $r.path});if($entry.Count -ne 1 -or $entry[0].Length -le 0 -or $entry[0].Length -gt 5MB){throw 'Entree zip non valide.'}
   $total+=$entry[0].Length;if($total -gt 25MB){throw 'Archive trop volumineuse.'}
   $dest=VISafe $tmp $r.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest));[IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0],$dest,$false)
  }
 }finally{$archive.Dispose()}
 if((Get-Content -LiteralPath (VISafe $tmp 'VI Studio/v58/version.txt') -Raw).Trim() -ne $meta.version){throw 'Version du paquet invalide.'}
 VIApply $Base $tmp $meta
 Start-Process -FilePath (VISafe $Base 'VI Studio.exe') -WorkingDirectory $Base
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
finally{if($lock){$lock.Dispose()};if($tmp -and (Test-Path -LiteralPath $tmp)){Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue}}
