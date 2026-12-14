$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$testRoot=Join-Path ([IO.Path]::GetTempPath()) ('VI40-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $testRoot
function Assert-True([bool]$ok,[string]$message){if(!$ok){throw $message}}
function Assert-Idle {}
try{
 $Base=$testRoot;$Hub=Join-Path $Base 'Engines';Ensure-Dir $Hub
 $game=Join-Path $Base 'jeu local\game_scarlett_master.exe';Ensure-Dir (Split-Path -Parent $game);[IO.File]::WriteAllText($game,'fixture')
 $h=Get-EngineReadiness 'minixs' $game;Assert-True (!$h.installed -and !$h.ready) 'Faux moteur installe.'
 $rt=Engine-VersionDir 'minixs' 'v2.1.1';Ensure-Dir $rt;$exe=Join-Path $rt 'MiniXS.exe';[IO.File]::WriteAllText($exe,'fixture')
 $meta=@{version='v2.1.1';relative='.';archive_hash=(Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash;previous=''};Write-Json (Join-Path $rt 'vi-install.json') $meta
 $h=Get-EngineReadiness 'minixs' $game;Assert-True (!$h.installed -and $h.recovery.Count -eq 1) 'Version locale non detectee.'
 Recover-EngineIndex 'minixs' 'v2.1.1'
 $h=Get-EngineReadiness 'minixs' $game;Assert-True ($h.installed -and !$h.deps -and !$h.ready) 'SDK incomplet mal signale.'
 foreach($rel in 'D3D12\D3D12Core.dll','D3D12\d3d12SDKLayers.dll','dlss\nvngx_dlss.dll','dlss\nvngx_dlssg.dll'){$f=Join-Path $rt $rel;Ensure-Dir (Split-Path -Parent $f);[IO.File]::WriteAllText($f,'fixture')}
 $h=Get-EngineReadiness 'minixs' $game;Assert-True ($h.installed -and $h.deps -and $h.ready -and !$h.save) 'Moteur pret non detecte.'
 $h=Get-EngineReadiness 'minixs' '';Assert-True ($h.installed -and !$h.ready -and !$h.game) 'Jeu absent mal signale.'
 $data=Join-Path $rt 'data\7952987A';Ensure-Dir (Join-Path $data 'saves');$h=Get-EngineReadiness 'minixs' $game;Assert-True ($h.partial -and !$h.save) 'Progression partielle mal detectee.'
 Ensure-Dir (Join-Path $data 'storage');$h=Get-EngineReadiness 'minixs' $game;Assert-True ($h.ready -and $h.save) 'Progression non detectee.'
 # A corrupt index must not hide an installed version or modify it.
 [IO.File]::WriteAllText((Join-Path (Engine-Home 'minixs') 'current.json'),'invalid');$h=Get-EngineReadiness 'minixs' $game;Assert-True (!$h.installed -and $h.recovery.Count -eq 1) 'Index corrompu non recuperable.'
 Recover-EngineIndex 'minixs' 'v2.1.1';Assert-True ((Get-EngineReadiness 'minixs' $game).ready) 'Index non restaure.'
 foreach($id in 'amd','bogdy'){
  $version=if($id -eq 'amd'){'amd-4.6.1'}else{'v1.8.0'};$rt=Engine-VersionDir $id $version;Ensure-Dir $rt
  $files=if($id -eq 'amd'){@('launcher.cmd','bin\launcher.ps1','bin\larp.exe')}else{@('victory-amd.exe','scripts\PLAY_AMD.ps1')}
  foreach($rel in $files){$f=Join-Path $rt $rel;Ensure-Dir (Split-Path -Parent $f);[IO.File]::WriteAllText($f,'fixture')}
  $meta=@{version=$version;relative='.';archive_hash=('a'*64)};Write-Json (Join-Path $rt 'vi-install.json') $meta;Write-Json (Join-Path (Engine-Home $id) 'current.json') $meta
  $h=Get-EngineReadiness $id $game;Assert-True ($h.installed -and ($h.ready -eq ($id -eq 'amd'))) ('Etat incoherent : '+$id)
 }
 $native=Join-Path $Base 'Larp\bin\larp.exe';Ensure-Dir (Split-Path -Parent $native);[IO.File]::WriteAllText($native,'fixture');Assert-True ((Get-EngineReadiness 'larp' $game).ready) 'Etat NVIDIA incorrect.'
 Write-Host 'OK : moteur absent, index local, SDK, jeu, sauvegarde, reactivation et quatre moteurs.'
}finally{Remove-Item -LiteralPath $testRoot -Recurse -Force}
