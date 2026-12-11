$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
$root=Split-Path -Parent $PSScriptRoot
$before=[xml]([IO.File]::ReadAllText((Join-Path $root 'baseline/VI Studio/hub-embedded.xaml')))
$afterPath=Join-Path $root 'release/payload/VI Studio/hub-embedded.xaml';$after=[xml]([IO.File]::ReadAllText($afterPath))
$ns=New-Object Xml.XmlNamespaceManager($before.NameTable);$ns.AddNamespace('x','http://schemas.microsoft.com/winfx/2006/xaml')
$old=@($before.SelectNodes('//*[@x:Name and not(ancestor::*[local-name()="ControlTemplate"])]',$ns)|ForEach-Object {$_.GetAttribute('Name','http://schemas.microsoft.com/winfx/2006/xaml')})
$view=[System.Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText($afterPath))
foreach($name in $old){if(!$view.FindName($name)){throw "Control missing: $name"}}
$view.Measure([System.Windows.Size]::new(1000,760));$view.Arrange([System.Windows.Rect]::new(0,0,1000,760));$view.UpdateLayout()
if($view.FindName('V52OpenConstruction').Visibility -ne 'Collapsed' -or $view.FindName('TabConstruction').Visibility -ne 'Visible'){throw 'Construction navigation regression'}
$fixture=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="236"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border Background="#111522"><StackPanel><StackPanel Name="NativeNavigation"><Button Name="NavMods"/></StackPanel><Button Name="V52Construction"/></StackPanel></Border><Grid Grid.Column="1"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions><Border/><Border Name="WizardBar" Grid.Row="1" Visibility="Collapsed"><StackPanel><TextBlock Name="WizardTitle"/><TextBlock Name="WizardHint"/><ProgressBar Name="WizardProgress"/><Button Name="WizardNext"/><Button Name="WizardBack"/><Button Name="WizardCancel"/></StackPanel></Border></Grid><TextBlock Text="VI STUDIO V43"/></Grid></Window>
'@
$win=[System.Windows.Markup.XamlReader]::Parse($fixture)
$ui=@{};foreach($n in 'NativeNavigation','NavMods','WizardBar','WizardTitle','WizardHint','WizardProgress','WizardNext','WizardBack','WizardCancel'){$ui[$n]=$win.FindName($n)}
function Write-Startup($s){Write-Host $s}
$source=[IO.File]::ReadAllText((Join-Path $root 'release/payload/VI Studio/hub-embedded.ps1'));$marker='# V59 glass skin:';$i=$source.IndexOf($marker);$end=$source.IndexOf("Load-EnginePrefs;Resolve-HubGame;Update-UI;Select-Tab 'Play'",$i)
if($i -lt 0 -or $end -le $i){throw 'Missing skin block'}
. ([scriptblock]::Create($source.Substring($i,$end-$i)))
if($win.FindName('V52Construction').Visibility -ne 'Collapsed' -or $ui.NativeNavigation.Children.Count -ne 2){throw 'Native navigation regression'}
$ui.WizardBar.Visibility='Visible';Update-V59WizardLayout
if($win.WindowState -ne 'Maximized' -or $script:v59Root.ColumnDefinitions[0].Width.Value -ne 0){throw 'Immersive wizard failed'}
$ui.WizardBar.Visibility='Collapsed';Update-V59WizardLayout
if($win.WindowState -ne 'Normal' -or $script:v59Root.ColumnDefinitions[0].Width.Value -ne 248){throw 'Wizard restore failed'}
$win.Close()
Write-Host "WPF XAML load, $($old.Count) original controls, construction navigation, immersive wizard and restore: OK"
