param([ValidateSet('larp','minixs','amd','bogdy','vodka')][string]$Engine,[string]$Runtime,[int]$WorkerPid,[string]$SessionStart,[string]$LogPath,[switch]$SuppressMod,[switch]$Metrics)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'v41-guide-core.ps1')
function Get-V604Keys([string]$id,[string]$runtime,[bool]$allowed=$true){
 $lines=@()
 if($id -eq 'vodka'){$lines+='VODKA : F10 reglages / F9 FPS (configuration native)'}else{$c=Get-V41Controls $id;$lines+=($c.name+' : '+$c.settings+' reglages / '+$c.fps+' FPS')}
 if(!$allowed){return ($lines+@('Mods desactives pour cette session.') -join [Environment]::NewLine)}
 if(!$runtime){return ($lines -join [Environment]::NewLine)}
 $dirs=@($runtime,(Join-Path $runtime 'mods'),(Join-Path $runtime 'bin'),(Join-Path $runtime 'bin\mods'),(Join-Path $runtime 'localappdata\larp\mods'),(Join-Path $runtime 'localappdata\victory\mods'))|Select-Object -Unique
 foreach($name in 'Riptide.asi','Kerosene.asi','VIPlaceLab.asi','VISpaLab.asi','VISceneLab.asi'){
  $found=@($dirs|Where-Object {Test-Path -LiteralPath (Join-Path $_ $name) -PathType Leaf})
  if(!$found.Count){continue};if($found.Count -gt 1){$lines+=($name+' : doublon, verifier.');continue}
  switch($name){
   'Riptide.asi' {$key='Page Up (defaut)';$cfg=Join-Path $found[0] 'Riptide\settings.ini';if(Test-Path -LiteralPath $cfg){$v=@(Get-Content -LiteralPath $cfg -ErrorAction SilentlyContinue|Where-Object {$_ -match '^\s*builder_key\s*='});if($v.Count -eq 1){$key=($v[0] -split '=',2)[1].Trim()}};$lines+=('Riptide : '+$key+' / A poser, B supprimer, Y mode, LB/RB objet')}
   'Kerosene.asi' {$key=if($id -eq 'bogdy'){'F7'}else{'F4'};$note=' (defaut)';$cfg=Join-Path $found[0] 'Kerosene\settings.ini';if(Test-Path -LiteralPath $cfg){$v=@(Get-Content -LiteralPath $cfg -ErrorAction SilentlyContinue|Where-Object {$_ -match '^\s*menu_key\s*='});if($v.Count -eq 1){$raw=($v[0] -split '=',2)[1].Trim();if($raw -and $raw -ne 'auto'){$key=$raw;$note=' (configuration)'}}};$lines+=('Kerosene : '+$key+$note)}
   'VIPlaceLab.asi' {$lines+='Meubles : Ctrl+Maj+B / LB+RB+Y si manette supportee'}
   'VISpaLab.asi' {$lines+='Spa natif : Ctrl+Maj+J / 1-2 assises / U relever'}
   'VISceneLab.asi' {$lines+='Jacuzzi anime : Ctrl+Maj+G / LB+RB+X si manette supportee'}
  }
 }
 try{$m=Get-V41Mod $id $runtime $allowed;if($m.key){$lines+=('Menyoo : '+$m.key+$(if($m.conflict){' (conflit possible)'}else{''}))}}catch{}
 if($lines.Count -eq 1){$lines+='Aucun des mods reconnus detecte sur disque.'}
 $lines+='Guide : Pause ou Ctrl+Maj+F11. Presence sur disque, chargement en jeu a confirmer.'
 return ($lines -join [Environment]::NewLine)
}

