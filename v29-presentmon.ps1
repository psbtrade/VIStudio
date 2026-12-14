param([Parameter(Mandatory=$true)][string]$Tool,[Parameter(Mandatory=$true)][int]$GamePid)
$ErrorActionPreference='Stop'
$logs=Join-Path $PSScriptRoot 'logs';New-Item -ItemType Directory -Force -Path $logs|Out-Null
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss';$csv=Join-Path $logs "presentmon-$stamp.csv";$status=Join-Path $logs 'presentmon-status.log'
try {
 $exe=Get-Item -LiteralPath $Tool
 $sig=Get-AuthenticodeSignature -LiteralPath $exe.FullName
 $pinned=(Get-FileHash -LiteralPath $exe.FullName -Algorithm SHA256).Hash -ieq '809c339627136cb618b1c702a330045614d90bed42a9a4c74f0d817d8142845a'
 if(!$pinned -and ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Intel')){throw 'PresentMon doit correspondre a la release officielle verifiee ou etre signe Intel.'}
 $proc=Get-Process -Id $GamePid -ErrorAction Stop
 if($proc.Path -ine (Join-Path $PSScriptRoot 'bin\larp.exe')){throw 'Processus LARP de cette installation introuvable.'}
 'Capture dans 10 secondes, duree 60 secondes.'|Set-Content -LiteralPath $status -Encoding UTF8
 & $exe.FullName --process_id $GamePid --output_file $csv --delay 10 --timed 60 --terminate_after_timed 2>&1 | Out-File -LiteralPath $status -Append -Encoding UTF8
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $csv)){throw "Capture non confirmee (code $LASTEXITCODE). Verifier les droits ETW et la version console."}
 "Capture disponible : $csv"|Add-Content -LiteralPath $status -Encoding UTF8
 try {
   $rows=@(Import-Csv -LiteralPath $csv)
   $group=@($rows|Group-Object -Property SwapChainAddress|Sort-Object Count -Descending|Select-Object -First 1)
   $samples=@(foreach($row in $group[0].Group){$v=0.0;if([double]::TryParse([string]$row.MsBetweenPresents,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$v) -and $v -gt 0){$v}})
   $samples=@($samples|Sort-Object)
   if($samples.Count){
     $p99=$samples[[int][math]::Max(0,[math]::Ceiling($samples.Count*0.99)-1)]
     $mean=($samples|Measure-Object -Average).Average
     $summary=[ordered]@{csv=[IO.Path]::GetFileName($csv);swapchain=$group[0].Name;samples=$samples.Count;mean_present_interval_ms=[math]::Round($mean,2);p99_present_interval_ms=[math]::Round($p99,2);note='Intervals between application presents, not necessarily native or displayed FPS. Main swapchain approximated by most rows.'}
     $summary|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $logs 'presentmon-summary.json') -Encoding UTF8
   }
 } catch { ('Resume CSV indisponible : '+$_.Exception.Message)|Add-Content -LiteralPath $status -Encoding UTF8 }
} catch { $_.Exception.Message|Add-Content -LiteralPath $status -Encoding UTF8;exit 1 }
