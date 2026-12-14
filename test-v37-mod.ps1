$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$test=Join-Path ([IO.Path]::GetTempPath()) ('VI37-test-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $test
try{
 $Base=$test;$Hub=Join-Path $test 'Engines';Ensure-Dir $Hub
 function Assert-Idle {}
 $st=@{version='v2.1.1';relative='.'};$engineHome=Engine-Home 'minixs';$r=Engine-VersionDir 'minixs' 'v2.1.1';Ensure-Dir $r;Write-Json (Join-Path $engineHome 'current.json') $st
 $mods=Join-Path $r 'mods';$stuff=Join-Path $mods 'menyooStuff';Ensure-Dir (Join-Path $stuff 'vehicles');'ancienne DLL'|Set-Content -LiteralPath (Join-Path $mods 'MenyooDX12.dll.disabled');'config personnelle'|Set-Content -LiteralPath (Join-Path $stuff 'menyooConfig.ini');'mon vehicule'|Set-Content -LiteralPath (Join-Path $stuff 'vehicles\car.xml');'anciens noms'|Set-Content -LiteralPath (Join-Path $stuff 'names.json')
 $fixture=Join-Path $test 'fixture';Ensure-Dir (Join-Path $fixture 'menyooStuff');'nouvelle DLL fictive'|Set-Content -LiteralPath (Join-Path $fixture 'dxgi.dll');'config standard'|Set-Content -LiteralPath (Join-Path $fixture 'menyooStuff\menyooConfig.ini');'nouveaux noms'|Set-Content -LiteralPath (Join-Path $fixture 'menyooStuff\names.json');'v3.6.1'|Set-Content -LiteralPath (Join-Path $fixture 'menyooStuff\version.txt')
 Add-Type -AssemblyName System.IO.Compression.FileSystem;$script:fixtureZip=Join-Path $test 'mock.zip';[IO.Compression.ZipFile]::CreateFromDirectory($fixture,$script:fixtureZip)
 function Get-Release([string]$Id,[bool]$Preview=$false){[pscustomobject]@{tag='v3.6.1';hash=(Get-FileHash -LiteralPath $script:fixtureZip -Algorithm SHA256).Hash}}
 function Fetch-Asset($Release){return $script:fixtureZip}
 Install-EngineMod 'minixs';$status=Get-EngineModStatus 'minixs';if($status.version -ne 'v3.6.1' -or $status.enabled -or !$status.backup){throw 'Etat mise a jour incorrect.'}
 if((Get-Content -LiteralPath (Join-Path $stuff 'menyooConfig.ini') -Raw).Trim() -ne 'config personnelle'){throw 'Configuration perdue.'}
 if((Get-Content -LiteralPath (Join-Path $stuff 'names.json') -Raw).Trim() -ne 'nouveaux noms' -or !(Test-Path -LiteralPath (Join-Path $stuff 'vehicles\car.xml'))){throw 'Ressources incorrectes.'}
 $next=Join-Path $test 'next';Ensure-Dir $next;Carry-Menyoo 'minixs' $st $next;if(!(Test-Path -LiteralPath (Join-Path $next 'mods\MenyooDX12.dll.disabled'))){throw 'Copie version incorrecte.'}
 Restore-EngineMod 'minixs';if((Get-Content -LiteralPath (Join-Path $stuff 'names.json') -Raw).Trim() -ne 'anciens noms'){throw 'Restauration incorrecte.'};if(!(Test-Path -LiteralPath (Join-Path $mods 'MenyooDX12.dll.disabled'))){throw 'Etat inactif perdu.'}
 'double'|Set-Content -LiteralPath (Join-Path $mods 'MenyooDX12.dll');$blocked=$false;try{Install-EngineMod 'minixs'}catch{$blocked=$true};if(!$blocked){throw 'Conflit non bloque.'}
 Write-Host 'TEST V37 OK : mise a jour Menyoo simulee, preservation config, ressources, copie version, restauration et refus doublon.'
}finally{Remove-Item -LiteralPath $test -Recurse -Force}
