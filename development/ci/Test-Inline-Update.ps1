$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$base=Join-Path $root 'baseline'
$out=Join-Path $root 'dist/inline';[void][IO.Directory]::CreateDirectory($out)
$source=Join-Path $PSScriptRoot 'Update-Inline.ps1'
$hubSource=Join-Path $PSScriptRoot 'Hub-Inline.ps1'
$xamlSource=Join-Path $PSScriptRoot 'Hub-Inline.xaml'
. (Join-Path $base 'VI Studio/v58/Update-Core.ps1')
VISyntax $source;VISyntax $hubSource;VISyntax $xamlSource
$t=$null;$e=$null;$ast=[System.Management.Automation.Language.Parser]::ParseFile($source,[ref]$t,[ref]$e)
foreach($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$false)){. ([scriptblock]::Create($f.Extent.Text))}
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
# This job has no GitHub token in its environment, and makes anonymous HTTPS requests.
$releases=VIReadReleases
$work=Join-Path $env:RUNNER_TEMP 'vi-public-test';[void][IO.Directory]::CreateDirectory($work)
foreach($v in '58.0.0','59.0.0','59.0.1'){
 $selection=VISelectRelease $releases $v $true $work
 if(!$selection -or $selection.meta.version -ne '59.0.2'){throw "Public discovery failed for $v"}
}
if(VISelectRelease $releases '59.0.2' $true $work){throw 'Already-current version incorrectly selected'}
if(VISelectRelease $releases '58.0.0' $false $work){throw 'Stable channel incorrectly selected beta'}
$origins=@{'58.0.0'=$base};$metas=@{}
foreach($v in '59.0.0','59.0.1','59.0.2'){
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
foreach($r in $metas['59.0.2'].files){
 $p=$r.path;$dest=VISafe $payload $p;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
 switch($p){
 'VI Studio/v58/Update-Studio.ps1'{Copy-Item -LiteralPath $source -Destination $dest}
 'VI Studio/hub-embedded.ps1'{Copy-Item -LiteralPath $hubSource -Destination $dest}
 'VI Studio/hub-embedded.xaml'{Copy-Item -LiteralPath $xamlSource -Destination $dest}
 'VI Studio/v58/version.txt'{[IO.File]::WriteAllText($dest,"59.0.3"+[Environment]::NewLine,[Text.Encoding]::ASCII)}
 default{Copy-Item -LiteralPath (VISafe $origins['59.0.2'] $p) -Destination $dest}
 }
 VISyntax $dest
 $allowed=@(foreach($v in '58.0.0','59.0.0','59.0.1','59.0.2'){VIHash (VISafe $origins[$v] $p)})
 $allowed+=@($r.allowed)
 $rows+=[pscustomobject]@{path=$p;sha=(VIHash $dest);allowed=@($allowed|Select-Object -Unique);new=$false}
}
# Actual updater core transaction and rollback, with isolated simulated launcher self-test.
foreach($v in '58.0.0','59.0.0','59.0.1','59.0.2'){
 $fixture=Join-Path $work ('fixture-'+$v);[void][IO.Directory]::CreateDirectory($fixture)
 [IO.File]::WriteAllBytes((Join-Path $fixture 'VI Studio.exe'),[byte[]](0))
 Set-Content -LiteralPath (Join-Path $fixture 'LARP-Studio.ps1') -Value 'param([switch]$SelfTest); if($SelfTest){Write-Output "AUTOTEST OK";exit 0}' -Encoding ASCII
 foreach($row in $rows){$p=VISafe $fixture $row.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $p));Copy-Item -LiteralPath (VISafe $origins[$v] $row.path) -Destination $p}
 VIApply $fixture $payload ([pscustomobject]@{files=$rows})
 if((Get-Content -LiteralPath (VISafe $fixture 'VI Studio/v58/version.txt') -Raw).Trim() -ne '59.0.3'){throw 'Fixture update failed'}
 $backup=Get-ChildItem -LiteralPath $fixture -Directory|Where-Object {$_.Name -like 'VI58-backup-*'}|Select-Object -First 1
 $records=Get-Content -LiteralPath (Join-Path $backup.FullName 'records.json') -Raw|ConvertFrom-Json
 VIRestore $fixture $backup.FullName $records
 foreach($row in $rows){if((VIHash (VISafe $fixture $row.path)) -ne (VIHash (VISafe $origins[$v] $row.path))){throw 'Rollback byte mismatch'}}
 Write-Host "Upgrade and byte-exact rollback $v -> 59.0.3: OK"
}
# Real WPF layout and button wiring, simulated subprocess + real named event.
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$hubView=[Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText($xamlSource))
$hubUI=@{};$hubRoot=Join-Path $payload 'VI Studio';$Base=$work;$SelfTest=$true
$script:hubBusy=$false;$script:job=$null;$script:hubScanProcess=$null;$script:hubWorkspace=$true;$script:hubId='vodka';$script:hubTab='Play'
$win=New-Object Windows.Window;$win.Width=1200;$win.Height=800
$outer=New-Object Windows.Controls.DockPanel
$side=New-Object Windows.Controls.StackPanel;$side.Width=248;[Windows.Controls.DockPanel]::SetDock($side,'Left')
$native=New-Object Windows.Controls.StackPanel;$native.Visibility='Collapsed';[void]$side.Children.Add($native);[void]$outer.Children.Add($side);[void]$outer.Children.Add($hubView);$win.Content=$outer
$ui=@{NativeNavigation=$native}
foreach($n in 'WorkspacePanel','WorkspaceTabs','LibraryPanel','TabPlay','TabGraphics','TabMetrics','TabSaves','TabMods','TabConstruction','TabVersions','V53NvRead'){$hubUI[$n]=$hubView.FindName($n);if(!$hubUI[$n]){throw "Missing $n"}}
function Show-Error($s){throw $s}
function Write-Startup($s){Write-Host $s}
function Select-Tab([string]$Tab){$script:hubTab=$Tab}
function Select-Page([string]$Page){$script:page=$Page}
function Animate-Workspace($Element){}
function Enter-Engine([string]$Id){}
$hub=[IO.File]::ReadAllText($hubSource)
$i=$hub.IndexOf('# V58 software releases');$end=$hub.IndexOf('# V59 glass skin:',$i)
if($i -lt 0 -or $end -le $i){throw 'Missing update integration'}
. ([scriptblock]::Create($hub.Substring($i,$end-$i)))
# Use a synthetic JPEG solely to test the local asset loader; not distributed.
$assets=Join-Path $Base 'assets';[void][IO.Directory]::CreateDirectory($assets)
$bmp=[Windows.Media.Imaging.BitmapSource]::Create(2,2,96,96,[Windows.Media.PixelFormats]::Bgr24,$null,[byte[]](0,0,255,0,255,0,255,0,0,255,255,255),6)
$encoder=New-Object Windows.Media.Imaging.JpegBitmapEncoder;[void]$encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
$fs=[IO.File]::Create((Join-Path $assets 'vice-1.jpg'));try{$encoder.Save($fs)}finally{$fs.Dispose()}
$i=$hub.IndexOf('# V60 common engine navigation');$end=$hub.IndexOf("Load-EnginePrefs;Resolve-HubGame;Update-UI",$i)
if($i -lt 0 -or $end -le $i){throw 'Missing navigation integration'}
. ([scriptblock]::Create($hub.Substring($i,$end-$i)))
if(!$hubView.FindName('V60Hero').Source -or $script:v60NavButtons.Count -ne 8){throw 'Hero or shared navigation failed'}
$hubUI.LibraryPanel.Visibility='Collapsed';$hubUI.WorkspacePanel.Visibility='Visible';$win.Show();Sync-V60Navigation
if($script:v60Nav.Visibility -ne 'Visible' -or $hubUI.WorkspaceTabs.Visibility -ne 'Collapsed'){throw 'Sidebar layout failed'}
$hubUI.TabGraphics.IsEnabled=$true;$hubUI.TabGraphics.Visibility='Visible';Sync-V60Navigation
$script:v60NavButtons['Graphics'].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
if($script:hubTab -ne 'Graphics'){throw 'Engine sidebar routing failed'}
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate){if(!$button -or $button.ContextMenu.Items.Count -ne 2){throw 'Update button setup invalid'}}
function Start-V60Hidden {param($file,$arguments)
 $script:launchedArgs=$arguments
 return [pscustomobject]@{HasExited=$false;ExitCode=0}
}
$script:closed=$false;$win.Add_Closed({$script:closed=$true})
$hubUI.V58UpdatesWorkspace.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
if($hubUI.V58UpdatesWorkspace.IsEnabled -or $script:launchedArgs -notmatch '-Channel Preview' -or $script:launchedArgs -notmatch '-StatusPath' -or $script:launchedArgs -notmatch '-NonInteractive'){throw 'Inline update launch failed'}
$StatusPath=$script:viStatusPath;VIStatus 'Aucune nouvelle mise a jour disponible.'
$frame=New-Object Windows.Threading.DispatcherFrame
$timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(1000)
$timer.Add_Tick({$timer.Stop();$frame.Continue=$false})
$timer.Start();[Windows.Threading.Dispatcher]::PushFrame($frame)
if($hubUI.V60WorkspaceStatus.Text -notmatch 'Aucune nouvelle'){throw 'Inline status not displayed'}
$CloseEvent=($script:launchedArgs -split '"')[5];if($CloseEvent -notmatch '^Local\\VIStudioUpdate-'){throw 'Invalid close event argument'}
VICloseLauncher
$frame=New-Object Windows.Threading.DispatcherFrame;$timer.Start();[Windows.Threading.Dispatcher]::PushFrame($frame)
$script:viUpdateTimer.Stop();$script:viCloseEvent.Dispose()
if(!$script:closed){throw 'Graceful WPF close handshake failed'}
Remove-Item -LiteralPath $StatusPath -Force -ErrorAction SilentlyContinue
Write-Host 'Real WPF: image loaded, 8 sidebar routes, inline status, three update buttons and graceful close: OK'
# Package for old and new clients: exact baseVersion lets V59.0.0 discover this release; newer clients also use baseVersions.
Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
$zip=Join-Path $out 'VI-Studio-update.zip';$arc=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{foreach($r in $rows){[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,(VISafe $payload $r.path),$r.path,[IO.Compression.CompressionLevel]::Optimal)}}finally{$arc.Dispose()}
@{schema=1;version='59.0.3';baseVersion='59.0.2';baseVersions=@('58.0.0','59.0.0','59.0.1','59.0.2');channel='beta';archiveSha256=(VIHash $zip);files=$rows}|ConvertTo-Json -Depth 8|Set-Content -LiteralPath (Join-Path $out 'release.json') -Encoding UTF8
Write-Host 'Anonymous public discovery, downloads, SHA-256, inline updates and V59.0.3 package: OK'
