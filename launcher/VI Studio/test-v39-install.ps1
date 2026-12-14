$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
$originalHome=$HOME
$testRoot=Join-Path ([IO.Path]::GetTempPath()) ('VI39-install-'+[guid]::NewGuid().ToString('N'))
Ensure-Dir $testRoot
function Assert-True([bool]$Condition,[string]$Message){if(!$Condition){throw $Message}}
function New-FixtureZip([string]$Name,[string[]]$Paths){
 $fixtureRoot=Join-Path $testRoot ($Name+'-fixture');Ensure-Dir $fixtureRoot
 foreach($relativePath in $Paths){$file=Join-Path $fixtureRoot $relativePath;Ensure-Dir (Split-Path -Parent $file);[IO.File]::WriteAllText($file,'FICTIVE - '+$relativePath)}
 $zipFile=Join-Path $testRoot ($Name+'.zip');[IO.Compression.ZipFile]::CreateFromDirectory($fixtureRoot,$zipFile);return $zipFile
}
try{
 $Base=$testRoot;$Hub=Join-Path $Base 'Engines';Ensure-Dir $Hub
 Add-Type -AssemblyName System.IO.Compression.FileSystem
 # Check every manifest path, plus blocked paths, using the actual validation helper.
 $manifestPath=Join-Path (Split-Path -Parent $PSScriptRoot) 'Larp\v22-engine-manifest.json'
 $manifest=@(Read-Json $manifestPath);Assert-True ($manifest.Count -eq 267) 'Manifest absent ou incomplet.'
 foreach($m in $manifest){Assert-BaseManifestPath $m.path $m.sha256}
 foreach($badPath in '..\escape','bin\..\escape','../escape','C:\escape','\escape','bin\file:stream'){
  $blocked=$false;try{Assert-BaseManifestPath $badPath ('a'*64)}catch{$blocked=$true};Assert-True $blocked ('Chemin interdit accepte : '+$badPath)
 }
 Write-Host 'OK : 267 chemins de manifestes et refus des chemins hors dossier.'
 # Simulated official releases. No executable in these fixtures can be run.
 $miniFile=Join-Path $testRoot 'fixture-MiniXS.exe';[IO.File]::WriteAllText($miniFile,'FICTIVE-MiniXS')
 $amdZip=New-FixtureZip 'amd' @('Larp\launcher.cmd','Larp\bin\launcher.ps1','Larp\bin\larp.exe')
 $bogdyZip=New-FixtureZip 'bogdy' @('victory-amd.exe','scripts\PLAY_AMD.ps1')
 $script:mockAssets=@{minixs=$miniFile;amd=$amdZip;bogdy=$bogdyZip}
 $script:mockTags=@{minixs='v2.1.1';amd='amd-4.6.1';bogdy='v1.8.0'}
 $script:downloadCount=0;$script:failDeps=$true
 $script:failFetch=$false
 function Assert-Idle {}
 function Get-Release([string]$Id,[bool]$Preview=$false){
  $asset=$script:mockAssets[$Id];[pscustomobject]@{tag=$script:mockTags[$Id];hash=(Get-FileHash -LiteralPath $asset -Algorithm SHA256).Hash;fixture=$asset}
 }
 function Fetch-Asset($Release){$script:downloadCount++;if($script:failFetch){throw 'Echec telechargement simule'};return $Release.fixture}
 function Install-MiniDepsAt([string]$Runtime){
  if($script:failDeps){throw 'Echec SDK simule'}
  foreach($rel in 'D3D12\D3D12Core.dll','D3D12\d3d12SDKLayers.dll','dlss\nvngx_dlss.dll','dlss\nvngx_dlssg.dll'){$file=Join-Path $Runtime $rel;Ensure-Dir (Split-Path -Parent $file);[IO.File]::WriteAllText($file,'FICTIVE DLL')}
 }
 $source=Join-Path $Base 'Larp\data\7952987A';Ensure-Dir (Join-Path $source 'saves');Ensure-Dir (Join-Path $source 'storage');[IO.File]::WriteAllText((Join-Path $source 'saves\example'),'original');[IO.File]::WriteAllText((Join-Path $source 'settings.ini'),'do not migrate')
 # Fresh install failure must retain the runtime and version metadata.
 $failed=$false;try{Install-Engine 'minixs' $false}catch{$failed=$true;Assert-True ($_.Exception.Message -match 'Moteur conserve') 'Mauvais motif erreur SDK.'}
 Assert-True $failed 'Echec SDK non signale.'
 $st=Engine-State 'minixs';Assert-True ($st.version -eq 'v2.1.1') 'Runtime non conserve apres echec SDK.'
 $miniRoot=Engine-Runtime 'minixs' $st;Assert-True (Validate-Runtime 'minixs' $miniRoot) 'MiniXS absent apres echec SDK.'
 Assert-True (!(Test-MiniDeps $miniRoot)) 'Dependances fictivement declarees completes.'
 Assert-True (Test-Path -LiteralPath (Join-Path $miniRoot 'data\7952987A\saves\example')) 'Sauvegarde non copiee.'
 Assert-True (!(Test-Path -LiteralPath (Join-Path $miniRoot 'data\7952987A\settings.ini'))) 'Ancien settings.ini copie.'
 $script:failDeps=$false;$countBefore=$script:downloadCount;Install-Engine 'minixs' $false
 Assert-True (Test-MiniDeps $miniRoot) 'Reprise SDK impossible.'
 Assert-True ($script:downloadCount -eq $countBefore) 'Runtime retelecharge inutilement.'
 Write-Host 'OK : installation MiniXS, erreur SDK, conservation, reprise sans retelecharger.'
 Install-Engine 'amd' $false;Install-Engine 'bogdy' $false
 foreach($id in 'amd','bogdy'){$state=Engine-State $id;Assert-True ($state.version -eq $script:mockTags[$id]) ('Etat incorrect : '+$id);Assert-True (Validate-Runtime $id (Engine-Runtime $id $state)) ('Runtime absent : '+$id)}
 $amdRoot=Engine-Runtime 'amd' (Engine-State 'amd');$bogdyRoot=Engine-Runtime 'bogdy' (Engine-State 'bogdy')
 Assert-True ($miniRoot -ne $amdRoot -and $amdRoot -ne $bogdyRoot) 'Dossiers melanges.'
 Assert-True (Test-Path -LiteralPath (Join-Path $amdRoot 'data\7952987A\saves\example')) 'Copie AMD absente.'
 Assert-True (!(Test-Path -LiteralPath (Join-Path $bogdyRoot 'data\7952987A'))) 'Copie Bogdy non validee effectuee.'
 Write-Host 'OK : installation AMD avec sous-dossier, Bogdy, isolation et copie conditionnelle.'
 # Update failure preserves old active pointer; retry resumes the candidate.
 Ensure-Dir (Join-Path $miniRoot 'cache');[IO.File]::WriteAllText((Join-Path $miniRoot 'cache\existing'),'keep')
 $script:mockTags.minixs='v2.1.2';$script:failDeps=$true
 $failed=$false;try{Install-Engine 'minixs' $false}catch{$failed=$true};Assert-True $failed 'Echec SDK update non signale.'
 Assert-True ((Engine-State 'minixs').version -eq 'v2.1.1') 'Ancienne version active perdue.'
 $script:failDeps=$false;$countBefore=$script:downloadCount;Install-Engine 'minixs' $false
 Assert-True ((Engine-State 'minixs').version -eq 'v2.1.2') 'Mise a jour non active.'
 Assert-True ($script:downloadCount -eq $countBefore) 'Candidat retelecharge.'
 Assert-True (Test-Path -LiteralPath (Join-Path $miniRoot 'cache\existing')) 'Ancien cache perdu.'
 Switch-Version 'minixs' 'v2.1.1';Assert-True ((Engine-State 'minixs').version -eq 'v2.1.1') 'Retour arriere incorrect.'
 Write-Host 'OK : update MiniXS, reprise, retour arriere, cache original conserve.'
 $script:mockTags.amd='amd-4.7';$script:failFetch=$true
 $failed=$false;try{Install-Engine 'amd' $false}catch{$failed=$true};Assert-True $failed 'Echec telechargement non signale.'
 Assert-True ((Engine-State 'amd').version -eq 'amd-4.6.1') 'Version AMD active modifiee apres echec.'
 Assert-True ($HOME -eq $originalHome) 'Variable HOME modifiee.'
 Assert-True ((Get-Content -LiteralPath (Join-Path $source 'saves\example') -Raw) -eq 'original') 'Sauvegarde source modifiee.'
 Write-Host 'TEST V39 INSTALLATION OK : 3 moteurs, reprise, mises a jour, isolation et HOME intact.'
}finally{Remove-Item -LiteralPath $testRoot -Recurse -Force}
