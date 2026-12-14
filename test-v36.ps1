$ErrorActionPreference='Stop'
$root=$PSScriptRoot
foreach($name in 'core.ps1','worker.ps1','hub.ps1','studio-bootstrap.ps1','test-v36.ps1'){
 $tokens=$null;$errors=$null
 [void][System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root $name),[ref]$tokens,[ref]$errors)
 if($errors.Count){$errors|Format-List;throw "Erreur de syntaxe : $name"}
 Write-Host "AST OK : $name"
}
. (Join-Path $root 'core.ps1')
$test=Join-Path ([IO.Path]::GetTempPath()) ('VI-Studio-test-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $test
try {
 $Hub=Join-Path $test 'Engines';Ensure-Dir $Hub
 if((Version-Rank 'v2.1.2-rc.3') -le (Version-Rank 'v2.1.1')){throw 'Ordre versions RC incorrect'}
 if((Version-Rank 'v2.1.2') -le (Version-Rank 'v2.1.2-rc.3')){throw 'Ordre stable incorrect'}
 foreach($c in 'Series S','Series X'){foreach($p in 'Cinema','Ultra HD','Smart Quality','Equilibre','Action','Auto Intelligence'){if(!(Get-MiniPlan $p $c).dlss){throw 'Profil vide'}}}
 $src=Join-Path $test 'save-source';$dst=Join-Path $test 'save-target';Ensure-Dir (Join-Path $src 'saves');Ensure-Dir (Join-Path $src 'storage');'test'|Set-Content (Join-Path $src 'saves\mock');'config'|Set-Content (Join-Path $src 'settings.ini');Save-Clone $src $dst
 if(!(Test-Path (Join-Path $dst 'saves\mock')) -or (Test-Path (Join-Path $dst 'settings.ini'))){throw 'Migration incorrecte'}
 $blocked=$false;try{Save-Clone $src $dst}catch{$blocked=$true};if(!$blocked){throw 'Ecrasement non bloque'}
 Add-Type -AssemblyName System.IO.Compression.FileSystem
 $bad=Join-Path $test 'bad.zip';$arc=[IO.Compression.ZipFile]::Open($bad,[IO.Compression.ZipArchiveMode]::Create);try{[void]$arc.CreateEntry('../escape.txt')}finally{$arc.Dispose()};$blocked=$false;try{Expand-Safe $bad (Join-Path $test 'zip-dest')}catch{$blocked=$true};if(!$blocked -or (Test-Path (Join-Path $test 'escape.txt'))){throw 'Evasion ZIP non bloquee'}
 if((Select-MiniTrial 'v2.1.1' 'Series S' 'mock' $false) -ne 'Smart Quality'){throw 'Premier candidat incorrect'}
 Write-Host 'OK : versions, 12 plans MiniXS, migration, refus ecrasement, ZIP, premier essai Auto-Tuning.'
 $ps=Join-Path $PSHOME 'powershell.exe';& $ps -NoProfile -STA -ExecutionPolicy Bypass -File (Join-Path $root 'hub.ps1') -SelfTest;if($LASTEXITCODE -ne 0){throw 'Echec WPF'}
 Write-Host 'TEST V36 OK (sans executer les moteurs).'
}finally{Remove-Item -LiteralPath $test -Recurse -Force}
