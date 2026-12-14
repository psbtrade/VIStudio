param([ValidateSet('1024','2048')][string]$Size='2048',[ValidatePattern('^[a-f0-9]{32}$')][string]$Ticket,[long]$Deadline=0)
$ErrorActionPreference='Stop'
$log=Join-Path $PSScriptRoot ('logs\heap-admin-'+$Ticket+'.json')
try {
    Write-Host 'LARP Studio - NVIDIA Shader Heap'
    Write-Host 'Accept the Windows administrator prompt. If it does not appear, use the manual administrator shortcut.'
    $helper=Join-Path $PSScriptRoot 'v32-elevated.ps1'
    $arg='-NoLogo -NoProfile -ExecutionPolicy Bypass -File "'+$helper+'" -Size '+$Size+' -Ticket '+$Ticket+' -Deadline '+$Deadline
    $principal=New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if($principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){$p=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -PassThru -WindowStyle Normal}
    else{$p=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -Verb RunAs -PassThru -WindowStyle Normal}
    $p.Dispose()
}catch{
    if(!(Test-Path -LiteralPath $log)){
        $tmp=$log+'.broker';[IO.File]::WriteAllText($tmp,(@{state='error';error=$_.Exception.Message;output=''}|ConvertTo-Json),[Text.UTF8Encoding]::new($false));[IO.File]::Move($tmp,$log)
    }
    Write-Host $_.Exception.Message;Start-Sleep -Seconds 3;exit 1
}
