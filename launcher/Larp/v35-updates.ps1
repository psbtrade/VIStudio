# V35 official component updater. Imported by worker only; no network on import.
$script:V35BaseHash='486050EC3B81A4688138F298DB549116249FFE67E558EEB55B51638903C4115C'
$script:V35EngineState=Join-Path $Root 'RTX-v35-engine.json'
$script:V35EngineManifest=Join-Path $Root 'RTX-v35-engine-manifest.json'
$script:V35Pending=Join-Path $Root 'RTX-v35-engine-pending.json'
$script:V35UpdateStatus=Join-Path $Root 'logs\v35-updates.json'
function Write-V35Json($Path,$Value) {
    $tmp=$Path+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try {[IO.File]::WriteAllText($tmp,(ConvertTo-Json -InputObject $Value -Depth 10),$Utf8);if(Test-Path -LiteralPath $Path){[IO.File]::Replace($tmp,$Path,($Path+'.bak'))}else{[IO.File]::Move($tmp,$Path)}}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
}
function Get-V35EngineState {
    if(Test-Path -LiteralPath $script:V35EngineState){return (Get-Content -LiteralPath $script:V35EngineState -Raw|ConvertFrom-Json)}
    return [pscustomobject]@{tag='v1.3.0';sha256=$script:V35BaseHash}
}
function Assert-V35Engine {
    if(Test-Path -LiteralPath $script:V35Pending){throw 'Mise a jour moteur interrompue. Cliquer sur Restaurer le moteur precedent.'}
    $s=Get-V35EngineState
    if($s.sha256 -notmatch '^[a-fA-F0-9]{64}$' -or (Get-FileHash -LiteralPath (Join-Path $Root 'bin\larp.exe') -Algorithm SHA256).Hash -ine $s.sha256){throw 'Moteur non reconnu ou modifie. Restaurer une version verifiee dans Mises a jour.'}
}
function Get-V35ManifestPath {if(Test-Path -LiteralPath $script:V35EngineManifest){return $script:V35EngineManifest};return (Join-Path $Root 'v22-engine-manifest.json')}
function Get-V35VersionKey([string]$Tag){
    if(!($Tag -match '^v(\d+)\.(\d+)\.(\d+)(?:-rc\.(\d+))?$')){return $null}
    $rc=9999;if($Matches[4]){$rc=[int]$Matches[4]};return [version]::new([int]$Matches[1],[int]$Matches[2],[int]$Matches[3],$rc)
}
function Get-V35Release([string]$Kind,[bool]$Preview=$false){
    $repo=if($Kind -eq 'engine'){'larpcity/larp'}else{'joeplenty/menyoo-dx12'}
    [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $headers=@{'User-Agent'='LARP-Studio-V35';'Accept'='application/vnd.github+json'}
    $uri="https://api.github.com/repos/$repo/releases?per_page=30"
    $releases=@();$apiError=$null
    try{$response=Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 15 -ErrorAction Stop;$releases=@($response)}catch{$apiError=$_.Exception.Message}
    # The GitHub list can be empty while a tagged release remains accessible.
    if(!$Preview){try{$latest=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/latest" -Headers $headers -TimeoutSec 15 -ErrorAction Stop;$releases+=@($latest)}catch{if(!$releases.Count){$apiError=$_.Exception.Message}}}
    elseif($Kind -eq 'engine' -and !@($releases|Where-Object {$_.tag_name -eq 'v1.3.1-rc.3'}).Count){try{$known=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases/tags/v1.3.1-rc.3" -Headers $headers -TimeoutSec 15 -ErrorAction Stop;$releases+=@($known)}catch{if(!$releases.Count){$apiError=$_.Exception.Message}}}
    if(!$releases.Count -and $apiError){throw $apiError}
    $found=@(foreach($r in $releases){
        if($r.draft -or (!$Preview -and $r.prerelease) -or ($Preview -and !$r.prerelease)){continue}
        $tag=[string]$r.tag_name;$key=Get-V35VersionKey $tag;if(!$key){continue}
        if($Kind -eq 'engine'){$pattern='^larp-'+[regex]::Escape($tag)+'-windows(?:-nvidia)?-UPDATE\.zip$'}else{$pattern='^Menyoo-DX12-'+[regex]::Escape($tag)+'-Windows-x64\.zip$'}
        $a=@($r.assets|Where-Object {$_.name -match $pattern});if($a.Count -ne 1){continue};$a=$a[0]
        $expectedUrl="https://github.com/$repo/releases/download/$tag/$($a.name)"
        if($a.browser_download_url -cne $expectedUrl){continue}
        $sha='';if([string]$a.digest -match '^sha256:([a-fA-F0-9]{64})$'){$sha=$Matches[1]}
        if(!$sha){$m=[regex]::Match([string]$r.body,([regex]::Escape([string]$a.name)+'[^\r\n]{0,40}?([a-fA-F0-9]{64})'));if($m.Success){$sha=$m.Groups[1].Value}}
        $exeSha='';if($Kind -eq 'engine'){$m=[regex]::Match([string]$r.body,'(?i)bin[\\/]larp\.exe[^\r\n]{0,40}?([a-f0-9]{64})');if($m.Success){$exeSha=$m.Groups[1].Value}}
        [pscustomobject]@{tag=$tag;key=$key;name=[string]$a.name;url=$expectedUrl;sha256=$sha;exeSha=$exeSha;size=[long]$a.size;prerelease=[bool]$r.prerelease;page=[string]$r.html_url}
    })
    return ($found|Sort-Object key -Descending|Select-Object -First 1)
}
function Get-V35Download($Release){
    if(!$Release -or $Release.sha256 -notmatch '^[a-fA-F0-9]{64}$' -or $Release.size -le 0 -or $Release.size -gt 1GB){throw 'Archive sans empreinte SHA256 ou taille acceptable. Installation refusee.'}
    $dir=Join-Path $Root 'RTX-downloads';New-Item -ItemType Directory -Path $dir -Force|Out-Null;Assert-PlainDirectory $dir
    $file=Join-Path $dir ($Release.sha256.Substring(0,12)+'-'+$Release.name)
    if(Test-Path -LiteralPath $file){if((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ieq $Release.sha256){return $file};throw 'Cache de telechargement invalide. Supprimer uniquement le ZIP indique.'}
    $tmp=$file+'.part-'+[guid]::NewGuid().ToString('N')
    try{Write-Host "Telechargement officiel $($Release.name) ($([math]::Round($Release.size/1MB)) Mio)..."
        $req=[Net.HttpWebRequest]::Create($Release.url);$req.UserAgent='LARP-Studio-V35';$req.Timeout=30000;$req.ReadWriteTimeout=30000;$req.AllowAutoRedirect=$true
        $resp=$req.GetResponse()
        try{if($resp.ResponseUri.Scheme -ne 'https'){throw 'Redirection non HTTPS refusee.'};$in=$resp.GetResponseStream();$out=[IO.File]::Open($tmp,[IO.FileMode]::CreateNew)
            try{$buf=New-Object byte[] 262144;$got=0L;$last=-5;$clock=[Diagnostics.Stopwatch]::StartNew();while(($n=$in.Read($buf,0,$buf.Length)) -gt 0){$got+=$n;if($got -gt $Release.size -or $clock.Elapsed.TotalMinutes -gt 15){throw 'Limite de taille ou de temps atteinte.'};$out.Write($buf,0,$n);$pct=[int][math]::Floor(100*$got/$Release.size);if($pct -ge $last+5){Write-Host "STUDIO_PROGRESS=$pct";$last=$pct}}}finally{$out.Dispose();$in.Dispose()}
        }finally{$resp.Dispose()}
        Write-Host 'STUDIO_PROGRESS=indeterminate';Write-Host 'Verification SHA256...' 
        if((Get-Item -LiteralPath $tmp).Length -ne $Release.size -or (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ine $Release.sha256){throw 'Taille ou SHA256 incorrect. Aucun fichier installe.'}
        Move-Item -LiteralPath $tmp -Destination $file;Write-Host 'Archive SHA256 verifiee.';return $file
    }finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
}
function Expand-V35Archive([string]$File,[string]$Stage){
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip=[IO.Compression.ZipFile]::OpenRead($File);$seen=@{};$total=0L
    try{foreach($e in $zip.Entries){$name=$e.FullName.Replace('\','/').TrimEnd('/');$total+=$e.Length
        if(!$name -or $name -match '(^/|(^|/)\.\.?(/|$)|:|[\x00-\x1f]|//|[. ](/|$))' -or $seen.ContainsKey($name) -or $total -gt 3GB -or (($e.ExternalAttributes -shr 16) -band 0xF000) -eq 0xA000){throw 'Archive : chemin, lien ou taille non autorise.'};$seen[$name]=$true
    }}finally{$zip.Dispose()}
    [IO.Compression.ZipFile]::ExtractToDirectory($File,$Stage)
}
function Assert-V35Target([string]$Rel){
    if($Rel -notmatch '^(bin\\(?:larp\.exe|launch\.ps1|configure\.ps1|(?:D3D12|dlss|fsr|shader-replace)\\[^:]+|(?:msvcp140|vcruntime140|vcruntime140_1)\.dll)|BUILD\.txt|README\.txt|LICENSE\.txt|[A-Za-z0-9_-]+\.md|controls\.example\.ini|user\.example\.ps1|user\.example\.env|configure\.cmd|series-[sx]\.cmd|update-from-old-folder\.cmd)$'){throw "Fichier moteur non pris en charge : $Rel"}
    if($Rel -match '(^|\\)\.\.?(\\|$)'){throw 'Chemin relatif invalide.'}
    $p=Join-Path $Root $Rel;$parent=Split-Path -Parent $p
    while($parent -and $parent.StartsWith($Root,[StringComparison]::OrdinalIgnoreCase)){if(Test-Path -LiteralPath $parent){Assert-PlainDirectory $parent};if($parent -ieq $Root){break};$parent=Split-Path -Parent $parent}
    if(Test-Path -LiteralPath $p){$i=Get-Item -LiteralPath $p -Force;if($i.PSIsContainer -or ($i.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Destination non ordinaire.'}}
}
function Install-V35Engine($Release){
    Assert-Closed;Assert-V35Engine
    $old=Get-V35EngineState;if($Release.key -le (Get-V35VersionKey $old.tag)){Write-Host 'Moteur deja a jour ou plus recent.';return}
    if($Release.key.Major -ne 1 -or $Release.key.Minor -ne 3){throw 'Nouvelle branche moteur : compatibilite launcher a valider avant installation.'}
    $zip=Get-V35Download $Release;$stage=Join-Path $Root ('.v35-engine-'+[guid]::NewGuid().ToString('N'));$backup=New-Backup 'v35-engine';$changes=New-Object 'System.Collections.Generic.List[object]';$started=$false
    try{
        Expand-V35Archive $zip $stage
        $src=Join-Path $stage 'Larp';if(!(Test-Path -LiteralPath (Join-Path $src 'bin\larp.exe') -PathType Leaf)){throw 'Structure UPDATE inattendue.'}
        $hash=(Get-FileHash -LiteralPath (Join-Path $src 'bin\larp.exe') -Algorithm SHA256).Hash
        if($Release.exeSha -and $hash -ine $Release.exeSha){throw 'SHA256 du binaire different des notes officielles.'}
        $manifest=@{};foreach($f in (Get-Content -LiteralPath (Get-V35ManifestPath) -Raw|ConvertFrom-Json)){$manifest[[string]$f.path]=[string]$f.sha256}
        foreach($f in Get-ChildItem -LiteralPath $src -Recurse -File){$rel=$f.FullName.Substring($src.Length+1)
            if($rel -eq '2b-Optional-Defender-Exclusion-RunAsAdmin.bat'){continue}
            if($rel -match '^(options\.ini|game-dir\.txt|data\\|cache\\|mods\\|user\.(ps1|env)$|logs\\)'){throw "UPDATE contient des donnees protegees : $rel"}
            Assert-V35Target $rel;$dst=Join-Path $Root $rel;$exists=Test-Path -LiteralPath $dst -PathType Leaf
            $changes.Add([pscustomobject]@{path=$rel;exists=$exists;source=$f.FullName})
            if($exists){$b=Join-Path $backup ('files\'+$rel);New-Item -ItemType Directory -Force -Path (Split-Path -Parent $b)|Out-Null;Copy-Item -LiteralPath $dst -Destination $b}
            $manifest[$rel]=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
        }
        foreach($n in 'RTX-v35-engine.json','RTX-v35-engine-manifest.json'){if(Test-Path -LiteralPath (Join-Path $Root $n)){Copy-Item -LiteralPath (Join-Path $Root $n) -Destination (Join-Path $backup $n)}}
        Write-V35Json (Join-Path $backup 'changes.json') @($changes.ToArray()|Select-Object path,exists)
        Assert-Closed;Write-V35Json $script:V35Pending ([ordered]@{backup=$backup});$started=$true
        foreach($c in $changes){$dst=Join-Path $Root $c.path;New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst)|Out-Null;Copy-Item -LiteralPath $c.source -Destination $dst -Force;if((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash -ine $manifest[$c.path]){throw 'Verification apres copie echouee.'}}
        $entries=@(foreach($k in $manifest.Keys){[ordered]@{path=$k;sha256=$manifest[$k]}})
        Write-V35Json $script:V35EngineManifest $entries
        Write-V35Json $script:V35EngineState ([ordered]@{tag=$Release.tag;sha256=$hash;archive_sha256=$Release.sha256;backup=$backup;installed=(Get-Date -Format o)})
        Remove-Item -LiteralPath $script:V35Pending -Force;Assert-V35Engine;Write-Host "Moteur $($Release.tag) installe. Cache, data, mods et scripts Studio conserves. Backup : $backup"
    }catch{if($started){try{Restore-V35EngineBackup $backup}catch{Write-Warning "Restauration incomplete : $backup : $_"}};throw}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Restore-V35EngineBackup([string]$Backup){
    Assert-Closed
    if(!$Backup -or !(Test-Path -LiteralPath (Join-Path $Backup 'changes.json'))){throw 'Aucun backup moteur V35 disponible.'}
    $base=[IO.Path]::GetFullPath($BackupRoot).TrimEnd('\')+'\';if(!([IO.Path]::GetFullPath($Backup).StartsWith($base,[StringComparison]::OrdinalIgnoreCase))){throw 'Backup hors dossier autorise.'}
    foreach($c in (Get-Content -LiteralPath (Join-Path $Backup 'changes.json') -Raw|ConvertFrom-Json)){Assert-V35Target $c.path;$dst=Join-Path $Root $c.path;if($c.exists){Copy-Item -LiteralPath (Join-Path $Backup ('files\'+$c.path)) -Destination $dst -Force}else{if(Test-Path -LiteralPath $dst){Remove-Item -LiteralPath $dst -Force}}}
    foreach($n in 'RTX-v35-engine.json','RTX-v35-engine-manifest.json'){$dst=Join-Path $Root $n;$old=Join-Path $Backup $n;if(Test-Path -LiteralPath $old){Copy-Item -LiteralPath $old -Destination $dst -Force}elseif(Test-Path -LiteralPath $dst){Remove-Item -LiteralPath $dst -Force}}
    if(Test-Path -LiteralPath $script:V35Pending){Remove-Item -LiteralPath $script:V35Pending -Force};Assert-V35Engine;Write-Host 'Moteur precedent restaure. Cache conserve.'
}
function Install-V35Mod($Release){
    Assert-Closed;Assert-MenyooNoConflict;$old=Get-MenyooRecord
    if($old -and $Release.key -le (Get-V35VersionKey ('v'+$old.version))){Write-Host 'Menyoo deja a jour.';return}
    if(!$old -and ((Test-Path -LiteralPath $script:MenyooDll) -or (Test-Path -LiteralPath $script:MenyooDisabledDll) -or (Test-Path -LiteralPath $script:MenyooStuff))){throw 'Menyoo externe : aucun ecrasement automatique.'}
    $zip=Get-V35Download $Release;$stage=Join-Path $Root ('.v35-mod-'+[guid]::NewGuid().ToString('N'));$backup=New-Backup 'v35-menyoo';$moved=@();$new=@()
    try{
        Expand-V35Archive $zip $stage
        $candidates=@(Get-ChildItem -LiteralPath $stage -Recurse -File -Filter 'dxgi.dll'|Where-Object {Test-Path -LiteralPath (Join-Path $_.DirectoryName 'menyooStuff') -PathType Container})
        if($candidates.Count -ne 1){throw 'Structure Menyoo inattendue : installation annulee, aucune DLL lancee.'}
        $dll=$candidates[0].FullName;$stuff=Join-Path $candidates[0].DirectoryName 'menyooStuff';$hash=(Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash
        $config=Join-Path $stuff 'menyooConfig.ini';if(!(Test-Path -LiteralPath $config -PathType Leaf)){throw 'Configuration Menyoo absente.'}
        if($old){$oldDll=if(Test-Path -LiteralPath $script:MenyooDll){$script:MenyooDll}else{$script:MenyooDisabledDll};Assert-MenyooDll $oldDll $old.dll_sha256;Assert-PlainDirectory $script:MenyooStuff
            # New release resources take priority. Preserve custom files missing in the new release and personal INIs.
            foreach($f in Get-ChildItem -LiteralPath $script:MenyooStuff -File -Recurse){$rel=$f.FullName.Substring($script:MenyooStuff.Length+1);$dst=Join-Path $stuff $rel;if((!(Test-Path -LiteralPath $dst) -and $f.Extension -notin '.dll','.asi','.exe','.cmd','.bat','.ps1') -or $rel -in 'menyooConfig.ini','keybinds.ini','install_mode.txt' -or $rel -match '^(vehicles|outfits|weaponloadouts|spooner|plugins|scripts|languages)\\'){New-Item -ItemType Directory -Path (Split-Path -Parent $dst) -Force|Out-Null;Copy-Item -LiteralPath $f.FullName -Destination $dst -Force}}
        }else{Set-IniValues $config ([ordered]@{open_key='F4'}) 'settings'}
        New-Item -ItemType Directory -Force -Path $script:MenyooDir|Out-Null;Assert-PlainDirectory $script:MenyooDir;Assert-Closed
        foreach($p in $script:MenyooDll,$script:MenyooDisabledDll,$script:MenyooStuff,$script:MenyooState){if(Test-Path -LiteralPath $p){$b=Join-Path $backup (Split-Path -Leaf $p);Move-Item -LiteralPath $p -Destination $b;$moved+=@([pscustomobject]@{original=$p;backup=$b})}}
        $target=if($old -and $oldDll -eq $script:MenyooDisabledDll){$script:MenyooDisabledDll}elseif($old -or (Test-MenyooEnabled)){$script:MenyooDll}else{$script:MenyooDisabledDll}
        Move-Item -LiteralPath $stuff -Destination $script:MenyooStuff;$new+= $script:MenyooStuff
        Move-Item -LiteralPath $dll -Destination $target;$new+= $target;Assert-MenyooDll $target $hash
        Write-V35Json $script:MenyooState ([ordered]@{version=$Release.tag.TrimStart('v');archive_sha256=$Release.sha256;dll_sha256=$hash;installed=(Get-Date -Format o);source='official-github-v35';backup=$backup});$new+=$script:MenyooState
        Write-Host "Menyoo $($Release.tag) installe. Configurations personnelles conservees, backup complet : $backup"
    }catch{foreach($p in $new){if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Recurse -Force}};foreach($m in $moved){Move-Item -LiteralPath $m.backup -Destination $m.original};throw}finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Restore-V35Mod {
    Assert-Closed;$s=Get-MenyooRecord;if(!$s -or !$s.backup){throw 'Aucun backup Menyoo V35 disponible.'}
    $backup=[string]$s.backup;$base=[IO.Path]::GetFullPath($BackupRoot).TrimEnd('\')+'\';if(!([IO.Path]::GetFullPath($backup).StartsWith($base,[StringComparison]::OrdinalIgnoreCase)) -or !(Test-Path -LiteralPath (Join-Path $backup 'RTX-menyoo-install.json'))){throw 'Backup Menyoo precedent indisponible.'}
    $hold=New-Backup 'v35-menyoo-before-restore';$moved=@();$restored=@()
    try{foreach($p in $script:MenyooDll,$script:MenyooDisabledDll,$script:MenyooStuff,$script:MenyooState){$n=Split-Path -Leaf $p;if(Test-Path -LiteralPath $p){$b=Join-Path $hold $n;Move-Item -LiteralPath $p -Destination $b;$moved+=@([pscustomobject]@{original=$p;backup=$b})};$old=Join-Path $backup $n;if(Test-Path -LiteralPath $old){Copy-Item -LiteralPath $old -Destination $p -Recurse -Force;$restored+=$p}};Sync-MenyooRtx;Write-Host 'Menyoo precedent restaure.'}catch{foreach($p in $restored){if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Recurse -Force}};foreach($m in $moved){Move-Item -LiteralPath $m.backup -Destination $m.original};throw}
}
function Invoke-V35Updates([string]$Action,[bool]$Auto=$false){
    if($Action -ne 'updates' -or $Auto){Assert-Closed}
    if($Action -eq 'rollback-engine'){$b=(Get-V35EngineState).backup;if(Test-Path -LiteralPath $script:V35Pending){$b=(Get-Content -LiteralPath $script:V35Pending -Raw|ConvertFrom-Json).backup};Restore-V35EngineBackup $b;return}
    if($Action -eq 'rollback-mod'){Restore-V35Mod;return}
    if($Action -eq 'update-mod'){Write-Host 'Recherche de la derniere release Menyoo...';$release=Get-V35Release 'mod';if(!$release){throw 'Release Menyoo indisponible.'};Install-V35Mod $release;return}
    $engine=Get-V35EngineState;$mod=Get-MenyooRecord;$report=[ordered]@{checked=(Get-Date -Format o);engine_installed=$engine.tag;mod_installed=if($mod){$mod.version}else{'non installe'};stable='indisponible';preview='indisponible';menyoo='indisponible';errors=@()}
    $stable=$null;$rc=$null;$menyoo=$null;$installErrors=@()
    try{$stable=Get-V35Release 'engine';if($stable){$report.stable=$stable.tag}}catch{$report.errors+=('LARP stable : '+$_.Exception.Message)}
    try{$rc=Get-V35Release 'engine' $true;if($rc){$report.preview=$rc.tag}}catch{$report.errors+=('LARP RC : '+$_.Exception.Message)}
    try{$menyoo=Get-V35Release 'mod';if($menyoo){$report.menyoo=$menyoo.tag}}catch{$report.errors+=('Menyoo : '+$_.Exception.Message)}
    Write-V35Json $script:V35UpdateStatus $report
    Write-Host "LARP installe : $($report.engine_installed) | Stable : $($report.stable) | RC : $($report.preview)"
    Write-Host "Menyoo installe : $($report.mod_installed) | Stable : $($report.menyoo)"
    foreach($e in $report.errors){Write-Warning $e}
    if($Action -eq 'update-rc'){if(!$rc){throw 'RC NVIDIA indisponible dans les releases officielles.'};Install-V35Engine $rc}
    if($Action -eq 'update-engine' -or $Auto){if($stable){try{Install-V35Engine $stable}catch{if(!$Auto){throw};$installErrors+=('Moteur : '+$_.Exception.Message);Write-Warning ('Moteur non mis a jour : '+$_.Exception.Message)}}elseif($Action -eq 'update-engine'){throw 'Release stable NVIDIA indisponible.'}}
    if($Action -eq 'update-mod' -or ($Auto -and $mod)){if($menyoo){try{Install-V35Mod $menyoo}catch{if(!$Auto){throw};$installErrors+=('Menyoo : '+$_.Exception.Message);Write-Warning ('Menyoo non mis a jour : '+$_.Exception.Message)}}elseif($Action -eq 'update-mod'){throw 'Release Menyoo indisponible.'}}
    if($Auto -and !$stable){$installErrors+='Moteur stable NVIDIA indisponible.'};if($Auto -and $mod -and !$menyoo){$installErrors+='Menyoo stable indisponible.'};if($Auto -and ($installErrors.Count -or $report.errors.Count)){throw ('Mise a jour partielle : '+(($installErrors+@($report.errors)) -join ' | '))}
}
