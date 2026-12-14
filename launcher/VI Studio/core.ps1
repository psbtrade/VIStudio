# VI Studio V40. Isolated engine installation and repair.
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'v41-guide-core.ps1')
$Base=Split-Path -Parent $PSScriptRoot
$Hub=Join-Path $Base 'Engines'
$Utf8=New-Object System.Text.UTF8Encoding($false)
$Catalog=[ordered]@{
 vodka=@{repo='skuza-oss/vodka';tag='^v\d+\.\d+\.\d+$';asset='^vodka-win64\.zip$';label='VODKA'}
 minixs=@{repo='Androtim/MiniXS';tag='^v\d+\.\d+\.\d+(?:-rc\.\d+)?$';asset='^MiniXS\.exe$';label='MiniXS'}
 amd=@{repo='iceboerg00/larp-amd';tag='^amd-\d+\.\d+(?:\.\d+)?$';asset='^larp-amd-[0-9.]+\.zip$';label='LARP AMD'}
 bogdy=@{repo='ByBogdy/victory-bogdy';tag='^v\d+\.\d+\.\d+$';asset='^victory-bogdy-v[0-9.]+-windows-x64-x86-64-v3\.zip$';label='VIctory Bogdy'}
 mod=@{repo='joeplenty/menyoo-dx12';tag='^v\d+\.\d+\.\d+$';asset='^Menyoo-DX12-v[0-9.]+-Windows-x64\.zip$';label='Menyoo DX12'}
 larp=@{repo='larpcity/larp';tag='^v\d+\.\d+\.\d+(?:-rc\.\d+)?$';asset='^larp-v[0-9.]+(?:-rc\.[0-9]+)?-windows(?:-nvidia)?-FULL\.zip$';label='LarpCity NVIDIA'}
}
function Ensure-Dir([string]$Path) { if(!(Test-Path -LiteralPath $Path)){[void][IO.Directory]::CreateDirectory($Path)}; $item=Get-Item -LiteralPath $Path -Force;if(!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw "Dossier non standard : $Path"} }
function Assert-PlainTree([string]$Path){if(!(Test-Path -LiteralPath $Path)){return};$x=Get-Item -LiteralPath $Path -Force;if($x.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien interdit : $Path"};foreach($f in Get-ChildItem -LiteralPath $Path -Force -Recurse){if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien interdit : $($f.FullName)"}}}
function Write-Json([string]$Path,$Value){Ensure-Dir (Split-Path -Parent $Path);$t=$Path+'.'+[guid]::NewGuid().ToString('N')+'.tmp';try{[IO.File]::WriteAllText($t,(ConvertTo-Json -InputObject $Value -Depth 12),$Utf8);if(Test-Path -LiteralPath $Path){[IO.File]::Replace($t,$Path,($Path+'.bak'))}else{[IO.File]::Move($t,$Path)}}finally{if(Test-Path -LiteralPath $t){Remove-Item -LiteralPath $t -Force}}}
function Read-Json([string]$Path){if(Test-Path -LiteralPath $Path){return (Get-Content -LiteralPath $Path -Raw -Encoding UTF8|ConvertFrom-Json)};return $null}
function Engine-Home([string]$Id){if($Id -notin 'minixs','amd','bogdy','vodka'){throw 'Moteur non gere ici.'};Join-Path $Hub $Id}
function Engine-State([string]$Id){Read-Json (Join-Path (Engine-Home $Id) 'current.json')}
function Engine-VersionDir([string]$Id,[string]$Version){if($Version -notmatch '^[A-Za-z0-9.-]{1,70}$' -or $Version -in '.','..'){throw 'Version invalide.'};Join-Path (Join-Path (Engine-Home $Id) 'versions') $Version}
function Engine-Runtime([string]$Id,$State){if(!$State){throw 'Installer un moteur avant de continuer.'};$v=Engine-VersionDir $Id ([string]$State.version);if([string]$State.relative -eq '.'){return $v};if([string]$State.relative -notmatch '^[A-Za-z0-9 _.-]+$' -or [string]$State.relative -in '.','..'){throw 'Chemin runtime invalide.'};Join-Path $v ([string]$State.relative)}
function Assert-Idle { $p=@(Get-Process -Name 'larp','MiniXS','victory-amd','vodka','vodka-launcher','darner','foxhound','victory','game_scarlett_master' -ErrorAction SilentlyContinue);if($p.Count){throw 'Fermer tous les moteurs et le jeu avant cette operation.'} }
function Get-Release([string]$Id,[bool]$Preview=$false){if($Id -eq 'vodka'){if($Preview){return $null};return (Get-V52VodkaRelease)};$c=$Catalog[$Id];if(!$c){throw 'Source inconnue.'};[Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12;$headers=@{'User-Agent'='VI-Studio-V40';Accept='application/vnd.github+json'};$all=@();try{$response=Invoke-RestMethod -Uri ('https://api.github.com/repos/'+$c.repo+'/releases?per_page=50') -Headers $headers -TimeoutSec 20;$all=@($response)}catch{if($Preview){throw};Write-Host ('Liste GitHub indisponible : '+$_.Exception.Message+' ; essai release stable.');$all=@(Invoke-RestMethod -Uri ('https://api.github.com/repos/'+$c.repo+'/releases/latest') -Headers $headers -TimeoutSec 20)};$found=@(foreach($r in $all){$tag=[string]$r.tag_name;if($r.draft -or [bool]$r.prerelease -ne $Preview -or $tag -notmatch $c.tag){continue};$a=@($r.assets|Where-Object {$_.name -match $c.asset});if($a.Count -ne 1){continue};$a=$a[0];$url='https://github.com/'+$c.repo+'/releases/download/'+$tag+'/'+$a.name;if($a.browser_download_url -cne $url -or [string]$a.digest -notmatch '^sha256:[a-fA-F0-9]{64}$' -or [long]$a.size -le 0 -or [long]$a.size -gt 1GB){continue};$ver=($tag -replace '^(v|amd-)','') -split '-rc\.';$n=[version]$ver[0];$rc=9999;if($ver.Count -gt 1){$rc=[int]$ver[1]};[pscustomobject]@{tag=$tag;name=[string]$a.name;url=$url;hash=([string]$a.digest).Substring(7);size=[long]$a.size;rank=[version]::new($n.Major,$n.Minor,[math]::Max(0,$n.Build),$rc);preview=$Preview}});$found|Sort-Object rank -Descending|Select-Object -First 1}
function Fetch-Asset($Release){if(!$Release){throw 'Aucune release compatible avec SHA-256.'};Ensure-Dir $Hub;$dir=Join-Path $Hub 'downloads';Ensure-Dir $dir;$path=Join-Path $dir ($Release.hash.Substring(0,12)+'-'+$Release.name);if(Test-Path -LiteralPath $path){if((Get-Item -LiteralPath $path).Length -eq $Release.size -and (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ieq $Release.hash){Write-Host 'Archive deja telechargee et verifiee.';return $path};$bad=$path+'.invalid-'+[guid]::NewGuid().ToString('N');Move-Item -LiteralPath $path -Destination $bad;Write-Host 'Archive incomplete ou invalide mise de cote. Nouveau telechargement.'};$tmp=$path+'.'+[guid]::NewGuid().ToString('N')+'.part';try{Write-Host ('Telechargement officiel : '+$Release.name+' ('+[math]::Round($Release.size/1MB,1)+' Mio)');$drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot($path));if($drive.AvailableFreeSpace -lt ([long]$Release.size*4+1GB)){throw 'Espace disque insuffisant pour telechargement et extraction.'};$req=[Net.HttpWebRequest]::Create($Release.url);$req.UserAgent='VI-Studio-V40';$req.Timeout=30000;$req.ReadWriteTimeout=30000;$resp=$req.GetResponse();try{if($resp.ResponseUri.Scheme -ne 'https'){throw 'Redirection non HTTPS.'};$inputStream=$resp.GetResponseStream();$output=[IO.File]::Open($tmp,[IO.FileMode]::CreateNew);try{$b=New-Object byte[] 262144;$got=0L;$last=-5;$clock=[Diagnostics.Stopwatch]::StartNew();while(($n=$inputStream.Read($b,0,$b.Length)) -gt 0){$got+=$n;if($got -gt $Release.size -or $clock.Elapsed.TotalMinutes -gt 20){throw 'Limite de telechargement.'};$output.Write($b,0,$n);$pc=[int][math]::Floor(100*$got/$Release.size);if($pc -ge $last+5){Write-Host "PROGRESS=$pc";$last=$pc}}}finally{$output.Dispose();$inputStream.Dispose()}}finally{$resp.Dispose()};if((Get-Item -LiteralPath $tmp).Length -ne $Release.size -or (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ine $Release.hash){throw 'SHA-256 ou taille non conforme.'};[IO.File]::Move($tmp,$path);Write-Host 'SHA-256 et taille verifies.';return $path}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}}
function Expand-Safe([string]$Zip,[string]$Destination){Add-Type -AssemblyName System.IO.Compression.FileSystem;Ensure-Dir $Destination;$basePath=[IO.Path]::GetFullPath($Destination).TrimEnd('\')+'\';$arc=[IO.Compression.ZipFile]::OpenRead($Zip);try{$total=0L;foreach($e in $arc.Entries){$total+=$e.Length;if($total -gt 3GB){throw 'Archive trop volumineuse.'};$rel=$e.FullName.Replace('/','\');if((($e.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000 -or ($e.ExternalAttributes -band 0x400)){throw 'Lien interdit dans ZIP.'};if($rel -match '(^[\\/]|:|(^|\\)\.\.(\\|$))' -or $rel -match '[<>|?*\x00-\x1f]'){throw 'Chemin ZIP refuse.'};foreach($part in $rel.TrimEnd('\').Split('\')){if(!$part -or $part -in '.','..' -or $part.EndsWith(' ') -or $part.EndsWith('.') -or $part -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)'){throw 'Nom Windows ambigu dans ZIP.'}};$dst=[IO.Path]::GetFullPath((Join-Path $Destination $rel));if(!$dst.StartsWith($basePath,[StringComparison]::OrdinalIgnoreCase)){throw 'Sortie du dossier ZIP.'};if($rel.EndsWith('\')){Ensure-Dir $dst;continue};Ensure-Dir (Split-Path -Parent $dst);$inputStream=$e.Open();try{$output=[IO.File]::Open($dst,[IO.FileMode]::CreateNew);try{$inputStream.CopyTo($output)}finally{$output.Dispose()}}finally{$inputStream.Dispose()}}}finally{$arc.Dispose()}}
function Save-Clone([string]$Source,[string]$Destination,[bool]$AllowExisting=$false){Assert-PlainTree $Source;foreach($name in 'saves','storage'){if(!(Test-Path -LiteralPath (Join-Path $Source $name) -PathType Container)){throw "Source incomplete : $name"}};if((Test-Path -LiteralPath (Join-Path $Destination 'saves')) -or (Test-Path -LiteralPath (Join-Path $Destination 'storage'))){if($AllowExisting){return};throw 'Progression deja presente. Aucun ecrasement.'};Ensure-Dir (Split-Path -Parent $Destination);Ensure-Dir $Destination;$stage=Join-Path $Destination ('.import-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;try{foreach($name in 'saves','storage'){Copy-Item -LiteralPath (Join-Path $Source $name) -Destination (Join-Path $stage $name) -Recurse};$done=@();try{foreach($name in 'saves','storage'){Move-Item -LiteralPath (Join-Path $stage $name) -Destination (Join-Path $Destination $name);$done+= $name}}catch{foreach($name in $done){Move-Item -LiteralPath (Join-Path $Destination $name) -Destination (Join-Path $stage $name)};throw}}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}}
function Get-DataTitle([string]$Id,$State){Join-Path (Engine-Runtime $Id $State) 'data\7952987A'}
function Get-RunnerDir([string]$Id,$State){$r=Engine-Runtime $Id $State;if($Id -eq 'amd'){return (Join-Path $r 'bin')};return $r}
function Validate-Runtime([string]$Id,[string]$Root){switch($Id){'vodka'{(Test-V52PE (Join-Path $Root 'vodka.exe')) -and (Test-Path -LiteralPath (Join-Path $Root 'scripts\get-runtimes.ps1') -PathType Leaf)};'minixs'{Test-Path -LiteralPath (Join-Path $Root 'MiniXS.exe') -PathType Leaf};'amd'{(Test-Path -LiteralPath (Join-Path $Root 'launcher.cmd') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $Root 'bin\launcher.ps1') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $Root 'bin\larp.exe') -PathType Leaf)};'bogdy'{(Test-Path -LiteralPath (Join-Path $Root 'victory-amd.exe') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $Root 'scripts\PLAY_AMD.ps1') -PathType Leaf)}}}
function Get-EngineReadiness([string]$Id,[string]$Game=''){
 $dest=$null;$m=[ordered]@{id=$Id;version='';runtime='';installed=$false;deps=$false;game=$false;save=$false;partial=$false;supported=($Id -ne 'bogdy');ready=$false;recovery=@();error=''}
 try{
  if($Id -eq 'larp'){$m.runtime=Join-Path $Base 'Larp';$m.installed=Test-Path -LiteralPath (Join-Path $m.runtime 'bin\larp.exe') -PathType Leaf;$m.deps=$m.installed;$native=Read-Json (Join-Path $m.runtime 'RTX-v35-engine.json');if($native){$m.version=[string]$native.tag};if(!$m.version -and $m.installed){$m.version='locale'};if($m.installed){$dest=Join-Path $m.runtime 'data\7952987A'}}
  else{
   $st=$null;try{$st=Engine-State $Id}catch{$m.error='Index local illisible : '+$_.Exception.Message}
   if($st){try{$m.version=[string]$st.version;$m.runtime=Engine-Runtime $Id $st;$m.installed=Validate-Runtime $Id $m.runtime}catch{$m.error=$_.Exception.Message}}
   if($m.installed){$m.deps=if($Id -eq 'vodka'){Test-VodkaDeps $m.runtime}else{($Id -ne 'minixs') -or (Test-MiniDeps $m.runtime)};if($m.supported){$dest=Get-DataTitle $Id $st}}
   else{$versions=Join-Path (Engine-Home $Id) 'versions';if(Test-Path -LiteralPath $versions){$m.recovery=@(foreach($d in Get-ChildItem -LiteralPath $versions -Directory){try{$s=Read-Json (Join-Path $d.FullName 'vi-install.json');if($s -and $s.version -eq $d.Name -and $s.archive_hash -match '^[a-fA-F0-9]{64}$' -and (Validate-Runtime $Id (Engine-Runtime $Id $s))){$d.Name}}catch{}})}}
  }
  $m.game=(![string]::IsNullOrWhiteSpace($Game)) -and (Test-Path -LiteralPath $Game -PathType Leaf) -and ([IO.Path]::GetExtension($Game) -ieq '.exe');if($Id -in 'amd','larp','vodka' -and $m.game){$m.game=(Split-Path -Leaf $Game) -ieq 'game_scarlett_master.exe'}
  if($dest){$a=Test-Path -LiteralPath (Join-Path $dest 'saves') -PathType Container;$b=Test-Path -LiteralPath (Join-Path $dest 'storage') -PathType Container;$m.save=$a -and $b;$m.partial=$a -xor $b}
  $m.ready=$m.installed -and $m.deps -and $m.game -and $m.supported
 }catch{$m.error=$_.Exception.Message}
 [pscustomobject]$m
}
function Recover-EngineIndex([string]$Id,[string]$Version){
 Assert-Idle;$health=Get-EngineReadiness $Id;if($health.installed){throw 'Une version valide est deja active. Utiliser Versions.'};if($Version -notin @($health.recovery)){throw 'Version locale non reconnue.'};$meta=Read-Json (Join-Path (Engine-VersionDir $Id $Version) 'vi-install.json');if($Id -eq 'minixs'){if((Get-FileHash -LiteralPath (Join-Path (Engine-Runtime $Id $meta) 'MiniXS.exe') -Algorithm SHA256).Hash -ine $meta.archive_hash){throw 'MiniXS local non conforme au manifeste. Reparation requise.'}};Switch-Version $Id $Version
}
function Test-MiniDeps([string]$Runtime){
 foreach($rel in 'D3D12\D3D12Core.dll','D3D12\d3d12SDKLayers.dll','dlss\nvngx_dlss.dll','dlss\nvngx_dlssg.dll'){
  $file=Join-Path $Runtime $rel
  if(!(Test-Path -LiteralPath $file -PathType Leaf) -or (Get-Item -LiteralPath $file).Length -le 0){return $false}
 }
 return $true
}
function Install-Engine([string]$Id,[bool]$Preview){
 Assert-Idle
 $engineHome=Engine-Home $Id
 Ensure-Dir $Hub;Ensure-Dir $engineHome;Ensure-Dir (Join-Path $engineHome 'versions')
 Write-Host ('Recherche de la release officielle : '+$Catalog[$Id].label)
 $release=Get-Release $Id $Preview
 if(!$release){throw 'Release compatible indisponible. Verifier GitHub et la connexion, puis reessayer.'}
 Write-Host ('Release selectionnee : '+$release.tag)
 $old=Engine-State $Id
 if($Id -eq 'vodka' -and $old -and $old.version -ne $release.tag){Write-Host 'Nouvelle version isolee : progression et mods de la version precedente conserves. Aucune migration automatique.'}
 if($old -and (Version-Rank $old.version) -gt (Version-Rank $release.tag)){Write-Host 'La version active est plus recente. Choisir une version locale pour revenir en arriere.';return}
 $target=Engine-VersionDir $Id $release.tag
 $state=$null
 if(Test-Path -LiteralPath $target){
  Ensure-Dir $target
  $state=Read-Json (Join-Path $target 'vi-install.json')
  if($Id -eq 'vodka' -and !$state -and $old -and $old.version -eq $release.tag -and $old.archive_hash -ieq $release.hash -and (Validate-Runtime $Id (Engine-Runtime $Id $old))){$state=$old;Write-Json (Join-Path $target 'vi-install.json') $state}
  if(!$state -or $state.version -ne $release.tag -or $state.archive_hash -ine $release.hash -or !(Validate-Runtime $Id (Engine-Runtime $Id $state))){throw "Dossier de version non reconnu ou incomplet : $target. Aucun ecrasement. Conserver ce dossier et transmettre le journal."}
  if($Id -eq 'minixs' -and (Get-FileHash -LiteralPath (Join-Path (Engine-Runtime $Id $state) 'MiniXS.exe') -Algorithm SHA256).Hash -ine $release.hash){throw 'MiniXS.exe local ne correspond pas a la release verifiee.'}
  Write-Host 'Version locale reconnue. Reprise sans nouveau telechargement du moteur.'
 }else{
  $file=Fetch-Asset $release
  $stage=Join-Path $engineHome ('.stage-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage
  try{
   Write-Host 'Preparation et validation du moteur...';Write-Host 'PROGRESS=indeterminate'
   if($Id -eq 'minixs'){Copy-Item -LiteralPath $file -Destination (Join-Path $stage 'MiniXS.exe')}else{Expand-Safe $file $stage}
   $candidates=@($stage)+@(Get-ChildItem -LiteralPath $stage -Directory|ForEach-Object {$_.FullName})
   $valid=@($candidates|Where-Object {Validate-Runtime $Id $_})
   if($valid.Count -ne 1){$entries=@(Get-ChildItem -LiteralPath $stage -Name|Select-Object -First 12);throw ('Structure de release non reconnue. Contenu : '+($entries -join ', '))}
   $runtimeRoot=$valid[0];$relative=if($runtimeRoot -eq $stage){'.'}else{Split-Path -Leaf $runtimeRoot}
   if($Id -notin 'bogdy','vodka'){
    $source=if($old){Get-DataTitle $Id $old}else{Join-Path $Base 'Larp\data\7952987A'}
    $sourceSaves=Test-Path -LiteralPath (Join-Path $source 'saves') -PathType Container
    $sourceStorage=Test-Path -LiteralPath (Join-Path $source 'storage') -PathType Container
    if($sourceSaves -and $sourceStorage){Save-Clone $source (Join-Path $runtimeRoot 'data\7952987A') $true;Write-Host 'Copie independante de la progression.'}
    elseif($sourceSaves -or $sourceStorage){if($old){throw 'Progression de la version precedente incomplete : mise a jour reportee.'};Write-Host 'Progression source incomplete : installation sans copie, source conservee.'}
   }
   Carry-Menyoo $Id $old $runtimeRoot
   $state=[ordered]@{version=$release.tag;relative=$relative;archive_hash=$release.hash;previous=if($old){$old.version}else{''};installed=(Get-Date -Format o)}
   Write-Json (Join-Path $stage 'vi-install.json') $state
   Assert-Idle;Move-Item -LiteralPath $stage -Destination $target
   Write-Host ('Moteur verifie et installe : '+$release.tag)
  }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
 }
 # On first install, register the verified runtime even if optional SDK installation fails.
 # During updates the current version stays active until its replacement is ready.
 $currentPath=Join-Path $engineHome 'current.json'
 if(!$old){Write-Json $currentPath $state}
 if($Id -eq 'minixs'){
  $runtimeRoot=Engine-Runtime $Id $state
  if(!(Test-MiniDeps $runtimeRoot)){
   Write-Host 'Installation des composants graphiques MiniXS...';Write-Host 'PROGRESS=indeterminate'
   try{Install-MiniDepsAt $runtimeRoot;if(!(Test-MiniDeps $runtimeRoot)){throw 'Composants attendus non presents.'}}
   catch{throw ('Moteur conserve. Composants MiniXS non finalises : '+$_.Exception.Message+' | Relancer Installer / reparer les dependances ou reessayer la mise a jour. Ancienne version conservee.')}
  }
 }
 if($Id -eq 'vodka'){ $runtimeRoot=Engine-Runtime $Id $state; if(!(Test-VodkaDeps $runtimeRoot)){Install-VodkaDepsAt $runtimeRoot};if(!(Test-VodkaDeps $runtimeRoot)){throw 'Composants Vodka manquants ; reparation requise.'} }
 Assert-Idle
 Write-Json $currentPath $state
 Write-Host ('Version active : '+$release.tag+'. Caches, progression et anciennes versions conserves.')
}
function Switch-Version([string]$Id,[string]$Version){Assert-Idle;$p=Engine-VersionDir $Id $Version;$s=Read-Json (Join-Path $p 'vi-install.json');if(!$s -or $s.version -ne $Version -or !(Validate-Runtime $Id (Engine-Runtime $Id $s))){throw 'Version non reconnue.'};Write-Json (Join-Path (Engine-Home $Id) 'current.json') $s;Write-Host "Version active : $Version. Progression de cette version conservee."}
function Clean-EngineEnv {Get-ChildItem Env:|Where-Object {$_.Name -match '^(LARP_|VICTORY_|MENYOO_|VKD3D_)'}|ForEach-Object {Remove-Item ('Env:'+$_.Name)} }
function Set-IsolatedEnv([string]$Runtime){Clean-EngineEnv;foreach($n in 'cache','data','logs','screenshots','localappdata'){Ensure-Dir (Join-Path $Runtime $n)};$env:LOCALAPPDATA=Join-Path $Runtime 'localappdata';$env:LARP_CACHE_DIR=Join-Path $Runtime 'cache';$env:LARP_DATA_DIR=Join-Path $Runtime 'data';$env:LARP_SCREENSHOT_DIR=Join-Path $Runtime 'screenshots';$env:VICTORY_HOME=Join-Path $Runtime 'localappdata\victory';$env:LARP_PIPELINE_CACHE_DIR=Join-Path $Runtime 'cache\pipelines';$env:VICTORY_CACHE_DIR=$env:LARP_CACHE_DIR;$env:VICTORY_DATA_DIR=$env:LARP_DATA_DIR;$env:LARP_FG_BACKEND='ngx'}
function Install-MiniDeps {Assert-Idle;Install-MiniDepsAt (Engine-Runtime 'minixs' (Engine-State 'minixs'))}
function Install-MiniDepsAt([string]$r){
 $oldLocal=$env:LOCALAPPDATA;Set-IsolatedEnv $r;Push-Location $r
 try{
  foreach($task in 'get-d3d12','get-dlss'){
   $folder=if($task -eq 'get-d3d12'){'D3D12'}else{'dlss'}
   $required=if($task -eq 'get-d3d12'){@('D3D12Core.dll','d3d12SDKLayers.dll')}else{@('nvngx_dlss.dll','nvngx_dlssg.dll')}
   $missing=@($required|Where-Object {$f=Join-Path (Join-Path $r $folder) $_;!(Test-Path -LiteralPath $f -PathType Leaf) -or (Get-Item -LiteralPath $f).Length -le 0})
   if(!$missing.Count){Write-Host ('MiniXS : '+$folder+' deja present.');continue}
   Write-Host ('MiniXS : '+$task+' (telechargement officiel, dossier '+$folder+')')
   $oldError=$ErrorActionPreference
   try{$ErrorActionPreference='Continue';& (Join-Path $r 'MiniXS.exe') $task --dir (Join-Path $r $folder);$code=$LASTEXITCODE}finally{$ErrorActionPreference=$oldError}
   if($code -ne 0){throw "Echec $task (code $code)."}
  }
  if(!(Test-MiniDeps $r)){throw 'Dependances incompletes. Reessayer depuis le launcher.'}
  Write-Host 'Agility SDK et DLSS presents.'
 }finally{Pop-Location;$env:LOCALAPPDATA=$oldLocal;Clean-EngineEnv}
}
function Get-MiniPlan([string]$Profile,[string]$Console){$x=$Console -eq 'Series X';switch($Profile){'Cinema'{$res='1440p';$dlss='quality';$fg='2x'};'Ultra HD'{$res='1440p';$dlss='ultra-quality';$fg='2x'};'Smart Quality'{$res=if($x){'1080p'}else{'1440p'};$dlss=if($x){'quality'}else{'balanced'};$fg='2x'};'Equilibre'{$res='1440p';$dlss=if($x){'performance'}else{'balanced'};$fg='2x'};'Action'{$res='1080p';$dlss='balanced';$fg='2x'};'Auto Intelligence'{$res=if($x){'1080p'}else{'1440p'};$dlss='balanced';$fg='2x'};default{throw 'Profil inconnu.'}};[pscustomobject]@{res=$res;dlss=$dlss;fg=$fg;console=$Console}}
# MiniXS version-local overrides, restricted to existing supported CLI flags.
function Get-VIMiniOverridesPath([string]$Runtime){
 if(!$Runtime -or !(Test-Path -LiteralPath $Runtime -PathType Container)){throw 'Installer MiniXS avant de modifier les options.'}
 $cursor=Get-Item -LiteralPath $Runtime -Force
 while($cursor){if($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Dossier de configuration non standard.'};$cursor=$cursor.Parent}
 $path=Join-Path $Runtime 'vi-launch-overrides.json'
 if(Test-Path -LiteralPath $path){$item=Get-Item -LiteralPath $path -Force;if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Length -gt 16384){throw 'Configuration MiniXS non standard.'}}
 return $path
}
function Convert-VIMiniOverrides($Config){
 $result=[ordered]@{res='';dlss='';framegen='';fps='';stream=''}
 if(!$Config){return [pscustomobject]$result}
 $allowed=@{res=@('','1080p','1440p');dlss=@('','off','quality','balanced','performance','ultra-quality');framegen=@('','off','2x')}
 foreach($key in 'res','dlss','framegen'){
  $value=[string]$Config.$key;if($value -cnotin $allowed[$key]){throw ('Valeur MiniXS non supportée : '+$key)};$result[$key]=$value
 }
 foreach($key in 'fps','stream'){
  $value=[string]$Config.$key;if(!$value){continue}
  $n=0;if(![int]::TryParse($value,[ref]$n)){throw ('Nombre MiniXS invalide : '+$key)}
  if(($key -eq 'fps' -and ($n -lt 30 -or $n -gt 240)) -or ($key -eq 'stream' -and ($n -lt 512 -or $n -gt 32000))){throw ('Valeur MiniXS hors plage : '+$key)}
  $result[$key]=[string]$n
 }
 return [pscustomobject]$result
}
function Get-VIMiniOverrides([string]$Runtime){
 $path=Get-VIMiniOverridesPath $Runtime
 return (Convert-VIMiniOverrides (Read-Json $path))
}
function Get-VIMiniLaunchArgs([string]$Game,$Plan,[string]$Console,$Overrides){
 $o=Convert-VIMiniOverrides $Overrides
 $res=if($o.res){$o.res}else{$Plan.res}
 $dlss=if($o.dlss){$o.dlss}else{$Plan.dlss}
 $fg=if($o.framegen){$o.framegen}else{$Plan.fg}
 $fps=if($o.fps){$o.fps}else{'60'}
 $argsList=@('play',$Game,'--res',$res,'--dlss',$dlss,'--framegen',$fg,'--fg-type','dlss','--fps',$fps)
 if($Console -eq 'Series S'){$argsList+='--series-s'}
 if($o.stream){$argsList+=@('--stream-budget',$o.stream)}elseif($Console -ne 'Series S'){$argsList+=@('--stream-budget','3000')}
 return $argsList
}
function Write-SessionSummary([string]$Path,[string]$Engine,[string]$Version,[string]$Profile,[string]$Console,[string]$Scene,[int]$Code,[double]$Seconds,[string]$Log,[string]$Trial='', [bool]$Mod=$false){$values=@();if(Test-Path -LiteralPath $Log){$values=@(Get-Content -LiteralPath $Log|ForEach-Object {if($_ -match '(?i)([0-9]+(?:\.[0-9]+)?) fps,\s*([0-9]+(?:\.[0-9]+)?) ms/frame.*?,\s*(\d+) draws/frame' -and [int]$Matches[3] -ge 1000){[double]::Parse($Matches[1],[Globalization.CultureInfo]::InvariantCulture)}})};$median=$null;if($values.Count -ge 5){$sort=@($values|Sort-Object);$median=$sort[[int][math]::Floor($sort.Count/2)]};$rec=[ordered]@{date=(Get-Date -Format o);engine=$Engine;version=$Version;profile=$Profile;console=$Console;scene=$Scene;trial=$Trial;mod=$Mod;exit=$Code;seconds=[math]::Round($Seconds);samples=$values.Count;median_engine_fps=$median;note='Periodic engine log samples with >=1000 draws; may include loading; not 1% lows.'};Ensure-Dir (Split-Path -Parent $Path);[IO.File]::AppendAllText($Path,((ConvertTo-Json -InputObject $rec -Compress)+[Environment]::NewLine),$Utf8)}
function Launch-Mini([string]$Game,[string]$Profile,[string]$Console,[string]$Scene,[bool]$Mod){Assert-Idle;$s=Engine-State 'minixs';$r=Engine-Runtime 'minixs' $s;if(!(Validate-Runtime 'minixs' $r)){throw 'Runtime absent.'};if(!(Test-MiniDeps $r)){throw 'Installer Agility + DLSS depuis le bouton Dependances.'};if(!(Test-Path -LiteralPath $Game -PathType Leaf) -or [IO.Path]::GetExtension($Game) -ine '.exe'){throw 'Selectionner un executable local autorise.'};Set-IsolatedEnv $r;$env:LARP_DLSS_PATH=Join-Path $r 'dlss';$env:LARP_STREAMLINE_DIR=Join-Path $r 'dlss';$env:LARP_NO_MODS=if($Mod){'0'}else{'1'};$trial='';if($Profile -eq 'Auto Intelligence'){$trial=Select-MiniTrial $s.version $Console $Scene $Mod;$p=Get-MiniPlan $trial $Console;Write-Host ('Auto-Tuning : '+$trial)}else{$p=Get-MiniPlan $Profile $Console};$overrides=Get-VIMiniOverrides $r;if((Get-V29GpuClass (Get-V29LocalGpu)) -notin 'rtx40','rtx50'){$overrides.framegen='off';Write-Host 'MiniXS: DLSS FG disabled for unconfirmed native support.'};$argsList=@(Get-VIMiniLaunchArgs $Game $p $Console $overrides);Write-Host ('Options graphiques : '+($argsList[2..($argsList.Count-1)] -join ' '));$log=Join-Path $r ('logs\vi-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.log');$clock=[Diagnostics.Stopwatch]::StartNew();$code=1;$guide=$null;try{$guide=Start-V41Guide 'minixs' $r $log $Mod $true}catch{Write-Warning ('Guide : '+$_.Exception.Message)};Write-Host 'Guide en jeu : Pause par defaut (Ctrl + Maj + F11 en secours).';Push-Location $r;try{Write-Host "MiniXS $($s.version) | $Console | $($p.res) DLSS $($p.dlss)";$oldError=$ErrorActionPreference;try{$ErrorActionPreference='Continue';& (Join-Path $r 'MiniXS.exe') @argsList 2>&1 | Tee-Object -FilePath $log | ForEach-Object {Write-Host ([string]$_)};$code=$LASTEXITCODE}finally{$ErrorActionPreference=$oldError}}finally{Stop-V41Guide $guide;Pop-Location;Write-SessionSummary (Join-Path (Engine-Home 'minixs') 'sessions.jsonl') 'minixs' $s.version $Profile $Console $Scene $code $clock.Elapsed.TotalSeconds $log $trial $Mod};if($code -ne 0){throw "MiniXS termine avec code $code. Journal : $log"};Write-Host 'Session terminee.'}
function Launch-Amd([string]$Scene) {Assert-Idle;$s=Engine-State 'amd';$r=Engine-Runtime 'amd' $s;if(!(Validate-Runtime 'amd' $r)){throw 'Runtime absent.'};Set-IsolatedEnv $r;Remove-Item Env:LARP_FG_BACKEND -ErrorAction SilentlyContinue;$started=Get-Date;$log=Join-Path $r 'logs\play.log';Write-Host 'Ouverture du panneau officiel LARP AMD. Selectionner le dossier du jeu puis les reglages natifs.';$ps=Join-Path $PSHOME 'powershell.exe';$arg='-NoProfile -STA -ExecutionPolicy Bypass -File "'+(Join-Path $r 'bin\launcher.ps1')+'"';$guide=$null;try{$guide=Start-V41Guide 'amd' $r $log $true $true}catch{Write-Warning ('Guide : '+$_.Exception.Message)};try{$p=Start-Process -FilePath $ps -ArgumentList $arg -WorkingDirectory $r -PassThru;$p.WaitForExit()}finally{Stop-V41Guide $guide};if((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).LastWriteTime -ge $started){Write-SessionSummary (Join-Path (Engine-Home 'amd') 'sessions.jsonl') 'amd' $s.version 'Panneau natif' 'Non mesure' $Scene $p.ExitCode ((Get-Date)-$started).TotalSeconds $log};Write-Host 'Panneau AMD ferme.'}
function Launch-AmdDirect([string]$Game,[string]$Console,[string]$Scene){
 Assert-Idle;$st=Engine-State 'amd';$r=Engine-Runtime 'amd' $st;if(!(Validate-Runtime 'amd' $r)){throw 'Moteur AMD absent.'};if($Console -notin 'Series S','Series X'){throw 'Mode console invalide.'};if(!(Test-Path -LiteralPath $Game -PathType Leaf) -or (Split-Path -Leaf $Game) -ine 'game_scarlett_master.exe'){throw 'Selectionner le jeu local depuis Parcourir.'}
 $launch=Join-Path $r 'bin\launch.ps1';if(!(Test-Path -LiteralPath $launch -PathType Leaf)){[IO.File]::WriteAllText((Join-Path $r 'game-dir.txt'),(Split-Path -Parent $Game),$Utf8);Write-Host 'Lancement direct indisponible : ouverture du panneau officiel AMD.';Launch-Amd $Scene;return}
 $tokens=$null;$errors=$null;$ast=[System.Management.Automation.Language.Parser]::ParseFile($launch,[ref]$tokens,[ref]$errors);if($errors.Count -or !$ast.ParamBlock -or 'SeriesS' -notin @($ast.ParamBlock.Parameters|ForEach-Object {$_.Name.VariablePath.UserPath})){[IO.File]::WriteAllText((Join-Path $r 'game-dir.txt'),(Split-Path -Parent $Game),$Utf8);Write-Host 'Script de lancement different : ouverture du panneau officiel AMD.';Launch-Amd $Scene;return}
 Set-IsolatedEnv $r;Remove-Item Env:LARP_FG_BACKEND -ErrorAction SilentlyContinue;$gameDir=Split-Path -Parent $Game;[IO.File]::WriteAllText((Join-Path $r 'game-dir.txt'),$gameDir,$Utf8);$argsList=@('-NoLogo','-NoProfile','-ExecutionPolicy','Bypass','-File',$launch);if($Console -eq 'Series S'){$argsList+='-SeriesS'}
 $clock=[Diagnostics.Stopwatch]::StartNew();$code=1;$log=Join-Path $r 'logs\play.log';$started=Get-Date;$guide=$null;try{$guide=Start-V41Guide 'amd' $r $log $true $true}catch{Write-Warning ('Guide : '+$_.Exception.Message)};Write-Host 'Guide en jeu : Pause par defaut (Ctrl + Maj + F11 en secours).';Push-Location $r;try{Write-Host "LARP AMD $($st.version) | $Console | reglages natifs conserves"; & (Join-Path $PSHOME 'powershell.exe') @argsList;$code=$LASTEXITCODE}finally{Stop-V41Guide $guide;Pop-Location;if((Test-Path -LiteralPath $log) -and (Get-Item -LiteralPath $log).LastWriteTime -ge $started){Write-SessionSummary (Join-Path (Engine-Home 'amd') 'sessions.jsonl') 'amd' $st.version 'Reglages natifs' $Console $Scene $code $clock.Elapsed.TotalSeconds $log}}
 if($code -ne 0){throw "LARP AMD termine avec code $code. Journal : $log"}
}
function Carry-Menyoo([string]$Id,$Old,[string]$NewRuntime){
 if(!$Old -or $Id -notin 'minixs','amd'){return};$status=Get-EngineModStatus $Id;if(!$status -or !$status.present){return};$src=$status.dir;$dst=if($Id -eq 'amd'){Join-Path $NewRuntime 'bin\mods'}else{Join-Path $NewRuntime 'mods'};Assert-PlainTree $src;Ensure-Dir $dst
 $n=if($status.enabled){'MenyooDX12.dll'}else{'MenyooDX12.dll.disabled'};if(!(Test-Path -LiteralPath (Join-Path $src 'menyooStuff')) -or (Test-Path -LiteralPath (Join-Path $src 'MenyooDX12.dll')) -eq (Test-Path -LiteralPath (Join-Path $src 'MenyooDX12.dll.disabled'))){throw 'Menyoo incomplet dans ancienne version. Mise a jour reportee.'}
 foreach($name in $n,'menyooStuff'){if(Test-Path -LiteralPath (Join-Path $dst $name)){throw 'Conflit Menyoo dans nouvelle version.'};Copy-Item -LiteralPath (Join-Path $src $name) -Destination (Join-Path $dst $name) -Recurse}
 $oldRecord=Read-Json (Join-Path $src 'vi-menyoo.json');if($oldRecord){$oldRecord.backup='';Write-Json (Join-Path $dst 'vi-menyoo.json') $oldRecord};Write-Host 'Copie independante de Menyoo dans la nouvelle version. Compatibilite a confirmer.'
}

function Get-EngineModStatus([string]$Id){
 if($Id -notin 'minixs','amd'){return $null};$st=Engine-State $Id;if(!$st){return $null};$r=Get-RunnerDir $Id $st;$dir=Join-Path $r 'mods';$dll=Join-Path $dir 'MenyooDX12.dll';$off=$dll+'.disabled';$stuff=Join-Path $dir 'menyooStuff';$record=Read-Json (Join-Path $dir 'vi-menyoo.json');$present=(Test-Path -LiteralPath $dll) -or (Test-Path -LiteralPath $off);$ver='inconnue';if($record -and $record.version){$ver=[string]$record.version}else{$v=Join-Path $stuff 'version.txt';if(Test-Path -LiteralPath $v){$ver=(Get-Content -LiteralPath $v -Raw).Trim()}};[pscustomobject]@{present=$present;enabled=(Test-Path -LiteralPath $dll);version=$ver;backup=if($record){$record.backup}else{''};dir=$dir}
}
function Install-EngineMod([string]$Id){
 Assert-Idle;if($Id -notin 'minixs','amd'){throw 'Chargeur de mods non valide.'};$st=Engine-State $Id;$r=Engine-Runtime $Id $st;$runner=Get-RunnerDir $Id $st;$mods=Join-Path $runner 'mods';Ensure-Dir $mods;Assert-PlainTree $mods
 $dll=Join-Path $mods 'MenyooDX12.dll';$off=$dll+'.disabled';$stuff=Join-Path $mods 'menyooStuff';$state=Join-Path $mods 'vi-menyoo.json';$status=Get-EngineModStatus $Id
 if((Test-Path -LiteralPath $dll) -and (Test-Path -LiteralPath $off)){throw 'Deux DLL Menyoo : operation refusee.'}
 if((Test-Path -LiteralPath (Join-Path $runner 'menyooStuff')) -or (Test-Path -LiteralPath (Join-Path $runner 'dxgi.dll'))){throw 'Proxy ou installation externe : aucune modification.'}
 $other=@(Get-ChildItem -LiteralPath $mods -File|Where-Object {$_.Name -match '(?i)^menyoo.*\.(dll|asi)$' -and $_.FullName -ine $dll});if($other.Count){throw 'Autre DLL Menyoo detectee.'}
 if((Test-Path -LiteralPath $stuff) -ne $status.present){throw 'Installation incomplete : conserver les fichiers et diagnostiquer.'}
 $rel=Get-Release 'mod';if(!$rel){throw 'Release Menyoo indisponible.'};$record=Read-Json $state;$active=if($status.enabled){$dll}else{$off}
 if($status.present -and $record -and $record.version -eq $rel.tag -and (Get-FileHash -LiteralPath $active -Algorithm SHA256).Hash -ieq $record.dll_hash){Write-Host 'Menyoo deja a jour.';return}
 $zip=Fetch-Asset $rel;$stage=Join-Path $r ('.menyoo-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;$backup='';$moved=@();$new=@()
 try{
  Expand-Safe $zip $stage;$a=@(Get-ChildItem -LiteralPath $stage -Recurse -File -Filter 'dxgi.dll'|Where-Object {Test-Path -LiteralPath (Join-Path $_.DirectoryName 'menyooStuff') -PathType Container});if($a.Count -ne 1){throw 'Archive Menyoo non reconnue.'}
  $source=Join-Path $a[0].DirectoryName 'menyooStuff';$hash=(Get-FileHash -LiteralPath $a[0].FullName -Algorithm SHA256).Hash
  if($status.present){foreach($f in Get-ChildItem -LiteralPath $stuff -File -Recurse){$relPath=$f.FullName.Substring($stuff.Length+1);$dest=Join-Path $source $relPath;if($relPath -match '^(menyooConfig\.ini|keybinds\.ini|install_mode\.txt)$' -or $relPath -match '^(vehicles|outfits|weaponloadouts|spooner|plugins|scripts|language|languages)\\' -or !(Test-Path -LiteralPath $dest)){Ensure-Dir (Split-Path -Parent $dest);Copy-Item -LiteralPath $f.FullName -Destination $dest -Force}}}
  Assert-Idle;$backupName='menyoo-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8);$backup=Join-Path $r ('vi-mod-backups\'+$backupName);Ensure-Dir $backup
  foreach($path in $dll,$off,$stuff,$state){if(Test-Path -LiteralPath $path){$dest=Join-Path $backup (Split-Path -Leaf $path);Move-Item -LiteralPath $path -Destination $dest;$moved+=@([pscustomobject]@{from=$path;to=$dest})}}
  $target=if($status.present -and !$status.enabled){$off}else{$dll};Move-Item -LiteralPath $source -Destination $stuff;$new+=$stuff;Copy-Item -LiteralPath $a[0].FullName -Destination $target;$new+=$target
  if((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ine $hash){throw 'DLL installee non conforme.'}
  Write-Json $state ([ordered]@{version=$rel.tag;dll_hash=$hash;archive_hash=$rel.hash;backup=if($status.present){$backupName}else{''}});$new+=$state;Write-Host "Menyoo $($rel.tag) installe dans $Id. Ancienne version conservee : $backup"
 }catch{foreach($path in $new){if(Test-Path -LiteralPath $path){Remove-Item -LiteralPath $path -Recurse -Force}};foreach($m in $moved){Move-Item -LiteralPath $m.to -Destination $m.from};throw}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Restore-EngineMod([string]$Id){
 Assert-Idle;$st=Engine-State $Id;$r=Engine-Runtime $Id $st;$status=Get-EngineModStatus $Id;if(!$status -or $status.backup -notmatch '^menyoo-\d{8}-\d{6}-[a-f0-9]{8}$'){throw 'Aucune ancienne version enregistree.'};$source=Join-Path $r ('vi-mod-backups\'+$status.backup);Assert-PlainTree $source;Assert-PlainTree $status.dir
 $files=@('MenyooDX12.dll','MenyooDX12.dll.disabled','menyooStuff','vi-menyoo.json');if(!(Test-Path -LiteralPath (Join-Path $source 'menyooStuff')) -or (!(Test-Path -LiteralPath (Join-Path $source $files[0])) -and !(Test-Path -LiteralPath (Join-Path $source $files[1])))){throw 'Sauvegarde du mod incomplete.'}
 $hold=Join-Path $r ('vi-mod-backups\before-restore-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $hold;$moved=@();$new=@();try{foreach($n in $files){$path=Join-Path $status.dir $n;if(Test-Path -LiteralPath $path){Move-Item -LiteralPath $path -Destination (Join-Path $hold $n);$moved+=$n};$old=Join-Path $source $n;if(Test-Path -LiteralPath $old){Copy-Item -LiteralPath $old -Destination $path -Recurse;$new+=$path}};Write-Host 'Menyoo precedent restaure.'}catch{foreach($path in $new){if(Test-Path -LiteralPath $path){Remove-Item -LiteralPath $path -Recurse -Force}};foreach($n in $moved){Move-Item -LiteralPath (Join-Path $hold $n) -Destination (Join-Path $status.dir $n)};throw}
}

function Toggle-EngineMod([string]$Id,[bool]$Enabled){Assert-Idle;if($Id -notin 'minixs','amd'){throw 'Moteur non valide.'};$r=Get-RunnerDir $Id (Engine-State $Id);$dll=Join-Path $r 'mods\MenyooDX12.dll';$disabled=$dll+'.disabled';if((Test-Path -LiteralPath $dll) -and (Test-Path -LiteralPath $disabled)){throw 'Deux DLL presentes, operation refusee.'};if($Enabled){if(Test-Path -LiteralPath $disabled){Move-Item -LiteralPath $disabled -Destination $dll};if(!(Test-Path -LiteralPath $dll)){throw 'Menyoo non installe.'}}else{if(Test-Path -LiteralPath $dll){Move-Item -LiteralPath $dll -Destination $disabled}};Write-Host "Menyoo $Id : activation demandee $Enabled."}

function Version-Rank([string]$Tag){if($Tag -notmatch '^(?:v|amd-)(\d+)\.(\d+)(?:\.(\d+))?(?:-rc\.(\d+))?$'){return $null};$patch=0;$rc=9999;if($Matches[3]){$patch=[int]$Matches[3]};if($Matches[4]){$rc=[int]$Matches[4]};[version]::new([int]$Matches[1],[int]$Matches[2],$patch,$rc)}

function Select-MiniTrial([string]$Version,[string]$Console,[string]$Scene,[bool]$Mod){if(!$Scene.Trim()){throw 'Auto-Tuning : renseigner un parcours.'};$candidates=@('Smart Quality','Equilibre','Action');$path=Join-Path (Engine-Home 'minixs') 'sessions.jsonl';$rows=@();if(Test-Path -LiteralPath $path){$rows=@(foreach($line in Get-Content -LiteralPath $path){try{$r=$line|ConvertFrom-Json;if($r.version -eq $Version -and $r.console -eq $Console -and $r.scene -eq $Scene -and [bool]$r.mod -eq $Mod -and $r.trial -in $candidates){$r}}catch{}})};$ranked=@();foreach($c in $candidates){$all=@($rows|Where-Object {$_.trial -eq $c});$valid=@($all|Where-Object {$_.exit -eq 0 -and $_.seconds -ge 120 -and $_.samples -ge 12 -and $null -ne $_.median_engine_fps});$failed=@($all|Where-Object {$_.exit -ne 0});if($valid.Count -lt 2 -and $failed.Count -lt 2 -and $all.Count -lt 4){return $c};if($valid.Count -ge 2 -and $failed.Count -lt 2){$last=@($valid|Select-Object -Last 2|ForEach-Object {[double]$_.median_engine_fps}|Sort-Object);if($last[1] -le 1.2*$last[0]){$ranked+= [pscustomobject]@{name=$c;fps=($last[0]+$last[1])/2;min=$last[0];max=$last[1]}}}};$baseline=$ranked|Where-Object {$_.name -eq 'Smart Quality'}|Select-Object -First 1;if(!$baseline){$best=$ranked|Sort-Object fps -Descending|Select-Object -First 1;if($best){return $best.name};throw 'Aucun profil reproductible. Selectionner un profil manuel et examiner les journaux.'};$best=$ranked|Where-Object {$_.fps -ge 1.10*$baseline.fps -and $_.min -ge $baseline.max}|Sort-Object fps -Descending|Select-Object -First 1;if($best){return $best.name};return $baseline.name}

# First installation only. Known official NVIDIA FULL archive, checked against the shipped base manifest.
function Assert-BaseManifestPath([string]$Relative,[string]$Hash){
 if(!$Relative -or $Relative -match '(^[\\/]|:|(^|[\\/])\.\.?([\\/]|$))' -or $Relative -match '[<>|?*\x00-\x1f]' -or $Hash -notmatch '^[a-fA-F0-9]{64}$'){throw 'Manifest de base invalide.'}
}
function Install-LarpBase {
 Assert-Idle;$dest=Join-Path $Base 'Larp';Ensure-Dir $dest
 if(Test-Path -LiteralPath (Join-Path $dest 'bin\larp.exe')){throw 'LarpCity deja present. Utiliser Versions dans son espace.'}
 if((Test-Path -LiteralPath (Join-Path $dest 'RTX-v35-engine.json')) -or (Test-Path -LiteralPath (Join-Path $dest 'RTX-v35-engine-pending.json'))){throw 'Installation NVIDIA incomplete avec historique. Restaurer le moteur precedent depuis son espace.'}
 $release=[pscustomobject]@{name='larp-v1.3.0-windows-FULL.zip';url='https://github.com/larpcity/larp/releases/download/v1.3.0/larp-v1.3.0-windows-FULL.zip';hash='4b8e5aa91feb90ff199679624efef402dc9864d11773533fc7d075d734873be7';size=132928911L}
 $archive=Fetch-Asset $release;$stage=Join-Path $Hub ('.larp-base-'+[guid]::NewGuid().ToString('N'));$created=New-Object 'System.Collections.Generic.List[string]'
 try{
  Expand-Safe $archive $stage;$src=Join-Path $stage 'Larp';$manifest=@(Read-Json (Join-Path $dest 'v22-engine-manifest.json'));if($manifest.Count -ne 267){throw 'Manifest moteur de base non reconnu.'}
  $files=@($manifest|ForEach-Object {[pscustomobject]@{path=$_.path;sha256=$_.sha256}})
  foreach($m in $files){$rel=[string]$m.path;Assert-BaseManifestPath $rel ([string]$m.sha256);$from=Join-Path $src $rel;$to=Join-Path $dest $rel;if(!(Test-Path -LiteralPath $from -PathType Leaf) -or (Get-FileHash -LiteralPath $from -Algorithm SHA256).Hash -ine $m.sha256){throw "Fichier source incorrect : $rel"};$parent=Split-Path -Parent $to;while($parent -and $parent.StartsWith($dest,[StringComparison]::OrdinalIgnoreCase)){if(Test-Path -LiteralPath $parent){Ensure-Dir $parent};if($parent -ieq $dest){break};$parent=Split-Path -Parent $parent};if(Test-Path -LiteralPath $to){$item=Get-Item -LiteralPath $to -Force;if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or (Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash -ine $m.sha256){throw "Fichier existant different, aucun ecrasement : $rel"}}}
  Assert-Idle;foreach($m in $files){$to=Join-Path $dest $m.path;if(!(Test-Path -LiteralPath $to)){Ensure-Dir (Split-Path -Parent $to);$created.Add($to);[IO.File]::Copy((Join-Path $src $m.path),$to,$false)}}
  $opt=Join-Path $dest 'options.ini';if(!(Test-Path -LiteralPath $opt)){$created.Add($opt);[IO.File]::Copy((Join-Path $src 'options.ini'),$opt,$false)}
  foreach($m in $files){if((Get-FileHash -LiteralPath (Join-Path $dest $m.path) -Algorithm SHA256).Hash -ine $m.sha256){throw 'Verification finale de LarpCity impossible.'}}
  Write-Host 'LarpCity NVIDIA 1.3.0 installe. Ouvrir son espace puis Versions pour les mises a jour.'
 }catch{foreach($to in $created){if(Test-Path -LiteralPath $to -PathType Leaf){Remove-Item -LiteralPath $to -Force}};throw}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}

. (Join-Path $PSScriptRoot 'v52-native.ps1')
