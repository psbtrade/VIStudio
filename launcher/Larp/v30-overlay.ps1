param([int]$WorkerPid,[string]$SessionStart)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$expected=Join-Path $root 'bin\larp.exe'
$start=[datetimeoffset]::Parse($SessionStart,[Globalization.CultureInfo]::InvariantCulture)
$utf8=New-Object Text.UTF8Encoding($false)
$log=Join-Path $root 'logs\v30-overlay.log'
try {
 Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
 Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class V30OverlayWin {
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int n);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int n,int v);
 [StructLayout(LayoutKind.Sequential)] public struct RECT {public int Left,Top,Right,Bottom;}
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out RECT r);
}
'@
 $xaml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="320" SizeToContent="Height" WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True" Background="Transparent" Topmost="True" ShowInTaskbar="False" ShowActivated="False" Focusable="False" IsHitTestVisible="False"><Border Background="#E6191A24" BorderBrush="#B0D09ACA" BorderThickness="1" CornerRadius="12" Padding="12"><StackPanel><TextBlock Text="LARP STUDIO / LIVE" Foreground="#E9A9D6" FontSize="12" FontWeight="Bold"/><TextBlock Name="Metrics" Foreground="#FFFFFF" FontSize="17" FontFamily="Consolas" TextWrapping="Wrap"/><TextBlock Name="Note" Foreground="#C6C4D5" FontSize="11" TextWrapping="Wrap"/></StackPanel></Border></Window>
'@
 $w=[Windows.Markup.XamlReader]::Parse($xaml);$metrics=$w.FindName('Metrics');$note=$w.FindName('Note')
 $w.Add_SourceInitialized({$h=([Windows.Interop.WindowInteropHelper]::new($w)).Handle;$old=[V30OverlayWin]::GetWindowLong($h,-20);$null=[V30OverlayWin]::SetWindowLong($h,-20,($old -bor 0x20 -bor 0x08000000 -bor 0x80))})
 $script:game=$null;$script:seen=$false;$script:lastFileTime=[datetime]::MinValue;$script:display='Chargement...';$script:detail='En attente des mesures du moteur.'
 function Read-Tail([string]$Path){
   $s=[IO.File]::Open($Path,[IO.FileMode]::Open,[IO.FileAccess]::Read,([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
   try {$null=$s.Seek([math]::Max(0,$s.Length-131072),[IO.SeekOrigin]::Begin);$rd=[IO.StreamReader]::new($s,[Text.Encoding]::UTF8);try{return $rd.ReadToEnd()}finally{$rd.Dispose()}}finally{$s.Dispose()}
 }
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(1)
 $timer.Add_Tick({
  try {
   if(!(Get-Process -Id $WorkerPid -ErrorAction SilentlyContinue)){$timer.Stop();$w.Close();return}
   if(!$script:game){$script:game=Get-Process -Name larp -ErrorAction SilentlyContinue|Where-Object {try{$_.Path -ieq $expected}catch{$false}}|Select-Object -First 1}
   if(!$script:game){return};$script:seen=$true
   if($script:game.HasExited){$timer.Stop();$w.Close();return}
   $fg=[V30OverlayWin]::GetForegroundWindow();[uint32]$owner=0;$null=[V30OverlayWin]::GetWindowThreadProcessId($fg,[ref]$owner)
   if($owner -ne $script:game.Id){if($w.IsVisible){$w.Hide()};return}
   $p=Join-Path $root 'logs\play.log';$item=Get-Item -LiteralPath $p -ErrorAction SilentlyContinue
   if($item -and $item.LastWriteTimeUtc -ge $start.UtcDateTime.AddSeconds(-1) -and $item.LastWriteTimeUtc -ne $script:lastFileTime){
    $text=(Read-Tail $p) -replace '\x1b\[[0-9;]*m','';$script:lastFileTime=$item.LastWriteTimeUtc
    $real=[regex]::Matches($text,'(?im)(\d+(?:\.\d+)?)\s+fps,\s*(\d+(?:\.\d+)?)\s+ms/frame[^\r\n]*?,\s*(\d+) draws/frame')
    $shown=[regex]::Matches($text,'pictures shown\s+(\d+(?:\.\d+)?)\s+a second')
    $mem=[regex]::Matches($text,"card's own in use (\d+) MB of a budget of (\d+) MB")
    $busy=[regex]::Matches($text,'the card about (\d+)% busy')
    $a='--';$b='--';$c='--';$d='--';$e='--'
    if($real.Count){$last=$real[$real.Count-1];if([int]$last.Groups[3].Value -ge 1000){$a=$last.Groups[1].Value;$b=$last.Groups[2].Value}}
    if($shown.Count){$c=$shown[$shown.Count-1].Groups[1].Value};if($mem.Count){$m=$mem[$mem.Count-1];$d=$m.Groups[1].Value+'/'+$m.Groups[2].Value+' MiB'};if($busy.Count){$e=$busy[$busy.Count-1].Groups[1].Value+'%'}
    $script:display="FPS reels  $a`nAffiches   $c`nImage      $b ms`nVRAM       $d`nGPU estime $e"
   }
   $metrics.Text=$script:display;$age=if($script:lastFileTime -eq [datetime]::MinValue){'--'}else{[math]::Round(([datetime]::UtcNow-$script:lastFileTime).TotalSeconds,0)}
   $note.Text="Journal moteur : $age s depuis ecriture. Mesures echantillonnees, pas image par image."
   if(!$w.IsVisible){$w.Show()}
   $r=New-Object V30OverlayWin+RECT;if([V30OverlayWin]::GetWindowRect($fg,[ref]$r)){$src=[Windows.PresentationSource]::FromVisual($w);if($src -and $src.CompositionTarget){$pt=$src.CompositionTarget.TransformFromDevice.Transform([Windows.Point]::new($r.Left+22,$r.Top+42));$w.Left=$pt.X;$w.Top=$pt.Y}}
  }catch{try{[IO.File]::AppendAllText($log,($_.Exception.Message+"`r`n"),$utf8)}catch{}}
 })
 $w.Add_Closed({$timer.Stop();[Windows.Threading.Dispatcher]::CurrentDispatcher.InvokeShutdown()})
 $timer.Start();[Windows.Threading.Dispatcher]::Run()
}catch{try{[IO.File]::AppendAllText($log,($_.Exception.Message+"`r`n"),$utf8)}catch{};exit 1}
