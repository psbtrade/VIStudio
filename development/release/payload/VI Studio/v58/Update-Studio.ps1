param([Parameter(Mandatory=$true)][string]$Base)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Update-Core.ps1')
$Base=[IO.Path]::GetFullPath($Base);$temp=$null;$lock=$null
try{
 $lock=[IO.File]::Open((VISafe $Base 'VI58-update.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 $versionPath=VISafe $Base 'VI Studio/v58/version.txt';$current=[version](Get-Content -LiteralPath $versionPath -Raw).Trim();$repo='psbtrade/VIStudio'
 Write-Host "VI STUDIO $current - CENTRE DE MISES A JOUR" -ForegroundColor Cyan
 Write-Host '1. Canal stable | 2. Canal beta | 3. Restaurer la derniere mise a jour | 0. Quitter'
 $choice=Read-Host 'Choix';if($choice -eq '0'){return}
 if($choice -eq '3'){
  $b=Get-ChildItem -LiteralPath $Base -Directory|Where-Object {$_.Name -match '^VI58-backup-[a-f0-9]{32}$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'committed.txt') -PathType Leaf)}|Sort-Object LastWriteTime -Descending|Select-Object -First 1
  if(!$b){Write-Host 'Aucune sauvegarde disponible.';return};VINoLink $b.FullName
  Write-Host 'Ferme VI Studio et le jeu avant de restaurer.';if((Read-Host 'Restaurer (O/N)') -notmatch '^[Oo]$'){return};VIIdle $Base
  $rows=Get-Content -LiteralPath (VISafe $b.FullName 'records.json') -Raw|ConvertFrom-Json;VIRestore $Base $b.FullName $rows;Rename-Item -LiteralPath (VISafe $b.FullName 'committed.txt') -NewName 'restored.txt';Write-Host 'Version precedente restauree.';return
 }
 if($choice -notin '1','2'){return};$beta=$choice -eq '2'
 [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
 $headers=@{'User-Agent'='VI-Studio-Update';'Accept'='application/vnd.github+json'}
 try{$releases=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases?per_page=100" -Headers $headers -TimeoutSec 30}catch{Start-Process 'https://github.com/psbtrade/VIStudio/releases';throw 'Depot prive ou connexion indisponible. Connecte-toi sur GitHub, telecharge le ZIP Installation de la release et utilise son installateur. Aucun fichier modifie.'}
 $candidates=@(foreach($r in $releases){if($r.draft -or (!$beta -and $r.prerelease)){continue};if($r.tag_name -match '^studio-v([0-9]+\.[0-9]+\.[0-9]+)(-beta)?$'){if([bool]$Matches[2] -ne [bool]$r.prerelease){continue};$v=[version]$Matches[1];if($v -gt $current){[pscustomobject]@{version=$v;release=$r}}}})
 if(!$candidates.Count){Write-Host 'Aucune nouvelle version publiee.';return}
 # Try compatible packages in descending order; no arbitrary script or path from a release is executed.
 $temp=Join-Path ([IO.Path]::GetTempPath()) ('VI58-update-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($temp)
 function Asset($rel,[string]$name,[long]$limit,[string]$out){$a=@($rel.assets|Where-Object {$_.name -ceq $name});if($a.Count -ne 1 -or $a[0].size -le 0 -or $a[0].size -gt $limit){throw "Asset non valide : $name"};$url="https://github.com/$repo/releases/download/$($rel.tag_name)/$name";if($a[0].browser_download_url -cne $url){throw 'URL inattendue.'};Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $out -TimeoutSec 120;if((Get-Item -LiteralPath $out).Length -ne $a[0].size){throw 'Telechargement incomplet.'};if($a[0].digest -and $a[0].digest -ne ('sha256:'+(VIHash $out))){throw 'Empreinte GitHub invalide.'}}
 $selected=$null;$meta=$null;$metaFile=Join-Path $temp 'release.json'
 foreach($c in ($candidates|Sort-Object version -Descending)){Asset $c.release 'release.json' 131072 $metaFile;$m=Get-Content -LiteralPath $metaFile -Raw|ConvertFrom-Json;if($m.schema -ne 1 -or $m.version -ne $c.version.ToString() -or $m.channel -ne $(if($c.release.prerelease){'beta'}else{'stable'})){throw 'Metadonnees incoherentes.'};if($m.baseVersion -eq $current.ToString()){$selected=$c;$meta=$m;break}}
 if(!$selected){throw 'Aucune mise a jour compatible avec la version locale.'}
 Write-Host "Version disponible : $($selected.version) ($($meta.channel))" -ForegroundColor Cyan
 Write-Host 'Le launcher et le jeu devront etre fermes. Les moteurs et sauvegardes ne sont pas modifies.';if((Read-Host 'Telecharger et installer (O/N)') -notmatch '^[Oo]$'){return}
 $zip=Join-Path $temp 'update.zip';Asset $selected.release 'VI-Studio-update.zip' 25MB $zip;if($meta.archiveSha256 -cnotmatch '^[a-f0-9]{64}$' -or (VIHash $zip) -ne $meta.archiveSha256){throw 'Archive alteree.'}
 Add-Type -AssemblyName System.IO.Compression.FileSystem;$archive=[IO.Compression.ZipFile]::OpenRead($zip);$payload=Join-Path $temp 'payload';[void][IO.Directory]::CreateDirectory($payload)
 try{$seen=@{};$total=0;if(@($meta.files).Count -lt 1 -or @($meta.files).Count -gt $script:VI58Allowed.Count -or $archive.Entries.Count -ne @($meta.files).Count){throw 'Nombre de fichiers inattendu.'};foreach($r in $meta.files){if($r.path -cnotin $script:VI58Allowed -or $seen.ContainsKey([string]$r.path)){throw 'Chemin interdit.'};$seen[[string]$r.path]=$true;$entry=@($archive.Entries|Where-Object {$_.FullName -ceq $r.path});if($entry.Count -ne 1 -or $entry[0].Length -le 0 -or $entry[0].Length -gt 5MB){throw 'Entree zip non valide.'};$total+=$entry[0].Length;if($total -gt 25MB){throw 'Archive trop volumineuse.'};$dest=VISafe $payload $r.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest));[IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0],$dest,$false)}}finally{$archive.Dispose()}
 if((Get-Content -LiteralPath (VISafe $payload 'VI Studio/v58/version.txt') -Raw).Trim() -ne $meta.version){throw 'Version du paquet invalide.'}
 Write-Host 'Ferme maintenant VI Studio et le jeu, puis appuie sur Entree.';[void](Read-Host 'Continuer');VIApply $Base $payload $meta
 Start-Process -FilePath (VISafe $Base 'VI Studio.exe') -WorkingDirectory $Base
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;[void](Read-Host 'Entree pour fermer');exit 1}
finally{if($lock){$lock.Dispose()};if($temp -and (Test-Path -LiteralPath $temp)){Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue}}
