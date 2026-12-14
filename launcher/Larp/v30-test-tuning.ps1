$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'v28-engine.ps1')
. (Join-Path $PSScriptRoot 'v30-tuning.ps1')
$Utf8=New-Object Text.UTF8Encoding($false)
$Root=Join-Path ([IO.Path]::GetTempPath()) ('larp-v30-test-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $Root 'logs') -Force|Out-Null
try {
 $r=[pscustomobject]@{autotune=$true;scene='test';profile='balanced';console='Series S';game='test';mod=$false;boost='off';boostfg='fsr2';boostmemory=$false;boostreflex=$false;pcboost=$false;engineboost='off';dlssmodel='default';backend='default';screenwidth=2560;screenheight=1440;telemetry=$true;skipintro=$false}
 $plan=Get-V30Trial $r;if($plan.candidate -ne 'A'){throw 'First trial must be A'}
 $key=$plan.key;$path=Join-Path $Root 'logs\v30-tuning.jsonl'
 foreach($round in 1,2){foreach($id in 'A','B','C','D'){
   $plan=Get-V30Trial $r;if($plan.candidate -ne $id){throw "Round-robin failed: $($plan.candidate) instead of $id"}
   $f=if($id -eq 'B'){35}else{30};$m=if($id -eq 'B'){32}else{40}
   $row=@{key=$key;candidate=$id;valid=$true;success=$true;generation='FSR 2x';fps=$f;slow_window_ms=$m}
   [IO.File]::AppendAllText($path,(($row|ConvertTo-Json -Compress)+[Environment]::NewLine),$Utf8)
 }}
 $winner=Get-V30Trial $r;if($winner.candidate -ne 'B' -or $winner.phase -ne 'winner'){throw 'Winner selection failed'}
 foreach($i in 1,2){Save-V30Failure $winner}
 $winner=Get-V30Trial $r;if($winner.candidate -ne 'A' -or $winner.phase -ne 'winner'){throw 'Failed candidate not excluded'}
 Write-Host 'V30 TEST OK : rotation, choix, exclusion des echecs.'
} finally {Remove-Item -LiteralPath $Root -Recurse -Force}
