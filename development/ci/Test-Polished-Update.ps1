$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$base=Join-Path $root 'baseline'
$out=Join-Path $root 'dist/polished';[void][IO.Directory]::CreateDirectory($out)
$source=Join-Path $PSScriptRoot 'Update-Polished.ps1'
$hubSource=Join-Path $PSScriptRoot 'Hub-Polished.ps1'
$xamlSource=Join-Path $PSScriptRoot 'Hub-Polished.xaml'
$guideSource=Join-Path $PSScriptRoot 'Guide-Complete.ps1'
. (Join-Path $base 'VI Studio/v58/Update-Core.ps1')
$parseTokens=$null;$parseErrors=$null
$null=[System.Management.Automation.Language.Parser]::ParseFile($hubSource,[ref]$parseTokens,[ref]$parseErrors)
if($parseErrors.Count){throw (($parseErrors|ForEach-Object {"Line $($_.Extent.StartLineNumber): $($_.Message)"}) -join [Environment]::NewLine)}
VISyntax $source;VISyntax $hubSource;VISyntax $xamlSource;VISyntax $guideSource;VISyntax (Join-Path $PSScriptRoot 'Build-ShareInstaller.ps1')
$t=$null;$e=$null;$ast=[System.Management.Automation.Language.Parser]::ParseFile($source,[ref]$t,[ref]$e)
foreach($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]},$false)){. ([scriptblock]::Create($f.Extent.Text))}
[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
# This job has no GitHub token in its environment, and makes anonymous HTTPS requests.
$releases=VIReadReleases
$work=Join-Path $env:RUNNER_TEMP 'vi-public-test';[void][IO.Directory]::CreateDirectory($work)
foreach($v in '58.0.0','59.0.0','59.0.1'){
 $selection=VISelectRelease $releases $v $true $work
 if(!$selection -or $selection.meta.version -ne '59.0.16'){throw "Public discovery failed for $v"}
}
if(VISelectRelease $releases '59.0.16' $true $work){throw 'Already-current version incorrectly selected'}
if(VISelectRelease $releases '58.0.0' $false $work){throw 'Stable channel incorrectly selected beta'}
$origins=@{'58.0.0'=$base};$metas=@{}
foreach($v in '59.0.0','59.0.1','59.0.2','59.0.3','59.0.4','59.0.5','59.0.6','59.0.7','59.0.8','59.0.9','59.0.10','59.0.11','59.0.12','59.0.13','59.0.14','59.0.15','59.0.16'){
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
foreach($r in $metas['59.0.16'].files){if($r.path -eq 'VI Studio/v41-guide-overlay.ps1'){continue}
 $p=$r.path;$dest=VISafe $payload $p;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
 switch($p){
 'VI Studio/v58/Update-Studio.ps1'{Copy-Item -LiteralPath $source -Destination $dest}
 'VI Studio/hub-embedded.ps1'{Copy-Item -LiteralPath $hubSource -Destination $dest}
 'VI Studio/hub-embedded.xaml'{Copy-Item -LiteralPath $xamlSource -Destination $dest}
 'VI Studio/v58/version.txt'{[IO.File]::WriteAllText($dest,"59.0.17"+[Environment]::NewLine,[Text.Encoding]::ASCII)}
 default{Copy-Item -LiteralPath (VISafe $origins['59.0.16'] $p) -Destination $dest}
 }
 VISyntax $dest
 $allowed=@(foreach($v in '58.0.0','59.0.0','59.0.1','59.0.2','59.0.3','59.0.4','59.0.5','59.0.6','59.0.7','59.0.8','59.0.9','59.0.10','59.0.11','59.0.12','59.0.13','59.0.14','59.0.15','59.0.16'){VIHash (VISafe $origins[$v] $p)})
 $allowed+=@($r.allowed)
 $rows+=[pscustomobject]@{path=$p;sha=(VIHash $dest);allowed=@($allowed|Select-Object -Unique);new=$false}
}
# The previous local overlay is not in this repo. Allow only the hashes verified in the V43 recovery and V56/V57 installer archives.
$guidePath='VI Studio/v41-guide-overlay.ps1'
$dest=VISafe $payload $guidePath;Copy-Item -LiteralPath $guideSource -Destination $dest
$rows+=[pscustomobject]@{path=$guidePath;sha=(VIHash $dest);allowed=@('0ec4e31571d14d4c73eecadf9c84a90e51dd78685ce9fb58b169472514e8dc44','b9249cc37114c6cd57ae866e268401a6fd0bc9a1fdef8bb3992e1795e26c943e',(VIHash (VISafe $origins['59.0.4'] $guidePath)),(VIHash (VISafe $origins['59.0.5'] $guidePath)),(VIHash (VISafe $origins['59.0.6'] $guidePath)),(VIHash (VISafe $origins['59.0.7'] $guidePath)),(VIHash (VISafe $origins['59.0.8'] $guidePath)),(VIHash (VISafe $origins['59.0.9'] $guidePath)),(VIHash (VISafe $origins['59.0.10'] $guidePath)),(VIHash (VISafe $origins['59.0.11'] $guidePath)),(VIHash (VISafe $origins['59.0.12'] $guidePath)),(VIHash (VISafe $origins['59.0.13'] $guidePath)),(VIHash (VISafe $origins['59.0.14'] $guidePath)),(VIHash (VISafe $origins['59.0.15'] $guidePath)),(VIHash (VISafe $origins['59.0.16'] $guidePath)));new=$false}
$fixtureRows=@(foreach($row in $rows){if($row.path -ne $guidePath){$row}else{[pscustomobject]@{path=$row.path;sha=$row.sha;allowed=@();new=$false}}})
# Actual updater core transaction and rollback, with isolated simulated launcher self-test.
foreach($v in '58.0.0','59.0.0','59.0.1','59.0.2','59.0.3','59.0.4','59.0.5','59.0.6','59.0.7','59.0.8','59.0.9','59.0.10','59.0.11','59.0.12','59.0.13','59.0.14','59.0.15','59.0.16'){
 $fixture=Join-Path $work ('fixture-'+$v);[void][IO.Directory]::CreateDirectory($fixture)
 [IO.File]::WriteAllBytes((Join-Path $fixture 'VI Studio.exe'),[byte[]](0))
 Set-Content -LiteralPath (Join-Path $fixture 'LARP-Studio.ps1') -Value 'param([switch]$SelfTest); if($SelfTest){Write-Output "AUTOTEST OK";exit 0}' -Encoding ASCII
 foreach($row in $fixtureRows){$p=VISafe $fixture $row.path;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $p));if($row.path -eq $guidePath){[IO.File]::WriteAllText($p,'# simulated previous guide',[Text.Encoding]::ASCII);$row.allowed=@(VIHash $p)}else{Copy-Item -LiteralPath (VISafe $origins[$v] $row.path) -Destination $p}}
 VIApply $fixture $payload ([pscustomobject]@{files=$fixtureRows})
 if((Get-Content -LiteralPath (VISafe $fixture 'VI Studio/v58/version.txt') -Raw).Trim() -ne '59.0.17'){throw 'Fixture update failed'}
 $backup=Get-ChildItem -LiteralPath $fixture -Directory|Where-Object {$_.Name -like 'VI58-backup-*'}|Select-Object -First 1
 $records=Get-Content -LiteralPath (Join-Path $backup.FullName 'records.json') -Raw|ConvertFrom-Json
 VIRestore $fixture $backup.FullName $records
 foreach($row in $fixtureRows){if($row.path -eq $guidePath){if((VIHash (VISafe $fixture $row.path)) -notin $row.allowed){throw 'Guide rollback mismatch'}}elseif((VIHash (VISafe $fixture $row.path)) -ne (VIHash (VISafe $origins[$v] $row.path))){throw 'Rollback byte mismatch'}}
 Write-Host "Upgrade and byte-exact rollback $v -> 59.0.17: OK"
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
foreach($n in 'V608Preset','V608Apply','V608Publisher','V608Game','V608Export','V608Import','V608LarpGraphics','V608BogdyInfo'){if(!$hubView.FindName($n)){throw "Missing V608 control $n"}}
# Use a synthetic JPEG solely to test the local asset loader; not distributed.
$assets=Join-Path $Base 'assets';[void][IO.Directory]::CreateDirectory($assets)
$pixels=New-Object byte[] (1600*900*3);$bmp=[Windows.Media.Imaging.BitmapSource]::Create(1600,900,96,96,[Windows.Media.PixelFormats]::Bgr24,$null,$pixels,4800)
$encoder=New-Object Windows.Media.Imaging.JpegBitmapEncoder;[void]$encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
$fs=[IO.File]::Create((Join-Path $assets 'vice-1.jpg'));try{$encoder.Save($fs)}finally{$fs.Dispose()}
$i=$hub.IndexOf('# V60 common engine navigation');$end=$hub.IndexOf('# V59.0.4 compact studio',$i)
if($i -lt 0 -or $end -le $i){throw 'Missing navigation integration'}
. ([scriptblock]::Create($hub.Substring($i,$end-$i)))
if(!$hubView.FindName('V60Hero').Source -or $script:v60NavButtons.Count -ne 7){throw 'Hero or shared navigation failed'}
$hubUI.LibraryPanel.Visibility='Visible';$hubUI.WorkspacePanel.Visibility='Collapsed';$win.Show();$win.UpdateLayout()
if($hubView.FindName('V607LibraryHero').ActualHeight -gt 190 -or $hubView.FindName('V607LibraryHero').ActualHeight -lt 160){throw 'Library hero actual height regression'}
if($hubView.FindName('V60NextImage').Visibility -ne 'Collapsed'){throw 'Manual slideshow button visible'}
$favs=$hubView.FindName('V608Favorites');$others=$hubView.FindName('V608OtherEngines')
if((($favs.Children|ForEach-Object {$_.Name}) -join ',') -cne 'VodkaCard,LarpCard'){throw 'Favorite order incorrect'}
if((($others.Children|ForEach-Object {$_.Name}) -join ',') -cne 'MiniCard,AmdCard,BogdyCard'){throw 'Other engine order incorrect'}
if($hubView.FindName('TabConstruction').Visibility -ne 'Collapsed' -or $hubView.FindName('V52ModsConstruction').Visibility -ne 'Collapsed' -or $script:v60NavButtons.ContainsKey('Construction')){throw 'Construction exposed'}
$hubUI.LibraryPanel.Visibility='Collapsed';$hubUI.WorkspacePanel.Visibility='Visible';$hubView.FindName('V604EngineHero').Source=$hubView.FindName('V60Hero').Source;$win.UpdateLayout();Sync-V60Navigation
if($hubView.FindName('WorkspaceHeader').ActualHeight -gt 90 -or $hubView.FindName('WorkspaceHeader').ActualHeight -lt 80){throw 'Engine image actual height regression'}
if($hubView.FindName('WorkspaceScroll').ActualHeight -lt 420){throw 'Too little space for engine controls'}
Set-V607Availability 'AVAILABLE 59.0.16'
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate){if($button.Content -ne 'Installer V59.0.16'){throw 'Available version not visible on button'}}
Set-V607Availability 'CURRENT'
if($hubUI.V60WorkspaceStatus.Text -notmatch 'Aucune nouvelle'){throw 'Current status missing'}
Set-V607Availability 'AVAILABLE 59.0.16'
Write-Host 'Actual 1600x900 image: library 190, workspace 90, content viewport and update button states: OK'
if($script:v60Nav.Visibility -ne 'Visible' -or $hubUI.WorkspaceTabs.Visibility -ne 'Collapsed'){throw 'Sidebar layout failed'}
$hubUI.TabGraphics.IsEnabled=$true;$hubUI.TabGraphics.Visibility='Visible';Sync-V60Navigation
$script:v60NavButtons['Graphics'].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
if($script:hubTab -ne 'Graphics'){throw 'Engine sidebar routing failed'}
foreach($id in 'vodka','minixs','amd','bogdy'){
 $script:hubId=$id
 foreach($key in 'Play','Graphics','Metrics','Saves','Mods','Versions'){
  $tab=$hubUI['Tab'+$key];$tab.Visibility='Visible';$tab.IsEnabled=$true
  Sync-V60Navigation
  $script:v60NavButtons[$key].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
  if($script:hubTab -ne $key){throw "Route failed: $id/$key"}
 }
 $script:v60NavButtons['Optimize'].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
 if($script:hubTab -ne 'Graphics' -or !$script:v612Optimizing){throw "Optimisation route failed: $id"}
 $script:v60NavButtons['Graphics'].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
 if($script:v612Optimizing){throw "Optimisation state not cleared: $id"}
}
$script:hubId='vodka'
Write-Host 'Favorite order, hidden construction, all common sidebar routes: OK'
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate){if(!$button -or $button.ContextMenu.Items.Count -ne 2){throw 'Update button setup invalid'}}
function Start-V606Detached {param($file,$arguments)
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
Write-Host 'Real WPF: image loaded, 7 sidebar routes, inline status, three update buttons and graceful close: OK'

# Verify every old named control remains and layout fits the user's recorded 1244x800 viewport.
$oldXaml=[xml]([IO.File]::ReadAllText((Join-Path $origins['59.0.3'] 'VI Studio/hub-embedded.xaml')))
$ns=New-Object Xml.XmlNamespaceManager($oldXaml.NameTable);$ns.AddNamespace('x','http://schemas.microsoft.com/winfx/2006/xaml')
$oldNames=@($oldXaml.SelectNodes('//*[@x:Name and not(ancestor::*[local-name()="ControlTemplate"])]',$ns)|ForEach-Object {$_.GetAttribute('Name','http://schemas.microsoft.com/winfx/2006/xaml')})
foreach($name in $oldNames){if(!$hubView.FindName($name)){throw "Lost existing control: $name"}}
$hubView.Measure([Windows.Size]::new(1000,690));$hubView.Arrange([Windows.Rect]::new(0,0,1000,690));$hubView.UpdateLayout()
if($hubView.FindName('WorkspaceHeader').DesiredSize.Height -gt 155){throw 'Oversized engine header'}
# Test exact native capability and key-discovery functions, not the game itself.
$ast=[System.Management.Automation.Language.Parser]::ParseFile($hubSource,[ref]$t,[ref]$e)
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V604Capabilities','Get-V604Keys'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
Add-Type -TypeDefinition @'
namespace VI53 {public static class PeExports {public static string[] Read(string p){if(p.EndsWith("default_emulator.dll"))return new[]{"viper_scene3d_register_glb","viper_scene3d_submit"}; return new[]{"scriptRegister","scriptUnregister","scriptWait","nativeInit","nativePush64","nativeCall","nativeExists","keyboardHandlerRegister","keyboardHandlerUnregister","blockGameInput","drawRect","drawText","showNotification","logLine","getGameVersion","getHookVersion","spawnObject","createTexture","drawImage","getPadState"};}}}
'@
function Test-V52PE([string]$p){Test-Path -LiteralPath $p -PathType Leaf}
function Get-V41Controls([string]$id){[pscustomobject]@{name=$id;settings='F10';fps='F9'}}
function Get-V41Mod([string]$id,[string]$runtime,[bool]$allowed){[pscustomobject]@{key='';conflict=$false}}
foreach($p in @((Join-Path $hubRoot 'v53\VIPlaceLab.asi'),(Join-Path $hubRoot 'v54\VISceneLab.asi'),(Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native\bin\VISpaLab.asi'))){[void][IO.Directory]::CreateDirectory((Split-Path -Parent $p));[IO.File]::WriteAllText($p,'mock')}
foreach($id in 'larp','minixs','amd','bogdy','vodka'){
 $rt=Join-Path $work ('runtime-'+$id);$mods=Join-Path $rt 'mods';[void][IO.Directory]::CreateDirectory($mods)
 $before=Get-V604Capabilities $id $rt $true;if($before.place -or $before.spa -or $before.scene){throw 'Missing hook incorrectly accepted'}
 foreach($name in 'ViceHook.dll','Kerosene.asi','VIPlaceLab.asi'){[IO.File]::WriteAllText((Join-Path $mods $name),'mock')}
 $c=Get-V604Capabilities $id $rt $true;if(!$c.place -or !$c.spa -or $c.scene -or $c.mods -ne $mods){throw "Capability mismatch $id : $($c.message)"}
 [IO.File]::WriteAllText((Join-Path $rt 'default_emulator.dll'),'mock')
 $c=Get-V604Capabilities $id $rt $true;if(!$c.scene){throw "Scene capability mismatch $id"}
 $keys=Get-V604Keys $id $rt $true;if($keys -notmatch 'Kerosene' -or $keys -notmatch 'Ctrl\+Maj\+B'){throw "Key detection failed $id"}
 if((Get-V604Keys $id $rt $false) -match 'Kerosene'){throw 'Disabled mods displayed'}
}
$guide=[IO.File]::ReadAllText($guideSource);$start=$guide.IndexOf('<Window xmlns=');$end=$guide.IndexOf('</Window>',$start);if($start -lt 0 -or $end -lt 0){throw 'Guide XAML absent'}
$g=[Windows.Markup.XamlReader]::Parse($guide.Substring($start,$end+9-$start));$g.Close()
Write-Host "Compact UI: $($oldNames.Count) preserved controls, capability fixtures for five engines, guide XAML: OK"


# Download the pinned official third-party loader archive and check actual PE exports.
$zipPath=Join-Path $work 'kerosene-official.zip'
Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/ACDevkit/Kerosene/releases/download/v0.10.2-alpha/Kerosene-0.10.2-alpha-larp.zip' -OutFile $zipPath -TimeoutSec 90
if((Get-Item -LiteralPath $zipPath).Length -ne 3977108 -or (VIHash $zipPath) -ne '09f676c91e06bfd9a51e638588f7f458307cdb94a07adc0d8b2ce0551d1b7c2b'){throw 'Official loader digest mismatch'}
$stage=Join-Path $work 'kerosene-stage';Expand-Archive -LiteralPath $zipPath -DestinationPath $stage
Add-Type -Path (Join-Path $PSScriptRoot 'PeExports-Verify.cs')
$exports=[VI605.PeExports]::Read((Join-Path $stage 'mods\ViceHook.dll'))
foreach($key in 'scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion','spawnObject','createTexture','drawImage'){if($key -cnotin $exports){throw "Pinned official loader missing $key"}}
$ast=[System.Management.Automation.Language.Parser]::ParseFile($hubSource,[ref]$t,[ref]$e)
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V605Layout','Get-V605LoaderPlan','Invoke-V605Install','New-V605Worker'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
foreach($id in 'larp','minixs','amd','vodka'){
 $rt=Join-Path $work ('official-plan-'+$id);$layout=Get-V605Layout $id $rt;$plan=@(Get-V605LoaderPlan $layout $stage)
 if($plan.Count -lt 3 -or @($plan|Where-Object {$_.dst -eq (Join-Path $layout.mods 'ViceHook.dll')}).Count -ne 1 -or @($plan|Where-Object {$_.dst -eq (Join-Path $layout.mods 'Kerosene.asi')}).Count -ne 1){throw "Invalid loader plan $id"}
 if($id -in 'minixs','larp' -and @($plan|Where-Object {$_.dst -like '*xinput1_4.dll'}).Count){throw "Unexpected proxy $id"}
 if($id -eq 'minixs' -and $layout.mods -notlike '*\localappdata\larp\mods'){throw 'Wrong isolated MiniXS folder'}
 if($id -eq 'amd' -and $layout.proxy -notlike '*\bin\xinput1_4.dll'){throw 'Wrong AMD proxy'}
 if($id -eq 'vodka' -and $layout.proxy -ne (Join-Path $rt 'xinput1_4.dll')){throw 'Wrong Vodka proxy'}
}
function Ensure-Dir([string]$p){[void][IO.Directory]::CreateDirectory($p)}
$Hub=Join-Path $work 'worker-test';$worker=New-V605Worker
VISyntax $worker;Remove-Item -LiteralPath $worker -Force
$cfg=Join-Path $work 'runtime-vodka\mods\Kerosene';[void][IO.Directory]::CreateDirectory($cfg);Set-Content -LiteralPath (Join-Path $cfg 'settings.ini') -Value 'menu_key=F6' -Encoding ASCII
if((Get-V604Keys 'vodka' (Join-Path $work 'runtime-vodka') $true) -notmatch 'Kerosene : F6'){throw 'Configured menu key not detected'}
Write-Host 'Official archive SHA-256, actual required ViceHook exports, four isolated loader plans, worker syntax and configurable hotkeys: OK'


# Test progression transfer with real files, including empty and already populated targets.
$ast=[System.Management.Automation.Language.Parser]::ParseFile($hubSource,[ref]$t,[ref]$e)
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V606TreeHashes','Copy-V606Progress','Get-V606SaveRoot','Get-V606Sources'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
function Assert-Idle {}
function Assert-PlainTree([string]$path){foreach($f in @(Get-Item -LiteralPath $path -Force)+@(Get-ChildItem -LiteralPath $path -Force -Recurse)){if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Link rejected'}}}
$src=Join-Path $work 'save-source';$dst=Join-Path $work 'save-destination'
foreach($p in (Join-Path $src 'saves'),(Join-Path $src 'storage'),(Join-Path $dst 'saves'),(Join-Path $dst 'storage')){Ensure-Dir $p}
[IO.File]::WriteAllText((Join-Path $src 'saves\slot.dat'),'source-slot')
[IO.File]::WriteAllText((Join-Path $src 'storage\state.dat'),'source-state')
Copy-V606Progress $src $dst $false
if((VIHash (Join-Path $src 'saves\slot.dat')) -ne (VIHash (Join-Path $dst 'saves\slot.dat'))){throw 'Save copy mismatch'}
[IO.File]::WriteAllText((Join-Path $dst 'saves\slot.dat'),'target-old')
$rejected=$false;try{Copy-V606Progress $src $dst $false}catch{$rejected=$true}
if(!$rejected -or [IO.File]::ReadAllText((Join-Path $dst 'saves\slot.dat')) -ne 'target-old'){throw 'Overwrite protection failed'}
Copy-V606Progress $src $dst $true
$old=@(Get-ChildItem -LiteralPath $dst -Directory -Filter 'VI-progression-backup-*'|Where-Object {Test-Path -LiteralPath (Join-Path $_.FullName 'saves\slot.dat')}|Where-Object {[IO.File]::ReadAllText((Join-Path $_.FullName 'saves\slot.dat')) -eq 'target-old'})
if(!$old.Count -or [IO.File]::ReadAllText((Join-Path $src 'saves\slot.dat')) -ne 'source-slot'){throw 'Save backup/source preservation failed'}

# Test all five preset descriptions, three supported automatic preset mappings, and local ZIP exchange.
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V608Presets','Assert-V608SavePath','Export-V608Progress','Import-V608Progress'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
foreach($id in 'larp','minixs','amd','vodka','bogdy'){if(!@(Get-V608Presets $id).Count){throw "Missing preset $id"}}
if(@(Get-V608Presets 'minixs').Count -ne 6){throw 'MiniXS preset count'}
foreach($id in 'amd','vodka'){if(@(Get-V608Presets $id).Count -ne 2){throw 'Console preset count'}}
$share=Join-Path $work 'private-progress.zip';$shareDst=Join-Path $work 'private-progress-target'
Export-V608Progress $src $share
Import-V608Progress $share $shareDst $false
if((VIHash (Join-Path $src 'saves\slot.dat')) -ne (VIHash (Join-Path $shareDst 'saves\slot.dat'))){throw 'ZIP roundtrip failed'}
$bad=Join-Path $work 'bad-progress.zip'
$arc=[IO.Compression.ZipFile]::Open($bad,[IO.Compression.ZipArchiveMode]::Create)
try{[void]$arc.CreateEntry('saves/../../escape.dat')}finally{$arc.Dispose()}
$rejected=$false;try{Import-V608Progress $bad $shareDst $true}catch{$rejected=$true}
if(!$rejected -or (Test-Path -LiteralPath (Join-Path $work 'escape.dat'))){throw 'ZIP traversal not rejected'}
Write-Host 'Engine-specific preset catalog and verified private progression ZIP roundtrip: OK'

# Test the real check-only subprocess with public releases and no install lock.
$checkBase=Join-Path $work 'check-only';$checkDir=Join-Path $checkBase 'VI Studio\v58';Ensure-Dir $checkDir
Copy-Item -LiteralPath $source -Destination (Join-Path $checkDir 'Update-Studio.ps1')
Copy-Item -LiteralPath (Join-Path $root 'baseline/VI Studio/v58/Update-Core.ps1') -Destination $checkDir
foreach($version in '59.0.15','59.0.16'){
 [IO.File]::WriteAllText((Join-Path $checkDir 'version.txt'),$version)
 $resultFile=Join-Path $checkBase 'check.txt'
 & (Join-Path $PSHOME 'powershell.exe') -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $checkDir 'Update-Studio.ps1') -Base $checkBase -CheckOnly -StatusPath $resultFile
 if($LASTEXITCODE -ne 0){throw 'Check-only failed'}
 $actual=[IO.File]::ReadAllText($resultFile).Trim()
 $expected=if($version -eq '59.0.15'){'AVAILABLE 59.0.16'}else{'CURRENT'}
 if($actual -ne $expected -or (Test-Path -LiteralPath (Join-Path $checkBase 'VI58-update.lock'))){throw "Check-only result incorrect: $actual"}
}
Write-Host 'Real anonymous check-only: available/current, no installation lock: OK'
# Verify real isolated updater creation using CIM, not the mock button process.
$fn=$ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Start-V606Detached'},$false)|Select-Object -First 1
. ([scriptblock]::Create($fn.Extent.Text))
$probe=Join-Path $work 'detached-probe.ps1';$marker=Join-Path $work 'detached-probe.ok'
[IO.File]::WriteAllText($probe,('[IO.File]::WriteAllText('''+$marker.Replace("'","''")+''',''OK'')'))
$p=Start-V606Detached (Join-Path $PSHOME 'powershell.exe') ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$probe+'"')
if(!$p.WaitForExit(20000) -or !(Test-Path -LiteralPath $marker)){throw 'Independent process probe failed'};$p.Dispose()
# Exercise restart fallback using a deliberately invalid executable and a harmless STA marker script.
$restart=Join-Path $work 'restart-fixture';Ensure-Dir $restart
[IO.File]::WriteAllBytes((Join-Path $restart 'VI Studio.exe'),[byte[]](0))
[IO.File]::WriteAllText((Join-Path $restart 'LARP-Studio.ps1'),'[IO.File]::WriteAllText((Join-Path $PSScriptRoot "restarted.ok"),"OK")')
$Base=$restart;$LauncherPid=0;VIRestart
$until=[datetime]::UtcNow.AddSeconds(15);while(!(Test-Path -LiteralPath (Join-Path $restart 'restarted.ok')) -and [datetime]::UtcNow -lt $until){Start-Sleep -Milliseconds 250}
if(!(Test-Path -LiteralPath (Join-Path $restart 'restarted.ok'))){throw 'STA fallback restart failed'}
Write-Host 'Real independent process, STA restart fallback, progression import and backup protection: OK'


# V609: strict portable profile validation (no paths, mods or executable fields).
$ast=[System.Management.Automation.Language.Parser]::ParseFile($hubSource,[ref]$t,[ref]$e)
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Convert-V609Profile','New-V609Profile','Get-V609CommunityUrl'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
foreach($id in 'minixs','amd','vodka'){
 $v=New-V609Profile $id 'Series S' 'Smart Quality'
 $round=Convert-V609Profile ($v|ConvertTo-Json)
 if($round.engine -cne $id -or $round.console -cne 'Series S'){throw 'Profile roundtrip failed'}
}
foreach($bad in '{"schema":1,"kind":"vistudio-profile","engine":"vodka","console":"Series S","profile":"","path":"C:\\bad.exe"}','{"schema":1,"kind":"vistudio-profile","engine":"larp","console":"Series S"}','{"schema":1,"kind":"vistudio-profile","engine":"vodka","console":"unknown"}'){
 $reject=$false;try{$null=Convert-V609Profile $bad}catch{$reject=$true};if(!$reject){throw 'Unsafe profile accepted'}
}
if((Get-V609CommunityUrl 'https://example.com') -cne 'https://example.com'){throw 'HTTPS validation failed'}
$reject=$false;try{$null=Get-V609CommunityUrl 'http://example.com'}catch{$reject=$true};if(!$reject){throw 'Insecure server accepted'}
foreach($n in 'V609Alert','V609Count','V609Chat','V609Share','V609Import','V609ShareGraphics','V609ImportGraphics'){if(!$hubView.FindName($n)){throw "Missing $n"}}
Write-Host 'Safe portable profiles, HTTPS endpoint validation, Community controls: OK'


# Validate both embedded Community windows and device digest without provisioning an actual admin.
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V6010DeviceHash'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
if((Get-V6010DeviceHash ('a'*64)) -cne 'ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb'){throw 'Device fingerprint failed'}
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Show-V609Chat','Show-V6010Admin'},$false)){
 $raw=$fn.Extent.Text;$a=$raw.IndexOf('<Window xmlns=');$b=$raw.IndexOf('</Window>',$a);if($a -lt 0 -or $b -lt 0){throw 'Community window missing'}
 $dialog=[Windows.Markup.XamlReader]::Parse($raw.Substring($a,$b+9-$a));if(!$dialog.FindName('State')){throw 'Status control missing'};$dialog.Close()
}
if(!$hubView.FindName('V6010Bubble')){throw 'Floating community button missing'}
foreach($n in 'V611VodkaArt','V611LarpArt','V611MiniArt','V611AmdArt','V611BogdyArt','V611Admin'){if(!$hubView.FindName($n)){throw "Missing redesign control $n"}}
if($hubView.FindName('V611Admin').Visibility -ne 'Collapsed'){throw 'Admin must start hidden on new installs'}
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Sync-V611AdminButton'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
$script:fakeAdminKey=Join-Path $env:TEMP ('vi-admin-test-'+[guid]::NewGuid().ToString('N'))
function Get-V6010DevicePath {return $script:fakeAdminKey}
try{
 Sync-V611AdminButton
 if($hubView.FindName('V611Admin').Visibility -ne 'Collapsed'){throw 'Admin leaked on non-enrolled device'}
 [IO.File]::WriteAllText($script:fakeAdminKey,'test-fixture')
 Sync-V611AdminButton
 if($hubView.FindName('V611Admin').Visibility -ne 'Visible'){throw 'Admin button not exposed on enrolled device'}
}finally{Remove-Item -LiteralPath $script:fakeAdminKey -Force -ErrorAction SilentlyContinue;Sync-V611AdminButton}
$chatAst=$ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Show-V609Chat'},$false)|Select-Object -First 1
$raw=$chatAst.Extent.Text;$a=$raw.IndexOf('<Window xmlns=');$b=$raw.IndexOf('</Window>',$a)
$dialog=[Windows.Markup.XamlReader]::Parse($raw.Substring($a,$b+9-$a))
$chatContent=$dialog.Content;$dialog.Content=$null;$chatContent.Resources.MergedDictionaries.Add($dialog.Resources)
$testRoot=New-Object Windows.Controls.Grid;$testOverlay=New-Object Windows.Controls.Border;$testOverlay.Child=$chatContent;[void]$testRoot.Children.Add($testOverlay)
$testRoot.Measure([Windows.Size]::new(1240,760));$testRoot.Arrange([Windows.Rect]::new(0,0,1240,760))
if($testOverlay.Child -ne $chatContent){throw 'Community overlay not mounted'}
foreach($n in 'Record','PreviewVoice','SendVoice','CancelVoice','Listen','Empty','ConnectEmpty','ConnectionToggle','Composer','FeedState','ChannelHint','VoiceProgress','Attach','SaveFile'){if(!$dialog.FindName($n)){throw "Missing voice/empty control $n"}}
$testRoot.Children.Remove($testOverlay);$testOverlay.Child=$null;$dialog.Close()
Write-Host 'Device-only visible admin entry and embedded community layout validated'
Write-Host 'Community and Admin XAML, floating bubble, device fingerprint: OK'


# New chrome visual tree and microphone command wrapper syntax (no microphone access in CI).
$chromeAst=$ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Initialize-V612Chrome'},$false)|Select-Object -First 1
$raw=$chromeAst.Extent.Text;$a=$raw.IndexOf('<Grid xmlns=');$b=$raw.IndexOf('</Grid>',$a);$bar=[Windows.Markup.XamlReader]::Parse($raw.Substring($a,$b+7-$a))
foreach($n in 'AdminTop','Min','Max','Quit','Version'){if(!$bar.FindName($n)){throw "Chrome control missing $n"}}
foreach($n in 'V612OptimizeInfo','V612GraphicsTitle','V612Explore'){if(!$hubView.FindName($n)){throw "Missing V612 $n"}}
Write-Host 'Custom chrome, voice composer, offline state and optimisation controls: OK'


foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V613Project','Get-V613PublicKey'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
if((Get-V613Project) -cne 'https://xteacriwezjievvxikuy.supabase.co' -or (Get-V613PublicKey) -notmatch '^sb_publishable_'){throw 'Invalid public project configuration'}
Write-Host 'Supabase project pinned; no arbitrary server credential routing.'
Copy-Item -LiteralPath (Join-Path $root '../community/supabase/setup.sql') -Destination (Join-Path $out 'VIStudio-Supabase-Setup.sql')
Copy-Item -LiteralPath (Join-Path $root '../community/supabase/enroll.sql') -Destination (Join-Path $out 'VIStudio-Supabase-Enroll.sql')

foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Set-V613Home'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
Set-V613Home $hubView $false 0 0 $true
if($hubView.FindName('V613Onboarding').Visibility -ne 'Visible' -or $hubView.FindName('VodkaVersion').Text -notmatch 'installer$'){throw 'First-run state invalid'}
Set-V613Home $hubView $true 2 1
if($hubView.FindName('V613Onboarding').Visibility -ne 'Collapsed'){throw 'Ready home regression'}
Copy-Item -LiteralPath (Join-Path $root '../community/supabase/guest-access.sql') -Destination (Join-Path $out 'VIStudio-Supabase-Guests.sql')
Copy-Item -LiteralPath (Join-Path $root '../community/supabase/owner.sql') -Destination (Join-Path $out 'VIStudio-Supabase-Owner.sql')

foreach($name in 'Show-V613InstallGuide','Show-V614UpdateNotice'){
 $f=$ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name},$false)|Select-Object -First 1
 $raw=$f.Extent.Text;$a=$raw.IndexOf('<Window xmlns=');$b=$raw.IndexOf('</Window>',$a);$wd=[Windows.Markup.XamlReader]::Parse($raw.Substring($a,$b+9-$a))
 $names=if($name -eq 'Show-V613InstallGuide'){@('P0','P1','P2','P3','P4','P5','P6','Next','Back','Detect','Folder','Install','Presets','Play','GuideProgress')}else{@('AppPanel','EnginePanel','ModPanel','App','Later','Details')}
 foreach($n in $names){if(!$wd.FindName($n)){throw "Missing $name / $n"}}
 $wd.Close()
}
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Get-V614GuideCanAdvance'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
if((Get-V614GuideCanAdvance 2 '' $true $true $false) -or (Get-V614GuideCanAdvance 3 'vodka' $false $true $false) -or (Get-V614GuideCanAdvance 4 'vodka' $true $false $false) -or (Get-V614GuideCanAdvance 4 'vodka' $true $true $true) -or !(Get-V614GuideCanAdvance 4 'vodka' $true $true $false)){throw 'Guide gate regression'}

# Exercise the real preview event handlers, not just the XAML tree.
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Show-V613InstallGuide','Get-V608Presets'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
$previousWin=$win;$win=New-Object Windows.Window;$win.Show();$beforeId=$script:hubId
$script:v614GuideTest={
 param($c,$s)
 function Click-Guide($button){$button.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 if($s.step -ne 0 -or $c.GuideProgress.Value -ne 1){throw 'Guide must start at welcome'}
 Click-Guide $c.Next;Click-Guide $c.Next
 if($s.step -ne 2 -or $c.Next.IsEnabled){throw 'Engine selection gate failed'}
 Click-Guide $c.Evodka;Click-Guide $c.Next
 if($s.step -ne 3 -or $c.Next.IsEnabled){throw 'Game gate failed'}
 Click-Guide $c.Detect;Click-Guide $c.Next
 if($s.step -ne 4 -or $c.Next.IsEnabled){throw 'Readiness gate failed'}
 Click-Guide $c.Install;Click-Guide $c.Next
 if($s.step -ne 5 -or $c.Presets.Items.Count -ne 2){throw 'Preset screen failed'}
 Click-Guide $c.Apply;Click-Guide $c.Next
 if($s.step -ne 6 -or $c.Play.IsEnabled){throw 'Preview must not launch'}
 Click-Guide $c.Back;if($s.step -ne 5){throw 'Back navigation failed'}
}
try{Show-V613InstallGuide $true;if($script:hubId -ne $beforeId){throw 'Preview changed engine'}}finally{$script:v614GuideTest=$null;$win.Close();$win=$previousWin}
Write-Host 'Seven-step preview: live WPF event wiring, readiness gates, presets, back and no launch: OK'

foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Set-V615Badge'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
Set-V615Badge 4;if($hubView.FindName('V615Badge').Visibility -ne 'Visible' -or $hubView.FindName('V615BadgeText').Text -ne '4'){throw 'Unread badge invalid'}
Set-V615Badge 0;if($hubView.FindName('V615Badge').Visibility -ne 'Collapsed'){throw 'Unread reset invalid'}
Copy-Item -LiteralPath (Join-Path $root '../community/supabase/attachments.sql') -Destination (Join-Path $out 'VIStudio-Supabase-Attachments.sql')

if($hubView.Tag -cne 'VIStudio-59.0.17'){throw 'UI version marker invalid'}
if($hubView.FindName('VodkaCard').Height -ne $hubView.FindName('LarpCard').Height){throw 'Favorite tile height mismatch'}
if($hubView.FindName('MiniCard').Height -ne $hubView.FindName('AmdCard').Height -or $hubView.FindName('AmdCard').Height -ne $hubView.FindName('BogdyCard').Height){throw 'Other tile height mismatch'}
foreach($fn in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'Get-V617PackageFiles','Export-V617Package'},$false)){. ([scriptblock]::Create($fn.Extent.Text))}
$clean=Join-Path $work 'package-source';$export=Join-Path $work 'package-destination';Ensure-Dir $clean;Ensure-Dir $export
foreach($name in 'LARP-Studio.ps1','VI Studio\core.ps1','VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\Update-Studio.ps1','VI Studio\v58\Update-Core.ps1','VI Studio\v58\version.txt','assets\vice-1.jpg','VI Studio\logs\private.txt','VI Studio\storage\save.txt','VI Studio\credentials\secret.txt','VI Studio\unknown.dll','Larp\game_scarlett_master.exe'){
 $file=Join-Path $clean $name;Ensure-Dir (Split-Path -Parent $file);[IO.File]::WriteAllText($file,'test')
}
[IO.File]::WriteAllText((Join-Path $clean 'VI Studio\v58\version.txt'),'59.0.17')
Copy-Item -LiteralPath (Join-Path $PSHOME 'powershell.exe') -Destination (Join-Path $clean 'VI Studio.exe')
$inventory=Get-V617PackageFiles $clean
if('assets\vice-1.jpg' -notin $inventory.files -or @($inventory.files|Where-Object {$_ -match 'private|secret|save\.txt|unknown\.dll|game_scarlett'}).Count){throw 'Manifest privacy regression'}
$package=Export-V617Package $clean $export
foreach($name in 'launcher\VI Studio.exe','Launcher-files.txt','A-VERIFIER.txt','VIStudio.ico','VIStudio.iss','Build-ShareInstaller.ps1','Creer-Installateur-Public.cmd','GUIDE-INNO.txt'){if(!(Test-Path -LiteralPath (Join-Path $package $name) -PathType Leaf)){throw "Missing package artifact $name"}}
VISyntax (Join-Path $package 'Build-ShareInstaller.ps1')
Write-Host 'Local package inventory, privacy exclusions, original icon extraction and Inno project: OK'
# Package for old and new clients: exact baseVersion lets V59.0.0 discover this release; newer clients also use baseVersions.
Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
$zip=Join-Path $out 'VI-Studio-update.zip';$arc=[IO.Compression.ZipFile]::Open($zip,[IO.Compression.ZipArchiveMode]::Create)
try{foreach($r in $rows){[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,(VISafe $payload $r.path),$r.path,[IO.Compression.CompressionLevel]::Optimal)}}finally{$arc.Dispose()}
@{schema=1;version='59.0.17';baseVersion='59.0.16';baseVersions=@('58.0.0','59.0.0','59.0.1','59.0.2','59.0.3','59.0.4','59.0.5','59.0.6','59.0.7','59.0.8','59.0.9','59.0.10','59.0.11','59.0.12','59.0.13','59.0.14','59.0.15','59.0.16');channel='beta';archiveSha256=(VIHash $zip);files=$rows}|ConvertTo-Json -Depth 8|Set-Content -LiteralPath (Join-Path $out 'release.json') -Encoding UTF8
$stage=Join-Path $work 'recovery-kit';Ensure-Dir $stage
Copy-Item -LiteralPath $source -Destination (Join-Path $stage 'Update-Recovery.ps1')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Start-Recovery.ps1') -Destination $stage
VISyntax (Join-Path $stage 'Start-Recovery.ps1')
'@echo off','powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Start-Recovery.ps1"','pause'|Set-Content -LiteralPath (Join-Path $stage 'Reparer-VIStudio.cmd') -Encoding ASCII
Compress-Archive -Path "$stage\*" -DestinationPath (Join-Path $out 'VIStudio-Recuperation.zip')
$kit=Join-Path $work 'share-kit';Ensure-Dir $kit
foreach($name in 'Build-ShareInstaller.ps1','SHARE-EDITION.md','Launcher-files.example.txt','Creer-Installateur.cmd','Creer-Installateur-Public.cmd','GUIDE-INNO-PUBLIC.md'){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $kit}
VISyntax (Join-Path $kit 'Build-ShareInstaller.ps1')
Copy-Item -LiteralPath $zip -Destination $kit
Copy-Item -LiteralPath (Join-Path $out 'release.json') -Destination $kit
Compress-Archive -Path "$kit\*" -DestinationPath (Join-Path $out 'VIStudio-Kit-Installateur.zip')
Write-Host 'Anonymous public discovery, downloads, SHA-256, inline updates and V59.0.17 package: OK'
