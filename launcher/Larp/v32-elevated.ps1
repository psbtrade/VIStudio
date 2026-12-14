param([ValidateSet('1024','2048')][string]$Size='2048',[ValidatePattern('^[a-f0-9]{32}$')][string]$Ticket,[long]$Deadline=0)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$logs=Join-Path $root 'logs';New-Item -ItemType Directory -Force -Path $logs|Out-Null
$result=Join-Path $logs ('heap-admin-'+$Ticket+'.json')
$rec=[ordered]@{state='error';requested_mib=[int]$Size;output='';error='';time=(Get-Date -Format o)}
try {
    $principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if(!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Administrator privileges required.'}
    if(!$Ticket -or [DateTime]::UtcNow.Ticks -gt $Deadline){throw 'Request expired. No driver change made.'}
    if(Get-Process -Name larp -ErrorAction SilentlyContinue){throw 'Close all LARP processes before changing the NVIDIA profile.'}
    $exe=Join-Path $root 'bin\larp.exe'
    if((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -notin '486050EC3B81A4688138F298DB549116249FFE67E558EEB55B51638903C4115C','CB992AE9A72B8B2F34D681796BF3FDD59BF88F9EA70CAD04A57653709DAC1081'){throw 'Unexpected engine hash. No driver change made.'}
    if([DateTime]::UtcNow.Ticks -gt $Deadline){throw 'Request expired. No driver change made.'}
    $pi=New-Object Diagnostics.ProcessStartInfo
    $pi.FileName=$exe;$pi.Arguments="nv-profile --mb $Size";$pi.WorkingDirectory=$root;$pi.UseShellExecute=$false;$pi.RedirectStandardOutput=$true;$pi.RedirectStandardError=$true;$pi.CreateNoWindow=$true
    $p=[Diagnostics.Process]::Start($pi)
    try{$a=$p.StandardOutput.ReadToEndAsync();$b=$p.StandardError.ReadToEndAsync();if(!$p.WaitForExit(60000)){try{$p.Kill()}catch{};throw 'NVIDIA command timed out; read the actual profile before retrying.'};$rec.output=$a.GetAwaiter().GetResult()+"`n"+$b.GetAwaiter().GetResult();if($p.ExitCode -ne 0){throw "NVIDIA command failed: $($p.ExitCode) $($rec.output)"}}finally{$p.Dispose()}
    $rec.state='completed'
}catch{$rec.error=$_.Exception.Message}finally{
    $tmp=$result+'.tmp';[IO.File]::WriteAllText($tmp,($rec|ConvertTo-Json),[Text.UTF8Encoding]::new($false));[IO.File]::Move($tmp,$result)
}
Write-Host $rec.output;Write-Host $rec.error
if($rec.state -ne 'completed'){exit 1};exit 0
