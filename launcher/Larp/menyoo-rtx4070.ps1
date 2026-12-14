# Menyoo official release integration; dot-sourced by launcher-rtx4070.ps1.
$script:MenyooVersion = '3.4.4'
$script:MenyooZipName = 'Menyoo-DX12-v3.4.4-Windows-x64.zip'
$script:MenyooUrl = 'https://github.com/joeplenty/menyoo-dx12/releases/download/v3.4.4/Menyoo-DX12-v3.4.4-Windows-x64.zip'
$script:MenyooSha256 = '78d7fc11227f23c0fdb1cc3edfc5006185570b3de3974366dbad053cee287705'
$script:MenyooDir = Join-Path $Root 'mods'
$script:MenyooDll = Join-Path $script:MenyooDir 'MenyooDX12.dll'
$script:MenyooDisabledDll = ($script:MenyooDll + '.disabled')
$script:MenyooStuff = Join-Path $script:MenyooDir 'menyooStuff'
$script:MenyooState = Join-Path $Root 'RTX-menyoo-install.json'
$script:MenyooPref = Join-Path $Root 'RTX-menyoo-disabled.txt'
$script:MenyooLog = Join-Path $Root 'RTX-menyoo-launch.log'
function Write-MenyooLog([string]$Message) {
    [IO.File]::AppendAllText($script:MenyooLog, ('{0} {1}{2}' -f (Get-Date -Format o),$Message,[Environment]::NewLine),$Utf8)
    Write-Host $Message
}
function Test-MenyooEnabled { return !(Test-Path -LiteralPath $script:MenyooPref) }
function Get-MenyooRecord {
    if (!(Test-Path -LiteralPath $script:MenyooState -PathType Leaf)) { return $null }
    $record = Get-Content -LiteralPath $script:MenyooState -Raw | ConvertFrom-Json
    if (($record.version -ne $script:MenyooVersion -or $record.archive_sha256 -ine $script:MenyooSha256) -and ($record.source -ne 'official-github-v35' -or $record.version -notmatch '^\d+\.\d+\.\d+$' -or $record.archive_sha256 -notmatch '^[a-fA-F0-9]{64}$') -or $record.dll_sha256 -notmatch '^[a-fA-F0-9]{64}$') { throw 'Manifest Menyoo inconnu : aucun remplacement automatique.' }
    return $record
}
function Assert-MenyooNoConflict {
    $dirs = @($script:MenyooDir,(Join-Path $Root 'bin\mods'))
    if ($env:LOCALAPPDATA) { $dirs += Join-Path $env:LOCALAPPDATA 'larp\mods' }
    foreach ($dir in $dirs) {
        if (!(Test-Path -LiteralPath $dir -PathType Container)) { continue }
        foreach ($file in Get-ChildItem -LiteralPath $dir -File -Force) {
            if ($file.Name -match '(?i)^menyoo.*\.(dll|asi)$' -and $file.FullName -ine $script:MenyooDll) { throw "Autre DLL Menyoo detectee : $($file.FullName). Desactive-la manuellement avant de lancer." }
        }
    }
    foreach ($dir in @($Root,(Join-Path $Root 'bin'))) {
        $stuff = Join-Path $dir 'menyooStuff'
        if (Test-Path -LiteralPath $stuff) { throw "Autre installation Menyoo detectee : $stuff. Aucune modification automatique." }
    }
    if ($env:LARP_NO_MODS -eq '1' -and (Test-MenyooEnabled)) { throw 'LARP_NO_MODS=1 : le chargement natif des mods est desactive.' }
}
function Assert-MenyooDll([string]$Path,[string]$Hash) {
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'DLL Menyoo non ordinaire.' }
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ine $Hash) { throw 'DLL Menyoo modifiee ou incomplete. Aucun lancement avec cette DLL.' }
}
function Get-MenyooRelease {
    $local = Join-Path $Root $script:MenyooZipName
    if (Test-Path -LiteralPath $local -PathType Leaf) {
        if ((Get-FileHash -LiteralPath $local -Algorithm SHA256).Hash -ine $script:MenyooSha256) { throw 'ZIP Menyoo local : SHA256 incorrect. Telecharge la release officielle.' }
        return $local
    }
    $cache = Join-Path $Root 'RTX-downloads'
    New-Item -ItemType Directory -Path $cache -Force | Out-Null
    Assert-PlainDirectory $cache
    $archive = Join-Path $cache $script:MenyooZipName
    if (Test-Path -LiteralPath $archive -PathType Leaf) {
        if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ine $script:MenyooSha256) { throw "ZIP en cache invalide : $archive. Supprime uniquement ce ZIP puis reessaie." }
        return $archive
    }
    $tmp = "$archive.$([guid]::NewGuid().ToString('N')).part"
    try {
        Write-MenyooLog "Telechargement officiel Menyoo $script:MenyooVersion (une seule fois)."
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $script:MenyooUrl -OutFile $tmp -UseBasicParsing -TimeoutSec 300
        if ((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ine $script:MenyooSha256) { throw 'Empreinte SHA256 de la release incorrecte.' }
        Move-Item -LiteralPath $tmp -Destination $archive
        return $archive
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force } }
}
function Install-MenyooRtx {
    Assert-Closed
    Assert-MenyooNoConflict
    New-Item -ItemType Directory -Path $script:MenyooDir -Force | Out-Null
    Assert-PlainDirectory $script:MenyooDir
    foreach ($p in @($script:MenyooDll,$script:MenyooDisabledDll,$script:MenyooStuff,$script:MenyooState)) {
        if (Test-Path -LiteralPath $p) { throw "Installation deja presente ou incomplete : $p. Aucun ecrasement automatique." }
    }
    $archive = Get-MenyooRelease
    $stage = Join-Path $Root ('.rtx-menyoo-stage-'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage | Out-Null
    $movedStuff = $false; $movedDll = $false; $writtenState = $false
    try {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($archive)
        try {
            $seen = @{}
            foreach ($entry in $zip.Entries) {
                $name = $entry.FullName.Replace('\','/')
                $key = $name.TrimEnd('/')
                if (!$key -or $name.StartsWith('/') -or $name -match '(^|/)\.\.?(/|$)|:|[\x00-\x1f]' -or $seen.ContainsKey($key)) { throw 'Chemin ZIP ambigu ou non autorise.' }
                $seen[$key] = $true
            }
        } finally { $zip.Dispose() }
        Expand-Archive -LiteralPath $archive -DestinationPath $stage
        $candidates = @(Get-ChildItem -LiteralPath $stage -Recurse -File -Filter 'dxgi.dll' | Where-Object { Test-Path -LiteralPath (Join-Path $_.DirectoryName 'menyooStuff') -PathType Container })
        if ($candidates.Count -ne 1) { throw 'Structure de release inattendue : dxgi.dll et menyooStuff doivent etre voisins.' }
        $dll = $candidates[0].FullName
        $stuff = Join-Path $candidates[0].DirectoryName 'menyooStuff'
        $sourceManifest = Get-Manifest $stuff
        $hash = (Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash
        $config = Join-Path $stuff 'menyooConfig.ini'
        if (!(Test-Path -LiteralPath $config -PathType Leaf)) { throw 'Configuration Menyoo absente de la release.' }
        # Modify only the documented hotkey in the [settings] section, keep all other settings.
        $lines = @(Get-Content -LiteralPath $config)
        $section = ''; $changed = $false; $result = @()
        foreach ($line in $lines) {
            if ($line -match '^\s*\[([^\]]+)\]') { $section = $Matches[1] }
            if ($section -ieq 'settings' -and $line -match '^\s*open_key\s*=') {
                if ($changed) { throw 'Configuration Menyoo : open_key en double.' }
                $result += 'open_key = F4'; $changed = $true
            } else { $result += $line }
        }
        if (!$changed) { throw 'Configuration Menyoo : open_key introuvable.' }
        [IO.File]::WriteAllLines($config,[string[]]$result,$Utf8)
        $manifest = Get-Manifest $stuff
        Assert-Closed
        Assert-MenyooNoConflict
        Move-Item -LiteralPath $stuff -Destination $script:MenyooStuff; $movedStuff = $true
        Assert-ManifestEqual $manifest (Get-Manifest $script:MenyooStuff)
        Move-Item -LiteralPath $dll -Destination $script:MenyooDll; $movedDll = $true
        Assert-MenyooDll $script:MenyooDll $hash
        $record = [ordered]@{version=$script:MenyooVersion;archive_sha256=$script:MenyooSha256;dll_sha256=$hash;installed=(Get-Date -Format o);initial_hotkey='F4'}
        [IO.File]::WriteAllText($script:MenyooState,($record | ConvertTo-Json),$Utf8); $writtenState = $true
    } catch {
        if ($writtenState) { Remove-Item -LiteralPath $script:MenyooState -Force -ErrorAction SilentlyContinue }
        if ($movedDll) { Move-Item -LiteralPath $script:MenyooDll -Destination (Join-Path $stage 'rollback.dll') -ErrorAction SilentlyContinue }
        if ($movedStuff) { Move-Item -LiteralPath $script:MenyooStuff -Destination (Join-Path $stage 'rollback-stuff') -ErrorAction SilentlyContinue }
        throw
    } finally { if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue } }
    Write-MenyooLog 'Menyoo installe dans mods\ : release SHA256 valide, DLL intacte, touche F4. Aucun fichier moteur remplace.'
}
function Sync-MenyooRtx {
    Assert-Closed
    Assert-MenyooNoConflict
    $enabled = Test-MenyooEnabled
    $record = Get-MenyooRecord
    if (!$record) {
        if (!$enabled -and !(Test-Path -LiteralPath $script:MenyooDll) -and !(Test-Path -LiteralPath $script:MenyooDisabledDll)) { Write-MenyooLog 'Menyoo OFF : aucune DLL geree active.'; return }
        if ((Test-Path -LiteralPath $script:MenyooDll) -or (Test-Path -LiteralPath $script:MenyooDisabledDll) -or (Test-Path -LiteralPath $script:MenyooStuff)) { throw 'Menyoo deja installe hors de ce kit : pas de modification ni de lancement automatique.' }
        if (!$enabled) { Write-MenyooLog 'Menyoo desactive, aucune installation.'; return }
        Install-MenyooRtx
        $record = Get-MenyooRecord
    }
    Assert-PlainDirectory $script:MenyooDir
    $on = Test-Path -LiteralPath $script:MenyooDll -PathType Leaf
    $off = Test-Path -LiteralPath $script:MenyooDisabledDll -PathType Leaf
    if (!$enabled -and !$on -and !$off) { Write-MenyooLog 'Menyoo OFF : DLL absente, lancement sans le mod.'; return }
    if ($on -eq $off) { throw 'Etat DLL Menyoo ambigu ou incomplet.' }
    if ($enabled) { Assert-PlainDirectory $script:MenyooStuff }
    if ($enabled) {
        if ($on) { Assert-MenyooDll $script:MenyooDll $record.dll_sha256 } else { Assert-MenyooDll $script:MenyooDisabledDll $record.dll_sha256 }
    } elseif ($on) {
        $item = Get-Item -LiteralPath $script:MenyooDll -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'DLL Menyoo liee : intervention manuelle requise.' }
    }
    if ($enabled -and $off) { Move-Item -LiteralPath $script:MenyooDisabledDll -Destination $script:MenyooDll }
    if (!$enabled -and $on) { Move-Item -LiteralPath $script:MenyooDll -Destination $script:MenyooDisabledDll }
    if ($enabled) { Write-MenyooLog 'Menyoo ON (DLL verifiee). F4 par defaut ; confirmation de chargement dans play.log.' }
    else { Write-MenyooLog 'Menyoo OFF (DLL non chargeable, preferences et ressources conservees).' }
}
function Set-MenyooPreference([bool]$Enabled) {
    Assert-Closed
    if ($Enabled) { if (Test-Path -LiteralPath $script:MenyooPref) { Remove-Item -LiteralPath $script:MenyooPref -Force } }
    else { [IO.File]::WriteAllText($script:MenyooPref,'off',$Utf8) }
    if (!$Enabled -or (Test-Path -LiteralPath $script:MenyooState)) { Sync-MenyooRtx }
    else { Write-MenyooLog 'Menyoo active : installation officielle au prochain lancement.' }
}
function Export-MenyooDiagnostics([string]$Destination) {
    if (Test-Path -LiteralPath $script:MenyooLog -PathType Leaf) { Copy-Item -LiteralPath $script:MenyooLog -Destination (Join-Path $Destination 'menyoo-launch.log') }
    foreach ($name in 'menyoo_proxy.log','menyoo.log','plugins.log') {
        $p = Join-Path $script:MenyooStuff $name
        if (Test-Path -LiteralPath $p -PathType Leaf) { Copy-Item -LiteralPath $p -Destination (Join-Path $Destination $name) }
    }
}
