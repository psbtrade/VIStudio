param([Parameter(Mandatory=$true)][string]$Base,[ValidateSet('Preview','Stable','Restore')][string]$Channel='Preview',[string]$CloseEvent='',[string]$StatusPath='')
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Update-Core.ps1')
Add-Type -AssemblyName PresentationFramework
# Public GitHub releases: no account, token or stored credentials.
function VIReadReleases {
 $headers=@{'User-Agent'='VIStudio-Update';'Accept'='application/vnd.github+json';'X-GitHub-Api-Version'='2022-11-28'}
 Invoke-RestMethod -Uri 'https://api.github.com/repos/psbtrade/VIStudio/releases?per_page=100' -Headers $headers -TimeoutSec 30 -MaximumRedirection 0
}
function VISelectRelease($releases,[string]$current,[bool]$beta,[string]$folder){
 $candidates=@(foreach($r in $releases){
  if($r.draft -or (!$beta -and $r.prerelease)){continue}
  if($r.tag_name -match '^studio-v([0-9]+\.[0-9]+\.[0-9]+)(-beta)?$'){
   if([bool]$Matches[2] -ne [bool]$r.prerelease){continue}
   $v=[version]$Matches[1];if($v -gt [version]$current){[pscustomobject]@{version=$v;release=$r}}
  }
 })
 $file=Join-Path $folder 'release.json'
 foreach($candidate in ($candidates|Sort-Object version -Descending)){
  VIGetAsset $candidate.release 'release.json' 131072 $file
  $m=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
  if($m.schema -ne 1 -or $m.version -ne $candidate.version.ToString() -or $m.channel -ne $(if($candidate.release.prerelease){'beta'}else{'stable'})){throw 'Metadonnees incoherentes.'}
  if(VICompatible $m $current){return [pscustomobject]@{candidate=$candidate;meta=$m}}
 }
 if($candidates.Count){throw 'Une version plus recente existe mais aucun paquet compatible. Consulte les releases officielles.'}
 return $null
}
function VIMessage([string]$body,[string]$title='VIStudio - Mise a jour',[bool]$confirm=$false){
 if($confirm){return ([System.Windows.MessageBox]::Show($body,$title,'YesNo','Question') -eq 'Yes')}
 [void][System.Windows.MessageBox]::Show($body,$title,'OK','Information')
}
function VICloseLauncher {
 # No force-termination of the game or launcher.
 $games=@(Get-Process -Name 'larp','MiniXS','victory','victory-amd','vodka','vodka-launcher','darner','foxhound','game_scarlett_master' -ErrorAction SilentlyContinue)
 if($games.Count){throw 'Ferme le jeu, puis relance la mise a jour.'}
 if($CloseEvent){
  if($CloseEvent -notmatch '^Local\\VIStudioUpdate-[a-f0-9]{32}$'){throw 'Signal de fermeture invalide.'}
  $event=[Threading.EventWaitHandle]::OpenExisting($CloseEvent);try{[void]$event.Set()}finally{$event.Dispose()}
 }else{
  VIMessage 'Ferme VIStudio et le jeu, puis clique sur OK pour installer.' 'VIStudio - Installation'
 }
}
function VIStatus([string]$message){
 if($StatusPath){try{[IO.File]::WriteAllText($StatusPath,$message,[Text.Encoding]::UTF8)}catch{}}
 else{VIMessage $message}
}
function VIResult([string]$message){
 try{[IO.File]::WriteAllText((VISafe $Base 'VI59-update-result.txt'),$message,[Text.Encoding]::UTF8)}catch{}
}
function VIWaitIdle {
 $deadline=[DateTime]::UtcNow.AddSeconds(25)
 do{try{VIIdle $Base;return}catch{$why=$_.Exception.Message};Start-Sleep -Milliseconds 500}while([DateTime]::UtcNow -lt $deadline)
 throw $why
}
function VIGetAsset($rel,[string]$name,[long]$limit,[string]$out){
 $a=@($rel.assets|Where-Object {$_.name -ceq $name})
 if($a.Count -ne 1 -or $a[0].size -le 0 -or $a[0].size -gt $limit){throw "Asset non valide : $name"}
 $id=[string]$a[0].id;if($id -notmatch '^[1-9][0-9]*$'){throw 'Identifiant asset invalide.'}
 $expected="https://github.com/psbtrade/VIStudio/releases/download/$($rel.tag_name)/$name"
 if($a[0].browser_download_url -cne $expected){throw 'URL de release inattendue.'}
 $uri=[uri]$expected
 for($i=0;$i -lt 6;$i++){
  if($uri.Scheme -cne 'https' -or $uri.Port -ne 443 -or $uri.UserInfo -or $uri.Host -notin 'api.github.com','github.com','release-assets.githubusercontent.com','objects.githubusercontent.com','github-releases.githubusercontent.com'){throw 'Redirection non autorisee.'}
  $req=[Net.HttpWebRequest]::Create($uri);$req.AllowAutoRedirect=$false;$req.UserAgent='VIStudio-Update';$req.Accept='application/octet-stream';$req.Timeout=30000;$req.ReadWriteTimeout=30000
  $resp=$req.GetResponse()
  try{
   $status=[int]$resp.StatusCode
   if($status -in 301,302,303,307,308){$location=$resp.Headers['Location'];if(!$location){throw 'Redirection vide.'};$uri=[uri]::new($uri,$location);continue}
   if($status -ne 200){throw 'Telechargement refuse.'}
   $stream=$resp.GetResponseStream();$file=[IO.File]::Open($out,[IO.FileMode]::Create,[IO.FileAccess]::Write,[IO.FileShare]::None)
   try{$buf=New-Object byte[] 65536;$total=0L;while(($n=$stream.Read($buf,0,$buf.Length)) -gt 0){$total+=$n;if($total -gt $limit -or $total -gt [long]$a[0].size){throw 'Telechargement trop volumineux.'};$file.Write($buf,0,$n)}}finally{$file.Dispose();$stream.Dispose()}
   if((Get-Item -LiteralPath $out).Length -ne $a[0].size){throw 'Telechargement incomplet.'}
   if($a[0].digest -and $a[0].digest -ne ('sha256:'+(VIHash $out))){throw 'Empreinte GitHub invalide.'}
   return
  }finally{$resp.Dispose()}
 }
 throw 'Trop de redirections.'
}
function VICompatible($meta,[string]$current){return ($meta.baseVersion -eq $current -or $current -in @($meta.baseVersions))}

