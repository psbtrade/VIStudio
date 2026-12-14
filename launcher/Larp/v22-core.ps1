# LARP RTX 4070 - external profile manager and save migration (Windows PowerShell 5.1+).
$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Data = Join-Path $Root 'data\7952987A'
$BackupRoot = Join-Path $Root 'RTX-backups'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$script:TelemetryEnabled = !(Test-Path -LiteralPath (Join-Path $Root 'RTX-telemetry-off.txt'))
$script:LastGpuLog = $null
. (Join-Path $Root 'menyoo-rtx4070.ps1')
. (Join-Path $Root 'v26-intelligence.ps1')
. (Join-Path $Root 'v33-profiles.ps1')
. (Join-Path $Root 'v28-engine.ps1')
. (Join-Path $Root 'v29-tools.ps1')
. (Join-Path $Root 'v30-tuning.ps1')
. (Join-Path $Root 'v35-updates.ps1')
. (Join-Path (Split-Path -Parent $Root) 'VI Studio\v41-guide-core.ps1')

function Assert-Closed {
    if (Get-Process -Name larp,victory,game_scarlett_master -ErrorAction SilentlyContinue) {
        throw 'Ferme toutes les instances du jeu et de LARP avant cette operation.'
    }
}
function New-Backup([string]$Kind) {
    $p = Join-Path $BackupRoot ($Kind + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8))
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    return $p
}
function Assert-PlainDirectory([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    if (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Dossier non ordinaire (lien ou point de jonction refuse): $Path"
    }
}
function Get-Manifest([string]$Path) {
    Assert-PlainDirectory $Path
    $base = (Get-Item -LiteralPath $Path).FullName.TrimEnd('\')
    $stack = New-Object 'System.Collections.Generic.Stack[string]'
    $stack.Push($base)
    $map = @{}
    while ($stack.Count -gt 0) {
        foreach ($item in Get-ChildItem -LiteralPath ($stack.Pop()) -Force) {
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Lien refuse: $($item.FullName)" }
            $rel = $item.FullName.Substring($base.Length+1)
            if ($item.PSIsContainer) { $map[('D:'+$rel)] = ''; $stack.Push($item.FullName) }
            else { $map[('F:'+$rel)] = ([string]$item.Length + ':' + (Get-FileHash -LiteralPath $item.FullName -Algorithm SHA256).Hash) }
        }
    }
    return $map
}
function Assert-ManifestEqual($A,$B) {
    if ($A.Count -ne $B.Count) { throw 'Copie incomplete: nombre de fichiers/dossiers different.' }
    foreach ($key in $A.Keys) {
        if (!$B.ContainsKey($key) -or $A[$key] -ne $B[$key]) { throw "Copie non verifiee: $key" }
    }
}
function Assert-BundledSave([string]$Source) {
    Assert-PlainDirectory $Source
    $manifestPath = Join-Path $Root 'RTX-save-import\manifest.json'
    # Windows PowerShell 5.1 emits a JSON array as one pipeline object.
    # Assign it directly, then enumerate its entries with foreach.
    $entries = ConvertFrom-Json -InputObject (Get-Content -LiteralPath $manifestPath -Raw)
    $expected = @{}
    foreach ($item in $entries) {
        $rel = [string]$item.path
        if ($rel -notmatch '^(saves|storage)\\[^\\/]+(?:\\[^\\/]+)*$' -or ($rel.Split('\') -contains '..') -or ($rel.Split('\') -contains '.') -or $rel.Contains(':')) {
            throw "Chemin invalide dans le manifeste : $rel"
        }
        if ($expected.ContainsKey($rel)) { throw "Entree dupliquee dans le manifeste : $rel" }
        if ([string]$item.sha256 -notmatch '^[0-9a-fA-F]{64}$' -or $null -eq $item.size -or [long]$item.size -lt 0) { throw "Entree SHA256 ou taille invalide : $rel" }
        $expected[$rel] = ([string]$item.size + ':' + [string]$item.sha256)
    }
    if ($expected.Count -ne 13) { throw "Manifeste personnel invalide : 13 fichiers attendus, $($expected.Count) declares." }
    $actual = @{}
    foreach ($n in 'saves','storage') {
        $map = Get-Manifest (Join-Path $Source $n)
        foreach ($key in $map.Keys) {
            if ($key.StartsWith('F:')) { $actual[($n + '\' + $key.Substring(2))] = $map[$key] }
        }
    }
    $issues = @()
    foreach ($rel in $expected.Keys) {
        if (!$actual.ContainsKey($rel)) { $issues += "Fichier absent : $rel" }
        elseif ($actual[$rel] -ine $expected[$rel]) { $issues += "Taille ou SHA256 incorrect : $rel" }
    }
    foreach ($rel in $actual.Keys) {
        if (!$expected.ContainsKey($rel)) { $issues += "Fichier supplementaire : $rel" }
    }
    if ($issues.Count -gt 0 -or $actual.Count -ne $expected.Count) {
        throw ("Archive personnelle : $($actual.Count) fichier(s) trouve(s), $($expected.Count) attendu(s). " + ($issues -join '; '))
    }
    Write-Host "Sauvegarde personnelle : $($actual.Count)/$($expected.Count) fichiers verifies par SHA256."
}
function Import-ZipSave([string]$Archive) {
    Assert-Closed
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip=[IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Archive).Path)
    $stage=New-Backup 'zip-import'
    try {
        if($zip.Entries.Count -gt 20000){throw 'Archive trop volumineuse (nombre de fichiers).'}
        $groups=@{}
        foreach($entry in $zip.Entries){
            $name=$entry.FullName.Replace('\','/')
            if($name -match '^(?<prefix>(?:[^/]+/)*?)(?<part>saves|storage)/(?<rel>.+)$' -and !$name.EndsWith('/')){
                $prefix=$Matches.prefix;$part=$Matches.part;$relative=$Matches.rel
                if(!$groups.ContainsKey($prefix)){$groups[$prefix]=@{saves=@();storage=@()}}
                $groups[$prefix][$part]+=@([pscustomobject]@{entry=$entry;rel=$relative;part=$part})
            }
        }
        $roots=@($groups.Keys | Where-Object {$groups[$_].saves.Count -gt 0 -and $groups[$_].storage.Count -gt 0})
        if($roots.Count -ne 1){throw 'Le ZIP doit contenir une seule progression avec saves et storage non vides. Extraire et choisir le dossier voulu si plusieurs profils.'}
        $group=$groups[$roots[0]];$all=@($group.saves)+@($group.storage);$seen=@{};$total=[long]0
        foreach($item in $all){
            $rel=[string]$item.rel
            foreach($part in $rel.Split('/')){if(!$part -or $part -in '.','..' -or $part -match '[<>:"\\|?*\x00-\x1f]' -or $part.EndsWith('.') -or $part.EndsWith(' ') -or $part -match '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)'){throw "Chemin ZIP non autorise : $rel"}}
            $key=$item.part+'/'+$rel
            if($seen.ContainsKey($key)){throw 'Chemin ZIP duplique.'};$seen[$key]=$true
            $total += [long]$item.entry.Length
            if($total -gt 1073741824){throw 'Sauvegarde ZIP extraite limitee a 1 Go.'}
        }
        foreach($item in $all){
            $target=Join-Path (Join-Path $stage $item.part) ($item.rel.Replace('/','\'))
            $full=[IO.Path]::GetFullPath($target)
            if(!$full.StartsWith($stage.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Chemin ZIP hors destination.'}
            New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($full)) -Force|Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($item.entry,$full,$false)
        }
        Import-Saves -SourcePath $stage -Confirmed
        Write-Host "Archive source intacte. Copie extraite : $stage"
    } finally { $zip.Dispose() }
}
function Import-Saves([switch]$Bundled,[switch]$FirstLaunch,[string]$SourcePath,[switch]$Confirmed) {
    Assert-Closed
    if ($Bundled) {
        $old = Join-Path $Root 'RTX-save-import\7952987A'
        Assert-BundledSave $old
    } elseif ($SourcePath) { $old = $SourcePath } else {
    $default = Join-Path ([Environment]::GetFolderPath('Desktop')) 'amd-gta6good'
    Write-Host "Ancien dossier AMD (entree = $default)"
    $old = (Read-Host 'Chemin').Trim().Trim('"')
    if (!$old) { $old = $default }
    }
    $candidates=@($old,(Join-Path $old '7952987A'),(Join-Path $old 'data\7952987A'),(Join-Path $old 'Larp\data\7952987A'))
    $valid=@(foreach($candidate in $candidates){if((Test-Path -LiteralPath (Join-Path $candidate 'saves') -PathType Container) -and (Test-Path -LiteralPath (Join-Path $candidate 'storage') -PathType Container)){$candidate}})
    if($valid.Count -ne 1){throw 'Choisir un dossier unique contenant saves et storage (ou une installation compatible).'}
    $old=$valid[0]
    Assert-PlainDirectory $old
    foreach ($n in 'saves','storage') { Assert-PlainDirectory (Join-Path $old $n) }
    $src = (Get-Item -LiteralPath $old).FullName.TrimEnd('\')
    $dst = [IO.Path]::GetFullPath($Data).TrimEnd('\')
    if ($src -ieq $dst -or $src.StartsWith($dst+'\',[StringComparison]::OrdinalIgnoreCase) -or $dst.StartsWith($src+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Source et destination identiques ou imbriquees.' }
    Write-Host "Source : $src`nDestination : $dst"
    if (!$FirstLaunch -and !$Confirmed -and (Read-Host 'Ecris IMPORTER pour confirmer') -cne 'IMPORTER') { return }
    if ($FirstLaunch -and ((Test-Path -LiteralPath (Join-Path $Data 'saves')) -or (Test-Path -LiteralPath (Join-Path $Data 'storage')))) { throw 'Import automatique refuse : donnees de destination deja presentes.' }
    New-Item -ItemType Directory -Path $Data -Force | Out-Null
    Assert-PlainDirectory (Join-Path $Root 'data'); Assert-PlainDirectory $Data
    $backup = New-Backup 'saves'
    $stage = Join-Path $Data ('.rtx-import-'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage | Out-Null
    $moved = @(); $installed = @()
    try {
        foreach ($n in 'saves','storage') {
            $from = Join-Path $src $n; $to = Join-Path $stage $n
            $manifest = Get-Manifest $from
            if ($n -eq 'saves' -and @($manifest.Keys | Where-Object { $_ -like 'F:*' }).Count -eq 0) { throw 'Aucune sauvegarde trouvee dans saves.' }
            Copy-Item -LiteralPath $from -Destination $to -Recurse -Force
            Assert-ManifestEqual $manifest (Get-Manifest $to)
            Assert-ManifestEqual $manifest (Get-Manifest $from)
        }
        Assert-Closed
        foreach ($n in 'saves','storage') {
            $p = Join-Path $Data $n
            if (Test-Path -LiteralPath $p) {
                Assert-PlainDirectory $p
                Move-Item -LiteralPath $p -Destination (Join-Path $backup $n)
                $moved += $n
            }
        }
        foreach ($n in 'saves','storage') {
            Move-Item -LiteralPath (Join-Path $stage $n) -Destination (Join-Path $Data $n)
            $installed += $n
        }
        foreach ($n in 'saves','storage') { Assert-ManifestEqual (Get-Manifest (Join-Path $src $n)) (Get-Manifest (Join-Path $Data $n)) }
        [IO.File]::WriteAllText((Join-Path $Root 'RTX-save-imported.txt'),(Get-Date -Format o),$Utf8)
        Write-Host "Import verifie par SHA256. Source AMD intacte. Sauvegarde destination : $backup" -ForegroundColor Green
    } catch {
        Write-Warning "Import interrompu : $($_.Exception.Message)"
        foreach ($n in $installed) { Move-Item -LiteralPath (Join-Path $Data $n) -Destination (Join-Path $stage $n) }
        foreach ($n in $moved) { Move-Item -LiteralPath (Join-Path $backup $n) -Destination (Join-Path $Data $n) }
        throw
    } finally {
        if (Test-Path -LiteralPath $stage) { Write-Host "Dossier temporaire conserve pour recuperation : $stage" }
    }
}
function Set-IniValues([string]$Path,[System.Collections.IDictionary]$Values,[string]$Section) {
    $lines = @(); if (Test-Path -LiteralPath $Path) { $lines = @(Get-Content -LiteralPath $Path) }
    $out = New-Object 'System.Collections.Generic.List[string]'
    $seen = @{}; $current=''; $found=(!$Section)
    foreach ($line in $lines) {
        if ($line -match '^\s*\[([^\]]+)\]') {
            if ($current -ieq $Section) { foreach ($key in $Values.Keys) { if (!$seen.ContainsKey($key)) { if($null -ne $Values[$key]){$out.Add("$key = $($Values[$key])")}; $seen[$key]=$true } } }
            $current=$Matches[1]; if ($current -ieq $Section) { $found=$true }
        }
        if ($current -ieq $Section -and $line -match '^\s*([^#;\[=]+?)\s*=') {
            $key=$Matches[1].Trim()
            if ($Values.Contains($key)) { if (!$seen.ContainsKey($key)) { if($null -ne $Values[$key]){$out.Add("$key = $($Values[$key])")}; $seen[$key]=$true }; continue }
        }
        $out.Add($line)
    }
    if (!$found -and $Section) { $out.Add(''); $out.Add("[$Section]") }
    foreach ($key in $Values.Keys) { if (!$seen.ContainsKey($key)) { if($null -ne $Values[$key]){$out.Add("$key = $($Values[$key])")} } }
    # Windows PowerShell 5.1 can marshal $null to an empty string for File.Replace.
    # Pass a real, unique backup file name on the same volume instead.
    $Path = [IO.Path]::GetFullPath($Path)
    $tmp = "$Path.rtx-$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllLines($tmp,$out.ToArray(),$Utf8)
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            $backupDir = New-Backup 'ini'
            $backupFile = Join-Path $backupDir ([IO.Path]::GetFileName($Path))
            [IO.File]::Replace($tmp,$Path,$backupFile)
            Write-Host "Configuration mise a jour : $Path (backup : $backupFile)"
        } else {
            [IO.File]::Move($tmp,$Path)
            Write-Host "Configuration creee : $Path"
        }
    } catch {
        throw "Enregistrement INI impossible ($Path) : $($_.Exception.Message)"
    } finally {
        if (Test-Path -LiteralPath $tmp -PathType Leaf) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}
function Apply-Profile([string]$Mode,$Hardware=$null,[string]$Console='Series S') {
    Assert-Closed
    New-Item -ItemType Directory -Path $Data -Force | Out-Null
    Assert-PlainDirectory (Join-Path $Root 'data'); Assert-PlainDirectory $Data
    $p = Get-V33Picture $Mode $Hardware $Console
    $menu = [ordered]@{style='new'}
    Set-IniValues (Join-Path $Root 'options.ini') ([ordered]@{frame_rate=$p.frame_rate}) ''
    $backup = New-Backup "profil-$Mode"
    foreach ($name in 'settings.ini','menu_style.ini') { $f=Join-Path $Data $name; if (Test-Path -LiteralPath $f) { Copy-Item -LiteralPath $f -Destination $backup } }
    Set-IniValues (Join-Path $Data 'settings.ini') $p 'picture'
    Set-IniValues (Join-Path $Data 'settings.ini') ([ordered]@{desired_fps=$p.frame_rate}) 'untested'
    Set-IniValues (Join-Path $Data 'menu_style.ini') $menu ''
    Write-Host "Profil $Mode applique. Anciennes configurations : $backup" -ForegroundColor Green
}
function Apply-FpsBoost([string]$Mode,[string]$Fg,[bool]$Memory,[bool]$Reflex,[string]$Console,[string]$Profile,$Hardware=$null) {
    if ($Mode -eq 'off' -and $Fg -eq 'profile') { return }
    $settings = Join-Path $Data 'settings.ini'
    $picture = [ordered]@{}
    if ($Mode -ne 'off') { $picture['frame_rate']='60' }
    if ($Mode -eq 'smart') {
        if ($Profile -eq 'balanced' -and $Console -eq 'Series S') { $picture['upscaler_mode']='balanced' }
    } elseif ($Mode -eq 'extreme') { $picture['upscaler_mode']='performance' } elseif($Mode -eq 'auto' -and $Hardware){$picture['upscaler_mode']=$Hardware.dlss;$picture['upscaler']=$Hardware.upscaler;$picture['resolution']=$Hardware.resolution}
    switch ($Fg) {
        'fsr2' { $picture['frame_generator']='fsr';$picture['frame_generation']='2x' }
        'dlss2' { $picture['frame_generator']='dlss';$picture['frame_generation']='2x' }
        'dlss3' { $picture['frame_generator']='dlss';$picture['frame_generation']='3x' }
        'dlss4' { $picture['frame_generator']='dlss';$picture['frame_generation']='4x' }
        'dlss5' { $picture['frame_generator']='dlss';$picture['frame_generation']='5x' }
        'dlss6' { $picture['frame_generator']='dlss';$picture['frame_generation']='6x' }
        'mvfg2' { $picture['frame_generator']='mvfg';$picture['frame_generation']='2x' }
        'mvfg3' { $picture['frame_generator']='mvfg';$picture['frame_generation']='3x' }
        'mvfg4' { $picture['frame_generator']='mvfg';$picture['frame_generation']='4x' }
        'off' { $picture['frame_generation']='off' }
    }
    if ($Reflex) { $picture['reflex']='boost' }
    if ($Mode -ne 'off') {
        $options=[ordered]@{frame_rate='60'}
        Set-IniValues (Join-Path $Root 'options.ini') $options ''
        Set-IniValues $settings ([ordered]@{desired_fps='60'}) 'untested'
    }
    if($picture.Count){Set-IniValues $settings $picture 'picture'}
    Write-Host "FPS BOOST V28 : $Mode ; FG $Fg ; streaming reduit $Memory ; Reflex Boost $Reflex."
}
function Get-StreamBudget {
    $path=Join-Path $Root 'options.ini'
    $value='default'
    if(Test-Path -LiteralPath $path){foreach($line in Get-Content -LiteralPath $path){if($line -match '^\s*stream_budget\s*=\s*(default|[1-9][0-9]{0,6})\s*(?:[;#].*)?$'){$value=$Matches[1]}}}
    return $value
}
function Write-BoostSession($Request,$State) {
    $dir=Join-Path $Root 'logs';New-Item -ItemType Directory -Path $dir -Force|Out-Null
    $settings=Join-Path $Data 'settings.ini'
    $record=[ordered]@{timestamp=(Get-Date -Format o);version='V35';profile=$Request.profile;console=$Request.console;boost=$State.mode;fg=$State.fg;memory=$State.memory;reflex=$State.reflex;adaptive_runtime=$false;mod=[bool]$Request.mod;stream_budget=(Get-StreamBudget);options=@(Get-Content -LiteralPath (Join-Path $Root 'options.ini') | Where-Object {$_ -match '^\s*(frame_rate|stream_budget)\s*='});picture=@(Get-Content -LiteralPath $settings | Where-Object {$_ -match '^\s*(resolution|upscaler|upscaler_mode|frame_generation|frame_generator|reflex|texture_detail|frame_rate|.*_quality|grass_lod|object_detail_distance)\s*='})}
    [IO.File]::WriteAllText((Join-Path $dir 'fps-boost.json'),($record|ConvertTo-Json -Depth 4),$Utf8)
}
function Ensure-PersonalSave {
    $marker = Join-Path $Root 'RTX-save-imported.txt'
    if (Test-Path -LiteralPath $marker) {
        foreach ($n in 'saves','storage') {
            if (!(Test-Path -LiteralPath (Join-Path $Data $n) -PathType Container)) { throw "Dossier $n manquant apres import. Utiliser Sauvegardes > Importer la sauvegarde fournie dans Studio." }
            Assert-PlainDirectory (Join-Path $Data $n)
        }
        Write-Host "Progression deja importee : $Data. Aucun ecrasement."
        return
    }
    if ((Test-Path -LiteralPath (Join-Path $Data 'saves')) -or (Test-Path -LiteralPath (Join-Path $Data 'storage'))) {
        foreach ($n in 'saves','storage') {
            $part = Join-Path $Data $n
            if (!(Test-Path -LiteralPath $part -PathType Container)) { throw "Progression partielle : $part absent. Dans Studio, ouvrir Sauvegardes et importer la sauvegarde fournie apres confirmation." }
            Assert-PlainDirectory $part
        }
        $provided = Join-Path $Root 'RTX-save-import\7952987A'
        Assert-BundledSave $provided
        $same = $true
        foreach ($n in 'saves','storage') {
            $sourceMap = Get-Manifest (Join-Path $provided $n)
            $destMap = Get-Manifest (Join-Path $Data $n)
            try { Assert-ManifestEqual $sourceMap $destMap } catch { $same = $false }
        }
        if ($same) {
            [IO.File]::WriteAllText($marker,(Get-Date -Format o),$Utf8)
            Write-Host "Progression personnelle deja presente et verifiee : $Data"
        } else {
            Write-Host "Progression existante conservee : $Data. Elle differe de la sauvegarde fournie. Pour la remplacer volontairement, utiliser Sauvegardes dans Studio." -ForegroundColor Yellow
        }
        return
    }
    Import-Saves -Bundled -FirstLaunch
}
function Export-Diagnostics {
    Assert-Closed
    $logs = @((Join-Path $Root 'logs'),(Join-Path $Root 'bin\logs'))
    $play = @($logs | ForEach-Object { $f=Join-Path $_ 'play.log'; if (Test-Path -LiteralPath $f -PathType Leaf) { Get-Item -LiteralPath $f } } | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
    if (!$play.Count) { throw 'Aucun play.log trouve. Lance le jeu puis ferme-le.' }
    $dir = New-Backup 'diagnostics'
    Copy-Item -LiteralPath $play[0].FullName -Destination (Join-Path $dir 'play.log')
    $sys = Join-Path $play[0].DirectoryName 'system.log'
    if (Test-Path -LiteralPath $sys -PathType Leaf) { Copy-Item -LiteralPath $sys -Destination $dir }
    $lines = @(Get-Content -LiteralPath $play[0].FullName | Where-Object { $_ -match 'ADAPTIVE_V19|ADAPTIVE_V30|RTX adaptive DLSS|FPS_BOOST_V23' })
    [IO.File]::WriteAllLines((Join-Path $dir 'adaptive-intelligence.log'),[string[]]$lines,$Utf8)
    $perf = @(Get-Content -LiteralPath $play[0].FullName | Where-Object { $_ -match 'fps,|times between presents|pictures shown|card memory,|pipelines: every queued|card about|frame generation' })
    [IO.File]::WriteAllLines((Join-Path $dir 'performance.log'),[string[]]$perf,$Utf8)
    if (!$lines.Count) { Write-Host 'Info : moteur officiel ; adaptation dynamique F10 non disponible.' }
    if (!$script:LastGpuLog -and !$script:SessionLaunch -and (Test-Path -LiteralPath $BackupRoot -PathType Container)) { $latest=Get-ChildItem -LiteralPath $BackupRoot -Directory -Filter 'gpu-*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($latest) { $script:LastGpuLog=Join-Path $latest.FullName 'gpu-nvidia.csv' } }
    if ($script:LastGpuLog -and (Test-Path -LiteralPath $script:LastGpuLog -PathType Leaf)) { Copy-Item -LiteralPath $script:LastGpuLog -Destination (Join-Path $dir 'gpu-nvidia.csv') }
    $boostLog=Join-Path $play[0].DirectoryName 'fps-boost.json'
    if (Test-Path -LiteralPath $boostLog -PathType Leaf) { Copy-Item -LiteralPath $boostLog -Destination $dir }
    $hardwareFile=Join-Path $Root 'RTX-v26-hardware.json'
    if(Test-Path -LiteralPath $hardwareFile){Copy-Item -LiteralPath $hardwareFile -Destination $dir}
    $pcLog=Join-Path $Root 'logs\pc-session.json';if(Test-Path -LiteralPath $pcLog){Copy-Item -LiteralPath $pcLog -Destination $dir}
    foreach($name in 'engine-boost.json','engine-evidence.log','engine-session.json','engine-history.jsonl','v29-benchmarks.jsonl','v29-system.json','presentmon-status.log','presentmon-summary.json','v30-tuning.jsonl','v30-tuning-plan.json','v30-tuning-last.json','v30-overlay.log','v31-heap.json','v31-streamline.json','v32-power-backup.json'){
        $f=Join-Path $Root ('logs\'+$name);if(Test-Path -LiteralPath $f -PathType Leaf){Copy-Item -LiteralPath $f -Destination $dir}
    }
    Get-ChildItem -LiteralPath (Join-Path $Root 'logs') -File -Filter 'presentmon-*.csv' | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $dir }
    Get-ChildItem -LiteralPath (Join-Path $Root 'logs') -File -Filter 'heap-admin-*.json' | Sort-Object LastWriteTime -Descending | Select-Object -First 2 | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $dir }
    Export-MenyooDiagnostics $dir
    $archive = "$dir.zip"
    Compress-Archive -Path (Join-Path $dir '*') -DestinationPath $archive
    Write-Host "Diagnostics : $archive (verifier les chemins personnels avant partage)" -ForegroundColor Green
}
function Start-Official([string]$Name) {
    Assert-Closed
    $path = Join-Path $Root $Name
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Script officiel absent : $path" }
    if ($Name -in 'series-s.cmd','series-x.cmd') {
        if (!(Test-Path -LiteralPath (Join-Path $Root 'game-dir.txt') -PathType Leaf)) { throw 'Configurer le dossier de jeu (option 8) avant le premier lancement.' }
        if ($env:LARP_DATA_DIR) {
            $actual = [IO.Path]::GetFullPath($env:LARP_DATA_DIR).TrimEnd('\')
            if ($actual -ine [IO.Path]::GetFullPath((Join-Path $Root 'data')).TrimEnd('\')) { throw 'LARP_DATA_DIR personnalise : verifier le dossier de sauvegarde avant de lancer.' }
        }
        Ensure-PersonalSave
        try { Sync-MenyooRtx } catch {
            Write-Warning "Menyoo : $($_.Exception.Message)"
            Write-Host 'Lancement annule. Option 13 pour desactiver le Menyoo gere par ce kit ; en cas de doublon externe, retire-le manuellement.'
            throw
        }
        Write-Host 'Attendre 100% des shaders, puis Entree/Start et reprendre la partie existante.'
    }
    $monitor = $null
    $overlayProcess = $null
    $isGame = $Name -in 'series-s.cmd','series-x.cmd'
    if ($isGame) { $script:LastGpuLog = $null }
    try {
        if ($isGame -and $script:TelemetryEnabled) {
            $smi = Get-Command nvidia-smi.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($smi) {
                try {
                    $dir = New-Backup 'gpu'
                    $script:LastGpuLog = Join-Path $dir 'gpu-nvidia.csv'
                    $monitor = Start-Process -FilePath $smi.Source -ArgumentList @('--query-gpu=timestamp,index,name,utilization.gpu,utilization.memory,memory.used,memory.total,temperature.gpu,clocks.gr,clocks.mem,power.draw','--format=csv','-l','2') -WindowStyle Hidden -RedirectStandardOutput $script:LastGpuLog -RedirectStandardError (Join-Path $dir 'gpu-errors.log') -PassThru
                } catch { Write-Warning "Telemetrie NVIDIA indisponible : $($_.Exception.Message)"; $script:LastGpuLog = $null }
            } else { Write-Warning 'nvidia-smi.exe introuvable ; lancement sans telemetrie supplementaire.' }
        }
        $launchArgs = @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $Root 'bin\launch.ps1'))
        if ($script:V28EnginePlan -and $script:V28EnginePlan.environment.Count -gt 0) {
            $launchArgs = @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $Root 'bin\studio-launch-v28.ps1'),'-StudioPlan',$script:V28EnginePlanPath)
        }
        if ($Name -eq 'series-s.cmd') { $launchArgs += '-SeriesS' }
        if ($isGame) {
            try {
                $overlayProcess=Start-V41Guide 'larp' $Root (Join-Path $Root 'logs\play.log') $true ([bool]$script:V30OverlayEnabled)
                Write-Host 'Guide en jeu : Pause par defaut (Ctrl + Maj + F11 en secours).'
            } catch { Write-Warning ('Guide non disponible : '+$_.Exception.Message) }
        }
        & powershell.exe @launchArgs
        $engineExit=$LASTEXITCODE
        Write-Output "STUDIO_ENGINE_EXIT=$engineExit"
        if ($engineExit -ne 0) { throw "Moteur termine avec le code $engineExit" }
    } finally {
        if ($overlayProcess) { try { if(!$overlayProcess.HasExited){Stop-Process -Id $overlayProcess.Id -ErrorAction SilentlyContinue};$overlayProcess.Dispose() }catch{} }
        if ($monitor) { if (!$monitor.HasExited) { Stop-Process -Id $monitor.Id -ErrorAction SilentlyContinue }; $monitor.Dispose() }
    }
}
