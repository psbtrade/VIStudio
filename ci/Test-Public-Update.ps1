$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$base=Join-Path $root 'baseline'
$out=Join-Path $root 'dist/public';[void][IO.Directory]::CreateDirectory($out)
$source=Join-Path $PSScriptRoot 'Update-Public.ps1'
$hubSource=Join-Path $PSScriptRoot 'Hub-Public.ps1'
. (Join-Path $base 'VI Studio/v58/Update-Core.ps1')
VISyntax $source;VISyntax $hubSource
$t=$null;$e=$null;$ast=[System.Management.Automation.Language.Parser]::ParseFile($source,[ref]$t,[ref]$e)
foreach($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$false)){. ([scriptblock]::Create($f.Extent.Text))}
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
# This job has no GitHub token in its environment, and makes anonymous HTTPS requests.
$releases=VIReadReleases
$work=Join-Path $env:RUNNER_TEMP 'vi-public-test';[void][IO.Directory]::CreateDirectory($work)
foreach($v in '58.0.0','59.0.0'){
 $selection=VISelectRelease $releases $v $true $work
 if(!$selection -or $selection.meta.version -ne '59.0.1'){throw "Public discovery failed for $v"}
}
if(VISelectRelease $releases '59.0.1' $true $work){throw 'Already-current version incorrectly selected'}
if(VISelectRelease $releases '58.0.0' $false $work){throw 'Stable channel incorrectly selected beta'}
$origins=@{'58.0.0'=$base};$metas=@{}
foreach($v in '59.0.0','59.0.1'){
 $r=$releases|Where-Object {$_.tag_name -ceq "studio-v$v-beta"}|Select-Object -First 1
 if(!$r){throw "Missing release $v"}
 $mf=Join-Path $work "$v.json";$zf=Join-Path $work "$v.zip"
 VIGetAsset $r 'release.json' 131072 $mf
 VIGetAsset $r 'VI-Studio-update.zip' 25MB $zf
 $m=Get-Content -LiteralPath $mf -Raw|ConvertFrom-Json
 if($m.version -ne $v -or (VIHash $zf) -ne $m.archiveSha256){throw 'Published manifest mismatch'}
 $dir=Join-Path $work $v;Expand-Archive -LiteralPath $zf -DestinationPath $dir
 foreach($row in $m.files){if($row.path -cnotin $script:VI58Allowed -or (VIHash (VISafe $dir $row.path)) -ne $row.sha){throw 'Published file hash mismatch'}}
 $origins[$v]=$dir;$metas[$v]=$m
}
$payload=Join-Path $work 'next';$rows=@()
foreach($r in $metas['59.0.1'].files){
 $p=$r.path;$dest=VISafe $payload $p;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
 switch($p){
 'VI Studio/v58/Update-Studio.ps1'{Copy-Item -LiteralPath $source -Destination $dest}
 'VI Studio/hub-embedded.ps1'{Copy-Item -LiteralPath $hubSource -Destination $dest}
 'VI Studio/v58/version.txt'{[IO.File]::WriteAllText($dest,"59.0.2"+[Environment]::NewLine,[Text.Encoding]::ASCII)}
 default{Copy-Item -LiteralPath (VISafe $origins['59.0.1'] $p) -Destination $dest}
 }
 VISyntax $dest
 $allowed=@(foreach($v in '58.0.0','59.0.0','59.0.1'){VIHash (VISafe $origins[$v] $p)})
 $allowed+=@($r.allowed)
 $rows+=[pscustomobject]@{path=$p;sha=(VIHash $dest);allowed=@($allowed|Select-Object -Unique);new=$false}
}
# Actual updater core transaction and rollback, with isolated simulated launcher self-test.
foreach($v in '58.0.0','59.0.0','59.0.1'){
 $fixture=Join-Path $work ('fixture-'+$v);[void][IO.Directory]::CreateDirectory($fixture)
 [IO.File]::WriteAllBytes((Join-Path $fixture 'VI Studio.exe'),[byte[]](0))
 Set-Content -LiteralPath (Join-Path $fixture 'LARP-Studio.ps1') -Value 'param([switch]$SelfTest); if($SelfTest){Write-Output "AUTOTEST OK";exit 0}' -Encoding ASCII
 foreach($row in $rows){$p=VISafe $fixture $row.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $p));Copy-Item -LiteralPath (VISafe $origins[$v] $row.path) -Destination $p}
 VIApply $fixture $payload ([pscustomobject]@{files=$rows})
 if((Get-Content -LiteralPath (VISafe $fixture 'VI Studio/v58/version.txt') -Raw).Trim() -ne '59.0.2'){throw 'Fixture update failed'}
 $backup=Get-ChildItem -LiteralPath $fixture -Directory|Where-Object {$_.Name -like 'VI58-backup-*'}|Select-Object -First 1
 $records=Get-Content -LiteralPath (Join-Path $backup.FullName 'records.json') -Raw|ConvertFrom-Json
 VIRestore $fixture $backup.FullName $records
 foreach($row in $rows){if((VIHash (VISafe $fixture $row.path)) -ne (VIHash (VISafe $origins[$v] $row.path))){throw 'Rollback byte mismatch'}}
 Write-Host "Upgrade and byte-exact rollback $v -> 59.0.2: OK"
}
# WPF control event wiring; use a minimal window and a simulated update subprocess.
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$hubView=[System.Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $payload 'VI Studio/hub-embedded.xaml')))
$hubUI=@{};$hubRoot=Join-Path $payload 'VI Studio';$Base=$work
$script:hubBusy=$false;$script:job=$null;$script:hubScanProcess=$null
$win=New-Object Windows.Window;$win.Content=$hubView
function Show-Error($s){throw $s}
$hub=[IO.File]::ReadAllText($hubSource)
$i=$hub.IndexOf('# V58 software releases');$end=$hub.IndexOf('# V59 glass skin:',$i)
if($i -lt 0 -or $end -le $i){throw 'Missing UI integration'}
. ([scriptblock]::Create($hub.Substring($i,$end-$i)))
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace){if(!$button -or $button.ContextMenu.Items.Count -ne 2){throw 'Update button setup invalid'}}
# Exercise close event with actual updater function and real WPF window.
function Start-Process {param($FilePath,$ArgumentList,$WorkingDirectory,$WindowStyle,[switch]$PassThru)
 $script:launchedArgs=$ArgumentList
 return [pscustomobject]@{HasExited=$false}
}
$script:closed=$false;$win.Add_Closed({$script:closed=$true})
$win.Show()
$hubUI.V58Updates.RaiseEvent([System.Windows.RoutedEventArgs]::new([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent))
if($hubUI.V58Updates.IsEnabled -or $hubUI.V58UpdatesWorkspace.IsEnabled -or $script:launchedArgs -notmatch '-Channel Preview'){throw 'Button did not launch default updater'}
$CloseEvent=$script:launchedArgs.Split('"')[-2];VICloseLauncher
$frame=New-Object Windows.Threading.DispatcherFrame
$timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(1000)
$timer.Add_Tick({$timer.Stop();$frame.Continue=$false})
$timer.Start();[Windows.Threading.Dispatcher]::PushFrame($frame)
$script:viUpdateTimer.Stop();$script:viCloseEvent.Dispose()
if(!$script:closed){throw 'Graceful WPF close handshake failed'}
Write-Host 'Both update buttons configured; click launches preview; real WPF close handshake: OK'
# Package for old and new clients: exact baseVersion lets V59.0.0 discover this release; newer clients also use baseVersions.
Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
$zip=Join-Path $out 'VI-Studio-update.zip';$arc=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{foreach($r in $rows){[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,(VISafe $payload $r.path),$r.path,[IO.Compression.CompressionLevel]::Optimal)}}finally{$arc.Dispose()}
@{schema=1;version='59.0.2';baseVersion='59.0.0';baseVersions=@('58.0.0','59.0.0','59.0.1');channel='beta';archiveSha256=(VIHash $zip);files=$rows}|ConvertTo-Json -Depth 8|Set-Content -LiteralPath (Join-Path $out 'release.json') -Encoding UTF8
Write-Host 'Anonymous public discovery, downloads, SHA-256, version selection and update package: OK'
