$ErrorActionPreference='Stop'
$Root=$PSScriptRoot;$Utf8=New-Object Text.UTF8Encoding($false)
. (Join-Path $Root 'v35-updates.ps1')
function Check($condition,[string]$message){if(!$condition){throw $message}}
Check ((Get-V35VersionKey 'v1.3.1') -gt (Get-V35VersionKey 'v1.3.1-rc.3')) 'Stable > RC'
Check ((Get-V35VersionKey 'v1.3.1-rc.3') -gt (Get-V35VersionKey 'v1.3.1-rc.2')) 'RC order'
Check ($null -eq (Get-V35VersionKey 'v1.3.1-amd-rc.3')) 'AMD exclusion'
Check ($null -eq (Get-V35VersionKey 'v1.3.1-rc.3-test1')) 'Unqualified test exclusion'
$failed=$false;try{Assert-V35Target 'data\settings.ini'}catch{$failed=$true};Check $failed 'Protected data'
$failed=$false;try{Assert-V35Target 'bin\studio-launch-v28.ps1'}catch{$failed=$true};Check $failed 'Studio script protection'
$failed=$false;try{Assert-V35Target 'bin\dlss\..\..\data\settings.ini'}catch{$failed=$true};Check $failed 'Traversal protection'
Write-Host 'V35 : tests de selection de version et de protection OK.'
