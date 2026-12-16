$ErrorActionPreference = 'Stop'
function Get-VIStudioDigest([string]$Path) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $stream = [System.IO.File]::OpenRead($Path)
        try {
            return [System.BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '')
        } finally { $stream.Dispose() }
    } finally { $sha.Dispose() }
}
$root = $env:VI_HOME
$stage = $env:VI_STAGE
$backup = Join-Path $root ('.previous-' + [GUID]::NewGuid().ToString('N'))
$files = @('Runtime/qbittorrent.exe','WebView2Loader.dll','DEMARRER.txt','SHA256.txt','VIStudio.exe')
$done = @()
try {
    $old = Get-Process -Id ([int]$env:VI_OWNER) -ErrorAction SilentlyContinue
    if ($old -and !$old.WaitForExit(90000)) { throw 'VI Studio est encore actif.' }
    if ($stage) {
        $hashes = ConvertFrom-Json $env:VI_DIGESTS
        foreach ($file in $files) {
            $source = Join-Path $stage $file
            if ((Get-VIStudioDigest $source) -ne $hashes.$file) { throw 'Copie non conforme.' }
        }
        foreach ($file in $files) {
            $target = Join-Path $root $file
            $save = Join-Path $backup $file
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($save)) | Out-Null
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
            if (Test-Path -LiteralPath $target) { [IO.File]::Move($target,$save) }
            $done += $file
            [IO.File]::Copy((Join-Path $stage $file),$target)
            if ((Get-VIStudioDigest $target) -ne $hashes.$file) { throw 'Erreur de copie.' }
        }
        $start = New-Object System.Diagnostics.ProcessStartInfo
        $start.FileName = Join-Path $root 'VIStudio.exe'
        $start.WorkingDirectory = $root
        $start.UseShellExecute = $false
        foreach ($name in @('VI_OWNER','VI_HOME','VI_VERSION','VI_STAGE','VI_DIGESTS','VI_METRIC')) {
            $start.EnvironmentVariables.Remove($name)
        }
        $next = [System.Diagnostics.Process]::Start($start)
        if (!$next -or $next.WaitForExit(2000)) { throw 'VI Studio ne redémarre pas.' }
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    } else {
        # Only the three application binaries. Keep local data and all user documents.
        foreach ($file in @('VIStudio.exe','WebView2Loader.dll','Runtime/qbittorrent.exe')) {
            $target = Join-Path $root $file
            if (Test-Path -LiteralPath $target -PathType Leaf) { [IO.File]::Delete($target) }
        }
        if ($env:VI_METRIC) {
            $body = @{op='event';key=$env:VI_METRIC;version=$env:VI_VERSION;body='remove'} | ConvertTo-Json
            try { Invoke-RestMethod -Uri 'https://xteacriwezjievvxikuy.supabase.co/functions/v1/vi-studio' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 10 | Out-Null } catch {}
        }
    }
} catch {
    $message = $_.Exception.Message
    foreach ($file in $done) {
        $target=Join-Path $root $file
        $save=Join-Path $backup $file
        if (Test-Path -LiteralPath $target -PathType Leaf) { [IO.File]::Delete($target) }
        if (Test-Path -LiteralPath $save) { [IO.File]::Move($save,$target) }
    }
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show($message,'VI Studio')
}
