param([Parameter(Mandatory=$true)][string]$Base,[ValidateSet('Preview','Stable','Restore')][string]$Channel='Preview',[string]$CloseEvent='',[string]$StatusPath='',[switch]$Recovery,[int]$LauncherPid=0,[switch]$CheckOnly)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Update-Core.ps1')
Add-Type -AssemblyName PresentationFramework
# Public GitHub releases: no account, token or stored credentials.
function VIHttpStatus($ErrorRecord){
 try{if($ErrorRecord.Exception.Response){return [int]$ErrorRecord.Exception.Response.StatusCode}}catch{}
 return 0
}
function VIInvokeRetry([scriptblock]$Operation,[int]$Attempts=3){
 for($attempt=1;$attempt -le $Attempts;$attempt++){
  try{return (& $Operation)}catch{
   $code=VIHttpStatus $_
   if($attempt -ge $Attempts -or $code -in 401,403,404,429){throw}
   if($code -ne 0 -and $code -notin 408,500,502,503,504){throw}
   Start-Sleep -Seconds ($attempt*2)
  }
 }
}
# A small public, CDN-cached index avoids unauthenticated REST API quotas.
# It contains only official release asset metadata; VIGetAsset and VIApply still verify packages.
function VIReadPublicIndex {
 $headers=@{'User-Agent'='VIStudio-Update';'Accept'='application/json'}
 $index=Invoke-RestMethod -Uri 'https://raw.githubusercontent.com/psbtrade/VIStudio/main/updates/releases.json' -Headers $headers -TimeoutSec 12 -MaximumRedirection 0
 if($index.schema -ne 1 -or $index.repository -cne 'psbtrade/VIStudio'){throw 'Invalid public update index'}
 $published=[datetimeoffset]::Parse([string]$index.generated_at,[Globalization.CultureInfo]::InvariantCulture)
 $age=([datetimeoffset]::UtcNow-$published).TotalHours
 if($age -gt 48 -or $age -lt -1){throw 'Stale public update index'}
 $rows=@($index.releases)
 if(!$rows.Count -or $rows.Count -gt 100){throw 'Invalid public release list'}
 $seen=@{}
 foreach($r in $rows){
  if($r.draft -or $r.tag_name -cnotmatch '^studio-v[0-9]+\.[0-9]+\.[0-9]+(-beta)?$' -or [bool]$r.prerelease -ne $r.tag_name.EndsWith('-beta') -or $seen.ContainsKey([string]$r.tag_name)){throw 'Invalid release entry'}
  $seen[[string]$r.tag_name]=$true
  foreach($name in 'release.json','VI-Studio-update.zip'){
   $asset=@($r.assets|Where-Object {$_.name -ceq $name})
   if($asset.Count -ne 1 -or $asset[0].size -le 0 -or $asset[0].digest -cnotmatch '^sha256:[a-f0-9]{64}$' -or [string]$asset[0].id -notmatch '^[1-9][0-9]*$' -or $asset[0].browser_download_url -cne "https://github.com/psbtrade/VIStudio/releases/download/$($r.tag_name)/$name"){throw 'Invalid release asset'}
  }
 }
 return $rows
}
function VIReadApiReleases {
 $headers=@{'User-Agent'='VIStudio-Update';'Accept'='application/vnd.github+json';'X-GitHub-Api-Version'='2022-11-28'}
 VIInvokeRetry {Invoke-RestMethod -Uri 'https://api.github.com/repos/psbtrade/VIStudio/releases?per_page=100' -Headers $headers -TimeoutSec 15 -MaximumRedirection 0}
}
function VIReadReleases {
 try{return (VIReadPublicIndex)}catch{VILog ('Public index unavailable: '+$_.Exception.Message)}
 return (VIReadApiReleases)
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
  VIInvokeRetry { VIGetAsset $candidate.release 'release.json' 131072 $file }
  $m=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
  if($m.schema -ne 1 -or $m.version -ne $candidate.version.ToString() -or $m.channel -ne $(if($candidate.release.prerelease){'beta'}else{'stable'})){throw 'Metadonnees incoherentes.'}
  if(VICompatible $m $current){return [pscustomobject]@{candidate=$candidate;meta=$m}}
 }
 if($candidates.Count){throw 'Une version plus recente existe mais aucun paquet compatible. Consulte les releases officielles.'}
 return $null
}
# Standalone updater messages use the saved launcher language.
$script:viUpdateLanguage='fr'
try{$savedLanguage=[IO.File]::ReadAllText((Join-Path $Base 'studio-language.txt')).Trim();if($savedLanguage -cin 'fr','en','es'){$script:viUpdateLanguage=$savedLanguage}}catch{}
$script:viUpdateWords=@{}
foreach($row in (@'
[{"fr":"VIStudio - Mise a jour","en":"VIStudio - Update","es":"VIStudio - Actualización"},{"fr":"VIStudio - Installation","en":"VIStudio - Installation","es":"VIStudio - Instalación"},{"fr":"VIStudio - Restauration","en":"VIStudio - Restore","es":"VIStudio - Restauración"},{"fr":"VIStudio - Nouvelle version","en":"VIStudio - New version","es":"VIStudio - Nueva versión"},{"fr":"Ferme VIStudio et le jeu, puis clique sur OK pour installer.","en":"Close VIStudio and the game, then click OK to install.","es":"Cierra VIStudio y el juego y pulsa Aceptar para instalar."},{"fr":"Aucune sauvegarde disponible.","en":"No backup available.","es":"No hay copia de seguridad disponible."},{"fr":"Restaurer la derniere version ? Ferme le jeu avant de continuer.","en":"Restore the previous version? Close the game before continuing.","es":"¿Restaurar la versión anterior? Cierra el juego antes de continuar."},{"fr":"Version precedente restauree.","en":"Previous version restored.","es":"Versión anterior restaurada."},{"fr":"Recherche des mises a jour...","en":"Checking for updates...","es":"Buscando actualizaciones..."},{"fr":"Verification terminee. Redemarrage pour installer...","en":"Verification complete. Restarting to install...","es":"Verificación completada. Reiniciando para instalar..."},{"fr":"Redemarrage impossible. Ouvre VI Studio.exe. Journal : VIStudio-update.log","en":"Unable to restart. Open VI Studio.exe. Log: VIStudio-update.log","es":"No se pudo reiniciar. Abre VI Studio.exe. Registro: VIStudio-update.log"},{"fr":"Mise a jour interrompue : ","en":"Update interrupted: ","es":"Actualización interrumpida: "},{"fr":"Ferme le jeu, puis relance la mise a jour.","en":"Close the game, then restart the update.","es":"Cierra el juego y reinicia la actualización."}]
'@|ConvertFrom-Json)){$script:viUpdateWords[[string]$row.fr]=$row}
function VIUpdateText([string]$Text){
 if($script:viUpdateLanguage -eq 'fr' -or !$Text){return $Text}
 $lang=$script:viUpdateLanguage
 if($script:viUpdateWords.ContainsKey($Text)){return [string]$script:viUpdateWords[$Text].$lang}
 if($Text -match '^Mise a jour interrompue : (.*)$'){return [string]$script:viUpdateWords['Mise a jour interrompue : '].$lang+(VIUpdateText $Matches[1])}
 if($Text -match '^Aucune nouvelle mise a jour disponible \(V([0-9.]+)\)\.$'){if($lang -eq 'es'){return 'Estás al día (V'+$Matches[1]+').'};return 'You are up to date (V'+$Matches[1]+').'}
 if($Text -match '^Telechargement de VIStudio ([0-9.]+)\.\.\.$'){if($lang -eq 'es'){return 'Descargando VIStudio '+$Matches[1]+'...'};return 'Downloading VIStudio '+$Matches[1]+'...'}
 if($Text -match '^VIStudio ([0-9.]+) mis a jour avec succes\.$'){if($lang -eq 'es'){return 'VIStudio '+$Matches[1]+' se ha actualizado correctamente.'};return 'VIStudio '+$Matches[1]+' updated successfully.'}
 if($Text -match '^VIStudio ([0-9.]+)( \(beta\))? est disponible\. Installer maintenant \?$'){if($lang -eq 'es'){return 'VIStudio '+$Matches[1]+$Matches[2]+' está disponible. ¿Instalar ahora?'};return 'VIStudio '+$Matches[1]+$Matches[2]+' is available. Install now?'}
 return $Text
}
function VIMessage([string]$body,[string]$title='VIStudio - Mise a jour',[bool]$confirm=$false){
 $body=VIUpdateText $body;$title=VIUpdateText $title
 if($confirm){return ([System.Windows.MessageBox]::Show($body,$title,'YesNo','Question') -eq 'Yes')}
 [void][System.Windows.MessageBox]::Show($body,$title,'OK','Information')
}
function VICloseLauncher {
 if($Recovery){VIIdle $Base;$script:restartRequested=$true;return}
 # No force-termination of the game or launcher.
 $games=@(Get-Process -Name 'larp','MiniXS','victory','victory-amd','vodka','vodka-launcher','darner','foxhound','game_scarlett_master' -ErrorAction SilentlyContinue)
 if($games.Count){throw 'Ferme le jeu, puis relance la mise a jour.'}
 if($CloseEvent){
  if($CloseEvent -notmatch '^Local\\VIStudioUpdate-[a-f0-9]{32}$'){throw 'Signal de fermeture invalide.'}
  $event=[Threading.EventWaitHandle]::OpenExisting($CloseEvent);try{$script:restartRequested=$true;VILog 'Close signal sent';[void]$event.Set()}finally{$event.Dispose()}
 }else{
  VIMessage 'Ferme VIStudio et le jeu, puis clique sur OK pour installer.' 'VIStudio - Installation'
 }
}
function VIStatus([string]$message){
 if(!$CheckOnly){$message=VIUpdateText $message}
 if($StatusPath){try{[IO.File]::WriteAllText($StatusPath,$message,[Text.Encoding]::UTF8)}catch{}}
 elseif($Recovery){Write-Host $message}else{VIMessage $message}
}
function VIResult([string]$message){
 $message=VIUpdateText $message
 try{[IO.File]::WriteAllText((VISafe $Base 'VI59-update-result.txt'),$message,[Text.Encoding]::UTF8)}catch{}
}
function VIWaitIdle {
 $deadline=[DateTime]::UtcNow.AddSeconds(60)
 do{try{VIIdle $Base;return}catch{$why=$_.Exception.Message};Start-Sleep -Milliseconds 500}while([DateTime]::UtcNow -lt $deadline)
 VILog ('Idle wait failed: '+$why);throw $why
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

$Base=[IO.Path]::GetFullPath($Base);$temp=$null;$lock=$null;$closed=$false;$script:restartRequested=$false;$script:restartResult='';$script:exitCode=0
function VILog([string]$line){try{[IO.File]::AppendAllText((VISafe $Base 'VIStudio-update.log'),((Get-Date -Format 'yyyy-MM-dd HH:mm:ss')+' '+$line+[Environment]::NewLine),[Text.Encoding]::UTF8)}catch{}}
function VIRestart {
 # Release the installer lock before reopening. Never start a second WPF instance.
 if($LauncherPid -gt 0 -and (Get-Process -Id $LauncherPid -ErrorAction SilentlyContinue)){VILog 'Launcher still running; no duplicate instance.';return}
 $existing=@(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" -ErrorAction SilentlyContinue|Where-Object {$_.ProcessId -ne $PID -and $_.CommandLine -and $_.CommandLine.IndexOf((Join-Path $Base 'LARP-Studio.ps1'),[StringComparison]::OrdinalIgnoreCase) -ge 0 -and $_.CommandLine -notmatch '\s-SelfTest(?:\s|$)'})
 if($existing.Count){VILog 'WPF launcher still running; no duplicate instance.';return}
 $scriptFile=VISafe $Base 'LARP-Studio.ps1'
 VILog 'Restart via direct WPF STA startup (no shared bootstrap log)'
 $psi=New-Object Diagnostics.ProcessStartInfo;$psi.FileName=Join-Path $PSHOME 'powershell.exe';$psi.Arguments='-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "'+$scriptFile+'"';$psi.WorkingDirectory=$Base;$psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 $p=[Diagnostics.Process]::Start($psi);if(!$p){throw 'Redemarrage impossible.'};$p.Dispose()
}
VILog ('Update start. PID='+$PID+'; launcher='+$LauncherPid+'; recovery='+$Recovery)
try{
 if($CheckOnly){
  if(!$StatusPath){throw "StatusPath requis."}
  [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
  $current=(Get-Content -LiteralPath (VISafe $Base "VI Studio/v58/version.txt") -Raw).Trim()
  $temp=Join-Path ([IO.Path]::GetTempPath()) ("VIStudio-check-"+[guid]::NewGuid().ToString("N"));[void][IO.Directory]::CreateDirectory($temp)
  $selection=VISelectRelease (VIReadReleases) $current ($Channel -eq "Preview") $temp
  if($selection){VIStatus ("AVAILABLE "+$selection.meta.version)}else{VIStatus "CURRENT"}
  return
 }
 $lock=[IO.File]::Open((VISafe $Base 'VI58-update.lock'),[IO.FileMode]::OpenOrCreate,[IO.FileAccess]::ReadWrite,[IO.FileShare]::None)
 $versionPath=VISafe $Base 'VI Studio/v58/version.txt';$current=[version](Get-Content -LiteralPath $versionPath -Raw).Trim();$repo='psbtrade/VIStudio'
 $beta=$Channel -eq 'Preview'
 if($Channel -eq 'Restore'){
  $b=Get-ChildItem -LiteralPath $Base -Directory|Where-Object {$_.Name -match '^VI58-backup-[a-f0-9]{32}$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'committed.txt') -PathType Leaf)}|Sort-Object LastWriteTime -Descending|Select-Object -First 1
  if(!$b){VIMessage 'Aucune sauvegarde disponible.';return};VINoLink $b.FullName
  if(!(VIMessage 'Restaurer la derniere version ? Ferme le jeu avant de continuer.' 'VIStudio - Restauration' $true)){return};VICloseLauncher;VIWaitIdle;$closed=$true
  $rows=Get-Content -LiteralPath (VISafe $b.FullName 'records.json') -Raw|ConvertFrom-Json;VIRestore $Base $b.FullName $rows;Rename-Item -LiteralPath (VISafe $b.FullName 'committed.txt') -NewName 'restored.txt';VIResult 'Version precedente restauree.';$script:restartRequested=$true;return
 }
 [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
 if($StatusPath){VIStatus 'Recherche des mises a jour...'}
 $releases=VIReadReleases
 $temp=Join-Path ([IO.Path]::GetTempPath()) ('VI58-update-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($temp)
 $selection=VISelectRelease $releases ($current.ToString()) $beta $temp
 if(!$selection){VIStatus "Aucune nouvelle mise a jour disponible (V$current).";if($Recovery){$script:restartRequested=$true};return}
 $selected=$selection.candidate;$meta=$selection.meta
 $label=if($selected.release.prerelease){' (beta)'}else{''}
 if(!$Recovery -and !$CloseEvent -and !(VIMessage "VIStudio $($selected.version)$label est disponible. Installer maintenant ?" 'VIStudio - Nouvelle version' $true)){return}
 if($StatusPath){VIStatus "Telechargement de VIStudio $($selected.version)..."}

 $zip=Join-Path $temp 'update.zip';VIGetAsset $selected.release 'VI-Studio-update.zip' 25MB $zip;if($meta.archiveSha256 -cnotmatch '^[a-f0-9]{64}$' -or (VIHash $zip) -ne $meta.archiveSha256){throw 'Archive alteree.'}
 Add-Type -AssemblyName System.IO.Compression.FileSystem;$archive=[IO.Compression.ZipFile]::OpenRead($zip);$payload=Join-Path $temp 'payload';[void][IO.Directory]::CreateDirectory($payload)
 try{$seen=@{};$total=0;if(@($meta.files).Count -lt 1 -or @($meta.files).Count -gt $script:VI58Allowed.Count -or $archive.Entries.Count -ne @($meta.files).Count){throw 'Nombre de fichiers inattendu.'};foreach($r in $meta.files){if($r.path -cnotin $script:VI58Allowed -or $seen.ContainsKey([string]$r.path)){throw 'Chemin interdit.'};$seen[[string]$r.path]=$true;$entry=@($archive.Entries|Where-Object {$_.FullName -ceq $r.path});if($entry.Count -ne 1 -or $entry[0].Length -le 0 -or $entry[0].Length -gt 5MB){throw 'Entree zip non valide.'};$total+=$entry[0].Length;if($total -gt 25MB){throw 'Archive trop volumineuse.'};$dest=VISafe $payload $r.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest));[IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0],$dest,$false)}}finally{$archive.Dispose()}
 if((Get-Content -LiteralPath (VISafe $payload 'VI Studio/v58/version.txt') -Raw).Trim() -ne $meta.version){throw 'Version du paquet invalide.'}
 if($StatusPath){VIStatus 'Verification terminee. Redemarrage pour installer...'}
 # Verify the full payload before asking the UI to close.
 foreach($r in $meta.files){$src=VISafe $payload $r.path;if((VIHash $src) -ne $r.sha){throw 'Fichier fourni altere.'};VISyntax $src;$dst=VISafe $Base $r.path;if(Test-Path -LiteralPath $dst -PathType Leaf){$hash=VIHash $dst;if($hash -ne $r.sha -and $hash -notin @($r.allowed)){throw "Version locale inconnue : $($r.path)"}}elseif(!$r.new){throw "Fichier local absent : $($r.path)"}}
 VICloseLauncher;VIWaitIdle;$closed=$true;VILog ('Installing '+$meta.version);VIApply $Base $payload $meta
 VIResult "VIStudio $($meta.version) mis a jour avec succes.";VILog ("Committed "+$meta.version);$script:restartRequested=$true
}catch{
 $message='Mise a jour interrompue : '+$_.Exception.Message
 VILog ($message+' | '+$_.ScriptStackTrace)
 if(!$CheckOnly){VIResult $message}
 if(!$script:restartRequested){if($CheckOnly){$code=VIHttpStatus $_;$kind=if($code -in 403,429){'RATE'}elseif($_.Exception.Message -like 'Une version plus recente*'){'COMPAT'}elseif($code -eq 0 -or $code -in 408,500,502,503,504){'NETWORK'}else{'REMOTE'};VIStatus ('ERROR '+$kind)}else{VIStatus $message}}
 $script:exitCode=1
}
finally{if($lock){$lock.Dispose();$lock=$null};if($temp -and (Test-Path -LiteralPath $temp)){Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue};if($script:restartRequested -or $Recovery){try{VIRestart}catch{VILog ('Restart failed: '+$_.Exception.Message);VIResult ('Redemarrage impossible. Ouvre VI Studio.exe. Journal : VIStudio-update.log');$script:exitCode=1}}}
exit $script:exitCode
