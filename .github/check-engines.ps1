# Execute only on an isolated Windows runner with a fresh portable directory.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true') { throw 'CI only' }
$work = Join-Path $env:RUNNER_TEMP ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $work | Out-Null
function Get-TestPackage($uri, $expected, $file) {
    $package = Join-Path $work ($file + '.zip')
    curl.exe --proto '=https' --proto-redir '=https' -fsSL --retry 2 --max-time 150 -o $package $uri
    if ($LASTEXITCODE -or (Get-FileHash $package).Hash -ne $expected) { throw "Invalid package $file" }
    $dir = Join-Path $work $file
    Expand-Archive -LiteralPath $package -DestinationPath $dir
    return $dir
}
$vodka = Get-TestPackage 'https://github.com/skuza-oss/vodka/releases/download/v0.7.6/vodka-win64.zip' '7424562edf1573cb1d5254295c37c36cba9babbf3b1a753a00c5515a9a706b72' 'vodka'
$online = Get-TestPackage 'https://github.com/joeplenty/menyoo-dx12/releases/download/v4.3.1/Menyoo-Online-v4.3.1-Windows-x64.zip' '5512cfadbf68fe0ea3b8ec5f10790f4f7c41eaa818b06962148deb73894fca09' 'online'
$root = (Get-ChildItem -LiteralPath $vodka -Recurse -Filter 'vodka-launcher.exe' | Select-Object -First 1).DirectoryName
$server = (Get-ChildItem -LiteralPath $online -Recurse -Filter 'menyoo-server.exe' | Select-Object -First 1).DirectoryName
if (!$root -or !$server) { throw 'Unexpected distribution' }
Copy-Item -LiteralPath $server -Recurse -Destination (Join-Path $root 'VI-Menyoo')
$env:VI_TEST_VODKA = $root
$env:WEBVIEW2_USER_DATA_FOLDER = Join-Path $work 'browser'
cargo test --locked native_overlay -- --ignored --nocapture
$launcherStatus = $LASTEXITCODE
cargo test --locked dedicated_windows -- --ignored --nocapture
if ($LASTEXITCODE -or $launcherStatus) { throw 'Integration failed' }