$diagnostic=Join-Path $Runtime 'logs\vi41-guide.log'
try {
 [void][IO.Directory]::CreateDirectory((Split-Path -Parent $diagnostic))
 Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
 Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class VI604Win {
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int n,int v);
 [StructLayout(LayoutKind.Sequential)] public struct RECT {public int Left,Top,Right,Bottom;}
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
}
'@
 $expected=Join-Path $Runtime $(switch($Engine){'minixs'{'MiniXS.exe'};'bogdy'{'victory-amd.exe'};'vodka'{'vodka.exe'};default{'bin\larp.exe'}})
 $config=Get-V41Controls $Engine
 if($Engine -eq 'vodka'){$config=[pscustomobject]@{name='VODKA';accent='#72D9DB'}}
 $guidePref=Get-V43GuidePref $Engine $Runtime
 $xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="350" SizeToContent="Height" WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" Focusable="False" IsHitTestVisible="False"><Border Background="#ED141B2B" BorderBrush="#767A95BA" BorderThickness="1" CornerRadius="16" Padding="13"><StackPanel><DockPanel><Image Name="Logo" Width="38" Height="38" Stretch="Uniform" Margin="0,0,9,0"/><StackPanel><TextBlock Text="VI STUDIO  /  GUIDE" Foreground="#AEB8D0" FontSize="10" FontWeight="Bold"/><TextBlock Name="Engine" FontSize="19" FontWeight="Bold" Foreground="#F3E0FF"/></StackPanel></DockPanel><Border Height="1" Background="#465064" Margin="0,8"/><TextBlock Name="Commands" Foreground="#E8EDF7" TextWrapping="Wrap" FontSize="12" LineHeight="17"/><TextBlock Name="Perf" Foreground="#B2E18D" TextWrapping="Wrap" FontSize="11" Margin="0,5,0,0"/><Border Background="#30364A" CornerRadius="8" Padding="6" Margin="0,8,0,0"><TextBlock Name="Hint" Text="Pause / Ctrl + Maj + F11 · Masquer" Foreground="White" FontSize="11" TextAlignment="Center"/></Border></StackPanel></Border></Window>
