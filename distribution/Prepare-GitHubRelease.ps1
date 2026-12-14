# Windows PowerShell 5.1. Prepare public GitHub release assets from a reviewed Inno package.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$PackageZip,
 [Parameter(Mandatory=$true)][string]$OutputDirectory
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
$zip=(Get-Item -LiteralPath $PackageZip).FullName
$out=[IO.Path]::GetFullPath($OutputDirectory)
if(Test-Path -LiteralPath $out){throw 'Choose a new output directory.'}
$names=@('VIStudio-Setup.exe','SHA256.txt','SECURITY.txt','LIRE-MOI.txt')
$arc=[IO.Compression.ZipFile]::OpenRead($zip)
$stage=Join-Path ([IO.Path]::GetTempPath()) ('VIStudio-release-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($stage)
try{
 if($arc.Entries.Count -ne $names.Count){throw 'Unexpected entries: use only the public Inno package, without saves.'}
 foreach($name in $names){
  $entries=@($arc.Entries|Where-Object {$_.FullName -ceq $name})
  if($entries.Count -ne 1 -or $entries[0].Length -le 0){throw "Missing or duplicate entry: $name"}
  [IO.Compression.ZipFileExtensions]::ExtractToFile($entries[0],(Join-Path $stage $name))
 }
 $manifest=@{}
 foreach($line in Get-Content -LiteralPath (Join-Path $stage 'SHA256.txt')){
  if($line -notmatch '^([a-fA-F0-9]{64})\s+([^\\/]+)$'){throw 'Invalid SHA256 manifest.'}
  $hash=$Matches[1];$name=$Matches[2]
  if($name -cnotin @('VIStudio-Setup.exe','SECURITY.txt','LIRE-MOI.txt') -or $manifest.ContainsKey($name)){throw 'Unexpected or duplicate SHA256 entry.'}
  $manifest[$name]=$hash
 }
 foreach($name in @('VIStudio-Setup.exe','SECURITY.txt','LIRE-MOI.txt')){
  if(!$manifest.ContainsKey($name) -or (Get-FileHash -LiteralPath (Join-Path $stage $name) -Algorithm SHA256).Hash -ine $manifest[$name]){throw "SHA256 mismatch: $name"}
 }
 $setup=Join-Path $stage 'VIStudio-Setup.exe'
 $stream=[IO.File]::OpenRead($setup)
 try{if($stream.ReadByte() -ne 77 -or $stream.ReadByte() -ne 90){throw 'Invalid executable header.'}}finally{$stream.Dispose()}
 # Preserve existing security evidence; this script does not claim to perform a malware scan or sign binaries.
 [void][IO.Directory]::CreateDirectory($out)
 foreach($name in $names){Copy-Item -LiteralPath (Join-Path $stage $name) -Destination (Join-Path $out $name)}
 Write-Host "Prepared assets: $out"
 Write-Host 'Before uploading: verify provenance and licensing, scan the final executable, test install/uninstall and launcher start on clean Windows.'
 Write-Host 'Upload the four files to the matching GitHub Release only after successful review.'
}finally{
 $arc.Dispose()
 Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
}