$Base=[IO.Path]::GetFullPath($Base);$temp=$null;$lock=$null;$closed=$false
try{
 $lock=[IO.File]::Open((VISafe $Base 'VI58-update.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 $versionPath=VISafe $Base 'VI Studio/v58/version.txt';$current=[version](Get-Content -LiteralPath $versionPath -Raw).Trim();$repo='psbtrade/VIStudio'
 $beta=$Channel -eq 'Preview'
 if($Channel -eq 'Restore'){
  $b=Get-ChildItem -LiteralPath $Base -Directory|Where-Object {$_.Name -match '^VI58-backup-[a-f0-9]{32}$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'committed.txt') -PathType Leaf)}|Sort-Object LastWriteTime -Descending|Select-Object -First 1
  if(!$b){VIMessage 'Aucune sauvegarde disponible.';return};VINoLink $b.FullName
  if(!(VIMessage 'Restaurer la derniere version ? Ferme le jeu avant de continuer.' 'VIStudio - Restauration' $true)){return};VICloseLauncher;VIWaitIdle;$closed=$true
  $rows=Get-Content -LiteralPath (VISafe $b.FullName 'records.json') -Raw|ConvertFrom-Json;VIRestore $Base $b.FullName $rows;Rename-Item -LiteralPath (VISafe $b.FullName 'committed.txt') -NewName 'restored.txt';VIResult 'Version precedente restauree.';Start-Process -FilePath (VISafe $Base 'VI Studio.exe') -WorkingDirectory $Base;return
 }
 [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
 if($StatusPath){VIStatus 'Recherche des mises a jour...'}
 $releases=VIReadReleases
 $temp=Join-Path ([IO.Path]::GetTempPath()) ('VI58-update-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($temp)
 $selection=VISelectRelease $releases ($current.ToString()) $beta $temp
 if(!$selection){VIStatus "Aucune nouvelle mise a jour disponible (V$current).";return}
 $selected=$selection.candidate;$meta=$selection.meta
 $label=if($selected.release.prerelease){' (beta)'}else{''}
 if(!$CloseEvent -and !(VIMessage "VIStudio $($selected.version)$label est disponible. Installer maintenant ?" 'VIStudio - Nouvelle version' $true)){return}
 if($StatusPath){VIStatus "Telechargement de VIStudio $($selected.version)..."}

 $zip=Join-Path $temp 'update.zip';VIGetAsset $selected.release 'VI-Studio-update.zip' 25MB $zip;if($meta.archiveSha256 -cnotmatch '^[a-f0-9]{64}$' -or (VIHash $zip) -ne $meta.archiveSha256){throw 'Archive alteree.'}
 Add-Type -AssemblyName System.IO.Compression.FileSystem;$archive=[IO.Compression.ZipFile]::OpenRead($zip);$payload=Join-Path $temp 'payload';[void][IO.Directory]::CreateDirectory($payload)
 try{$seen=@{};$total=0;if(@($meta.files).Count -lt 1 -or @($meta.files).Count -gt $script:VI58Allowed.Count -or $archive.Entries.Count -ne @($meta.files).Count){throw 'Nombre de fichiers inattendu.'};foreach($r in $meta.files){if($r.path -cnotin $script:VI58Allowed -or $seen.ContainsKey([string]$r.path)){throw 'Chemin interdit.'};$seen[[string]$r.path]=$true;$entry=@($archive.Entries|Where-Object {$_.FullName -ceq $r.path});if($entry.Count -ne 1 -or $entry[0].Length -le 0 -or $entry[0].Length -gt 5MB){throw 'Entree zip non valide.'};$total+=$entry[0].Length;if($total -gt 25MB){throw 'Archive trop volumineuse.'};$dest=VISafe $payload $r.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest));[IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0],$dest,$false)}}finally{$archive.Dispose()}
 if((Get-Content -LiteralPath (VISafe $payload 'VI Studio/v58/version.txt') -Raw).Trim() -ne $meta.version){throw 'Version du paquet invalide.'}
 if($StatusPath){VIStatus 'Verification terminee. Redemarrage pour installer...'}
 # Verify the full payload before asking the UI to close.
 foreach($r in $meta.files){$src=VISafe $payload $r.path;if((VIHash $src) -ne $r.sha){throw 'Fichier fourni altere.'};VISyntax $src;$dst=VISafe $Base $r.path;if(Test-Path -LiteralPath $dst -PathType Leaf){$hash=VIHash $dst;if($hash -ne $r.sha -and $hash -notin @($r.allowed)){throw "Version locale inconnue : $($r.path)"}}elseif(!$r.new){throw "Fichier local absent : $($r.path)"}}
 VICloseLauncher;VIWaitIdle;$closed=$true;VIApply $Base $payload $meta
 VIResult "VIStudio $($meta.version) mis a jour avec succes."
 Start-Process -FilePath (VISafe $Base 'VI Studio.exe') -WorkingDirectory $Base
}catch{
 $message='Mise a jour interrompue : '+$_.Exception.Message
 if($closed){VIResult $message;try{Start-Process -FilePath (VISafe $Base 'VI Studio.exe') -WorkingDirectory $Base}catch{}}
 else{VIStatus $message}
 exit 1
}
finally{if($lock){$lock.Dispose()};if($temp -and (Test-Path -LiteralPath $temp)){Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue}}
