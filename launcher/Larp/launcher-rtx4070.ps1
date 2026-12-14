param([switch]$AutoLaunch)
# LARP RTX 4070 - external profile manager and save migration (Windows PowerShell 5.1+).
$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Data = Join-Path $Root 'data\7952987A'
$BackupRoot = Join-Path $Root 'RTX-backups'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$script:TelemetryEnabled = !(Test-Path -LiteralPath (Join-Path $Root 'RTX-telemetry-off.txt'))
$script:LastGpuLog = $null
. (Join-Path $Root 'menyoo-rtx4070.ps1')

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
function Import-Saves([switch]$Bundled,[switch]$FirstLaunch) {
    Assert-Closed
    if ($Bundled) {
        $old = Join-Path $Root 'RTX-save-import\7952987A'
        Assert-BundledSave $old
    } else {
    $default = Join-Path ([Environment]::GetFolderPath('Desktop')) 'amd-gta6good'
    Write-Host "Ancien dossier AMD (entree = $default)"
    $old = (Read-Host 'Chemin').Trim().Trim('"')
    if (!$old) { $old = $default }
    }
    if (!(Test-Path -LiteralPath (Join-Path $old 'saves') -PathType Container)) { $old = Join-Path $old 'data\7952987A' }
    Assert-PlainDirectory $old
    foreach ($n in 'saves','storage') { Assert-PlainDirectory (Join-Path $old $n) }
    $src = (Get-Item -LiteralPath $old).FullName.TrimEnd('\')
    $dst = [IO.Path]::GetFullPath($Data).TrimEnd('\')
    if ($src -ieq $dst -or $src.StartsWith($dst+'\',[StringComparison]::OrdinalIgnoreCase) -or $dst.StartsWith($src+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Source et destination identiques ou imbriquees.' }
    Write-Host "Source : $src`nDestination : $dst"
    if (!$FirstLaunch -and (Read-Host 'Ecris IMPORTER pour confirmer') -cne 'IMPORTER') { return }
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
            if ($current -ieq $Section) { foreach ($key in $Values.Keys) { if (!$seen.ContainsKey($key)) { $out.Add("$key = $($Values[$key])"); $seen[$key]=$true } } }
            $current=$Matches[1]; if ($current -ieq $Section) { $found=$true }
        }
        if ($current -ieq $Section -and $line -match '^\s*([^#;\[=]+?)\s*=') {
            $key=$Matches[1].Trim()
            if ($Values.Contains($key)) { if (!$seen.ContainsKey($key)) { $out.Add("$key = $($Values[$key])"); $seen[$key]=$true }; continue }
        }
        $out.Add($line)
    }
    if (!$found -and $Section) { $out.Add(''); $out.Add("[$Section]") }
    foreach ($key in $Values.Keys) { if (!$seen.ContainsKey($key)) { $out.Add("$key = $($Values[$key])") } }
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
function Apply-Profile([string]$Mode) {
    Assert-Closed
    New-Item -ItemType Directory -Path $Data -Force | Out-Null
    Assert-PlainDirectory (Join-Path $Root 'data'); Assert-PlainDirectory $Data
    $p = [ordered]@{language='fr';resolution='2560x1440';upscaler='dlss';upscaler_mode='balanced';upscaler_sharpening='0.2';frame_generation='2x';frame_generator='fsr';reflex='on';texture_detail='full';motion_blur='off';frame_rate='40';directional_shadow_quality='medium'}
    $menu = [ordered]@{style='new'}
    switch ($Mode) {
        'action' { $p.upscaler_mode='performance';$p.upscaler_sharpening='0.4';$p.frame_rate='60' }
        'quality' { $p.upscaler_mode='quality';$p.frame_rate='30' }
        'adaptive' { $p.upscaler_mode='quality';$p.upscaler_sharpening='0.4';$p.frame_rate='40' }
        'diagnostic' { $p.frame_generation='off';$p.frame_rate='60' }
    }
    $p['desired_fps'] = $p.frame_rate
    $backup = New-Backup "profil-$Mode"
    foreach ($name in 'settings.ini','menu_style.ini') { $f=Join-Path $Data $name; if (Test-Path -LiteralPath $f) { Copy-Item -LiteralPath $f -Destination $backup } }
    Set-IniValues (Join-Path $Data 'settings.ini') $p 'picture'
    Set-IniValues (Join-Path $Data 'menu_style.ini') $menu ''
    Write-Host "Profil $Mode applique. Anciennes configurations : $backup" -ForegroundColor Green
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
    $lines = @(Get-Content -LiteralPath $play[0].FullName | Where-Object { $_ -match 'ADAPTIVE_V19|RTX adaptive DLSS' })
    [IO.File]::WriteAllLines((Join-Path $dir 'adaptive-intelligence.log'),[string[]]$lines,$Utf8)
    $perf = @(Get-Content -LiteralPath $play[0].FullName | Where-Object { $_ -match 'fps,|times between presents|pictures shown|card memory,|pipelines: every queued|card about|frame generation' })
    [IO.File]::WriteAllLines((Join-Path $dir 'performance.log'),[string[]]$perf,$Utf8)
    if (!$lines.Count) { Write-Warning 'Aucun evenement adaptatif : moteur V19 compile et mode F10 actif requis.' }
    if (!$script:LastGpuLog -and (Test-Path -LiteralPath $BackupRoot -PathType Container)) { $latest=Get-ChildItem -LiteralPath $BackupRoot -Directory -Filter 'gpu-*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1; if ($latest) { $script:LastGpuLog=Join-Path $latest.FullName 'gpu-nvidia.csv' } }
    if ($script:LastGpuLog -and (Test-Path -LiteralPath $script:LastGpuLog -PathType Leaf)) { Copy-Item -LiteralPath $script:LastGpuLog -Destination (Join-Path $dir 'gpu-nvidia.csv') }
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
        & $path
    } finally {
        if ($monitor) { if (!$monitor.HasExited) { Stop-Process -Id $monitor.Id -ErrorAction SilentlyContinue }; $monitor.Dispose() }
    }
}
if (!(Test-Path -LiteralPath (Join-Path $Root 'bin\larp.exe') -PathType Leaf) -or !(Test-Path -LiteralPath (Join-Path $Root 'series-s.cmd') -PathType Leaf)) {
    Write-Host 'Place ces deux fichiers dans le dossier Larp de la version NVIDIA FULL (a cote de series-s.cmd).' -ForegroundColor Yellow
    exit 1
}
Write-Host 'RTX 4070 - V21 | NVIDIA officiel + Menyoo 3.4.4 | Profils et migration' -ForegroundColor Cyan
function Initialize-V21Profile {
    $marker = Join-Path $Root 'RTX-v21-profile-ready.txt'
    if (!(Test-Path -LiteralPath $marker)) {
        $existing = Join-Path $Data 'settings.ini'
        if (!(Test-Path -LiteralPath $existing -PathType Leaf)) { Apply-Profile 'balanced' }
        else { Write-Host 'Reglages existants conserves. Profils disponibles dans REGLAGES.cmd.' }
        [IO.File]::WriteAllText($marker,(Get-Date -Format o),$Utf8)
    }
}
function Test-GameConfigured {
    $f=Join-Path $Root 'game-dir.txt'
    if (!(Test-Path -LiteralPath $f -PathType Leaf)) { return $false }
    $dir=(Get-Content -LiteralPath $f -Raw).Trim().Trim('"')
    if (!$dir) { return $false }
    return (Test-Path -LiteralPath (Join-Path $dir 'game_scarlett_master.exe') -PathType Leaf)
}
if ($AutoLaunch) {
    Assert-Closed
    if (!(Test-GameConfigured)) {
        Write-Host 'Premier lancement : choisis le dossier de ton jeu existant (une seule fois).'
        Start-Official 'configure.cmd'
        if (!(Test-GameConfigured)) { throw 'Dossier du jeu non configure. Relance launcher_cmd.cmd et selectionne le bon dossier.' }
    }
    Initialize-V21Profile
    try { Start-Official 'series-s.cmd' } finally {
        try { Export-Diagnostics } catch { Write-Warning "Export automatique : $($_.Exception.Message)" }
    }
    exit 0
}
Initialize-V21Profile
while ($true) {
    Write-Host "`n1. Importer ma sauvegarde AMD (saves + storage)`n2. Profil Equilibre 1440p`n3. Profil Action 1440p`n4. Profil Qualite 1440p`n5. Profil Diagnostic sans FG`n6. Lancer Series S (recommande 12 Go)`n7. Lancer Series X (experimental, 12 Go)`n8. Configuration officielle`n9. Profil base Adaptive V19 (Qualite, 40 FPS, nettete 0.4)`n10. Importer ma sauvegarde incluse (avec confirmation)`n11. Exporter les diagnostics Adaptive + FPS`n12. Telemetrie NVIDIA optionnelle (actuel : $script:TelemetryEnabled)`n13. Activer / desactiver Menyoo (actuel : $(Test-MenyooEnabled))`n14. Installer / verifier Menyoo maintenant`n0. Quitter"
    try {
        switch (Read-Host 'Choix') {
            '1' { Import-Saves }
            '2' { Apply-Profile 'balanced' }
            '3' { Apply-Profile 'action' }
            '4' { Apply-Profile 'quality' }
            '5' { Apply-Profile 'diagnostic' }
            '6' { Start-Official 'series-s.cmd' }
            '7' { if ((Read-Host 'Series X : budget VRAM a verifier. Ecris OUI') -ceq 'OUI') { Start-Official 'series-x.cmd' } }
            '8' { Start-Official 'configure.cmd' }
            '9' { Apply-Profile 'adaptive'; Write-Host 'Activer le mode adaptatif dans F10 avec le moteur V19 compile uniquement.' }
            '10' { Import-Saves -Bundled }
            '11' { Export-Diagnostics }
            '12' { $script:TelemetryEnabled = !$script:TelemetryEnabled; $pref=Join-Path $Root 'RTX-telemetry-off.txt'; if ($script:TelemetryEnabled) { if (Test-Path -LiteralPath $pref) { Remove-Item -LiteralPath $pref -Force } } else { [IO.File]::WriteAllText($pref,'off',$Utf8) }; Write-Host "Telemetrie NVIDIA : $script:TelemetryEnabled" }
            '13' { Set-MenyooPreference (!(Test-MenyooEnabled)) }
            '14' { Sync-MenyooRtx }
            '0' { exit 0 }
            default { Write-Host 'Choix invalide.' }
        }
    } catch { Write-Host $_.Exception.Message -ForegroundColor Red }
}
