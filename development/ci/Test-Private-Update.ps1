$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$old=Join-Path $root 'release/payload'
$base=Join-Path $root 'baseline'
$out=Join-Path $root 'dist/private';[void][IO.Directory]::CreateDirectory($out)
$source=Join-Path $PSScriptRoot 'Update-Private.ps1'
# Parse the actual updater and test only its functions, without the interactive entrypoint.
$t=$null;$e=$null;$ast=[System.Management.Automation.Language.Parser]::ParseFile($source,[ref]$t,[ref]$e)
if($e.Count){throw $e[0].Message}
. (Join-Path $base 'VI Studio/v58/Update-Core.ps1')
foreach($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'VIPlain','VIReadReleases','VIGetAsset','VICompatible'},$false)){. ([scriptblock]::Create($f.Extent.Text))}
$releases=VIReadReleases $env:GH_TOKEN
$r=$releases|Where-Object {$_.tag_name -ceq 'studio-v59.0.0-beta'}|Select-Object -First 1
if(!$r -or !$r.prerelease -or $r.draft){throw 'V59 release unavailable'}
$metaFile=Join-Path $out 'old-release.json';$zipFile=Join-Path $out 'old-update.zip'
VIGetAsset $r 'release.json' 131072 $metaFile $env:GH_TOKEN
VIGetAsset $r 'VI-Studio-update.zip' 25MB $zipFile $env:GH_TOKEN
$m=Get-Content -LiteralPath $metaFile -Raw|ConvertFrom-Json
if($m.version -ne '59.0.0' -or (VIHash $zipFile) -ne $m.archiveSha256){throw 'Published V59 manifest mismatch'}
if(!(VICompatible $m '58.0.0') -or (VICompatible $m '57.0.0')){throw 'Compatibility check failed'}
$oldPayload=Join-Path $env:RUNNER_TEMP 'vi59-verified'
Expand-Archive -LiteralPath $zipFile -DestinationPath $oldPayload -Force
$rows=@();$payload=Join-Path $env:RUNNER_TEMP 'vi591-payload'
foreach($r in $m.files){
 if($r.path -cnotin $script:VI58Allowed){throw 'Unexpected old release path'}
 $prior=VISafe $oldPayload $r.path
 if((VIHash $prior) -ne $r.sha){throw 'Published file hash mismatch'}
 $original=VISafe $base $r.path
 if((VIHash $original) -notin @($r.allowed)){throw "V58 baseline hash mismatch: $($r.path)"}
 $dest=VISafe $payload $r.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
 if($r.path -eq 'VI Studio/v58/Update-Studio.ps1'){Copy-Item -LiteralPath $source -Destination $dest}
 elseif($r.path -eq 'VI Studio/v58/version.txt'){[IO.File]::WriteAllText($dest,"59.0.1"+[Environment]::NewLine,[Text.Encoding]::ASCII)}
 else{Copy-Item -LiteralPath $prior -Destination $dest}
 VISyntax $dest
 $allowed=@($r.allowed)+@($r.sha);if($r.path -eq 'VI Studio/v58/Update-Studio.ps1'){$allowed+=@(VIHash $dest)}
 $rows+=[pscustomobject]@{path=$r.path;sha=(VIHash $dest);allowed=@($allowed|Select-Object -Unique);new=$false}
}
# Test the production transaction/rollback with a minimal isolated launcher fixture.
foreach($v in '58.0.0','59.0.0'){
 $fixture=Join-Path $env:RUNNER_TEMP ('vi-fixture-'+$v);[void][IO.Directory]::CreateDirectory($fixture)
 [IO.File]::WriteAllBytes((Join-Path $fixture 'VI Studio.exe'),[byte[]](0))
 Set-Content -LiteralPath (Join-Path $fixture 'LARP-Studio.ps1') -Value 'param([switch]$SelfTest); if($SelfTest){Write-Output "AUTOTEST OK";exit 0}' -Encoding ASCII
 $origin=if($v -eq '58.0.0'){$base}else{$oldPayload}
 foreach($row in $rows){$p=VISafe $fixture $row.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $p));Copy-Item -LiteralPath (VISafe $origin $row.path) -Destination $p}
 Copy-Item -LiteralPath $source -Destination (VISafe $fixture 'VI Studio/v58/Update-Studio.ps1') -Force
 $manifest=[pscustomobject]@{files=$rows}
 VIApply $fixture $payload $manifest
 if((Get-Content -LiteralPath (VISafe $fixture 'VI Studio/v58/version.txt') -Raw).Trim() -ne '59.0.1'){throw 'Fixture update failed'}
 $b=Get-ChildItem -LiteralPath $fixture -Directory|Where-Object {$_.Name -like 'VI58-backup-*'}|Select-Object -First 1
 $records=Get-Content -LiteralPath (Join-Path $b.FullName 'records.json') -Raw|ConvertFrom-Json
 VIRestore $fixture $b.FullName $records
 if((Get-Content -LiteralPath (VISafe $fixture 'VI Studio/v58/version.txt') -Raw).Trim() -ne $v){throw 'Fixture rollback failed'}
 Write-Host "Transaction + restore $v -> 59.0.1: OK"
}
Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
$zip=Join-Path $out 'VI-Studio-update.zip';$arc=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{foreach($r in $rows){[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,(VISafe $payload $r.path),$r.path,[IO.Compression.CompressionLevel]::Optimal)}}finally{$arc.Dispose()}
@{schema=1;version='59.0.1';baseVersion='58.0.0';baseVersions=@('58.0.0','59.0.0');channel='beta';archiveSha256=(VIHash $zip);files=$rows}|ConvertTo-Json -Depth 8|Set-Content -LiteralPath (Join-Path $out 'release.json') -Encoding UTF8
$stage=Join-Path $env:RUNNER_TEMP 'vi-auth-bootstrap';[void][IO.Directory]::CreateDirectory($stage)
Copy-Item -LiteralPath $source -Destination $stage
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Install-Private-Connection.ps1') -Destination $stage
$updaterRow=$rows|Where-Object {$_.path -eq 'VI Studio/v58/Update-Studio.ps1'}
@{sha=(VIHash $source);allowed=@($updaterRow.allowed)}|ConvertTo-Json -Depth 5|Set-Content -LiteralPath (Join-Path $stage 'bootstrap.json') -Encoding UTF8
'@echo off','powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Install-Private-Connection.ps1"','pause'|Set-Content -LiteralPath (Join-Path $stage 'Installer-Connexion.cmd') -Encoding ASCII
Compress-Archive -Path "$stage\*" -DestinationPath (Join-Path $out 'VIStudio-Connexion-GitHub.zip')
Remove-Item -LiteralPath $metaFile,$zipFile -Force
Write-Host 'Real private release download, hash verification, upgrade and rollback fixtures: OK'
