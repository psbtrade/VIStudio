param([Parameter(Mandatory=$true)][string]$BaseVersion,[Parameter(Mandatory=$true)][string]$Version,[Parameter(Mandatory=$true)][ValidateSet('stable','beta')][string]$Channel)
$ErrorActionPreference='Stop'
$repo=Split-Path -Parent $PSScriptRoot
if($BaseVersion -notmatch '^\d+\.\d+\.\d+$' -or $Version -notmatch '^\d+\.\d+\.\d+$' -or [version]$Version -le [version]$BaseVersion){throw 'Version invalide.'}
$allowed=[string[]](Get-Content (Join-Path $repo 'ci/allowed.json') -Raw|ConvertFrom-Json)
$manifest=Get-Content (Join-Path $repo 'release/targets.json') -Raw|ConvertFrom-Json
if($manifest.baseVersion -ne $BaseVersion){throw 'Wrong base version in targets.json'}
$payload=Join-Path $repo 'release/payload';$out=Join-Path $repo 'dist/studio';New-Item -ItemType Directory -Force $out|Out-Null
$rows=@();$seen=@{};$zip=Join-Path $out 'VI-Studio-update.zip';if(Test-Path $zip){Remove-Item $zip -Force}
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression
$z=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{
 foreach($r in $manifest.files){
  if($r.path -cnotin $allowed -or $seen.ContainsKey([string]$r.path)){throw "Invalid path: $($r.path)"};$seen[$r.path]=$true
  if(@($r.allowed|Where-Object {$_ -cnotmatch '^[a-f0-9]{64}$'}).Count){throw 'Invalid expected hashes.'}
  $src=Join-Path $payload $r.path
  if(!(Test-Path -LiteralPath $src -PathType Leaf) -or (Get-Item -LiteralPath $src).Length -gt 5MB){throw 'Missing or oversized payload file.'}
  if($r.path -eq 'VI Studio/v58/version.txt'){[IO.File]::WriteAllText($src,$Version+[Environment]::NewLine,[Text.Encoding]::ASCII)}
  if($src.EndsWith('.ps1')){$t=$null;$e=$null;[void][System.Management.Automation.Language.Parser]::ParseFile($src,[ref]$t,[ref]$e);if($e.Count){throw "PowerShell parser failed: $src / $($e[0].Message)"}}
  if($src.EndsWith('.xaml')){[xml]$xml=Get-Content -LiteralPath $src -Raw -Encoding UTF8}
  $rows+= [pscustomobject]@{path=$r.path;sha=(Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash.ToLowerInvariant();allowed=@($r.allowed);new=[bool]$r.new}
  [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$src,$r.path,[IO.Compression.CompressionLevel]::Optimal)
 }
 if(!$seen.ContainsKey('VI Studio/v58/version.txt')){throw 'Missing version file'}
}finally{$z.Dispose()}
if((Get-Item -LiteralPath $zip).Length -gt 25MB){throw 'Archive too large.'}
@{schema=1;version=$Version;baseVersion=$BaseVersion;channel=$Channel;archiveSha256=(Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant();files=@($rows)}|ConvertTo-Json -Depth 8|Set-Content -LiteralPath (Join-Path $out 'release.json') -Encoding UTF8
Write-Host "Package built: $Version / $Channel. Windows syntax checks only; in-game/WPF review remains local."
