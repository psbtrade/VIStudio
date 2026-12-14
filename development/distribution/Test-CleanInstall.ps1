# Windows clean-install smoke test. Use only a reviewed, redistributable installer.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$Setup,
 [Parameter(Mandatory=$true)][string]$Version,
 [Parameter(Mandatory=$true)][string]$LogDirectory
)
$ErrorActionPreference='Stop'
if($Version -notmatch '^\d+\.\d+\.\d+$'){throw 'Invalid version.'}
$setup=(Get-Item -LiteralPath $Setup).FullName
$logs=[IO.Path]::GetFullPath($LogDirectory)
[void][IO.Directory]::CreateDirectory($logs)
$base=Join-Path ([IO.Path]::GetTempPath()) ('VIStudio test '+[guid]::NewGuid().ToString('N'))
if(Test-Path -LiteralPath $base){throw 'Test directory already exists.'}
$installed=$false
try{
 $p=Start-Process -FilePath $setup -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-',('/DIR="'+$base+'"'),('/LOG="'+(Join-Path $logs 'install.log')+'"')) -PassThru
 if(!$p.WaitForExit(180000)){ $p.Kill(); throw 'Installer timeout.' }
 if($p.ExitCode -ne 0){throw ('Installer exit: '+$p.ExitCode)}
 $installed=$true
 $required=@('VI Studio.exe','studio-bootstrap.ps1','studio-validate.ps1','studio.xaml','Larp\v33-profiles.ps1','LARP-Studio.ps1','VI Studio\core.ps1','VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\version.txt','VI Studio\v58\Update-Core.ps1','VI Studio\v58\Update-Studio.ps1')
 foreach($rel in $required){
  $file=Join-Path $base $rel
  if(!(Test-Path -LiteralPath $file -PathType Leaf) -or (Get-Item -LiteralPath $file).Length -le 0){throw "Missing or empty installed file: $rel"}
 }
 if((Get-Content -LiteralPath (Join-Path $base 'VI Studio\v58\version.txt') -Raw).Trim() -cne $Version){throw 'Installed version mismatch.'}
 # Exercise the actual bootstrap's full dependency and syntax validation first.
 $validation=Join-Path $base 'studio-validate.ps1'
 & (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -STA -File $validation -All *> (Join-Path $logs 'startup-validation.log')
 if($LASTEXITCODE -ne 0){throw 'Full startup validation failed. See startup-validation.log.'}
 # Use the same real WPF self-test contract as the existing updater.
 $psi=New-Object Diagnostics.ProcessStartInfo
 $psi.FileName=Join-Path $PSHOME 'powershell.exe'
 $psi.Arguments='-NoLogo -NoProfile -STA -File "'+(Join-Path $base 'LARP-Studio.ps1')+'" -SelfTest'
 $psi.WorkingDirectory=$base
 $psi.UseShellExecute=$false
 $psi.CreateNoWindow=$true
 $psi.RedirectStandardOutput=$true
 $psi.RedirectStandardError=$true
 $proc=New-Object Diagnostics.Process
 $proc.StartInfo=$psi
 try{
  if(!$proc.Start()){throw 'WPF self-test did not start.'}
  $stdout=$proc.StandardOutput.ReadToEndAsync()
  $stderr=$proc.StandardError.ReadToEndAsync()
  if(!$proc.WaitForExit(90000)){ $proc.Kill(); throw 'WPF self-test timeout.' }
  if(!$stdout.Wait(5000) -or !$stderr.Wait(5000)){throw 'Missing self-test output.'}
  [IO.File]::WriteAllText((Join-Path $logs 'selftest.log'),$stdout.Result)
  [IO.File]::WriteAllText((Join-Path $logs 'selftest.err.log'),$stderr.Result)
  if($proc.ExitCode -ne 0 -or $stdout.Result -notmatch '(?m)^AUTOTEST OK[ \t\r]*$' -or ![string]::IsNullOrWhiteSpace($stderr.Result)){throw 'WPF self-test failed.'}
 }finally{$proc.Dispose()}
 Write-Host "Clean installation and WPF self-test passed: $Version"
}finally{
 if($installed){
  $uninstaller=Get-ChildItem -LiteralPath $base -Filter 'unins*.exe' -File | Select-Object -First 1
  if(!$uninstaller){throw 'Uninstaller missing.'}
  $u=Start-Process -FilePath $uninstaller.FullName -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',('/LOG="'+(Join-Path $logs 'uninstall.log')+'"')) -PassThru
  if(!$u.WaitForExit(120000)){ $u.Kill(); throw 'Uninstall timeout.' }
  if($u.ExitCode -ne 0){throw ('Uninstall exit: '+$u.ExitCode)}
  if(Test-Path -LiteralPath (Join-Path $base 'VI Studio.exe')){throw 'Uninstall did not remove launcher.'}
 }
}
