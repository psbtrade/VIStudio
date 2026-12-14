$ErrorActionPreference='Stop'
$exe=Join-Path (Split-Path -Parent $PSScriptRoot) 'VI Studio.exe'
if(!(Test-Path -LiteralPath $exe)){throw 'Installer la V37 cumulative.'}
Start-Process -FilePath $exe -WorkingDirectory (Split-Path -Parent $exe)
