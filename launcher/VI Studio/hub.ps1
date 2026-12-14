param([switch]$SelfTest)
$ErrorActionPreference='Stop'
$parent=Split-Path -Parent $PSScriptRoot
if($SelfTest){& (Join-Path $parent 'LARP-Studio.ps1') -SelfTest;exit $LASTEXITCODE}
Start-Process -FilePath (Join-Path $parent 'VI Studio.exe') -WorkingDirectory $parent
