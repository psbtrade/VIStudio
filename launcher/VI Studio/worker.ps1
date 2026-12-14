param([Parameter(Mandatory=$true)][string]$Request)
$ErrorActionPreference='Stop'
try {
 . (Join-Path $PSScriptRoot 'core.ps1')
 Write-Host 'VI Studio V43 - operation lancee.'
 $q=Read-Json $Request
 switch ([string]$q.action){
 {$_ -in 'check','check-all','check-native-auto'} {
  $issues=New-Object 'System.Collections.Generic.List[string]'
  $rows=@(foreach($id in 'larp','minixs','amd','bogdy','vodka','mod'){try{$stable=Get-Release $id;$preview=$null;if($id -in 'larp','minixs'){$preview=Get-Release $id $true};[pscustomobject]@{id=$id;stable=if($stable){$stable.tag}else{'indisponible'};preview=if($preview){$preview.tag}else{''};error=''} }catch{[pscustomobject]@{id=$id;stable='inconnu';preview='';error=$_.Exception.Message}}})
  Write-Json (Join-Path $Hub 'releases.json') $rows;foreach($r in $rows){Write-Host "$($r.id) : $($r.stable) $($r.preview) $($r.error)";if($r.error){$issues.Add("$($r.id) : $($r.error)")}elseif($r.stable -eq 'indisponible'){$issues.Add("$($r.id) : aucune release stable compatible avec SHA256.")}}
  if($q.action -in 'check-all','check-native-auto' -or [bool]$q.auto){
   Assert-Idle
   if($q.action -in 'check-all','check-native-auto' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe'))){
    $req=Join-Path $Hub ('native-'+[guid]::NewGuid().ToString('N')+'.json');try{Write-Json $req @{action='updates';autoupdates=$true;source='manual-all'};Write-Host 'Mises a jour NVIDIA et Menyoo NVIDIA...'; & (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Base 'Larp\v22-worker.ps1') -Request $req;if($LASTEXITCODE -ne 0){$issues.Add('Echec mises a jour NVIDIA. Consulter le journal.')}}catch{$issues.Add($_.Exception.Message)}finally{if(Test-Path -LiteralPath $req){Remove-Item -LiteralPath $req -Force}}
   }
   if($q.action -ne 'check-native-auto'){foreach($id in 'minixs','amd','bogdy'){try{$st=Engine-State $id;$rr=$rows|Where-Object {$_.id -eq $id}|Select-Object -First 1;if($st -and $rr -and (Version-Rank $rr.stable) -gt (Version-Rank $st.version)){Write-Host "Mise a jour stable : $id";Install-Engine $id $false}}catch{$issues.Add("$id : $($_.Exception.Message)")}}
   foreach($id in 'minixs','amd'){try{$m=Get-EngineModStatus $id;if($m -and $m.present){Install-EngineMod $id}}catch{$issues.Add("Menyoo $id : $($_.Exception.Message)")}}}
  }
  if($q.action -in 'check','check-all'){try{. (Join-Path $PSScriptRoot 'v43-extensions.ps1');Update-V43Discovery}catch{Write-Host ('Extensions : '+$_.Exception.Message)}}
  if($issues.Count){foreach($msg in $issues){Write-Host ('REPORT : '+$msg)};throw ('Certaines operations ont echoue : '+($issues -join ' | '))}
 }
 'prepare-v43' {Assert-Idle;if($q.id -notin 'minixs','amd'){throw 'Preparation non validee.'};$st=Engine-State $q.id;if(!$st){Install-Engine $q.id $false;$st=Engine-State $q.id};if($q.id -eq 'minixs' -and !(Test-MiniDeps (Engine-Runtime $q.id $st))){Install-MiniDeps};$source=Join-Path $Base 'Larp\data\7952987A';$dest=Get-DataTitle $q.id $st;if((Test-Path -LiteralPath (Join-Path $source 'saves')) -and (Test-Path -LiteralPath (Join-Path $source 'storage'))){Save-Clone $source $dest $true};Install-EngineMod $q.id;Write-Host 'Preparation terminee. Verifier le chemin du jeu.'}
 'install-larp' {Install-LarpBase}
 'install' {Install-Engine ([string]$q.id) ([bool]$q.preview)}
 'recover' {Recover-EngineIndex ([string]$q.id) ([string]$q.version)}
 'switch' {Switch-Version ([string]$q.id) ([string]$q.version)}
 'deps' {if($q.id -eq 'vodka'){Install-VodkaDepsAt (Engine-Runtime 'vodka' (Engine-State 'vodka'))}else{Install-MiniDeps}}
 'vodka-mfg' {if($q.id -ne 'vodka'){throw 'Vodka required.'};Install-VodkaDepsAt (Engine-Runtime 'vodka' (Engine-State 'vodka')) -Mfg}
 'play-vodka' {Launch-Vodka $q.game $q.console ([bool]$q.mod)}
 'v52-builder' {Install-V52Builder $q.id}
 'v52-kerosene' {Install-V52Kerosene $q.id}
 'v52-favorites' {Configure-V52Builder $q.id}
 'mod' {Install-EngineMod $q.id}
 'rollback-mod' {Restore-EngineMod $q.id}
 'toggle-mod' {Toggle-EngineMod $q.id ([bool]$q.mod)}
 'import' {Assert-Idle;if($q.id -notin 'minixs','amd'){throw 'Migration non validee pour ce moteur.'};$s=Engine-State $q.id;Save-Clone (Join-Path $Base 'Larp\data\7952987A') (Get-DataTitle $q.id $s);Write-Host 'Progression importee.'}
 'play-mini' {Launch-Mini $q.game $q.profile $q.console $q.scene ([bool]$q.mod)}
 'play-amd' {Launch-AmdDirect $q.game $q.console $q.scene}
 'amd-settings' {Launch-Amd $q.scene}
 default {throw 'Operation inconnue.'}
 }
 Write-Json ($Request+'.result.json') @{code=0;action=[string]$q.action;id=[string]$q.id;finished=(Get-Date -Format o)}
 Write-Host 'RESULT=0';exit 0
}catch{$failure=$_;try{Write-Json ($Request+'.result.json') @{code=1;action=[string]$q.action;id=[string]$q.id;message=$failure.Exception.Message;finished=(Get-Date -Format o)}}catch{};Write-Host ('ERREUR : '+$failure.Exception.Message);Write-Host ('Type : '+$failure.Exception.GetType().FullName);Write-Host $failure.ScriptStackTrace;Write-Host 'RESULT=1';exit 1}