'@
 $w=[Windows.Markup.XamlReader]::Parse($xaml)
 $ui=@{};foreach($n in 'Logo','Engine','Commands','Perf','Hint'){$ui[$n]=$w.FindName($n)}
 $ui.Engine.Text=$config.name;$ui.Engine.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString($config.accent)
 try{$art=Get-V42GuideLogo;if($art){$ui.Logo.Source=$art}else{$ui.Logo.Visibility='Collapsed'}}catch{$ui.Logo.Visibility='Collapsed'}
 $w.Add_SourceInitialized({$h=([Windows.Interop.WindowInteropHelper]::new($w)).Handle;$old=[VI604Win]::GetWindowLong($h,-20);$null=[VI604Win]::SetWindowLong($h,-20,($old -bor 0x20 -bor 0x08000000 -bor 0x80))})
 $script:hidden=$false;$script:held=$false;$script:modeHeld=$false;$script:mode=$guidePref.mode;$script:lastPoll=[datetime]::MinValue;$script:failures=0
 function KeyDown([int]$k){return (([VI604Win]::GetAsyncKeyState($k) -band 0x8000) -ne 0)}
 function Read-Tail {
  $p=$LogPath
  if(!$p -or !(Test-Path -LiteralPath $p -PathType Leaf)){
   if($Engine -eq 'vodka'){$p=(Get-ChildItem -LiteralPath (Join-Path $Runtime 'logs') -Filter 'vi-vodka-*.log' -File -ErrorAction SilentlyContinue|Sort-Object LastWriteTime -Descending|Select-Object -First 1).FullName}
  }
  if(!$p -or !(Test-Path -LiteralPath $p -PathType Leaf)){return ''}
  if((Get-Item -LiteralPath $p).LastWriteTimeUtc -lt [datetimeoffset]::Parse($SessionStart).UtcDateTime.AddSeconds(-1)){return ''}
  $s=[IO.File]::Open($p,'Open','Read',([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete));try{$null=$s.Seek([math]::Max(0,$s.Length-131072),'Begin');$reader=[IO.StreamReader]::new($s);try{return $reader.ReadToEnd()}finally{$reader.Dispose()}}finally{$s.Dispose()}
 }
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(150)
 $timer.Add_Tick({try{
  if(!(Get-Process -Id $WorkerPid -ErrorAction SilentlyContinue)){$timer.Stop();$w.Close();return}
  $fg=[VI604Win]::GetForegroundWindow();[uint32]$owner=0;$null=[VI604Win]::GetWindowThreadProcessId($fg,[ref]$owner)
  $focused=$false
  if($owner){$p=Get-Process -Id $owner -ErrorAction SilentlyContinue;if($p){try{$focused=$p.Path -ieq $expected}catch{}; $p.Dispose()}}
  $pressed=((KeyDown 17) -and (KeyDown 16) -and (KeyDown 122)) -or (KeyDown 189)
  if($guidePref.vk -gt 0){$pressed=$pressed -or (KeyDown $guidePref.vk)}
  if($focused -and $pressed -and !$script:held){$script:hidden=!$script:hidden};$script:held=$pressed
  $modePressed=(KeyDown 17) -and (KeyDown 18) -and (KeyDown 77)
  if($focused -and $modePressed -and !$script:modeHeld){$script:mode=switch($script:mode){'Complet'{'Compact'};'Compact'{'Minimal'};default{'Complet'}};$script:lastPoll=[datetime]::MinValue};$script:modeHeld=$modePressed
  if(!$focused -or $script:hidden){if($w.IsVisible){$w.Hide()};return}
  if(([datetime]::UtcNow-$script:lastPoll).TotalSeconds -ge 2){
   $script:lastPoll=[datetime]::UtcNow
   $keys=Get-V604Keys $Engine $Runtime (!$SuppressMod)
   if($script:mode -eq 'Minimal'){$keys=($keys -split '[\r\n]+'|Select-Object -First 1) -join ''}
   $ui.Commands.Text=$keys
   $ui.Perf.Text=''
   if($Metrics -and $script:mode -ne 'Minimal'){
    $txt=Read-Tail;$real=[regex]::Matches($txt,'(?im)(\d+(?:\.\d+)?)\s+fps,\s*(\d+(?:\.\d+)?)\s+ms/frame[^\r\n]*?,\s*(\d+) draws/frame');$mem=[regex]::Matches($txt,"card's own in use (\d+) MB of a budget of (\d+) MB");$v=@()
    if($real.Count){$last=$real[$real.Count-1];if([int]$last.Groups[3].Value -ge 1000){$v+=('FPS reels '+$last.Groups[1].Value+' / '+$last.Groups[2].Value+' ms')}}
    if($mem.Count){$last=$mem[$mem.Count-1];$v+=('VRAM '+$last.Groups[1].Value+'/'+$last.Groups[2].Value+' Mio')}
    $ui.Perf.Text=$v -join ' | '
   }
   $ui.Hint.Text='- / '+$guidePref.label+' : masquer | Ctrl+Alt+M : mode'
   $w.Width=if($script:mode -eq 'Minimal'){285}else{350}
  }
  if(!$w.IsVisible){$w.Show()}
  $rect=New-Object VI604Win+RECT;if([VI604Win]::GetWindowRect($fg,[ref]$rect)){$src=[Windows.PresentationSource]::FromVisual($w);if($src -and $src.CompositionTarget){$pt=$src.CompositionTarget.TransformFromDevice.Transform([Windows.Point]::new(($rect.Right-14),($rect.Top+45)));$w.Left=$pt.X-$w.ActualWidth;$w.Top=$pt.Y}}
 }catch{if($script:failures -lt 5){$script:failures++;try{[IO.File]::AppendAllText($diagnostic,($_.Exception.Message+[Environment]::NewLine))}catch{}}}})
 $w.Add_Closed({$timer.Stop();[Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()});$timer.Start();[Windows.Threading.Dispatcher]::Run()
}catch{try{[IO.File]::AppendAllText($diagnostic,($_.Exception.Message+[Environment]::NewLine))}catch{};exit 1}
