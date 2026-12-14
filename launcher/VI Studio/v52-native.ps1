# VI Studio V52: isolated native Vodka runner and verified mod installation.
function Test-V52PE([string]$Path){
 if(!(Test-Path -LiteralPath $Path -PathType Leaf)){return $false};$b=$null
 try{$f=Get-Item -LiteralPath $Path -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){return $false};$b=[IO.BinaryReader]::new([IO.File]::OpenRead($Path));if($b.BaseStream.Length -lt 256 -or $b.ReadUInt16() -ne 0x5a4d){return $false};$b.BaseStream.Position=60;$off=$b.ReadInt32();if($off -lt 64 -or $off -gt ($b.BaseStream.Length-26)){return $false};$b.BaseStream.Position=$off;if($b.ReadUInt32() -ne 0x4550 -or $b.ReadUInt16() -ne 0x8664){return $false};$b.BaseStream.Position=$off+24;return ($b.ReadUInt16() -eq 0x20b)}catch{return $false}finally{if($b){$b.Dispose()}}
}
# V59.0.29: hardware-aware official runtime preparation, no DLL copying between engines.
function Get-V29GpuClass([string]$Name){
 if($Name -match '(?i)\bRTX\s+50\d{2}\b'){return 'rtx50'}
 if($Name -match '(?i)\bRTX\s+40\d{2}\b'){return 'rtx40'}
 if($Name -match '(?i)\bRTX\s+[23]0\d{2}\b'){return 'rtx-old'}
 if($Name -match '(?i)\bRadeon RX\b'){return 'radeon'}
 if($Name -match '(?i)\bIntel.*\bArc\b'){return 'arc'}
 return 'unknown'
}
function Get-V29LocalGpu {
 if($script:viLiveHardware -and $script:viLiveHardware.gpu){return [string]$script:viLiveHardware.gpu}
 if($null -ne $script:v29GpuName){return $script:v29GpuName}
 $script:v29GpuName=''
 try{
  $rows=@(Get-CimInstance Win32_VideoController -OperationTimeoutSec 5 -ErrorAction Stop|Where-Object {(Get-V29GpuClass $_.Name) -ne 'unknown'})
  if($rows.Count -eq 1){$script:v29GpuName=[string]$rows[0].Name}
 }catch{}
 return $script:v29GpuName
}
function Get-V29VodkaVersion([string]$Runtime){
 foreach($p in @($Runtime,(Split-Path -Parent $Runtime))){
  try{$m=Read-Json (Join-Path $p 'vi-install.json');if($m -and $m.version -match '^v[0-9]+\.[0-9]+\.[0-9]+$'){return [string]$m.version}}catch{}
 }
 return ''
}
function Test-V29VodkaReviewed([string]$Version){return $Version -cin 'v0.7.0','v0.7.1','v0.7.2','v0.7.3'}
function Get-V29VodkaComponents([string]$Gpu,[bool]$Mfg=$false){
 $items=@('D3D12','SDL3')
 switch($Gpu){
  {$_ -in 'rtx40','rtx50'}{$items+=@('DLSS','Streamline');break}
  'rtx-old'{$items+=@('DLSS','FSR');if($Mfg){$items+='Streamline'};break}
  'radeon'{$items+='FSR';break}
  'arc'{$items+='XeSS';break}
 }
 if($Mfg -and $Gpu -in 'rtx-old','rtx40'){$items+='MFG'}
 return $items
}
function Get-V29VodkaPins {
  [pscustomobject]@{component='D3D12';path='D3D12\D3D12Core.dll';sha='70a6d47d335b4a15180544c01a35b84474522a369dc582d85fe057313a3aeaa0'}
  [pscustomobject]@{component='DLSS';path='dlss\nvngx_dlss.dll';sha='d00b5b0ab29c3ca101b70c3a5ecb3a01b7ef33766a3383a28a18623083e6123e'}
  [pscustomobject]@{component='Streamline';path='streamline\sl.interposer.dll';sha='b1d7395aebd7b9722841d64dcf7433680020b6a8e421f851c16d5ba0c2182edf'}
  [pscustomobject]@{component='Streamline';path='streamline\sl.common.dll';sha='38eea3b4209afc455636ea372b5933d65fcc13becec6c84d101dcfc4d8648f75'}
  [pscustomobject]@{component='Streamline';path='streamline\sl.dlss_g.dll';sha='3ed9538df724993bea8a050195a6a78b9c8c8a566d5b05ade477aab3c390e90f'}
  [pscustomobject]@{component='Streamline';path='streamline\sl.reflex.dll';sha='443577e869352436ff7ec8f4d9c90418d3e95368436ce219261e0f4f07a38122'}
  [pscustomobject]@{component='Streamline';path='streamline\sl.pcl.dll';sha='5698c38e722318681f215c9fe68e45b9bedd51378acc699d8eee26e961e57770'}
  [pscustomobject]@{component='Streamline';path='streamline\nvngx_dlssg.dll';sha='8d59d49b36410dd6b62fef2503a5871d347415bd85d943fa0848563a95dd50c7'}
  [pscustomobject]@{component='MFG';path='mfg\MFGUnlocker.dll';sha='ae31d1d40ad47c017e7a61c94b40ee828475ebc544bf4a84711c70b7fa46db7c'}
  [pscustomobject]@{component='FSR';path='fsr\amd_fidelityfx_loader_dx12.dll';sha='e2191d3c0828be45eb8affd4e3ec0378f2293adc345b772a7170edcf3b021ecb'}
  [pscustomobject]@{component='FSR';path='fsr\amd_fidelityfx_upscaler_dx12.dll';sha='aad4fccccb29084a655f9a4f9f613bd22c8c03fb4a0f8840148cc6543b4ccace'}
  [pscustomobject]@{component='FSR';path='fsr\amd_fidelityfx_framegeneration_dx12.dll';sha='e6843252f58b0341a0d80f6a20bc0d840643ee95bc48c22cac08745344577bb6'}
  [pscustomobject]@{component='XeSS';path='xess\libxess.dll';sha='251659dd84a3e84de67c886a4186e01f3eca49b00641906fe38bb6b807e5d5b7'}
  [pscustomobject]@{component='XeSS';path='xess\libxess_fg.dll';sha='ec5e0c65e075570c6ede72618bb666d0be0c2e10b2ea9762c0fe8cb8e375ab27'}
  [pscustomobject]@{component='XeSS';path='xess\libxell.dll';sha='d2030dcd694fda8f2ec7e044b13e6db8f0b56d4ba9113a5efad334e3f3ded8c7'}
  [pscustomobject]@{component='SDL3';path='SDL3.dll';sha='66844f10251cc1c10619ed5d8e4e3224f564900ee6d69ba87d63de782addae40'}
}
function Test-V29VodkaComponent([string]$Runtime,[string]$Component,[switch]$VerifyHash){
 $rows=@(Get-V29VodkaPins|Where-Object {$_.component -ceq $Component})
 if(!$rows.Count){return $false}
 foreach($row in $rows){
  $file=Join-Path $Runtime $row.path
  if(!(Test-V52PE $file)){return $false}
  if($VerifyHash){try{if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ine $row.sha){return $false}}catch{return $false}}
 }
 return $true
}
function Test-VodkaDeps([string]$Runtime){
 # For unreviewed versions retain the existing basic readiness gate; native updater owns their SDKs.
 if(!(Test-V29VodkaReviewed (Get-V29VodkaVersion $Runtime))){return (Test-V52PE (Join-Path $Runtime 'D3D12\D3D12Core.dll'))}
 foreach($name in (Get-V29VodkaComponents (Get-V29GpuClass (Get-V29LocalGpu)))){if(!(Test-V29VodkaComponent $Runtime $name)){return $false}}
 return $true
}
function Get-V29VodkaPreferencePath([string]$Runtime){
 $cursor=Get-Item -LiteralPath $Runtime -Force
 while($cursor){if($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Runtime path is a link.'};$cursor=$cursor.Parent}
 $path=Join-Path $Runtime 'vi-graphics-profile.json'
 if(Test-Path -LiteralPath $path){$item=Get-Item -LiteralPath $path -Force;if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Length -gt 4096){throw 'Invalid graphics profile file.'}}
 return $path
}
function Get-V29VodkaPreference([string]$Runtime){
 $o=Read-Json (Get-V29VodkaPreferencePath $Runtime)
 if(!$o){return [pscustomobject]@{mode='native';resolution='';mfg=$false}}
 if($o.mode -cnotin 'native','quality','balanced','fps' -or [string]$o.resolution -cnotin '','1920x1080','2560x1440' -or $o.mfg -isnot [bool]){throw 'Invalid Vodka graphics profile.'}
 return [pscustomobject]@{mode=[string]$o.mode;resolution=[string]$o.resolution;mfg=[bool]$o.mfg}
}
function Get-V29VodkaPlan([string]$Gpu,[string]$Mode,[string]$Resolution,[bool]$Mfg){
 if($Mode -eq 'native' -or $Gpu -eq 'unknown'){return @{}}
 if($Mode -cnotin 'quality','balanced','fps'){throw 'Invalid graphics mode.'}
 $up=if($Gpu -in 'rtx40','rtx50','rtx-old'){'dlss'}elseif($Gpu -eq 'radeon'){'fsr'}else{'xess'}
 $gen=$up
 if($Gpu -eq 'rtx-old' -and !$Mfg -and $Mode -ne 'quality'){$up='fsr';$gen='fsr'}
 $scale=switch($Mode){'quality'{'quality'};'balanced'{'balanced'};'fps'{'performance'}}
 $plan=@{LARP_UPSCALER=$up;LARP_UPSCALER_SCALE=$scale;LARP_FRAME_GENERATOR=$gen;LARP_FRAME_GENERATION=if($Mode -eq 'quality'){'off'}else{'2x'};LARP_FRAME_RATE='60'}
 if($Resolution -cin '1920x1080','2560x1440'){$plan['LARP_RESOLUTION']=$Resolution}
 if($Gpu -in 'rtx40','rtx50','rtx-old'){$plan['LARP_REFLEX']='on'}
 if($gen -eq 'xess' -and $Mode -ne 'quality'){$plan['LARP_XESS_FG']='2'}
 return $plan
}
function Install-VodkaDepsAt([string]$Runtime,[switch]$Mfg){
 Assert-Idle;if(!(Validate-Runtime 'vodka' $Runtime)){throw 'Runtime Vodka incomplet.'}
 $gpu=Get-V29GpuClass (Get-V29LocalGpu);$reviewed=Test-V29VodkaReviewed (Get-V29VodkaVersion $Runtime)
 if($Mfg -and (!$reviewed -or $gpu -notin 'rtx-old','rtx40')){throw 'Optional MFG is not validated for this GPU/engine version.'}
 # Delegate downloads to the verified engine package's own hash/signature-checking installer.
 $components=if($reviewed){@(Get-V29VodkaComponents $gpu ([bool]$Mfg))}else{@('D3D12','DLSS','Streamline','SDL3')}
 $list=$components -join ',';Write-Host ('Vodka official runtimes: '+$list)
 Push-Location -LiteralPath $Runtime
 try{
  & (Join-Path $PSHOME 'powershell.exe') -NoProfile -ExecutionPolicy Bypass -Command ("& '.\scripts\get-runtimes.ps1' -Components "+$list)
  if($LASTEXITCODE -ne 0){throw "Installation runtime : code $LASTEXITCODE"}
 }finally{Pop-Location}
 if($reviewed){foreach($name in $components){if(!(Test-V29VodkaComponent $Runtime $name -VerifyHash)){throw "Runtime verification failed: $name"}}}
 elseif(!(Test-VodkaDeps $Runtime)){throw 'Agility SDK non detecte.'}
 if($Mfg){$pref=Get-V29VodkaPreference $Runtime;$pref.mfg=$true;Write-Json (Get-V29VodkaPreferencePath $Runtime) $pref}
}
function Launch-Vodka([string]$Game,[string]$Console,[bool]$Mod){
 Assert-Idle;$health=Get-EngineReadiness 'vodka' $Game;if(!$health.ready){throw 'Vodka, Agility ou jeu local manquant.'};$r=$health.runtime;Set-IsolatedEnv $r
 # Vodka chooses its own presentation backend; do not inherit the MiniXS NGX default.
 Remove-Item Env:LARP_FG_BACKEND -ErrorAction SilentlyContinue
 foreach($pair in @(@('LARP_DLSS_PATH','dlss'),@('LARP_STREAMLINE_DIR','streamline'),@('LARP_FSR_PATH','fsr'),@('LARP_XESS_PATH','xess'))){$p=Join-Path $r $pair[1];if(Test-Path -LiteralPath $p -PathType Container){Set-Item ('Env:'+$pair[0]) $p}}
 $profile='Natif'
 if(Test-V29VodkaReviewed $health.version){
  $gpu=Get-V29GpuClass (Get-V29LocalGpu);$pref=Get-V29VodkaPreference $r
  foreach($name in (Get-V29VodkaComponents $gpu)){if(!(Test-V29VodkaComponent $r $name -VerifyHash)){throw "Runtime verification failed: $name. Repair dependencies."}}
  $mfg=$pref.mfg -and $gpu -in 'rtx-old','rtx40' -and (Test-V29VodkaComponent $r 'MFG' -VerifyHash) -and (Test-V29VodkaComponent $r 'Streamline' -VerifyHash)
  if($mfg){$env:LARP_MFG_UNLOCKER=Join-Path $r 'mfg\MFGUnlocker.dll'}elseif($pref.mfg){Write-Warning 'Optional MFG unavailable; standard graphics path retained.'}
  $plan=Get-V29VodkaPlan $gpu $pref.mode $pref.resolution ([bool]$mfg)
  if($plan.Count){foreach($key in $plan.Keys){Set-Item ('Env:'+$key) $plan[$key]};$profile=$pref.mode;Write-Host ('VIStudio graphics: '+$profile+' / '+(($plan.Keys|Sort-Object|ForEach-Object {$_+'='+$plan[$_]}) -join ' '))}
 }
 $env:LARP_NO_MODS=if($Mod){'0'}else{'1'};$mode=if($Console -eq 'Series X'){'series-x'}else{'series-s'}
 $log=Join-Path $r ('logs\vi-vodka-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.log');$start=Get-Date;Write-Host "VODKA $($health.version) | $mode | mods=$Mod"
 Push-Location -LiteralPath $r;$oldPreference=$ErrorActionPreference;try{$ErrorActionPreference='Continue';& (Join-Path $r 'vodka.exe') run $Game --execute --console $mode 2>&1 | ForEach-Object { $line=[string]$_;[IO.File]::AppendAllText($log,$line+[Environment]::NewLine,$Utf8);Write-Host $line };$code=$LASTEXITCODE}finally{$ErrorActionPreference=$oldPreference;Pop-Location}
 Write-SessionSummary (Join-Path (Engine-Home 'vodka') 'sessions.jsonl') 'vodka' $health.version $profile $Console 'Session Vodka' $code ((Get-Date)-$start).TotalSeconds $log '' $Mod
 if($code -ne 0){throw "Vodka a termine avec le code $code. Journal : $log"}
}
function Get-V52ModRelease([string]$Repo,[string]$Pattern){
 [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
 $r=Invoke-RestMethod -Uri ('https://api.github.com/repos/'+$Repo+'/releases?per_page=20') -Headers @{'User-Agent'='VI-Studio-V52';Accept='application/vnd.github+json'} -TimeoutSec 30
 foreach($release in @($r)){if($release.draft -or [string]$release.tag_name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,69}$'){continue};$assets=@($release.assets|Where-Object {$_.name -match $Pattern});if($assets.Count -ne 1){continue};$a=$assets[0];$url='https://github.com/'+$Repo+'/releases/download/'+$release.tag_name+'/'+$a.name;if($a.browser_download_url -cne $url -or [string]$a.digest -notmatch '^sha256:[a-fA-F0-9]{64}$' -or [long]$a.size -le 0 -or [long]$a.size -gt 150MB){continue};return [pscustomobject]@{tag=$release.tag_name;name=$a.name;url=$url;hash=([string]$a.digest).Substring(7);size=[long]$a.size}}
 throw 'Aucune archive officielle correspondant au profil avec SHA-256 disponible.'
}
function Copy-V52ModFiles($Plan){
 # Preflight entire plan, reject links and any different existing binary or asset.
 foreach($p in $Plan){$d=Split-Path -Parent $p.dst;while($d){if(Test-Path -LiteralPath $d){$item=Get-Item -LiteralPath $d -Force;if(!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw "Dossier non standard : $d"}};$next=Split-Path -Parent $d;if($next -eq $d){break};$d=$next};if(Test-Path -LiteralPath $p.dst){$f=Get-Item -LiteralPath $p.dst -Force;if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Cible non standard.'};if((Get-FileHash -LiteralPath $p.dst).Hash -ne (Get-FileHash -LiteralPath $p.src).Hash){if($p.keep){continue};throw "Conflit : $($p.dst). Aucun remplacement."}}}
 $written=@();try{foreach($p in $Plan){if(Test-Path -LiteralPath $p.dst){continue};Ensure-Dir (Split-Path -Parent $p.dst);[IO.File]::Copy($p.src,$p.dst,$false);$written+= $p.dst}}catch{foreach($d in $written){Remove-Item -LiteralPath $d -Force -ErrorAction SilentlyContinue};throw};Write-Host "$($written.Count) fichiers ajoutes ; aucun fichier existant remplace."
}
function Configure-V52Builder([string]$Id){
 Assert-Idle;if($Id -ne 'larp'){throw 'Riptide automatique uniquement pour le profil LarpCity documente.'};$mods=Join-Path $Base 'Larp\mods';if(!(Test-V52PE (Join-Path $mods 'Riptide.asi'))){throw 'Riptide.asi x64 absent.'};if(Test-Path -LiteralPath (Join-Path $mods 'VIHomeStudio.asi')){throw 'Conflit avec VIHomeStudio.asi.'};$dir=Join-Path $mods 'Riptide';Assert-PlainTree $dir;Ensure-Dir $dir
 $settings=Join-Path $dir 'settings.ini';$fav=Join-Path $dir 'objects.txt';$lines=@();if(Test-Path -LiteralPath $settings){$lines=@([IO.File]::ReadAllLines($settings))};$new=@();$seen=$false;foreach($line in $lines){if($line -match '^\s*(\w+_key)\s*=\s*(.*?)\s*$'){if($Matches[1] -ine 'builder_key' -and $Matches[2] -in 'Num +','0x6b'){throw 'Num + deja affecte a une autre commande.'};if($Matches[1] -ieq 'builder_key'){if(!$seen){$new+='builder_key=Num +';$seen=$true};continue}};$new+=$line};if(!$seen){$new+='builder_key=Num +'}
 $old=@();if(Test-Path -LiteralPath $fav){$old=@([IO.File]::ReadAllLines($fav))};$keys=@{};foreach($line in $old){if($line -match '^\s*(?:0x)?([0-9a-fA-F]{1,16})(?:\s|$)'){$keys[$Matches[1].PadLeft(16,'0').ToUpperInvariant()]=$true}}
 $cat=Join-Path $Base 'VI-Construction-V50\VI-Home-Studio-0.4\native\native-catalog.tsv';if(!(Test-Path -LiteralPath $cat)){throw 'Catalogue absent.'};$count=0;foreach($line in [IO.File]::ReadAllLines($cat)){if($line -match '^([0-9A-Fa-f]{16})\s+(\w+)$'){$key=$Matches[1].ToUpperInvariant();$name=$Matches[2];if(!$keys.ContainsKey($key)){$old+='0x'+$key+' '+$name;$keys[$key]=$true;$count++}}}
 $backup=Join-Path $Hub ('builder-backup-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $backup;$paths=@($settings,$fav);foreach($p in $paths){if(Test-Path -LiteralPath $p){Copy-Item -LiteralPath $p -Destination (Join-Path $backup (Split-Path -Leaf $p))}};try{[IO.File]::WriteAllLines($settings,[string[]]$new,$Utf8);[IO.File]::WriteAllLines($fav,[string[]]$old,$Utf8)}catch{foreach($p in $paths){$src=Join-Path $backup (Split-Path -Leaf $p);if(Test-Path -LiteralPath $src){Copy-Item -LiteralPath $src -Destination $p -Force}else{Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue}};throw};Write-Host "Catalogue : $count favoris ajoutes. Num + configure. Sauvegarde : $backup"
}
function Install-V52Builder([string]$Id){
 Assert-Idle;if($Id -ne 'larp'){throw 'Riptide automatique limite a LarpCity.'};$r=Join-Path $Base 'Larp';if(!(Test-V52PE (Join-Path $r 'bin\larp.exe'))){throw 'LarpCity absent.'};$mods=Join-Path $r 'mods';foreach($n in 'Kerosene.asi','VIHomeStudio.asi'){if(Test-Path -LiteralPath (Join-Path $mods $n)){throw "Conflit possible : $n"}};if(Test-Path -LiteralPath (Join-Path $mods 'ViceHook.dll')){throw 'Autre ViceHook dans mods. Verifier le chargeur avant installation.'}
 $rel=Get-V52ModRelease 'Dev-gu/Riptide' '^Riptide-[A-Za-z0-9._-]+-larp\.zip$';$zip=Fetch-Asset $rel;$stage=Join-Path $Hub ('.v52-mod-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;try{Expand-Safe $zip $stage;$hook=Join-Path $stage 'bin\ViceHook.dll';$asi=Join-Path $stage 'mods\Riptide.asi';if(!(Test-V52PE $hook) -or !(Test-V52PE $asi)){throw 'Structure officielle Riptide non reconnue.'};$assets=Join-Path $stage 'mods\Riptide';if(!(Test-Path -LiteralPath $assets -PathType Container)){throw 'Donnees Riptide absentes.'};$plan=@(@{src=$hook;dst=Join-Path $r 'bin\ViceHook.dll';keep=$false},@{src=$asi;dst=Join-Path $mods 'Riptide.asi';keep=$false});foreach($f in Get-ChildItem -LiteralPath $assets -File -Recurse){$relpath=$f.FullName.Substring($assets.Length+1);$plan+=@{src=$f.FullName;dst=Join-Path (Join-Path $mods 'Riptide') $relpath;keep=($f.Name -in 'settings.ini','objects.txt')}};Copy-V52ModFiles $plan;Configure-V52Builder 'larp'}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Install-V52Kerosene([string]$Id){
 Assert-Idle;if($Id -ne 'vodka'){throw 'Installation Kerosene integree uniquement pour Vodka.'};$r=Engine-Runtime 'vodka' (Engine-State 'vodka');if(!(Validate-Runtime 'vodka' $r)){throw 'Vodka absent.'};$mods=Join-Path $r 'mods';foreach($n in 'Riptide.asi','VIHomeStudio.asi'){if(Test-Path -LiteralPath (Join-Path $mods $n)){throw "Conflit potentiel : $n"}};if(Test-Path -LiteralPath (Join-Path (Split-Path -Parent $r) 'mods\ViceHook.dll')){throw 'ViceHook parent detecte : configuration ambigue.'}
 $rel=Get-V52ModRelease 'ACDevkit/Kerosene' '^Kerosene-[A-Za-z0-9._-]+-larp\.zip$';$zip=Fetch-Asset $rel;$stage=Join-Path $Hub ('.v52-mod-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;try{Expand-Safe $zip $stage;$proxy=Join-Path $stage 'bin\xinput1_4.dll';$hook=Join-Path $stage 'mods\ViceHook.dll';$asi=Join-Path $stage 'mods\Kerosene.asi';foreach($p in $proxy,$hook,$asi){if(!(Test-V52PE $p)){throw 'Structure Kerosene non reconnue.'}};$assets=Join-Path $stage 'mods\Kerosene';if(!(Test-Path -LiteralPath $assets -PathType Container)){throw 'Donnees Kerosene absentes.'};$plan=@(@{src=$proxy;dst=Join-Path $r 'xinput1_4.dll';keep=$false},@{src=$hook;dst=Join-Path $mods 'ViceHook.dll';keep=$false},@{src=$asi;dst=Join-Path $mods 'Kerosene.asi';keep=$false});foreach($f in Get-ChildItem -LiteralPath $assets -File -Recurse){$relpath=$f.FullName.Substring($assets.Length+1);$plan+=@{src=$f.FullName;dst=Join-Path (Join-Path $mods 'Kerosene') $relpath;keep=$false}};Copy-V52ModFiles $plan;Write-Host 'Kerosene installe. F4 en mode histoire. Test de chargement requis.'}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}

function Get-V52VodkaRelease { [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12;$r=Invoke-RestMethod -Uri 'https://api.github.com/repos/skuza-oss/vodka/releases/latest' -Headers @{'User-Agent'='VI-Studio-V51';Accept='application/vnd.github+json'} -TimeoutSec 30;$tag=[string]$r.tag_name;if($r.draft -or $r.prerelease -or $tag -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,69}$'){throw 'Release stable non reconnue.'};$a=@($r.assets|Where-Object {$_.name -ceq 'vodka-win64.zip'});if($a.Count -ne 1){throw 'Archive Windows officielle absente.'};$a=$a[0];$url='https://github.com/skuza-oss/vodka/releases/download/'+$tag+'/vodka-win64.zip';if($a.browser_download_url -cne $url -or [long]$a.size -le 0 -or [long]$a.size -gt 1GB){throw 'Asset invalide.'};$hash='';if([string]$a.digest -match '^sha256:([a-fA-F0-9]{64})$'){$hash=$Matches[1]}else{$sum=@($r.assets|Where-Object {$_.name -ceq 'SHA256SUMS.txt'});$su='https://github.com/skuza-oss/vodka/releases/download/'+$tag+'/SHA256SUMS.txt';if($sum.Count -ne 1 -or $sum[0].browser_download_url -cne $su -or [long]$sum[0].size -gt 65536 -or [long]$sum[0].size -le 0){throw 'SHA-256 officiel absent.'};$raw=(Invoke-WebRequest -UseBasicParsing -Uri $su -TimeoutSec 30).Content;$found=@($raw -split "`n"|Where-Object {$_ -match '^\s*[a-fA-F0-9]{64}\s+\*?vodka-win64\.zip\s*$'});if($found.Count -ne 1){throw 'Checksum ambigu.'};$hash=($found[0].Trim() -split '\s+')[0]};[pscustomobject]@{tag=$tag;name='vodka-win64.zip';url=$url;hash=$hash;size=[long]$a.size;rank=(Version-Rank $tag);preview=$false}}
