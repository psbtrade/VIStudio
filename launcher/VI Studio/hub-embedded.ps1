$ErrorActionPreference='Stop'
$hubRoot=Join-Path $root 'VI Studio'
. (Join-Path $hubRoot 'core.ps1')
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms
$hubView=[System.Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup ([IO.File]::ReadAllText((Join-Path $hubRoot 'hub-embedded.xaml'),[Text.Encoding]::UTF8))))
$ui.EnginesPage.Content=$hubView
$uiVersion=(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
if($hubView.Tag -cne ('VIStudio-'+$uiVersion)){throw 'Interface et version incoherentes. Utilise la recuperation officielle VIStudio avant de relancer.'}
$hubUI=@{};$hubNames=@('Check','OpenLegacy','LarpCard','MiniCard','AmdCard','BogdyCard','LarpVersion','MiniVersion','AmdVersion','BogdyVersion','VodkaCard','VodkaVersion','TabConstruction','ConstructionPanel','V52OpenConstruction','V52BuildStatus','V52InstallBuilder','V52Favorites','V57Build','V57Restore','V57Thumbs','V52RefreshBuild','V52BuildAudit','V52Search','V52Catalogue','V52CopyKey','V52SpaList','V52PreviewSpa','V52PreviewHome','V52PlayFromBuild','V52ModReport','V52Audit','V52Kerosene','V52ModsConstruction','V53NvRead','V53NvApply','V53NvRestore','V53NvPanel','V53Fps','V53NvStatus','V53Place','V53Spa','V53HotImport','V53HotCopy','V53HotTubs','V53SpaCfg','V53NativeStatus','V54Check','V54Spa','V54Import','V54Remove','V54Docs','V54Status','V55Scenario','V55SaveScenario','OpenStorage','EngineName','EngineDescription','ReleaseText','TabPlay','TabVersions','TabSaves','TabMetrics','PlayPanel','VersionsPanel','SavesPanel','MetricsPanel','PlayHint','Browse','GamePath','MiniSettings','Profile','ConsoleMode','PlanText','UseMod','Scene','Play','Deps','Folder','IsolationHint','InstallHint','Install','Preview','LocalVersions','Switch','SaveHint','ImportSave','ModHint','InstallMod','ModOn','ModOff','AutoUpdate','ModPage','Metrics','RefreshMetrics','OpenLegacyMetrics','Status','Progress','LastLine','OpenLog','CancelCheck','NativeShortcuts','NativeGraphics','NativeNvidia','NativeMods','NativeVersions','RollbackHubMod','UpdateAll','MiniProfileBlock','AmdNative','LibraryPanel','WorkspacePanel','WorkspaceHeader','WorkspaceTabs','BackLibrary','TabGraphics','TabMods','GraphicsPanel','ModsPanel','SetupPanel','SetupTitle','SetupSteps','SetupAction','SetupNote','GamePanel','SceneBlock','PlaySummary','QuickGraphics','GraphicsHint','GraphicsDone','SaveState','ModTitle','WorkspaceScroll','ScanState','LocalStatus','CheckRuntime','CheckDeps','CheckGame','CheckSave','RefreshLocal','LogToggle','LogPanel','LogText','CopyLog','ActivityDetail','GameDetails','PlayBadge','ReadyChecklist','V41PlayKeys','V41HubKeys','V43Extensions','V43GuidePrefs','V43Prepare','V43PrepareSetup','V43ActivitySteps');foreach($n in $hubNames){$hubUI[$n]=$hubView.FindName($n);if(!$hubUI[$n]){throw "Controle absent : $n"}}
. (Join-Path $hubRoot 'v43-extensions-ui.ps1')
function Get-VIGpuLabel([string]$gpu){
 switch($gpu){'nvidia'{Get-VIText 'NVIDIA recommandé'}'amd'{Get-VIText 'AMD Radeon recommandé'}'both'{Get-VIText 'NVIDIA + AMD · à vérifier'}default{Get-VIText 'Compatibilité GPU à vérifier'}}
}
function Get-VIExtraGpu($entry){
 try{$v=Read-Json (Join-Path (Get-V43Root $entry.repo 'engine') 'vi-gpu.json');if($v.gpu -cin @('nvidia','amd','both','unknown')){return [string]$v.gpu}}catch{}
 return 'unknown'
}
function Update-VIExtraEngines{
 $panel=$hubView.FindName('VIExtraEngines');if(!$panel){return};$panel.Children.Clear()
 foreach($entry in @(Get-V43Entries|Where-Object {$_.kind -eq 'engine'})){
  $line=New-Object Windows.Controls.TextBlock;$line.Text=$entry.repo+'  ·  '+(Get-VIGpuLabel (Get-VIExtraGpu $entry));$line.TextWrapping='Wrap';$line.Margin=[Windows.Thickness]::new(0,4,0,4);[void]$panel.Children.Add($line)
 }
}

function Show-V43Extensions([ValidateSet('engine','mod','library')][string]$InitialKind='library',[switch]$TestOnly) {
 if(!$TestOnly -and ($script:hubBusy -or $script:job)){return}
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VI Studio · Extensions GitHub" Width="1040" Height="780" MinWidth="850" MinHeight="650" WindowStartupLocation="CenterOwner" Background="#21182E" Foreground="#F3F4FC" FontFamily="Segoe UI" FontSize="14">
 <Window.Resources>
 <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF0FA"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
 <Style TargetType="Button"><Setter Property="Foreground" Value="#E9EAF8"/><Setter Property="Background" Value="#49375C"/><Setter Property="BorderBrush" Value="#866791"/><Setter Property="Padding" Value="14,10"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border Name="B" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="10" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#CFB5FF"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
 <Style TargetType="TextBox"><Setter Property="Background" Value="#141C2D"/><Setter Property="Foreground" Value="#EDF0FA"/><Setter Property="BorderBrush" Value="#866791"/><Setter Property="Padding" Value="9"/><Setter Property="CaretBrush" Value="White"/></Style>
 <Style TargetType="ComboBox"><Setter Property="Margin" Value="0,5,0,9"/><Setter Property="Padding" Value="7"/></Style>
 </Window.Resources>
 <Grid Margin="24"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
 <Border Background="#493052" CornerRadius="18" Padding="20" Margin="0,0,0,14"><StackPanel><TextBlock Text="VI STUDIO  /  EXTENSION LAB" FontSize="11" FontWeight="Bold" Foreground="#CFB5FF"/><TextBlock Text="Découvrir un moteur ou un mod" FontSize="28" FontWeight="Bold" Margin="0,5"/><TextBlock Text="Un lien GitHub, trois étapes. Aucun exécutable lancé pendant la recherche." Foreground="#BCC8E1"/></StackPanel></Border>
 <Grid Grid.Row="1"><Grid.ColumnDefinitions><ColumnDefinition Width="260"/><ColumnDefinition Width="16"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
 <Border Background="#30213D" CornerRadius="14" Padding="15"><DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="Mes extensions" Foreground="#FFC0DA" FontWeight="Bold"/><Button Name="NewEntry" Content="Ajouter un autre dépôt" Margin="0,12,0,10"/><TextBlock Text="Sélectionne une installation pour gérer ses versions et ses fichiers." FontSize="12" Foreground="#B8C6DF" Margin="0,0,0,8"/></StackPanel><ListBox Name="Library" Background="#21182E" Foreground="White" BorderThickness="0" DisplayMemberPath="display"/></DockPanel></Border>
 <ScrollViewer Grid.Column="2" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel>
 <Border Background="#30213D" CornerRadius="14" Padding="16" Margin="0,0,0,10"><StackPanel><TextBlock Text="01 / CHOISIR LA SOURCE" Foreground="#FFC0DA" FontWeight="Bold"/><TextBlock Text="Lien du dépôt GitHub" Margin="0,8,0,0"/><TextBox Name="RepoUrl" Margin="0,9,0,4" ToolTip="https://github.com/proprietaire/depot"/><ComboBox Name="Kind" SelectedIndex="0"><ComboBoxItem Content="Moteur"/><ComboBoxItem Content="Mod"/></ComboBox><WrapPanel><Button Name="Paste" Content="Coller le lien"/><Button Name="Discover" Content="Rechercher la dernière stable"/><Button Name="OpenRepo" Content="Ouvrir GitHub"/></WrapPanel><TextBlock Text="02 / CHOISIR LA RELEASE" FontWeight="Bold" Foreground="#FFC0DA" Margin="0,8,0,3"/><ComboBox Name="Assets" DisplayMemberPath="display"/><Button Name="Install" Content="Télécharger et installer" Background="#9A3973" BorderBrush="#FFC0DA" HorizontalAlignment="Left" IsEnabled="False"/><TextBlock Text="ZIP / EXE / DLL / ASI vérifiés par SHA-256 publié. Pas de scripts arbitraires ni de compilation automatique." FontSize="12" Foreground="#B8C6DF"/></StackPanel></Border>
 <Border Background="#30213D" CornerRadius="14" Padding="16" Margin="0,0,0,10"><StackPanel><TextBlock Text="03 / CONFIGURER ET JOUER" Foreground="#FFC0DA" FontWeight="Bold"/><TextBlock Name="State" Text="Aucune extension sélectionnée" FontSize="20" FontWeight="Bold" Foreground="#FF9A9A" Margin="0,8"/><TextBlock Name="Details" Foreground="#BBC7DD"/><ComboBox Name="Files"/><StackPanel Name="EnginePanel" Visibility="Collapsed"><TextBlock Text="Compatibilité déclarée (non vérifiée)"/><ComboBox Name="Gpu" SelectedIndex="0"><ComboBoxItem Content="Compatibilité GPU à vérifier"/><ComboBoxItem Content="NVIDIA"/><ComboBoxItem Content="AMD"/><ComboBoxItem Content="NVIDIA + AMD"/></ComboBox><Button Name="SaveGpu" Content="Enregistrer la compatibilité GPU" HorizontalAlignment="Left"/><TextBlock Text="Mode de lancement"/><ComboBox Name="Adapter" SelectedIndex="0"><ComboBoxItem Content="Exécutable autonome (paramètres natifs)"/><ComboBoxItem Content="Compatible MiniXS (à confirmer)"/></ComboBox><TextBlock Text="Réglages natifs non documentés : utilise le panneau du moteur. Aucun paramètre n’est inventé." Foreground="#D8C8E8" Margin="0,2,0,8"/><Button Name="Apply" Content="Enregistrer ce mode" HorizontalAlignment="Left"/><StackPanel Name="MiniOptions" Visibility="Collapsed"><TextBlock Text="Profil graphique MiniXS"/><ComboBox Name="Profile" SelectedIndex="2"><ComboBoxItem Content="Cinema"/><ComboBoxItem Content="Ultra HD"/><ComboBoxItem Content="Smart Quality"/><ComboBoxItem Content="Equilibre"/><ComboBoxItem Content="Action"/></ComboBox><ComboBox Name="Console" SelectedIndex="0"><ComboBoxItem Content="Series S"/><ComboBoxItem Content="Series X"/></ComboBox><WrapPanel><Button Name="Deps" Content="Préparer Agility + DLSS"/><Button Name="SaveCopy" Content="Copier ma progression"/></WrapPanel></StackPanel><Button Name="Play" Content="JOUER" Background="#9A3973" BorderBrush="#FFC0DA" FontSize="17"/></StackPanel><StackPanel Name="ModPanel" Visibility="Collapsed"><TextBlock Text="Moteur cible (chargeur DLL / ASI)"/><ComboBox Name="Target" SelectedIndex="0"><ComboBoxItem Content="LarpCity NVIDIA"/><ComboBoxItem Content="MiniXS"/><ComboBoxItem Content="LARP AMD"/></ComboBox><WrapPanel><Button Name="ModOn" Content="Installer / actualiser ce fichier"/><Button Name="ModOff" Content="Désactiver ce fichier"/></WrapPanel><TextBlock Text="Modules simples uniquement. Les archives nécessitant plusieurs DLL, données ou un installateur spécifique doivent être configurées manuellement." Foreground="#E5C69C" FontSize="12"/></StackPanel><WrapPanel Margin="0,10,0,0"><Button Name="Rollback" Content="Version précédente"/><Button Name="Folder" Content="Dossier isolé"/></WrapPanel></StackPanel></Border>
 </StackPanel></ScrollViewer></Grid>
 <Border Grid.Row="2" Background="#30213D" CornerRadius="14" Padding="12" Margin="0,12,0,0"><StackPanel><TextBlock Name="Activity" Text="Prêt pour une recherche" FontWeight="SemiBold"/><ProgressBar Name="Progress" Height="6" Margin="0,8" Visibility="Collapsed" Foreground="#9FC7FC"/><Expander Header="Journal détaillé" Foreground="#C8D2E7"><TextBox Name="Log" IsReadOnly="True" Height="105" AcceptsReturn="True" VerticalScrollBarVisibility="Auto" TextWrapping="Wrap"/></Expander></StackPanel></Border>
 </Grid></Window>

'@))
 if(!$TestOnly){$dialog.Owner=$win}
 $c=@{};foreach($n in 'NewEntry','Library','RepoUrl','Kind','Paste','Discover','OpenRepo','Assets','Install','State','Details','Files','EnginePanel','Gpu','SaveGpu','Adapter','Apply','MiniOptions','Profile','Console','Deps','SaveCopy','Play','ModPanel','Target','ModOn','ModOff','Rollback','Folder','Activity','Progress','Log'){$c[$n]=$dialog.FindName($n);if(!$c[$n]){throw "Controle extension absent : $n"}}
 if($InitialKind -eq 'mod'){$c.Kind.SelectedIndex=1}else{$c.Kind.SelectedIndex=0}
 if($TestOnly){return $dialog}
 $c.Paste.Add_Click({try{if([Windows.Clipboard]::ContainsText()){$url=[Windows.Clipboard]::GetText().Trim();$repo=Get-V43Repo $url;$c.RepoUrl.Text='https://github.com/'+$repo}}catch{$c.Activity.Text=$_.Exception.Message}})
 $model=@{entry=$null;process=$null;request='';log='';action='';repo='';kind='';loading=$false}
 function ext-kind {if($c.Kind.SelectedIndex -eq 1){'mod'}else{'engine'}}
 function ext-brush([string]$hex){[Windows.Media.BrushConverter]::new().ConvertFromString($hex)}
 function ext-confirm([string]$msg){[Windows.MessageBox]::Show($dialog,$msg,'VI Studio','YesNo','Question') -eq 'Yes'}
 function ext-error([string]$msg){$c.Activity.Text=$msg;$c.Activity.Foreground=ext-brush '#FF9A9A'}
 function ext-refresh {
  $model.loading=$true;try{$c.Library.Items.Clear();foreach($e in @(Get-V43Entries)){[void]$c.Library.Items.Add([pscustomobject]@{display=($e.repo+'  /  '+$e.tag);entry=$e})};if($model.entry){foreach($i in $c.Library.Items){if($i.entry.repo -ieq $model.entry.repo -and $i.entry.kind -eq $model.entry.kind){$c.Library.SelectedItem=$i;break}}}}finally{$model.loading=$false}
 }
 function ext-show($entry){
  $model.entry=$entry;$c.Files.Items.Clear();$c.Gpu.SelectedIndex=0;if($entry -and $entry.kind -eq 'engine'){$c.Gpu.SelectedIndex=[Array]::IndexOf(@('unknown','nvidia','amd','both'),(Get-VIExtraGpu $entry))};$c.EnginePanel.Visibility='Collapsed';$c.ModPanel.Visibility='Collapsed';$c.Rollback.IsEnabled=$false;$c.Folder.IsEnabled=$false;$c.MiniOptions.Visibility='Collapsed';$c.State.Foreground=ext-brush '#FF9A9A';$c.State.Text=Get-VIText 'Non installé';$c.Details.Text='Recherche une release, puis sélectionne le binaire.';if(!$entry){return}
  $c.State.Text='Paquet installé · '+$entry.tag;$c.State.Foreground=ext-brush '#E5C69C';$c.Details.Text=$entry.repo+'  |  '+$entry.asset;try{$scan=@(Read-Json (Join-Path $Hub 'extensions-releases.json'))|Where-Object {$_.repo -ieq $entry.repo -and $_.kind -eq $entry.kind}|Select-Object -First 1;if($scan -and $scan.latest -and $scan.latest -ne $entry.tag){$c.Details.Text+=' | Nouvelle release : '+$scan.latest}}catch{};$c.Rollback.IsEnabled=[bool]$entry.previous;$c.Folder.IsEnabled=$true
  foreach($f in @(Get-V43Files $entry)){[void]$c.Files.Items.Add($f)};if($entry.entrypoint -and $c.Files.Items.Contains($entry.entrypoint)){$c.Files.SelectedItem=$entry.entrypoint}elseif($c.Files.Items.Count -eq 1){$c.Files.SelectedIndex=0}
  if($entry.kind -eq 'mod'){$c.ModPanel.Visibility='Visible';$c.State.Text=Get-VIText 'Mod téléchargé · activation à choisir';return}
  $c.EnginePanel.Visibility='Visible';$c.Adapter.SelectedIndex=if($entry.adapter -eq 'mini') {1}else{0};$c.Play.IsEnabled=[bool]$entry.entrypoint
  if($entry.adapter -eq 'mini-candidate'){$c.Details.Text+=' | Structure MiniXS détectée : confirmer le mode compatible.';$c.Play.IsEnabled=$false}
  if($entry.adapter -eq 'mini'){$c.MiniOptions.Visibility='Visible';$selectedProfile=if($entry.profile){[string]$entry.profile}else{'Smart Quality'};$c.Console.SelectedIndex=if($entry.console -eq 'Series X'){1}else{0};$c.Profile.Items.Clear();foreach($p in @(Get-V43Profiles $entry)){$item=New-Object Windows.Controls.ComboBoxItem;$item.Content=$p.name;[void]$c.Profile.Items.Add($item);if($p.name -eq $selectedProfile){$c.Profile.SelectedItem=$item}};if($c.Profile.SelectedIndex -lt 0){$c.Profile.SelectedIndex=0};$r=Split-Path -Parent (Get-V43File $entry $entry.entrypoint);$dep=Test-MiniDeps $r;$gameOk=[bool]$hubUI.GamePath.Text -and (Test-Path -LiteralPath $hubUI.GamePath.Text -PathType Leaf);$c.Play.IsEnabled=$dep -and $gameOk;$c.State.Text=if($c.Play.IsEnabled){'Prêt à jouer · '+$entry.tag}elseif(!$dep){'Composants à installer'}else{'Jeu à sélectionner dans la bibliothèque'};$c.State.Foreground=ext-brush $(if($c.Play.IsEnabled){'#91E2B1'}else{'#FF9A9A'})}elseif($entry.adapter -eq 'generic' -and $entry.entrypoint){$c.State.Text=Get-VIText 'Exécutable configuré · compatibilité non vérifiée'}
 }
 function ext-start([string]$action,$extra){
  if($model.process){return};$repo=Get-V43Repo $c.RepoUrl.Text;$kind=ext-kind;if($action -notin 'discover','install' -and (!$model.entry -or $model.entry.repo -ine $repo -or $model.entry.kind -ne $kind)){throw 'Selectionner cette extension dans la bibliotheque.'};$model.repo=$repo;$model.kind=$kind;$model.action=$action;$dir=Join-Path $Hub 'extension-operations';Ensure-Dir $dir;$stamp=[guid]::NewGuid().ToString('N');$model.request=Join-Path $dir ($stamp+'.json');$model.log=Join-Path $dir ($stamp+'.log');$q=@{action=$action;url=('https://github.com/'+$repo);kind=$kind};foreach($k in $extra.Keys){$q[$k]=$extra[$k]};Write-Json $model.request $q
  $arg='-NoLogo -NoProfile -ExecutionPolicy Bypass -File "'+(Join-Path $script:V43ExtensionUiRoot 'v43-worker.ps1')+'" -Request "'+$model.request+'"';$model.process=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -WindowStyle Hidden -RedirectStandardOutput $model.log -RedirectStandardError ($model.log+'.err') -PassThru;$c.Activity.Foreground=ext-brush '#B7C7FA';$c.Activity.Text='Opération en cours…';$c.Log.Text='';$c.Progress.Visibility='Visible';$c.Progress.IsIndeterminate=$true
  foreach($n in 'NewEntry','Library','RepoUrl','Kind','Paste','Discover','Install','OpenRepo','Files','Adapter','Apply','Deps','SaveCopy','Play','ModOn','ModOff','Rollback','Folder','Profile','Console','Target','Assets'){$c[$n].IsEnabled=$false}
 }
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(500);$timer.Add_Tick({if(!$model.process){return};try{if(Test-Path -LiteralPath $model.log){$raw=@(Get-Content -LiteralPath $model.log -Tail 100 -ErrorAction SilentlyContinue);$c.Log.Text=(@($raw|Where-Object {$_ -notmatch '^(PROGRESS|RESULT)='}) -join "`r`n");$c.Log.ScrollToEnd();$p=$raw|Where-Object {$_ -match '^PROGRESS=\d+$'}|Select-Object -Last 1;if($p -match '^PROGRESS=(\d+)$'){$c.Progress.IsIndeterminate=$false;$c.Progress.Value=[int]$Matches[1]}};if(!$model.process.HasExited){return};$model.process.WaitForExit();$code=$model.process.ExitCode;$model.process.Dispose();$model.process=$null;$c.Progress.Visibility='Collapsed';foreach($n in 'NewEntry','Library','RepoUrl','Kind','Paste','Discover','OpenRepo','Files','Adapter','Apply','Deps','SaveCopy','Play','ModOn','ModOff','Rollback','Folder','Profile','Console','Target','Assets'){$c[$n].IsEnabled=$true};$c.Install.IsEnabled=$false
 if($model.action -eq 'discover' -and $code -eq 0){$c.Assets.Items.Clear();foreach($a in @(Read-Json ($model.request+'.assets.json'))){if($a){[void]$c.Assets.Items.Add($a)}};if($c.Assets.Items.Count -eq 1){$c.Assets.SelectedIndex=0};$c.Install.IsEnabled=$c.Assets.SelectedIndex -ge 0}else{try{$entry=Get-V43Current $model.repo $model.kind;ext-show $entry;ext-refresh}catch{ext-show $null}}
 $c.Activity.Text=if($code -eq 0){'Opération terminée · état actualisé'}else{'Échec · consulter le journal (fichiers existants conservés)'};$c.Activity.Foreground=ext-brush $(if($code -eq 0){'#91E2B1'}else{'#FF9A9A'})}catch{ext-error $_.Exception.Message}})
 $c.NewEntry.Add_Click({$c.Library.UnselectAll();$c.RepoUrl.Clear();$c.Assets.Items.Clear();$c.Install.IsEnabled=$false;ext-show $null;$c.RepoUrl.Focus()|Out-Null})
 $c.Library.Add_SelectionChanged({if($model.loading -or !$c.Library.SelectedItem){return};try{$e=$c.Library.SelectedItem.entry;$c.RepoUrl.Text='https://github.com/'+$e.repo;$c.Kind.SelectedIndex=if($e.kind -eq 'mod'){1}else{0};$c.Assets.Items.Clear();$c.Install.IsEnabled=$false;ext-show $e}catch{ext-error $_.Exception.Message}})
 $c.RepoUrl.Add_TextChanged({$c.Assets.Items.Clear();$c.Install.IsEnabled=$false});$c.Kind.Add_SelectionChanged({$c.Assets.Items.Clear();$c.Install.IsEnabled=$false})
 $c.Assets.Add_SelectionChanged({$c.Install.IsEnabled=$null -ne $c.Assets.SelectedItem -and !$model.process})
 $c.Discover.Add_Click({try{ext-start 'discover' @{}}catch{ext-error $_.Exception.Message}})
 $c.OpenRepo.Add_Click({try{Start-Process ('https://github.com/'+(Get-V43Repo $c.RepoUrl.Text))|Out-Null}catch{ext-error $_.Exception.Message}})
 $c.Install.Add_Click({try{$a=$c.Assets.SelectedItem;if(!$a){return};if(ext-confirm ('Installer '+$a.name+' depuis '+$c.RepoUrl.Text+' ? La verification SHA-256 ne garantit pas la fiabilite du code.')){ext-start 'install' @{asset=$a.name;tag=$a.tag;hash=$a.hash}}}catch{ext-error $_.Exception.Message}})
 $c.SaveGpu.Add_Click({try{if($model.process -or !$model.entry -or $model.entry.kind -ne 'engine'){return};$index=$c.Gpu.SelectedIndex;if($index -lt 0 -or $index -gt 3){return};Write-Json (Join-Path (Get-V43Root $model.entry.repo 'engine') 'vi-gpu.json') @{gpu=@('unknown','nvidia','amd','both')[$index]};ext-refresh;Update-VIExtraEngines}catch{ext-error $_.Exception.Message}})
 $c.Apply.Add_Click({try{if(!$model.entry){return};$adapter=if($c.Adapter.SelectedIndex -eq 1){'mini'}else{'generic'};if($adapter -eq 'mini' -and !(ext-confirm 'Confirmer que le depot documente les commandes MiniXS play, get-d3d12 et get-dlss ?')){return};Set-V43Entry $model.entry ([string]$c.Files.SelectedItem) $adapter;ext-show (Get-V43Current $model.entry.repo $model.entry.kind);$c.Activity.Text=Get-VIText 'Mode enregistré'}catch{ext-error $_.Exception.Message}})
 $c.Deps.Add_Click({try{if(ext-confirm 'Exécuter les commandes de dépendances du moteur sélectionné ? Ne continuer que pour un dépôt de confiance.'){ext-start 'deps' @{}}}catch{ext-error $_.Exception.Message}})
 $c.SaveCopy.Add_Click({try{if(ext-confirm 'Copier saves et storage depuis LarpCity ? Aucun écrasement.'){ext-start 'save' @{}}}catch{ext-error $_.Exception.Message}})
 $c.Play.Add_Click({try{if(!$model.entry){return};if(ext-confirm 'Lancer ce binaire tiers ? Les moteurs inconnus peuvent ignorer les chemins isolés et leurs réglages doivent être gérés dans leur panneau natif.'){$model.entry|Add-Member -NotePropertyName profile -NotePropertyValue ([string]$c.Profile.SelectedItem.Content) -Force;$model.entry|Add-Member -NotePropertyName console -NotePropertyValue ([string]$c.Console.SelectedItem.Content) -Force;Write-Json (Join-Path (Get-V43Root $model.entry.repo $model.entry.kind) 'current.json') $model.entry;ext-start 'play' @{game=$hubUI.GamePath.Text;profile=[string]$c.Profile.SelectedItem.Content;console=[string]$c.Console.SelectedItem.Content}}}catch{ext-error $_.Exception.Message}})
 $c.ModOn.Add_Click({try{if(ext-confirm 'Activer ce module natif dans le moteur choisi ? Les DLL tierces exécutent du code en jeu. Vérifier la compatibilité dans la documentation du dépôt.'){ext-start 'mod-on' @{target=@('larp','minixs','amd')[$c.Target.SelectedIndex];relative=[string]$c.Files.SelectedItem}}}catch{ext-error $_.Exception.Message}})
 $c.ModOff.Add_Click({try{ext-start 'mod-off' @{target=@('larp','minixs','amd')[$c.Target.SelectedIndex];relative=[string]$c.Files.SelectedItem}}catch{ext-error $_.Exception.Message}})
 $c.Rollback.Add_Click({try{if($model.entry -and (ext-confirm 'Réactiver le paquet précédent ? Les fichiers de la version actuelle restent en place. Pour un mod, activer ensuite le fichier voulu.')){Restore-V43Package $model.entry;ext-show (Get-V43Current $model.entry.repo $model.entry.kind);ext-refresh}}catch{ext-error $_.Exception.Message}})
 $c.Folder.Add_Click({try{if($model.entry){Start-Process (Get-V43Package $model.entry)|Out-Null}}catch{ext-error $_.Exception.Message}})
 $dialog.Add_Closing({param($sender,$eventArgs)if($model.process -and !$model.process.HasExited){$eventArgs.Cancel=$true;ext-error 'Opération en cours : termine la session ou le téléchargement avant de fermer.'}})
 $dialog.Add_Loaded({$dialog.Opacity=0;$animation=[Windows.Media.Animation.DoubleAnimation]::new(0.0,1.0,[Windows.Duration]::new([TimeSpan]::FromMilliseconds(240)));$dialog.BeginAnimation([Windows.UIElement]::OpacityProperty,$animation)})
 try{ext-refresh;ext-show $null;$timer.Start();[void]$dialog.ShowDialog()}finally{$timer.Stop();if($model.process){$model.process.Dispose()}}
}


function Show-VIEngineSettings([switch]$TestOnly){
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Réglages par moteur" Width="650" Height="690" WindowStartupLocation="CenterScreen" Background="#21182E" Foreground="#F6F2FA" FontFamily="Segoe UI"><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel Margin="24"><TextBlock Text="Réglages par moteur" FontSize="27" FontWeight="Bold"/><TextBlock Text="Choisis un moteur pour accéder à ses réglages disponibles." TextWrapping="Wrap" Margin="0,6,0,14"/><TextBlock Text="LarpCity · NVIDIA" FontSize="19" Foreground="#FFC0DA"/><TextBlock Text="Profils, DLSS, génération d’images et optimisation NVIDIA." TextWrapping="Wrap"/><Button x:Name="Larp" Tag="larp" Content="Ouvrir les réglages" Margin="0,7,0,13" Padding="10"/><TextBlock Text="MiniXS" FontSize="19" Foreground="#FFC0DA"/><TextBlock Text="Profils graphiques, mode console et dépendances." TextWrapping="Wrap"/><Button x:Name="Mini" Tag="minixs" Content="Ouvrir les réglages" Margin="0,7,0,13" Padding="10"/><TextBlock Text="Vodka" FontSize="19" Foreground="#FFC0DA"/><TextBlock Text="Mode console et réglages natifs F10 en jeu." TextWrapping="Wrap"/><Button x:Name="Vodka" Tag="vodka" Content="Ouvrir les réglages" Margin="0,7,0,13" Padding="10"/><TextBlock Text="LARP AMD" FontSize="19" Foreground="#FFC0DA"/><TextBlock Text="Mode console et panneau natif AMD." TextWrapping="Wrap"/><Button x:Name="Amd" Tag="amd" Content="Ouvrir les réglages" Margin="0,7,0,13" Padding="10"/><TextBlock Text="Bogdy · Radeon" FontSize="19" Foreground="#FFC0DA"/><TextBlock Text="Configuration native : compatibilité Radeon à vérifier." TextWrapping="Wrap"/><Button x:Name="Bogdy" Tag="bogdy" Content="Installer ou configurer" Margin="0,7,0,13" Padding="10"/><TextBlock Text="Extensions : profils MiniXS documentés ou paramètres natifs du moteur." TextWrapping="Wrap"/><Button x:Name="Extensions" Content="Mes extensions" Padding="10" Margin="0,7,0,10"/></StackPanel></ScrollViewer></Window>
'@))
 if($TestOnly){return $d}
 if($SelfTest){$d.Close();return}
 $d.Owner=$win;$d.WindowStartupLocation='CenterOwner'
 foreach($n in 'Larp','Mini','Vodka','Amd','Bogdy'){$d.FindName($n).Add_Click({param($sender,$eventArgs)$d.Tag=[string]$sender.Tag;$d.DialogResult=$true})}
 $d.FindName('Extensions').Add_Click({$d.Tag='extensions';$d.DialogResult=$true})
 if($d.ShowDialog() -ne $true){return}
 $id=[string]$d.Tag
 if($id -eq 'extensions'){Show-V43Extensions 'library';return}
 Enter-Engine $id
 if($id -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)){Open-Legacy 'Profiles'}
 elseif($id -ne 'bogdy' -and $hubUI.TabGraphics.IsEnabled -and $hubUI.TabGraphics.Visibility -eq 'Visible'){Select-Tab 'Graphics'}
}

Ensure-Dir $Hub
$hubStateFile=Join-Path $Hub 'studio.json';$hubPrefs=Read-Json $hubStateFile
$script:hubId='vodka';if($hubPrefs -and $hubPrefs.engine -in 'larp','minixs','amd','bogdy','vodka'){$script:hubId=[string]$hubPrefs.engine};$script:hubTab='Play';$script:hubWorkspace=$false;$script:hubNext='';$script:hubEnginePrefs=@{};$script:hubLoading=$false;$script:hubWorker=$null;$script:hubLog='';$script:hubErrlog='';$script:hubRequest='';$script:hubActivity='';$script:hubBusy=$false;$script:hubStarted=$null;$script:hubAction='';$script:hubRefreshAt=[datetime]::MinValue;$script:hubLastOutcome='';$script:hubRefreshError=''
$hubLegacy=Join-Path $Base 'LARP Studio.exe';$hubLegacyState=Join-Path $Base 'Larp\RTX-v35-engine.json';$hubGameDir=Join-Path $Base 'Larp\game-dir.txt'
if($hubPrefs -and $hubPrefs.game){$hubUI.GamePath.Text=[string]$hubPrefs.game}elseif(Test-Path -LiteralPath $hubGameDir){$path=(Get-Content -LiteralPath $hubGameDir -Raw).Trim();if(Test-Path -LiteralPath $path -PathType Container){$f=Join-Path $path 'game_scarlett_master.exe';if(Test-Path -LiteralPath $f){$hubUI.GamePath.Text=$f}}elseif(Test-Path -LiteralPath $path -PathType Leaf){$hubUI.GamePath.Text=$path}}
if($hubPrefs -and $hubPrefs.profile){foreach($i in $hubUI.Profile.Items){if($i.Content -eq $hubPrefs.profile){$hubUI.Profile.SelectedItem=$i}}};if($hubPrefs -and $hubPrefs.console -eq 'Series X'){$hubUI.ConsoleMode.SelectedIndex=1};if($hubPrefs -and $hubPrefs.scene){$hubUI.Scene.Text=$hubPrefs.scene};if($hubPrefs){$hubUI.UseMod.IsChecked=[bool]$hubPrefs.mod;$hubUI.AutoUpdate.IsChecked=[bool]$hubPrefs.auto}
function Resolve-HubGame {
 $current=$hubUI.GamePath.Text;if($current -and (Test-Path -LiteralPath $current -PathType Leaf)){return}
 $choices=@();if($ui.GamePath.Text){$choices+=Join-Path $ui.GamePath.Text 'game_scarlett_master.exe'}
 if(Test-Path -LiteralPath $hubGameDir){$path=(Get-Content -LiteralPath $hubGameDir -Raw -Encoding UTF8).Trim();if($path){if(Test-Path -LiteralPath $path -PathType Container){$choices+=Join-Path $path 'game_scarlett_master.exe'}else{$choices+=$path}}}
 foreach($path in $choices){if(Test-Path -LiteralPath $path -PathType Leaf){$hubUI.GamePath.Text=$path;return}}
}
function Save-EnginePrefs {
 if($script:hubLoading -or $script:hubId -notin 'minixs','amd','vodka'){return}
 $script:hubEnginePrefs[$script:hubId]=[ordered]@{profile=[string]$hubUI.Profile.SelectedItem.Content;console=[string]$hubUI.ConsoleMode.SelectedItem.Content;scene=$hubUI.Scene.Text;mod=[bool]$hubUI.UseMod.IsChecked}
}
if($hubPrefs -and $hubPrefs.engines){foreach($n in 'minixs','amd','vodka'){if($hubPrefs.engines.$n){$script:hubEnginePrefs[$n]=$hubPrefs.engines.$n}}}elseif($hubPrefs){$script:hubEnginePrefs['minixs']=[ordered]@{profile=[string]$hubPrefs.profile;console=[string]$hubPrefs.console;scene=[string]$hubPrefs.scene;mod=[bool]$hubPrefs.mod}}
function Save-Prefs {if($SelfTest){return};Save-EnginePrefs;Write-Json $hubStateFile ([ordered]@{engine=$script:hubId;game=$hubUI.GamePath.Text;engines=$script:hubEnginePrefs;auto=[bool]$hubUI.AutoUpdate.IsChecked})}
function Load-EnginePrefs {
 $script:hubLoading=$true
 try{$v=$script:hubEnginePrefs[$script:hubId];$hubUI.Profile.SelectedIndex=2;$hubUI.ConsoleMode.SelectedIndex=0;$hubUI.Scene.Text=(Get-VIText 'Ville - parcours A');$hubUI.UseMod.IsChecked=($script:hubId -eq 'vodka');if($v){foreach($i in $hubUI.Profile.Items){if($i.Content -eq $v.profile){$hubUI.Profile.SelectedItem=$i}};if($v.console -eq 'Series X'){$hubUI.ConsoleMode.SelectedIndex=1};if($v.scene){$hubUI.Scene.Text=[string]$v.scene};$hubUI.UseMod.IsChecked=[bool]$v.mod}}finally{$script:hubLoading=$false}
}
function Show-Error([string]$Text){$hubUI.Status.Text=(Get-VIText 'Operation impossible');$hubUI.LastLine.Text=$Text;[void][System.Windows.MessageBox]::Show($win,$Text,'VI Studio','OK','Warning')}
function Confirm([string]$Text){return ([System.Windows.MessageBox]::Show($win,$Text,'VI Studio','YesNo','Question') -eq 'Yes')}
function Open-Location([string]$Path){if(!(Test-Path -LiteralPath $Path)){throw "Introuvable : $Path"};Start-Process -FilePath $Path|Out-Null}
function Open-Legacy([string]$Page='Home') {if($script:hubBusy -or $script:job){return};Select-Page $Page}
function Update-Plan {if($script:hubId -eq 'minixs'){$p=Get-MiniPlan ([string]$hubUI.Profile.SelectedItem.Content) ([string]$hubUI.ConsoleMode.SelectedItem.Content);if($hubUI.Profile.SelectedItem.Content -eq 'Auto Intelligence'){$hubUI.PlanText.Text='Auto-Tuning : choix au lancement selon 2 essais par candidat, 120 s et 12 mesures valides. Parcours identique requis.';return};$hubUI.PlanText.Text="$($p.res) | DLSS $($p.dlss) | FG $($p.fg) | NGX | 60 fps cible";if($p.console -eq 'Series X'){$hubUI.PlanText.Text+=' | streaming 3000 Mio (recommandation MiniXS 12 Go)'}}else{$hubUI.PlanText.Text=''}}
function Update-Metrics {$lines=New-Object 'System.Collections.Generic.List[string]';foreach($id in @($script:hubId | Where-Object {$_ -in 'minixs','amd','bogdy','vodka'})){$path=Join-Path (Engine-Home $id) 'sessions.jsonl';if(Test-Path -LiteralPath $path){foreach($line in Get-Content -LiteralPath $path -Tail 30){try{$r=$line|ConvertFrom-Json;$fps=if($null -ne $r.median_engine_fps){'{0:N1}' -f $r.median_engine_fps}else{'N/D'};$lines.Add("$($r.date.Substring(0,10)) | $($r.engine) $($r.version) | $($r.console) $($r.profile) | $fps FPS | $($r.scene) | code $($r.exit)")}catch{}}}};$legacyBench=Join-Path $Base 'Larp\logs\v29-benchmarks.jsonl';if($script:hubId -eq 'larp' -and (Test-Path -LiteralPath $legacyBench)){foreach($line in Get-Content -LiteralPath $legacyBench -Tail 30){try{$r=$line|ConvertFrom-Json;if($r.success -and $r.real_samples -ge 5){$lines.Add("$($r.timestamp.Substring(0,10)) | LarpCity | $($r.profile) | $($r.median_real_fps) FPS | $($r.scene) | $($r.resolution)")}}catch{}}};if(!$lines.Count){$lines.Add('Aucune session mesurée. Lance un parcours, puis quitte normalement.')};$hubUI.Metrics.Text=$lines -join "`r`n"}
function Update-UI {
 Resolve-HubGame
 $releases=@();try{$releases=@(Read-Json (Join-Path $Hub 'releases.json'))}catch{Write-Startup ('Versions : '+$_.Exception.Message)}
 $script:hubHealth=@{}
 foreach($pair in @(@('larp','LarpVersion'),@('minixs','MiniVersion'),@('amd','AmdVersion'),@('bogdy','BogdyVersion'),@('vodka','VodkaVersion'))){
  $health=Get-EngineReadiness $pair[0] $hubUI.GamePath.Text;$script:hubHealth[$pair[0]]=$health
  $rr=$releases|Where-Object {$_.id -eq $pair[0]}|Select-Object -First 1
  $label=if($health.installed){if(!$health.supported){'Installé · Radeon requise'}elseif(!$health.deps){'Installé · composants manquants'}elseif(!$health.game){'Installé · jeu à sélectionner'}else{'Prêt à jouer'}}elseif($health.recovery.Count){'Installation locale à réactiver'}elseif($health.error){'État local à vérifier'}else{'À installer'}
  $hubUI[$pair[1]].Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($health.ready){'#91E2B1'}else{'#FF9A9A'}));$hubUI[$pair[1]].Text=$label+$(if($health.version){' · '+$health.version});if($health.installed -and $rr -and (Version-Rank $health.version) -and (Version-Rank $rr.stable) -gt (Version-Rank $health.version)){$hubUI[$pair[1]].Text+=' · MAJ disponible'}
 }
 $hubUI.EngineName.Text=$Catalog[$script:hubId].label;$health=$script:hubHealth[$script:hubId];$installed=$health.installed;$st=$null;if($installed -and $script:hubId -ne 'larp'){$st=Engine-State $script:hubId}
 $r=$releases|Where-Object {$_.id -eq $script:hubId}|Select-Object -First 1;$hubUI.ReleaseText.Text=if($r){'Stable : '+$r.stable+$(if($r.preview){' | RC : '+$r.preview})}else{'Versions non vérifiées'}
 $hubUI.NativeShortcuts.Visibility=if($script:hubId -eq 'larp'){'Visible'}else{'Collapsed'};$hubUI.MiniSettings.Visibility=if($script:hubId -in 'minixs','amd'){'Visible'}else{'Collapsed'};$hubUI.MiniProfileBlock.Visibility=if($script:hubId -eq 'minixs'){'Visible'}else{'Collapsed'};$hubUI.UseMod.Visibility=$hubUI.MiniProfileBlock.Visibility;$hubUI.AmdNative.Visibility=if($script:hubId -eq 'amd'){'Visible'}else{'Collapsed'};$hubUI.Scene.Visibility=if($script:hubId -in 'minixs','amd'){'Visible'}else{'Collapsed'};$hubUI.Deps.Visibility=$hubUI.MiniProfileBlock.Visibility
 $hubUI.EngineDescription.Text=Get-VIText ($(switch($script:hubId){'larp'{'Installation NVIDIA existante, inchangée.'};'minixs'{'Runtime indépendant, presets et dépendances officielles.'};'amd'{'Fork multi-GPU : panneau graphique natif.'};'bogdy'{'Runtime Radeon : non officiellement compatible avec une RTX.'};'vodka'{'Moteur NVIDIA DX12 · version et données isolées.'}}))
 $hubUI.PlayHint.Text=Get-VIText ($(switch($script:hubId){'larp'{'Toutes les fonctions NVIDIA sont disponibles dans cette même fenêtre.'};'minixs'{'Choisis ton profil et ton mode console. Installe les dépendances avant le premier essai.'};'amd'{'Lancement direct via le script officiel si compatible. Les réglages graphiques avancés restent disponibles dans le panneau natif AMD.'};'vodka'{'Démarre directement depuis VI Studio. Series S recommandé pour le premier essai.'};'bogdy'{'Le ZIP peut être installé pour inspection. Le lancement intégré est bloqué : Radeon requise, migration et isolation non validées.'}}))
 $hubUI.IsolationHint.Text=if($script:hubId -eq 'larp'){'Aucun changement dans le dossier Larp par VI Studio.'}else{'Les dossiers de versions, données, caches et DLL ne sont pas partagés. Le cache pilote NVIDIA reste global à Windows.'}
 $hubUI.InstallHint.Text=Get-VIText ($(if($script:hubId -eq 'larp'){'Installe les mises à jour NVIDIA depuis le panneau dédié dans cette fenêtre.'}else{'Téléchargement depuis GitHub, contrôle SHA-256, extraction dans une nouvelle version. Pas de modification du dossier Larp.'}))
 $hubUI.SaveHint.Text=switch($script:hubId){'larp'{'La sauvegarde actuelle reste dans Larp. Ouvre Progression depuis cette fenêtre.'};'vodka'{'Progression propre à chaque version. Aucun transfert automatique depuis LarpCity.'};'bogdy'{'Format et chemins non validés. Aucune copie automatique.'};default{'Copie saves + storage de LarpCity si la cible est vide. Aucun écrasement, aucun ancien settings.ini.'}}
 $hubUI.ModHint.Text=switch($script:hubId){'larp'{'Menyoo NVIDIA : installer, mettre à jour, activer et restaurer depuis Mods.'};'minixs'{'Installation indépendante dans mods. Mise à jour et restauration disponibles ; touche affichée dans Jouer. Compatibilité en jeu à confirmer.'};'amd'{'Chargeur DLL documenté. Installation séparée disponible ; test en jeu requis. F7 par défaut.'};'vodka'{'Kerosene : chargeur et commandes documentés. Les mods restent indépendants de chaque version.'};'bogdy'{'Bogdy Menu intégré F2. Menyoo non validé, pas installé automatiquement.'}}
 $hubUI.Play.Content=switch($script:hubId){'larp'{'JOUER AVEC LARPCITY'};'minixs'{'JOUER AVEC MINIXS'};'amd'{'JOUER AVEC LARP AMD'};'bogdy'{'NON VALIDÉ SUR NVIDIA'};'vodka'{'JOUER AVEC VODKA'}}
 $hubUI.Play.IsEnabled=(!$script:hubBusy -and ($script:hubId -eq 'larp' -or ($installed -and $script:hubId -ne 'bogdy')));$hubUI.Install.IsEnabled=(!$script:hubBusy -and $script:hubId -ne 'larp' -and ($installed -or !$health.recovery.Count));$hubUI.Preview.IsEnabled=(!$script:hubBusy -and $script:hubId -eq 'minixs');$hubUI.Deps.IsEnabled=(!$script:hubBusy -and $installed -and $script:hubId -eq 'minixs');$hubUI.ImportSave.IsEnabled=(!$script:hubBusy -and $installed -and $script:hubId -in 'amd','minixs');$hubUI.InstallMod.IsEnabled=(!$script:hubBusy -and $installed -and $script:hubId -in 'minixs','amd');$hubUI.RollbackHubMod.IsEnabled=$false;$ms=$null;if($script:hubId -in 'minixs','amd' -and $installed){try{$ms=Get-EngineModStatus $script:hubId;if($ms -and $ms.present){$hubUI.ModHint.Text+=' | Installe : '+$ms.version+$(if($ms.enabled){' (actif)'}else{' (inactif)'})}else{$hubUI.ModHint.Text+=' | Non installe'};$mr=$releases|Where-Object {$_.id -eq 'mod'}|Select-Object -First 1;if($mr){$hubUI.ModHint.Text+=' | Disponible : '+$mr.stable};$hubUI.RollbackHubMod.IsEnabled=(!$script:hubBusy -and $ms -and [bool]$ms.backup)}catch{$hubUI.ModHint.Text+=' | '+$_.Exception.Message}};$hubUI.ModOn.IsEnabled=(!$script:hubBusy -and $ms -and $ms.present -and !$ms.enabled);$hubUI.ModOff.IsEnabled=(!$script:hubBusy -and $ms -and $ms.present -and $ms.enabled);$hubUI.Folder.IsEnabled=(!$script:hubBusy -and ($installed -or $script:hubId -eq 'larp'))
 $selectedLocal=if($script:hubLocalEngine -eq $script:hubId){[string]$hubUI.LocalVersions.SelectedItem}else{''};$script:hubLocalEngine=$script:hubId
 $localList=@();if($script:hubId -ne 'larp'){$vdir=Join-Path (Engine-Home $script:hubId) 'versions';if(Test-Path -LiteralPath $vdir){$localList=@(Get-ChildItem -LiteralPath $vdir -Directory|Where-Object {Test-Path -LiteralPath (Join-Path $_.FullName 'vi-install.json')}|Sort-Object Name -Descending|ForEach-Object {$_.Name})}}
 if((@($hubUI.LocalVersions.Items) -join '|') -cne ($localList -join '|')){$hubUI.LocalVersions.Items.Clear();foreach($v in $localList){[void]$hubUI.LocalVersions.Items.Add($v)}}
 if($selectedLocal -and $hubUI.LocalVersions.Items.Contains($selectedLocal)){$hubUI.LocalVersions.SelectedItem=$selectedLocal}elseif($st){$hubUI.LocalVersions.SelectedItem=$st.version}elseif($hubUI.LocalVersions.Items.Count -eq 1){$hubUI.LocalVersions.SelectedIndex=0}

 $hubUI.Switch.IsEnabled=(!$script:hubBusy -and $hubUI.LocalVersions.Items.Count -gt 0);$hubUI.Check.IsEnabled=!$script:hubBusy;$hubUI.UpdateAll.IsEnabled=!$script:hubBusy;$hubUI.AmdNative.IsEnabled=(!$script:hubBusy -and $installed -and $script:hubId -eq 'amd');foreach($card in 'LarpCard','MiniCard','AmdCard','BogdyCard','VodkaCard'){$hubUI[$card].IsEnabled=!$script:hubBusy};$hubUI.OpenLegacy.IsEnabled=!$script:hubBusy;foreach($shortcut in 'NativeGraphics','NativeNvidia','NativeMods','NativeVersions'){$hubUI[$shortcut].IsEnabled=!$script:hubBusy};$hubUI.Browse.IsEnabled=!$script:hubBusy;$hubUI.AutoUpdate.IsEnabled=!$script:hubBusy;$hubUI.OpenLegacyMetrics.IsEnabled=!$script:hubBusy;$hubUI.RefreshLocal.IsEnabled=!$script:hubBusy
 foreach($pair in @(@('larp','LarpCard'),@('minixs','MiniCard'),@('amd','AmdCard'),@('bogdy','BogdyCard'),@('vodka','VodkaCard'))){$hubUI[$pair[1]].BorderBrush=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($script:hubId -eq $pair[0]){'#D9B6F4'}else{'#343E55'}))};Update-Plan;Update-Workspace;Update-V52Construction;if(Get-Command Update-V609Dashboard -ErrorAction SilentlyContinue){Update-V609Dashboard $releases};if(Get-Command Set-V613Home -ErrorAction SilentlyContinue){Set-V613Home $hubView ([bool]($hubUI.GamePath.Text -and (Test-Path -LiteralPath $hubUI.GamePath.Text -PathType Leaf))) @($script:hubHealth.Values|Where-Object {$_.installed}).Count @($script:hubHealth.Values|Where-Object {$_.ready}).Count};$hubUI.V52ModsConstruction.Visibility='Collapsed';$hubUI.V52OpenConstruction.Visibility='Collapsed';$hubUI.TabConstruction.Visibility='Collapsed';if(Get-Command Sync-V60Navigation -ErrorAction SilentlyContinue){Sync-V60Navigation};if(Get-Command Sync-V604EngineImage -ErrorAction SilentlyContinue){Sync-V604EngineImage}
}
function Animate-Workspace($Element) {if($SelfTest -or ![Windows.SystemParameters]::ClientAreaAnimation){return};$fade=New-Object System.Windows.Media.Animation.DoubleAnimation;$fade.From=0.55;$fade.To=1.0;$fade.Duration=[System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(240));$ease=New-Object System.Windows.Media.Animation.CubicEase;$ease.EasingMode="EaseOut";$fade.EasingFunction=$ease;$Element.BeginAnimation([System.Windows.UIElement]::OpacityProperty,$fade)}
function Update-Workspace {
 $hubUI.LibraryPanel.Visibility=if($script:hubWorkspace){'Collapsed'}else{'Visible'};$hubUI.WorkspacePanel.Visibility=if($script:hubWorkspace){'Visible'}else{'Collapsed'}
 $hubUI.NativeShortcuts.Visibility='Collapsed';$hubUI.OpenLegacyMetrics.Visibility='Collapsed';$hubUI.BackLibrary.IsEnabled=!$script:hubBusy;$hubUI.SetupSteps.Visibility='Visible';$hubUI.GameDetails.Visibility='Visible';$hubUI.ReadyChecklist.Visibility='Visible'
 $id=$script:hubId;if($id -eq 'larp'){
  if(!$script:hubWorkspace){return};$ready=Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf
  $hubUI.EngineName.Foreground=[System.Windows.Media.BrushConverter]::new().ConvertFromString('#B2E18D');$hubUI.V43PrepareSetup.Visibility='Collapsed';$hubUI.GamePanel.Visibility='Collapsed';$hubUI.ReadyChecklist.Visibility='Collapsed';foreach($tab in 'TabSaves','TabMods','TabVersions'){$hubUI[$tab].Visibility='Collapsed'};foreach($tab in 'TabGraphics','TabMetrics'){$hubUI[$tab].Visibility='Visible';$hubUI[$tab].IsEnabled=!$script:hubBusy};$hubUI.LocalStatus.Text=if($ready){'INSTALLÉ'}else{'NON INSTALLÉ'};$hubUI.SetupTitle.Text=if($ready){'LarpCity installé'}else{'Installer LarpCity NVIDIA'};$hubUI.SetupSteps.Text=if($ready){'Ton espace NVIDIA est prêt à être configuré.'}else{'Installer le moteur de base officiel 1.3.0, contrôlé par son empreinte et le manifeste fourni. Puis vérifier les nouvelles versions depuis son espace.'};$hubUI.SetupNote.Text='Aucun fichier de progression, de cache ou de configuration existant ne sera écrasé.';$script:hubNext=if($ready){'open-larp'}else{'install-larp'};$hubUI.SetupAction.Content=if($ready){'Ouvrir mon espace NVIDIA'}else{'Installer le moteur NVIDIA'};$hubUI.SetupAction.Visibility='Visible';$hubUI.SetupAction.IsEnabled=!$script:hubBusy;$hubUI.Folder.IsEnabled=$ready;$ui.WorkspaceCaption.Text='LARPCITY · NVIDIA';$ui.PageTitle.Text='LarpCity NVIDIA';$ui.PageSubtitle.Text='Installation guidée';return
 }
 $health=Get-EngineReadiness $id $hubUI.GamePath.Text;$installed=$health.installed;$isMini=$id -eq 'minixs';$supported=$health.supported;$gameOk=$health.game;$deps=$health.deps;$saveOk=$health.save;$savePartial=$health.partial
 $hubUI.LocalStatus.Text=Get-VIText ($(if($health.ready){'PRÊT À JOUER  ·  '+$health.version}elseif($installed){'INSTALLÉ  ·  '+$health.version}elseif($health.recovery.Count){'VERSION LOCALE DÉTECTÉE'}else{'NON INSTALLÉ'}))
 $hubUI.LocalStatus.Foreground=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($health.ready){'#91E2B1'}else{'#FF9A9A'}))
 $hubUI.CheckRuntime.Foreground=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($installed){'#A6E5C5'}else{'#FF9A9A'}));$hubUI.CheckDeps.Foreground=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($deps){'#A6E5C5'}else{'#FF9A9A'}));$hubUI.CheckGame.Foreground=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($gameOk){'#A6E5C5'}else{'#FF9A9A'}));$hubUI.CheckSave.Foreground=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($saveOk){'#A6E5C5'}else{'#D5E1F2'}));$hubUI.CheckRuntime.Text=if($installed){'✓  Moteur installé'}else{'○  Moteur à installer'}
 $hubUI.CheckDeps.Text=if(!$supported){'—  Radeon requise'}elseif($deps){'✓  Composants présents'}else{'○  Composants à préparer'}
 $hubUI.CheckGame.Text=if($gameOk){'✓  Jeu sélectionné'}else{'○  Jeu à sélectionner'}
 $hubUI.CheckSave.Text=if($saveOk){'✓  Progression importée'}elseif($savePartial){'!  Progression partielle'}else{'○  Progression facultative'}
 $accent=switch($id){'minixs'{'#96C5FF'};'amd'{'#F8A29B'};default{'#D9B6F4'}};$brush=[System.Windows.Media.BrushConverter]::new().ConvertFromString($accent);$hubUI.EngineName.Foreground=$brush;$playBrush=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($health.ready){'#91E2B1'}else{'#FF9A9A'}));$hubUI.Play.Background=$playBrush;$hubUI.Play.BorderBrush=$playBrush;$hubUI.SetupAction.Background=$brush;$hubUI.SetupAction.BorderBrush=$brush
 $hubUI.SceneBlock.Visibility=if($supported){'Visible'}else{'Collapsed'};$hubUI.GamePanel.Visibility=if($supported){'Visible'}else{'Collapsed'};$hubUI.MiniSettings.Visibility=if($supported){'Visible'}else{'Collapsed'};$hubUI.TabVersions.Visibility='Visible';$hubUI.TabGraphics.Visibility=if($supported){'Visible'}else{'Collapsed'};$hubUI.TabSaves.Visibility=if($supported){'Visible'}else{'Collapsed'};$hubUI.TabMods.Visibility=if($supported){'Visible'}else{'Collapsed'};$hubUI.TabMetrics.Visibility=if($supported){'Visible'}else{'Collapsed'}
 $hubUI.Preview.Visibility=if($isMini){'Visible'}else{'Collapsed'};$hubUI.Deps.Visibility=if($isMini -or $id -eq 'vodka'){'Visible'}else{'Collapsed'};$hubUI.Deps.IsEnabled=(!$script:hubBusy -and $installed -and ($isMini -or $id -eq 'vodka'));$hubUI.UseMod.Visibility=if($isMini -or $id -eq 'vodka'){'Visible'}else{'Collapsed'};$hubUI.UseMod.Content=if($id -eq 'vodka'){'Charger les mods Vodka'}else{'Charger les mods MiniXS au lancement'}
 $hubUI.Install.Content=if($installed){'Mettre à jour vers la dernière stable'}else{'Installer la version stable'}
 $hubUI.GraphicsHint.Text=if($isMini){'Choisis ton profil et le mode console. Auto Intelligence compare les sessions similaires.'}else{'Le mode console est appliqué au lancement direct. Les réglages graphiques détaillés sont gérés par le panneau officiel AMD.'}
 $hubUI.PlaySummary.Text=if($isMini){[string]$hubUI.Profile.SelectedItem.Content+' · '+[string]$hubUI.ConsoleMode.SelectedItem.Content+' · DLSS / NGX'}else{[string]$hubUI.ConsoleMode.SelectedItem.Content+' · paramètres natifs AMD'}
 $c41=Get-V41Controls $id;$g43=Get-V43GuidePref $id $health.runtime;$hubUI.V41PlayKeys.Text="Reglages : $($c41.settings)  /  FPS : $($c41.fps)  /  Guide : $($g43.label)";$hubUI.V41HubKeys.IsEnabled=(!$script:hubBusy -and $installed -and $supported);if($installed -and $supported){try{$m41=Get-V41Mod $id (Engine-Runtime $id (Engine-State $id)) (!$isMini -or [bool]$hubUI.UseMod.IsChecked);$hubUI.V41PlayKeys.Text+="`nMenyoo : $($m41.text)"}catch{}}
 $hubUI.SaveState.Text=if($saveOk){'Progression présente — aucun écrasement autorisé'}elseif($savePartial){'Progression partielle détectée : copie bloquée pour protéger les fichiers existants.'}else{'Aucune progression complète détectée dans cette version'};$hubUI.ImportSave.IsEnabled=(!$script:hubBusy -and $installed -and $supported -and $id -ne 'vodka' -and !$saveOk -and !$savePartial)
 $hubUI.SetupTitle.Text=if($health.ready){'Prêt à jouer'}elseif($id -eq 'bogdy'){'Espace expérimental Radeon'}else{'Installation guidée'}
 $hubUI.SetupSteps.Text=if($id -eq 'bogdy'){if($installed){'Version installée séparément. Exécution sur RTX non prise en charge.'}else{'1. Télécharger le moteur officiel dans son dossier isolé.  2. Radeon et prérequis officiels nécessaires pour jouer.'}}else{('1. Moteur : '+$(if($installed){'installé'}else{'à installer'})+"`n2. Composants : "+$(if(!$installed){'après installation'}elseif($deps){'présents'}else{'à réparer'})+"`n3. Jeu local : "+$(if($gameOk){'sélectionné'}else{'à sélectionner'})+"`n4. Progression : "+$(if($saveOk){'présente'}else{'import facultatif'}))}
 $script:hubNext=if(!$installed -and $health.recovery.Count -eq 1){'recover'}elseif(!$installed -and $health.recovery.Count -gt 1){'choose-version'}elseif(!$installed){'install'}elseif($supported -and !$deps){'deps'}elseif($supported -and !$gameOk){'browse'}else{''}
 $hubUI.SetupAction.Content=switch($script:hubNext){'install'{'Installer le moteur'};'deps'{'Installer / réparer les dépendances'};'browse'{'Sélectionner le jeu'};'recover'{'Réactiver la version locale'};'choose-version'{'Choisir une version locale'};default{'Prêt'}}
 $hubUI.V43PrepareSetup.Visibility=if($id -in 'minixs','amd' -and !$health.ready){'Visible'}else{'Collapsed'};$hubUI.V43PrepareSetup.IsEnabled=!$script:hubBusy;$hubUI.SetupAction.Visibility=if($script:hubNext){'Visible'}else{'Collapsed'};$hubUI.SetupAction.IsEnabled=!$script:hubBusy
 $hubUI.SetupSteps.Visibility=if($id -eq 'bogdy'){'Visible'}else{'Collapsed'};$hubUI.ReadyChecklist.Visibility=if($id -eq 'bogdy'){'Collapsed'}else{'Visible'};$hubUI.SetupNote.Text=if($health.error){$health.error}elseif($savePartial){'Une progression partielle existe. Aucun fichier ne sera remplacé ; consulte le dossier du moteur.'}elseif($id -eq 'bogdy'){'Ce moteur reste disponible à installer, mais pas à lancer sur cette RTX.'}elseif($script:hubNext -eq 'install' -and $isMini){'Le moteur est conservé si Agility ou DLSS échoue. Le bouton de réparation reprend les composants manquants.'}elseif($script:hubNext -eq 'import'){'Tu peux aussi démarrer une nouvelle progression. Les sauvegardes ne sont jamais partagées.'}else{'Chaque moteur conserve ses propres données ; le premier lancement peut compiler des shaders.'}
 $hubUI.V43Prepare.IsEnabled=(!$script:hubBusy -and $supported -and $id -in 'minixs','amd');$hubUI.Play.IsEnabled=(!$script:hubBusy -and $health.ready);$hubUI.Play.Visibility=if($health.ready){'Visible'}else{'Collapsed'};$hubUI.PlayBadge.Text=if($health.ready){'Tout est prêt. Lance le jeu.'}elseif($script:hubBusy){'Opération en cours'}else{'Termine les étapes ci-dessus.'};$hubUI.GameDetails.Visibility=if($health.ready){'Collapsed'}else{'Visible'};$hubUI.GamePanel.Visibility=if($supported -and $installed){'Visible'}else{'Collapsed'};$hubUI.QuickGraphics.Visibility=if($installed){'Visible'}else{'Collapsed'};$hubUI.PlayBadge.Visibility=$hubUI.GamePanel.Visibility
 ($hubView.FindName('V608NvidiaPanel')).Visibility=if($id -in 'minixs','vodka'){'Visible'}else{'Collapsed'};$hubUI.TabGraphics.Visibility='Visible';$hubUI.TabMetrics.Visibility='Visible';$hubUI.TabGraphics.IsEnabled=!$script:hubBusy;$hubUI.TabSaves.IsEnabled=(!$script:hubBusy -and $installed);$hubUI.TabMods.IsEnabled=(!$script:hubBusy -and $installed);$hubUI.TabMetrics.IsEnabled=!$script:hubBusy;$hubUI.QuickGraphics.IsEnabled=$hubUI.TabGraphics.IsEnabled
 if($id -eq 'vodka'){$hubUI.GraphicsHint.Text='Mode console appliqué au lancement. Les réglages natifs restent dans F10 en jeu.';$hubUI.PlaySummary.Text=[string]$hubUI.ConsoleMode.SelectedItem.Content+' · réglages natifs Vodka';$hubUI.Deps.Content='Réparer Agility SDK + composants';$hubUI.V41PlayKeys.Text='F10 : réglages natifs / F9 : HUD / F4 : Kerosene si installé';$hubUI.V41HubKeys.IsEnabled=$false;$hubUI.V43Prepare.IsEnabled=$false;$hubUI.V43Prepare.Visibility='Collapsed';$hubUI.ImportSave.IsEnabled=$false}else{$hubUI.Deps.Content=(Get-VIText 'Réparer Agility + DLSS');$hubUI.V43Prepare.Visibility='Visible'};$hubUI.Profile.IsEnabled=!$script:hubBusy;$hubUI.ConsoleMode.IsEnabled=!$script:hubBusy;$hubUI.Scene.IsEnabled=!$script:hubBusy;$hubUI.UseMod.IsEnabled=!$script:hubBusy
 if($script:hubWorkspace){$ui.WorkspaceCaption.Text=$Catalog[$id].label.ToUpperInvariant();$ui.PageTitle.Text=$Catalog[$id].label;$ui.PageSubtitle.Text='Espace dédié · '+$hubUI.SetupTitle.Text}
}
function Select-Tab([string]$Tab){
 if($script:hubBusy -or $Tab -notin 'Play','Graphics','Versions','Saves','Mods','Metrics'){return};$script:hubTab=$Tab
 $titles=@{Play=@('Jouer','Préparer et lancer ton moteur.');Graphics=@('Graphismes',"Qualité d’image, fluidité et profils.");Versions=@('Versions','Installation et mises à jour du moteur.');Saves=@('Progression','Gérer tes sauvegardes locales.');Mods=@('Mods','Gérer les extensions compatibles.');Metrics=@('Performances','Mesures et diagnostics de performance.')}
 $hubView.FindName('VITabTitle').Text=Get-VIText $titles[$Tab][0];$hubView.FindName('VITabHint').Text=Get-VIText $titles[$Tab][1]
 foreach($p in 'Play','Graphics','Versions','Saves','Mods','Metrics','Construction'){$hubUI[($p+'Panel')].Visibility=if($p -eq $Tab){'Visible'}else{'Collapsed'};$hubUI[('Tab'+$p)].Background=[System.Windows.Media.BrushConverter]::new().ConvertFromString($(if($p -eq $Tab){'#41405B'}else{'#252D40'}))}
 if(Get-Command Sync-V60Navigation -ErrorAction SilentlyContinue){Sync-V60Navigation};if(Get-Command Update-V606Saves -ErrorAction SilentlyContinue){Update-V606Saves};if($Tab -ne 'Graphics'){$script:v612Optimizing=$false};if($Tab -eq 'Graphics' -and (Get-Command Update-V608Presets -ErrorAction SilentlyContinue)){Update-V608Presets};if(Get-Command Update-V612Optimization -ErrorAction SilentlyContinue){Update-V612Optimization};$hubUI.WorkspaceScroll.ScrollToTop();Animate-Workspace $hubUI[($Tab+'Panel')];if($Tab -eq 'Metrics'){Update-Metrics}
}
# Edit actual local INI keys; preserve sections, line endings and encoding.
function Get-VINativeConfigPaths([string]$Runtime){
 if(!$Runtime -or !(Test-Path -LiteralPath $Runtime -PathType Container)){return}
 $rootPath=[IO.Path]::GetFullPath($Runtime).TrimEnd('\')
 foreach($relative in 'settings.ini','options.ini','bin\settings.ini','bin\options.ini','data\settings.ini','data\7952987A\settings.ini','data\7952987A\options.ini','localappdata\larp\data\settings.ini','localappdata\larp\data\7952987A\settings.ini','localappdata\victory\data\settings.ini','localappdata\victory\data\7952987A\settings.ini'){
  $p=Join-Path $rootPath $relative
  if(!(Test-Path -LiteralPath $p -PathType Leaf)){continue}
  $item=Get-Item -LiteralPath $p -Force;if($item.Length -gt 1MB){continue}
  $cursor=$item;$safe=$true
  while($cursor){if($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint){$safe=$false;break};if($cursor -is [IO.FileInfo]){$cursor=$cursor.Directory}else{$cursor=$cursor.Parent}}
  if($safe){[pscustomobject]@{path=$p;label=$relative}}
 }
}
function Read-VINativeIni([string]$Path){
 $bytes=[IO.File]::ReadAllBytes($Path);if($bytes.Length -gt 1MB){throw 'Configuration trop volumineuse.'}
 $encoding=[Text.UTF8Encoding]::new($false,$true);$offset=0
 if($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191){$encoding=[Text.UTF8Encoding]::new($true,$true);$offset=3}
 elseif($bytes.Length -ge 2 -and $bytes[0] -eq 255 -and $bytes[1] -eq 254){$encoding=[Text.UnicodeEncoding]::new($false,$true,$true);$offset=2}
 elseif($bytes.Length -ge 2 -and $bytes[0] -eq 254 -and $bytes[1] -eq 255){$encoding=[Text.UnicodeEncoding]::new($true,$true,$true);$offset=2}
 $raw=$encoding.GetString($bytes,$offset,$bytes.Length-$offset)
 if($raw.Contains([string][char]0)){throw 'Encodage de configuration non reconnu.'}
 $parts=[regex]::Split($raw,'(\r\n|\n|\r)');$rows=@();$section=''
 for($i=0;$i -lt $parts.Length;$i+=2){
  $line=$parts[$i]
  if($line -match '^\s*\[([^\]]+)\]\s*
 $heading=$hubView.FindName('V612GraphicsTitle');$info=$hubView.FindName('V612OptimizeInfo');$hint=$hubView.FindName('V612OptimizeText')
 if(!$heading -or !$info -or !$hint){return}
 $active=$script:hubTab -eq 'Graphics' -and $script:v612Optimizing
 $heading.Text=if($active){'Optimisation / '+$Catalog[$script:hubId].label}else{'Graphismes'};$nativeHelp=$hubView.FindName('VINativeHelp');$nativeHelp.Text=switch($script:hubId){'vodka'{'VODKA : Settings > Graphics, PC Setup et F10 en jeu ; F9 pour les mesures. Le lanceur officiel gère les réglages natifs de sa version.'};'minixs'{'MiniXS : presets GPU/VRAM, budget streaming, composants et Lab Runs dans MiniXS Launcher.'};'amd'{'LARP AMD : ouvre le panneau natif AMD installé ; ne pas appliquer de profil NVIDIA.'};'bogdy'{'VIctory Bogdy : consulter la documentation de la version et les réglages Radeon ; aucun preset non vérifié.'};default{'LarpCity : les profils et diagnostics natifs sont disponibles dans son espace NVIDIA dès installation.'}};$hubView.FindName('VINativeLauncher').Content=if($script:hubId -eq 'vodka'){'Ouvrir le launcher natif Vodka'}elseif($script:hubId -eq 'amd'){'Ouvrir le panneau AMD natif'}else{'Ouvrir le projet / launcher officiel'}
 $info.Visibility=if($active){'Visible'}else{'Collapsed'};$hubView.FindName('TabOptimize').Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($active){'#62456D'}else{'#252D40'}));if($active){$hubUI.TabGraphics.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#252D40');$hubView.FindName('VITabTitle').Text=Get-VIText 'Optimisations'}
 $hint.Text=switch($script:hubId){'vodka'{'Series S ou X, puis F10 en jeu. NVIDIA : profil valide requis.'};'minixs'{'Presets et Auto Intelligence selon compatibilite.'};'amd'{'Series S ou X et panneau natif AMD. Aucun profil NVIDIA.'};'bogdy'{'Radeon uniquement. Aucun preset automatique valide.'};default{'Reglages natifs du moteur.'}}
}
function Show-Library {if($script:hubBusy){return};Save-EnginePrefs;$script:hubWorkspace=$false;Update-UI;Update-VIExtraEngines;$quick=$win.FindName('VIQuickSidebar');if($quick){$quick.Visibility='Visible'};$ui.WorkspaceCaption.Text=Get-VIText 'BIBLIOTHÈQUE';$ui.PageTitle.Text=Get-VIText 'Bibliothèque';$ui.PageSubtitle.Text=Get-VIText 'Choisis ton moteur';Animate-Workspace $hubUI.LibraryPanel}
function Enter-Engine([string]$Id){if($script:hubBusy -or $script:job){return};Save-EnginePrefs;$script:v612Optimizing=$false;$script:hubId=$Id;Load-EnginePrefs;Save-Prefs;if($Id -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)){$script:hubWorkspace=$false;Select-Page 'Home';return};$script:hubWorkspace=$true;Update-UI;Select-Tab 'Play';Animate-Workspace $hubUI.WorkspacePanel}
function Start-Task([string]$Action,[string]$Label,[bool]$Preview=$false,[string]$Version='',[bool]$ModValue=$false){
 if($script:hubBusy -or $script:job){return};if($script:hubScanProcess -and !$script:hubScanProcess.HasExited){$script:hubScanProcess.Kill();$script:hubScanProcess.Dispose();$script:hubScanProcess=$null;$script:hubScanTimer.Stop();$hubUI.ScanState.Text=(Get-VIText 'Recherche remplacée par une opération manuelle')};Save-Prefs;$dir=Join-Path $Hub 'operations';Ensure-Dir $dir;$stamp=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6);$script:hubRequest=Join-Path $dir ($stamp+'.json');$script:hubLog=Join-Path $dir ($stamp+'.log');$script:hubErrlog=Join-Path $dir ($stamp+'.err.log');Write-Json $script:hubRequest ([ordered]@{action=$Action;id=$script:hubId;preview=$Preview;version=$Version;game=$hubUI.GamePath.Text;profile=[string]$hubUI.Profile.SelectedItem.Content;console=[string]$hubUI.ConsoleMode.SelectedItem.Content;scene=$hubUI.Scene.Text;mod=if($Action -eq 'toggle-mod'){$ModValue}else{[bool]$hubUI.UseMod.IsChecked};auto=$false});$ps=Join-Path $PSHOME 'powershell.exe';$workerFile=if($Action -in 'home-place','home-spa','home-loader'){New-V605Worker}else{Join-Path $hubRoot 'worker.ps1'};$arg='-NoLogo -NoProfile -ExecutionPolicy Bypass -File "'+$workerFile+'" -Request "'+$script:hubRequest+'"';$script:hubWorker=Start-Process -FilePath $ps -ArgumentList $arg -WorkingDirectory $hubRoot -WindowStyle Hidden -RedirectStandardOutput $script:hubLog -RedirectStandardError $script:hubErrlog -PassThru;$script:hubActivity=$Label;$script:hubAction=$Action;if($Action -eq 'play-vodka'){try{$runtime=Engine-Runtime 'vodka' (Engine-State 'vodka');$gp='-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "'+(Join-Path $hubRoot 'v41-guide-overlay.ps1')+'" -Engine vodka -Runtime "'+$runtime+'" -WorkerPid '+$script:hubWorker.Id+' -SessionStart "'+[datetimeoffset]::Now.ToString('o')+'" -Metrics';if(!$hubUI.UseMod.IsChecked){$gp+=' -SuppressMod'};$null=Start-V60Hidden (Join-Path $PSHOME 'powershell.exe') $gp}catch{Write-Startup ('Vodka guide : '+$_.Exception.Message)}};$script:hubStarted=Get-Date;$script:hubBusy=$true;$script:hubLastOutcome='';$hubUI.LogText.Text='';$hubUI.V43ActivitySteps.Text='';$hubUI.V43ActivitySteps.Visibility='Collapsed';$hubUI.Status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#C6B3F5');$hubUI.ActivityDetail.Text='Préparation…';try{$null=$script:hubWorker.Handle}catch{};$hubUI.CancelCheck.Visibility=if($Action -eq 'check' -and !$hubUI.AutoUpdate.IsChecked){'Visible'}else{'Collapsed'};$hubUI.Progress.Visibility='Visible';$hubUI.Progress.IsIndeterminate=$true;$hubUI.Status.Text=$Label;$hubUI.LastLine.Text='Operation en cours...';Update-UI
}
function Find-LastHubLog {
 if($script:hubLog -and (Test-Path -LiteralPath $script:hubLog)){return}
 $dir=Join-Path $Hub 'operations';if(Test-Path -LiteralPath $dir){$last=Get-ChildItem -LiteralPath $dir -File -Filter '*.log'|Where-Object {$_.Name -notmatch '^(scan-)|\.err\.log$'}|Sort-Object LastWriteTime -Descending|Select-Object -First 1;if($last){$script:hubLog=$last.FullName}}
}
function Read-HubLog {
 Find-LastHubLog
 if(!$script:hubLog -or !(Test-Path -LiteralPath $script:hubLog)){return}
 $raw=@(Get-Content -LiteralPath $script:hubLog -Tail 160 -ErrorAction SilentlyContinue)
 $lines=@($raw|Where-Object {$_ -and $_ -notmatch '^(PROGRESS|STUDIO_PROGRESS|RESULT|STUDIO_WORKER_RESULT)='})
 if($lines.Count){$hubUI.LastLine.Text=[string]$lines[-1];$newText=$lines -join "`r`n";if($hubUI.LogPanel.Visibility -eq 'Visible' -and $hubUI.LogText.Text -ne $newText){$hubUI.LogText.Text=$newText;$hubUI.LogText.ScrollToEnd()}}
 $stageText=$raw -join "`n";$stages=@();if($stageText -match 'SHA-256 et taille verifies|Archive deja telechargee et verifiee'){$stages+='✓ Téléchargement vérifié'};if($stageText -match 'Moteur verifie et installe|Version locale reconnue'){$stages+='✓ Moteur installé'};if($stageText -match 'Agility SDK et DLSS presents'){$stages+='✓ Dépendances présentes'};if($stageText -match 'Copie independante de la progression|Progression importee'){$stages+='✓ Progression copiée'};if($stageText -match 'RESULT=0'){$stages+='✓ Opération réussie'};if($stages.Count){$hubUI.V43ActivitySteps.Text=$stages -join '  ·  ';$hubUI.V43ActivitySteps.Visibility='Visible'};$progress=$raw|Where-Object {$_ -match '^(?:STUDIO_)?PROGRESS=(?:\d+|indeterminate)$'}|Select-Object -Last 1
 if($progress -match '^(?:STUDIO_)?PROGRESS=indeterminate$'){$hubUI.Progress.IsIndeterminate=$true}elseif($progress -match '^(?:STUDIO_)?PROGRESS=(\d+)$'){$hubUI.Progress.IsIndeterminate=$false;$hubUI.Progress.Value=[int]$Matches[1]}
 if($script:hubBusy -and $script:hubStarted){$elapsed=(Get-Date)-$script:hubStarted;$hubUI.ActivityDetail.Text=('{0:mm\:ss}' -f $elapsed)+$(if(!$hubUI.Progress.IsIndeterminate){' · Téléchargement '+[int]$hubUI.Progress.Value+' %'}else{' · Traitement en cours'})}
}
function Complete-HubTask {
 $process=$script:hubWorker;if(!$process){return};$code=$null;$result=$null;$message=''
 try{$process.WaitForExit();try{$code=$process.ExitCode}catch{};try{$result=Read-Json ($script:hubRequest+'.result.json')}catch{};if($result -and $null -ne $result.code){if($null -eq $code -or $code -eq 0){$code=[int]$result.code};$message=[string]$result.message};if($null -eq $code -and (Test-Path -LiteralPath $script:hubLog)){$mark=Get-Content -LiteralPath $script:hubLog -Tail 40|Where-Object {$_ -match '^RESULT=[01]$'}|Select-Object -Last 1;if($mark -match '^RESULT=([01])$'){$code=[int]$Matches[1]}}}catch{$message=$_.Exception.Message}finally{$process.Dispose();$script:hubWorker=$null;$script:hubBusy=$false;$hubUI.CancelCheck.Visibility='Collapsed';$hubUI.Progress.IsIndeterminate=$false;$hubUI.Progress.Visibility='Collapsed'}
 $ok=$null -ne $code -and $code -eq 0
 try{Read-HubLog}catch{}
 $script:hubLastOutcome=if($ok){'Terminé'}else{'À vérifier'};$hubUI.Status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($ok){'#91E2B1'}else{'#FF9A9A'}));$hubUI.Status.Text=if($ok){'✓  '+$script:hubActivity+' terminée'}else{'!  '+$script:hubActivity+' : échec ou résultat partiel'};$hubUI.ActivityDetail.Text=if($ok){'Opération terminée · état local actualisé'}else{'Consulte le journal pour le détail'}
 if(!$ok){if(!$message -and (Test-Path -LiteralPath $script:hubLog)){$message=Get-Content -LiteralPath $script:hubLog -Tail 60|Where-Object {$_ -match '^ERREUR :'}|Select-Object -Last 1};$hubUI.LogPanel.Visibility='Visible';$hubUI.LogToggle.Content='Masquer le journal';try{Read-HubLog}catch{};if($message){$hubUI.LastLine.Text=$message}}
 if($ok -and $script:hubId -eq 'minixs' -and $script:hubAction -in 'mod','toggle-mod','rollback-mod','prepare-v43'){try{$ms=Get-EngineModStatus 'minixs';$hubUI.UseMod.IsChecked=[bool]($ms -and $ms.enabled);Save-Prefs}catch{}}
 try{if($ok -and $script:hubAction -in 'home-place','home-spa','home-loader' -and $script:hubId -in 'vodka','minixs'){$hubUI.UseMod.IsChecked=$true;Save-Prefs};if($ok -and $script:hubAction -in 'install','recover','switch'){$script:hubLocalEngine=''};Update-UI;Update-Metrics;if($ok -and $script:hubAction -in 'install','deps','recover','switch','import','prepare-v43' -and $script:hubWorkspace){Select-Tab 'Play';$health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if($health.ready){$hubUI.LastLine.Text='Moteur prêt : clique sur Jouer.'}elseif($health.installed){$hubUI.LastLine.Text='Moteur installé : termine les étapes restantes.'}else{$hubUI.LastLine.Text='Installation terminée, état local à vérifier.'}};$script:hubRefreshError=''}catch{$script:hubRefreshError=$_.Exception.Message;Write-Startup ('Actualisation moteur : '+$script:hubRefreshError);$hubUI.ActivityDetail.Text='Actualisation à réessayer · bouton Actualiser'}
 try{Refresh-Status}catch{}
}
$hubTimer=New-Object System.Windows.Threading.DispatcherTimer;$hubTimer.Interval=[TimeSpan]::FromSeconds(1)
$hubTimer.Add_Tick({
 if($script:hubWorker){try{if($script:hubWorker.HasExited){Complete-HubTask}else{Read-HubLog}}catch{Write-Startup ('Suivi opération : '+$_.Exception.Message);$hubUI.ActivityDetail.Text='Suivi interrompu : '+$_.Exception.Message};return}
 if($script:job -or $script:hubBusy -or $script:page -ne 'Engines' -or $hubUI.LocalVersions.IsDropDownOpen -or $hubUI.Profile.IsDropDownOpen -or $hubUI.ConsoleMode.IsDropDownOpen){return}
 if(((Get-Date)-$script:hubRefreshAt).TotalSeconds -ge 5){$script:hubRefreshAt=Get-Date;try{Update-UI;$script:hubRefreshError=''}catch{if($script:hubRefreshError -ne $_.Exception.Message){$script:hubRefreshError=$_.Exception.Message;Write-Startup ('Actualisation moteur : '+$script:hubRefreshError)};$hubUI.ActivityDetail.Text='Actualisation à réessayer'}}
});if(!$SelfTest){$hubTimer.Start()}
$hubUI.LarpCard.Add_Click({Enter-Engine 'larp'});$hubUI.MiniCard.Add_Click({Enter-Engine 'minixs'});$hubUI.AmdCard.Add_Click({Enter-Engine 'amd'});$hubUI.BogdyCard.Add_Click({Enter-Engine 'bogdy'});$hubUI.VodkaCard.Add_Click({Enter-Engine 'vodka'})
$hubUI.BackLibrary.Add_Click({Show-Library});$hubView.FindName('VINativeConfig').Add_Click({try{Show-VINativeConfig $script:hubId}catch{Show-Error $_.Exception.Message}});$hubView.FindName('VINativeLauncher').Add_Click({try{
  if($script:hubBusy -or $script:job){return}
  switch($script:hubId){
    'vodka'{$health=Get-EngineReadiness 'vodka' $hubUI.GamePath.Text;$native=if($health.runtime){Join-Path $health.runtime 'vodka-launcher.exe'}else{$null};if($native -and (Test-Path -LiteralPath $native -PathType Leaf)){Start-Process -FilePath $native -WorkingDirectory $health.runtime}else{Start-Process 'https://github.com/skuza-oss/vodka/releases'}}
    'minixs'{$health=Get-EngineReadiness 'minixs' $hubUI.GamePath.Text;$native=if($health.runtime){Join-Path $health.runtime 'MiniXS-Launcher.exe'}else{$null};if($native -and (Test-Path -LiteralPath $native -PathType Leaf)){Start-Process -FilePath $native -WorkingDirectory $health.runtime}else{Start-Process 'https://github.com/Androtim/MiniXS-Launcher/releases'}}
    'amd'{if((Get-EngineReadiness 'amd' $hubUI.GamePath.Text).installed){Start-Task 'amd-settings' 'Reglages natifs AMD'}else{Start-Process 'https://github.com/iceboerg00/larp-amd'}}
    'bogdy'{$health=Get-EngineReadiness 'bogdy' $hubUI.GamePath.Text;$native=if($health.runtime){Join-Path $health.runtime 'VIctory-Bogdy-Launcher.exe'}else{$null};if($native -and (Test-Path -LiteralPath $native -PathType Leaf)){Start-Process -FilePath $native -WorkingDirectory $health.runtime}else{Start-Process 'https://github.com/ByBogdy/victory-bogdy/releases'}}
    'larp'{if(Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf){Open-Legacy 'Profiles'}else{Start-Process 'https://github.com/larpcity/larp'}}
  }
}catch{Show-Error $_.Exception.Message}});$hubUI.TabPlay.Add_Click({Select-Tab 'Play'});$hubUI.TabGraphics.Add_Click({Invoke-V60Nav 'Graphics'});$hubView.FindName('TabOptimize').Add_Click({Invoke-V60Nav 'Optimize'});$hubUI.TabVersions.Add_Click({Select-Tab 'Versions'});$hubUI.TabSaves.Add_Click({Select-Tab 'Saves'});$hubUI.TabMods.Add_Click({Select-Tab 'Mods'});$hubUI.TabMetrics.Add_Click({Invoke-V60Nav 'Metrics'});$hubUI.QuickGraphics.Add_Click({Select-Tab 'Graphics'});$hubUI.GraphicsDone.Add_Click({Save-Prefs;Update-Workspace;Select-Tab 'Play'})
$hubUI.UseMod.Add_Click({if(!$script:hubLoading){Save-Prefs}});$hubUI.Scene.Add_LostFocus({if(!$script:hubLoading){Save-Prefs}})
$hubUI.Profile.Add_SelectionChanged({if(!$script:hubLoading){Update-Plan;Save-Prefs;Update-Workspace}});$hubUI.ConsoleMode.Add_SelectionChanged({if(!$script:hubLoading){Update-Plan;Save-Prefs;Update-Workspace}})
$hubUI.SetupAction.Add_Click({try{if($script:hubNext -eq 'recover'){$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if($h.recovery.Count -eq 1){Start-Task 'recover' 'Réactivation locale' $false ([string]$h.recovery[0])};return};if($script:hubNext -eq 'choose-version'){Select-Tab 'Versions';return};if($script:hubNext -eq 'open-larp'){Enter-Engine 'larp';return};if($script:hubNext -eq 'install-larp'){if(Confirm 'Télécharger et installer LarpCity NVIDIA 1.3.0 officiel ? Aucun écrasement des données existantes.') {Start-Task 'install-larp' 'Installation LarpCity NVIDIA'};return};$target=switch($script:hubNext){'install'{'Install'};'deps'{'Deps'};'browse'{'Browse'};'import'{'ImportSave'}};if($target){$hubUI[$target].RaiseEvent([System.Windows.RoutedEventArgs]::new([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent))}}catch{Show-Error $_.Exception.Message}})
$hubUI.Browse.Add_Click({try{$d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Executable Windows (*.exe)|*.exe';$d.Title='Sélectionner ton jeu local autorisé';if($d.ShowDialog($win)){$hubUI.GamePath.Text=$d.FileName;$ui.GamePath.Text=(Split-Path -Parent $d.FileName);Store-Preferences;Save-Prefs;Update-UI}}catch{Show-Error $_.Exception.Message}})
$hubUI.CancelCheck.Add_Click({try{if($script:hubWorker -and !$script:hubWorker.HasExited -and $hubUI.CancelCheck.Visibility -eq 'Visible'){$script:hubWorker.Kill();$script:hubWorker.WaitForExit();$script:hubWorker.Dispose();$script:hubWorker=$null;$script:hubBusy=$false;$hubUI.Progress.Visibility='Collapsed';$hubUI.CancelCheck.Visibility='Collapsed';$hubUI.Status.Text=(Get-VIText 'Recherche ignorée');$hubUI.LastLine.Text=(Get-VIText 'Tu peux jouer sans vérifier les versions.');Update-UI}}catch{Show-Error $_.Exception.Message}});$hubUI.UpdateAll.Add_Click({try{if(Confirm 'Mettre a jour les moteurs et Menyoo deja installes ? Versions stables seulement, backups conserves.'){Start-Task 'check-all' 'Mise a jour globale'}}catch{Show-Error $_.Exception.Message}});$hubUI.Check.Add_Click({try{Start-Task 'check' 'Recherche des versions officielles'}catch{Show-Error $_.Exception.Message}})
$hubUI.NativeGraphics.Add_Click({Open-Legacy 'Profiles'});$hubUI.NativeNvidia.Add_Click({Open-Legacy 'Adaptive'});$hubUI.NativeMods.Add_Click({Open-Legacy 'Mods'});$hubUI.NativeVersions.Add_Click({Open-Legacy 'Settings'});$hubUI.OpenLegacy.Add_Click({try{Open-Legacy}catch{Show-Error $_.Exception.Message}});$hubUI.OpenLegacyMetrics.Add_Click({try{Open-Legacy 'Diagnostics'}catch{Show-Error $_.Exception.Message}})
$hubUI.Play.Add_Click({try{switch($script:hubId){'larp'{Open-Legacy 'Home';Start-JobAction 'launch'};'minixs'{if($hubUI.ConsoleMode.SelectedItem.Content -eq 'Series X' -and !(Confirm 'Series X : surveiller la VRAM. Tester en Series S si instable. Continuer ?')){return};Start-Task 'play-mini' 'Session MiniXS'};'amd'{Start-Task 'play-amd' 'Session LARP AMD'};'vodka'{Start-Task 'play-vodka' 'Session VODKA'}}}catch{Show-Error $_.Exception.Message}})
$hubUI.Install.Add_Click({try{if(Confirm ('Installer la dernière version stable de '+$Catalog[$script:hubId].label+' depuis GitHub ?'+$(if($script:hubId -eq 'vodka'){' Chaque version a ses propres sauvegardes et mods. Les anciens restent sur disque ; pas de migration automatique.'}else{''}))){Start-Task 'install' ('Installation '+$script:hubId)}}catch{Show-Error $_.Exception.Message}})
$hubUI.Preview.Add_Click({try{if(Confirm 'Installer une version RC expérimentale dans un dossier distinct ?') {Start-Task 'install' 'Installation RC' $true}}catch{Show-Error $_.Exception.Message}})
$hubUI.Switch.Add_Click({try{if($hubUI.LocalVersions.SelectedItem){$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$h.installed){Start-Task 'recover' 'Réactivation locale' $false ([string]$hubUI.LocalVersions.SelectedItem);return};Start-Task 'switch' 'Changement de version' $false ([string]$hubUI.LocalVersions.SelectedItem)}}catch{Show-Error $_.Exception.Message}})
$hubUI.AmdNative.Add_Click({try{Start-Task 'amd-settings' 'Reglages natifs AMD'}catch{Show-Error $_.Exception.Message}});$hubUI.Deps.Add_Click({try{if($script:hubId -eq 'vodka'){if(Confirm 'Télécharger les composants vérifiés via le script officiel Vodka ?'){Start-Task 'deps' 'Composants Vodka'};return};if(Confirm 'Exécuter les commandes officielles MiniXS get-d3d12 et get-dlss pour télécharger les dépendances ?'){Start-Task 'deps' 'Installation Agility + DLSS'}}catch{Show-Error $_.Exception.Message}})
$hubUI.ImportSave.Add_Click({try{if(Confirm 'Copier la progression LarpCity dans cette version ? Aucun écrasement si elle existe.'){Start-Task 'import' 'Copie de progression'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V43PrepareSetup.Add_Click({try{if(Confirm 'Préparer le moteur, ses composants, la progression et Menyoo ?'){Start-Task 'prepare-v43' 'Préparation automatique'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V43Extensions.Add_Click({try{Show-V43Extensions}catch{Show-Error $_.Exception.Message}})
$hubUI.V43GuidePrefs.Add_Click({try{Show-V43GuideDialog;Update-UI}catch{Show-Error $_.Exception.Message}})
$hubUI.V43Prepare.Add_Click({try{if(Confirm 'Préparer les dépendances, importer la progression si absente et installer Menyoo ? Aucun écrasement des sauvegardes.'){Start-Task 'prepare-v43' 'Préparation automatique'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V41HubKeys.Add_Click({try{if($script:hubBusy -or $script:job){return};Show-V41KeyDialog $script:hubId (Engine-Runtime $script:hubId (Engine-State $script:hubId));Update-UI}catch{Show-Error $_.Exception.Message}})
$hubUI.InstallMod.Add_Click({try{if(Confirm 'Installer ou mettre a jour Menyoo depuis sa release officielle ? Les anciens fichiers seront sauvegardes.'){Start-Task 'mod' 'Installation / mise a jour Menyoo'}}catch{Show-Error $_.Exception.Message}})
$hubUI.RollbackHubMod.Add_Click({try{if(Confirm 'Restaurer la version precedente de Menyoo ?'){Start-Task 'rollback-mod' 'Restauration Menyoo'}}catch{Show-Error $_.Exception.Message}});$hubUI.ModOn.Add_Click({try{Start-Task 'toggle-mod' 'Activation Menyoo' $false '' $true}catch{Show-Error $_.Exception.Message}});$hubUI.ModOff.Add_Click({try{Start-Task 'toggle-mod' 'Desactivation Menyoo' $false '' $false}catch{Show-Error $_.Exception.Message}});$hubUI.AutoUpdate.Add_Click({try{if($hubUI.AutoUpdate.IsChecked -and !(Confirm 'Installer les futures versions stables des moteurs deja installes ? Les anciennes versions seront conservees.')){$hubUI.AutoUpdate.IsChecked=$false};Save-Prefs}catch{Show-Error $_.Exception.Message}});$hubUI.ModPage.Add_Click({Start-Process 'https://github.com/joeplenty/menyoo-dx12/blob/main/docs/INSTALL.md'|Out-Null});$hubUI.OpenStorage.Add_Click({try{Open-Location $Hub}catch{Show-Error $_.Exception.Message}});$hubUI.Folder.Add_Click({try{if($script:hubId -eq 'larp'){Open-Location (Join-Path $Base 'Larp')}else{Open-Location (Engine-Runtime $script:hubId (Engine-State $script:hubId))}}catch{Show-Error $_.Exception.Message}})
$hubUI.RefreshLocal.Add_Click({try{Update-UI;Update-Metrics;$hubUI.ActivityDetail.Text='État des fichiers actualisé'}catch{Show-Error $_.Exception.Message}})
$hubUI.LogToggle.Add_Click({if($hubUI.LogPanel.Visibility -eq 'Visible'){$hubUI.LogPanel.Visibility='Collapsed';$hubUI.LogToggle.Content='Afficher le journal'}else{$hubUI.LogPanel.Visibility='Visible';$hubUI.LogToggle.Content='Masquer le journal';try{Read-HubLog}catch{}}})
$hubUI.CopyLog.Add_Click({try{if($hubUI.LogText.Text){[System.Windows.Clipboard]::SetText($hubUI.LogText.Text);$hubUI.ActivityDetail.Text='Journal copié'}}catch{Show-Error $_.Exception.Message}})
$hubUI.OpenLog.Add_Click({try{if($script:hubLog -and (Test-Path -LiteralPath $script:hubLog)){Start-Process notepad.exe -ArgumentList ('"'+$script:hubLog+'"')|Out-Null}else{Open-Location $Hub}}catch{Show-Error $_.Exception.Message}});$hubUI.RefreshMetrics.Add_Click({Update-Metrics})
function Refresh-EmbeddedHub {Update-UI;Update-VIExtraEngines;if($script:hubWorkspace -and $script:hubTab -eq 'Metrics'){Update-Metrics}}
function Show-EmbeddedHub {Resolve-HubGame;Show-Library;Update-VIExtraEngines}
$script:hubScanProcess=$null
$script:hubScanTimer=New-Object System.Windows.Threading.DispatcherTimer;$script:hubScanTimer.Interval=[TimeSpan]::FromSeconds(2)
$script:hubScanTimer.Add_Tick({try{if($script:hubScanProcess -and $script:hubScanProcess.HasExited){$code=$script:hubScanProcess.ExitCode;$script:hubScanProcess.Dispose();$script:hubScanProcess=$null;$script:hubScanTimer.Stop();$hubUI.ScanState.Text=if($code -eq 0){'Versions officielles vérifiées'}else{'Vérification partielle : réessayer depuis la bibliothèque'};if(!$script:hubBusy -and !$script:job){Refresh-EmbeddedHub}}}catch{$hubUI.ScanState.Text='Vérification interrompue';$script:hubScanTimer.Stop()}})
function Start-HubScan {if($SelfTest -or $script:hubScanProcess -or $script:hubBusy -or $script:job){return};if($hubUI.AutoUpdate.IsChecked){Start-Task 'check-all' 'Mises à jour automatiques';return};if($prefs.autoupdates){Start-Task 'check-native-auto' 'Mise à jour automatique NVIDIA';return};$dir=Join-Path $Hub 'operations';Ensure-Dir $dir;$stamp='scan-'+[guid]::NewGuid().ToString('N');$req=Join-Path $dir ($stamp+'.json');Write-Json $req @{action='check';auto=$false};$arg='-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+(Join-Path $hubRoot 'worker.ps1')+'" -Request "'+$req+'"';$script:hubScanProcess=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -WindowStyle Hidden -RedirectStandardOutput (Join-Path $dir ($stamp+'.log')) -RedirectStandardError (Join-Path $dir ($stamp+'.err.log')) -PassThru;$hubUI.ScanState.Text='Recherche des versions en arrière-plan…';$script:hubScanTimer.Start()}
. (Join-Path $hubRoot 'v52-ui.ps1')
. (Join-Path $hubRoot 'v53\actions.ps1')
. (Join-Path $hubRoot 'v54\actions.ps1')
# V58 software releases are distinct from native engine updates.
$hubUI.V58Updates=$hubView.FindName('V58Updates');$hubUI.V58UpdatesWorkspace=$hubView.FindName('V58UpdatesWorkspace');$hubUI.V58Version=$hubView.FindName('V58Version')
if(!$hubUI.V58Updates -or !$hubUI.V58UpdatesWorkspace -or !$hubUI.V58Version){throw 'V58 update controls absent'}
$hubUI.V58Version.Text='Launcher V'+(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
function Set-V60UpdateStatus([string]$text){
 foreach($n in 'V60UpdateStatus','V60WorkspaceStatus','V60NativeStatus'){if($hubUI[$n]){$hubUI[$n].Text=$text}}
}
function Start-V60Hidden([string]$file,[string]$arguments){
 $psi=New-Object Diagnostics.ProcessStartInfo
 $psi.FileName=$file;$psi.Arguments=$arguments;$psi.WorkingDirectory=$Base;$psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 return [Diagnostics.Process]::Start($psi)
}
function Start-V606Detached([string]$file,[string]$arguments){
 # Use the Windows breakaway flag when the parent job allows it. No console window.
 try{
  if(!('VI606.ProcessStart' -as [type])){Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace VI606 {
 public static class ProcessStart {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  private struct STARTUPINFO {
   public int cb; public string lpReserved,lpDesktop,lpTitle; public int dwX,dwY,dwXSize,dwYSize,dwXCountChars,dwYCountChars,dwFillAttribute,dwFlags;
   public short wShowWindow,cbReserved2; public IntPtr lpReserved2,hStdInput,hStdOutput,hStdError;
  }
  [StructLayout(LayoutKind.Sequential)] private struct PROCESS_INFORMATION {public IntPtr hProcess,hThread; public int dwProcessId,dwThreadId;}
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
  private static extern bool CreateProcessW(string app,StringBuilder cmd,IntPtr pa,IntPtr ta,bool inherit,uint flags,IntPtr env,string cwd,ref STARTUPINFO si,out PROCESS_INFORMATION pi);
  [DllImport("kernel32.dll")] private static extern bool CloseHandle(IntPtr h);
  public static int Start(string file,string args,string cwd){
   STARTUPINFO si=new STARTUPINFO();si.cb=Marshal.SizeOf(typeof(STARTUPINFO));
   PROCESS_INFORMATION pi;var cmd=new StringBuilder("\""+file+"\" "+args);
   if(!CreateProcessW(file,cmd,IntPtr.Zero,IntPtr.Zero,false,0x09000000,IntPtr.Zero,cwd,ref si,out pi))return -Marshal.GetLastWin32Error();
   try{return pi.dwProcessId;}finally{CloseHandle(pi.hThread);CloseHandle(pi.hProcess);}
  }
 }
}
'@}
  $id=[VI606.ProcessStart]::Start($file,$arguments,$Base)
  if($id -gt 0){return [Diagnostics.Process]::GetProcessById($id)}
  Write-Startup ('Updater breakaway indisponible : '+$id)
 }catch{Write-Startup ('Updater breakaway : '+$_.Exception.Message)}
 try{
  # No optional startup structure: some Windows providers reject its creation flags.
  $r=Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine=('"'+$file+'" -WindowStyle Hidden '+$arguments);CurrentDirectory=$Base}
  if($r.ReturnValue -eq 0 -and $r.ProcessId){return [Diagnostics.Process]::GetProcessById([int]$r.ProcessId)}
  Write-Startup ('Updater WMI indisponible : '+$r.ReturnValue)
 }catch{Write-Startup ('Updater WMI : '+$_.Exception.Message)}
 # Standard hidden subprocess remains available; persistent logging and restart finally still apply.
 return (Start-V60Hidden $file $arguments)
}
function Open-V58Updates([string]$channel='Preview') {
 if($script:hubBusy -or $script:job){Set-V60UpdateStatus 'Une operation est en cours. Reessaie apres sa fin.';return}
 if($script:viUpdateProcess -and !$script:viUpdateProcess.HasExited){return}
 $file=Join-Path $hubRoot 'v58\Update-Studio.ps1';if(!(Test-Path -LiteralPath $file)){throw 'Gestionnaire de mise a jour absent.'}
 $name='Local\VIStudioUpdate-'+[guid]::NewGuid().ToString('N')
 $script:viStatusPath=Join-Path ([IO.Path]::GetTempPath()) ($name.Substring(6)+'.txt')
 $script:viCloseEvent=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::AutoReset,$name)
 $args='-NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'" -Channel '+$channel+' -CloseEvent "'+$name+'" -StatusPath "'+$script:viStatusPath+'" -LauncherPid '+$PID
 try{$script:viUpdateProcess=Start-V606Detached (Join-Path $PSHOME 'powershell.exe') $args}catch{$script:viCloseEvent.Dispose();$script:viCloseEvent=$null;throw}
 foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){$button.IsEnabled=$false;$button.Content='Mise a jour en cours...'}
 Set-V60UpdateStatus 'Recherche des mises a jour...'
 $script:viClosePending=$false
 $script:viUpdateTimer=New-Object Windows.Threading.DispatcherTimer
 $script:viUpdateTimer.Interval=[TimeSpan]::FromMilliseconds(250)
 $script:viUpdateTimer.Add_Tick({
  try{
   if(Test-Path -LiteralPath $script:viStatusPath){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($script:viStatusPath))}catch{}}
   if($script:viCloseEvent -and $script:viCloseEvent.WaitOne(0)){$script:viClosePending=$true}
   if($script:viClosePending -and !$script:viUpdateProcess.HasExited -and !$script:hubBusy -and !$script:job -and !($script:hubScanProcess -and !$script:hubScanProcess.HasExited)){$script:viClosePending=$false;$win.Close()}
   if($script:viUpdateProcess.HasExited){
    $script:viUpdateTimer.Stop();$script:viCloseEvent.Dispose();$script:viCloseEvent=$null;$exit=$script:viUpdateProcess.ExitCode;$script:viUpdateProcess.Dispose();$script:viUpdateProcess=$null
    if(Test-Path -LiteralPath $script:viStatusPath){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($script:viStatusPath))}catch{};Remove-Item -LiteralPath $script:viStatusPath -Force -ErrorAction SilentlyContinue}elseif($exit -ne 0){Set-V60UpdateStatus 'Verification impossible. Reessaie.'}
    foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){$button.Content=if($script:v607Available){'Installer V'+$script:v607Available}else{'Verifier les mises a jour'};$button.IsEnabled=$true}
   }
  }catch{$script:viUpdateTimer.Stop();Set-V60UpdateStatus $_.Exception.Message}
 })
 $script:viUpdateTimer.Start()
}

function Set-V607Availability([string]$state){
 $script:v607Available=$null
 if($state -match '^AVAILABLE ([0-9]+\.[0-9]+\.[0-9]+)$'){
  $script:v607Available=$Matches[1];$label='Installer V'+$script:v607Available
  Set-V60UpdateStatus ('Mise a jour disponible : V'+$script:v607Available)
 }elseif($state -eq 'CURRENT'){
  $label='Verifier les mises a jour';Set-V60UpdateStatus 'Aucune nouvelle mise a jour disponible.'
 }else{
  $label='Verifier les mises a jour';Set-V60UpdateStatus 'Verification indisponible. Clique pour reessayer.'
 }
 foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){
  $button.Content=$label;$button.IsEnabled=$true
  if($script:v607Available){$button.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#FFC0DA');$button.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#321D3C')}
  else{$button.ClearValue([Windows.Controls.Control]::BackgroundProperty);$button.ClearValue([Windows.Controls.Control]::ForegroundProperty)}
 }
 if(Get-Command Update-V609Dashboard -ErrorAction SilentlyContinue){$rel=@();try{$rel=@(Read-Json (Join-Path $Hub 'releases.json'))}catch{};Update-V609Dashboard $rel}
}
function Start-V607Check {
 if($script:viUpdateProcess -or $script:v607CheckProcess){return}
 $file=Join-Path $hubRoot 'v58\Update-Studio.ps1';if(!(Test-Path -LiteralPath $file)){return}
 $script:v607CheckPath=Join-Path ([IO.Path]::GetTempPath()) ('VIStudio-check-'+[guid]::NewGuid().ToString('N')+'.txt')
 $args='-NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'" -CheckOnly -StatusPath "'+$script:v607CheckPath+'"'
 try{$script:v607CheckProcess=Start-V60Hidden (Join-Path $PSHOME 'powershell.exe') $args}catch{Set-V607Availability 'ERROR';return}
 $script:v607CheckStarted=[datetime]::UtcNow
 Set-V60UpdateStatus 'Recherche des mises a jour...'
 $script:v607CheckPoll=New-Object Windows.Threading.DispatcherTimer;$script:v607CheckPoll.Interval=[TimeSpan]::FromMilliseconds(300)
 $script:v607CheckPoll.Add_Tick({
  if(!$script:v607CheckProcess){$script:v607CheckPoll.Stop();return}
  if(!$script:v607CheckProcess.HasExited){
   if(([datetime]::UtcNow-$script:v607CheckStarted).TotalSeconds -lt 90){return}
   try{$script:v607CheckProcess.Kill()}catch{}
  }
  $script:v607CheckPoll.Stop();$script:v607CheckProcess.Dispose();$script:v607CheckProcess=$null
  $state='ERROR';if(Test-Path -LiteralPath $script:v607CheckPath){try{$state=[IO.File]::ReadAllText($script:v607CheckPath).Trim()}catch{};Remove-Item -LiteralPath $script:v607CheckPath -Force -ErrorAction SilentlyContinue}
  if(!$script:viUpdateProcess){Set-V607Availability $state}
 })
 $script:v607CheckPoll.Start()
}

function Register-V60UpdateButton($button){
 $button.Content='Verifier les mises a jour'
 $button.ToolTip='Verification automatique. Clique sur Installer quand une version est disponible. Clic droit : canal stable ou restauration.'
 $button.Add_Click({try{if($script:v607Available){Open-V58Updates}else{Start-V607Check}}catch{Set-V60UpdateStatus $_.Exception.Message}})
 $menu=New-Object Windows.Controls.ContextMenu
 $stable=New-Object Windows.Controls.MenuItem;$stable.Header='Versions stables uniquement';$stable.Add_Click({try{Open-V58Updates 'Stable'}catch{Set-V60UpdateStatus $_.Exception.Message}})
 $restore=New-Object Windows.Controls.MenuItem;$restore.Header='Restaurer la version precedente';$restore.Add_Click({try{Open-V58Updates 'Restore'}catch{Set-V60UpdateStatus $_.Exception.Message}})
 [void]$menu.Items.Add($stable);[void]$menu.Items.Add($restore);$button.ContextMenu=$menu
}
$hubUI.V60UpdateStatus=$hubView.FindName('V60UpdateStatus');$hubUI.V60WorkspaceStatus=$hubView.FindName('V60WorkspaceStatus')
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace){Register-V60UpdateButton $button}



# V59 glass skin: retain existing named controls, command bindings and engine logic.
function New-V59Brush([string]$a,[string]$b){
 $c=[System.Windows.Media.ColorConverter];$g=[System.Windows.Media.LinearGradientBrush]::new($c::ConvertFromString($a),$c::ConvertFromString($b),[System.Windows.Point]::new(0,0),[System.Windows.Point]::new(1,1));$g.Freeze();return $g
}
function Set-V59Glass {
 $script:v59Root=$win.Content
 if($script:v59Root -isnot [System.Windows.Controls.Grid] -or $script:v59Root.ColumnDefinitions.Count -ne 2){return}
 $script:v59Sidebar=$script:v59Root.Children[0];$script:v59Main=$ui.WizardBar.Parent
 $script:v59Footer=$script:v59Root.Children[2]
 $script:v59Header=@($script:v59Main.Children|Where-Object {$_ -is [System.Windows.Controls.Border] -and [System.Windows.Controls.Grid]::GetRow($_) -eq 0})|Select-Object -First 1
 $win.Title='VIStudio | '+(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
 $win.Background=New-V59Brush '#FF10151E' '#FF151C29'
 $panel=New-V59Brush '#FF1B2331' '#FF151C27'
 $inset=New-V59Brush '#FF202B39' '#FF171E2A'
 $edge=[System.Windows.Media.BrushConverter]::new().ConvertFromString('#665F759B')
 $q=New-Object 'System.Collections.Generic.Queue[System.Windows.DependencyObject]';$q.Enqueue($script:v59Root)
 while($q.Count -gt 0){
  $node=$q.Dequeue()
  if($node -is [System.Windows.Controls.Border] -and $node.Background -is [System.Windows.Media.SolidColorBrush]){
   $color=$node.Background.Color.ToString()
   if($color -in '#FF141B29','#FF111522','#FF141A27','#FF1D2739','#FF101725','#FF182234','#FF1A2232'){
    $node.Background=$panel
    if($node.CornerRadius.TopLeft -ge 10){$node.BorderBrush=$edge;$node.BorderThickness=[System.Windows.Thickness]::new(1)}
   }elseif($color -in '#FF1B2435','#FF202740','#FF222A3B'){$node.Background=$inset}
  }
  if($node -is [System.Windows.Controls.TextBlock]){
   if($node.Text -eq 'ULTIMATE UX / V43'){$node.Text='GLASS EDITION / V59'}
   elseif($node.Text -eq 'V55 · Projet non officiel'){$node.Text='V59 · Projet indépendant'}
   elseif($node.Text -like 'VI STUDIO V43*'){$node.Text='VISTUDIO  /  GLASS EDITION  •  Moteurs indépendants'}
  }
  foreach($child in [System.Windows.LogicalTreeHelper]::GetChildren($node)){if($child -is [System.Windows.DependencyObject]){$q.Enqueue($child)}}
 }
 if($script:v59Sidebar -is [System.Windows.Controls.Border]){$script:v59Sidebar.Background=New-V59Brush '#FF171E29' '#FF121821';$script:v59Sidebar.CornerRadius=[System.Windows.CornerRadius]::new(24);$script:v59Sidebar.BorderBrush=$edge}
 $script:v59Root.ColumnDefinitions[0].Width=[System.Windows.GridLength]::new(218);if($script:v59Header){$script:v59Header.Padding=[Windows.Thickness]::new(4,0,4,5)};$ui.PageTitle.FontSize=21;$ui.PageSubtitle.FontSize=11
 $legacy=$win.FindName('V52Construction');if($legacy){$legacy.Visibility='Collapsed'}
 # Construction & Spa removed from navigation; old files are left untouched.
 $ui.WizardBar.Background=New-V59Brush '#F02C435E' '#F039294C';$ui.WizardBar.CornerRadius=[System.Windows.CornerRadius]::new(24);$ui.WizardBar.BorderBrush=$edge;$ui.WizardBar.BorderThickness=[System.Windows.Thickness]::new(1);$ui.WizardBar.Padding=[System.Windows.Thickness]::new(28,20,28,20)
 $ui.WizardTitle.FontSize=32;$ui.WizardHint.FontSize=16;$ui.WizardProgress.Height=7
 $ui.WizardNext.MinWidth=176;$ui.WizardBack.MinWidth=120;$ui.WizardCancel.MinWidth=165
 $ui.WizardNext.Content='Continuer'
 $script:v59WizardActive=$false
 $ui.WizardBar.Add_IsVisibleChanged({try{Update-V59WizardLayout}catch{Write-Startup ('V59 assistant : '+$_.Exception.Message)}})
 $win.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [System.Windows.Input.Key]::Escape -and $script:v59WizardActive -and !$script:job){$eventArgs.Handled=$true;Invoke-Safe {Store-Preferences;Close-Wizard}}})
}
function Update-V59WizardLayout {
 if($ui.WizardBar.Visibility -eq 'Visible' -and !$script:v59WizardActive){
  $script:v59WizardActive=$true;$script:v59OldWindowState=$win.WindowState;$script:v59OldColumn=$script:v59Root.ColumnDefinitions[0].Width
  $script:v59Sidebar.Visibility='Collapsed';$script:v59Root.ColumnDefinitions[0].Width=[System.Windows.GridLength]::new(0)
  if($script:v59Footer){$script:v59Footer.Visibility='Collapsed'};if($script:v59Header){$script:v59Header.Visibility='Collapsed'}
  $win.WindowState='Maximized'
 }elseif($ui.WizardBar.Visibility -ne 'Visible' -and $script:v59WizardActive){
  $script:v59WizardActive=$false;$script:v59Root.ColumnDefinitions[0].Width=$script:v59OldColumn;$script:v59Sidebar.Visibility='Visible'
  if($script:v59Footer){$script:v59Footer.Visibility='Visible'};if($script:v59Header){$script:v59Header.Visibility='Visible'}
  $win.WindowState=$script:v59OldWindowState
 }
}
Set-V59Glass

# V60 common engine navigation and local-image home.
function Sync-V60Navigation {
 if(!$script:v60Nav){return}
 $active=$hubUI.WorkspacePanel.IsVisible -and $script:hubWorkspace
 $script:v60Nav.Visibility=if($active){'Visible'}else{'Collapsed'}
 $quick=$win.FindName('VIQuickSidebar');if($quick){$quick.Visibility=if($active -or $ui.NativeNavigation.Visibility -eq 'Visible'){'Collapsed'}else{'Visible'}}
 if(!$active){return}
 $hubUI.WorkspaceTabs.Visibility='Visible';$hubView.FindName('TabOptimize').Visibility='Visible';$hubView.FindName('TabOptimize').IsEnabled=!$script:hubBusy;if(Get-Command Sync-V604EngineImage -ErrorAction SilentlyContinue){Sync-V604EngineImage}
 $nativeReady=$script:hubId -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)
 foreach($key in $script:v60NavButtons.Keys){
  $b=$script:v60NavButtons[$key]
  $target=if($key -eq 'Optimize'){'Graphics'}else{$key}
  $t=$hubUI['Tab'+$target]
  $available=$nativeReady -or $key -in 'Graphics','Optimize','Metrics' -or ($t -and $t.IsEnabled -and $t.Visibility -eq 'Visible');$b.Visibility=if($available){'Visible'}else{'Collapsed'};$b.IsEnabled=(!$script:hubBusy -and !$script:job -and $available)
  $b.Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if(($key -eq 'Optimize' -and $script:v612Optimizing -and $script:hubTab -eq 'Graphics') -or ($key -ne 'Optimize' -and $script:hubTab -eq $target -and !($key -eq 'Graphics' -and $script:v612Optimizing))){'#3C3554'}else{'#111522'}))
 }
}
function Invoke-V60Nav([string]$key){
 if($script:hubBusy -or $script:job -or $key -notin 'Play','Graphics','Optimize','Metrics','Saves','Mods','Versions'){return}
 if($script:hubId -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf) -and $key -ne 'Construction'){
  $native=@{Play='Home';Graphics='Profiles';Optimize='Adaptive';Metrics='Diagnostics';Saves='Saves';Mods='Mods';Versions='Settings'}
  Select-Page $native[$key];return
 }
 if($key -eq 'Optimize'){if(!$hubUI.TabGraphics.IsEnabled -or $hubUI.TabGraphics.Visibility -ne 'Visible'){return};$script:v612Optimizing=$true;Select-Tab 'Graphics';if(Get-Command Update-V612Optimization -ErrorAction SilentlyContinue){Update-V612Optimization}}
 else{$script:v612Optimizing=$false;Select-Tab $key}
 Sync-V60Navigation
}
function Show-V60Hero {
 if(!$script:v60Images.Count){return}
 try{
  $bitmap=New-Object Windows.Media.Imaging.BitmapImage;$bitmap.BeginInit();$bitmap.CacheOption='OnLoad';$bitmap.DecodePixelWidth=1600
  $bitmap.UriSource=[Uri]::new($script:v60Images[$script:v60ImageIndex],[UriKind]::Absolute);$bitmap.EndInit();$bitmap.Freeze()
  $first=$hubView.FindName('V60Hero');$second=$hubView.FindName('V607HeroNext')
  $dots=$hubView.FindName('V607ImageDots');$dots.Text=(@(for($i=0;$i -lt $script:v60Images.Count;$i++){if($i -eq $script:v60ImageIndex){[char]0x25CF}else{[char]0x25CB}}) -join '  ')
  if(!$first.Source -or $SelfTest -or ![Windows.SystemParameters]::ClientAreaAnimation){$first.Source=$bitmap;$second.Source=$null;return}
  $second.Source=$bitmap
  $fade=[Windows.Media.Animation.DoubleAnimation]::new(0.0,0.86,[Windows.Duration]::new([TimeSpan]::FromMilliseconds(650)))
  $fade.Add_Completed({$front=$hubView.FindName('V607HeroNext');$back=$hubView.FindName('V60Hero');$back.Source=$front.Source;$front.BeginAnimation([Windows.UIElement]::OpacityProperty,$null);$front.Opacity=0;$front.Source=$null})
  $second.BeginAnimation([Windows.UIElement]::OpacityProperty,$fade)
 }catch{Write-Startup ('Image locale ignoree : '+$_.Exception.Message)}
}
function Initialize-V60Layout {
 $script:v60Nav=New-Object Windows.Controls.StackPanel;$script:v60Nav.Visibility='Collapsed'
 $script:v60NavButtons=@{}
 if($ui.NativeNavigation.Parent -is [Windows.Controls.Panel]){
  $parent=$ui.NativeNavigation.Parent;$idx=$parent.Children.IndexOf($ui.NativeNavigation);$parent.Children.Insert($idx+1,$script:v60Nav)
  foreach($spec in @(@('Play','Jouer',0xE80F),@('Graphics','Graphismes',0xE7F4),@('Optimize','Optimisations',0xE950),@('Metrics','Performances',0xE9D2),@('Saves','Progression',0xE8B7),@('Mods','Mods',0xE74C),@('Versions','Versions',0xE713))){
   $button=New-Object Windows.Controls.Button;$button.Tag=$spec[0];$button.HorizontalContentAlignment='Left';$button.BorderThickness=[Windows.Thickness]::new(0);$button.Padding=[Windows.Thickness]::new(11,10,11,10);$button.Margin=[Windows.Thickness]::new(0,0,0,4);$button.MinHeight=34
   $row=New-Object Windows.Controls.StackPanel;$row.Orientation='Horizontal';$icon=New-Object Windows.Controls.TextBlock;$icon.Text=[string][char]$spec[2];$icon.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets');$icon.Width=28;$icon.FontSize=16;$icon.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#D3C0F2');$label=New-Object Windows.Controls.TextBlock;$label.Text=Get-VIText $spec[1];$label.FontSize=13;[void]$row.Children.Add($icon);[void]$row.Children.Add($label);$button.Content=$row
   $button.Add_Click({param($sender,$eventArgs)try{Invoke-V60Nav ([string]$sender.Tag)}catch{Show-Error $_.Exception.Message}})
   [void]$script:v60Nav.Children.Add($button);$script:v60NavButtons[$spec[0]]=$button
  }
  $hubUI.WorkspacePanel.Add_IsVisibleChanged({Sync-V60Navigation})
  $ui.NativeNavigation.Add_IsVisibleChanged({Sync-V60Navigation})
  $native=New-Object Windows.Controls.Button;$native.HorizontalContentAlignment='Left';$native.Margin=[Windows.Thickness]::new(0,9,0,4);$native.Padding=[Windows.Thickness]::new(11,10,11,10);$hubUI.V60NativeUpdate=$native;Register-V60UpdateButton $native
  [void]$ui.NativeNavigation.Children.Add($native)
  $status=New-Object Windows.Controls.TextBlock;$status.TextWrapping='Wrap';$status.FontSize=12;$status.Margin=[Windows.Thickness]::new(5,0,0,6);$status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#D7C6EB');$hubUI.V60NativeStatus=$status;[void]$ui.NativeNavigation.Children.Add($status)
 }
 $script:v60Images=@(1..3|ForEach-Object {Join-Path $Base ('assets\vice-'+$_+'.jpg')}|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf})
 $script:v60ImageIndex=0;Show-V60Hero
 $next=$hubView.FindName('V60NextImage');$next.Visibility='Collapsed';$next.IsEnabled=$false
 $next.Add_Click({if($script:v60Images.Count){$script:v60ImageIndex=($script:v60ImageIndex+1)%$script:v60Images.Count;Show-V60Hero}})
 ($hubView.FindName('V60QuickPlay')).Add_Click({$id=$script:hubId;if($script:hubHealth -and !$script:hubHealth[$id].ready){$other=@('vodka','larp','minixs','amd','bogdy'|Where-Object {$script:hubHealth[$_].ready}|Select-Object -First 1);if($other.Count){$id=$other[0]}};Enter-Engine $id})
 if(!$SelfTest -and $script:v60Images.Count -gt 1){$script:v60ImageTimer=New-Object Windows.Threading.DispatcherTimer;$script:v60ImageTimer.Interval=[TimeSpan]::FromSeconds(6);$script:v60ImageTimer.Add_Tick({if($hubUI.LibraryPanel.IsVisible -and !$script:hubBusy){$script:v60ImageIndex=($script:v60ImageIndex+1)%$script:v60Images.Count;Show-V60Hero}});$script:v60ImageTimer.Start();$win.Add_Closed({$script:v60ImageTimer.Stop()})}
 $result=Join-Path $Base 'VI59-update-result.txt';if(!$SelfTest -and (Test-Path -LiteralPath $result -PathType Leaf)){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($result));Remove-Item -LiteralPath $result -Force}catch{}}
 Sync-V60Navigation
}
Initialize-V60Layout

# V59.0.4 compact studio: capability-based installation, no blind loader copying.
function Get-V604Capabilities([string]$id,[string]$runtime,[bool]$installed){
 $o=[ordered]@{runtime=$runtime;hook='';mods='';place=$false;spa=$false;scene=$false;pad=$false;message='Installe le moteur pour commencer.';sceneMessage='Scene3D non verifie.'}
 if(!$installed -or !$runtime){return [pscustomobject]$o}
 try{
  $hooks=@(foreach($rel in 'bin\ViceHook.dll','mods\ViceHook.dll','bin\mods\ViceHook.dll','ViceHook.dll','localappdata\larp\mods\ViceHook.dll','localappdata\victory\mods\ViceHook.dll'){ $p=Join-Path $runtime $rel;if(Test-V52PE $p){$p}})
  if($hooks.Count -ne 1){$o.message=if($hooks.Count){'Plusieurs ViceHook detectes : chargeur ambigu.'}else{'ViceHook x64 absent. Installe un chargeur compatible avec ce moteur.'};return [pscustomobject]$o}
  $o.hook=$hooks[0]
  $known=@(foreach($rel in 'mods','bin\mods','localappdata\larp\mods','localappdata\victory\mods'){ $d=Join-Path $runtime $rel;if(Test-Path -LiteralPath $d -PathType Container){if(@(Get-ChildItem -LiteralPath $d -Filter '*.asi' -File -ErrorAction SilentlyContinue|Where-Object {Test-V52PE $_.FullName}).Count){$d}}})
  if($known.Count -gt 1){$o.message='Plusieurs dossiers ASI possibles : installation refusee.';return [pscustomobject]$o}
  if($known.Count -eq 1){$o.mods=$known[0]}elseif($id -in 'larp','vodka'){$o.mods=Join-Path $runtime 'mods'}else{$o.message='Dossier ASI non confirme : installe un mod compatible au moteur en premier.';return [pscustomobject]$o}
  if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
  $ex=[VI53.PeExports]::Read($o.hook)
  $required=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion')
  $missing=@($required|Where-Object {$_ -cnotin $ex});if($missing.Count){$o.message='ViceHook incomplet : '+($missing -join ', ');return [pscustomobject]$o}
  $o.pad='getPadState' -cin $ex
  $o.spa=Test-V52PE (Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native\bin\VISpaLab.asi')
  $o.place=(@('spawnObject','createTexture','drawImage'|Where-Object {$_ -cnotin $ex}).Count -eq 0) -and (Test-V52PE (Join-Path $hubRoot 'v53\VIPlaceLab.asi'))
  $o.message='ViceHook et dossier ASI detectes. Compatibilite statique uniquement : test en jeu requis.'
  $hosts=@(foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){ $p=Join-Path $runtime $rel;if(Test-V52PE $p){$p}})
  if($hosts.Count -eq 1 -and 'spawnObject' -cin $ex){$he=[VI53.PeExports]::Read($hosts[0]);$o.scene=('viper_scene3d_register_glb' -cin $he -and 'viper_scene3d_submit' -cin $he -and (Test-V52PE (Join-Path $hubRoot 'v54\VISceneLab.asi')))}
  $o.sceneMessage=if($o.scene){'Scene3D disponible (test en jeu requis).'}else{'Scene3D absent ou incomplet : le jacuzzi anime ne peut pas etre charge.'}
 }catch{$o.message='Verification impossible : '+$_.Exception.Message}
 return [pscustomobject]$o
}
function Get-V604Current {
 $health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text
 Get-V604Capabilities $script:hubId $health.runtime ([bool]$health.installed)
}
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
function Update-V604Construction {
 if(!$hubView.FindName('V604Compatibility')){return}
 $t=Get-V604Current
 $busy=$script:hubBusy -or $script:job
 ($hubView.FindName('V604Compatibility')).Text=$t.message
 $f=$hubView.FindName('V604InstallFurniture');$s=$hubView.FindName('V604InstallSpa')
 $f.IsEnabled=!$busy;$s.IsEnabled=!$busy
 $f.Content=if($t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){'Meubles : Riptide installe'}elseif($t.mods -and (Test-V52PE (Join-Path $t.mods 'VIPlaceLab.asi'))){'Meubles : installer / verifier'}else{'Installer les meubles'}
 ($hubView.FindName('V604FurnitureState')).Text=if($t.place){'Catalogue natif disponible · Ctrl+Maj+B'}else{$t.message}
 ($hubView.FindName('V604SpaState')).Text=if($t.scene){'Jacuzzi anime Scene3D disponible.'}elseif($t.spa){'Spa natif disponible. '+$t.sceneMessage}else{$t.sceneMessage}
 ($hubView.FindName('V604Prepare')).IsEnabled=(!$busy -and $script:hubId -in 'larp','minixs','amd','vodka' -and !$t.hook -and [bool]$t.runtime)
 ($hubView.FindName('V604OpenMods')).IsEnabled=[bool]$t.mods
 $allowed=if($script:hubId -in 'vodka','minixs'){[bool]$hubUI.UseMod.IsChecked}else{$true}
 $keys=Get-V604Keys $script:hubId $t.runtime $allowed
 ($hubView.FindName('V604Commands')).Text=$keys
 $hubUI.V41PlayKeys.Text=$keys
}
function Install-V604Native([string]$kind){
 if($script:hubBusy -or $script:job){throw 'Operation en cours.'};Assert-Idle
 $t=Get-V604Current
 if($kind -eq 'place' -and $t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){throw 'Riptide est deja installe. Utilise son constructeur pour eviter deux menus de placement concurrents.'}
 if($kind -eq 'place' -and !$t.place){throw $t.message}
 if($kind -eq 'spa' -and !$t.spa){throw $t.message}
 if($kind -eq 'scene' -and !$t.scene){throw $t.sceneMessage}
 $plan=@()
 if($kind -eq 'place'){
  if(Test-Path -LiteralPath (Join-Path $t.mods 'VIHomeStudio.asi')){throw 'Ancien constructeur detecte. Aucun remplacement.'}
  $plan+=@{src=(Join-Path $hubRoot 'v53\VIPlaceLab.asi');dst=(Join-Path $t.mods 'VIPlaceLab.asi');keep=$false}
  for($i=0;$i -lt 9;$i++){$n='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$n));dst=(Join-Path (Split-Path -Parent $t.hook) ('VIPlaceArt\'+$n));keep=$false}}
 }elseif($kind -eq 'spa'){
  $dir=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native'
  $plan+=@{src=(Join-Path $dir 'bin\VISpaLab.asi');dst=(Join-Path $t.mods 'VISpaLab.asi');keep=$false}
  $plan+=@{src=(Join-Path $dir 'spa-native.ini');dst=(Join-Path $t.mods 'VISpaLab\spa-native.ini');keep=$true}
 }else{
  $dir=Join-Path $hubRoot 'v54'
  $plan+=@{src=(Join-Path $dir 'VISceneLab.asi');dst=(Join-Path $t.mods 'VISceneLab.asi');keep=$false}
  $plan+=@{src=(Join-Path $dir 'scene55.ini');dst=(Join-Path $t.mods 'VISceneLab\scene55.ini');keep=$true}
  for($i=0;$i -lt 24;$i++){$n='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $dir ('frames\'+$n));dst=(Join-Path $t.mods ('VISceneLab\'+$n));keep=$false}}
 }
 foreach($p in $plan){if(!(Test-Path -LiteralPath $p.src -PathType Leaf)){throw ('Fichier local absent : '+(Split-Path -Leaf $p.src))}}
 if(!(Confirm ('Installer '+$kind+' pour '+$Catalog[$script:hubId].label+' ? Mode Histoire hors ligne. Compatibilite statique seulement. Aucun fichier existant different ne sera remplace.'))){return}
 Copy-V52ModFiles $plan
 if($script:hubId -in 'vodka','minixs'){$hubUI.UseMod.IsChecked=$true;Save-Prefs}
 Update-UI;Update-V604Construction
 $hubUI.Status.Text=(Get-VIText 'Mod installe');$hubUI.LastLine.Text=(Get-VIText 'Fichiers verifies. Teste le chargement en jeu.')
}

# V59.0.5: prepare the documented loader and local plugin in one background operation.
function Get-V605Layout([string]$id,[string]$runtime){
 switch($id){
 'larp' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=''}}
 'amd' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=(Join-Path $runtime 'bin\xinput1_4.dll')}}
 'vodka' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=(Join-Path $runtime 'xinput1_4.dll')}}
 'minixs' {[pscustomobject]@{mods=(Join-Path $runtime 'localappdata\larp\mods');proxy=''}}
 default {throw 'Ce fork exige un chargeur deja valide. Aucune installation automatique forcee.'}
 }
}
function Get-V605LoaderPlan($layout,[string]$stage){
 $src=Join-Path $stage 'mods'
 $hook=Join-Path $src 'ViceHook.dll';$asi=Join-Path $src 'Kerosene.asi'
 foreach($p in $hook,$asi){if(!(Test-V52PE $p)){throw 'Archive Kerosene non reconnue.'}}
 if(!(Test-Path -LiteralPath (Join-Path $src 'Kerosene') -PathType Container)){throw 'Donnees Kerosene absentes.'}
 $plan=@(@{src=$hook;dst=(Join-Path $layout.mods 'ViceHook.dll');keep=$false},@{src=$asi;dst=(Join-Path $layout.mods 'Kerosene.asi');keep=$false})
 if($layout.proxy){$p=Join-Path $stage 'bin\xinput1_4.dll';if(!(Test-V52PE $p)){throw 'Chargeur x64 absent.'};$plan+=@{src=$p;dst=$layout.proxy;keep=$false}}
 foreach($f in Get-ChildItem -LiteralPath (Join-Path $src 'Kerosene') -File -Recurse){$rel=$f.FullName.Substring($src.Length+1);$plan+=@{src=$f.FullName;dst=(Join-Path $layout.mods $rel);keep=($f.Name -in 'settings.ini','state.ini')}}
 return $plan
}
function Invoke-V605Install([string]$id,[string]$game,[string]$kind){
 Assert-Idle
 if($kind -notin 'place','spa','loader'){throw 'Action construction invalide.'}
 $health=Get-EngineReadiness $id $game
 if(!$health.installed -or !$health.runtime){throw 'Installe ce moteur avant de continuer.'}
 $t=Get-V604Capabilities $id $health.runtime $true;$plan=@();$stage=$null
 try{
  if(!$t.hook){
   $all=@(foreach($relative in 'ViceHook.dll','bin\ViceHook.dll','mods\ViceHook.dll','bin\mods\ViceHook.dll','localappdata\larp\mods\ViceHook.dll','localappdata\victory\mods\ViceHook.dll'){if(Test-Path -LiteralPath (Join-Path $health.runtime $relative)){$relative};if(Test-Path -LiteralPath (Join-Path $health.runtime ($relative+'.disabled'))){$relative+'.disabled'}})
   if($all.Count){throw 'ViceHook present mais ambigu, desactive ou incompatible. Aucun remplacement.'}
   $layout=Get-V605Layout $id $health.runtime
   if($id -eq 'larp' -and $health.version -notmatch '^v?1\.[3-9]\.') {throw 'Version LarpCity native non confirmee. Utilise Installer Riptide dans les options avancees.'}
   $release=[pscustomobject]@{name='Kerosene-0.10.2-alpha-larp.zip';url='https://github.com/ACDevkit/Kerosene/releases/download/v0.10.2-alpha/Kerosene-0.10.2-alpha-larp.zip';hash='09f676c91e06bfd9a51e638588f7f458307cdb94a07adc0d8b2ce0551d1b7c2b';size=3977108}
   Write-Host 'Preparation du chargeur officiel Kerosene 0.10.2.'
   $zip=Fetch-Asset $release;$stage=Join-Path $Hub ('.home-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;Expand-Safe $zip $stage
   $plan+=@(Get-V605LoaderPlan $layout $stage);$t.hook=Join-Path $stage 'mods\ViceHook.dll';$t.mods=$layout.mods;$hookDestination=Join-Path $layout.mods 'ViceHook.dll'
  }else{if(!$t.mods){throw $t.message};$hookDestination=$t.hook}
  if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
  $ex=[VI53.PeExports]::Read($t.hook)
  $required=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion')
  if($kind -eq 'place'){$required+=@('spawnObject','createTexture','drawImage')}
  $missing=@($required|Where-Object {$_ -cnotin $ex});if($missing.Count){throw ('ViceHook incomplet : '+($missing -join ', '))}
  if($kind -eq 'place'){
   foreach($n in 'Riptide.asi','VIHomeStudio.asi'){if(Test-Path -LiteralPath (Join-Path $t.mods $n)){throw ('Constructeur deja present : '+$n+'. Aucun doublon installe.')}}
   $src=Join-Path $hubRoot 'v53\VIPlaceLab.asi';if(!(Test-V52PE $src)){throw 'Plugin meubles x64 absent.'}
   $plan+=@{src=$src;dst=(Join-Path $t.mods 'VIPlaceLab.asi');keep=$false}
   for($i=0;$i -lt 9;$i++){$n='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$n));dst=(Join-Path (Split-Path -Parent $hookDestination) ('VIPlaceArt\'+$n));keep=$false}}
  }elseif($kind -eq 'spa'){
   $hosts=@(foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){$p=Join-Path $health.runtime $rel;if(Test-V52PE $p){$p}})
   $scene=$false
   if($hosts.Count -eq 1 -and 'spawnObject' -cin $ex){try{$he=[VI53.PeExports]::Read($hosts[0]);$scene='viper_scene3d_register_glb' -cin $he -and 'viper_scene3d_submit' -cin $he}catch{}}
   if($scene){
    $dir=Join-Path $hubRoot 'v54';$src=Join-Path $dir 'VISceneLab.asi';if(!(Test-V52PE $src)){throw 'Plugin Scene3D absent.'}
    $plan+=@{src=$src;dst=(Join-Path $t.mods 'VISceneLab.asi');keep=$false};$plan+=@{src=(Join-Path $dir 'scene55.ini');dst=(Join-Path $t.mods 'VISceneLab\scene55.ini');keep=$true}
    for($i=0;$i -lt 24;$i++){$n='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $dir ('frames\'+$n));dst=(Join-Path $t.mods ('VISceneLab\'+$n));keep=$false}}
    Write-Host 'Scene3D disponible : jacuzzi anime experimental.'
   }else{
    $dir=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native';$src=Join-Path $dir 'bin\VISpaLab.asi';if(!(Test-V52PE $src)){throw 'Spa natif x64 absent.'}
    $plan+=@{src=$src;dst=(Join-Path $t.mods 'VISpaLab.asi');keep=$false};$plan+=@{src=(Join-Path $dir 'spa-native.ini');dst=(Join-Path $t.mods 'VISpaLab\spa-native.ini');keep=$true}
    Write-Host 'Scene3D absent : spa natif pour les jacuzzis existants (pas de nouveau GLB).'
   }
  }
  foreach($p in $plan){if(!(Test-Path -LiteralPath $p.src -PathType Leaf)){throw ('Fichier absent : '+(Split-Path -Leaf $p.src))}}
  Assert-Idle;if($plan.Count){Copy-V52ModFiles $plan}
  Write-Host 'Installation terminee. Compatibilite sur disque verifiee. Test en jeu requis.'
 }finally{if($stage -and (Test-Path -LiteralPath $stage)){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function New-V605Worker {
 $dir=Join-Path $Hub 'operations';Ensure-Dir $dir
 $path=Join-Path $dir ('home-worker-'+[guid]::NewGuid().ToString('N')+'.ps1')
 $src=@'
param([Parameter(Mandatory=$true)][string]$Request)
$ErrorActionPreference='Stop'
try{
 $hubRoot=Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'VI Studio'
 . (Join-Path $hubRoot 'core.ps1')
 $q=Read-Json $Request
'@
 foreach($n in 'Get-V604Capabilities','Get-V605Layout','Get-V605LoaderPlan','Invoke-V605Install'){$definition=(Get-Command $n -CommandType Function).Definition;$src+=[Environment]::NewLine+"function $n {"+$definition+[Environment]::NewLine+"}"}
 $src+=[Environment]::NewLine+@'
 if($q.action -notin 'home-place','home-spa','home-loader'){throw 'Action non autorisee.'}
 Invoke-V605Install $q.id $q.game ($q.action.Substring(5))
 exit 0
}catch{Write-Host ('ERREUR : '+$_.Exception.Message);exit 1}
finally{Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue}
'@
 [IO.File]::WriteAllText($path,$src,[Text.UTF8Encoding]::new($true))
 return $path
}
function Start-V605Install([string]$kind){
 if($script:hubBusy -or $script:job){return}
 $health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$health.installed){throw 'Installe le moteur avant le mod.'}
 $t=Get-V604Current
 if($kind -eq 'place' -and $t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){$hubUI.LastLine.Text='Riptide deja installe : voir les commandes.';return}
 if(!(Confirm ('Installer '+$(switch($kind){'place'{'les meubles'};'spa'{'le spa compatible'};default{'le chargeur'}})+' sur '+$Catalog[$script:hubId].label+' ? Si necessaire, Kerosene officiel sera telecharge. Aucun fichier different ne sera remplace. Mode Histoire hors ligne, test en jeu requis.'))){return}
 Start-Task ('home-'+$kind) ('Home Studio : '+$kind)
}

function Initialize-V604Construction {
 ($hubView.FindName('V604Refresh')).Add_Click({try{Update-UI;Update-V604Construction}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604Guide')).Add_Click({try{Update-V604Construction}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604OpenMods')).Add_Click({try{$t=Get-V604Current;if($t.mods){Open-Location $t.mods}}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604Prepare')).Add_Click({try{Start-V605Install 'loader'}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604InstallFurniture')).Add_Click({try{Start-V605Install 'place'}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604InstallSpa')).Add_Click({try{Start-V605Install 'spa'}catch{Show-Error $_.Exception.Message}})
}
function Sync-V604EngineImage {
 $image=$hubView.FindName('V604EngineHero');if(!$image -or !$script:v60Images.Count){return}
 $index=@{larp=0;minixs=1;amd=2;bogdy=1;vodka=2}[$script:hubId]%$script:v60Images.Count
 if($script:v604ImageIndex -eq $index -and $image.Source){return}
 try{$bitmap=New-Object Windows.Media.Imaging.BitmapImage;$bitmap.BeginInit();$bitmap.CacheOption='OnLoad';$bitmap.DecodePixelWidth=1200;$bitmap.UriSource=[Uri]::new($script:v60Images[$index],[UriKind]::Absolute);$bitmap.EndInit();$bitmap.Freeze();$image.Source=$bitmap;$script:v604ImageIndex=$index}catch{Write-Startup ('Engine image : '+$_.Exception.Message)}
}
# Construction bindings intentionally not initialized.

# V59.0.6: copy progression between Larp-based engines. No live shared saves.
function Get-V606SaveRoot([string]$id){
 if($id -eq 'larp'){return (Join-Path $Base 'Larp\data\7952987A')}
 if($id -notin 'minixs','amd','vodka'){throw 'Format de sauvegarde non valide pour ce moteur.'}
 $st=Engine-State $id;if(!$st){throw 'Moteur non installe.'}
 $runtime=Engine-Runtime $id $st
 if(!(Validate-Runtime $id $runtime)){throw 'Runtime non reconnu.'}
 return (Join-Path $runtime 'data\7952987A')
}
function Get-V606Sources([string]$destination){
 foreach($id in 'larp','minixs','amd','vodka'){
  if($id -eq $destination){continue}
  try{$p=Get-V606SaveRoot $id;if((Test-Path -LiteralPath (Join-Path $p 'saves') -PathType Container) -and (Test-Path -LiteralPath (Join-Path $p 'storage') -PathType Container) -and @(Get-ChildItem -LiteralPath (Join-Path $p 'saves') -File -Recurse -Force -ErrorAction Stop).Count){[pscustomobject]@{Id=$id;Label=$Catalog[$id].label;Path=$p}}}catch{}
 }
}
function Get-V606TreeHashes([string]$path){
 $m=@{};if(!(Test-Path -LiteralPath $path -PathType Container)){throw 'Dossier de progression absent.'}
 Assert-PlainTree $path
 foreach($f in Get-ChildItem -LiteralPath $path -File -Recurse -Force){$relative=$f.FullName.Substring($path.Length+1);$m[$relative]=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash}
 return ,$m
}
function Copy-V606Progress([string]$source,[string]$destination,[bool]$replace=$false){
 Assert-Idle
 $source=[IO.Path]::GetFullPath($source);$destination=[IO.Path]::GetFullPath($destination)
 if($source -ieq $destination){throw 'Source et destination identiques.'}
 foreach($root in $source,$destination){$p=[IO.DirectoryInfo]::new($root);while($p){if($p.Exists -and ($p.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Lien de sauvegarde refuse.'};$p=$p.Parent}}
 $names=@('saves','storage');foreach($n in $names){$p=Join-Path $source $n;if(!(Test-Path -LiteralPath $p -PathType Container)){throw "Source incomplete : $n"};Assert-PlainTree $p}
 if(!(Get-V606TreeHashes (Join-Path $source 'saves')).Count){throw 'Aucune sauvegarde source.'}
 Ensure-Dir $destination
 $stage=Join-Path $destination ('.import-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage
 $backup=Join-Path $destination ('VI-progression-backup-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $moved=@();$installed=@()
 try{
  foreach($n in $names){
   $from=Join-Path $source $n;$to=Join-Path $stage $n;$old=Join-Path $destination $n
   if(Test-Path -LiteralPath $old){if(!(Test-Path -LiteralPath $old -PathType Container)){throw 'Destination non standard.'};Assert-PlainTree $old;if(!$replace -and @(Get-ChildItem -LiteralPath $old -Force).Count){throw 'Progression cible existante : autorisation de sauvegarde/remplacement requise.'}}
   $before=Get-V606TreeHashes $from;Copy-Item -LiteralPath $from -Destination $to -Recurse -Force;$after=Get-V606TreeHashes $to
   if($before.Count -ne $after.Count){throw 'Copie incomplete.'};foreach($k in $before.Keys){if($before[$k] -ne $after[$k]){throw 'Empreinte de copie incorrecte.'}}
  }
  Assert-Idle
  Ensure-Dir $backup
  foreach($n in $names){$old=Join-Path $destination $n;if(Test-Path -LiteralPath $old){Move-Item -LiteralPath $old -Destination (Join-Path $backup $n);$moved+= $n}}
  foreach($n in $names){Move-Item -LiteralPath (Join-Path $stage $n) -Destination (Join-Path $destination $n);$installed+= $n}
  Write-Host ('Progression importee. Ancienne progression conservee : '+$backup)
 }catch{
  foreach($n in $installed){Move-Item -LiteralPath (Join-Path $destination $n) -Destination (Join-Path $stage $n)}
  foreach($n in $moved){Move-Item -LiteralPath (Join-Path $backup $n) -Destination (Join-Path $destination $n)}
  throw
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Update-V606Saves {
 if(!$hubView.FindName('V606Source') -or !$script:hubWorkspace){return}
 $id=$script:hubId;$combo=$hubView.FindName('V606Source');$button=$hubView.FindName('V606Import')
 if($script:hubTab -ne 'Saves'){return}
 $combo.Items.Clear();$script:v606Sources=@()
 if($id -notin 'minixs','amd','vodka'){$button.IsEnabled=$false;return}
 try{$dest=Get-V606SaveRoot $id;$script:v606Sources=@(Get-V606Sources $id);foreach($s in $script:v606Sources){[void]$combo.Items.Add($s.Label)};if($combo.Items.Count){$combo.SelectedIndex=0};$button.IsEnabled=(!$script:hubBusy -and !$script:job -and $combo.Items.Count -gt 0);$hubUI.SaveHint.Text='Choisis une progression existante. La copie est independante ; toute progression cible est sauvegardee.'}catch{$button.IsEnabled=$false;$hubUI.SaveHint.Text=$_.Exception.Message}
}
function Initialize-V606Saves {
 $button=$hubView.FindName('V606Import')
 $button.Add_Click({try{
  if($script:hubBusy -or $script:job){return};$combo=$hubView.FindName('V606Source');if($combo.SelectedIndex -lt 0){return}
  $src=$script:v606Sources[$combo.SelectedIndex];$dest=Get-V606SaveRoot $script:hubId
  $exists=@(foreach($n in 'saves','storage'){$p=Join-Path $dest $n;if(Test-Path -LiteralPath $p){$p}}).Count -gt 0
  if(!(Confirm ('Importer '+$src.Label+' vers '+$Catalog[$script:hubId].label+' ? '+$(if($exists){'La progression deja presente sera sauvegardee avant remplacement.'}else{'Aucun fichier source modifie.'})))){return}
  Copy-V606Progress $src.Path $dest $exists;Update-UI;Update-V606Saves;$hubUI.LastLine.Text='Progression importee. Ancienne copie conservee dans le dossier du moteur.'
 }catch{Show-Error $_.Exception.Message}})
}
Initialize-V606Saves
if(!$SelfTest){$script:v607Refresh=New-Object Windows.Threading.DispatcherTimer;$script:v607Refresh.Interval=[TimeSpan]::FromSeconds(3);$script:v607Refresh.Add_Tick({$script:v607Refresh.Interval=[TimeSpan]::FromMinutes(10);Start-V607Check});$script:v607Refresh.Start();$win.Add_Closed({$script:v607Refresh.Stop();if($script:v607CheckPoll){$script:v607CheckPoll.Stop()}})}


# V59.0.8: engine-specific presets and local progression exchange.
function Get-V608Presets([string]$id){
 switch($id){
  'minixs'{
   @(
    [pscustomobject]@{name='Fluidite';profile='Action';console='Series S';hint='MiniXS : Action + Series S. Priorite a la fluidite ; FPS non garantis.'}
    [pscustomobject]@{name='Equilibre';profile='Equilibre';console='Series S';hint='MiniXS : Equilibre + Series S. Bon point de depart.'}
    [pscustomobject]@{name='Qualite intelligente';profile='Smart Quality';console='Series S';hint='MiniXS : Smart Quality + Series S.'}
    [pscustomobject]@{name='Cinema';profile='Cinema';console='Series X';hint='MiniXS : Cinema + Series X. Charge GPU/VRAM plus importante.'}
    [pscustomobject]@{name='Ultra HD';profile='Ultra HD';console='Series X';hint='MiniXS : Ultra HD + Series X. Tester la stabilite.'}
    [pscustomobject]@{name='Auto Intelligence';profile='Auto Intelligence';console='Series S';hint='MiniXS : comparaison des sessions existantes. Aucun FPS garanti.'}
   )
  }
  'amd'{
   @([pscustomobject]@{name='Fluidite / Series S';console='Series S';hint='Mode Series S applique au lancement. Ajuste ensuite les options dans le panneau natif AMD.'},[pscustomobject]@{name='Qualite / Series X';console='Series X';hint='Mode Series X applique au lancement. Verifie la VRAM et ajuste les options natives.'})
  }
  'vodka'{
   @([pscustomobject]@{name='Fluidite / Series S';console='Series S';hint='Mode Series S applique au lancement. Reglages detailles dans F10 en jeu.'},[pscustomobject]@{name='Qualite / Series X';console='Series X';hint='Mode Series X applique au lancement. Ajuste la resolution et les options natives dans F10.'})
  }
  'larp'{[pscustomobject]@{name='Profils NVIDIA natifs';hint='Les profils LarpCity sont geres dans son panneau Graphismes existant.'}}
  'bogdy'{[pscustomobject]@{name='Radeon / configuration native';hint='Compatibilite et format de configuration non valides. Aucun preset ne sera injecte.'}}
 }
}
function Update-V608Presets {
 $c=$hubView.FindName('V608Preset');if(!$c){return}
 $script:v608Presets=@(Get-V608Presets $script:hubId);$c.Items.Clear()
 foreach($p in $script:v608Presets){[void]$c.Items.Add($p.name)}
 ($hubView.FindName('V608PresetTitle')).Text=$Catalog[$script:hubId].label+' / Profils graphiques'
 ($hubView.FindName('V608PresetState')).Text=''
 $matching=@($script:v608Presets|Where-Object {$_.console -eq [string]$hubUI.ConsoleMode.SelectedItem.Content -and (!$_.profile -or $_.profile -eq [string]$hubUI.Profile.SelectedItem.Content)}|Select-Object -First 1);$c.SelectedIndex=if($matching.Count){$c.Items.IndexOf($matching[0].name)}else{0}
}
function Invoke-V608Preset($p){
 if(!$p -or $script:hubBusy -or $script:job){return}
 if($script:hubId -eq 'larp'){Open-Legacy 'Profiles';return}
 if($script:hubId -notin 'minixs','amd','vodka'){throw 'Configuration native non validee pour ce moteur.'}
 $profile=$null
 if($script:hubId -eq 'minixs'){
  $profile=$hubUI.Profile.Items|Where-Object {$_.Content -ceq $p.profile}|Select-Object -First 1
  if(!$profile){throw 'Profil MiniXS inconnu.'}
 }
 $console=$hubUI.ConsoleMode.Items|Where-Object {$_.Content -ceq $p.console}|Select-Object -First 1
 if(!$console){throw 'Mode console inconnu.'}
 $script:hubLoading=$true
 try{if($profile){$hubUI.Profile.SelectedItem=$profile};$hubUI.ConsoleMode.SelectedItem=$console}finally{$script:hubLoading=$false}
 Update-Plan;Save-Prefs;Update-Workspace
 ($hubView.FindName('V608PresetState')).Text='Profil enregistre pour ce moteur. Effectif au prochain lancement.'
}
function Assert-V608SavePath([string]$path){
 $p=[IO.DirectoryInfo]::new([IO.Path]::GetFullPath($path))
 while($p){if($p.Exists -and ($p.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Lien de progression refuse.'};$p=$p.Parent}
}
function Export-V608Progress([string]$source,[string]$zip){
 Assert-Idle;Assert-V608SavePath $source
 if(Test-Path -LiteralPath $zip){throw 'Choisis un nouveau nom de fichier ZIP.'}
 $target=[IO.Path]::GetFullPath($zip);Assert-V608SavePath (Split-Path -Parent $target)
 $temp=$target+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
 Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
 try{
  $before=@{};foreach($n in 'saves','storage'){$before[$n]=Get-V606TreeHashes (Join-Path $source $n)}
  if(!$before['saves'].Count){throw 'Aucune progression a exporter.'}
  $arc=[IO.Compression.ZipFile]::Open($temp,[IO.Compression.ZipArchiveMode]::Create)
  try{foreach($n in 'saves','storage'){
   [void]$arc.CreateEntry($n+'/')
   foreach($key in $before[$n].Keys){$file=Join-Path (Join-Path $source $n) $key;[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,$file,($n+'/'+$key.Replace('\','/')),[IO.Compression.CompressionLevel]::Optimal)}
  }}finally{$arc.Dispose()}
  # Verify the exact archived bytes against the original hashes, then check the source did not change.
  $arc=[IO.Compression.ZipFile]::OpenRead($temp)
  try{foreach($n in 'saves','storage'){
   $after=Get-V606TreeHashes (Join-Path $source $n)
   if($before[$n].Count -ne $after.Count){throw 'Progression modifiee pendant la copie.'}
   foreach($key in $before[$n].Keys){
    if($before[$n][$key] -ne $after[$key]){throw 'Progression modifiee pendant la copie.'}
    $entry=$arc.GetEntry($n+'/'+$key.Replace('\','/'));if(!$entry){throw 'Fichier absent du ZIP.'}
    $stream=$entry.Open();$sha=[Security.Cryptography.SHA256]::Create()
    try{$hash=([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','')}finally{$sha.Dispose();$stream.Dispose()}
    if($hash -ne $before[$n][$key]){throw 'Verification ZIP incorrecte.'}
   }
  }}finally{$arc.Dispose()}
  Assert-Idle;[IO.File]::Move($temp,$target)
 }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}}
}
function Import-V608Progress([string]$zip,[string]$destination,[bool]$replace=$false){
 Assert-Idle;Assert-V608SavePath $destination
 Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
 $stage=Join-Path ([IO.Path]::GetTempPath()) ('VI-progress-'+[guid]::NewGuid().ToString('N'))
 Ensure-Dir $stage
 try{
  $arc=[IO.Compression.ZipFile]::OpenRead($zip);$seen=@{};[long]$total=0
  try{
   if($arc.Entries.Count -gt 10000){throw 'Trop de fichiers.'}
   foreach($entry in $arc.Entries){
    $name=$entry.FullName
    if($name -cnotmatch '^(saves|storage)/' -or $name.Contains('\') -or $name.Contains(':')){throw 'Entree ZIP refusee.'}
    $parts=$name.TrimEnd('/').Split('/')
    foreach($part in $parts){if(!$part -or $part -in '.','..' -or $part.EndsWith('.') -or $part.EndsWith(' ') -or $part.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $part -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)'){throw 'Nom ZIP interdit.'}}
    $relative=$name.TrimEnd('/').Replace('/','\');if($seen.ContainsKey($relative)){throw 'Entree ZIP en double.'};$seen[$relative]=$true
    $path=[IO.Path]::GetFullPath((Join-Path $stage $relative))
    if(!$path.StartsWith($stage+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Chemin ZIP hors dossier.'}
    $total+=$entry.Length;if($total -gt 512MB){throw 'Progression trop volumineuse.'}
    if($name.EndsWith('/')){Ensure-Dir $path;continue}
    if($parts.Count -lt 2){throw 'Fichier ZIP hors progression.'}
    Ensure-Dir (Split-Path -Parent $path)
    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$path,$false)
   }
  }finally{$arc.Dispose()}
  Copy-V606Progress $stage $destination $replace
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Initialize-V608Share {
 $c=$hubView.FindName('V608Preset')
 $c.Add_SelectionChanged({
  $i=$hubView.FindName('V608Preset').SelectedIndex
  ($hubView.FindName('V608Apply')).IsEnabled=($i -ge 0 -and $script:hubId -ne 'bogdy' -and !$script:hubBusy -and !$script:job)
  if($i -ge 0 -and $i -lt $script:v608Presets.Count){($hubView.FindName('V608PresetHint')).Text=$script:v608Presets[$i].hint}
 })
 $hubView.FindName('V608Apply').Add_Click({try{$i=$hubView.FindName('V608Preset').SelectedIndex;if($i -ge 0){Invoke-V608Preset $script:v608Presets[$i]}}catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Publisher').Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Game').Add_Click({try{
  if($script:hubBusy -or $script:job){return}
  $hubUI.Browse.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
  ($hubView.FindName('V608GameState')).Text=if(Test-Path -LiteralPath $hubUI.GamePath.Text -PathType Leaf){'Installation locale selectionnee. Verifie la compatibilite du moteur.'}else{'Aucune installation valide selectionnee.'}
 }catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608LarpGraphics').Add_Click({if($script:hubBusy -or $script:job){return};if(Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf){Save-EnginePrefs;$script:hubId='larp';Load-EnginePrefs;Save-Prefs;Open-Legacy 'Profiles'}else{Enter-Engine 'larp'}})
 $hubView.FindName('V608BogdyInfo').Add_Click({if($script:hubBusy -or $script:job){return};[void][Windows.MessageBox]::Show($win,'Bogdy : Radeon requise. Utilise ses reglages natifs et commence par les valeurs par defaut. Aucun profil automatique valide.','Profils Bogdy','OK','Information')})
 $hubView.FindName('V608Export').Add_Click({try{
  if($script:hubBusy -or $script:job){return};$id=@('larp','minixs','amd','vodka')[$hubView.FindName('V608SaveEngine').SelectedIndex]
  $source=Get-V606SaveRoot $id
  if(!(Confirm 'Ferme le jeu avant de continuer. Ce ZIP contient les donnees de progression, potentiellement personnelles. Partage-le uniquement avec ton collegue. Continuer ?')){return}
  $d=New-Object Microsoft.Win32.SaveFileDialog;$d.Filter='Progression ZIP (*.zip)|*.zip';$d.FileName='VI-Progression-'+$id+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.zip'
  if($d.ShowDialog($win)){Export-V608Progress $source $d.FileName;($hubView.FindName('V608SaveStatus')).Text='ZIP verifie et cree : '+$d.FileName}
 }catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Import').Add_Click({try{
  if($script:hubBusy -or $script:job){return};$id=@('larp','minixs','amd','vodka')[$hubView.FindName('V608SaveEngine').SelectedIndex]
  $dest=Get-V606SaveRoot $id;$d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Progression ZIP (*.zip)|*.zip'
  if(!$d.ShowDialog($win)){return}
  if(!(Confirm 'Ferme le jeu. Importe uniquement une progression autorisee, compatible avec ce moteur. Une ancienne progression sera sauvegardee avant remplacement. Continuer ?')){return}
  Import-V608Progress $d.FileName $dest $true;Update-UI;($hubView.FindName('V608SaveStatus')).Text='Import termine ; progression precedente conservee dans le dossier du moteur.'
 }catch{Show-Error $_.Exception.Message}})
}
Initialize-V608Share

# V59.0.9: safe share cards and notification dashboard.
function Convert-V609Profile([string]$json){
 if([Text.Encoding]::UTF8.GetByteCount($json) -gt 4096){throw 'Profil trop volumineux.'}
 $o=ConvertFrom-Json -InputObject $json -ErrorAction Stop
 if($o -is [array] -or $null -eq $o -or $o.schema -ne 1 -or $o.kind -cne 'vistudio-profile'){throw 'Format de profil inconnu.'}
 foreach($prop in $o.PSObject.Properties.Name){if($prop -cnotin 'schema','kind','engine','console','profile'){throw 'Champ non autorise.'}}
 if($o.engine -cnotin 'minixs','amd','vodka' -or $o.console -cnotin 'Series S','Series X'){throw 'Moteur ou mode non pris en charge.'}
 if($o.engine -eq 'minixs' -and $o.profile -cnotin 'Cinema','Ultra HD','Smart Quality','Equilibre','Action','Auto Intelligence'){throw 'Profil MiniXS inconnu.'}
 if($o.engine -ne 'minixs' -and $o.profile){throw 'Profil natif non portable.'}
 return [pscustomobject]@{schema=1;kind='vistudio-profile';engine=[string]$o.engine;console=[string]$o.console;profile=if($o.engine -eq 'minixs'){[string]$o.profile}else{''}}
}
function New-V609Profile([string]$id,[string]$console,[string]$profile){
 if($id -ne 'minixs'){$profile=''}
 $json=[ordered]@{schema=1;kind='vistudio-profile';engine=$id;console=$console;profile=$profile}|ConvertTo-Json -Compress
 return (Convert-V609Profile $json)
}
function Get-V609CurrentProfile([string]$id){
 Save-EnginePrefs
 $v=$script:hubEnginePrefs[$id]
 if(!$v){throw 'Ouvre le moteur et choisis ses reglages avant de partager.'}
 return New-V609Profile $id ([string]$v.console) ([string]$v.profile)
}
function Show-V609Share {
 if($script:hubBusy -or $script:job){return}
 $id=$script:hubId
 if($id -notin 'minixs','amd','vodka'){throw 'Les reglages natifs de LarpCity et Bogdy ne sont pas encore portables. Partage uniquement les profils launcher MiniXS, AMD ou Vodka.'}
 $o=Get-V609CurrentProfile $id
 $d=New-Object Microsoft.Win32.SaveFileDialog;$d.Filter='Profil VIStudio (*.json)|*.json';$d.FileName='VI-Profil-'+$id+'.json'
 if($d.ShowDialog($win)){[IO.File]::WriteAllText($d.FileName,($o|ConvertTo-Json),[Text.UTF8Encoding]::new($false));$hubUI.Status.Text=(Get-VIText 'Profil exporte')}
}
function Import-V609Profile($o){
 if($script:hubBusy -or $script:job){return}
 Assert-Idle
 if(!(Confirm ('Appliquer le profil '+$o.engine+' / '+$o.console+' '+$o.profile+' ? Les mods, fichiers du jeu et sauvegardes ne sont pas modifies.'))){return}
 Save-EnginePrefs
 $prior=$script:hubEnginePrefs[$o.engine]
 $script:hubEnginePrefs[$o.engine]=[ordered]@{profile=if($o.profile){$o.profile}else{'Smart Quality'};console=$o.console;scene=if($prior -and $prior.scene){$prior.scene}else{'Ville - parcours A'};mod=if($prior){[bool]$prior.mod}else{$false}}
 $script:hubId=$o.engine;Load-EnginePrefs;Save-Prefs;$script:hubWorkspace=$true;Update-UI;Select-Tab 'Play'
 $hubUI.Status.Text=(Get-VIText 'Profil importe. Verifie la compatibilite avec ton PC.')
}
function Show-V609Import {
 if($script:hubBusy -or $script:job){return}
 $d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Profil VIStudio (*.json)|*.json'
 if($d.ShowDialog($win)){if((Get-Item -LiteralPath $d.FileName).Length -gt 4096){throw 'Profil trop volumineux.'};Import-V609Profile (Convert-V609Profile ([IO.File]::ReadAllText($d.FileName)))}
}
function Get-V609Updates($releases,$health){
 $result=@()
 foreach($id in 'vodka','larp','minixs','amd','bogdy'){
  $h=$health[$id];$r=$releases|Where-Object {$_.id -eq $id}|Select-Object -First 1
  if($h -and $h.installed -and $r -and (Version-Rank $h.version) -and (Version-Rank $r.stable) -gt (Version-Rank $h.version)){$result+=("$id : "+$h.version+' -> '+$r.stable)}
 }
 $mod=$releases|Where-Object {$_.id -eq 'mod'}|Select-Object -First 1
 if($mod){foreach($id in 'minixs','amd'){
  if($health[$id] -and $health[$id].installed){try{$m=Get-EngineModStatus $id;if($m -and $m.present -and (Version-Rank $m.version) -and (Version-Rank $mod.stable) -gt (Version-Rank $m.version)){$result+=("Menyoo ($id) : "+$m.version+' -> '+$mod.stable)}}catch{}}
 }}
 return $result
}

function Show-V614UpdateNotice($items,[string]$version){
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="650" Height="520" MinHeight="440" Background="#111720" Foreground="#EDF2F9" WindowStyle="None" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" FontSize="14"><Window.Resources><Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="TextWrapping" Value="Wrap"/></Style><Style TargetType="Button"><Setter Property="Foreground" Value="#EFF5FA"/><Setter Property="Background" Value="#382641"/><Setter Property="Padding" Value="15,10"/><Setter Property="Margin" Value="0,0,8,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".83"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#2B1E39"/><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="BorderBrush" Value="#62446B"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style></Window.Resources><Grid Margin="25"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><DockPanel><Button x:Name="LaterTop" Content="✕" DockPanel.Dock="Right" Padding="12,7"/><StackPanel><TextBlock Text="VI STUDIO  /  UPDATE CENTER" Foreground="#91E2D1" FontSize="11" FontWeight="Bold"/><TextBlock Text="De nouvelles versions sont disponibles" FontSize="25" FontWeight="Bold" Margin="0,6,0,0"/><TextBlock Text="Choisis ce que tu souhaites mettre à jour." Foreground="#A5B8C9" Margin="0,6,0,14"/></StackPanel></DockPanel><ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto"><StackPanel><Border x:Name="AppPanel" Background="#233B44" CornerRadius="13" Padding="16" Margin="0,0,0,9"><StackPanel><TextBlock Text="APPLICATION" Foreground="#A1E2D6" FontWeight="Bold" FontSize="11"/><TextBlock x:Name="AppVersion" FontSize="22" FontWeight="SemiBold" Margin="0,5"/><Button x:Name="App" Content="Installer VIStudio" Background="#346F66" HorizontalAlignment="Left"/></StackPanel></Border><Border x:Name="EnginePanel" Background="#243344" CornerRadius="13" Padding="16" Margin="0,0,0,9"><StackPanel><TextBlock Text="MOTEURS" Foreground="#ADCFF1" FontWeight="Bold"/><TextBlock x:Name="EngineList" Margin="0,6"/></StackPanel></Border><Border x:Name="ModPanel" Background="#302B43" CornerRadius="13" Padding="16"><StackPanel><TextBlock Text="MODS" Foreground="#D4B9F4" FontWeight="Bold"/><TextBlock x:Name="ModList" Margin="0,6"/></StackPanel></Border></StackPanel></ScrollViewer><WrapPanel Grid.Row="2" HorizontalAlignment="Right" Margin="0,12,0,0"><Button x:Name="Details" Content="Voir la bibliothèque" Background="#346F66"/><Button x:Name="Later" Content="Plus tard"/></WrapPanel></Grid></Window>
'@))
 $d.Owner=$win;$choice=@{value='later'}
 $eng=@($items|Where-Object {$_ -notmatch '^Menyoo'});$mods=@($items|Where-Object {$_ -match '^Menyoo'})
 $d.FindName('AppPanel').Visibility=if($version){'Visible'}else{'Collapsed'};$d.FindName('AppVersion').Text='VIStudio V'+$version
 $d.FindName('EnginePanel').Visibility=if($eng.Count){'Visible'}else{'Collapsed'};$d.FindName('EngineList').Text=$eng -join [Environment]::NewLine
 $d.FindName('ModPanel').Visibility=if($mods.Count){'Visible'}else{'Collapsed'};$d.FindName('ModList').Text=$mods -join [Environment]::NewLine
 $d.FindName('App').Add_Click({$choice.value='app';$d.Close()});$d.FindName('Details').Add_Click({$choice.value='details';$d.Close()})
 foreach($n in 'Later','LaterTop'){$d.FindName($n).Add_Click({$d.Close()})}
 $script:v614NoticeOpen=$true;try{[void]$d.ShowDialog()}finally{$script:v614NoticeOpen=$false}
 if($choice.value -eq 'app'){Open-V58Updates}elseif($choice.value -eq 'details'){Show-Library}
}

function Update-V609Dashboard($releases){
 $banner=$hubView.FindName('V609Alert');if(!$banner -or !$script:hubHealth){return}
 $items=@(Get-V609Updates $releases $script:hubHealth)
 $all=@($items);if($script:v607Available){$all=@('VIStudio V'+$script:v607Available)+$all}
 ($hubView.FindName('V609Installed')).Text=[string]@($script:hubHealth.Values|Where-Object {$_.installed}).Count
 ($hubView.FindName('V609Ready')).Text=[string]@($script:hubHealth.Values|Where-Object {$_.ready}).Count
 ($hubView.FindName('V609Count')).Text=if($script:v607Available -or $releases){[string]$all.Count}else{'—'}
 ($hubView.FindName('V609UpdateDetail')).Text=if($all.Count){'Versions detectees'}elseif($releases){'Selon le dernier controle'}else{'Versions non verifiees'}
 ($hubView.FindName('V609AlertText')).Text=$all -join '  ·  '
 ($hubView.FindName('V609InstallApp')).Visibility=if($script:v607Available){'Visible'}else{'Collapsed'}
 ($hubView.FindName('V609UpdateEngines')).Visibility=if($items.Count){'Visible'}else{'Collapsed'}
 $key=$all -join '|';$script:v609UpdateKey=$key
 $banner.Visibility=if($all.Count -and $key -ne $script:v609Dismissed){'Visible'}else{'Collapsed'}
 if(!$SelfTest -and $all.Count -and $key -ne $script:v609Notified -and !$script:hubBusy -and !$script:job -and !$script:viUpdateProcess -and $win.IsVisible -and !$script:v609ChatOpen -and !$script:v614GuideOpen -and !$script:v614NoticeOpen -and !$script:v6010AdminOpen -and !$script:v614PreviewOwner){
  $script:v609Notified=$key
  Show-V614UpdateNotice $items $script:v607Available
 }
}
function Get-V609CommunityUrl([string]$text){
 $u=$null
 if(![Uri]::TryCreate($text,[UriKind]::Absolute,[ref]$u) -or $u.Scheme -cne 'https' -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -ne '/'){throw 'Adresse HTTPS racine du serveur requise.'}
 return $u.AbsoluteUri.TrimEnd('/')
}

# V6010: full community lounge, local Windows-bound admin device and server-verified session.
function Get-V6010DevicePath {
 Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'VIStudio-Admin\device.bin'
}
function Get-V6010Device([bool]$create=$false){
 Add-Type -AssemblyName System.Security
 $path=Get-V6010DevicePath
 if(!(Test-Path -LiteralPath $path -PathType Leaf)){
  if(!$create){return}
  $dir=Split-Path -Parent $path;Ensure-Dir $dir;Assert-V608SavePath $dir
  $b=New-Object byte[] 32;$rng=[Security.Cryptography.RandomNumberGenerator]::Create()
  try{$rng.GetBytes($b)}finally{$rng.Dispose()}
  $secret=([BitConverter]::ToString($b)).Replace('-','').ToLowerInvariant()
  $encrypted=[Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($secret),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
  $fs=[IO.File]::Open($path,[IO.FileMode]::CreateNew);try{$fs.Write($encrypted,0,$encrypted.Length)}finally{$fs.Dispose()}
 }
 Assert-V608SavePath (Split-Path -Parent $path)
 $f=Get-Item -LiteralPath $path -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Cle locale invalide.'}
 $plain=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($path),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
 try{$value=[Text.Encoding]::UTF8.GetString($plain);if($value -cnotmatch '^[a-f0-9]{64}$'){throw 'Cle locale invalide.'};return $value}finally{[Array]::Clear($plain,0,$plain.Length)}
}
function Get-V6010DeviceHash([string]$secret){
 $sha=[Security.Cryptography.SHA256]::Create();try{return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($secret)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
function Invoke-V6010Api([string]$url,[string]$path,[string]$token,[string]$method='GET',$data=$null){
 $args=@{Uri=((Get-V609CommunityUrl $url)+$path);Method=$method;TimeoutSec=5;MaximumRedirection=0;ErrorAction='Stop'}
 if($token){$args.Headers=@{Authorization=('Bearer '+$token)}}
 if($null -ne $data){$args.ContentType='application/json; charset=utf-8';$args.Body=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Compress))}
 Invoke-RestMethod @args
}
function Sync-V611AdminButton {
 $exists=($script:v613AdminKnown -or (Test-Path -LiteralPath (Get-V6010DevicePath) -PathType Leaf))
 if($script:v612ChromeBar){$top=$script:v612ChromeBar.FindName('AdminTop');if($top){$top.Visibility=if($exists){'Visible'}else{'Collapsed'}}}
 $button=$hubView.FindName('V611Admin');if($button){$button.Visibility=if($exists){'Visible'}else{'Collapsed'}}
 if($script:v611NativeAdmin){$script:v611NativeAdmin.Visibility=if($exists){'Visible'}else{'Collapsed'}}
}

# V59.0.13 fixed project; public key is NOT a credential for privileged access.
function Get-V613Project { 'https://xteacriwezjievvxikuy.supabase.co' }
function Get-V613PublicKey { 'sb_publishable_3QQjlp7dmBh5PRqzEhFosg_9gqjgNnk' }
function Invoke-V613Rest([string]$path,[string]$token,[string]$method='GET',$data=$null){
 if($path -notmatch '^/(auth/v1/|rest/v1/)'){throw 'Route Supabase invalide.'}
 $headers=@{apikey=(Get-V613PublicKey)}
 if($token){$headers.Authorization='Bearer '+$token}
 $args=@{Uri=((Get-V613Project)+$path);Method=$method;Headers=$headers;TimeoutSec=10;MaximumRedirection=0;ErrorAction='Stop'}
 if($null -ne $data){$args.ContentType='application/json; charset=utf-8';$args.Body=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Depth 8 -Compress))}
 Invoke-RestMethod @args
}
function Invoke-V613Admin([string]$path,[string]$token,$data=$null){
 $device=''
 try{
  if($path -eq '/v1/admin/state'){return Invoke-V613Rest '/rest/v1/rpc/vi_admin_state' $token 'POST' @{p_device=$device}}
  if($path -eq '/v1/admin/logout'){return Invoke-V613Rest '/auth/v1/logout?scope=local' $token 'POST'}
  $action='';$payload=$data
  switch -Regex ($path){
   '^/v1/admin/catalog$' {$action='publish';break}
   '^/v1/admin/messages/([a-f0-9-]{36})$' {$action='delete_message';$payload=@{id=$Matches[1]};break}
   '^/v1/admin/catalog/([a-f0-9-]{36})$' {$action='delete_catalog';$payload=@{id=$Matches[1]};break}
   '^/v1/admin/members/([a-f0-9-]{36})$' {$action='block';$payload=@{id=$Matches[1];blocked=[bool]$data.blocked};break}
   default {throw 'Action inconnue.'}
  }
  return Invoke-V613Rest '/rest/v1/rpc/vi_admin_action' $token 'POST' @{p_device=$device;p_action=$action;p_data=$payload}
 }finally{$device=$null}
}


# Temporary owner tool. Only creates a local reviewable staging directory; never uploads or compiles.
function Get-V617PackageFiles([string]$source){
 $base=(Get-Item -LiteralPath $source -Force).FullName.TrimEnd('\')
 $required=@('VI Studio.exe','LARP-Studio.ps1','VI Studio\core.ps1','VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\Update-Studio.ps1','VI Studio\v58\Update-Core.ps1','VI Studio\v58\version.txt')
 $list=New-Object 'System.Collections.Generic.List[string]'
 $skipped=New-Object 'System.Collections.Generic.List[string]'
 $dirs=New-Object 'System.Collections.Generic.Queue[string]';$dirs.Enqueue($base)
 $deny='(?i)(^|\\)(saves?|storage|data|cache|logs?|operations|sessions?|credentials|secrets|\.git|\.env|Larp|engines|versions|mods|backups?|temp|tmp|downloads?|runtime|runtimes|game|games)(\\|$)|(^|\\)VI58-backup-|game-dir|studio\.json|settings\.json|prefs\.json|game_scarlett|password|token|secret|credential|device\.bin|guest-session|\.torrent$|\.magnet$'
 while($dirs.Count){
  $dir=$dirs.Dequeue()
  foreach($item in Get-ChildItem -LiteralPath $dir -Force){
   $rel=$item.FullName.Substring($base.Length+1)
   if($item.Attributes -band [IO.FileAttributes]::ReparsePoint -or $rel -match $deny -or $item.Name.StartsWith('.')){continue}
   if($item.PSIsContainer){
    if($rel -match '^(VI Studio|assets|resources|icons|images)(\\|$)'){$dirs.Enqueue($item.FullName)}
    continue
   }
   if($rel -match '[:{}";*?]' -or $item.Length -gt 20MB){$skipped.Add($rel);continue}
   $ext=$item.Extension.ToLowerInvariant()
   $allowed=$rel -in $required -or (
    ($rel -match '^(VI Studio|assets|resources|icons|images)\\') -and
    $ext -in '.ps1','.psm1','.psd1','.xaml','.cs','.inc','.cmd','.bat','.ico','.png','.jpg','.jpeg','.webp','.svg','.ttf','.otf','.md','.txt' -and
    ($ext -notin '.txt','.md' -or $item.Name -match '^(version|readme|license|licence|notice|guide)[._-]'))
   if(!$allowed){$skipped.Add($rel);continue}
   # Detect common credential assignments in text, without recording contents in the report.
   if($ext -in '.ps1','.psm1','.psd1','.cmd','.bat','.txt','.md','.xaml','.cs','.inc'){
    $raw=[IO.File]::ReadAllText($item.FullName)
    if($raw -match '(?i)sb_secret_[a-z0-9_-]+|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|(?m)^\s*[^#\r\n]*(?:password|service_role|api[_-]?secret)\s*[:=]\s*["''][^$"''\r\n]{8,}["'']'){$skipped.Add($rel);continue}
   }
   $list.Add($rel)
   if($list.Count -gt 10000){throw 'Trop de fichiers candidats.'}
  }
 }
 foreach($n in $required){if($n -cnotin $list){throw ('Fichier obligatoire absent ou exclu : '+$n)}}
 return [pscustomobject]@{files=@($list.ToArray()|Sort-Object);skipped=@($skipped.ToArray()|Sort-Object)}
}
function Export-V617Package([string]$source,[string]$destination){
 Add-Type -AssemblyName System.Drawing
 $source=(Get-Item -LiteralPath $source -Force).FullName.TrimEnd('\')
 $parent=Get-Item -LiteralPath $destination -Force
 if(!$parent.PSIsContainer){throw 'Dossier de sortie invalide.'}
 foreach($dir in @((Get-Item -LiteralPath $source),$parent)){while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien de dossier interdit.'};$dir=$dir.Parent}}
 if($parent.FullName.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or $parent.FullName -ieq $source){throw 'Choisis un dossier en dehors du launcher.'}
 $ver=(Get-Content -LiteralPath (Join-Path $source 'VI Studio\v58\version.txt') -Raw).Trim()
 if($ver -ne '59.0.22'){throw 'Version locale incorrecte : installe V59.0.22.'}
 $inventory=Get-V617PackageFiles $source
 $target=Join-Path $parent.FullName ('VIStudio-Kit-59.0.22-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $stage=Join-Path $target 'launcher';[void][IO.Directory]::CreateDirectory($stage)
 try{
  foreach($rel in $inventory.files){
   $from=Join-Path $source $rel;$to=Join-Path $stage $rel
   $f=Get-Item -LiteralPath $from -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien interdit.'}
   $dir=$f.Directory;while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien interdit.'};$dir=$dir.Parent}
   [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
   if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw 'Fichier modifie pendant la copie.'}
  }
  $inventory.files|Set-Content -LiteralPath (Join-Path $target 'Launcher-files.txt') -Encoding UTF8
  @('Fichiers non inclus automatiquement (liste de candidats a examiner).','Completer le dossier launcher et le manifeste si une dependance autorisee manque.','Ne pas ajouter jeu, moteur, sauvegarde, secret, session ou archive.')+@($inventory.skipped)|Set-Content -LiteralPath (Join-Path $target 'A-VERIFIER.txt') -Encoding UTF8
  $ico=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'));if(!$ico){throw 'Icone originale absente.'}
  $stream=[IO.File]::Create((Join-Path $target 'VIStudio.ico'));try{$ico.Save($stream)}finally{$stream.Dispose();$ico.Dispose()}
  $rows=@(foreach($rel in $inventory.files){$dir=Split-Path -Parent $rel;$dest=if($dir){'{app}\'+$dir}else{'{app}'};'Source: "launcher\'+$rel+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'})
  $iss=@('[Setup]','AppId={{D2852478-DA51-41BA-B76A-187E008CD608}','AppName=VIStudio','AppVersion=59.0.22','DefaultDirName={localappdata}\Programs\VIStudio','DefaultGroupName=VIStudio','PrivilegesRequired=lowest','WizardStyle=modern','Compression=lzma2','SolidCompression=yes','SetupIconFile=VIStudio.ico','UninstallDisplayIcon={app}\VI Studio.exe','OutputDir=output','OutputBaseFilename=VIStudio-Setup','[Languages]','Name: "french"; MessagesFile: "compiler:Languages\French.isl"','[Files]')+$rows+@('[Icons]','Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"','Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"','[Run]','Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent')
  [IO.File]::WriteAllLines((Join-Path $target 'VIStudio.iss'),[string[]]$iss,[Text.UTF8Encoding]::new($true))
  $builder=@'
# Windows PowerShell 5.1; Inno Setup 6 must already be installed.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$LauncherSource,
 [Parameter(Mandatory=$true)][string]$Manifest,
 [Parameter(Mandatory=$true)][string]$OutputZip,
 [string]$ProgressionZip,
 [string]$Compiler,
 [switch]$PublicDistribution
)
$ErrorActionPreference='Stop'
if($PublicDistribution -and $ProgressionZip){throw 'Public package cannot contain private saves.'}
Add-Type -AssemblyName System.Drawing,System.IO.Compression.FileSystem,System.IO.Compression
function Assert-NoLink([string]$p){
 $item=Get-Item -LiteralPath $p -Force
 if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}
 $dir=if($item.PSIsContainer){$item}else{$item.Directory}
 while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $($dir.FullName)"};$dir=$dir.Parent}
}
$source=(Get-Item -LiteralPath $LauncherSource).FullName.TrimEnd('\')
if(!(Test-Path -LiteralPath $source -PathType Container)){throw 'Dossier launcher invalide.'}
Assert-NoLink $source
if($PublicDistribution){$v=Join-Path $source 'VI Studio\v58\version.txt';if(!(Test-Path -LiteralPath $v -PathType Leaf) -or (Get-Content -LiteralPath $v -Raw).Trim() -ne '59.0.22'){throw 'Update the clean launcher to 59.0.22 before packaging.'}}
$output=[IO.Path]::GetFullPath($OutputZip)
if([IO.Path]::GetExtension($output) -ine '.zip' -or (Test-Path -LiteralPath $output)){throw 'Choisis un nouveau fichier ZIP.'}
Assert-NoLink (Split-Path -Parent $output)
if(!$Compiler){
 $candidates=@()
 foreach($dir in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles)){if($dir){$candidates+=Join-Path $dir 'Inno Setup 6\ISCC.exe'}}
 $Compiler=$candidates|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf}|Select-Object -First 1
}
if(!$Compiler -or !(Test-Path -LiteralPath $Compiler -PathType Leaf)){throw 'Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php, puis relance.'}
# Explicit manifest of reviewed, redistributable files only. No recursive copy of an installation.
$paths=@(Get-Content -LiteralPath $Manifest -Encoding UTF8|ForEach-Object {$_.Trim()}|Where-Object {$_ -and !$_.StartsWith('#')})
if(!$paths.Count -or $paths.Count -gt 10000){throw 'Manifeste vide ou trop grand.'}
if('VI Studio.exe' -cnotin $paths -or 'LARP-Studio.ps1' -cnotin $paths -or 'VI Studio\core.ps1' -cnotin $paths){throw 'Launcher complet manquant : VI Studio.exe, LARP-Studio.ps1 et VI Studio\core.ps1 requis.'}
if($PublicDistribution -and 'VI Studio\v58\version.txt' -cnotin $paths){throw 'Version file missing from public manifest.'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('VI-setup-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$tempZip=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 $stage=Join-Path $work 'launcher';$pack=Join-Path $work 'package'
 [void][IO.Directory]::CreateDirectory($stage);[void][IO.Directory]::CreateDirectory($pack)
 $seen=@{};$rows=New-Object 'System.Collections.Generic.List[string]'
 foreach($relative in $paths){
  if([IO.Path]::IsPathRooted($relative) -or $relative.Contains('/') -or $relative -match '[:{}";*?]' -or $relative -match '(^|\\)(\.{1,2}|)(\\|$)'){throw "Chemin non autorise : $relative"}
  if($relative -match '(?i)(^|\\)(saves|storage|data|cache|logs?|operations|sessions|credentials|secrets|\.git|\.env|Larp|engines|versions|mods)(\\|$)' -or $relative -match '(?i)(game-dir\.txt|studio\.json|settings\.json|prefs\.json|game_scarlett|\.torrent$|\.magnet$|\.rpf$|\.zip$|\.7z$|\.rar$|\.key$|\.pfx$)'){throw "Donnee personnelle, jeu, runtime ou archive exclus : $relative"}
  if($seen.ContainsKey($relative)){throw "Doublon : $relative"};$seen[$relative]=$true
  $from=[IO.Path]::GetFullPath((Join-Path $source $relative))
  if(!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $from -PathType Leaf)){throw "Fichier absent : $relative"}
  Assert-NoLink $from
  $to=Join-Path $stage $relative;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
  if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw "Copie incorrecte : $relative"}
  $parent=Split-Path -Parent $relative
  $dest=if($parent){'{app}\'+$parent}else{'{app}'}
  $rows.Add(('Source: "'+$to.Replace('{','{{')+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'))
 }
 $iconFile=Join-Path $work 'VIStudio.ico'
 $icon=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'))
 if(!$icon){throw 'Icone originale introuvable.'}
 $stream=[IO.File]::Create($iconFile);try{$icon.Save($stream)}finally{$stream.Dispose();$icon.Dispose()}
 $iss=Join-Path $work 'VIStudio.iss'
 $setup=@(
  '[Setup]',
  'AppId={{D2852478-DA51-41BA-B76A-187E008CD608}',
  'AppName=VIStudio',
  'AppVersion=59.0.22',
  'DefaultDirName={localappdata}\Programs\VIStudio',
  'DefaultGroupName=VIStudio',
  'PrivilegesRequired=lowest',
  'DisableProgramGroupPage=yes',
  'WizardStyle=modern',
  'Compression=lzma2',
  'SolidCompression=yes',
  'CloseApplications=yes',
  'RestartApplications=no',
  'UninstallDisplayIcon={app}\VI Studio.exe',
  ('SetupIconFile='+$iconFile),
  ('OutputDir='+$pack),
  'OutputBaseFilename=VIStudio-Setup',
  '[Languages]',
  'Name: "french"; MessagesFile: "compiler:Languages\French.isl"',
  '[Tasks]',
  'Name: "desktopicon"; Description: "Creer un raccourci sur le Bureau"; Flags: unchecked',
  '[Files]'
 )+@($rows.ToArray())+@(
  '[Icons]',
  'Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"',
  'Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Tasks: desktopicon',
  '[Run]',
  'Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent'
 )
 [IO.File]::WriteAllLines($iss,[string[]]$setup,[Text.UTF8Encoding]::new($true))
 & $Compiler $iss
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Compilation Inno Setup echouee.'}
 @('VIStudio - Installation Windows','1. Extrais le ZIP.','2. Lance VIStudio-Setup.exe. Ce logiciel n''est pas signe tant qu''un certificat editeur n''est pas fourni.','3. Ouvre VIStudio puis choisis une copie autorisee et compatible du jeu.','4. Si VI-Progression.zip est present, ferme le jeu, choisis le moteur compatible et utilise Importer un ZIP dans le launcher.','5. Ne publie pas la progression privee. Aucun jeu ni moteur tiers inclus.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
 if($ProgressionZip){
  Assert-NoLink $ProgressionZip
  $arc=[IO.Compression.ZipFile]::OpenRead((Get-Item -LiteralPath $ProgressionZip).FullName)
  try{
   if(!$arc.Entries.Count -or @($arc.Entries|Where-Object {$_.FullName -cnotmatch '^(saves|storage)/' -or $_.FullName -match '(^|/)\.\.(/|$)|[:\\]'}).Count){throw 'Utilise un ZIP exporte depuis VIStudio.'}
  }finally{$arc.Dispose()}
  Copy-Item -LiteralPath $ProgressionZip -Destination (Join-Path $pack 'VI-Progression.zip')
 }
 if($PublicDistribution){
  @('VIStudio - Guide rapide','1. Extrais le ZIP dans un dossier de ton choix.','2. Verifie SHA256.txt et analyse VIStudio-Setup.exe avant execution.','3. Lance le setup et ouvre VIStudio. Le logiciel est independant et non signe.','4. Dans le menu gauche, ouvre Guide d''installation. Suis les sept etapes, selectionne une copie autorisee et compatible du jeu et un moteur compatible.','5. Rejoins Community avec un pseudo.','Le jeu, les moteurs tiers et les sauvegardes ne sont pas inclus. Aucune compatibilite avec une edition officielle n''est garantie.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
  if(!(Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) -or !(Get-Command Start-MpScan -ErrorAction SilentlyContinue)){throw 'Microsoft Defender unavailable; public package not produced.'}
  $status=Get-MpComputerStatus
  if(!$status.AntivirusEnabled -or !$status.RealTimeProtectionEnabled -or $status.AntivirusSignatureAge -gt 3){throw 'Defender inactive or signatures outdated.'}
  Start-MpScan -ScanType CustomScan -ScanPath $stage -ErrorAction Stop
  Start-MpScan -ScanType CustomScan -ScanPath $pack -ErrorAction Stop
  $hits=@(Get-MpThreatDetection -ErrorAction Stop|Where-Object {($_.Resources -join ' ') -like ('*'+$work+'*')})
  if($hits.Count -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Defender detection or missing installer; publication blocked.'}
  @('Local Microsoft Defender custom scans completed without matching detections.','UTC: '+[datetime]::UtcNow.ToString('o'),'Signature: '+$status.AntivirusSignatureVersion,'No antivirus guarantees safety. Installer unsigned unless independently signed.')|Set-Content -LiteralPath (Join-Path $pack 'SECURITY.txt') -Encoding UTF8
 }
 $hashes=Get-ChildItem -LiteralPath $pack -File|ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
 $hashes|Set-Content -LiteralPath (Join-Path $pack 'SHA256.txt') -Encoding ASCII
 [IO.Compression.ZipFile]::CreateFromDirectory($pack,$tempZip)
 [IO.File]::Move($tempZip,$output)
 Write-Host "ZIP cree : $output"
}finally{if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force};if(Test-Path -LiteralPath $work){Remove-Item -LiteralPath $work -Recurse -Force}}

'@
  [IO.File]::WriteAllText((Join-Path $target 'Build-ShareInstaller.ps1'),$builder,[Text.UTF8Encoding]::new($true))
  @('@echo off','cd /d "%~dp0"','powershell.exe -NoProfile -File "%~dp0Build-ShareInstaller.ps1" -LauncherSource "%~dp0launcher" -Manifest "%~dp0Launcher-files.txt" -OutputZip "%~dp0VIStudio-59.0.22.zip" -PublicDistribution','pause')|Set-Content -LiteralPath (Join-Path $target 'Creer-Installateur-Public.cmd') -Encoding ASCII
  @('VIStudio / Kit local V59.0.22','1. Installer Inno Setup 6 depuis https://jrsoftware.org/isinfo.php.','2. Relire Launcher-files.txt, A-VERIFIER.txt et les contenus. Le manifeste est un inventaire de candidats, pas une preuve de completude ou de droits. Ajouter uniquement les dependances redistribuables necessaires.','3. Double-cliquer Creer-Installateur-Public.cmd pour compiler, analyser avec Defender et creer le ZIP. Si tu preferes Inno manuellement, ouvrir VIStudio.iss et compiler (F9) ; cette voie ne fait PAS le scan ni le ZIP.','4. Tester sur une machine Windows propre, sans moteurs ni sauvegardes. Analyser le ZIP final. Aucun avertissement de securite ne doit etre contourne.','5. Ne partager que le ZIP final du launcher, pas le dossier de fabrication, les jeux ou torrents non autorises.','L''installateur est non signe. Aucun resultat antivirus n''est garanti avant le scan reel.')|Set-Content -LiteralPath (Join-Path $target 'GUIDE-INNO.txt') -Encoding UTF8
  return $target
 }catch{Remove-Item -LiteralPath $target -Recurse -Force -ErrorAction SilentlyContinue;throw}
}
function Show-V617Package {
 if($script:hubBusy -or $script:job -or ($script:viUpdateProcess -and !$script:viUpdateProcess.HasExited)){throw 'Termine les operations en cours.'}
 $f=New-Object Windows.Forms.FolderBrowserDialog;$f.Description='Choisir un dossier de sortie pour le kit local'
 try{if($f.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){return};$dest=$f.SelectedPath}finally{$f.Dispose()}
 if(!(Confirm 'Creer un kit local a relire ? Aucun moteur, jeu ou sauvegarde ne sera inclus.')){return}
 $path=Export-V617Package $Base $dest
 if(Confirm ("Kit prepare : "+$path+[Environment]::NewLine+'Relis le manifeste et teste une installation propre. Ouvrir le dossier ?')){Open-Location $path}
}

function Show-V6010Admin {
 if($script:hubBusy -or $script:job -or $script:v6010AdminOpen -or $script:v609ChatOpen){return}
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio / Administration privee" Width="1050" Height="740" MinWidth="780" MinHeight="560" Background="#121827" Foreground="#E8EDF7" WindowStartupLocation="CenterOwner">
<Window.Resources><Style TargetType="Button"><Setter Property="Padding" Value="14,8"/><Setter Property="Margin" Value="0,3,7,3"/><Setter Property="Background" Value="#34415D"/><Setter Property="Foreground" Value="White"/><Setter Property="BorderBrush" Value="#52668A"/></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="PasswordBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TabItem"><Setter Property="Foreground" Value="#D7E1EE"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem"><Border x:Name="Tab" CornerRadius="8" Background="#202A3A" Padding="12,9" Margin="0,0,6,5"><ContentPresenter ContentSource="Header"/></Border><ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="Tab" Property="Background" Value="#385B60"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TabControl"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabControl"><DockPanel><TabPanel IsItemsHost="True" DockPanel.Dock="Top"/><Border Background="#172131" CornerRadius="10"><ContentPresenter ContentSource="SelectedContent"/></Border></DockPanel></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ListBox"><Setter Property="Background" Value="#182333"/><Setter Property="Foreground" Value="#E2E9F3"/><Setter Property="BorderBrush" Value="#354359"/></Style><Style TargetType="ListBoxItem"><Setter Property="Foreground" Value="#E2E9F3"/><Setter Property="Padding" Value="8,6"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/></Style></Window.Resources>
<Grid Margin="20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
<StackPanel><TextBlock Text="VI STUDIO   /   CONTROL ROOM" FontSize="12" Foreground="#C5B2F2" FontWeight="Bold"/><TextBlock Text="Administration privee" FontSize="29" FontWeight="Bold" Margin="0,3"/><TextBlock Text="Authentification serveur : compte administrateur Supabase autorise." TextWrapping="Wrap" Foreground="#A9BBD4"/></StackPanel>
<Border Grid.Row="1" Background="#233049" CornerRadius="12" Padding="12" Margin="0,12,0,12"><StackPanel><TextBlock Text="E-mail de ton compte Supabase"/><TextBox x:Name="Endpoint"/><TextBlock Text="Mot de passe de ton compte"/><PasswordBox x:Name="Password" Padding="8" Margin="0,3,0,5"/><WrapPanel><Button x:Name="Enroll" Content="Aperçu nouveau joueur" IsEnabled="False"/><Button x:Name="V617Package" Content="Créer mon kit installateur" IsEnabled="False" Background="#9A3973"/><Button x:Name="Login" Content="Deverrouiller" Background="#6953A1"/><Button x:Name="Logout" Content="Verrouiller"/><Button x:Name="Refresh" Content="Actualiser"/></WrapPanel><TextBlock x:Name="State" Text="Verrouille" Foreground="#A7E4D9" TextWrapping="Wrap"/></StackPanel></Border>
<TabControl Grid.Row="2" x:Name="AdminTabs" IsEnabled="False">
<TabItem Header="Moderation"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top" Margin="0,0,0,10"><TextBlock Text="Annonce administrative"/><TextBox x:Name="AdminAnnouncement" MaxLength="2000" AcceptsReturn="True" Height="65" TextWrapping="Wrap"/><WrapPanel><Button x:Name="AdminPin" Content="Publier et épingler"/><Button x:Name="AdminUnpin" Content="Retirer l’épingle"/></WrapPanel></StackPanel><WrapPanel DockPanel.Dock="Bottom"><Button x:Name="DeleteMessage" Content="Supprimer le message selectionne"/></WrapPanel><ListBox x:Name="Messages" DisplayMemberPath="label" HorizontalContentAlignment="Stretch"/></DockPanel></TabItem>
<TabItem Header="Catalogue moteurs et mods"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Bottom"><ComboBox x:Name="Kind" SelectedIndex="0"><ComboBoxItem Content="Moteur"/><ComboBoxItem Content="Mod"/></ComboBox><TextBlock Text="Titre"/><TextBox x:Name="TitleInput" MaxLength="80"/><TextBlock Text="Depot GitHub (HTTPS)"/><TextBox x:Name="Url"/><TextBlock Text="Description"/><TextBox x:Name="Description" MaxLength="500"/><WrapPanel><Button x:Name="Publish" Content="Publier dans le catalogue"/><Button x:Name="Remove" Content="Retirer la selection"/></WrapPanel></StackPanel><ListBox x:Name="Catalog" DisplayMemberPath="label"/></DockPanel></TabItem>
<TabItem Header="Membres"><DockPanel Margin="10"><WrapPanel DockPanel.Dock="Bottom"><Button x:Name="Block" Content="Bloquer"/><Button x:Name="Unblock" Content="Debloquer"/></WrapPanel><ListBox x:Name="Members" DisplayMemberPath="label"/></DockPanel></TabItem>
</TabControl></Grid></Window>
'@))
 $dialog.Owner=$win
 $c=@{};foreach($n in 'Endpoint','Password','State','AdminTabs','Messages','Catalog','Members','Kind','TitleInput','Url','Description','Enroll','V617Package','Login','Logout','Refresh','AdminAnnouncement','AdminPin','AdminUnpin','DeleteMessage','Publish','Remove','Block','Unblock'){$c[$n]=$dialog.FindName($n)}
 $c.Endpoint.Text='';$session=@{token='';until=[datetime]::MinValue;url=''}
 $lock={$session.token='';$session.url='';$c.Password.Clear();$c.AdminTabs.IsEnabled=$false;$c.Enroll.IsEnabled=$false;$c.V617Package.IsEnabled=$false;$c.Messages.ItemsSource=$null;$c.Catalog.ItemsSource=$null;$c.Members.ItemsSource=$null;$c.State.Text=(Get-VIText 'Verrouille')}
 $refresh={try{
  if(!$session.token -or [datetime]::UtcNow -ge $session.until){& $lock;return}
  $r=Invoke-V613Admin '/v1/admin/state' $session.token
  $c.Messages.ItemsSource=@(foreach($m in @($r.messages)){if($m){[pscustomobject]@{id=$m.id;label=($m.name+' ['+$m.kind+'] '+$m.text)}}})
  $c.Catalog.ItemsSource=@(foreach($m in @($r.catalog)){if($m){[pscustomobject]@{id=$m.id;label=($m.kind+' / '+$m.title+' / '+$m.url)}}})
  $c.Members.ItemsSource=@(foreach($m in @($r.members)){if($m){[pscustomobject]@{id=$m.id;label=($m.name+$(if($m.blocked){' / bloque'}else{' / actif'}))}}})
  $c.AdminTabs.IsEnabled=$true;$c.Enroll.IsEnabled=$true;$c.V617Package.IsEnabled=$true;$script:v613AdminKnown=$true;Sync-V611AdminButton;$c.State.Text='Session autorisee / expiration apres 15 minutes'
 }catch{& $lock;$c.State.Text='Session expiree ou serveur indisponible.'}}
 $c.V617Package.Add_Click({if($session.token -and [datetime]::UtcNow -lt $session.until){try{$null=Invoke-V613Admin '/v1/admin/state' $session.token;Show-V617Package}catch{Show-Error $_.Exception.Message}}})
 $c.Enroll.Add_Click({if($session.token -and [datetime]::UtcNow -lt $session.until){try{$null=Invoke-V613Admin '/v1/admin/state' $session.token;Show-V613NewPlayerPreview}catch{& $lock}}})
 $c.Login.Add_Click({try{
  $url=Get-V613Project;$device='';if(!$c.Endpoint.Text.Trim()){throw 'E-mail requis.'}
  $pw=$c.Password.Password;if(!$pw){throw 'Mot de passe requis.'}
  try{$r=Invoke-V613Rest '/auth/v1/token?grant_type=password' '' 'POST' @{email=$c.Endpoint.Text.Trim();password=$pw};if(!$r.access_token){throw 'Connexion refusee.'};$null=Invoke-V613Admin '/v1/admin/state' ([string]$r.access_token)}finally{$c.Password.Clear();$pw=$null;$device=$null}
  if(!$r.access_token){throw 'Session refusee.'}
  $session.token=[string]$r.access_token;$session.url=$url;$session.until=[datetime]::UtcNow.AddSeconds([Math]::Min(900,[int]$r.expires_in));$script:v609Endpoint=$url;& $refresh
 }catch{& $lock;$c.State.Text='Acces refuse ou non configure : compte administrateur Supabase requis.'}})
 $c.Logout.Add_Click({try{if($session.token){$null=Invoke-V613Admin '/v1/admin/logout' $session.token}}catch{};& $lock})
 $c.Refresh.Add_Click($refresh)
 $c.AdminPin.Add_Click({try{if(!$session.token -or [datetime]::UtcNow -ge $session.until){return};if(!(Confirm 'Publier cette annonce pour tous les membres ?')){return};$null=Invoke-V613Rest '/rest/v1/rpc/vi_owner_announce' $session.token 'POST' @{p_text=$c.AdminAnnouncement.Text};$c.AdminAnnouncement.Clear();& $refresh}catch{$c.State.Text=$_.Exception.Message}})
 $c.AdminUnpin.Add_Click({try{if(!$session.token -or [datetime]::UtcNow -ge $session.until){return};$null=Invoke-V613Rest '/rest/v1/rpc/vi_owner_unpin' $session.token 'POST' @{};& $refresh}catch{$c.State.Text=$_.Exception.Message}})
 $c.DeleteMessage.Add_Click({try{$m=$c.Messages.SelectedItem;if($m -and (Confirm 'Supprimer ce message pour tous les membres ?')){$null=Invoke-V613Admin ('/v1/admin/messages/'+$m.id) $session.token;& $refresh}}catch{$c.State.Text='Action refusee ou non confirmee.'}})
 $c.Publish.Add_Click({try{if(!(Confirm 'Publier ce depot dans le catalogue recommande ? Verifie les droits et la source.')){return};$null=Invoke-V613Admin '/v1/admin/catalog' $session.token @{title=$c.TitleInput.Text;description=$c.Description.Text;url=$c.Url.Text;kind=@('engine','mod')[$c.Kind.SelectedIndex]};& $refresh}catch{$c.State.Text='Publication non confirmee. Verifie le depot et les champs.'}})
 $c.Remove.Add_Click({try{$m=$c.Catalog.SelectedItem;if($m -and (Confirm 'Retirer cette entree du catalogue ?')){$null=Invoke-V613Admin ('/v1/admin/catalog/'+$m.id) $session.token;& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $c.Block.Add_Click({try{$m=$c.Members.SelectedItem;if($m -and (Confirm 'Bloquer ce membre ?')){$null=Invoke-V613Admin ('/v1/admin/members/'+$m.id) $session.token @{blocked=$true};& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $c.Unblock.Add_Click({try{$m=$c.Members.SelectedItem;if($m){$null=Invoke-V613Admin ('/v1/admin/members/'+$m.id) $session.token @{blocked=$false};& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(5);$timer.Add_Tick({if($session.token -and [datetime]::UtcNow -ge $session.until){& $lock}});$timer.Start()
 $script:v6010AdminOpen=$true
 try{[void]$dialog.ShowDialog()}finally{$timer.Stop();try{if($session.token){$null=Invoke-V613Admin '/v1/admin/logout' $session.token}}catch{};& $lock;$script:v6010AdminOpen=$false}
}

function Initialize-V612Chrome {
 if($SelfTest -or $win.Content -isnot [Windows.Controls.Grid]){return}
 $old=$win.Content;$wrapper=$null
 try{
  $bar=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Height="42" Background="#10141D"><Grid.Resources><Style TargetType="Button"><Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="#D7DFEB"/><Setter Property="Width" Value="44"/><Setter Property="Height" Value="38"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Background" Value="#344054"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></Grid.Resources><DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="AdminTop" Content="Admin" Width="62" Visibility="Collapsed" ToolTip="Mon espace administrateur"/><Button x:Name="Min" Content="&#xE921;" FontFamily="Segoe MDL2 Assets" ToolTip="Reduire"/><Button x:Name="Max" Content="&#xE922;" FontFamily="Segoe MDL2 Assets" ToolTip="Agrandir ou restaurer"/><Button x:Name="Quit" Content="&#xE8BB;" FontFamily="Segoe MDL2 Assets" ToolTip="Fermer"/></StackPanel><StackPanel Orientation="Horizontal" Margin="14,0" VerticalAlignment="Center"><Border Background="#475E77" CornerRadius="6" Padding="6,3"><TextBlock Text="VI" FontSize="13" FontWeight="Bold" Foreground="White"/></Border><TextBlock Text="VIStudio" FontSize="15" FontWeight="SemiBold" Foreground="#F1F4F9" Margin="9,0,0,0" VerticalAlignment="Center"/><TextBlock x:Name="Version" Foreground="#8999B0" FontSize="11" Margin="12,0,0,0" VerticalAlignment="Center"/></StackPanel></DockPanel></Grid>
'@))
  $bar.FindName('Version').Text=(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
  $wrapper=New-Object Windows.Controls.Grid;$r0=New-Object Windows.Controls.RowDefinition;$r0.Height=[Windows.GridLength]::new(42);$r1=New-Object Windows.Controls.RowDefinition;$r1.Height=[Windows.GridLength]::new(1,[Windows.GridUnitType]::Star);[void]$wrapper.RowDefinitions.Add($r0);[void]$wrapper.RowDefinitions.Add($r1)
  $win.Content=$null;[Windows.Controls.Grid]::SetRow($old,1);[void]$wrapper.Children.Add($old);[void]$wrapper.Children.Add($bar);$win.Content=$wrapper
  $chrome=New-Object Windows.Shell.WindowChrome;$chrome.CaptionHeight=42;$chrome.ResizeBorderThickness=[Windows.Thickness]::new(6);$chrome.GlassFrameThickness=[Windows.Thickness]::new(0);$chrome.CornerRadius=[Windows.CornerRadius]::new(0);$chrome.UseAeroCaptionButtons=$false
  [Windows.Shell.WindowChrome]::SetWindowChrome($win,$chrome);$win.WindowStyle='None'
  foreach($n in 'AdminTop','Min','Max','Quit'){[Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($bar.FindName($n),$true)}
  $bar.FindName('Min').Add_Click({$win.WindowState='Minimized'});$bar.FindName('Max').Add_Click({$win.WindowState=if($win.WindowState -eq 'Maximized'){'Normal'}else{'Maximized'}});$bar.FindName('Quit').Add_Click({$win.Close()})
  $script:v612ChromeBar=$bar;$script:v612ContentRoot=$old;$bar.FindName('AdminTop').Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}});Sync-V611AdminButton
  $win.Add_StateChanged({if($script:v612ChromeBar){$script:v612ChromeBar.FindName('Max').Content=[string][char]$(if($win.WindowState -eq 'Maximized'){0xE923}else{0xE922})}})
 }catch{try{[Windows.Shell.WindowChrome]::SetWindowChrome($win,$null);$win.WindowStyle='SingleBorderWindow';if($wrapper){$wrapper.Children.Remove($old);$win.Content=$null;$win.Content=$old}}catch{};Write-Startup ('V612 barre de titre : '+$_.Exception.Message)}
}
function Invoke-V612Mci([string]$command){
 if(!('VI612.Mci' -as [type])){
 Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
namespace VI612 {
 public static class Mci {
  [DllImport("winmm.dll",CharSet=CharSet.Unicode)] public static extern int mciSendString(string command,StringBuilder output,int size,IntPtr callback);
  [DllImport("winmm.dll",CharSet=CharSet.Unicode)] public static extern bool mciGetErrorString(int error,StringBuilder text,int size);
 }
}
'@
 }
 $buf=New-Object Text.StringBuilder 256;$code=[VI612.Mci]::mciSendString($command,$buf,256,[IntPtr]::Zero)
 if($code){$err=New-Object Text.StringBuilder 256;[void][VI612.Mci]::mciGetErrorString($code,$err,256);throw ('Micro / audio : '+$err.ToString())}
 return $buf.ToString()
}
function Start-V612Voice($voice){
 if($voice.recording){return}
 $voice.alias='vi'+[guid]::NewGuid().ToString('N');$voice.path=Join-Path ([IO.Path]::GetTempPath()) ($voice.alias+'.wav')
 try{
  $null=Invoke-V612Mci ('open new type waveaudio alias '+$voice.alias)
  $null=Invoke-V612Mci ('set '+$voice.alias+' time format milliseconds')
  $null=Invoke-V612Mci ('set '+$voice.alias+' format tag pcm channels 1 samplespersec 16000 bitspersample 16 alignment 2 bytespersec 32000')
  $null=Invoke-V612Mci ('record '+$voice.alias)
  $voice.recording=$true;$voice.started=[datetime]::UtcNow
 }catch{try{$null=Invoke-V612Mci ('close '+$voice.alias)}catch{};$voice.alias='';throw}
}
function Stop-V612Voice($voice,[bool]$keep){
 if(!$voice.recording){return}
 try{
  try{$null=Invoke-V612Mci ('stop '+$voice.alias);if($keep){$null=Invoke-V612Mci ('save '+$voice.alias+' "'+$voice.path+'"')}}finally{try{$null=Invoke-V612Mci ('close '+$voice.alias)}catch{};$voice.recording=$false;$voice.alias=''}
  if($keep){$f=Get-Item -LiteralPath $voice.path;if($f.Length -lt 45 -or $f.Length -gt 1920044){throw 'Vocal vide ou trop volumineux.'};$voice.audio=[Convert]::ToBase64String([IO.File]::ReadAllBytes($voice.path))}
 }finally{if(Test-Path -LiteralPath $voice.path){Remove-Item -LiteralPath $voice.path -Force}}
}
function Play-V612Voice($voice,[string]$audio){
 if($audio.Length -gt 2600000){throw 'Vocal trop volumineux.'}
 if($voice.player){$voice.player.Stop();$voice.player.Dispose();$voice.player=$null};if($voice.stream){$voice.stream.Dispose()}
 $bytes=[Convert]::FromBase64String($audio)
 if($bytes.Length -lt 44 -or $bytes.Length -gt 1920044 -or [Text.Encoding]::ASCII.GetString($bytes,0,4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($bytes,8,4) -ne 'WAVE'){throw 'Format audio invalide.'}
 $voice.stream=[IO.MemoryStream]::new($bytes,$false);$voice.player=[Media.SoundPlayer]::new($voice.stream);$voice.player.Load();$voice.player.Play()
}


function Get-V613GuestPath { Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'VIStudio-Community\guest-session.bin' }
function Read-V613Guest {
 try{
  Add-Type -AssemblyName System.Security
  $path=Get-V613GuestPath;if(!(Test-Path -LiteralPath $path -PathType Leaf)){return}
  Assert-V608SavePath (Split-Path -Parent $path)
  $f=Get-Item -LiteralPath $path -Force;if($f.Length -gt 16384 -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){return}
  $bytes=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($path),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
  try{$token=[Text.Encoding]::UTF8.GetString($bytes);if($token.Length -le 4096 -and $token -match '^[A-Za-z0-9._-]+$'){return $token}}finally{[Array]::Clear($bytes,0,$bytes.Length)}
 }catch{}
}
function Save-V613Guest([string]$token){
 if(!$token -or $token.Length -gt 4096 -or $token -notmatch '^[A-Za-z0-9._-]+$'){return}
 try{
  Add-Type -AssemblyName System.Security
  $path=Get-V613GuestPath;$dir=Split-Path -Parent $path;Ensure-Dir $dir;Assert-V608SavePath $dir
  if(Test-Path -LiteralPath $path){if((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){return}}
  $bytes=[Text.Encoding]::UTF8.GetBytes($token)
  try{$cipher=[Security.Cryptography.ProtectedData]::Protect($bytes,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser);[IO.File]::WriteAllBytes($path,$cipher)}finally{[Array]::Clear($bytes,0,$bytes.Length)}
 }catch{}
}


function Set-V615Badge([int]$count){
 $previous=[int]$script:v615Unread
 $script:v615Unread=[Math]::Max(0,$count)
 $b=$hubView.FindName('V615Badge');$label=$hubView.FindName('V615BadgeText')
 if($b -and $label){$b.Visibility=if($count -gt 0){'Visible'}else{'Collapsed'};$label.Text=if($count -gt 99){'99+'}else{[string]$count}}
 if(!$SelfTest -and $count -gt $previous -and $b -and [Windows.SystemParameters]::ClientAreaAnimation){Animate-Workspace $b}
 if($script:v615NativeBadge -and $script:v615NativeBadgeText){$script:v615NativeBadge.Visibility=if($count -gt 0){'Visible'}else{'Collapsed'};$script:v615NativeBadgeText.Text=if($count -gt 99){'99+'}else{[string]$count}}
 if($script:v6010NativeBubble){$script:v6010NativeBubble.ToolTip=if($count){'Community : '+$count+' nouveaux messages'}else{'VIStudio Community'};$script:v6010NativeBubble.Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($count){'#F55D85'}else{'#9A3973'}))}
}
function Start-V615Badge {
 if($SelfTest){return}
 Add-Type -AssemblyName System.Net.Http
 $handler=[Net.Http.HttpClientHandler]::new();$handler.AllowAutoRedirect=$false
 $script:v615Http=[Net.Http.HttpClient]::new($handler);$script:v615Http.Timeout=[TimeSpan]::FromSeconds(10);$script:v615Http.MaxResponseContentBufferSize=1MB
 $script:v615State=@{task=$null;req=$null;op='';token='';until=[datetime]::MinValue;user='';seen=[datetime]::UtcNow;next=[datetime]::MinValue}
 $script:v615Timer=New-Object Windows.Threading.DispatcherTimer;$script:v615Timer.Interval=[TimeSpan]::FromSeconds(1)
 $script:v615Timer.Add_Tick({
  $s=$script:v615State
  if($s.task -and $s.task.IsCompleted){
   try{
    $res=$s.task.GetAwaiter().GetResult()
    try{if(!$res.IsSuccessStatusCode){throw 'Notification service unavailable'};$body=$res.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json}finally{$res.Dispose()}
    if($s.op -eq 'refresh'){
     if(!$body.access_token -or !$body.refresh_token -or !$body.user.id){throw 'Invalid session'}
     $s.token=[string]$body.access_token;$s.until=[datetime]::UtcNow.AddSeconds([int]$body.expires_in);$s.user=[string]$body.user.id
     $script:v613GuestRefresh=[string]$body.refresh_token;Save-V613Guest $script:v613GuestRefresh
    }elseif(!$script:v609ChatOpen){Set-V615Badge (@($body|Where-Object {$_ -and $_.id}).Count)}
   }catch{$s.next=[datetime]::UtcNow.AddMinutes(2)}finally{$s.req.Dispose();$s.req=$null;$s.task=$null}
  }
  if($script:v609ChatOpen -or $s.task -or [datetime]::UtcNow -lt $s.next){return}
  $s.next=[datetime]::UtcNow.AddSeconds(15)
  if(!$script:v613GuestRefresh){$script:v613GuestRefresh=Read-V613Guest}
  if(!$script:v613GuestRefresh){return}
  try{
   if(!$s.token -or [datetime]::UtcNow -ge $s.until.AddSeconds(-90)){
    $s.op='refresh';$req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post,((Get-V613Project)+'/auth/v1/token?grant_type=refresh_token'))
    $req.Content=[Net.Http.StringContent]::new((@{refresh_token=$script:v613GuestRefresh}|ConvertTo-Json -Compress),[Text.Encoding]::UTF8,'application/json')
   }else{
    $s.op='feed';$since=[Uri]::EscapeDataString($s.seen.ToString('o'));$req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get,((Get-V613Project)+'/rest/v1/vi_messages?select=id&sender_id=neq.'+$s.user+'&at=gt.'+$since+'&limit=100'))
    $req.Headers.Authorization=[Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$s.token)
   }
   [void]$req.Headers.TryAddWithoutValidation('apikey',(Get-V613PublicKey));$s.req=$req;$s.task=$script:v615Http.SendAsync($req)
  }catch{if($s.req){$s.req.Dispose();$s.req=$null};$s.task=$null}
 })
 $script:v615Timer.Start();$win.Add_Closed({$script:v615Timer.Stop();$script:v615Http.Dispose()})
}

function Show-V609Chat {
 if($script:hubBusy -or $script:job -or $script:v609ChatOpen){return}
 if($script:v615State -and $script:v615State.task -and $script:v615State.op -eq 'refresh'){Set-V60UpdateStatus 'Community : synchronisation de session, réessaie dans un instant.';return}
 Add-Type -AssemblyName System.Net.Http
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio Community" Width="1120" Height="780" MinWidth="780" MinHeight="540" Background="#15101F" Foreground="#ECF1FA" WindowStartupLocation="CenterOwner" WindowStyle="None">
<Window.Resources>
<Style TargetType="Button"><Setter Property="Foreground" Value="#EEF2FC"/><Setter Property="Background" Value="#34223F"/><Setter Property="BorderBrush" Value="#60416D"/><Setter Property="Padding" Value="13,9"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="11" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="0" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value=".78"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value=".4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="TextBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="PasswordBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ScrollBar"><Setter Property="Width" Value="6"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/></Track.DecreaseRepeatButton><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="#475569" CornerRadius="3"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb><Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/></Track.IncreaseRepeatButton></Track><ControlTemplate.Triggers><Trigger Property="Orientation" Value="Horizontal"><Setter Property="Height" Value="6"/><Setter Property="Width" Value="Auto"/><Setter TargetName="PART_Track" Property="IsDirectionReversed" Value="False"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ComboBoxItem"><Setter Property="Foreground" Value="#E5EAF3"/><Setter Property="Background" Value="#202938"/><Setter Property="Padding" Value="10,7"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem"><Border x:Name="Item" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" CornerRadius="5"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Item" Property="Background" Value="#394A61"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Item" Property="Background" Value="#64375D"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ComboBox"><Setter Property="Foreground" Value="#E5EAF3"/><Setter Property="Background" Value="#171D2A"/><Setter Property="MinHeight" Value="34"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox"><Grid><ToggleButton Focusable="False" IsChecked="{Binding IsDropDownOpen,Mode=TwoWay,RelativeSource={RelativeSource TemplatedParent}}"><ToggleButton.Template><ControlTemplate TargetType="ToggleButton"><Border CornerRadius="8" Background="#171D2A" BorderBrush="#3C465B" BorderThickness="1"><TextBlock Text="⌄" Foreground="#A5B4C7" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,11,0"/></Border></ControlTemplate></ToggleButton.Template></ToggleButton><ContentPresenter Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" Margin="10,6,30,6" VerticalAlignment="Center" IsHitTestVisible="False"/><Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False"><Border Background="#202938" BorderBrush="#46546A" BorderThickness="1" CornerRadius="8" Padding="4" MinWidth="{Binding ActualWidth,RelativeSource={RelativeSource TemplatedParent}}"><ScrollViewer MaxHeight="260" HorizontalScrollBarVisibility="Disabled"><ItemsPresenter/></ScrollViewer></Border></Popup></Grid></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="ListBoxItem"><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="Foreground" Value="#D5DFEC"/><Setter Property="Padding" Value="9,9"/><Setter Property="Margin" Value="0,0,0,3"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="Row" Background="Transparent" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#273347"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Row" Property="Background" Value="#314454"/><Setter Property="Foreground" Value="#FFD3B3"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>

<Grid Background="#15101F" Margin="0">
<Grid.RowDefinitions><RowDefinition Height="64"/><RowDefinition Height="*"/></Grid.RowDefinitions>
<Grid.ColumnDefinitions><ColumnDefinition Width="188"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
<Border Grid.ColumnSpan="2" BorderBrush="#4A2F58" BorderThickness="0,0,0,1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#46204D" Offset="0"/><GradientStop Color="#713055" Offset=".45"/><GradientStop Color="#25203F" Offset="1"/></LinearGradientBrush></Border.Background><DockPanel Margin="16,0">
<StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="ConnectionToggle" Content="&#xE713;" FontFamily="Segoe MDL2 Assets" ToolTip="Paramètres du salon" Padding="12,9" Margin="0,0,6,0"/><Button x:Name="Full" Content="&#xE922;" FontFamily="Segoe MDL2 Assets" ToolTip="Agrandir ou réduire" Padding="12,9" Margin="0,0,6,0"/><Button x:Name="Close" Content="← Bibliothèque" Padding="12,9" Margin="0"/></StackPanel>
<StackPanel Orientation="Horizontal" VerticalAlignment="Center"><Border Background="#6D306D" CornerRadius="11" Width="39" Height="39" Margin="0,0,10,0"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" Foreground="#FFE5ED" FontSize="20" VerticalAlignment="Center" HorizontalAlignment="Center"/></Border><StackPanel><TextBlock Text="VIStudio Community" FontSize="22" FontWeight="SemiBold" Foreground="#EFF4FC"/><TextBlock x:Name="State" Text="Salon privé · non connecté" Foreground="#98A8BD" FontSize="11" TextTrimming="CharacterEllipsis" MaxWidth="330"/></StackPanel></StackPanel></DockPanel></Border>
<Border Grid.Row="1" Background="#211629" Padding="12,18,12,12" BorderBrush="#4A2F58" BorderThickness="0,0,1,0">
<DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="VICE SOCIAL  /  SALONS" Foreground="#8090A7" FontWeight="Bold" FontSize="10" Margin="8,0,0,12"/><ListBox x:Name="Filter" SelectedIndex="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Disabled" Background="Transparent" BorderThickness="0" Padding="0">
<ListBoxItem Content="▦  Accueil du club"/><ListBoxItem Content="#  Discussion"/><ListBoxItem Content="◈  Profils"/><ListBoxItem Content="◇  Mods"/><ListBoxItem Content="▱  Moteurs"/><ListBoxItem Content="★  Catalogue"/>
</ListBox></StackPanel><StackPanel DockPanel.Dock="Bottom"><Button x:Name="Admin" Content="Mon espace admin" Visibility="Collapsed" Background="#49385F" Margin="0,0,0,8"/><Button x:Name="Disconnect" Content="Déconnecter" Visibility="Collapsed" Margin="0,0,0,7"/><TextBlock Text="ESPACE COMMUNAUTAIRE" FontSize="10" Foreground="#8295A9" FontWeight="Bold" Margin="7,5,0,0"/><TextBlock Text="Communauté ouverte aux invités. Respecte les autres joueurs." TextWrapping="Wrap" Foreground="#8A9AB0" FontSize="11" Margin="7,4,0,0"/></StackPanel><Border/></DockPanel></Border>
<Grid Grid.Row="1" Grid.Column="1" Background="#15101F" Margin="16,10,16,12">
<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<Border Background="#291C37" CornerRadius="12" Padding="13,10" Margin="0,0,0,10"><DockPanel><Border DockPanel.Dock="Right" Background="#4B284C" CornerRadius="8" Padding="8,5" VerticalAlignment="Center"><TextBlock x:Name="FeedState" Text="Hors ligne" FontSize="11" Foreground="#FFC0DA"/></Border><StackPanel><TextBlock x:Name="Heading" Text="Accueil du club" FontSize="22" FontWeight="SemiBold" Foreground="#EFF4FC"/><TextBlock x:Name="ChannelHint" Text="Retrouve les dernières publications." Foreground="#CAB7D2" FontSize="12" Margin="0,3,0,0"/></StackPanel></DockPanel></Border>
<Expander Grid.Row="1" x:Name="Connection" IsExpanded="False" Margin="0,0,0,10"><Expander.Template><ControlTemplate TargetType="Expander"><ContentPresenter x:Name="Details" ContentSource="Content" Visibility="Collapsed"/><ControlTemplate.Triggers><Trigger Property="IsExpanded" Value="True"><Setter TargetName="Details" Property="Visibility" Value="Visible"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Expander.Template>
<Border Background="#1B2635" CornerRadius="13" BorderBrush="#62446B" BorderThickness="1" Padding="15"><StackPanel><DockPanel><Button x:Name="CloseConnection" Content="✕" DockPanel.Dock="Right" Padding="10,5"/><TextBlock Text="Rejoindre le salon privé" Foreground="#EAF2FB" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel><TextBlock Text="Choisis un pseudo pour rejoindre le club. Ton accès invité est conservé sur ton compte Windows." FontSize="12" Foreground="#9DADC3" TextWrapping="Wrap" Margin="0,4,0,9"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><StackPanel Grid.ColumnSpan="3"><TextBlock Text="Ton pseudo" Foreground="#B7C7DA" FontSize="12" FontWeight="SemiBold"/><TextBox x:Name="Endpoint" MaxLength="24" Margin="0,5,0,0"/></StackPanel><PasswordBox x:Name="Token" Visibility="Collapsed"/></Grid><Button x:Name="Refresh" Content="Rejoindre en invité  →" Background="#9A3973" HorizontalAlignment="Right" Margin="0,10,0,0"/></StackPanel></Border></Expander>
<Grid Grid.Row="2" ClipToBounds="True">
<ScrollViewer x:Name="Empty" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" MaxWidth="450" Margin="12,26">
<Border CornerRadius="19" Padding="24" BorderBrush="#71466E" BorderThickness="1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#45254C" Offset="0"/><GradientStop Color="#30203E" Offset=".7"/><GradientStop Color="#291A34" Offset="1"/></LinearGradientBrush></Border.Background><StackPanel><Border Background="#693363" Width="64" Height="64" CornerRadius="19" HorizontalAlignment="Center"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" FontSize="28" Foreground="#FFC0DA" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock x:Name="EmptyTitle" Text="Bienvenue au club" FontSize="26" Foreground="#EDF2FA" FontWeight="Bold" TextAlignment="Center" Margin="0,16,0,0"/><TextBlock x:Name="EmptyText" Text="Choisis un pseudo et retrouve tes amis." TextWrapping="Wrap" Foreground="#C9B5CF" FontSize="13" TextAlignment="Center" Margin="0,8,0,15"/><Button x:Name="ConnectEmpty" Content="Rejoindre Community  →" Background="#9A3973" HorizontalAlignment="Center" Padding="18,11" Margin="0"/></StackPanel></Border>
<UniformGrid Columns="3" Margin="0,12,0,0"><Border Background="#1C2534" CornerRadius="10" Padding="9" Margin="0,0,6,0"><StackPanel><TextBlock Text="🎙" FontSize="19" HorizontalAlignment="Center"/><TextBlock Text="Vocaux" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border><Border Background="#1C2534" CornerRadius="10" Padding="9" Margin="0,0,6,0"><StackPanel><TextBlock Text="◈" FontSize="19" Foreground="#ACDBD0" HorizontalAlignment="Center"/><TextBlock Text="Profils" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border><Border Background="#1C2534" CornerRadius="10" Padding="9"><StackPanel><TextBlock Text="◇" FontSize="19" Foreground="#C5BAE8" HorizontalAlignment="Center"/><TextBlock Text="Projets" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border></UniformGrid>
</StackPanel></ScrollViewer>
<ListBox x:Name="Messages" Visibility="Collapsed" Background="Transparent" BorderThickness="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Auto">
<ListBox.ItemTemplate><DataTemplate><Grid Margin="0,4,0,4"><Grid.ColumnDefinitions><ColumnDefinition Width="45"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border x:Name="Avatar" Background="#5E3B66" Width="37" Height="37" CornerRadius="18" HorizontalAlignment="Left" VerticalAlignment="Top"><TextBlock Text="{Binding avatar}" Foreground="#FFE0C3" FontWeight="Bold" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><StackPanel Grid.Column="1"><WrapPanel><TextBlock Text="{Binding label}" Foreground="#E7EFF9" FontWeight="SemiBold" FontSize="13"/><TextBlock Text="{Binding time}" Foreground="#8999B0" FontSize="11" Margin="10,1,0,0"/></WrapPanel><Border x:Name="MessageCard" Background="#2A1D36" CornerRadius="0,13,13,13" Padding="13,10" Margin="0,6,0,2" HorizontalAlignment="Left" MaxWidth="720"><StackPanel><TextBlock x:Name="TypeLabel" Text="" Foreground="#FFC0DA" FontWeight="SemiBold" FontSize="10" Visibility="Collapsed" Margin="0,0,0,5"/><TextBlock Text="{Binding text}" Foreground="#E4EBF5" TextWrapping="Wrap" FontSize="14"/><Button x:Name="MessageAction" Content="Ouvrir" Tag="{Binding}" Visibility="Collapsed" HorizontalAlignment="Left" Margin="0,8,0,0" Padding="10,6" Background="#8A356D"/></StackPanel></Border></StackPanel></Grid><DataTemplate.Triggers><DataTrigger Binding="{Binding mine}" Value="True"><Setter TargetName="MessageCard" Property="Background" Value="#48304D"/><Setter TargetName="Avatar" Property="Background" Value="#80506D"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="file"><Setter TargetName="MessageCard" Property="Background" Value="#35263F"/><Setter TargetName="TypeLabel" Property="Text" Value="PIÈCE JOINTE"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Enregistrer"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="voice"><Setter TargetName="MessageCard" Property="Background" Value="#422747"/><Setter TargetName="TypeLabel" Property="Text" Value="VOCAL"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="▶ Écouter"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="profile"><Setter TargetName="MessageCard" Property="Background" Value="#48305D"/><Setter TargetName="TypeLabel" Property="Text" Value="PROFIL GRAPHIQUE"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Importer le profil"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="mod"><Setter TargetName="MessageCard" Property="Background" Value="#403153"/><Setter TargetName="TypeLabel" Property="Text" Value="MOD / GITHUB"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Voir le dépôt"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="engine"><Setter TargetName="MessageCard" Property="Background" Value="#403153"/><Setter TargetName="TypeLabel" Property="Text" Value="MOTEUR / GITHUB"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Voir le dépôt"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger></DataTemplate.Triggers></DataTemplate></ListBox.ItemTemplate></ListBox>
</Grid>
<StackPanel Grid.Row="3"><WrapPanel Margin="0,4,0,0"><Button x:Name="Copy" Content="Copier" Visibility="Collapsed"/><Button x:Name="Apply" Content="Appliquer le profil" Visibility="Collapsed"/><Button x:Name="Open" Content="Ouvrir le dépôt" Visibility="Collapsed"/><Button x:Name="SaveFile" Content="Enregistrer le fichier" Visibility="Collapsed"/><Button x:Name="Listen" Content="▶ Écouter le vocal" Visibility="Collapsed" Background="#9A3973"/><Button x:Name="StopAudio" Content="■ Arrêter" Visibility="Collapsed"/></WrapPanel>
<Border x:Name="Composer" Visibility="Collapsed" Background="#2A1D36" CornerRadius="14" BorderBrush="#533958" BorderThickness="1" Padding="10" Margin="0,6,0,0"><StackPanel>
<WrapPanel><ComboBox x:Name="Kind" SelectedIndex="0" Width="166" Margin="0,0,7,6"><ComboBoxItem Content="Discussion"/><ComboBoxItem Content="Profil graphique"/><ComboBoxItem Content="Mod (GitHub)"/><ComboBoxItem Content="Moteur (GitHub)"/></ComboBox><Button x:Name="Fill" Content="＋ Joindre mon profil" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="Attach" Content="＋ Joindre" IsEnabled="False" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="Record" Content="🎙 Vocal" IsEnabled="False" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="PreviewVoice" Content="▶ Préécouter" Visibility="Collapsed" Padding="9,6"/><Button x:Name="SendVoice" Content="Envoyer vocal" Visibility="Collapsed" Padding="9,6" Background="#9A3973"/><Button x:Name="CancelVoice" Content="Annuler" Visibility="Collapsed" Padding="9,6"/></WrapPanel>
<TextBlock x:Name="VoiceState" Text="" Foreground="#FFC0DA" TextWrapping="Wrap" FontSize="12" Margin="0,0,0,4"/><ProgressBar x:Name="VoiceProgress" Height="4" Maximum="18" Value="0" Visibility="Collapsed" Background="#3A4658" Foreground="#FF9AC6" Margin="0,0,0,6"/>
<DockPanel><Button x:Name="Send" Content="Envoyer  ➜" DockPanel.Dock="Right" Background="#9A3973" IsEnabled="False" Margin="8,0,0,0" Padding="15,8"/><TextBox x:Name="Message" MaxLength="2000" AcceptsReturn="True" TextWrapping="Wrap" Height="52" VerticalScrollBarVisibility="Auto" ToolTip="Entrée pour envoyer · Maj+Entrée pour une nouvelle ligne"/></DockPanel></StackPanel></Border>
</StackPanel></Grid></Grid></Window>
'@))
 $dialog.Owner=$win
 $frame=[Windows.Threading.DispatcherFrame]::new();$rootGrid=if($script:v612ContentRoot){$script:v612ContentRoot}else{$win.Content};$embedded=$rootGrid -is [Windows.Controls.Grid];$overlay=$null;$content=$null;$disabled=@();$dialogClosing=$false
 $closeChat={if($embedded){$frame.Continue=$false}else{$dialog.Close()}}
 $c=@{};foreach($n in 'Endpoint','Token','Messages','Message','Kind','State','Filter','Heading','Connection','Refresh','Disconnect','Full','Close','Admin','Copy','Apply','Open','Fill','Send','Empty','EmptyTitle','EmptyText','ConnectEmpty','Listen','StopAudio','Record','PreviewVoice','SendVoice','CancelVoice','VoiceState','ConnectionToggle','CloseConnection','Composer','FeedState','ChannelHint','VoiceProgress','Attach','SaveFile'){$c[$n]=$dialog.FindName($n)}
 $c.Endpoint.Text=''
 if(!$script:v613GuestRefresh){$script:v613GuestRefresh=Read-V613Guest}
 if($script:v613AdminKnown -or (Test-Path -LiteralPath (Get-V6010DevicePath) -PathType Leaf)){$c.Admin.Visibility='Visible'}
 $handler=New-Object Net.Http.HttpClientHandler;$handler.AllowAutoRedirect=$false
 $http=[Net.Http.HttpClient]::new($handler);$http.Timeout=[TimeSpan]::FromSeconds(12);$http.MaxResponseContentBufferSize=3MB
 $voice=@{recording=$false;alias='';path='';audio='';player=$null;stream=$null;started=[datetime]::MinValue};$ctx=@{url=(Get-V613Project);userId='';token='';refreshToken='';expires=[datetime]::MinValue;connected=$false;voiceEnabled=$false;task=$null;req=$null;op='';messages=@();catalog=@();last='';next=[datetime]::MinValue;sent=''}
 $render={
  $filter=$c.Filter.SelectedIndex;$c.FeedState.Text=if($ctx.connected){'● Connecté'}else{'Hors ligne'};$c.ChannelHint.Text=@('Les dernières publications du club.','Messages texte uniquement','Réglages graphiques à importer.','Découvrir les projets partagés.','Moteurs proposés par la communauté.',"Sélection de l’administration.")[[Math]::Max(0,$filter)];$c.Heading.Text=@('Accueil du club','Discussion','Profils graphiques','Mods','Moteurs','Catalogue recommandé')[[Math]::Max(0,$filter)]
  $rows=@(if($filter -eq 5){foreach($m in $ctx.catalog){[pscustomobject]@{id=$m.id;kind=$m.kind;label=('RECOMMANDÉ / '+$m.title);mine=$false;avatar='★';time='';text=($m.description+[Environment]::NewLine+$m.url);raw=$m.url}}}else{
   foreach($m in $ctx.messages){if($filter -eq 0 -or ($filter -eq 1 -and $m.kind -in 'voice','file') -or $m.kind -eq @('','chat','profile','mod','engine')[$filter]){[pscustomobject]@{id=$m.id;kind=$m.kind;label=if($m.pinned -and $m.is_admin){'📌 '+(Get-VIText 'Annonce épinglée')}elseif($m.is_admin){'VIStudio · ADMIN'}else{[string]$m.name};mine=([string]$m.sender_id -eq $ctx.userId);avatar=if($m.name){([string]$m.name).Substring(0,1).ToUpperInvariant()}else{'?'};time=try{([datetime]$m.at).ToLocalTime().ToString('dd/MM HH:mm')}catch{''};text=if($m.kind -eq 'voice'){('Message vocal · '+$m.duration+' s')}elseif($m.kind -eq 'profile'){try{$profile=Convert-V609Profile ([string]$m.text);($profile.engine+'  /  '+$profile.console+$(if($profile.profile){'  /  '+$profile.profile}))}catch{'Profil non reconnu'}}else{[string]$m.text};raw=[string]$m.text}}}
  })
  $c.Composer.Visibility=if($ctx.connected -and $filter -ne 5){'Visible'}else{'Collapsed'};$c.Disconnect.Visibility=if($ctx.connected){'Visible'}else{'Collapsed'};$c.Empty.Visibility=if($rows.Count){'Collapsed'}else{'Visible'};$c.Messages.Visibility=if($rows.Count){'Visible'}else{'Collapsed'}
  $c.EmptyTitle.Text=if($ctx.connected){'Tout commence ici'}else{'Bienvenue au club'}
  $c.EmptyText.Text=if($ctx.connected){'Aucune publication dans cette rubrique. Lance la discussion.'}else{'Choisis un pseudo pour rejoindre le club. Aucun serveur a configurer.'}
  $c.ConnectEmpty.Visibility=if($ctx.connected){'Collapsed'}else{'Visible'}
  $signature=($rows|ForEach-Object {$_.id+':'+$_.label}) -join '|';$signature=[string]$filter+'|'+$signature
  if($signature -ne $ctx.last){$oldSignature=$ctx.last;$ctx.last=$signature;$c.Messages.ItemsSource=$rows;if($rows.Count){if($ctx.messages|Where-Object {$_.pinned}){$c.Messages.ScrollIntoView($rows[0])}else{$c.Messages.ScrollIntoView($rows[-1])};if($oldSignature){Animate-Workspace $c.Messages}}}
 }
 $start={param($op,$path,$method,$data)
  if($op -in 'file-send','voice-send'){return}
  if($ctx.task){return}
  if($op -notin 'login','refresh','guest' -and !$ctx.token){return}
  switch($op){
   'login' {$path='/auth/v1/token?grant_type=password'}
   'guest' {$path='/auth/v1/signup';$data=@{}}
   'join' {$path='/rest/v1/rpc/vi_join_guest';$method='POST';$data=@{p_name=$c.Endpoint.Text.Trim()}}
   'refresh' {$path='/auth/v1/token?grant_type=refresh_token'}
   'me' {$path='/rest/v1/rpc/vi_me';$method='POST';$data=@{}}
   'messages' {$path='/rest/v1/vi_messages?select=id,sender_id,name,kind,text,duration,at,is_admin,pinned&kind=eq.chat&order=pinned.desc,at.desc,id.desc&limit=100'}
   'catalog' {$path='/rest/v1/vi_catalog?select=id,title,description,kind,url,at&order=at.desc&limit=100'}
   'send' {$path='/rest/v1/rpc/vi_send';$data=@{p_kind=$data.kind;p_text=$data.text}}
   'file-send' {$path='/rest/v1/rpc/vi_send_file';$data=@{p_name=$data.name;p_data=$data.data}}
   'file-get' {$id=($path -split '/')[-1];$path='/rest/v1/rpc/vi_get_file';$method='POST';$data=@{p_id=$id}}
   'voice-send' {$path='/rest/v1/rpc/vi_send_voice';$data=@{p_audio=$data.audio}}
   'voice-play' {$id=($path -split '/')[-1];$path='/rest/v1/rpc/vi_get_voice';$method='POST';$data=@{p_id=$id}}
   default {throw 'Route Community inconnue.'}
  }
  $req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method),((Get-V613Project)+$path))
  [void]$req.Headers.TryAddWithoutValidation('apikey',(Get-V613PublicKey))
  if($op -notin 'login','refresh','guest'){$req.Headers.Authorization=[Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$ctx.token)}
  if($null -ne $data){$req.Content=[Net.Http.StringContent]::new(($data|ConvertTo-Json -Depth 8 -Compress),[Text.Encoding]::UTF8,'application/json')}
  $ctx.op=$op;$ctx.req=$req;$ctx.task=$http.SendAsync($req);$c.Send.IsEnabled=$false
 }
 $disconnect={
  if($voice.recording){try{Stop-V612Voice $voice $false}catch{}};if($voice.player){$voice.player.Stop()};$voice.audio='';$c.VoiceState.Text='';$ctx.connected=$false;$ctx.voiceEnabled=$false;$ctx.token='';$ctx.refreshToken='';$ctx.expires=[datetime]::MinValue;$ctx.messages=@();$ctx.catalog=@();$c.Token.Clear();$c.Send.IsEnabled=$false;$c.State.Text='Salon privé · hors ligne';$c.Endpoint.IsEnabled=$true;$c.Token.IsEnabled=$true;$c.Connection.IsExpanded=$true;& $render
 }
 $c.ConnectEmpty.Add_Click({$c.Connection.IsExpanded=$true;[void]$c.Endpoint.Focus()})
 $c.ConnectionToggle.Add_Click({$c.Connection.IsExpanded=!$c.Connection.IsExpanded})
 $c.CloseConnection.Add_Click({$c.Connection.IsExpanded=$false})
 $c.Messages.Add_SelectionChanged({$m=$c.Messages.SelectedItem;$c.Copy.Visibility=if($m -and $m.kind -eq 'chat'){'Visible'}else{'Collapsed'};$c.Apply.Visibility='Collapsed';$c.Open.Visibility='Collapsed';$c.Listen.Visibility='Collapsed';$c.SaveFile.Visibility='Collapsed'})
 $refreshVoice={
  foreach($n in 'Attach','Record','PreviewVoice','SendVoice','CancelVoice','VoiceProgress','Fill','Kind'){$c[$n].Visibility='Collapsed';$c[$n].IsEnabled=$false}
 }
 & $refreshVoice

 $c.Attach.Add_Click({try{
  if(!$ctx.connected -or $ctx.task){return}
  $f=New-Object Microsoft.Win32.OpenFileDialog;$f.Filter='Images, PDF, texte|*.png;*.jpg;*.jpeg;*.webp;*.pdf;*.txt';$f.CheckFileExists=$true
  if(!$f.ShowDialog($win)){return};$item=Get-Item -LiteralPath $f.FileName
  if($item.Length -lt 1 -or $item.Length -gt 1MB -or $item.Name -notmatch '^[\p{L}\p{N} _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' -or $item.Name -match '\.\.'){throw 'Fichier non pris en charge (1 Mo maximum).'}
  if(!(Confirm ('Partager ce fichier avec tous les membres : '+$item.Name+' ?'))){return}
  $bytes=[IO.File]::ReadAllBytes($item.FullName);if($bytes.Length -gt 1MB){throw 'Fichier trop grand.'}
  & $start 'file-send' '' 'POST' @{name=($item.BaseName+$item.Extension.ToLowerInvariant());data=[Convert]::ToBase64String($bytes)}
  $c.VoiceState.Text='Envoi du fichier...'
 }catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.SaveFile.Add_Click({try{$m=$c.Messages.SelectedItem;if($ctx.connected -and !$ctx.task -and $m.kind -eq 'file' -and $m.id -match '^[a-f0-9-]{36}$'){& $start 'file-get' ('/file/'+$m.id) 'GET' $null}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.Record.Add_Click({try{
  if($voice.recording){Stop-V612Voice $voice $true;$c.VoiceState.Text='Vocal pret. Ecoute ou envoie.'}elseif($ctx.connected -and !$ctx.task){Start-V612Voice $voice;$c.VoiceState.Text='Enregistrement... 0 / 18 s'}
 }catch{$c.VoiceState.Text=$_.Exception.Message};& $refreshVoice})
 $c.PreviewVoice.Add_Click({try{if($voice.audio){Play-V612Voice $voice $voice.audio;$c.StopAudio.Visibility='Visible'}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.CancelVoice.Add_Click({try{if($voice.recording){Stop-V612Voice $voice $false};if($voice.player){$voice.player.Stop()};$voice.audio='';$c.VoiceState.Text=''}catch{};& $refreshVoice})
 $c.SendVoice.Add_Click({try{if($ctx.connected -and !$ctx.task -and $voice.audio){& $start 'voice-send' '/v1/voice' 'POST' @{audio=$voice.audio};$c.VoiceState.Text='Envoi du vocal...'}}catch{$c.VoiceState.Text=$_.Exception.Message};& $refreshVoice})
 $c.Listen.Add_Click({try{$m=$c.Messages.SelectedItem;if($ctx.connected -and !$ctx.task -and $m.kind -eq 'voice' -and $m.id -match '^[a-f0-9-]{36}$'){& $start 'voice-play' ('/v1/voice/'+$m.id) 'GET' $null}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.StopAudio.Add_Click({if($voice.player){$voice.player.Stop()};$c.StopAudio.Visibility='Collapsed'})
 $c.Refresh.Add_Click({try{
  if($ctx.task -or $ctx.connected){return};$nick=$c.Endpoint.Text.Trim();if(!$script:v613GuestRefresh -and ($nick.Length -lt 2 -or $nick.Length -gt 24)){throw 'Pseudo : 2 à 24 caractères.'};$c.State.Text='Connexion en cours…';$c.Endpoint.IsEnabled=$false;if($script:v613GuestRefresh){& $start 'refresh' '' 'POST' @{refresh_token=$script:v613GuestRefresh}}else{& $start 'guest' '' 'POST' @{}}
 }catch{$c.State.Text=$_.Exception.Message}})
 $c.Disconnect.Add_Click({& $disconnect})
 $c.Full.Add_Click({if($embedded -and $overlay){$overlay.Padding=if($overlay.Padding.Left -gt 0){[Windows.Thickness]::new(0)}else{[Windows.Thickness]::new(12)};$c.Full.ToolTip=if($overlay.Padding.Left -gt 0){'Agrandir'}else{'Réduire'}}else{$dialog.WindowState=if($dialog.WindowState -eq 'Maximized'){'Normal'}else{'Maximized'}}})
 $c.Close.Add_Click($closeChat)
 $c.Filter.Add_SelectionChanged({if($c.Filter.SelectedIndex -in 1,2,3,4){$c.Kind.SelectedIndex=$c.Filter.SelectedIndex-1};& $render;if($c.Filter.SelectedIndex -eq 5 -and $ctx.connected -and !$ctx.task){& $start 'catalog' '/v1/catalog' 'GET' $null}})
 $c.Admin.Add_Click({$script:v6010OpenAfterChat=$true;& $closeChat})
 $c.Copy.Add_Click({$m=$c.Messages.SelectedItem;if($m){[Windows.Clipboard]::SetText([string]$m.raw)}})
 $c.Apply.Add_Click({try{$m=$c.Messages.SelectedItem;if(!$m -or $m.kind -ne 'profile'){throw 'Selectionne un profil graphique.'};Import-V609Profile (Convert-V609Profile $m.raw)}catch{$c.State.Text=$_.Exception.Message}})
 $c.Open.Add_Click({try{$m=$c.Messages.SelectedItem;if(!$m -or $m.kind -notin 'mod','engine'){throw 'Selectionne un lien de mod ou moteur.'};$u=[Uri]::new([string]$m.raw);if($u.Scheme -cne 'https' -or $u.Host -cne 'github.com' -or !$u.IsDefaultPort -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -cnotmatch '^/[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_.-]{1,100}(/releases)?/?$'){throw 'Lien refuse.'};if(Confirm ('Ouvrir ce depot externe ? '+$u.AbsoluteUri)){Start-Process $u.AbsoluteUri}}catch{$c.State.Text=$_.Exception.Message}})
 $c.Messages.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent,[Windows.RoutedEventHandler]{
  param($sender,$eventArgs)
  $source=$eventArgs.OriginalSource
  if($source -isnot [Windows.Controls.Button] -or !$source.Tag){return}
  $m=$source.Tag;if(!$m.id){return}
  $c.Messages.SelectedItem=$m
  $target=switch($m.kind){'file'{'SaveFile'};'voice'{'Listen'};'profile'{'Apply'};'mod'{'Open'};'engine'{'Open'}}
  if($target){$eventArgs.Handled=$true;$c[$target].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 })
 $c.Fill.Add_Click({try{$c.Message.Text=(Get-V609CurrentProfile $script:hubId|ConvertTo-Json -Compress);$c.Kind.SelectedIndex=1}catch{$c.State.Text=$_.Exception.Message}})
 $c.Message.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::Enter -and [Windows.Input.Keyboard]::Modifiers -eq [Windows.Input.ModifierKeys]::None -and $c.Send.IsEnabled){$eventArgs.Handled=$true;$c.Send.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}})
 $c.Send.Add_Click({try{
  if(!$ctx.connected -or $ctx.task){return};$k='chat';$body=$c.Message.Text.Trim();if(!$body){return}
  if($k -eq 'profile'){$body=Convert-V609Profile $body|ConvertTo-Json -Compress}
  $ctx.sent=$c.Message.Text;$c.Send.IsEnabled=$false;& $start 'send' '/v1/messages' 'POST' @{kind=$k;text=$body}
 }catch{$c.State.Text=$_.Exception.Message;$c.Send.IsEnabled=$ctx.connected}})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(300)
 $timer.Add_Tick({
  if($voice.recording){
   $elapsed=([datetime]::UtcNow-$voice.started).TotalSeconds;$c.VoiceProgress.Value=[Math]::Min(18,$elapsed);$c.VoiceState.Text=('● Enregistrement · '+[int]$elapsed+' / 18 s')
   if($elapsed -ge 18){try{Stop-V612Voice $voice $true;$c.VoiceState.Text='Vocal pret. Ecoute ou envoie.'}catch{$c.VoiceState.Text=$_.Exception.Message}}
  }
  & $refreshVoice
  if($ctx.task -and $ctx.task.IsCompleted){
   $op=$ctx.op
   try{
    $res=$ctx.task.GetAwaiter().GetResult()
    try{if(!$res.IsSuccessStatusCode){throw 'Serveur refuse'};$r=$res.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json}finally{$res.Dispose()}
    if(!$ctx.token -and $op -notin 'login','guest','refresh'){return}
    if($op -in 'login','refresh','guest'){
     if(!$r.access_token -or !$r.refresh_token){throw 'Session invalide.'};$ctx.token=[string]$r.access_token;$ctx.refreshToken=[string]$r.refresh_token;$ctx.expires=[datetime]::UtcNow.AddSeconds([int]$r.expires_in);$script:v613GuestRefresh=$ctx.refreshToken;Save-V613Guest $ctx.refreshToken;if($script:v615State){$script:v615State.token=$ctx.token;$script:v615State.until=$ctx.expires;$script:v615State.user=[string]$r.user.id}
    }
    if($op -in 'me','join'){if(!$r.id){throw 'Compte non autorise.'};$ctx.userId=[string]$r.id;if($script:v615State){$script:v615State.user=$ctx.userId};$ctx.voiceEnabled=[bool]$r.voice;$ctx.connected=$true;$c.Endpoint.Text=[string]$r.name;$c.Connection.IsExpanded=$false;$ctx.next=[datetime]::MinValue}
    if($op -eq 'messages'){$ctx.messages=@($r|Where-Object {$_}|Sort-Object @{Expression={$_.pinned};Descending=$true},at,id);if($script:v615State){if($ctx.messages.Count){$last=[datetimeoffset]::Parse([string]$ctx.messages[-1].at).UtcDateTime;if($last -gt $script:v615State.seen){$script:v615State.seen=$last}}};Set-V615Badge 0}
    if($op -eq 'catalog'){$ctx.catalog=@($r|Where-Object {$_})}
    if($op -eq 'file-send'){$c.VoiceState.Text='Fichier envoyé';$ctx.next=[datetime]::MinValue}
    if($op -eq 'file-get'){
     if([string]$r.name -notmatch '^[\p{L}\p{N} _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' -or [string]$r.name -match '\.\.' -or ([string]$r.data).Length -gt 1398104){throw 'Fichier invalide.'}
     $bytes=[Convert]::FromBase64String([string]$r.data);if(!$bytes.Length -or $bytes.Length -gt 1MB){throw 'Fichier invalide.'}
     $f=New-Object Microsoft.Win32.SaveFileDialog;$f.FileName=[string]$r.name;$f.DefaultExt=[IO.Path]::GetExtension([string]$r.name);$f.Filter='Fichier reçu|*'+$f.DefaultExt;$f.OverwritePrompt=$true
     if($f.ShowDialog($win)){if([IO.Path]::GetExtension($f.FileName) -ine $f.DefaultExt){throw 'Extension invalide.'};[IO.File]::WriteAllBytes($f.FileName,$bytes);try{[IO.File]::WriteAllText(($f.FileName+':Zone.Identifier'),"[ZoneTransfer]"+[Environment]::NewLine+"ZoneId=3")}catch{};$c.VoiceState.Text='Fichier enregistré. Analyse-le avant ouverture.'}
    }
    if($op -eq 'voice-send'){$voice.audio='';$c.VoiceState.Text='Vocal envoye';$ctx.next=[datetime]::MinValue}
    if($op -eq 'voice-play'){Play-V612Voice $voice ([string]$r.audio);$c.StopAudio.Visibility='Visible'}
    if($op -eq 'send'){if($c.Message.Text -ceq $ctx.sent){$c.Message.Clear()};$ctx.next=[datetime]::MinValue}
    & $render;if($ctx.connected){$c.State.Text='Connecté au club';$c.Send.IsEnabled=$true}
   }catch{if($op -in 'send','voice-send','voice-play','file-send','file-get' -and $ctx.connected){$c.State.Text='Action non confirmée. Réessaie ou vérifie ta connexion.';$c.Send.IsEnabled=$true}else{& $disconnect;$c.State.Text=if($op -eq 'refresh'){"Session invitée expirée ou indisponible. Contacte l’administrateur si le problème persiste."}else{'Connexion impossible : pseudo, accès invité ou configuration Supabase à vérifier.'}}}
   finally{$ctx.req.Dispose();$ctx.req=$null;$ctx.task=$null;if($op -notin 'send','voice-send','file-send','me','login','refresh','guest','join'){$ctx.next=[datetime]::UtcNow.AddSeconds(8)}}
   if($op -in 'guest','refresh' -and $ctx.token -and !$ctx.connected){& $start 'join' '' 'POST' @{};return}
  }
  if($ctx.connected -and !$ctx.task -and !$voice.recording -and [datetime]::UtcNow -ge $ctx.expires.AddSeconds(-90)){& $start 'refresh' '' 'POST' @{refresh_token=$ctx.refreshToken};return}
  if($ctx.connected -and !$ctx.task -and !$voice.recording -and [datetime]::UtcNow -ge $ctx.next){
   if($c.Filter.SelectedIndex -eq 5){& $start 'catalog' '/v1/catalog' 'GET' $null}else{& $start 'messages' '/v1/messages' 'GET' $null}
  }
 })
 $timer.Start();$script:v609ChatOpen=$true;$script:v6010OpenAfterChat=$false
 if($script:v613GuestRefresh){$c.Endpoint.IsEnabled=$false;& $start 'refresh' '' 'POST' @{refresh_token=$script:v613GuestRefresh}}
 $closedHandler={ $frame.Continue=$false };$escHandler={param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::Escape){$eventArgs.Handled=$true;& $closeChat}}
 try{
  if($embedded){
   $content=$dialog.Content;$dialog.Content=$null;$content.Resources.MergedDictionaries.Add($dialog.Resources)
   $overlay=New-Object Windows.Controls.Border;$overlay.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#15101F');$overlay.Padding=[Windows.Thickness]::new(12);$overlay.Child=$content
   [Windows.Controls.Grid]::SetRowSpan($overlay,[Math]::Max(1,$rootGrid.RowDefinitions.Count));[Windows.Controls.Grid]::SetColumnSpan($overlay,[Math]::Max(1,$rootGrid.ColumnDefinitions.Count));[Windows.Controls.Panel]::SetZIndex($overlay,200)
   foreach($child in @($rootGrid.Children)){if($child -is [Windows.UIElement] -and $child.IsEnabled){$disabled+=,$child;$child.IsEnabled=$false}}
   [void]$rootGrid.Children.Add($overlay);[Windows.Input.KeyboardNavigation]::SetTabNavigation($overlay,[Windows.Input.KeyboardNavigationMode]::Cycle);[void]$c.Close.Focus();$win.Add_Closed($closedHandler);$win.Add_PreviewKeyDown($escHandler);Animate-Workspace $overlay
   [Windows.Threading.Dispatcher]::PushFrame($frame)
  }else{[void]$dialog.ShowDialog()}
 }finally{
  if($embedded){$win.Remove_Closed($closedHandler);$win.Remove_PreviewKeyDown($escHandler);if($overlay){$rootGrid.Children.Remove($overlay);$overlay.Child=$null};foreach($child in $disabled){$child.IsEnabled=$true};try{$dialog.Close()}catch{}}
  $timer.Stop();try{if($voice.recording){Stop-V612Voice $voice $false};if($voice.player){$voice.player.Stop();$voice.player.Dispose()};if($voice.stream){$voice.stream.Dispose()}}catch{};$voice.audio='';$http.Dispose();if($ctx.req){$ctx.req.Dispose()};$c.Token.Clear();$ctx.token='';$ctx.refreshToken='';$script:v609ChatOpen=$false}
 if($script:v6010OpenAfterChat -and $win.IsVisible){$script:v6010OpenAfterChat=$false;Show-V6010Admin}
}

function Set-V613Home($view,[bool]$game,[int]$installed,[int]$ready,[bool]$preview=$false){
 $new=!$game -or !$installed -or !$ready
 $view.FindName('V613HomeTitle').Text=Get-VIText ($(if($new){'Bienvenue dans VIStudio'}else{'Prêt pour ta prochaine session'}))
 $view.FindName('V613HomeSubtitle').Text=Get-VIText ($(if($new){'Prépare ton jeu, choisis ton moteur et rejoins le club.'}else{'Ta bibliothèque, tes réglages et ta communauté.'}))
 $view.FindName('V613Onboarding').Visibility=if($new){'Visible'}else{'Collapsed'}
 $view.FindName('V613StartGuide').Visibility=if($new){'Visible'}else{'Collapsed'}
 $view.FindName('V613StartGuide').Content=Get-VIText ($(if($game -or $installed){"Continuer l’installation"}else{"Commencer l’installation"}))
 $view.FindName('V60QuickPlay').Visibility=if($new){'Collapsed'}else{'Visible'}
 $view.FindName('V613GameStep').Text=Get-VIText ($(if($game){'Jeu sélectionné'}else{'Sélectionner le jeu'}))
 $view.FindName('V613EngineStep').Text=Get-VIText ($(if($installed){'Moteur installé'}else{'Choisir un moteur'}))
 $view.FindName('V613PlayStep').Text=Get-VIText ($(if($ready){'Prêt à jouer'}else{'Vérifier la compatibilité'}))
 if($preview){
  foreach($n in 'VodkaVersion','LarpVersion','MiniVersion','AmdVersion','BogdyVersion'){$view.FindName($n).Text='À installer'}
  foreach($n in 'V609Installed','V609Ready'){$view.FindName($n).Text='0'}
  $view.FindName('V609Count').Text='—';$view.FindName('V609UpdateDetail').Text='Non vérifié';$view.FindName('V608GameState').Text='Aucune installation sélectionnée'
  $view.FindName('V611Admin').Visibility='Collapsed'
 }
}

function Get-V614GameCandidate {
 # Known local selections only; never execute or download anything during detection.
 $paths=@()
 if($hubUI.GamePath.Text){$paths+= $hubUI.GamePath.Text}
 if($ui.GamePath.Text){try{$paths+=Join-Path $ui.GamePath.Text 'game_scarlett_master.exe'}catch{}}
 if($hubGameDir -and (Test-Path -LiteralPath $hubGameDir -PathType Leaf)){try{$saved=(Get-Content -LiteralPath $hubGameDir -Raw -Encoding UTF8).Trim();if(Test-Path -LiteralPath $saved -PathType Container){$paths+=Join-Path $saved 'game_scarlett_master.exe'}else{$paths+=$saved}}catch{}}
 foreach($path in $paths){if($path -and [IO.Path]::GetExtension($path) -ieq '.exe' -and (Test-Path -LiteralPath $path -PathType Leaf)){return $path}}
}
function Get-V614GuideCanAdvance([int]$step,[string]$engine,[bool]$game,[bool]$ready,[bool]$busy){
 if($busy){return $false};switch($step){2{return [bool]$engine};3{return $game};4{return $ready};default{return $true}}
}
function Show-V613InstallGuide([bool]$preview=$false){
 if($script:v614GuideOpen -or (!$preview -and ($script:hubBusy -or $script:job))){return}
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio / Installation" Width="1040" Height="700" MinWidth="830" MinHeight="600" Background="#15101F" Foreground="#EDF2F9" FontFamily="Segoe UI" FontSize="14" WindowStartupLocation="CenterOwner" WindowStyle="None" ResizeMode="CanResizeWithGrip"><Window.Resources><Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="TextWrapping" Value="Wrap"/></Style><Style TargetType="Button"><Setter Property="Foreground" Value="#EFF5FA"/><Setter Property="Background" Value="#382641"/><Setter Property="Padding" Value="15,10"/><Setter Property="Margin" Value="0,0,8,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".83"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#2B1E39"/><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="BorderBrush" Value="#62446B"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style></Window.Resources>
<Grid><Grid.ColumnDefinitions><ColumnDefinition Width="218"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border Padding="20"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#552A59" Offset="0"/><GradientStop Color="#30203F" Offset=".46"/><GradientStop Color="#1C1428" Offset="1"/></LinearGradientBrush></Border.Background><DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="VIStudio" FontSize="22" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock Text="VICE PREMIUM / SETUP" FontSize="10" Foreground="#9BAEC2" Margin="0,4,0,26"/><ItemsControl x:Name="Steps"><ItemsControl.ItemTemplate><DataTemplate><Border Background="{Binding bg}" CornerRadius="9" Padding="12,11" Margin="0,0,0,6"><TextBlock Text="{Binding label}" Foreground="{Binding fg}" FontWeight="SemiBold" FontSize="13"/></Border></DataTemplate></ItemsControl.ItemTemplate></ItemsControl></StackPanel><StackPanel DockPanel.Dock="Bottom"><TextBlock x:Name="Mode" Text="Configuration locale" FontWeight="SemiBold" Foreground="#FFC0DA"/><TextBlock Text="Tes sauvegardes ne sont jamais remplacées par cet assistant." Foreground="#97A8BB" FontSize="12" Margin="0,5,0,0"/></StackPanel><Border/></DockPanel></Border>
<Grid Grid.Column="1" Margin="36,24,34,20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><DockPanel><Button x:Name="Close" Content="✕" DockPanel.Dock="Right" Padding="12,7" Margin="0"/><StackPanel><TextBlock x:Name="Kicker" Foreground="#FFC18C" FontSize="11" FontWeight="Bold"/><TextBlock x:Name="Title" FontSize="35" FontWeight="SemiBold" Margin="0,4,0,0"/><TextBlock x:Name="Subtitle" Foreground="#9FA9BC" Margin="0,6,0,12"/></StackPanel></DockPanel>
<ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto"><Grid Margin="0,6,8,8">
<StackPanel x:Name="P0"><Border Background="#3E264A" CornerRadius="19" Padding="24"><StackPanel><TextBlock Text="CONFIGURATION GUIDÉE" Foreground="#FFC18C" FontSize="11" FontWeight="Bold"/><TextBlock Text="Ta prochaine aventure commence ici." FontSize="27" FontWeight="SemiBold" Margin="0,8,0,0"/><TextBlock Text="Choisis une copie autorisée, identifie son dossier, sélectionne un moteur compatible puis configure ses options. Les étapes sont vérifiées sur ton PC." Margin="0,10,0,0" Foreground="#BCCDDD"/></StackPanel></Border><UniformGrid Columns="3" Margin="0,14,0,0"><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="01  /  JEU" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Copie autorisée et dossier" Margin="0,6,0,0"/></StackPanel></Border><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="02  /  MOTEUR" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Installation et dépendances" Margin="0,6,0,0"/></StackPanel></Border><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="03  /  JOUER" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Profils et vérifications" Margin="0,6,0,0"/></StackPanel></Border></UniformGrid></StackPanel>
<StackPanel x:Name="P1" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock Text="Centre de téléchargement" FontSize="24" FontWeight="Bold"/><TextBlock Text="Pour un fichier torrent distribué avec autorisation, ouvre le centre de téléchargement, sélectionne ton fichier local et le dossier de destination. Aucun jeu ni torrent non autorisé n’est fourni." Margin="0,8,0,14" Foreground="#D4C0E2" TextWrapping="Wrap"/><WrapPanel><Button x:Name="LocalTorrent" Content="Ouvrir le Download Center" Background="#9A3973"/><Button x:Name="Qbit" Content="Installer qBittorrent"/></WrapPanel><TextBlock x:Name="TorrentState" Text="Le téléchargement et le choix des fichiers internes sont gérés par qBittorrent." Foreground="#D4C0E2" TextWrapping="Wrap" Margin="0,5,0,0"/></StackPanel></Border><TextBlock Text="Si ton jeu est déjà installé, continue directement." Margin="0,15,0,0" Foreground="#FFC0DA"/></StackPanel>
<StackPanel x:Name="P2" Visibility="Collapsed"><TextBlock Text="Choisis le moteur que tu souhaites configurer." Foreground="#A9BCCD" Margin="0,0,0,8"/><UniformGrid Columns="2"><Button x:Name="Evodka" Tag="vodka" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="VODKA" FontSize="20" FontWeight="Bold"/><TextBlock Text="NVIDIA / DX12" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Elarp" Tag="larp" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="LarpCity" FontSize="20" FontWeight="Bold"/><TextBlock Text="NVIDIA / profils natifs" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Eminixs" Tag="minixs" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="MiniXS" FontSize="20" FontWeight="Bold"/><TextBlock Text="Presets graphiques" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Eamd" Tag="amd" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="LARP AMD" FontSize="20" FontWeight="Bold"/><TextBlock Text="Panneau graphique natif" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Ebogdy" Tag="bogdy" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="Bogdy" FontSize="20" FontWeight="Bold"/><TextBlock Text="Radeon / lancement non validé" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button></UniformGrid><TextBlock x:Name="EngineNote" Foreground="#FFC0DA" Margin="0,10,0,0"/></StackPanel>
<StackPanel x:Name="P3" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="14" Padding="18"><StackPanel><TextBlock Text="Dossier du jeu / exécutable local" FontSize="20" FontWeight="SemiBold"/><TextBox x:Name="Path" IsReadOnly="True" Margin="0,10,0,10"/><WrapPanel><Button x:Name="Detect" Content="Détecter automatiquement"/><Button x:Name="Browse" Content="Choisir le fichier du jeu" Background="#9A3973"/><Button x:Name="Folder" Content="Choisir un dossier"/></WrapPanel><TextBlock x:Name="GameState" Foreground="#FFC0DA" Margin="0,7,0,0"/></StackPanel></Border><TextBlock Text="La détection vérifie uniquement les chemins déjà connus. Elle ne lance aucun exécutable et ne parcourt pas tous tes disques." Foreground="#A5B6C7" Margin="0,12,0,0"/></StackPanel>
<StackPanel x:Name="P4" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock x:Name="InstallTitle" FontSize="22" FontWeight="Bold"/><TextBlock x:Name="InstallState" Margin="0,10,0,12"/><ProgressBar x:Name="Progress" Height="8" Maximum="100" Foreground="#FF9AC6" Background="#37495A" Visibility="Collapsed"/><TextBlock x:Name="InstallLog" Foreground="#B4C7D7" Margin="0,8,0,10" TextWrapping="Wrap"/><Button x:Name="Install" Content="Installer / compléter le moteur" Background="#9A3973" HorizontalAlignment="Left"/></StackPanel></Border></StackPanel>
<StackPanel x:Name="P5" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock Text="Profil graphique de départ" FontSize="22" FontWeight="Bold"/><ListBox x:Name="Presets" DisplayMemberPath="name" Background="#1A2532" Foreground="#EDF2F9" BorderBrush="#40566A" Margin="0,12,0,8" MaxHeight="220"/><TextBlock x:Name="PresetHint" Foreground="#BCCDDD"/><Button x:Name="Apply" Content="Enregistrer ce profil" Background="#9A3973" HorizontalAlignment="Left" Margin="0,12,0,0"/><TextBlock x:Name="PresetState" Foreground="#FFC0DA" Margin="0,8,0,0"/></StackPanel></Border></StackPanel>
<StackPanel x:Name="P6" Visibility="Collapsed"><Border Background="#432A4A" CornerRadius="16" Padding="24"><StackPanel><TextBlock x:Name="FinalTitle" Text="Vérification finale" FontSize="26" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock x:Name="FinalState" Margin="0,10,0,14"/><WrapPanel><Button x:Name="Play" Content="Lancer le jeu" Background="#9A3973"/><Button x:Name="Optimize" Content="Ouvrir les optimisations"/><Button x:Name="Community" Content="Community"/></WrapPanel></StackPanel></Border></StackPanel>
</Grid></ScrollViewer><Border Grid.Row="2" BorderBrush="#4E355C" BorderThickness="0,1,0,0" Padding="0,12,0,0"><DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="Back" Content="← Retour"/><Button x:Name="Next" Content="Continuer →" Background="#9A3973" MinWidth="142" Margin="0,0,0,6"/></StackPanel><StackPanel><TextBlock x:Name="StepCount" Foreground="#FFC0DA" FontWeight="SemiBold"/><ProgressBar x:Name="GuideProgress" Height="4" Minimum="0" Maximum="7" Foreground="#FF9AC6" Background="#3D2949" Width="140" HorizontalAlignment="Left" Margin="0,5,0,5"/><TextBlock x:Name="Hint" Foreground="#9FA9BC" FontSize="11" TextWrapping="Wrap" MaxWidth="340"/></StackPanel></DockPanel></Border></Grid></Grid></Window>
'@))
 if(!$SelfTest -or !$preview){$d.Owner=if($script:v614PreviewOwner){$script:v614PreviewOwner}else{$win}}
 $c=@{};foreach($n in 'Steps','Mode','Kicker','Title','Subtitle','Close','Back','Next','StepCount','GuideProgress','Hint','P0','P1','P2','P3','P4','P5','P6','Qbit','LocalTorrent','TorrentState','Evodka','Elarp','Eminixs','Eamd','Ebogdy','EngineNote','Path','Detect','Browse','Folder','GameState','InstallTitle','InstallState','Progress','InstallLog','Install','Presets','PresetHint','Apply','PresetState','FinalTitle','FinalState','Play','Optimize','Community'){$c[$n]=$d.FindName($n)}
 $state=@{step=0;engine='';game='';health=$null;fakeReady=$false;lastBusy=$false;action='';presetsFor=''}
 $labels=@('Bienvenue','Obtenir le jeu','Choisir le moteur','Dossier du jeu','Installation','Optimisation','Première session')
 $sub=@('Prépare ta configuration sans perdre tes données.','Sources autorisées uniquement.','Sélectionne le moteur adapté à ton PC.','Vérifie le chemin local avant de poursuivre.','Installation contrôlée par le moteur existant du launcher.','Choisis un point de départ adapté à ta machine.','Vérifie le résultat et ouvre ta première session.')
 $labels=@($labels|ForEach-Object {Get-VIText $_});$sub=@($sub|ForEach-Object {Get-VIText $_})
 if($preview){$c.Mode.Text=(Get-VIText 'APERÇU · simulation sans écriture')}else{$state.game=Get-V614GameCandidate}
 $refresh={
  $busy=!$preview -and ($script:hubBusy -or $script:job)
  $game=if($preview){[bool]$state.game}else{[bool]($state.game -and (Test-Path -LiteralPath $state.game -PathType Leaf))}
  if($state.engine -and !$preview -and !$busy){try{$state.health=Get-EngineReadiness $state.engine $state.game}catch{$state.health=$null}}
  $h=$state.health;$ready=if($preview){$state.fakeReady}else{[bool]($h -and $h.ready)}
  $c.Kicker.Text='VI STUDIO  /  SETUP'
  $c.Title.Text=$labels[$state.step];$c.Subtitle.Text=$sub[$state.step];$c.StepCount.Text=((Get-VIText 'ÉTAPE')+' '+($state.step+1)+' / 7');$c.GuideProgress.Value=$state.step+1
  $c.Steps.ItemsSource=@(for($i=0;$i -lt 7;$i++){[pscustomobject]@{label=(('{0:00}' -f ($i+1))+'  '+$labels[$i]);bg=if($i -eq $state.step){'#693363'}else{'#211629'};fg=if($i -le $state.step){'#FFE0C3'}else{'#91A3B8'}}})
  for($i=0;$i -lt 7;$i++){$c['P'+$i].Visibility=if($i -eq $state.step){'Visible'}else{'Collapsed'}}
  foreach($id in 'vodka','larp','minixs','amd','bogdy'){$c['E'+$id].Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($id -eq $state.engine){'#9A3973'}else{'#35243F'}))}
  $c.EngineNote.Text=if($state.engine){'Sélection : '+$state.engine}else{'Sélectionne un moteur pour continuer.'}
  $c.Path.Text=if($state.game){$state.game}else{'Aucun fichier sélectionné'}
  $c.GameState.Text=if($game){"Fichier local détecté · compatibilité vérifiée à l’étape installation."}else{'Choisis un exécutable local autorisé.'}
  $c.InstallTitle.Text=if($state.engine){'Configuration / '+$state.engine}else{'Installation'}
  $c.InstallState.Text=if($busy){'Opération en cours…'}elseif($ready){'Le moteur est signalé prêt par le launcher.'}elseif($preview){'Simulation : clique sur Installer pour poursuivre.'}elseif(!$h){'État du moteur indisponible.'}elseif(!$h.supported){'Compatibilité non validée sur ce PC. Aucun lancement forcé.'}elseif(!$h.installed){'Moteur non installé ou à réactiver.'}elseif(!$h.deps){'Dépendances à compléter dans le moteur. MiniXS peut les installer ici.'}else{'Installation locale à vérifier.'}
  $c.Progress.Visibility=if($busy){'Visible'}else{'Collapsed'};if($busy){$c.Progress.IsIndeterminate=$hubUI.Progress.IsIndeterminate;$c.Progress.Value=$hubUI.Progress.Value;$c.InstallLog.Text=$hubUI.ActivityDetail.Text+[Environment]::NewLine+$hubUI.LastLine.Text}elseif($state.lastBusy){$c.InstallLog.Text=$hubUI.Status.Text+[Environment]::NewLine+$hubUI.LastLine.Text}
  $state.lastBusy=$busy
  $c.Install.IsEnabled=!$busy -and !$ready -and ($preview -or ($h -and $h.supported -and (!$h.installed -or (!$h.deps -and $state.engine -eq 'minixs'))))
  if($state.step -eq 5 -and $state.presetsFor -ne $state.engine){$state.presetsFor=$state.engine;$c.Presets.ItemsSource=@(Get-V608Presets $state.engine);$c.Presets.SelectedIndex=0}
  $c.Apply.IsEnabled=!$busy -and $state.engine -in 'vodka','amd','minixs' -and [bool]$c.Presets.SelectedItem
  $c.FinalTitle.Text=if($ready){'Prêt pour la première session'}else{'Configuration à vérifier'}
  $c.FinalState.Text=if($preview){"Aperçu simulé : aucun jeu ni moteur réel n’a été modifié."}elseif($ready){'Le contrôle local signale le moteur prêt. Le résultat en jeu reste à confirmer.'}else{'Retourne à Installation pour compléter les éléments manquants.'}
  $c.Play.IsEnabled=$ready -and !$busy -and !$preview -and $state.engine -ne 'bogdy';$c.Optimize.IsEnabled=!$preview -and !$busy;$c.Community.IsEnabled=!$preview -and !$busy
  $c.Next.Content=if($state.step -eq 6){'Terminer'}else{'Continuer →'};$c.Next.IsEnabled=Get-V614GuideCanAdvance $state.step $state.engine $game $ready $busy
  $c.Back.IsEnabled=$state.step -gt 0 -and !$busy;$c.Close.IsEnabled=!$busy
  $c.Hint.Text=if($busy){"L’installation doit se terminer avant de fermer."}elseif($state.step -eq 4 -and !$ready){'Complète les vérifications avant de continuer.'}else{'Tu peux revenir aux étapes précédentes.'}
  foreach($n in 'Mode','EngineNote','GameState','InstallTitle','InstallState','FinalTitle','FinalState','Hint'){$c[$n].Text=Get-VIText ([string]$c[$n].Text)}
  $c.Next.Content=Get-VIText ([string]$c.Next.Content)
 }
 $c.Close.Add_Click({$d.Close()})
 $d.Add_Closing({param($sender,$eventArgs)if(!$preview -and ($script:hubBusy -or $script:job)){$eventArgs.Cancel=$true}})
 $c.Back.Add_Click({if($state.step -gt 0){$state.step--;& $refresh;Animate-Workspace $c['P'+$state.step]}})
 $c.Next.Add_Click({try{
  if(!$c.Next.IsEnabled){return}
  if($state.step -eq 3 -and !$preview){
   if(!$state.game -or !(Test-Path -LiteralPath $state.game -PathType Leaf)){throw 'Fichier local introuvable.'}
   Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs;$hubUI.GamePath.Text=$state.game;$ui.GamePath.Text=Split-Path -Parent $state.game;Store-Preferences;Save-Prefs
  }
  if($state.step -eq 6){$d.Close()}else{$state.step++;& $refresh;Animate-Workspace $c['P'+$state.step]}
 }catch{$c.Hint.Text=$_.Exception.Message}})
 $c.Qbit.Add_Click({if(!$preview){Start-Process 'https://www.qbittorrent.org/download'}})
 $c.LocalTorrent.Add_Click({if($preview){return};try{Open-VIDownloadCenter -Owner $d}catch{$c.TorrentState.Text=$_.Exception.Message}}) foreach($id in 'vodka','larp','minixs','amd','bogdy'){$c['E'+$id].Add_Click({param($sender,$eventArgs)$state.engine=[string]$sender.Tag;$state.fakeReady=$false;& $refresh})}
 $c.Detect.Add_Click({if($preview){$state.game='Exemple / jeu local (simulation)'}else{$state.game=Get-V614GameCandidate};& $refresh})
 $c.Browse.Add_Click({if($preview){$state.game='Exemple / jeu local (simulation)'}else{$f=New-Object Microsoft.Win32.OpenFileDialog;$f.Filter='Exécutable Windows (*.exe)|*.exe';$f.CheckFileExists=$true;if($f.ShowDialog($d)){$state.game=$f.FileName}};& $refresh})
 $c.Folder.Add_Click({try{
  if($preview){$state.game='Exemple / jeu local (simulation)'}else{
   Add-Type -AssemblyName System.Windows.Forms
   $folder=New-Object Windows.Forms.FolderBrowserDialog;$folder.Description='Sélectionner le dossier de ton jeu autorisé';$folder.ShowNewFolderButton=$false
   try{if($folder.ShowDialog() -eq [Windows.Forms.DialogResult]::OK){
    $path=Join-Path $folder.SelectedPath 'game_scarlett_master.exe'
    if(Test-Path -LiteralPath $path -PathType Leaf){$state.game=$path}else{$c.Hint.Text=(Get-VIText 'Aucun fichier attendu ici. Choisis directement le fichier du jeu.');return}
   }}finally{$folder.Dispose()}
  };& $refresh
 }catch{$c.Hint.Text=$_.Exception.Message}})
 $c.Install.Add_Click({try{
  if($preview){$state.fakeReady=$true;& $refresh;return}
  if($script:hubBusy -or $script:job -or !$state.game -or !$state.engine){return}
  if(!(Confirm ('Configurer '+$state.engine+' avec ce fichier local ?'))){return}
  Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs;$hubUI.GamePath.Text=$state.game;$ui.GamePath.Text=Split-Path -Parent $state.game;Store-Preferences;Save-Prefs
  $h=Get-EngineReadiness $state.engine $state.game
  if(!$h.supported){throw 'Moteur non compatible.'}
  if(!$h.installed){
   if($h.recovery.Count -eq 1){Start-Task 'recover' 'Réactivation locale' $false ([string]$h.recovery[0])}
   elseif($h.recovery.Count -gt 1){throw 'Plusieurs versions locales : choisis la version dans la bibliothèque.'}
   elseif($state.engine -eq 'larp'){Start-Task 'install-larp' 'Installation LarpCity'}
   else{Start-Task 'install' ('Installation '+$state.engine)}
  }elseif(!$h.deps -and $state.engine -eq 'minixs'){$hubUI.Deps.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
  else{Update-UI}
  & $refresh
 }catch{$c.InstallLog.Text=$_.Exception.Message}})
 $c.Presets.Add_SelectionChanged({$c.PresetHint.Text=[string]$c.Presets.SelectedItem.hint;$c.Apply.IsEnabled=$state.engine -in 'vodka','amd','minixs' -and [bool]$c.Presets.SelectedItem})
 $c.Apply.Add_Click({try{if(!$preview){if($script:hubId -ne $state.engine){Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs};Invoke-V608Preset $c.Presets.SelectedItem};$c.PresetState.Text=if($preview){'Simulation : profil enregistré'}else{'Profil enregistré pour le prochain lancement.'}}catch{$c.PresetState.Text=$_.Exception.Message}})
 $c.Play.Add_Click({$state.action='play';$d.Close()})
 $c.Optimize.Add_Click({$state.action='optimize';$d.Close()})
 $c.Community.Add_Click({$state.action='community';$d.Close()})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(1)
 $timer.Add_Tick({if($state.step -eq 4 -and ($script:hubBusy -or $state.lastBusy)){& $refresh}})
 & $refresh
 if($preview -and $SelfTest -and $script:v614GuideTest){try{& $script:v614GuideTest $c $state}finally{$d.Close()};return}
 $timer.Start();$script:v614GuideOpen=$true
 try{[void]$d.ShowDialog()}finally{$timer.Stop();$script:v614GuideOpen=$false}
 if(!$preview -and $state.action){
  if($state.action -eq 'community'){Show-V609Chat;return}
  Enter-Engine $state.engine
  if($state.action -eq 'optimize'){Invoke-V60Nav 'Optimize'}
  elseif($state.action -eq 'play' -and (Get-EngineReadiness $state.engine $state.game).ready){$hubUI.Play.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 }
}

function Show-V613NewPlayerPreview {
 # Clone the same visual tree from disk. No real launcher event handlers or writes.
 $view=[Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $hubRoot 'hub-embedded.xaml'),[Text.Encoding]::UTF8))
 Set-V613Home $view $false 0 0 $true
 $view.FindName('LibraryPanel').Visibility='Visible';$view.FindName('WorkspacePanel').Visibility='Collapsed'
 foreach($n in 'V60Hero','V611VodkaArt','V611LarpArt','V611MiniArt','V611AmdArt','V611BogdyArt'){if($hubView.FindName($n).Source){$view.FindName($n).Source=$hubView.FindName($n).Source}}
 $d=New-Object Windows.Window;$d.Owner=$win;$d.Title='VIStudio / Aperçu nouveau joueur';$d.Width=1100;$d.Height=820;$d.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#111925');$d.WindowStartupLocation='CenterOwner'
 $root=New-Object Windows.Controls.DockPanel
 $banner=New-Object Windows.Controls.TextBlock;$banner.Text='APERÇU EN LECTURE SEULE · aucun fichier, moteur ou réglage modifié';$banner.Foreground=[Windows.Media.Brushes]::White;$banner.Margin=[Windows.Thickness]::new(15);[Windows.Controls.DockPanel]::SetDock($banner,'Top');[void]$root.Children.Add($banner)
 [void]$root.Children.Add($view);$d.Content=$root
 foreach($n in 'V613StartGuide','V613GuideHome'){$view.FindName($n).Add_Click({Show-V613InstallGuide $true})}
 foreach($n in 'VISupportHome','VISupportHero','V614CommunityHero','V609Chat','V6010Bubble','V609Share','V609Import','V609Discover','OpenStorage','Check','UpdateAll','V58Updates','V608Export','V608Import','V608Game','V608Publisher','V608LarpGraphics','V608BogdyInfo','VodkaCard','LarpCard','MiniCard','AmdCard','BogdyCard'){$ctrl=$view.FindName($n);if($ctrl){$ctrl.ToolTip='Aperçu : action réelle désactivée';$ctrl.IsEnabled=$false}}
 $script:v614PreviewOwner=$d;try{[void]$d.ShowDialog()}finally{$script:v614PreviewOwner=$null}
}

function Initialize-V609Community {
 foreach($n in 'V609Share','V609ShareGraphics'){($hubView.FindName($n)).Add_Click({try{Show-V609Share}catch{Show-Error $_.Exception.Message}})}
 foreach($n in 'V609Import','V609ImportGraphics'){($hubView.FindName($n)).Add_Click({try{Show-V609Import}catch{Show-Error $_.Exception.Message}})}
 ($hubView.FindName('V609Chat')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V614CommunityHero')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 foreach($n in 'V613StartGuide','V613GuideHome'){($hubView.FindName($n)).Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}})}
 if($ui.NativeNavigation.Parent -is [Windows.Controls.Panel]){
  $guide=New-Object Windows.Controls.Button;$guide.Content="Guide d’installation";$guide.HorizontalContentAlignment='Left';$guide.Padding=[Windows.Thickness]::new(11,10,11,10);$guide.Margin=[Windows.Thickness]::new(0,5,0,4)
  $guide.Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Parent.Children.Add($guide)
 }
 ($hubView.FindName('V612Explore')).Add_Click({($hubView.FindName('V608Favorites')).BringIntoView()})
 ($hubView.FindName('V611Admin')).Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V6010Bubble')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 if($ui.NativeNavigation -is [Windows.Controls.Panel]){
  $communityButton=New-Object Windows.Controls.Button;$communityButton.Content='Community';$communityButton.Margin=[Windows.Thickness]::new(0,5,0,0);$communityButton.Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Children.Add($communityButton)
  $script:v611NativeAdmin=New-Object Windows.Controls.Button;$script:v611NativeAdmin.Content='Mon espace admin';$script:v611NativeAdmin.Margin=[Windows.Thickness]::new(0,5,0,0);$script:v611NativeAdmin.Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Children.Add($script:v611NativeAdmin)
 }
 Sync-V611AdminButton
 # Native Larp pages also get a floating button, outside the embedded hub.
 if($win.Content -is [Windows.Controls.Grid]){
  $script:v6010NativeBubble=New-Object Windows.Controls.Button;$b=$script:v6010NativeBubble;$b.FontSize=22;$b.Content=[Windows.Markup.XamlReader]::Parse('<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="48" Height="48"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" FontSize="22" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/><Border x:Name="Badge" Visibility="Collapsed" Background="#E84E65" CornerRadius="10" HorizontalAlignment="Right" VerticalAlignment="Top" Padding="4,2"><TextBlock x:Name="Count" FontSize="10" FontWeight="Bold" Foreground="White"/></Border></Grid>');$script:v615NativeBadge=$b.Content.FindName('Badge');$script:v615NativeBadgeText=$b.Content.FindName('Count');$b.Width=54;$b.Height=54;$b.HorizontalAlignment='Right';$b.VerticalAlignment='Bottom';$b.Margin=[Windows.Thickness]::new(0,0,20,60);$b.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#9A3973');$b.Style=$hubView.FindResource('V611BubbleStyle');$b.Foreground=[Windows.Media.Brushes]::White;$b.ToolTip='VIStudio Community';$b.Visibility='Collapsed';[Windows.Controls.Grid]::SetColumn($b,1);[Windows.Controls.Grid]::SetRowSpan($b,[Math]::Max(1,$win.Content.RowDefinitions.Count));[Windows.Controls.Panel]::SetZIndex($b,50);[void]$win.Content.Children.Add($b)
  $b.Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
  $toggle={if($script:v6010NativeBubble){$script:v6010NativeBubble.Visibility=if($ui.NativeNavigation.IsVisible -and !$hubView.IsVisible -and $ui.WizardBar.Visibility -ne 'Visible'){'Visible'}else{'Collapsed'}}}
  $hubView.Add_IsVisibleChanged($toggle);$ui.NativeNavigation.Add_IsVisibleChanged($toggle);$ui.WizardBar.Add_IsVisibleChanged($toggle);& $toggle
 }
 $win.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::A -and [Windows.Input.Keyboard]::Modifiers -eq ([Windows.Input.ModifierKeys]::Control -bor [Windows.Input.ModifierKeys]::Shift)){$eventArgs.Handled=$true;try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}}})
 ($hubView.FindName('V609Discover')).Add_Click({try{Show-V43Extensions}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V609InstallApp')).Add_Click({if(!$script:hubBusy -and !$script:job){Open-V58Updates}})
 ($hubView.FindName('V609UpdateEngines')).Add_Click({$hubUI.UpdateAll.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))})
 ($hubView.FindName('V609Dismiss')).Add_Click({$script:v609Dismissed=$script:v609UpdateKey;($hubView.FindName('V609Alert')).Visibility='Collapsed'})

 # Separate artwork layer, with readable gradient overlay even on first launch.
 foreach($pair in @(@('V611VodkaArt',2),@('V611LarpArt',0),@('V611MiniArt',1),@('V611AmdArt',2),@('V611BogdyArt',1))){
  if($script:v60Images.Count){try{$img=[Windows.Media.Imaging.BitmapImage]::new();$img.BeginInit();$img.CacheOption='OnLoad';$img.DecodePixelWidth=900;$img.UriSource=[Uri]::new($script:v60Images[$pair[1]%$script:v60Images.Count],[UriKind]::Absolute);$img.EndInit();$img.Freeze();($hubView.FindName($pair[0])).Source=$img}catch{}}
 }
 if(!$SelfTest){$script:v609Scan=New-Object Windows.Threading.DispatcherTimer;$script:v609Scan.Interval=[TimeSpan]::FromMinutes(15);$script:v609Scan.Add_Tick({try{Start-HubScan}catch{}});$script:v609Scan.Start();$win.Add_Closed({$script:v609Scan.Stop()})}
}
Initialize-V609Community
Initialize-V612Chrome
Start-V615Badge

Load-EnginePrefs;Resolve-HubGame;Update-UI;Select-Tab 'Play'
){$section=$Matches[1];continue}
  if($line -match '^(\s*([A-Za-z0-9_.-]+)\s*=\s*)(.*)
 $heading=$hubView.FindName('V612GraphicsTitle');$info=$hubView.FindName('V612OptimizeInfo');$hint=$hubView.FindName('V612OptimizeText')
 if(!$heading -or !$info -or !$hint){return}
 $active=$script:hubTab -eq 'Graphics' -and $script:v612Optimizing
 $heading.Text=if($active){'Optimisation / '+$Catalog[$script:hubId].label}else{'Graphismes'};$nativeHelp=$hubView.FindName('VINativeHelp');$nativeHelp.Text=switch($script:hubId){'vodka'{'VODKA : Settings > Graphics, PC Setup et F10 en jeu ; F9 pour les mesures. Le lanceur officiel gère les réglages natifs de sa version.'};'minixs'{'MiniXS : presets GPU/VRAM, budget streaming, composants et Lab Runs dans MiniXS Launcher.'};'amd'{'LARP AMD : ouvre le panneau natif AMD installé ; ne pas appliquer de profil NVIDIA.'};'bogdy'{'VIctory Bogdy : consulter la documentation de la version et les réglages Radeon ; aucun preset non vérifié.'};default{'LarpCity : les profils et diagnostics natifs sont disponibles dans son espace NVIDIA dès installation.'}};$hubView.FindName('VINativeLauncher').Content=if($script:hubId -eq 'vodka'){'Ouvrir le launcher natif Vodka'}elseif($script:hubId -eq 'amd'){'Ouvrir le panneau AMD natif'}else{'Ouvrir le projet / launcher officiel'}
 $info.Visibility=if($active){'Visible'}else{'Collapsed'};$hubView.FindName('TabOptimize').Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($active){'#62456D'}else{'#252D40'}));if($active){$hubUI.TabGraphics.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#252D40');$hubView.FindName('VITabTitle').Text=Get-VIText 'Optimisations'}
 $hint.Text=switch($script:hubId){'vodka'{'Series S ou X, puis F10 en jeu. NVIDIA : profil valide requis.'};'minixs'{'Presets et Auto Intelligence selon compatibilite.'};'amd'{'Series S ou X et panneau natif AMD. Aucun profil NVIDIA.'};'bogdy'{'Radeon uniquement. Aucun preset automatique valide.'};default{'Reglages natifs du moteur.'}}
}
function Show-Library {if($script:hubBusy){return};Save-EnginePrefs;$script:hubWorkspace=$false;Update-UI;Update-VIExtraEngines;$quick=$win.FindName('VIQuickSidebar');if($quick){$quick.Visibility='Visible'};$ui.WorkspaceCaption.Text=Get-VIText 'BIBLIOTHÈQUE';$ui.PageTitle.Text=Get-VIText 'Bibliothèque';$ui.PageSubtitle.Text=Get-VIText 'Choisis ton moteur';Animate-Workspace $hubUI.LibraryPanel}
function Enter-Engine([string]$Id){if($script:hubBusy -or $script:job){return};Save-EnginePrefs;$script:v612Optimizing=$false;$script:hubId=$Id;Load-EnginePrefs;Save-Prefs;if($Id -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)){$script:hubWorkspace=$false;Select-Page 'Home';return};$script:hubWorkspace=$true;Update-UI;Select-Tab 'Play';Animate-Workspace $hubUI.WorkspacePanel}
function Start-Task([string]$Action,[string]$Label,[bool]$Preview=$false,[string]$Version='',[bool]$ModValue=$false){
 if($script:hubBusy -or $script:job){return};if($script:hubScanProcess -and !$script:hubScanProcess.HasExited){$script:hubScanProcess.Kill();$script:hubScanProcess.Dispose();$script:hubScanProcess=$null;$script:hubScanTimer.Stop();$hubUI.ScanState.Text=(Get-VIText 'Recherche remplacée par une opération manuelle')};Save-Prefs;$dir=Join-Path $Hub 'operations';Ensure-Dir $dir;$stamp=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6);$script:hubRequest=Join-Path $dir ($stamp+'.json');$script:hubLog=Join-Path $dir ($stamp+'.log');$script:hubErrlog=Join-Path $dir ($stamp+'.err.log');Write-Json $script:hubRequest ([ordered]@{action=$Action;id=$script:hubId;preview=$Preview;version=$Version;game=$hubUI.GamePath.Text;profile=[string]$hubUI.Profile.SelectedItem.Content;console=[string]$hubUI.ConsoleMode.SelectedItem.Content;scene=$hubUI.Scene.Text;mod=if($Action -eq 'toggle-mod'){$ModValue}else{[bool]$hubUI.UseMod.IsChecked};auto=$false});$ps=Join-Path $PSHOME 'powershell.exe';$workerFile=if($Action -in 'home-place','home-spa','home-loader'){New-V605Worker}else{Join-Path $hubRoot 'worker.ps1'};$arg='-NoLogo -NoProfile -ExecutionPolicy Bypass -File "'+$workerFile+'" -Request "'+$script:hubRequest+'"';$script:hubWorker=Start-Process -FilePath $ps -ArgumentList $arg -WorkingDirectory $hubRoot -WindowStyle Hidden -RedirectStandardOutput $script:hubLog -RedirectStandardError $script:hubErrlog -PassThru;$script:hubActivity=$Label;$script:hubAction=$Action;if($Action -eq 'play-vodka'){try{$runtime=Engine-Runtime 'vodka' (Engine-State 'vodka');$gp='-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "'+(Join-Path $hubRoot 'v41-guide-overlay.ps1')+'" -Engine vodka -Runtime "'+$runtime+'" -WorkerPid '+$script:hubWorker.Id+' -SessionStart "'+[datetimeoffset]::Now.ToString('o')+'" -Metrics';if(!$hubUI.UseMod.IsChecked){$gp+=' -SuppressMod'};$null=Start-V60Hidden (Join-Path $PSHOME 'powershell.exe') $gp}catch{Write-Startup ('Vodka guide : '+$_.Exception.Message)}};$script:hubStarted=Get-Date;$script:hubBusy=$true;$script:hubLastOutcome='';$hubUI.LogText.Text='';$hubUI.V43ActivitySteps.Text='';$hubUI.V43ActivitySteps.Visibility='Collapsed';$hubUI.Status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#C6B3F5');$hubUI.ActivityDetail.Text='Préparation…';try{$null=$script:hubWorker.Handle}catch{};$hubUI.CancelCheck.Visibility=if($Action -eq 'check' -and !$hubUI.AutoUpdate.IsChecked){'Visible'}else{'Collapsed'};$hubUI.Progress.Visibility='Visible';$hubUI.Progress.IsIndeterminate=$true;$hubUI.Status.Text=$Label;$hubUI.LastLine.Text='Operation en cours...';Update-UI
}
function Find-LastHubLog {
 if($script:hubLog -and (Test-Path -LiteralPath $script:hubLog)){return}
 $dir=Join-Path $Hub 'operations';if(Test-Path -LiteralPath $dir){$last=Get-ChildItem -LiteralPath $dir -File -Filter '*.log'|Where-Object {$_.Name -notmatch '^(scan-)|\.err\.log$'}|Sort-Object LastWriteTime -Descending|Select-Object -First 1;if($last){$script:hubLog=$last.FullName}}
}
function Read-HubLog {
 Find-LastHubLog
 if(!$script:hubLog -or !(Test-Path -LiteralPath $script:hubLog)){return}
 $raw=@(Get-Content -LiteralPath $script:hubLog -Tail 160 -ErrorAction SilentlyContinue)
 $lines=@($raw|Where-Object {$_ -and $_ -notmatch '^(PROGRESS|STUDIO_PROGRESS|RESULT|STUDIO_WORKER_RESULT)='})
 if($lines.Count){$hubUI.LastLine.Text=[string]$lines[-1];$newText=$lines -join "`r`n";if($hubUI.LogPanel.Visibility -eq 'Visible' -and $hubUI.LogText.Text -ne $newText){$hubUI.LogText.Text=$newText;$hubUI.LogText.ScrollToEnd()}}
 $stageText=$raw -join "`n";$stages=@();if($stageText -match 'SHA-256 et taille verifies|Archive deja telechargee et verifiee'){$stages+='✓ Téléchargement vérifié'};if($stageText -match 'Moteur verifie et installe|Version locale reconnue'){$stages+='✓ Moteur installé'};if($stageText -match 'Agility SDK et DLSS presents'){$stages+='✓ Dépendances présentes'};if($stageText -match 'Copie independante de la progression|Progression importee'){$stages+='✓ Progression copiée'};if($stageText -match 'RESULT=0'){$stages+='✓ Opération réussie'};if($stages.Count){$hubUI.V43ActivitySteps.Text=$stages -join '  ·  ';$hubUI.V43ActivitySteps.Visibility='Visible'};$progress=$raw|Where-Object {$_ -match '^(?:STUDIO_)?PROGRESS=(?:\d+|indeterminate)$'}|Select-Object -Last 1
 if($progress -match '^(?:STUDIO_)?PROGRESS=indeterminate$'){$hubUI.Progress.IsIndeterminate=$true}elseif($progress -match '^(?:STUDIO_)?PROGRESS=(\d+)$'){$hubUI.Progress.IsIndeterminate=$false;$hubUI.Progress.Value=[int]$Matches[1]}
 if($script:hubBusy -and $script:hubStarted){$elapsed=(Get-Date)-$script:hubStarted;$hubUI.ActivityDetail.Text=('{0:mm\:ss}' -f $elapsed)+$(if(!$hubUI.Progress.IsIndeterminate){' · Téléchargement '+[int]$hubUI.Progress.Value+' %'}else{' · Traitement en cours'})}
}
function Complete-HubTask {
 $process=$script:hubWorker;if(!$process){return};$code=$null;$result=$null;$message=''
 try{$process.WaitForExit();try{$code=$process.ExitCode}catch{};try{$result=Read-Json ($script:hubRequest+'.result.json')}catch{};if($result -and $null -ne $result.code){if($null -eq $code -or $code -eq 0){$code=[int]$result.code};$message=[string]$result.message};if($null -eq $code -and (Test-Path -LiteralPath $script:hubLog)){$mark=Get-Content -LiteralPath $script:hubLog -Tail 40|Where-Object {$_ -match '^RESULT=[01]$'}|Select-Object -Last 1;if($mark -match '^RESULT=([01])$'){$code=[int]$Matches[1]}}}catch{$message=$_.Exception.Message}finally{$process.Dispose();$script:hubWorker=$null;$script:hubBusy=$false;$hubUI.CancelCheck.Visibility='Collapsed';$hubUI.Progress.IsIndeterminate=$false;$hubUI.Progress.Visibility='Collapsed'}
 $ok=$null -ne $code -and $code -eq 0
 try{Read-HubLog}catch{}
 $script:hubLastOutcome=if($ok){'Terminé'}else{'À vérifier'};$hubUI.Status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($ok){'#91E2B1'}else{'#FF9A9A'}));$hubUI.Status.Text=if($ok){'✓  '+$script:hubActivity+' terminée'}else{'!  '+$script:hubActivity+' : échec ou résultat partiel'};$hubUI.ActivityDetail.Text=if($ok){'Opération terminée · état local actualisé'}else{'Consulte le journal pour le détail'}
 if(!$ok){if(!$message -and (Test-Path -LiteralPath $script:hubLog)){$message=Get-Content -LiteralPath $script:hubLog -Tail 60|Where-Object {$_ -match '^ERREUR :'}|Select-Object -Last 1};$hubUI.LogPanel.Visibility='Visible';$hubUI.LogToggle.Content='Masquer le journal';try{Read-HubLog}catch{};if($message){$hubUI.LastLine.Text=$message}}
 if($ok -and $script:hubId -eq 'minixs' -and $script:hubAction -in 'mod','toggle-mod','rollback-mod','prepare-v43'){try{$ms=Get-EngineModStatus 'minixs';$hubUI.UseMod.IsChecked=[bool]($ms -and $ms.enabled);Save-Prefs}catch{}}
 try{if($ok -and $script:hubAction -in 'home-place','home-spa','home-loader' -and $script:hubId -in 'vodka','minixs'){$hubUI.UseMod.IsChecked=$true;Save-Prefs};if($ok -and $script:hubAction -in 'install','recover','switch'){$script:hubLocalEngine=''};Update-UI;Update-Metrics;if($ok -and $script:hubAction -in 'install','deps','recover','switch','import','prepare-v43' -and $script:hubWorkspace){Select-Tab 'Play';$health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if($health.ready){$hubUI.LastLine.Text='Moteur prêt : clique sur Jouer.'}elseif($health.installed){$hubUI.LastLine.Text='Moteur installé : termine les étapes restantes.'}else{$hubUI.LastLine.Text='Installation terminée, état local à vérifier.'}};$script:hubRefreshError=''}catch{$script:hubRefreshError=$_.Exception.Message;Write-Startup ('Actualisation moteur : '+$script:hubRefreshError);$hubUI.ActivityDetail.Text='Actualisation à réessayer · bouton Actualiser'}
 try{Refresh-Status}catch{}
}
$hubTimer=New-Object System.Windows.Threading.DispatcherTimer;$hubTimer.Interval=[TimeSpan]::FromSeconds(1)
$hubTimer.Add_Tick({
 if($script:hubWorker){try{if($script:hubWorker.HasExited){Complete-HubTask}else{Read-HubLog}}catch{Write-Startup ('Suivi opération : '+$_.Exception.Message);$hubUI.ActivityDetail.Text='Suivi interrompu : '+$_.Exception.Message};return}
 if($script:job -or $script:hubBusy -or $script:page -ne 'Engines' -or $hubUI.LocalVersions.IsDropDownOpen -or $hubUI.Profile.IsDropDownOpen -or $hubUI.ConsoleMode.IsDropDownOpen){return}
 if(((Get-Date)-$script:hubRefreshAt).TotalSeconds -ge 5){$script:hubRefreshAt=Get-Date;try{Update-UI;$script:hubRefreshError=''}catch{if($script:hubRefreshError -ne $_.Exception.Message){$script:hubRefreshError=$_.Exception.Message;Write-Startup ('Actualisation moteur : '+$script:hubRefreshError)};$hubUI.ActivityDetail.Text='Actualisation à réessayer'}}
});if(!$SelfTest){$hubTimer.Start()}
$hubUI.LarpCard.Add_Click({Enter-Engine 'larp'});$hubUI.MiniCard.Add_Click({Enter-Engine 'minixs'});$hubUI.AmdCard.Add_Click({Enter-Engine 'amd'});$hubUI.BogdyCard.Add_Click({Enter-Engine 'bogdy'});$hubUI.VodkaCard.Add_Click({Enter-Engine 'vodka'})
$hubUI.BackLibrary.Add_Click({Show-Library});$hubView.FindName('VINativeLauncher').Add_Click({try{
  if($script:hubBusy -or $script:job){return}
  switch($script:hubId){
    'vodka'{$health=Get-EngineReadiness 'vodka' $hubUI.GamePath.Text;$native=if($health.runtime){Join-Path $health.runtime 'vodka-launcher.exe'}else{$null};if($native -and (Test-Path -LiteralPath $native -PathType Leaf)){Start-Process -FilePath $native -WorkingDirectory $health.runtime}else{Start-Process 'https://github.com/skuza-oss/vodka/releases'}}
    'minixs'{Start-Process 'https://github.com/Androtim/MiniXS-Launcher/releases'}
    'amd'{if((Get-EngineReadiness 'amd' $hubUI.GamePath.Text).installed){Start-Task 'amd-settings' 'Reglages natifs AMD'}else{Start-Process 'https://github.com/iceboerg00/larp-amd'}}
    'bogdy'{Start-Process 'https://github.com/ByBogdy/victory-bogdy'}
    'larp'{if(Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf){Open-Legacy 'Profiles'}else{Start-Process 'https://github.com/larpcity/larp'}}
  }
}catch{Show-Error $_.Exception.Message}});$hubUI.TabPlay.Add_Click({Select-Tab 'Play'});$hubUI.TabGraphics.Add_Click({Invoke-V60Nav 'Graphics'});$hubView.FindName('TabOptimize').Add_Click({Invoke-V60Nav 'Optimize'});$hubUI.TabVersions.Add_Click({Select-Tab 'Versions'});$hubUI.TabSaves.Add_Click({Select-Tab 'Saves'});$hubUI.TabMods.Add_Click({Select-Tab 'Mods'});$hubUI.TabMetrics.Add_Click({Invoke-V60Nav 'Metrics'});$hubUI.QuickGraphics.Add_Click({Select-Tab 'Graphics'});$hubUI.GraphicsDone.Add_Click({Save-Prefs;Update-Workspace;Select-Tab 'Play'})
$hubUI.UseMod.Add_Click({if(!$script:hubLoading){Save-Prefs}});$hubUI.Scene.Add_LostFocus({if(!$script:hubLoading){Save-Prefs}})
$hubUI.Profile.Add_SelectionChanged({if(!$script:hubLoading){Update-Plan;Save-Prefs;Update-Workspace}});$hubUI.ConsoleMode.Add_SelectionChanged({if(!$script:hubLoading){Update-Plan;Save-Prefs;Update-Workspace}})
$hubUI.SetupAction.Add_Click({try{if($script:hubNext -eq 'recover'){$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if($h.recovery.Count -eq 1){Start-Task 'recover' 'Réactivation locale' $false ([string]$h.recovery[0])};return};if($script:hubNext -eq 'choose-version'){Select-Tab 'Versions';return};if($script:hubNext -eq 'open-larp'){Enter-Engine 'larp';return};if($script:hubNext -eq 'install-larp'){if(Confirm 'Télécharger et installer LarpCity NVIDIA 1.3.0 officiel ? Aucun écrasement des données existantes.') {Start-Task 'install-larp' 'Installation LarpCity NVIDIA'};return};$target=switch($script:hubNext){'install'{'Install'};'deps'{'Deps'};'browse'{'Browse'};'import'{'ImportSave'}};if($target){$hubUI[$target].RaiseEvent([System.Windows.RoutedEventArgs]::new([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent))}}catch{Show-Error $_.Exception.Message}})
$hubUI.Browse.Add_Click({try{$d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Executable Windows (*.exe)|*.exe';$d.Title='Sélectionner ton jeu local autorisé';if($d.ShowDialog($win)){$hubUI.GamePath.Text=$d.FileName;$ui.GamePath.Text=(Split-Path -Parent $d.FileName);Store-Preferences;Save-Prefs;Update-UI}}catch{Show-Error $_.Exception.Message}})
$hubUI.CancelCheck.Add_Click({try{if($script:hubWorker -and !$script:hubWorker.HasExited -and $hubUI.CancelCheck.Visibility -eq 'Visible'){$script:hubWorker.Kill();$script:hubWorker.WaitForExit();$script:hubWorker.Dispose();$script:hubWorker=$null;$script:hubBusy=$false;$hubUI.Progress.Visibility='Collapsed';$hubUI.CancelCheck.Visibility='Collapsed';$hubUI.Status.Text=(Get-VIText 'Recherche ignorée');$hubUI.LastLine.Text=(Get-VIText 'Tu peux jouer sans vérifier les versions.');Update-UI}}catch{Show-Error $_.Exception.Message}});$hubUI.UpdateAll.Add_Click({try{if(Confirm 'Mettre a jour les moteurs et Menyoo deja installes ? Versions stables seulement, backups conserves.'){Start-Task 'check-all' 'Mise a jour globale'}}catch{Show-Error $_.Exception.Message}});$hubUI.Check.Add_Click({try{Start-Task 'check' 'Recherche des versions officielles'}catch{Show-Error $_.Exception.Message}})
$hubUI.NativeGraphics.Add_Click({Open-Legacy 'Profiles'});$hubUI.NativeNvidia.Add_Click({Open-Legacy 'Adaptive'});$hubUI.NativeMods.Add_Click({Open-Legacy 'Mods'});$hubUI.NativeVersions.Add_Click({Open-Legacy 'Settings'});$hubUI.OpenLegacy.Add_Click({try{Open-Legacy}catch{Show-Error $_.Exception.Message}});$hubUI.OpenLegacyMetrics.Add_Click({try{Open-Legacy 'Diagnostics'}catch{Show-Error $_.Exception.Message}})
$hubUI.Play.Add_Click({try{switch($script:hubId){'larp'{Open-Legacy 'Home';Start-JobAction 'launch'};'minixs'{if($hubUI.ConsoleMode.SelectedItem.Content -eq 'Series X' -and !(Confirm 'Series X : surveiller la VRAM. Tester en Series S si instable. Continuer ?')){return};Start-Task 'play-mini' 'Session MiniXS'};'amd'{Start-Task 'play-amd' 'Session LARP AMD'};'vodka'{Start-Task 'play-vodka' 'Session VODKA'}}}catch{Show-Error $_.Exception.Message}})
$hubUI.Install.Add_Click({try{if(Confirm ('Installer la dernière version stable de '+$Catalog[$script:hubId].label+' depuis GitHub ?'+$(if($script:hubId -eq 'vodka'){' Chaque version a ses propres sauvegardes et mods. Les anciens restent sur disque ; pas de migration automatique.'}else{''}))){Start-Task 'install' ('Installation '+$script:hubId)}}catch{Show-Error $_.Exception.Message}})
$hubUI.Preview.Add_Click({try{if(Confirm 'Installer une version RC expérimentale dans un dossier distinct ?') {Start-Task 'install' 'Installation RC' $true}}catch{Show-Error $_.Exception.Message}})
$hubUI.Switch.Add_Click({try{if($hubUI.LocalVersions.SelectedItem){$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$h.installed){Start-Task 'recover' 'Réactivation locale' $false ([string]$hubUI.LocalVersions.SelectedItem);return};Start-Task 'switch' 'Changement de version' $false ([string]$hubUI.LocalVersions.SelectedItem)}}catch{Show-Error $_.Exception.Message}})
$hubUI.AmdNative.Add_Click({try{Start-Task 'amd-settings' 'Reglages natifs AMD'}catch{Show-Error $_.Exception.Message}});$hubUI.Deps.Add_Click({try{if($script:hubId -eq 'vodka'){if(Confirm 'Télécharger les composants vérifiés via le script officiel Vodka ?'){Start-Task 'deps' 'Composants Vodka'};return};if(Confirm 'Exécuter les commandes officielles MiniXS get-d3d12 et get-dlss pour télécharger les dépendances ?'){Start-Task 'deps' 'Installation Agility + DLSS'}}catch{Show-Error $_.Exception.Message}})
$hubUI.ImportSave.Add_Click({try{if(Confirm 'Copier la progression LarpCity dans cette version ? Aucun écrasement si elle existe.'){Start-Task 'import' 'Copie de progression'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V43PrepareSetup.Add_Click({try{if(Confirm 'Préparer le moteur, ses composants, la progression et Menyoo ?'){Start-Task 'prepare-v43' 'Préparation automatique'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V43Extensions.Add_Click({try{Show-V43Extensions}catch{Show-Error $_.Exception.Message}})
$hubUI.V43GuidePrefs.Add_Click({try{Show-V43GuideDialog;Update-UI}catch{Show-Error $_.Exception.Message}})
$hubUI.V43Prepare.Add_Click({try{if(Confirm 'Préparer les dépendances, importer la progression si absente et installer Menyoo ? Aucun écrasement des sauvegardes.'){Start-Task 'prepare-v43' 'Préparation automatique'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V41HubKeys.Add_Click({try{if($script:hubBusy -or $script:job){return};Show-V41KeyDialog $script:hubId (Engine-Runtime $script:hubId (Engine-State $script:hubId));Update-UI}catch{Show-Error $_.Exception.Message}})
$hubUI.InstallMod.Add_Click({try{if(Confirm 'Installer ou mettre a jour Menyoo depuis sa release officielle ? Les anciens fichiers seront sauvegardes.'){Start-Task 'mod' 'Installation / mise a jour Menyoo'}}catch{Show-Error $_.Exception.Message}})
$hubUI.RollbackHubMod.Add_Click({try{if(Confirm 'Restaurer la version precedente de Menyoo ?'){Start-Task 'rollback-mod' 'Restauration Menyoo'}}catch{Show-Error $_.Exception.Message}});$hubUI.ModOn.Add_Click({try{Start-Task 'toggle-mod' 'Activation Menyoo' $false '' $true}catch{Show-Error $_.Exception.Message}});$hubUI.ModOff.Add_Click({try{Start-Task 'toggle-mod' 'Desactivation Menyoo' $false '' $false}catch{Show-Error $_.Exception.Message}});$hubUI.AutoUpdate.Add_Click({try{if($hubUI.AutoUpdate.IsChecked -and !(Confirm 'Installer les futures versions stables des moteurs deja installes ? Les anciennes versions seront conservees.')){$hubUI.AutoUpdate.IsChecked=$false};Save-Prefs}catch{Show-Error $_.Exception.Message}});$hubUI.ModPage.Add_Click({Start-Process 'https://github.com/joeplenty/menyoo-dx12/blob/main/docs/INSTALL.md'|Out-Null});$hubUI.OpenStorage.Add_Click({try{Open-Location $Hub}catch{Show-Error $_.Exception.Message}});$hubUI.Folder.Add_Click({try{if($script:hubId -eq 'larp'){Open-Location (Join-Path $Base 'Larp')}else{Open-Location (Engine-Runtime $script:hubId (Engine-State $script:hubId))}}catch{Show-Error $_.Exception.Message}})
$hubUI.RefreshLocal.Add_Click({try{Update-UI;Update-Metrics;$hubUI.ActivityDetail.Text='État des fichiers actualisé'}catch{Show-Error $_.Exception.Message}})
$hubUI.LogToggle.Add_Click({if($hubUI.LogPanel.Visibility -eq 'Visible'){$hubUI.LogPanel.Visibility='Collapsed';$hubUI.LogToggle.Content='Afficher le journal'}else{$hubUI.LogPanel.Visibility='Visible';$hubUI.LogToggle.Content='Masquer le journal';try{Read-HubLog}catch{}}})
$hubUI.CopyLog.Add_Click({try{if($hubUI.LogText.Text){[System.Windows.Clipboard]::SetText($hubUI.LogText.Text);$hubUI.ActivityDetail.Text='Journal copié'}}catch{Show-Error $_.Exception.Message}})
$hubUI.OpenLog.Add_Click({try{if($script:hubLog -and (Test-Path -LiteralPath $script:hubLog)){Start-Process notepad.exe -ArgumentList ('"'+$script:hubLog+'"')|Out-Null}else{Open-Location $Hub}}catch{Show-Error $_.Exception.Message}});$hubUI.RefreshMetrics.Add_Click({Update-Metrics})
function Refresh-EmbeddedHub {Update-UI;Update-VIExtraEngines;if($script:hubWorkspace -and $script:hubTab -eq 'Metrics'){Update-Metrics}}
function Show-EmbeddedHub {Resolve-HubGame;Show-Library;Update-VIExtraEngines}
$script:hubScanProcess=$null
$script:hubScanTimer=New-Object System.Windows.Threading.DispatcherTimer;$script:hubScanTimer.Interval=[TimeSpan]::FromSeconds(2)
$script:hubScanTimer.Add_Tick({try{if($script:hubScanProcess -and $script:hubScanProcess.HasExited){$code=$script:hubScanProcess.ExitCode;$script:hubScanProcess.Dispose();$script:hubScanProcess=$null;$script:hubScanTimer.Stop();$hubUI.ScanState.Text=if($code -eq 0){'Versions officielles vérifiées'}else{'Vérification partielle : réessayer depuis la bibliothèque'};if(!$script:hubBusy -and !$script:job){Refresh-EmbeddedHub}}}catch{$hubUI.ScanState.Text='Vérification interrompue';$script:hubScanTimer.Stop()}})
function Start-HubScan {if($SelfTest -or $script:hubScanProcess -or $script:hubBusy -or $script:job){return};if($hubUI.AutoUpdate.IsChecked){Start-Task 'check-all' 'Mises à jour automatiques';return};if($prefs.autoupdates){Start-Task 'check-native-auto' 'Mise à jour automatique NVIDIA';return};$dir=Join-Path $Hub 'operations';Ensure-Dir $dir;$stamp='scan-'+[guid]::NewGuid().ToString('N');$req=Join-Path $dir ($stamp+'.json');Write-Json $req @{action='check';auto=$false};$arg='-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+(Join-Path $hubRoot 'worker.ps1')+'" -Request "'+$req+'"';$script:hubScanProcess=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -WindowStyle Hidden -RedirectStandardOutput (Join-Path $dir ($stamp+'.log')) -RedirectStandardError (Join-Path $dir ($stamp+'.err.log')) -PassThru;$hubUI.ScanState.Text='Recherche des versions en arrière-plan…';$script:hubScanTimer.Start()}
. (Join-Path $hubRoot 'v52-ui.ps1')
. (Join-Path $hubRoot 'v53\actions.ps1')
. (Join-Path $hubRoot 'v54\actions.ps1')
# V58 software releases are distinct from native engine updates.
$hubUI.V58Updates=$hubView.FindName('V58Updates');$hubUI.V58UpdatesWorkspace=$hubView.FindName('V58UpdatesWorkspace');$hubUI.V58Version=$hubView.FindName('V58Version')
if(!$hubUI.V58Updates -or !$hubUI.V58UpdatesWorkspace -or !$hubUI.V58Version){throw 'V58 update controls absent'}
$hubUI.V58Version.Text='Launcher V'+(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
function Set-V60UpdateStatus([string]$text){
 foreach($n in 'V60UpdateStatus','V60WorkspaceStatus','V60NativeStatus'){if($hubUI[$n]){$hubUI[$n].Text=$text}}
}
function Start-V60Hidden([string]$file,[string]$arguments){
 $psi=New-Object Diagnostics.ProcessStartInfo
 $psi.FileName=$file;$psi.Arguments=$arguments;$psi.WorkingDirectory=$Base;$psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 return [Diagnostics.Process]::Start($psi)
}
function Start-V606Detached([string]$file,[string]$arguments){
 # Use the Windows breakaway flag when the parent job allows it. No console window.
 try{
  if(!('VI606.ProcessStart' -as [type])){Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace VI606 {
 public static class ProcessStart {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  private struct STARTUPINFO {
   public int cb; public string lpReserved,lpDesktop,lpTitle; public int dwX,dwY,dwXSize,dwYSize,dwXCountChars,dwYCountChars,dwFillAttribute,dwFlags;
   public short wShowWindow,cbReserved2; public IntPtr lpReserved2,hStdInput,hStdOutput,hStdError;
  }
  [StructLayout(LayoutKind.Sequential)] private struct PROCESS_INFORMATION {public IntPtr hProcess,hThread; public int dwProcessId,dwThreadId;}
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
  private static extern bool CreateProcessW(string app,StringBuilder cmd,IntPtr pa,IntPtr ta,bool inherit,uint flags,IntPtr env,string cwd,ref STARTUPINFO si,out PROCESS_INFORMATION pi);
  [DllImport("kernel32.dll")] private static extern bool CloseHandle(IntPtr h);
  public static int Start(string file,string args,string cwd){
   STARTUPINFO si=new STARTUPINFO();si.cb=Marshal.SizeOf(typeof(STARTUPINFO));
   PROCESS_INFORMATION pi;var cmd=new StringBuilder("\""+file+"\" "+args);
   if(!CreateProcessW(file,cmd,IntPtr.Zero,IntPtr.Zero,false,0x09000000,IntPtr.Zero,cwd,ref si,out pi))return -Marshal.GetLastWin32Error();
   try{return pi.dwProcessId;}finally{CloseHandle(pi.hThread);CloseHandle(pi.hProcess);}
  }
 }
}
'@}
  $id=[VI606.ProcessStart]::Start($file,$arguments,$Base)
  if($id -gt 0){return [Diagnostics.Process]::GetProcessById($id)}
  Write-Startup ('Updater breakaway indisponible : '+$id)
 }catch{Write-Startup ('Updater breakaway : '+$_.Exception.Message)}
 try{
  # No optional startup structure: some Windows providers reject its creation flags.
  $r=Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine=('"'+$file+'" -WindowStyle Hidden '+$arguments);CurrentDirectory=$Base}
  if($r.ReturnValue -eq 0 -and $r.ProcessId){return [Diagnostics.Process]::GetProcessById([int]$r.ProcessId)}
  Write-Startup ('Updater WMI indisponible : '+$r.ReturnValue)
 }catch{Write-Startup ('Updater WMI : '+$_.Exception.Message)}
 # Standard hidden subprocess remains available; persistent logging and restart finally still apply.
 return (Start-V60Hidden $file $arguments)
}
function Open-V58Updates([string]$channel='Preview') {
 if($script:hubBusy -or $script:job){Set-V60UpdateStatus 'Une operation est en cours. Reessaie apres sa fin.';return}
 if($script:viUpdateProcess -and !$script:viUpdateProcess.HasExited){return}
 $file=Join-Path $hubRoot 'v58\Update-Studio.ps1';if(!(Test-Path -LiteralPath $file)){throw 'Gestionnaire de mise a jour absent.'}
 $name='Local\VIStudioUpdate-'+[guid]::NewGuid().ToString('N')
 $script:viStatusPath=Join-Path ([IO.Path]::GetTempPath()) ($name.Substring(6)+'.txt')
 $script:viCloseEvent=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::AutoReset,$name)
 $args='-NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'" -Channel '+$channel+' -CloseEvent "'+$name+'" -StatusPath "'+$script:viStatusPath+'" -LauncherPid '+$PID
 try{$script:viUpdateProcess=Start-V606Detached (Join-Path $PSHOME 'powershell.exe') $args}catch{$script:viCloseEvent.Dispose();$script:viCloseEvent=$null;throw}
 foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){$button.IsEnabled=$false;$button.Content='Mise a jour en cours...'}
 Set-V60UpdateStatus 'Recherche des mises a jour...'
 $script:viClosePending=$false
 $script:viUpdateTimer=New-Object Windows.Threading.DispatcherTimer
 $script:viUpdateTimer.Interval=[TimeSpan]::FromMilliseconds(250)
 $script:viUpdateTimer.Add_Tick({
  try{
   if(Test-Path -LiteralPath $script:viStatusPath){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($script:viStatusPath))}catch{}}
   if($script:viCloseEvent -and $script:viCloseEvent.WaitOne(0)){$script:viClosePending=$true}
   if($script:viClosePending -and !$script:viUpdateProcess.HasExited -and !$script:hubBusy -and !$script:job -and !($script:hubScanProcess -and !$script:hubScanProcess.HasExited)){$script:viClosePending=$false;$win.Close()}
   if($script:viUpdateProcess.HasExited){
    $script:viUpdateTimer.Stop();$script:viCloseEvent.Dispose();$script:viCloseEvent=$null;$exit=$script:viUpdateProcess.ExitCode;$script:viUpdateProcess.Dispose();$script:viUpdateProcess=$null
    if(Test-Path -LiteralPath $script:viStatusPath){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($script:viStatusPath))}catch{};Remove-Item -LiteralPath $script:viStatusPath -Force -ErrorAction SilentlyContinue}elseif($exit -ne 0){Set-V60UpdateStatus 'Verification impossible. Reessaie.'}
    foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){$button.Content=if($script:v607Available){'Installer V'+$script:v607Available}else{'Verifier les mises a jour'};$button.IsEnabled=$true}
   }
  }catch{$script:viUpdateTimer.Stop();Set-V60UpdateStatus $_.Exception.Message}
 })
 $script:viUpdateTimer.Start()
}

function Set-V607Availability([string]$state){
 $script:v607Available=$null
 if($state -match '^AVAILABLE ([0-9]+\.[0-9]+\.[0-9]+)$'){
  $script:v607Available=$Matches[1];$label='Installer V'+$script:v607Available
  Set-V60UpdateStatus ('Mise a jour disponible : V'+$script:v607Available)
 }elseif($state -eq 'CURRENT'){
  $label='Verifier les mises a jour';Set-V60UpdateStatus 'Aucune nouvelle mise a jour disponible.'
 }else{
  $label='Verifier les mises a jour';Set-V60UpdateStatus 'Verification indisponible. Clique pour reessayer.'
 }
 foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){
  $button.Content=$label;$button.IsEnabled=$true
  if($script:v607Available){$button.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#FFC0DA');$button.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#321D3C')}
  else{$button.ClearValue([Windows.Controls.Control]::BackgroundProperty);$button.ClearValue([Windows.Controls.Control]::ForegroundProperty)}
 }
 if(Get-Command Update-V609Dashboard -ErrorAction SilentlyContinue){$rel=@();try{$rel=@(Read-Json (Join-Path $Hub 'releases.json'))}catch{};Update-V609Dashboard $rel}
}
function Start-V607Check {
 if($script:viUpdateProcess -or $script:v607CheckProcess){return}
 $file=Join-Path $hubRoot 'v58\Update-Studio.ps1';if(!(Test-Path -LiteralPath $file)){return}
 $script:v607CheckPath=Join-Path ([IO.Path]::GetTempPath()) ('VIStudio-check-'+[guid]::NewGuid().ToString('N')+'.txt')
 $args='-NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'" -CheckOnly -StatusPath "'+$script:v607CheckPath+'"'
 try{$script:v607CheckProcess=Start-V60Hidden (Join-Path $PSHOME 'powershell.exe') $args}catch{Set-V607Availability 'ERROR';return}
 $script:v607CheckStarted=[datetime]::UtcNow
 Set-V60UpdateStatus 'Recherche des mises a jour...'
 $script:v607CheckPoll=New-Object Windows.Threading.DispatcherTimer;$script:v607CheckPoll.Interval=[TimeSpan]::FromMilliseconds(300)
 $script:v607CheckPoll.Add_Tick({
  if(!$script:v607CheckProcess){$script:v607CheckPoll.Stop();return}
  if(!$script:v607CheckProcess.HasExited){
   if(([datetime]::UtcNow-$script:v607CheckStarted).TotalSeconds -lt 90){return}
   try{$script:v607CheckProcess.Kill()}catch{}
  }
  $script:v607CheckPoll.Stop();$script:v607CheckProcess.Dispose();$script:v607CheckProcess=$null
  $state='ERROR';if(Test-Path -LiteralPath $script:v607CheckPath){try{$state=[IO.File]::ReadAllText($script:v607CheckPath).Trim()}catch{};Remove-Item -LiteralPath $script:v607CheckPath -Force -ErrorAction SilentlyContinue}
  if(!$script:viUpdateProcess){Set-V607Availability $state}
 })
 $script:v607CheckPoll.Start()
}

function Register-V60UpdateButton($button){
 $button.Content='Verifier les mises a jour'
 $button.ToolTip='Verification automatique. Clique sur Installer quand une version est disponible. Clic droit : canal stable ou restauration.'
 $button.Add_Click({try{if($script:v607Available){Open-V58Updates}else{Start-V607Check}}catch{Set-V60UpdateStatus $_.Exception.Message}})
 $menu=New-Object Windows.Controls.ContextMenu
 $stable=New-Object Windows.Controls.MenuItem;$stable.Header='Versions stables uniquement';$stable.Add_Click({try{Open-V58Updates 'Stable'}catch{Set-V60UpdateStatus $_.Exception.Message}})
 $restore=New-Object Windows.Controls.MenuItem;$restore.Header='Restaurer la version precedente';$restore.Add_Click({try{Open-V58Updates 'Restore'}catch{Set-V60UpdateStatus $_.Exception.Message}})
 [void]$menu.Items.Add($stable);[void]$menu.Items.Add($restore);$button.ContextMenu=$menu
}
$hubUI.V60UpdateStatus=$hubView.FindName('V60UpdateStatus');$hubUI.V60WorkspaceStatus=$hubView.FindName('V60WorkspaceStatus')
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace){Register-V60UpdateButton $button}



# V59 glass skin: retain existing named controls, command bindings and engine logic.
function New-V59Brush([string]$a,[string]$b){
 $c=[System.Windows.Media.ColorConverter];$g=[System.Windows.Media.LinearGradientBrush]::new($c::ConvertFromString($a),$c::ConvertFromString($b),[System.Windows.Point]::new(0,0),[System.Windows.Point]::new(1,1));$g.Freeze();return $g
}
function Set-V59Glass {
 $script:v59Root=$win.Content
 if($script:v59Root -isnot [System.Windows.Controls.Grid] -or $script:v59Root.ColumnDefinitions.Count -ne 2){return}
 $script:v59Sidebar=$script:v59Root.Children[0];$script:v59Main=$ui.WizardBar.Parent
 $script:v59Footer=$script:v59Root.Children[2]
 $script:v59Header=@($script:v59Main.Children|Where-Object {$_ -is [System.Windows.Controls.Border] -and [System.Windows.Controls.Grid]::GetRow($_) -eq 0})|Select-Object -First 1
 $win.Title='VIStudio | '+(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
 $win.Background=New-V59Brush '#FF10151E' '#FF151C29'
 $panel=New-V59Brush '#FF1B2331' '#FF151C27'
 $inset=New-V59Brush '#FF202B39' '#FF171E2A'
 $edge=[System.Windows.Media.BrushConverter]::new().ConvertFromString('#665F759B')
 $q=New-Object 'System.Collections.Generic.Queue[System.Windows.DependencyObject]';$q.Enqueue($script:v59Root)
 while($q.Count -gt 0){
  $node=$q.Dequeue()
  if($node -is [System.Windows.Controls.Border] -and $node.Background -is [System.Windows.Media.SolidColorBrush]){
   $color=$node.Background.Color.ToString()
   if($color -in '#FF141B29','#FF111522','#FF141A27','#FF1D2739','#FF101725','#FF182234','#FF1A2232'){
    $node.Background=$panel
    if($node.CornerRadius.TopLeft -ge 10){$node.BorderBrush=$edge;$node.BorderThickness=[System.Windows.Thickness]::new(1)}
   }elseif($color -in '#FF1B2435','#FF202740','#FF222A3B'){$node.Background=$inset}
  }
  if($node -is [System.Windows.Controls.TextBlock]){
   if($node.Text -eq 'ULTIMATE UX / V43'){$node.Text='GLASS EDITION / V59'}
   elseif($node.Text -eq 'V55 · Projet non officiel'){$node.Text='V59 · Projet indépendant'}
   elseif($node.Text -like 'VI STUDIO V43*'){$node.Text='VISTUDIO  /  GLASS EDITION  •  Moteurs indépendants'}
  }
  foreach($child in [System.Windows.LogicalTreeHelper]::GetChildren($node)){if($child -is [System.Windows.DependencyObject]){$q.Enqueue($child)}}
 }
 if($script:v59Sidebar -is [System.Windows.Controls.Border]){$script:v59Sidebar.Background=New-V59Brush '#FF171E29' '#FF121821';$script:v59Sidebar.CornerRadius=[System.Windows.CornerRadius]::new(24);$script:v59Sidebar.BorderBrush=$edge}
 $script:v59Root.ColumnDefinitions[0].Width=[System.Windows.GridLength]::new(218);if($script:v59Header){$script:v59Header.Padding=[Windows.Thickness]::new(4,0,4,5)};$ui.PageTitle.FontSize=21;$ui.PageSubtitle.FontSize=11
 $legacy=$win.FindName('V52Construction');if($legacy){$legacy.Visibility='Collapsed'}
 # Construction & Spa removed from navigation; old files are left untouched.
 $ui.WizardBar.Background=New-V59Brush '#F02C435E' '#F039294C';$ui.WizardBar.CornerRadius=[System.Windows.CornerRadius]::new(24);$ui.WizardBar.BorderBrush=$edge;$ui.WizardBar.BorderThickness=[System.Windows.Thickness]::new(1);$ui.WizardBar.Padding=[System.Windows.Thickness]::new(28,20,28,20)
 $ui.WizardTitle.FontSize=32;$ui.WizardHint.FontSize=16;$ui.WizardProgress.Height=7
 $ui.WizardNext.MinWidth=176;$ui.WizardBack.MinWidth=120;$ui.WizardCancel.MinWidth=165
 $ui.WizardNext.Content='Continuer'
 $script:v59WizardActive=$false
 $ui.WizardBar.Add_IsVisibleChanged({try{Update-V59WizardLayout}catch{Write-Startup ('V59 assistant : '+$_.Exception.Message)}})
 $win.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [System.Windows.Input.Key]::Escape -and $script:v59WizardActive -and !$script:job){$eventArgs.Handled=$true;Invoke-Safe {Store-Preferences;Close-Wizard}}})
}
function Update-V59WizardLayout {
 if($ui.WizardBar.Visibility -eq 'Visible' -and !$script:v59WizardActive){
  $script:v59WizardActive=$true;$script:v59OldWindowState=$win.WindowState;$script:v59OldColumn=$script:v59Root.ColumnDefinitions[0].Width
  $script:v59Sidebar.Visibility='Collapsed';$script:v59Root.ColumnDefinitions[0].Width=[System.Windows.GridLength]::new(0)
  if($script:v59Footer){$script:v59Footer.Visibility='Collapsed'};if($script:v59Header){$script:v59Header.Visibility='Collapsed'}
  $win.WindowState='Maximized'
 }elseif($ui.WizardBar.Visibility -ne 'Visible' -and $script:v59WizardActive){
  $script:v59WizardActive=$false;$script:v59Root.ColumnDefinitions[0].Width=$script:v59OldColumn;$script:v59Sidebar.Visibility='Visible'
  if($script:v59Footer){$script:v59Footer.Visibility='Visible'};if($script:v59Header){$script:v59Header.Visibility='Visible'}
  $win.WindowState=$script:v59OldWindowState
 }
}
Set-V59Glass

# V60 common engine navigation and local-image home.
function Sync-V60Navigation {
 if(!$script:v60Nav){return}
 $active=$hubUI.WorkspacePanel.IsVisible -and $script:hubWorkspace
 $script:v60Nav.Visibility=if($active){'Visible'}else{'Collapsed'}
 $quick=$win.FindName('VIQuickSidebar');if($quick){$quick.Visibility=if($active -or $ui.NativeNavigation.Visibility -eq 'Visible'){'Collapsed'}else{'Visible'}}
 if(!$active){return}
 $hubUI.WorkspaceTabs.Visibility='Visible';$hubView.FindName('TabOptimize').Visibility='Visible';$hubView.FindName('TabOptimize').IsEnabled=!$script:hubBusy;if(Get-Command Sync-V604EngineImage -ErrorAction SilentlyContinue){Sync-V604EngineImage}
 $nativeReady=$script:hubId -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)
 foreach($key in $script:v60NavButtons.Keys){
  $b=$script:v60NavButtons[$key]
  $target=if($key -eq 'Optimize'){'Graphics'}else{$key}
  $t=$hubUI['Tab'+$target]
  $available=$nativeReady -or $key -in 'Graphics','Optimize','Metrics' -or ($t -and $t.IsEnabled -and $t.Visibility -eq 'Visible');$b.Visibility=if($available){'Visible'}else{'Collapsed'};$b.IsEnabled=(!$script:hubBusy -and !$script:job -and $available)
  $b.Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if(($key -eq 'Optimize' -and $script:v612Optimizing -and $script:hubTab -eq 'Graphics') -or ($key -ne 'Optimize' -and $script:hubTab -eq $target -and !($key -eq 'Graphics' -and $script:v612Optimizing))){'#3C3554'}else{'#111522'}))
 }
}
function Invoke-V60Nav([string]$key){
 if($script:hubBusy -or $script:job -or $key -notin 'Play','Graphics','Optimize','Metrics','Saves','Mods','Versions'){return}
 if($script:hubId -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf) -and $key -ne 'Construction'){
  $native=@{Play='Home';Graphics='Profiles';Optimize='Adaptive';Metrics='Diagnostics';Saves='Saves';Mods='Mods';Versions='Settings'}
  Select-Page $native[$key];return
 }
 if($key -eq 'Optimize'){if(!$hubUI.TabGraphics.IsEnabled -or $hubUI.TabGraphics.Visibility -ne 'Visible'){return};$script:v612Optimizing=$true;Select-Tab 'Graphics';if(Get-Command Update-V612Optimization -ErrorAction SilentlyContinue){Update-V612Optimization}}
 else{$script:v612Optimizing=$false;Select-Tab $key}
 Sync-V60Navigation
}
function Show-V60Hero {
 if(!$script:v60Images.Count){return}
 try{
  $bitmap=New-Object Windows.Media.Imaging.BitmapImage;$bitmap.BeginInit();$bitmap.CacheOption='OnLoad';$bitmap.DecodePixelWidth=1600
  $bitmap.UriSource=[Uri]::new($script:v60Images[$script:v60ImageIndex],[UriKind]::Absolute);$bitmap.EndInit();$bitmap.Freeze()
  $first=$hubView.FindName('V60Hero');$second=$hubView.FindName('V607HeroNext')
  $dots=$hubView.FindName('V607ImageDots');$dots.Text=(@(for($i=0;$i -lt $script:v60Images.Count;$i++){if($i -eq $script:v60ImageIndex){[char]0x25CF}else{[char]0x25CB}}) -join '  ')
  if(!$first.Source -or $SelfTest -or ![Windows.SystemParameters]::ClientAreaAnimation){$first.Source=$bitmap;$second.Source=$null;return}
  $second.Source=$bitmap
  $fade=[Windows.Media.Animation.DoubleAnimation]::new(0.0,0.86,[Windows.Duration]::new([TimeSpan]::FromMilliseconds(650)))
  $fade.Add_Completed({$front=$hubView.FindName('V607HeroNext');$back=$hubView.FindName('V60Hero');$back.Source=$front.Source;$front.BeginAnimation([Windows.UIElement]::OpacityProperty,$null);$front.Opacity=0;$front.Source=$null})
  $second.BeginAnimation([Windows.UIElement]::OpacityProperty,$fade)
 }catch{Write-Startup ('Image locale ignoree : '+$_.Exception.Message)}
}
function Initialize-V60Layout {
 $script:v60Nav=New-Object Windows.Controls.StackPanel;$script:v60Nav.Visibility='Collapsed'
 $script:v60NavButtons=@{}
 if($ui.NativeNavigation.Parent -is [Windows.Controls.Panel]){
  $parent=$ui.NativeNavigation.Parent;$idx=$parent.Children.IndexOf($ui.NativeNavigation);$parent.Children.Insert($idx+1,$script:v60Nav)
  foreach($spec in @(@('Play','Jouer',0xE80F),@('Graphics','Graphismes',0xE7F4),@('Optimize','Optimisations',0xE950),@('Metrics','Performances',0xE9D2),@('Saves','Progression',0xE8B7),@('Mods','Mods',0xE74C),@('Versions','Versions',0xE713))){
   $button=New-Object Windows.Controls.Button;$button.Tag=$spec[0];$button.HorizontalContentAlignment='Left';$button.BorderThickness=[Windows.Thickness]::new(0);$button.Padding=[Windows.Thickness]::new(11,10,11,10);$button.Margin=[Windows.Thickness]::new(0,0,0,4);$button.MinHeight=34
   $row=New-Object Windows.Controls.StackPanel;$row.Orientation='Horizontal';$icon=New-Object Windows.Controls.TextBlock;$icon.Text=[string][char]$spec[2];$icon.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets');$icon.Width=28;$icon.FontSize=16;$icon.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#D3C0F2');$label=New-Object Windows.Controls.TextBlock;$label.Text=Get-VIText $spec[1];$label.FontSize=13;[void]$row.Children.Add($icon);[void]$row.Children.Add($label);$button.Content=$row
   $button.Add_Click({param($sender,$eventArgs)try{Invoke-V60Nav ([string]$sender.Tag)}catch{Show-Error $_.Exception.Message}})
   [void]$script:v60Nav.Children.Add($button);$script:v60NavButtons[$spec[0]]=$button
  }
  $hubUI.WorkspacePanel.Add_IsVisibleChanged({Sync-V60Navigation})
  $ui.NativeNavigation.Add_IsVisibleChanged({Sync-V60Navigation})
  $native=New-Object Windows.Controls.Button;$native.HorizontalContentAlignment='Left';$native.Margin=[Windows.Thickness]::new(0,9,0,4);$native.Padding=[Windows.Thickness]::new(11,10,11,10);$hubUI.V60NativeUpdate=$native;Register-V60UpdateButton $native
  [void]$ui.NativeNavigation.Children.Add($native)
  $status=New-Object Windows.Controls.TextBlock;$status.TextWrapping='Wrap';$status.FontSize=12;$status.Margin=[Windows.Thickness]::new(5,0,0,6);$status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#D7C6EB');$hubUI.V60NativeStatus=$status;[void]$ui.NativeNavigation.Children.Add($status)
 }
 $script:v60Images=@(1..3|ForEach-Object {Join-Path $Base ('assets\vice-'+$_+'.jpg')}|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf})
 $script:v60ImageIndex=0;Show-V60Hero
 $next=$hubView.FindName('V60NextImage');$next.Visibility='Collapsed';$next.IsEnabled=$false
 $next.Add_Click({if($script:v60Images.Count){$script:v60ImageIndex=($script:v60ImageIndex+1)%$script:v60Images.Count;Show-V60Hero}})
 ($hubView.FindName('V60QuickPlay')).Add_Click({$id=$script:hubId;if($script:hubHealth -and !$script:hubHealth[$id].ready){$other=@('vodka','larp','minixs','amd','bogdy'|Where-Object {$script:hubHealth[$_].ready}|Select-Object -First 1);if($other.Count){$id=$other[0]}};Enter-Engine $id})
 if(!$SelfTest -and $script:v60Images.Count -gt 1){$script:v60ImageTimer=New-Object Windows.Threading.DispatcherTimer;$script:v60ImageTimer.Interval=[TimeSpan]::FromSeconds(6);$script:v60ImageTimer.Add_Tick({if($hubUI.LibraryPanel.IsVisible -and !$script:hubBusy){$script:v60ImageIndex=($script:v60ImageIndex+1)%$script:v60Images.Count;Show-V60Hero}});$script:v60ImageTimer.Start();$win.Add_Closed({$script:v60ImageTimer.Stop()})}
 $result=Join-Path $Base 'VI59-update-result.txt';if(!$SelfTest -and (Test-Path -LiteralPath $result -PathType Leaf)){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($result));Remove-Item -LiteralPath $result -Force}catch{}}
 Sync-V60Navigation
}
Initialize-V60Layout

# V59.0.4 compact studio: capability-based installation, no blind loader copying.
function Get-V604Capabilities([string]$id,[string]$runtime,[bool]$installed){
 $o=[ordered]@{runtime=$runtime;hook='';mods='';place=$false;spa=$false;scene=$false;pad=$false;message='Installe le moteur pour commencer.';sceneMessage='Scene3D non verifie.'}
 if(!$installed -or !$runtime){return [pscustomobject]$o}
 try{
  $hooks=@(foreach($rel in 'bin\ViceHook.dll','mods\ViceHook.dll','bin\mods\ViceHook.dll','ViceHook.dll','localappdata\larp\mods\ViceHook.dll','localappdata\victory\mods\ViceHook.dll'){ $p=Join-Path $runtime $rel;if(Test-V52PE $p){$p}})
  if($hooks.Count -ne 1){$o.message=if($hooks.Count){'Plusieurs ViceHook detectes : chargeur ambigu.'}else{'ViceHook x64 absent. Installe un chargeur compatible avec ce moteur.'};return [pscustomobject]$o}
  $o.hook=$hooks[0]
  $known=@(foreach($rel in 'mods','bin\mods','localappdata\larp\mods','localappdata\victory\mods'){ $d=Join-Path $runtime $rel;if(Test-Path -LiteralPath $d -PathType Container){if(@(Get-ChildItem -LiteralPath $d -Filter '*.asi' -File -ErrorAction SilentlyContinue|Where-Object {Test-V52PE $_.FullName}).Count){$d}}})
  if($known.Count -gt 1){$o.message='Plusieurs dossiers ASI possibles : installation refusee.';return [pscustomobject]$o}
  if($known.Count -eq 1){$o.mods=$known[0]}elseif($id -in 'larp','vodka'){$o.mods=Join-Path $runtime 'mods'}else{$o.message='Dossier ASI non confirme : installe un mod compatible au moteur en premier.';return [pscustomobject]$o}
  if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
  $ex=[VI53.PeExports]::Read($o.hook)
  $required=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion')
  $missing=@($required|Where-Object {$_ -cnotin $ex});if($missing.Count){$o.message='ViceHook incomplet : '+($missing -join ', ');return [pscustomobject]$o}
  $o.pad='getPadState' -cin $ex
  $o.spa=Test-V52PE (Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native\bin\VISpaLab.asi')
  $o.place=(@('spawnObject','createTexture','drawImage'|Where-Object {$_ -cnotin $ex}).Count -eq 0) -and (Test-V52PE (Join-Path $hubRoot 'v53\VIPlaceLab.asi'))
  $o.message='ViceHook et dossier ASI detectes. Compatibilite statique uniquement : test en jeu requis.'
  $hosts=@(foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){ $p=Join-Path $runtime $rel;if(Test-V52PE $p){$p}})
  if($hosts.Count -eq 1 -and 'spawnObject' -cin $ex){$he=[VI53.PeExports]::Read($hosts[0]);$o.scene=('viper_scene3d_register_glb' -cin $he -and 'viper_scene3d_submit' -cin $he -and (Test-V52PE (Join-Path $hubRoot 'v54\VISceneLab.asi')))}
  $o.sceneMessage=if($o.scene){'Scene3D disponible (test en jeu requis).'}else{'Scene3D absent ou incomplet : le jacuzzi anime ne peut pas etre charge.'}
 }catch{$o.message='Verification impossible : '+$_.Exception.Message}
 return [pscustomobject]$o
}
function Get-V604Current {
 $health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text
 Get-V604Capabilities $script:hubId $health.runtime ([bool]$health.installed)
}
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
function Update-V604Construction {
 if(!$hubView.FindName('V604Compatibility')){return}
 $t=Get-V604Current
 $busy=$script:hubBusy -or $script:job
 ($hubView.FindName('V604Compatibility')).Text=$t.message
 $f=$hubView.FindName('V604InstallFurniture');$s=$hubView.FindName('V604InstallSpa')
 $f.IsEnabled=!$busy;$s.IsEnabled=!$busy
 $f.Content=if($t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){'Meubles : Riptide installe'}elseif($t.mods -and (Test-V52PE (Join-Path $t.mods 'VIPlaceLab.asi'))){'Meubles : installer / verifier'}else{'Installer les meubles'}
 ($hubView.FindName('V604FurnitureState')).Text=if($t.place){'Catalogue natif disponible · Ctrl+Maj+B'}else{$t.message}
 ($hubView.FindName('V604SpaState')).Text=if($t.scene){'Jacuzzi anime Scene3D disponible.'}elseif($t.spa){'Spa natif disponible. '+$t.sceneMessage}else{$t.sceneMessage}
 ($hubView.FindName('V604Prepare')).IsEnabled=(!$busy -and $script:hubId -in 'larp','minixs','amd','vodka' -and !$t.hook -and [bool]$t.runtime)
 ($hubView.FindName('V604OpenMods')).IsEnabled=[bool]$t.mods
 $allowed=if($script:hubId -in 'vodka','minixs'){[bool]$hubUI.UseMod.IsChecked}else{$true}
 $keys=Get-V604Keys $script:hubId $t.runtime $allowed
 ($hubView.FindName('V604Commands')).Text=$keys
 $hubUI.V41PlayKeys.Text=$keys
}
function Install-V604Native([string]$kind){
 if($script:hubBusy -or $script:job){throw 'Operation en cours.'};Assert-Idle
 $t=Get-V604Current
 if($kind -eq 'place' -and $t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){throw 'Riptide est deja installe. Utilise son constructeur pour eviter deux menus de placement concurrents.'}
 if($kind -eq 'place' -and !$t.place){throw $t.message}
 if($kind -eq 'spa' -and !$t.spa){throw $t.message}
 if($kind -eq 'scene' -and !$t.scene){throw $t.sceneMessage}
 $plan=@()
 if($kind -eq 'place'){
  if(Test-Path -LiteralPath (Join-Path $t.mods 'VIHomeStudio.asi')){throw 'Ancien constructeur detecte. Aucun remplacement.'}
  $plan+=@{src=(Join-Path $hubRoot 'v53\VIPlaceLab.asi');dst=(Join-Path $t.mods 'VIPlaceLab.asi');keep=$false}
  for($i=0;$i -lt 9;$i++){$n='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$n));dst=(Join-Path (Split-Path -Parent $t.hook) ('VIPlaceArt\'+$n));keep=$false}}
 }elseif($kind -eq 'spa'){
  $dir=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native'
  $plan+=@{src=(Join-Path $dir 'bin\VISpaLab.asi');dst=(Join-Path $t.mods 'VISpaLab.asi');keep=$false}
  $plan+=@{src=(Join-Path $dir 'spa-native.ini');dst=(Join-Path $t.mods 'VISpaLab\spa-native.ini');keep=$true}
 }else{
  $dir=Join-Path $hubRoot 'v54'
  $plan+=@{src=(Join-Path $dir 'VISceneLab.asi');dst=(Join-Path $t.mods 'VISceneLab.asi');keep=$false}
  $plan+=@{src=(Join-Path $dir 'scene55.ini');dst=(Join-Path $t.mods 'VISceneLab\scene55.ini');keep=$true}
  for($i=0;$i -lt 24;$i++){$n='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $dir ('frames\'+$n));dst=(Join-Path $t.mods ('VISceneLab\'+$n));keep=$false}}
 }
 foreach($p in $plan){if(!(Test-Path -LiteralPath $p.src -PathType Leaf)){throw ('Fichier local absent : '+(Split-Path -Leaf $p.src))}}
 if(!(Confirm ('Installer '+$kind+' pour '+$Catalog[$script:hubId].label+' ? Mode Histoire hors ligne. Compatibilite statique seulement. Aucun fichier existant different ne sera remplace.'))){return}
 Copy-V52ModFiles $plan
 if($script:hubId -in 'vodka','minixs'){$hubUI.UseMod.IsChecked=$true;Save-Prefs}
 Update-UI;Update-V604Construction
 $hubUI.Status.Text=(Get-VIText 'Mod installe');$hubUI.LastLine.Text=(Get-VIText 'Fichiers verifies. Teste le chargement en jeu.')
}

# V59.0.5: prepare the documented loader and local plugin in one background operation.
function Get-V605Layout([string]$id,[string]$runtime){
 switch($id){
 'larp' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=''}}
 'amd' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=(Join-Path $runtime 'bin\xinput1_4.dll')}}
 'vodka' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=(Join-Path $runtime 'xinput1_4.dll')}}
 'minixs' {[pscustomobject]@{mods=(Join-Path $runtime 'localappdata\larp\mods');proxy=''}}
 default {throw 'Ce fork exige un chargeur deja valide. Aucune installation automatique forcee.'}
 }
}
function Get-V605LoaderPlan($layout,[string]$stage){
 $src=Join-Path $stage 'mods'
 $hook=Join-Path $src 'ViceHook.dll';$asi=Join-Path $src 'Kerosene.asi'
 foreach($p in $hook,$asi){if(!(Test-V52PE $p)){throw 'Archive Kerosene non reconnue.'}}
 if(!(Test-Path -LiteralPath (Join-Path $src 'Kerosene') -PathType Container)){throw 'Donnees Kerosene absentes.'}
 $plan=@(@{src=$hook;dst=(Join-Path $layout.mods 'ViceHook.dll');keep=$false},@{src=$asi;dst=(Join-Path $layout.mods 'Kerosene.asi');keep=$false})
 if($layout.proxy){$p=Join-Path $stage 'bin\xinput1_4.dll';if(!(Test-V52PE $p)){throw 'Chargeur x64 absent.'};$plan+=@{src=$p;dst=$layout.proxy;keep=$false}}
 foreach($f in Get-ChildItem -LiteralPath (Join-Path $src 'Kerosene') -File -Recurse){$rel=$f.FullName.Substring($src.Length+1);$plan+=@{src=$f.FullName;dst=(Join-Path $layout.mods $rel);keep=($f.Name -in 'settings.ini','state.ini')}}
 return $plan
}
function Invoke-V605Install([string]$id,[string]$game,[string]$kind){
 Assert-Idle
 if($kind -notin 'place','spa','loader'){throw 'Action construction invalide.'}
 $health=Get-EngineReadiness $id $game
 if(!$health.installed -or !$health.runtime){throw 'Installe ce moteur avant de continuer.'}
 $t=Get-V604Capabilities $id $health.runtime $true;$plan=@();$stage=$null
 try{
  if(!$t.hook){
   $all=@(foreach($relative in 'ViceHook.dll','bin\ViceHook.dll','mods\ViceHook.dll','bin\mods\ViceHook.dll','localappdata\larp\mods\ViceHook.dll','localappdata\victory\mods\ViceHook.dll'){if(Test-Path -LiteralPath (Join-Path $health.runtime $relative)){$relative};if(Test-Path -LiteralPath (Join-Path $health.runtime ($relative+'.disabled'))){$relative+'.disabled'}})
   if($all.Count){throw 'ViceHook present mais ambigu, desactive ou incompatible. Aucun remplacement.'}
   $layout=Get-V605Layout $id $health.runtime
   if($id -eq 'larp' -and $health.version -notmatch '^v?1\.[3-9]\.') {throw 'Version LarpCity native non confirmee. Utilise Installer Riptide dans les options avancees.'}
   $release=[pscustomobject]@{name='Kerosene-0.10.2-alpha-larp.zip';url='https://github.com/ACDevkit/Kerosene/releases/download/v0.10.2-alpha/Kerosene-0.10.2-alpha-larp.zip';hash='09f676c91e06bfd9a51e638588f7f458307cdb94a07adc0d8b2ce0551d1b7c2b';size=3977108}
   Write-Host 'Preparation du chargeur officiel Kerosene 0.10.2.'
   $zip=Fetch-Asset $release;$stage=Join-Path $Hub ('.home-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;Expand-Safe $zip $stage
   $plan+=@(Get-V605LoaderPlan $layout $stage);$t.hook=Join-Path $stage 'mods\ViceHook.dll';$t.mods=$layout.mods;$hookDestination=Join-Path $layout.mods 'ViceHook.dll'
  }else{if(!$t.mods){throw $t.message};$hookDestination=$t.hook}
  if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
  $ex=[VI53.PeExports]::Read($t.hook)
  $required=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion')
  if($kind -eq 'place'){$required+=@('spawnObject','createTexture','drawImage')}
  $missing=@($required|Where-Object {$_ -cnotin $ex});if($missing.Count){throw ('ViceHook incomplet : '+($missing -join ', '))}
  if($kind -eq 'place'){
   foreach($n in 'Riptide.asi','VIHomeStudio.asi'){if(Test-Path -LiteralPath (Join-Path $t.mods $n)){throw ('Constructeur deja present : '+$n+'. Aucun doublon installe.')}}
   $src=Join-Path $hubRoot 'v53\VIPlaceLab.asi';if(!(Test-V52PE $src)){throw 'Plugin meubles x64 absent.'}
   $plan+=@{src=$src;dst=(Join-Path $t.mods 'VIPlaceLab.asi');keep=$false}
   for($i=0;$i -lt 9;$i++){$n='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$n));dst=(Join-Path (Split-Path -Parent $hookDestination) ('VIPlaceArt\'+$n));keep=$false}}
  }elseif($kind -eq 'spa'){
   $hosts=@(foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){$p=Join-Path $health.runtime $rel;if(Test-V52PE $p){$p}})
   $scene=$false
   if($hosts.Count -eq 1 -and 'spawnObject' -cin $ex){try{$he=[VI53.PeExports]::Read($hosts[0]);$scene='viper_scene3d_register_glb' -cin $he -and 'viper_scene3d_submit' -cin $he}catch{}}
   if($scene){
    $dir=Join-Path $hubRoot 'v54';$src=Join-Path $dir 'VISceneLab.asi';if(!(Test-V52PE $src)){throw 'Plugin Scene3D absent.'}
    $plan+=@{src=$src;dst=(Join-Path $t.mods 'VISceneLab.asi');keep=$false};$plan+=@{src=(Join-Path $dir 'scene55.ini');dst=(Join-Path $t.mods 'VISceneLab\scene55.ini');keep=$true}
    for($i=0;$i -lt 24;$i++){$n='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $dir ('frames\'+$n));dst=(Join-Path $t.mods ('VISceneLab\'+$n));keep=$false}}
    Write-Host 'Scene3D disponible : jacuzzi anime experimental.'
   }else{
    $dir=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native';$src=Join-Path $dir 'bin\VISpaLab.asi';if(!(Test-V52PE $src)){throw 'Spa natif x64 absent.'}
    $plan+=@{src=$src;dst=(Join-Path $t.mods 'VISpaLab.asi');keep=$false};$plan+=@{src=(Join-Path $dir 'spa-native.ini');dst=(Join-Path $t.mods 'VISpaLab\spa-native.ini');keep=$true}
    Write-Host 'Scene3D absent : spa natif pour les jacuzzis existants (pas de nouveau GLB).'
   }
  }
  foreach($p in $plan){if(!(Test-Path -LiteralPath $p.src -PathType Leaf)){throw ('Fichier absent : '+(Split-Path -Leaf $p.src))}}
  Assert-Idle;if($plan.Count){Copy-V52ModFiles $plan}
  Write-Host 'Installation terminee. Compatibilite sur disque verifiee. Test en jeu requis.'
 }finally{if($stage -and (Test-Path -LiteralPath $stage)){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function New-V605Worker {
 $dir=Join-Path $Hub 'operations';Ensure-Dir $dir
 $path=Join-Path $dir ('home-worker-'+[guid]::NewGuid().ToString('N')+'.ps1')
 $src=@'
param([Parameter(Mandatory=$true)][string]$Request)
$ErrorActionPreference='Stop'
try{
 $hubRoot=Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'VI Studio'
 . (Join-Path $hubRoot 'core.ps1')
 $q=Read-Json $Request
'@
 foreach($n in 'Get-V604Capabilities','Get-V605Layout','Get-V605LoaderPlan','Invoke-V605Install'){$definition=(Get-Command $n -CommandType Function).Definition;$src+=[Environment]::NewLine+"function $n {"+$definition+[Environment]::NewLine+"}"}
 $src+=[Environment]::NewLine+@'
 if($q.action -notin 'home-place','home-spa','home-loader'){throw 'Action non autorisee.'}
 Invoke-V605Install $q.id $q.game ($q.action.Substring(5))
 exit 0
}catch{Write-Host ('ERREUR : '+$_.Exception.Message);exit 1}
finally{Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue}
'@
 [IO.File]::WriteAllText($path,$src,[Text.UTF8Encoding]::new($true))
 return $path
}
function Start-V605Install([string]$kind){
 if($script:hubBusy -or $script:job){return}
 $health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$health.installed){throw 'Installe le moteur avant le mod.'}
 $t=Get-V604Current
 if($kind -eq 'place' -and $t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){$hubUI.LastLine.Text='Riptide deja installe : voir les commandes.';return}
 if(!(Confirm ('Installer '+$(switch($kind){'place'{'les meubles'};'spa'{'le spa compatible'};default{'le chargeur'}})+' sur '+$Catalog[$script:hubId].label+' ? Si necessaire, Kerosene officiel sera telecharge. Aucun fichier different ne sera remplace. Mode Histoire hors ligne, test en jeu requis.'))){return}
 Start-Task ('home-'+$kind) ('Home Studio : '+$kind)
}

function Initialize-V604Construction {
 ($hubView.FindName('V604Refresh')).Add_Click({try{Update-UI;Update-V604Construction}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604Guide')).Add_Click({try{Update-V604Construction}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604OpenMods')).Add_Click({try{$t=Get-V604Current;if($t.mods){Open-Location $t.mods}}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604Prepare')).Add_Click({try{Start-V605Install 'loader'}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604InstallFurniture')).Add_Click({try{Start-V605Install 'place'}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604InstallSpa')).Add_Click({try{Start-V605Install 'spa'}catch{Show-Error $_.Exception.Message}})
}
function Sync-V604EngineImage {
 $image=$hubView.FindName('V604EngineHero');if(!$image -or !$script:v60Images.Count){return}
 $index=@{larp=0;minixs=1;amd=2;bogdy=1;vodka=2}[$script:hubId]%$script:v60Images.Count
 if($script:v604ImageIndex -eq $index -and $image.Source){return}
 try{$bitmap=New-Object Windows.Media.Imaging.BitmapImage;$bitmap.BeginInit();$bitmap.CacheOption='OnLoad';$bitmap.DecodePixelWidth=1200;$bitmap.UriSource=[Uri]::new($script:v60Images[$index],[UriKind]::Absolute);$bitmap.EndInit();$bitmap.Freeze();$image.Source=$bitmap;$script:v604ImageIndex=$index}catch{Write-Startup ('Engine image : '+$_.Exception.Message)}
}
# Construction bindings intentionally not initialized.

# V59.0.6: copy progression between Larp-based engines. No live shared saves.
function Get-V606SaveRoot([string]$id){
 if($id -eq 'larp'){return (Join-Path $Base 'Larp\data\7952987A')}
 if($id -notin 'minixs','amd','vodka'){throw 'Format de sauvegarde non valide pour ce moteur.'}
 $st=Engine-State $id;if(!$st){throw 'Moteur non installe.'}
 $runtime=Engine-Runtime $id $st
 if(!(Validate-Runtime $id $runtime)){throw 'Runtime non reconnu.'}
 return (Join-Path $runtime 'data\7952987A')
}
function Get-V606Sources([string]$destination){
 foreach($id in 'larp','minixs','amd','vodka'){
  if($id -eq $destination){continue}
  try{$p=Get-V606SaveRoot $id;if((Test-Path -LiteralPath (Join-Path $p 'saves') -PathType Container) -and (Test-Path -LiteralPath (Join-Path $p 'storage') -PathType Container) -and @(Get-ChildItem -LiteralPath (Join-Path $p 'saves') -File -Recurse -Force -ErrorAction Stop).Count){[pscustomobject]@{Id=$id;Label=$Catalog[$id].label;Path=$p}}}catch{}
 }
}
function Get-V606TreeHashes([string]$path){
 $m=@{};if(!(Test-Path -LiteralPath $path -PathType Container)){throw 'Dossier de progression absent.'}
 Assert-PlainTree $path
 foreach($f in Get-ChildItem -LiteralPath $path -File -Recurse -Force){$relative=$f.FullName.Substring($path.Length+1);$m[$relative]=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash}
 return ,$m
}
function Copy-V606Progress([string]$source,[string]$destination,[bool]$replace=$false){
 Assert-Idle
 $source=[IO.Path]::GetFullPath($source);$destination=[IO.Path]::GetFullPath($destination)
 if($source -ieq $destination){throw 'Source et destination identiques.'}
 foreach($root in $source,$destination){$p=[IO.DirectoryInfo]::new($root);while($p){if($p.Exists -and ($p.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Lien de sauvegarde refuse.'};$p=$p.Parent}}
 $names=@('saves','storage');foreach($n in $names){$p=Join-Path $source $n;if(!(Test-Path -LiteralPath $p -PathType Container)){throw "Source incomplete : $n"};Assert-PlainTree $p}
 if(!(Get-V606TreeHashes (Join-Path $source 'saves')).Count){throw 'Aucune sauvegarde source.'}
 Ensure-Dir $destination
 $stage=Join-Path $destination ('.import-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage
 $backup=Join-Path $destination ('VI-progression-backup-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $moved=@();$installed=@()
 try{
  foreach($n in $names){
   $from=Join-Path $source $n;$to=Join-Path $stage $n;$old=Join-Path $destination $n
   if(Test-Path -LiteralPath $old){if(!(Test-Path -LiteralPath $old -PathType Container)){throw 'Destination non standard.'};Assert-PlainTree $old;if(!$replace -and @(Get-ChildItem -LiteralPath $old -Force).Count){throw 'Progression cible existante : autorisation de sauvegarde/remplacement requise.'}}
   $before=Get-V606TreeHashes $from;Copy-Item -LiteralPath $from -Destination $to -Recurse -Force;$after=Get-V606TreeHashes $to
   if($before.Count -ne $after.Count){throw 'Copie incomplete.'};foreach($k in $before.Keys){if($before[$k] -ne $after[$k]){throw 'Empreinte de copie incorrecte.'}}
  }
  Assert-Idle
  Ensure-Dir $backup
  foreach($n in $names){$old=Join-Path $destination $n;if(Test-Path -LiteralPath $old){Move-Item -LiteralPath $old -Destination (Join-Path $backup $n);$moved+= $n}}
  foreach($n in $names){Move-Item -LiteralPath (Join-Path $stage $n) -Destination (Join-Path $destination $n);$installed+= $n}
  Write-Host ('Progression importee. Ancienne progression conservee : '+$backup)
 }catch{
  foreach($n in $installed){Move-Item -LiteralPath (Join-Path $destination $n) -Destination (Join-Path $stage $n)}
  foreach($n in $moved){Move-Item -LiteralPath (Join-Path $backup $n) -Destination (Join-Path $destination $n)}
  throw
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Update-V606Saves {
 if(!$hubView.FindName('V606Source') -or !$script:hubWorkspace){return}
 $id=$script:hubId;$combo=$hubView.FindName('V606Source');$button=$hubView.FindName('V606Import')
 if($script:hubTab -ne 'Saves'){return}
 $combo.Items.Clear();$script:v606Sources=@()
 if($id -notin 'minixs','amd','vodka'){$button.IsEnabled=$false;return}
 try{$dest=Get-V606SaveRoot $id;$script:v606Sources=@(Get-V606Sources $id);foreach($s in $script:v606Sources){[void]$combo.Items.Add($s.Label)};if($combo.Items.Count){$combo.SelectedIndex=0};$button.IsEnabled=(!$script:hubBusy -and !$script:job -and $combo.Items.Count -gt 0);$hubUI.SaveHint.Text='Choisis une progression existante. La copie est independante ; toute progression cible est sauvegardee.'}catch{$button.IsEnabled=$false;$hubUI.SaveHint.Text=$_.Exception.Message}
}
function Initialize-V606Saves {
 $button=$hubView.FindName('V606Import')
 $button.Add_Click({try{
  if($script:hubBusy -or $script:job){return};$combo=$hubView.FindName('V606Source');if($combo.SelectedIndex -lt 0){return}
  $src=$script:v606Sources[$combo.SelectedIndex];$dest=Get-V606SaveRoot $script:hubId
  $exists=@(foreach($n in 'saves','storage'){$p=Join-Path $dest $n;if(Test-Path -LiteralPath $p){$p}}).Count -gt 0
  if(!(Confirm ('Importer '+$src.Label+' vers '+$Catalog[$script:hubId].label+' ? '+$(if($exists){'La progression deja presente sera sauvegardee avant remplacement.'}else{'Aucun fichier source modifie.'})))){return}
  Copy-V606Progress $src.Path $dest $exists;Update-UI;Update-V606Saves;$hubUI.LastLine.Text='Progression importee. Ancienne copie conservee dans le dossier du moteur.'
 }catch{Show-Error $_.Exception.Message}})
}
Initialize-V606Saves
if(!$SelfTest){$script:v607Refresh=New-Object Windows.Threading.DispatcherTimer;$script:v607Refresh.Interval=[TimeSpan]::FromSeconds(3);$script:v607Refresh.Add_Tick({$script:v607Refresh.Interval=[TimeSpan]::FromMinutes(10);Start-V607Check});$script:v607Refresh.Start();$win.Add_Closed({$script:v607Refresh.Stop();if($script:v607CheckPoll){$script:v607CheckPoll.Stop()}})}


# V59.0.8: engine-specific presets and local progression exchange.
function Get-V608Presets([string]$id){
 switch($id){
  'minixs'{
   @(
    [pscustomobject]@{name='Fluidite';profile='Action';console='Series S';hint='MiniXS : Action + Series S. Priorite a la fluidite ; FPS non garantis.'}
    [pscustomobject]@{name='Equilibre';profile='Equilibre';console='Series S';hint='MiniXS : Equilibre + Series S. Bon point de depart.'}
    [pscustomobject]@{name='Qualite intelligente';profile='Smart Quality';console='Series S';hint='MiniXS : Smart Quality + Series S.'}
    [pscustomobject]@{name='Cinema';profile='Cinema';console='Series X';hint='MiniXS : Cinema + Series X. Charge GPU/VRAM plus importante.'}
    [pscustomobject]@{name='Ultra HD';profile='Ultra HD';console='Series X';hint='MiniXS : Ultra HD + Series X. Tester la stabilite.'}
    [pscustomobject]@{name='Auto Intelligence';profile='Auto Intelligence';console='Series S';hint='MiniXS : comparaison des sessions existantes. Aucun FPS garanti.'}
   )
  }
  'amd'{
   @([pscustomobject]@{name='Fluidite / Series S';console='Series S';hint='Mode Series S applique au lancement. Ajuste ensuite les options dans le panneau natif AMD.'},[pscustomobject]@{name='Qualite / Series X';console='Series X';hint='Mode Series X applique au lancement. Verifie la VRAM et ajuste les options natives.'})
  }
  'vodka'{
   @([pscustomobject]@{name='Fluidite / Series S';console='Series S';hint='Mode Series S applique au lancement. Reglages detailles dans F10 en jeu.'},[pscustomobject]@{name='Qualite / Series X';console='Series X';hint='Mode Series X applique au lancement. Ajuste la resolution et les options natives dans F10.'})
  }
  'larp'{[pscustomobject]@{name='Profils NVIDIA natifs';hint='Les profils LarpCity sont geres dans son panneau Graphismes existant.'}}
  'bogdy'{[pscustomobject]@{name='Radeon / configuration native';hint='Compatibilite et format de configuration non valides. Aucun preset ne sera injecte.'}}
 }
}
function Update-V608Presets {
 $c=$hubView.FindName('V608Preset');if(!$c){return}
 $script:v608Presets=@(Get-V608Presets $script:hubId);$c.Items.Clear()
 foreach($p in $script:v608Presets){[void]$c.Items.Add($p.name)}
 ($hubView.FindName('V608PresetTitle')).Text=$Catalog[$script:hubId].label+' / Profils graphiques'
 ($hubView.FindName('V608PresetState')).Text=''
 $matching=@($script:v608Presets|Where-Object {$_.console -eq [string]$hubUI.ConsoleMode.SelectedItem.Content -and (!$_.profile -or $_.profile -eq [string]$hubUI.Profile.SelectedItem.Content)}|Select-Object -First 1);$c.SelectedIndex=if($matching.Count){$c.Items.IndexOf($matching[0].name)}else{0}
}
function Invoke-V608Preset($p){
 if(!$p -or $script:hubBusy -or $script:job){return}
 if($script:hubId -eq 'larp'){Open-Legacy 'Profiles';return}
 if($script:hubId -notin 'minixs','amd','vodka'){throw 'Configuration native non validee pour ce moteur.'}
 $profile=$null
 if($script:hubId -eq 'minixs'){
  $profile=$hubUI.Profile.Items|Where-Object {$_.Content -ceq $p.profile}|Select-Object -First 1
  if(!$profile){throw 'Profil MiniXS inconnu.'}
 }
 $console=$hubUI.ConsoleMode.Items|Where-Object {$_.Content -ceq $p.console}|Select-Object -First 1
 if(!$console){throw 'Mode console inconnu.'}
 $script:hubLoading=$true
 try{if($profile){$hubUI.Profile.SelectedItem=$profile};$hubUI.ConsoleMode.SelectedItem=$console}finally{$script:hubLoading=$false}
 Update-Plan;Save-Prefs;Update-Workspace
 ($hubView.FindName('V608PresetState')).Text='Profil enregistre pour ce moteur. Effectif au prochain lancement.'
}
function Assert-V608SavePath([string]$path){
 $p=[IO.DirectoryInfo]::new([IO.Path]::GetFullPath($path))
 while($p){if($p.Exists -and ($p.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Lien de progression refuse.'};$p=$p.Parent}
}
function Export-V608Progress([string]$source,[string]$zip){
 Assert-Idle;Assert-V608SavePath $source
 if(Test-Path -LiteralPath $zip){throw 'Choisis un nouveau nom de fichier ZIP.'}
 $target=[IO.Path]::GetFullPath($zip);Assert-V608SavePath (Split-Path -Parent $target)
 $temp=$target+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
 Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
 try{
  $before=@{};foreach($n in 'saves','storage'){$before[$n]=Get-V606TreeHashes (Join-Path $source $n)}
  if(!$before['saves'].Count){throw 'Aucune progression a exporter.'}
  $arc=[IO.Compression.ZipFile]::Open($temp,[IO.Compression.ZipArchiveMode]::Create)
  try{foreach($n in 'saves','storage'){
   [void]$arc.CreateEntry($n+'/')
   foreach($key in $before[$n].Keys){$file=Join-Path (Join-Path $source $n) $key;[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,$file,($n+'/'+$key.Replace('\','/')),[IO.Compression.CompressionLevel]::Optimal)}
  }}finally{$arc.Dispose()}
  # Verify the exact archived bytes against the original hashes, then check the source did not change.
  $arc=[IO.Compression.ZipFile]::OpenRead($temp)
  try{foreach($n in 'saves','storage'){
   $after=Get-V606TreeHashes (Join-Path $source $n)
   if($before[$n].Count -ne $after.Count){throw 'Progression modifiee pendant la copie.'}
   foreach($key in $before[$n].Keys){
    if($before[$n][$key] -ne $after[$key]){throw 'Progression modifiee pendant la copie.'}
    $entry=$arc.GetEntry($n+'/'+$key.Replace('\','/'));if(!$entry){throw 'Fichier absent du ZIP.'}
    $stream=$entry.Open();$sha=[Security.Cryptography.SHA256]::Create()
    try{$hash=([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','')}finally{$sha.Dispose();$stream.Dispose()}
    if($hash -ne $before[$n][$key]){throw 'Verification ZIP incorrecte.'}
   }
  }}finally{$arc.Dispose()}
  Assert-Idle;[IO.File]::Move($temp,$target)
 }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}}
}
function Import-V608Progress([string]$zip,[string]$destination,[bool]$replace=$false){
 Assert-Idle;Assert-V608SavePath $destination
 Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
 $stage=Join-Path ([IO.Path]::GetTempPath()) ('VI-progress-'+[guid]::NewGuid().ToString('N'))
 Ensure-Dir $stage
 try{
  $arc=[IO.Compression.ZipFile]::OpenRead($zip);$seen=@{};[long]$total=0
  try{
   if($arc.Entries.Count -gt 10000){throw 'Trop de fichiers.'}
   foreach($entry in $arc.Entries){
    $name=$entry.FullName
    if($name -cnotmatch '^(saves|storage)/' -or $name.Contains('\') -or $name.Contains(':')){throw 'Entree ZIP refusee.'}
    $parts=$name.TrimEnd('/').Split('/')
    foreach($part in $parts){if(!$part -or $part -in '.','..' -or $part.EndsWith('.') -or $part.EndsWith(' ') -or $part.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $part -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)'){throw 'Nom ZIP interdit.'}}
    $relative=$name.TrimEnd('/').Replace('/','\');if($seen.ContainsKey($relative)){throw 'Entree ZIP en double.'};$seen[$relative]=$true
    $path=[IO.Path]::GetFullPath((Join-Path $stage $relative))
    if(!$path.StartsWith($stage+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Chemin ZIP hors dossier.'}
    $total+=$entry.Length;if($total -gt 512MB){throw 'Progression trop volumineuse.'}
    if($name.EndsWith('/')){Ensure-Dir $path;continue}
    if($parts.Count -lt 2){throw 'Fichier ZIP hors progression.'}
    Ensure-Dir (Split-Path -Parent $path)
    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$path,$false)
   }
  }finally{$arc.Dispose()}
  Copy-V606Progress $stage $destination $replace
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Initialize-V608Share {
 $c=$hubView.FindName('V608Preset')
 $c.Add_SelectionChanged({
  $i=$hubView.FindName('V608Preset').SelectedIndex
  ($hubView.FindName('V608Apply')).IsEnabled=($i -ge 0 -and $script:hubId -ne 'bogdy' -and !$script:hubBusy -and !$script:job)
  if($i -ge 0 -and $i -lt $script:v608Presets.Count){($hubView.FindName('V608PresetHint')).Text=$script:v608Presets[$i].hint}
 })
 $hubView.FindName('V608Apply').Add_Click({try{$i=$hubView.FindName('V608Preset').SelectedIndex;if($i -ge 0){Invoke-V608Preset $script:v608Presets[$i]}}catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Publisher').Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Game').Add_Click({try{
  if($script:hubBusy -or $script:job){return}
  $hubUI.Browse.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
  ($hubView.FindName('V608GameState')).Text=if(Test-Path -LiteralPath $hubUI.GamePath.Text -PathType Leaf){'Installation locale selectionnee. Verifie la compatibilite du moteur.'}else{'Aucune installation valide selectionnee.'}
 }catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608LarpGraphics').Add_Click({if($script:hubBusy -or $script:job){return};if(Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf){Save-EnginePrefs;$script:hubId='larp';Load-EnginePrefs;Save-Prefs;Open-Legacy 'Profiles'}else{Enter-Engine 'larp'}})
 $hubView.FindName('V608BogdyInfo').Add_Click({if($script:hubBusy -or $script:job){return};[void][Windows.MessageBox]::Show($win,'Bogdy : Radeon requise. Utilise ses reglages natifs et commence par les valeurs par defaut. Aucun profil automatique valide.','Profils Bogdy','OK','Information')})
 $hubView.FindName('V608Export').Add_Click({try{
  if($script:hubBusy -or $script:job){return};$id=@('larp','minixs','amd','vodka')[$hubView.FindName('V608SaveEngine').SelectedIndex]
  $source=Get-V606SaveRoot $id
  if(!(Confirm 'Ferme le jeu avant de continuer. Ce ZIP contient les donnees de progression, potentiellement personnelles. Partage-le uniquement avec ton collegue. Continuer ?')){return}
  $d=New-Object Microsoft.Win32.SaveFileDialog;$d.Filter='Progression ZIP (*.zip)|*.zip';$d.FileName='VI-Progression-'+$id+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.zip'
  if($d.ShowDialog($win)){Export-V608Progress $source $d.FileName;($hubView.FindName('V608SaveStatus')).Text='ZIP verifie et cree : '+$d.FileName}
 }catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Import').Add_Click({try{
  if($script:hubBusy -or $script:job){return};$id=@('larp','minixs','amd','vodka')[$hubView.FindName('V608SaveEngine').SelectedIndex]
  $dest=Get-V606SaveRoot $id;$d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Progression ZIP (*.zip)|*.zip'
  if(!$d.ShowDialog($win)){return}
  if(!(Confirm 'Ferme le jeu. Importe uniquement une progression autorisee, compatible avec ce moteur. Une ancienne progression sera sauvegardee avant remplacement. Continuer ?')){return}
  Import-V608Progress $d.FileName $dest $true;Update-UI;($hubView.FindName('V608SaveStatus')).Text='Import termine ; progression precedente conservee dans le dossier du moteur.'
 }catch{Show-Error $_.Exception.Message}})
}
Initialize-V608Share

# V59.0.9: safe share cards and notification dashboard.
function Convert-V609Profile([string]$json){
 if([Text.Encoding]::UTF8.GetByteCount($json) -gt 4096){throw 'Profil trop volumineux.'}
 $o=ConvertFrom-Json -InputObject $json -ErrorAction Stop
 if($o -is [array] -or $null -eq $o -or $o.schema -ne 1 -or $o.kind -cne 'vistudio-profile'){throw 'Format de profil inconnu.'}
 foreach($prop in $o.PSObject.Properties.Name){if($prop -cnotin 'schema','kind','engine','console','profile'){throw 'Champ non autorise.'}}
 if($o.engine -cnotin 'minixs','amd','vodka' -or $o.console -cnotin 'Series S','Series X'){throw 'Moteur ou mode non pris en charge.'}
 if($o.engine -eq 'minixs' -and $o.profile -cnotin 'Cinema','Ultra HD','Smart Quality','Equilibre','Action','Auto Intelligence'){throw 'Profil MiniXS inconnu.'}
 if($o.engine -ne 'minixs' -and $o.profile){throw 'Profil natif non portable.'}
 return [pscustomobject]@{schema=1;kind='vistudio-profile';engine=[string]$o.engine;console=[string]$o.console;profile=if($o.engine -eq 'minixs'){[string]$o.profile}else{''}}
}
function New-V609Profile([string]$id,[string]$console,[string]$profile){
 if($id -ne 'minixs'){$profile=''}
 $json=[ordered]@{schema=1;kind='vistudio-profile';engine=$id;console=$console;profile=$profile}|ConvertTo-Json -Compress
 return (Convert-V609Profile $json)
}
function Get-V609CurrentProfile([string]$id){
 Save-EnginePrefs
 $v=$script:hubEnginePrefs[$id]
 if(!$v){throw 'Ouvre le moteur et choisis ses reglages avant de partager.'}
 return New-V609Profile $id ([string]$v.console) ([string]$v.profile)
}
function Show-V609Share {
 if($script:hubBusy -or $script:job){return}
 $id=$script:hubId
 if($id -notin 'minixs','amd','vodka'){throw 'Les reglages natifs de LarpCity et Bogdy ne sont pas encore portables. Partage uniquement les profils launcher MiniXS, AMD ou Vodka.'}
 $o=Get-V609CurrentProfile $id
 $d=New-Object Microsoft.Win32.SaveFileDialog;$d.Filter='Profil VIStudio (*.json)|*.json';$d.FileName='VI-Profil-'+$id+'.json'
 if($d.ShowDialog($win)){[IO.File]::WriteAllText($d.FileName,($o|ConvertTo-Json),[Text.UTF8Encoding]::new($false));$hubUI.Status.Text=(Get-VIText 'Profil exporte')}
}
function Import-V609Profile($o){
 if($script:hubBusy -or $script:job){return}
 Assert-Idle
 if(!(Confirm ('Appliquer le profil '+$o.engine+' / '+$o.console+' '+$o.profile+' ? Les mods, fichiers du jeu et sauvegardes ne sont pas modifies.'))){return}
 Save-EnginePrefs
 $prior=$script:hubEnginePrefs[$o.engine]
 $script:hubEnginePrefs[$o.engine]=[ordered]@{profile=if($o.profile){$o.profile}else{'Smart Quality'};console=$o.console;scene=if($prior -and $prior.scene){$prior.scene}else{'Ville - parcours A'};mod=if($prior){[bool]$prior.mod}else{$false}}
 $script:hubId=$o.engine;Load-EnginePrefs;Save-Prefs;$script:hubWorkspace=$true;Update-UI;Select-Tab 'Play'
 $hubUI.Status.Text=(Get-VIText 'Profil importe. Verifie la compatibilite avec ton PC.')
}
function Show-V609Import {
 if($script:hubBusy -or $script:job){return}
 $d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Profil VIStudio (*.json)|*.json'
 if($d.ShowDialog($win)){if((Get-Item -LiteralPath $d.FileName).Length -gt 4096){throw 'Profil trop volumineux.'};Import-V609Profile (Convert-V609Profile ([IO.File]::ReadAllText($d.FileName)))}
}
function Get-V609Updates($releases,$health){
 $result=@()
 foreach($id in 'vodka','larp','minixs','amd','bogdy'){
  $h=$health[$id];$r=$releases|Where-Object {$_.id -eq $id}|Select-Object -First 1
  if($h -and $h.installed -and $r -and (Version-Rank $h.version) -and (Version-Rank $r.stable) -gt (Version-Rank $h.version)){$result+=("$id : "+$h.version+' -> '+$r.stable)}
 }
 $mod=$releases|Where-Object {$_.id -eq 'mod'}|Select-Object -First 1
 if($mod){foreach($id in 'minixs','amd'){
  if($health[$id] -and $health[$id].installed){try{$m=Get-EngineModStatus $id;if($m -and $m.present -and (Version-Rank $m.version) -and (Version-Rank $mod.stable) -gt (Version-Rank $m.version)){$result+=("Menyoo ($id) : "+$m.version+' -> '+$mod.stable)}}catch{}}
 }}
 return $result
}

function Show-V614UpdateNotice($items,[string]$version){
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="650" Height="520" MinHeight="440" Background="#111720" Foreground="#EDF2F9" WindowStyle="None" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" FontSize="14"><Window.Resources><Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="TextWrapping" Value="Wrap"/></Style><Style TargetType="Button"><Setter Property="Foreground" Value="#EFF5FA"/><Setter Property="Background" Value="#382641"/><Setter Property="Padding" Value="15,10"/><Setter Property="Margin" Value="0,0,8,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".83"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#2B1E39"/><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="BorderBrush" Value="#62446B"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style></Window.Resources><Grid Margin="25"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><DockPanel><Button x:Name="LaterTop" Content="✕" DockPanel.Dock="Right" Padding="12,7"/><StackPanel><TextBlock Text="VI STUDIO  /  UPDATE CENTER" Foreground="#91E2D1" FontSize="11" FontWeight="Bold"/><TextBlock Text="De nouvelles versions sont disponibles" FontSize="25" FontWeight="Bold" Margin="0,6,0,0"/><TextBlock Text="Choisis ce que tu souhaites mettre à jour." Foreground="#A5B8C9" Margin="0,6,0,14"/></StackPanel></DockPanel><ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto"><StackPanel><Border x:Name="AppPanel" Background="#233B44" CornerRadius="13" Padding="16" Margin="0,0,0,9"><StackPanel><TextBlock Text="APPLICATION" Foreground="#A1E2D6" FontWeight="Bold" FontSize="11"/><TextBlock x:Name="AppVersion" FontSize="22" FontWeight="SemiBold" Margin="0,5"/><Button x:Name="App" Content="Installer VIStudio" Background="#346F66" HorizontalAlignment="Left"/></StackPanel></Border><Border x:Name="EnginePanel" Background="#243344" CornerRadius="13" Padding="16" Margin="0,0,0,9"><StackPanel><TextBlock Text="MOTEURS" Foreground="#ADCFF1" FontWeight="Bold"/><TextBlock x:Name="EngineList" Margin="0,6"/></StackPanel></Border><Border x:Name="ModPanel" Background="#302B43" CornerRadius="13" Padding="16"><StackPanel><TextBlock Text="MODS" Foreground="#D4B9F4" FontWeight="Bold"/><TextBlock x:Name="ModList" Margin="0,6"/></StackPanel></Border></StackPanel></ScrollViewer><WrapPanel Grid.Row="2" HorizontalAlignment="Right" Margin="0,12,0,0"><Button x:Name="Details" Content="Voir la bibliothèque" Background="#346F66"/><Button x:Name="Later" Content="Plus tard"/></WrapPanel></Grid></Window>
'@))
 $d.Owner=$win;$choice=@{value='later'}
 $eng=@($items|Where-Object {$_ -notmatch '^Menyoo'});$mods=@($items|Where-Object {$_ -match '^Menyoo'})
 $d.FindName('AppPanel').Visibility=if($version){'Visible'}else{'Collapsed'};$d.FindName('AppVersion').Text='VIStudio V'+$version
 $d.FindName('EnginePanel').Visibility=if($eng.Count){'Visible'}else{'Collapsed'};$d.FindName('EngineList').Text=$eng -join [Environment]::NewLine
 $d.FindName('ModPanel').Visibility=if($mods.Count){'Visible'}else{'Collapsed'};$d.FindName('ModList').Text=$mods -join [Environment]::NewLine
 $d.FindName('App').Add_Click({$choice.value='app';$d.Close()});$d.FindName('Details').Add_Click({$choice.value='details';$d.Close()})
 foreach($n in 'Later','LaterTop'){$d.FindName($n).Add_Click({$d.Close()})}
 $script:v614NoticeOpen=$true;try{[void]$d.ShowDialog()}finally{$script:v614NoticeOpen=$false}
 if($choice.value -eq 'app'){Open-V58Updates}elseif($choice.value -eq 'details'){Show-Library}
}

function Update-V609Dashboard($releases){
 $banner=$hubView.FindName('V609Alert');if(!$banner -or !$script:hubHealth){return}
 $items=@(Get-V609Updates $releases $script:hubHealth)
 $all=@($items);if($script:v607Available){$all=@('VIStudio V'+$script:v607Available)+$all}
 ($hubView.FindName('V609Installed')).Text=[string]@($script:hubHealth.Values|Where-Object {$_.installed}).Count
 ($hubView.FindName('V609Ready')).Text=[string]@($script:hubHealth.Values|Where-Object {$_.ready}).Count
 ($hubView.FindName('V609Count')).Text=if($script:v607Available -or $releases){[string]$all.Count}else{'—'}
 ($hubView.FindName('V609UpdateDetail')).Text=if($all.Count){'Versions detectees'}elseif($releases){'Selon le dernier controle'}else{'Versions non verifiees'}
 ($hubView.FindName('V609AlertText')).Text=$all -join '  ·  '
 ($hubView.FindName('V609InstallApp')).Visibility=if($script:v607Available){'Visible'}else{'Collapsed'}
 ($hubView.FindName('V609UpdateEngines')).Visibility=if($items.Count){'Visible'}else{'Collapsed'}
 $key=$all -join '|';$script:v609UpdateKey=$key
 $banner.Visibility=if($all.Count -and $key -ne $script:v609Dismissed){'Visible'}else{'Collapsed'}
 if(!$SelfTest -and $all.Count -and $key -ne $script:v609Notified -and !$script:hubBusy -and !$script:job -and !$script:viUpdateProcess -and $win.IsVisible -and !$script:v609ChatOpen -and !$script:v614GuideOpen -and !$script:v614NoticeOpen -and !$script:v6010AdminOpen -and !$script:v614PreviewOwner){
  $script:v609Notified=$key
  Show-V614UpdateNotice $items $script:v607Available
 }
}
function Get-V609CommunityUrl([string]$text){
 $u=$null
 if(![Uri]::TryCreate($text,[UriKind]::Absolute,[ref]$u) -or $u.Scheme -cne 'https' -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -ne '/'){throw 'Adresse HTTPS racine du serveur requise.'}
 return $u.AbsoluteUri.TrimEnd('/')
}

# V6010: full community lounge, local Windows-bound admin device and server-verified session.
function Get-V6010DevicePath {
 Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'VIStudio-Admin\device.bin'
}
function Get-V6010Device([bool]$create=$false){
 Add-Type -AssemblyName System.Security
 $path=Get-V6010DevicePath
 if(!(Test-Path -LiteralPath $path -PathType Leaf)){
  if(!$create){return}
  $dir=Split-Path -Parent $path;Ensure-Dir $dir;Assert-V608SavePath $dir
  $b=New-Object byte[] 32;$rng=[Security.Cryptography.RandomNumberGenerator]::Create()
  try{$rng.GetBytes($b)}finally{$rng.Dispose()}
  $secret=([BitConverter]::ToString($b)).Replace('-','').ToLowerInvariant()
  $encrypted=[Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($secret),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
  $fs=[IO.File]::Open($path,[IO.FileMode]::CreateNew);try{$fs.Write($encrypted,0,$encrypted.Length)}finally{$fs.Dispose()}
 }
 Assert-V608SavePath (Split-Path -Parent $path)
 $f=Get-Item -LiteralPath $path -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Cle locale invalide.'}
 $plain=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($path),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
 try{$value=[Text.Encoding]::UTF8.GetString($plain);if($value -cnotmatch '^[a-f0-9]{64}$'){throw 'Cle locale invalide.'};return $value}finally{[Array]::Clear($plain,0,$plain.Length)}
}
function Get-V6010DeviceHash([string]$secret){
 $sha=[Security.Cryptography.SHA256]::Create();try{return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($secret)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
function Invoke-V6010Api([string]$url,[string]$path,[string]$token,[string]$method='GET',$data=$null){
 $args=@{Uri=((Get-V609CommunityUrl $url)+$path);Method=$method;TimeoutSec=5;MaximumRedirection=0;ErrorAction='Stop'}
 if($token){$args.Headers=@{Authorization=('Bearer '+$token)}}
 if($null -ne $data){$args.ContentType='application/json; charset=utf-8';$args.Body=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Compress))}
 Invoke-RestMethod @args
}
function Sync-V611AdminButton {
 $exists=($script:v613AdminKnown -or (Test-Path -LiteralPath (Get-V6010DevicePath) -PathType Leaf))
 if($script:v612ChromeBar){$top=$script:v612ChromeBar.FindName('AdminTop');if($top){$top.Visibility=if($exists){'Visible'}else{'Collapsed'}}}
 $button=$hubView.FindName('V611Admin');if($button){$button.Visibility=if($exists){'Visible'}else{'Collapsed'}}
 if($script:v611NativeAdmin){$script:v611NativeAdmin.Visibility=if($exists){'Visible'}else{'Collapsed'}}
}

# V59.0.13 fixed project; public key is NOT a credential for privileged access.
function Get-V613Project { 'https://xteacriwezjievvxikuy.supabase.co' }
function Get-V613PublicKey { 'sb_publishable_3QQjlp7dmBh5PRqzEhFosg_9gqjgNnk' }
function Invoke-V613Rest([string]$path,[string]$token,[string]$method='GET',$data=$null){
 if($path -notmatch '^/(auth/v1/|rest/v1/)'){throw 'Route Supabase invalide.'}
 $headers=@{apikey=(Get-V613PublicKey)}
 if($token){$headers.Authorization='Bearer '+$token}
 $args=@{Uri=((Get-V613Project)+$path);Method=$method;Headers=$headers;TimeoutSec=10;MaximumRedirection=0;ErrorAction='Stop'}
 if($null -ne $data){$args.ContentType='application/json; charset=utf-8';$args.Body=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Depth 8 -Compress))}
 Invoke-RestMethod @args
}
function Invoke-V613Admin([string]$path,[string]$token,$data=$null){
 $device=''
 try{
  if($path -eq '/v1/admin/state'){return Invoke-V613Rest '/rest/v1/rpc/vi_admin_state' $token 'POST' @{p_device=$device}}
  if($path -eq '/v1/admin/logout'){return Invoke-V613Rest '/auth/v1/logout?scope=local' $token 'POST'}
  $action='';$payload=$data
  switch -Regex ($path){
   '^/v1/admin/catalog$' {$action='publish';break}
   '^/v1/admin/messages/([a-f0-9-]{36})$' {$action='delete_message';$payload=@{id=$Matches[1]};break}
   '^/v1/admin/catalog/([a-f0-9-]{36})$' {$action='delete_catalog';$payload=@{id=$Matches[1]};break}
   '^/v1/admin/members/([a-f0-9-]{36})$' {$action='block';$payload=@{id=$Matches[1];blocked=[bool]$data.blocked};break}
   default {throw 'Action inconnue.'}
  }
  return Invoke-V613Rest '/rest/v1/rpc/vi_admin_action' $token 'POST' @{p_device=$device;p_action=$action;p_data=$payload}
 }finally{$device=$null}
}


# Temporary owner tool. Only creates a local reviewable staging directory; never uploads or compiles.
function Get-V617PackageFiles([string]$source){
 $base=(Get-Item -LiteralPath $source -Force).FullName.TrimEnd('\')
 $required=@('VI Studio.exe','LARP-Studio.ps1','VI Studio\core.ps1','VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\Update-Studio.ps1','VI Studio\v58\Update-Core.ps1','VI Studio\v58\version.txt')
 $list=New-Object 'System.Collections.Generic.List[string]'
 $skipped=New-Object 'System.Collections.Generic.List[string]'
 $dirs=New-Object 'System.Collections.Generic.Queue[string]';$dirs.Enqueue($base)
 $deny='(?i)(^|\\)(saves?|storage|data|cache|logs?|operations|sessions?|credentials|secrets|\.git|\.env|Larp|engines|versions|mods|backups?|temp|tmp|downloads?|runtime|runtimes|game|games)(\\|$)|(^|\\)VI58-backup-|game-dir|studio\.json|settings\.json|prefs\.json|game_scarlett|password|token|secret|credential|device\.bin|guest-session|\.torrent$|\.magnet$'
 while($dirs.Count){
  $dir=$dirs.Dequeue()
  foreach($item in Get-ChildItem -LiteralPath $dir -Force){
   $rel=$item.FullName.Substring($base.Length+1)
   if($item.Attributes -band [IO.FileAttributes]::ReparsePoint -or $rel -match $deny -or $item.Name.StartsWith('.')){continue}
   if($item.PSIsContainer){
    if($rel -match '^(VI Studio|assets|resources|icons|images)(\\|$)'){$dirs.Enqueue($item.FullName)}
    continue
   }
   if($rel -match '[:{}";*?]' -or $item.Length -gt 20MB){$skipped.Add($rel);continue}
   $ext=$item.Extension.ToLowerInvariant()
   $allowed=$rel -in $required -or (
    ($rel -match '^(VI Studio|assets|resources|icons|images)\\') -and
    $ext -in '.ps1','.psm1','.psd1','.xaml','.cs','.inc','.cmd','.bat','.ico','.png','.jpg','.jpeg','.webp','.svg','.ttf','.otf','.md','.txt' -and
    ($ext -notin '.txt','.md' -or $item.Name -match '^(version|readme|license|licence|notice|guide)[._-]'))
   if(!$allowed){$skipped.Add($rel);continue}
   # Detect common credential assignments in text, without recording contents in the report.
   if($ext -in '.ps1','.psm1','.psd1','.cmd','.bat','.txt','.md','.xaml','.cs','.inc'){
    $raw=[IO.File]::ReadAllText($item.FullName)
    if($raw -match '(?i)sb_secret_[a-z0-9_-]+|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|(?m)^\s*[^#\r\n]*(?:password|service_role|api[_-]?secret)\s*[:=]\s*["''][^$"''\r\n]{8,}["'']'){$skipped.Add($rel);continue}
   }
   $list.Add($rel)
   if($list.Count -gt 10000){throw 'Trop de fichiers candidats.'}
  }
 }
 foreach($n in $required){if($n -cnotin $list){throw ('Fichier obligatoire absent ou exclu : '+$n)}}
 return [pscustomobject]@{files=@($list.ToArray()|Sort-Object);skipped=@($skipped.ToArray()|Sort-Object)}
}
function Export-V617Package([string]$source,[string]$destination){
 Add-Type -AssemblyName System.Drawing
 $source=(Get-Item -LiteralPath $source -Force).FullName.TrimEnd('\')
 $parent=Get-Item -LiteralPath $destination -Force
 if(!$parent.PSIsContainer){throw 'Dossier de sortie invalide.'}
 foreach($dir in @((Get-Item -LiteralPath $source),$parent)){while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien de dossier interdit.'};$dir=$dir.Parent}}
 if($parent.FullName.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or $parent.FullName -ieq $source){throw 'Choisis un dossier en dehors du launcher.'}
 $ver=(Get-Content -LiteralPath (Join-Path $source 'VI Studio\v58\version.txt') -Raw).Trim()
 if($ver -ne '59.0.22'){throw 'Version locale incorrecte : installe V59.0.22.'}
 $inventory=Get-V617PackageFiles $source
 $target=Join-Path $parent.FullName ('VIStudio-Kit-59.0.22-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $stage=Join-Path $target 'launcher';[void][IO.Directory]::CreateDirectory($stage)
 try{
  foreach($rel in $inventory.files){
   $from=Join-Path $source $rel;$to=Join-Path $stage $rel
   $f=Get-Item -LiteralPath $from -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien interdit.'}
   $dir=$f.Directory;while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien interdit.'};$dir=$dir.Parent}
   [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
   if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw 'Fichier modifie pendant la copie.'}
  }
  $inventory.files|Set-Content -LiteralPath (Join-Path $target 'Launcher-files.txt') -Encoding UTF8
  @('Fichiers non inclus automatiquement (liste de candidats a examiner).','Completer le dossier launcher et le manifeste si une dependance autorisee manque.','Ne pas ajouter jeu, moteur, sauvegarde, secret, session ou archive.')+@($inventory.skipped)|Set-Content -LiteralPath (Join-Path $target 'A-VERIFIER.txt') -Encoding UTF8
  $ico=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'));if(!$ico){throw 'Icone originale absente.'}
  $stream=[IO.File]::Create((Join-Path $target 'VIStudio.ico'));try{$ico.Save($stream)}finally{$stream.Dispose();$ico.Dispose()}
  $rows=@(foreach($rel in $inventory.files){$dir=Split-Path -Parent $rel;$dest=if($dir){'{app}\'+$dir}else{'{app}'};'Source: "launcher\'+$rel+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'})
  $iss=@('[Setup]','AppId={{D2852478-DA51-41BA-B76A-187E008CD608}','AppName=VIStudio','AppVersion=59.0.22','DefaultDirName={localappdata}\Programs\VIStudio','DefaultGroupName=VIStudio','PrivilegesRequired=lowest','WizardStyle=modern','Compression=lzma2','SolidCompression=yes','SetupIconFile=VIStudio.ico','UninstallDisplayIcon={app}\VI Studio.exe','OutputDir=output','OutputBaseFilename=VIStudio-Setup','[Languages]','Name: "french"; MessagesFile: "compiler:Languages\French.isl"','[Files]')+$rows+@('[Icons]','Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"','Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"','[Run]','Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent')
  [IO.File]::WriteAllLines((Join-Path $target 'VIStudio.iss'),[string[]]$iss,[Text.UTF8Encoding]::new($true))
  $builder=@'
# Windows PowerShell 5.1; Inno Setup 6 must already be installed.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$LauncherSource,
 [Parameter(Mandatory=$true)][string]$Manifest,
 [Parameter(Mandatory=$true)][string]$OutputZip,
 [string]$ProgressionZip,
 [string]$Compiler,
 [switch]$PublicDistribution
)
$ErrorActionPreference='Stop'
if($PublicDistribution -and $ProgressionZip){throw 'Public package cannot contain private saves.'}
Add-Type -AssemblyName System.Drawing,System.IO.Compression.FileSystem,System.IO.Compression
function Assert-NoLink([string]$p){
 $item=Get-Item -LiteralPath $p -Force
 if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}
 $dir=if($item.PSIsContainer){$item}else{$item.Directory}
 while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $($dir.FullName)"};$dir=$dir.Parent}
}
$source=(Get-Item -LiteralPath $LauncherSource).FullName.TrimEnd('\')
if(!(Test-Path -LiteralPath $source -PathType Container)){throw 'Dossier launcher invalide.'}
Assert-NoLink $source
if($PublicDistribution){$v=Join-Path $source 'VI Studio\v58\version.txt';if(!(Test-Path -LiteralPath $v -PathType Leaf) -or (Get-Content -LiteralPath $v -Raw).Trim() -ne '59.0.22'){throw 'Update the clean launcher to 59.0.22 before packaging.'}}
$output=[IO.Path]::GetFullPath($OutputZip)
if([IO.Path]::GetExtension($output) -ine '.zip' -or (Test-Path -LiteralPath $output)){throw 'Choisis un nouveau fichier ZIP.'}
Assert-NoLink (Split-Path -Parent $output)
if(!$Compiler){
 $candidates=@()
 foreach($dir in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles)){if($dir){$candidates+=Join-Path $dir 'Inno Setup 6\ISCC.exe'}}
 $Compiler=$candidates|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf}|Select-Object -First 1
}
if(!$Compiler -or !(Test-Path -LiteralPath $Compiler -PathType Leaf)){throw 'Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php, puis relance.'}
# Explicit manifest of reviewed, redistributable files only. No recursive copy of an installation.
$paths=@(Get-Content -LiteralPath $Manifest -Encoding UTF8|ForEach-Object {$_.Trim()}|Where-Object {$_ -and !$_.StartsWith('#')})
if(!$paths.Count -or $paths.Count -gt 10000){throw 'Manifeste vide ou trop grand.'}
if('VI Studio.exe' -cnotin $paths -or 'LARP-Studio.ps1' -cnotin $paths -or 'VI Studio\core.ps1' -cnotin $paths){throw 'Launcher complet manquant : VI Studio.exe, LARP-Studio.ps1 et VI Studio\core.ps1 requis.'}
if($PublicDistribution -and 'VI Studio\v58\version.txt' -cnotin $paths){throw 'Version file missing from public manifest.'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('VI-setup-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$tempZip=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 $stage=Join-Path $work 'launcher';$pack=Join-Path $work 'package'
 [void][IO.Directory]::CreateDirectory($stage);[void][IO.Directory]::CreateDirectory($pack)
 $seen=@{};$rows=New-Object 'System.Collections.Generic.List[string]'
 foreach($relative in $paths){
  if([IO.Path]::IsPathRooted($relative) -or $relative.Contains('/') -or $relative -match '[:{}";*?]' -or $relative -match '(^|\\)(\.{1,2}|)(\\|$)'){throw "Chemin non autorise : $relative"}
  if($relative -match '(?i)(^|\\)(saves|storage|data|cache|logs?|operations|sessions|credentials|secrets|\.git|\.env|Larp|engines|versions|mods)(\\|$)' -or $relative -match '(?i)(game-dir\.txt|studio\.json|settings\.json|prefs\.json|game_scarlett|\.torrent$|\.magnet$|\.rpf$|\.zip$|\.7z$|\.rar$|\.key$|\.pfx$)'){throw "Donnee personnelle, jeu, runtime ou archive exclus : $relative"}
  if($seen.ContainsKey($relative)){throw "Doublon : $relative"};$seen[$relative]=$true
  $from=[IO.Path]::GetFullPath((Join-Path $source $relative))
  if(!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $from -PathType Leaf)){throw "Fichier absent : $relative"}
  Assert-NoLink $from
  $to=Join-Path $stage $relative;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
  if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw "Copie incorrecte : $relative"}
  $parent=Split-Path -Parent $relative
  $dest=if($parent){'{app}\'+$parent}else{'{app}'}
  $rows.Add(('Source: "'+$to.Replace('{','{{')+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'))
 }
 $iconFile=Join-Path $work 'VIStudio.ico'
 $icon=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'))
 if(!$icon){throw 'Icone originale introuvable.'}
 $stream=[IO.File]::Create($iconFile);try{$icon.Save($stream)}finally{$stream.Dispose();$icon.Dispose()}
 $iss=Join-Path $work 'VIStudio.iss'
 $setup=@(
  '[Setup]',
  'AppId={{D2852478-DA51-41BA-B76A-187E008CD608}',
  'AppName=VIStudio',
  'AppVersion=59.0.22',
  'DefaultDirName={localappdata}\Programs\VIStudio',
  'DefaultGroupName=VIStudio',
  'PrivilegesRequired=lowest',
  'DisableProgramGroupPage=yes',
  'WizardStyle=modern',
  'Compression=lzma2',
  'SolidCompression=yes',
  'CloseApplications=yes',
  'RestartApplications=no',
  'UninstallDisplayIcon={app}\VI Studio.exe',
  ('SetupIconFile='+$iconFile),
  ('OutputDir='+$pack),
  'OutputBaseFilename=VIStudio-Setup',
  '[Languages]',
  'Name: "french"; MessagesFile: "compiler:Languages\French.isl"',
  '[Tasks]',
  'Name: "desktopicon"; Description: "Creer un raccourci sur le Bureau"; Flags: unchecked',
  '[Files]'
 )+@($rows.ToArray())+@(
  '[Icons]',
  'Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"',
  'Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Tasks: desktopicon',
  '[Run]',
  'Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent'
 )
 [IO.File]::WriteAllLines($iss,[string[]]$setup,[Text.UTF8Encoding]::new($true))
 & $Compiler $iss
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Compilation Inno Setup echouee.'}
 @('VIStudio - Installation Windows','1. Extrais le ZIP.','2. Lance VIStudio-Setup.exe. Ce logiciel n''est pas signe tant qu''un certificat editeur n''est pas fourni.','3. Ouvre VIStudio puis choisis une copie autorisee et compatible du jeu.','4. Si VI-Progression.zip est present, ferme le jeu, choisis le moteur compatible et utilise Importer un ZIP dans le launcher.','5. Ne publie pas la progression privee. Aucun jeu ni moteur tiers inclus.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
 if($ProgressionZip){
  Assert-NoLink $ProgressionZip
  $arc=[IO.Compression.ZipFile]::OpenRead((Get-Item -LiteralPath $ProgressionZip).FullName)
  try{
   if(!$arc.Entries.Count -or @($arc.Entries|Where-Object {$_.FullName -cnotmatch '^(saves|storage)/' -or $_.FullName -match '(^|/)\.\.(/|$)|[:\\]'}).Count){throw 'Utilise un ZIP exporte depuis VIStudio.'}
  }finally{$arc.Dispose()}
  Copy-Item -LiteralPath $ProgressionZip -Destination (Join-Path $pack 'VI-Progression.zip')
 }
 if($PublicDistribution){
  @('VIStudio - Guide rapide','1. Extrais le ZIP dans un dossier de ton choix.','2. Verifie SHA256.txt et analyse VIStudio-Setup.exe avant execution.','3. Lance le setup et ouvre VIStudio. Le logiciel est independant et non signe.','4. Dans le menu gauche, ouvre Guide d''installation. Suis les sept etapes, selectionne une copie autorisee et compatible du jeu et un moteur compatible.','5. Rejoins Community avec un pseudo.','Le jeu, les moteurs tiers et les sauvegardes ne sont pas inclus. Aucune compatibilite avec une edition officielle n''est garantie.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
  if(!(Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) -or !(Get-Command Start-MpScan -ErrorAction SilentlyContinue)){throw 'Microsoft Defender unavailable; public package not produced.'}
  $status=Get-MpComputerStatus
  if(!$status.AntivirusEnabled -or !$status.RealTimeProtectionEnabled -or $status.AntivirusSignatureAge -gt 3){throw 'Defender inactive or signatures outdated.'}
  Start-MpScan -ScanType CustomScan -ScanPath $stage -ErrorAction Stop
  Start-MpScan -ScanType CustomScan -ScanPath $pack -ErrorAction Stop
  $hits=@(Get-MpThreatDetection -ErrorAction Stop|Where-Object {($_.Resources -join ' ') -like ('*'+$work+'*')})
  if($hits.Count -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Defender detection or missing installer; publication blocked.'}
  @('Local Microsoft Defender custom scans completed without matching detections.','UTC: '+[datetime]::UtcNow.ToString('o'),'Signature: '+$status.AntivirusSignatureVersion,'No antivirus guarantees safety. Installer unsigned unless independently signed.')|Set-Content -LiteralPath (Join-Path $pack 'SECURITY.txt') -Encoding UTF8
 }
 $hashes=Get-ChildItem -LiteralPath $pack -File|ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
 $hashes|Set-Content -LiteralPath (Join-Path $pack 'SHA256.txt') -Encoding ASCII
 [IO.Compression.ZipFile]::CreateFromDirectory($pack,$tempZip)
 [IO.File]::Move($tempZip,$output)
 Write-Host "ZIP cree : $output"
}finally{if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force};if(Test-Path -LiteralPath $work){Remove-Item -LiteralPath $work -Recurse -Force}}

'@
  [IO.File]::WriteAllText((Join-Path $target 'Build-ShareInstaller.ps1'),$builder,[Text.UTF8Encoding]::new($true))
  @('@echo off','cd /d "%~dp0"','powershell.exe -NoProfile -File "%~dp0Build-ShareInstaller.ps1" -LauncherSource "%~dp0launcher" -Manifest "%~dp0Launcher-files.txt" -OutputZip "%~dp0VIStudio-59.0.22.zip" -PublicDistribution','pause')|Set-Content -LiteralPath (Join-Path $target 'Creer-Installateur-Public.cmd') -Encoding ASCII
  @('VIStudio / Kit local V59.0.22','1. Installer Inno Setup 6 depuis https://jrsoftware.org/isinfo.php.','2. Relire Launcher-files.txt, A-VERIFIER.txt et les contenus. Le manifeste est un inventaire de candidats, pas une preuve de completude ou de droits. Ajouter uniquement les dependances redistribuables necessaires.','3. Double-cliquer Creer-Installateur-Public.cmd pour compiler, analyser avec Defender et creer le ZIP. Si tu preferes Inno manuellement, ouvrir VIStudio.iss et compiler (F9) ; cette voie ne fait PAS le scan ni le ZIP.','4. Tester sur une machine Windows propre, sans moteurs ni sauvegardes. Analyser le ZIP final. Aucun avertissement de securite ne doit etre contourne.','5. Ne partager que le ZIP final du launcher, pas le dossier de fabrication, les jeux ou torrents non autorises.','L''installateur est non signe. Aucun resultat antivirus n''est garanti avant le scan reel.')|Set-Content -LiteralPath (Join-Path $target 'GUIDE-INNO.txt') -Encoding UTF8
  return $target
 }catch{Remove-Item -LiteralPath $target -Recurse -Force -ErrorAction SilentlyContinue;throw}
}
function Show-V617Package {
 if($script:hubBusy -or $script:job -or ($script:viUpdateProcess -and !$script:viUpdateProcess.HasExited)){throw 'Termine les operations en cours.'}
 $f=New-Object Windows.Forms.FolderBrowserDialog;$f.Description='Choisir un dossier de sortie pour le kit local'
 try{if($f.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){return};$dest=$f.SelectedPath}finally{$f.Dispose()}
 if(!(Confirm 'Creer un kit local a relire ? Aucun moteur, jeu ou sauvegarde ne sera inclus.')){return}
 $path=Export-V617Package $Base $dest
 if(Confirm ("Kit prepare : "+$path+[Environment]::NewLine+'Relis le manifeste et teste une installation propre. Ouvrir le dossier ?')){Open-Location $path}
}

function Show-V6010Admin {
 if($script:hubBusy -or $script:job -or $script:v6010AdminOpen -or $script:v609ChatOpen){return}
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio / Administration privee" Width="1050" Height="740" MinWidth="780" MinHeight="560" Background="#121827" Foreground="#E8EDF7" WindowStartupLocation="CenterOwner">
<Window.Resources><Style TargetType="Button"><Setter Property="Padding" Value="14,8"/><Setter Property="Margin" Value="0,3,7,3"/><Setter Property="Background" Value="#34415D"/><Setter Property="Foreground" Value="White"/><Setter Property="BorderBrush" Value="#52668A"/></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="PasswordBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TabItem"><Setter Property="Foreground" Value="#D7E1EE"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem"><Border x:Name="Tab" CornerRadius="8" Background="#202A3A" Padding="12,9" Margin="0,0,6,5"><ContentPresenter ContentSource="Header"/></Border><ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="Tab" Property="Background" Value="#385B60"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TabControl"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabControl"><DockPanel><TabPanel IsItemsHost="True" DockPanel.Dock="Top"/><Border Background="#172131" CornerRadius="10"><ContentPresenter ContentSource="SelectedContent"/></Border></DockPanel></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ListBox"><Setter Property="Background" Value="#182333"/><Setter Property="Foreground" Value="#E2E9F3"/><Setter Property="BorderBrush" Value="#354359"/></Style><Style TargetType="ListBoxItem"><Setter Property="Foreground" Value="#E2E9F3"/><Setter Property="Padding" Value="8,6"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/></Style></Window.Resources>
<Grid Margin="20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
<StackPanel><TextBlock Text="VI STUDIO   /   CONTROL ROOM" FontSize="12" Foreground="#C5B2F2" FontWeight="Bold"/><TextBlock Text="Administration privee" FontSize="29" FontWeight="Bold" Margin="0,3"/><TextBlock Text="Authentification serveur : compte administrateur Supabase autorise." TextWrapping="Wrap" Foreground="#A9BBD4"/></StackPanel>
<Border Grid.Row="1" Background="#233049" CornerRadius="12" Padding="12" Margin="0,12,0,12"><StackPanel><TextBlock Text="E-mail de ton compte Supabase"/><TextBox x:Name="Endpoint"/><TextBlock Text="Mot de passe de ton compte"/><PasswordBox x:Name="Password" Padding="8" Margin="0,3,0,5"/><WrapPanel><Button x:Name="Enroll" Content="Aperçu nouveau joueur" IsEnabled="False"/><Button x:Name="V617Package" Content="Créer mon kit installateur" IsEnabled="False" Background="#9A3973"/><Button x:Name="Login" Content="Deverrouiller" Background="#6953A1"/><Button x:Name="Logout" Content="Verrouiller"/><Button x:Name="Refresh" Content="Actualiser"/></WrapPanel><TextBlock x:Name="State" Text="Verrouille" Foreground="#A7E4D9" TextWrapping="Wrap"/></StackPanel></Border>
<TabControl Grid.Row="2" x:Name="AdminTabs" IsEnabled="False">
<TabItem Header="Moderation"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top" Margin="0,0,0,10"><TextBlock Text="Annonce administrative"/><TextBox x:Name="AdminAnnouncement" MaxLength="2000" AcceptsReturn="True" Height="65" TextWrapping="Wrap"/><WrapPanel><Button x:Name="AdminPin" Content="Publier et épingler"/><Button x:Name="AdminUnpin" Content="Retirer l’épingle"/></WrapPanel></StackPanel><WrapPanel DockPanel.Dock="Bottom"><Button x:Name="DeleteMessage" Content="Supprimer le message selectionne"/></WrapPanel><ListBox x:Name="Messages" DisplayMemberPath="label" HorizontalContentAlignment="Stretch"/></DockPanel></TabItem>
<TabItem Header="Catalogue moteurs et mods"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Bottom"><ComboBox x:Name="Kind" SelectedIndex="0"><ComboBoxItem Content="Moteur"/><ComboBoxItem Content="Mod"/></ComboBox><TextBlock Text="Titre"/><TextBox x:Name="TitleInput" MaxLength="80"/><TextBlock Text="Depot GitHub (HTTPS)"/><TextBox x:Name="Url"/><TextBlock Text="Description"/><TextBox x:Name="Description" MaxLength="500"/><WrapPanel><Button x:Name="Publish" Content="Publier dans le catalogue"/><Button x:Name="Remove" Content="Retirer la selection"/></WrapPanel></StackPanel><ListBox x:Name="Catalog" DisplayMemberPath="label"/></DockPanel></TabItem>
<TabItem Header="Membres"><DockPanel Margin="10"><WrapPanel DockPanel.Dock="Bottom"><Button x:Name="Block" Content="Bloquer"/><Button x:Name="Unblock" Content="Debloquer"/></WrapPanel><ListBox x:Name="Members" DisplayMemberPath="label"/></DockPanel></TabItem>
</TabControl></Grid></Window>
'@))
 $dialog.Owner=$win
 $c=@{};foreach($n in 'Endpoint','Password','State','AdminTabs','Messages','Catalog','Members','Kind','TitleInput','Url','Description','Enroll','V617Package','Login','Logout','Refresh','AdminAnnouncement','AdminPin','AdminUnpin','DeleteMessage','Publish','Remove','Block','Unblock'){$c[$n]=$dialog.FindName($n)}
 $c.Endpoint.Text='';$session=@{token='';until=[datetime]::MinValue;url=''}
 $lock={$session.token='';$session.url='';$c.Password.Clear();$c.AdminTabs.IsEnabled=$false;$c.Enroll.IsEnabled=$false;$c.V617Package.IsEnabled=$false;$c.Messages.ItemsSource=$null;$c.Catalog.ItemsSource=$null;$c.Members.ItemsSource=$null;$c.State.Text=(Get-VIText 'Verrouille')}
 $refresh={try{
  if(!$session.token -or [datetime]::UtcNow -ge $session.until){& $lock;return}
  $r=Invoke-V613Admin '/v1/admin/state' $session.token
  $c.Messages.ItemsSource=@(foreach($m in @($r.messages)){if($m){[pscustomobject]@{id=$m.id;label=($m.name+' ['+$m.kind+'] '+$m.text)}}})
  $c.Catalog.ItemsSource=@(foreach($m in @($r.catalog)){if($m){[pscustomobject]@{id=$m.id;label=($m.kind+' / '+$m.title+' / '+$m.url)}}})
  $c.Members.ItemsSource=@(foreach($m in @($r.members)){if($m){[pscustomobject]@{id=$m.id;label=($m.name+$(if($m.blocked){' / bloque'}else{' / actif'}))}}})
  $c.AdminTabs.IsEnabled=$true;$c.Enroll.IsEnabled=$true;$c.V617Package.IsEnabled=$true;$script:v613AdminKnown=$true;Sync-V611AdminButton;$c.State.Text='Session autorisee / expiration apres 15 minutes'
 }catch{& $lock;$c.State.Text='Session expiree ou serveur indisponible.'}}
 $c.V617Package.Add_Click({if($session.token -and [datetime]::UtcNow -lt $session.until){try{$null=Invoke-V613Admin '/v1/admin/state' $session.token;Show-V617Package}catch{Show-Error $_.Exception.Message}}})
 $c.Enroll.Add_Click({if($session.token -and [datetime]::UtcNow -lt $session.until){try{$null=Invoke-V613Admin '/v1/admin/state' $session.token;Show-V613NewPlayerPreview}catch{& $lock}}})
 $c.Login.Add_Click({try{
  $url=Get-V613Project;$device='';if(!$c.Endpoint.Text.Trim()){throw 'E-mail requis.'}
  $pw=$c.Password.Password;if(!$pw){throw 'Mot de passe requis.'}
  try{$r=Invoke-V613Rest '/auth/v1/token?grant_type=password' '' 'POST' @{email=$c.Endpoint.Text.Trim();password=$pw};if(!$r.access_token){throw 'Connexion refusee.'};$null=Invoke-V613Admin '/v1/admin/state' ([string]$r.access_token)}finally{$c.Password.Clear();$pw=$null;$device=$null}
  if(!$r.access_token){throw 'Session refusee.'}
  $session.token=[string]$r.access_token;$session.url=$url;$session.until=[datetime]::UtcNow.AddSeconds([Math]::Min(900,[int]$r.expires_in));$script:v609Endpoint=$url;& $refresh
 }catch{& $lock;$c.State.Text='Acces refuse ou non configure : compte administrateur Supabase requis.'}})
 $c.Logout.Add_Click({try{if($session.token){$null=Invoke-V613Admin '/v1/admin/logout' $session.token}}catch{};& $lock})
 $c.Refresh.Add_Click($refresh)
 $c.AdminPin.Add_Click({try{if(!$session.token -or [datetime]::UtcNow -ge $session.until){return};if(!(Confirm 'Publier cette annonce pour tous les membres ?')){return};$null=Invoke-V613Rest '/rest/v1/rpc/vi_owner_announce' $session.token 'POST' @{p_text=$c.AdminAnnouncement.Text};$c.AdminAnnouncement.Clear();& $refresh}catch{$c.State.Text=$_.Exception.Message}})
 $c.AdminUnpin.Add_Click({try{if(!$session.token -or [datetime]::UtcNow -ge $session.until){return};$null=Invoke-V613Rest '/rest/v1/rpc/vi_owner_unpin' $session.token 'POST' @{};& $refresh}catch{$c.State.Text=$_.Exception.Message}})
 $c.DeleteMessage.Add_Click({try{$m=$c.Messages.SelectedItem;if($m -and (Confirm 'Supprimer ce message pour tous les membres ?')){$null=Invoke-V613Admin ('/v1/admin/messages/'+$m.id) $session.token;& $refresh}}catch{$c.State.Text='Action refusee ou non confirmee.'}})
 $c.Publish.Add_Click({try{if(!(Confirm 'Publier ce depot dans le catalogue recommande ? Verifie les droits et la source.')){return};$null=Invoke-V613Admin '/v1/admin/catalog' $session.token @{title=$c.TitleInput.Text;description=$c.Description.Text;url=$c.Url.Text;kind=@('engine','mod')[$c.Kind.SelectedIndex]};& $refresh}catch{$c.State.Text='Publication non confirmee. Verifie le depot et les champs.'}})
 $c.Remove.Add_Click({try{$m=$c.Catalog.SelectedItem;if($m -and (Confirm 'Retirer cette entree du catalogue ?')){$null=Invoke-V613Admin ('/v1/admin/catalog/'+$m.id) $session.token;& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $c.Block.Add_Click({try{$m=$c.Members.SelectedItem;if($m -and (Confirm 'Bloquer ce membre ?')){$null=Invoke-V613Admin ('/v1/admin/members/'+$m.id) $session.token @{blocked=$true};& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $c.Unblock.Add_Click({try{$m=$c.Members.SelectedItem;if($m){$null=Invoke-V613Admin ('/v1/admin/members/'+$m.id) $session.token @{blocked=$false};& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(5);$timer.Add_Tick({if($session.token -and [datetime]::UtcNow -ge $session.until){& $lock}});$timer.Start()
 $script:v6010AdminOpen=$true
 try{[void]$dialog.ShowDialog()}finally{$timer.Stop();try{if($session.token){$null=Invoke-V613Admin '/v1/admin/logout' $session.token}}catch{};& $lock;$script:v6010AdminOpen=$false}
}

function Initialize-V612Chrome {
 if($SelfTest -or $win.Content -isnot [Windows.Controls.Grid]){return}
 $old=$win.Content;$wrapper=$null
 try{
  $bar=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Height="42" Background="#10141D"><Grid.Resources><Style TargetType="Button"><Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="#D7DFEB"/><Setter Property="Width" Value="44"/><Setter Property="Height" Value="38"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Background" Value="#344054"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></Grid.Resources><DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="AdminTop" Content="Admin" Width="62" Visibility="Collapsed" ToolTip="Mon espace administrateur"/><Button x:Name="Min" Content="&#xE921;" FontFamily="Segoe MDL2 Assets" ToolTip="Reduire"/><Button x:Name="Max" Content="&#xE922;" FontFamily="Segoe MDL2 Assets" ToolTip="Agrandir ou restaurer"/><Button x:Name="Quit" Content="&#xE8BB;" FontFamily="Segoe MDL2 Assets" ToolTip="Fermer"/></StackPanel><StackPanel Orientation="Horizontal" Margin="14,0" VerticalAlignment="Center"><Border Background="#475E77" CornerRadius="6" Padding="6,3"><TextBlock Text="VI" FontSize="13" FontWeight="Bold" Foreground="White"/></Border><TextBlock Text="VIStudio" FontSize="15" FontWeight="SemiBold" Foreground="#F1F4F9" Margin="9,0,0,0" VerticalAlignment="Center"/><TextBlock x:Name="Version" Foreground="#8999B0" FontSize="11" Margin="12,0,0,0" VerticalAlignment="Center"/></StackPanel></DockPanel></Grid>
'@))
  $bar.FindName('Version').Text=(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
  $wrapper=New-Object Windows.Controls.Grid;$r0=New-Object Windows.Controls.RowDefinition;$r0.Height=[Windows.GridLength]::new(42);$r1=New-Object Windows.Controls.RowDefinition;$r1.Height=[Windows.GridLength]::new(1,[Windows.GridUnitType]::Star);[void]$wrapper.RowDefinitions.Add($r0);[void]$wrapper.RowDefinitions.Add($r1)
  $win.Content=$null;[Windows.Controls.Grid]::SetRow($old,1);[void]$wrapper.Children.Add($old);[void]$wrapper.Children.Add($bar);$win.Content=$wrapper
  $chrome=New-Object Windows.Shell.WindowChrome;$chrome.CaptionHeight=42;$chrome.ResizeBorderThickness=[Windows.Thickness]::new(6);$chrome.GlassFrameThickness=[Windows.Thickness]::new(0);$chrome.CornerRadius=[Windows.CornerRadius]::new(0);$chrome.UseAeroCaptionButtons=$false
  [Windows.Shell.WindowChrome]::SetWindowChrome($win,$chrome);$win.WindowStyle='None'
  foreach($n in 'AdminTop','Min','Max','Quit'){[Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($bar.FindName($n),$true)}
  $bar.FindName('Min').Add_Click({$win.WindowState='Minimized'});$bar.FindName('Max').Add_Click({$win.WindowState=if($win.WindowState -eq 'Maximized'){'Normal'}else{'Maximized'}});$bar.FindName('Quit').Add_Click({$win.Close()})
  $script:v612ChromeBar=$bar;$script:v612ContentRoot=$old;$bar.FindName('AdminTop').Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}});Sync-V611AdminButton
  $win.Add_StateChanged({if($script:v612ChromeBar){$script:v612ChromeBar.FindName('Max').Content=[string][char]$(if($win.WindowState -eq 'Maximized'){0xE923}else{0xE922})}})
 }catch{try{[Windows.Shell.WindowChrome]::SetWindowChrome($win,$null);$win.WindowStyle='SingleBorderWindow';if($wrapper){$wrapper.Children.Remove($old);$win.Content=$null;$win.Content=$old}}catch{};Write-Startup ('V612 barre de titre : '+$_.Exception.Message)}
}
function Invoke-V612Mci([string]$command){
 if(!('VI612.Mci' -as [type])){
 Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
namespace VI612 {
 public static class Mci {
  [DllImport("winmm.dll",CharSet=CharSet.Unicode)] public static extern int mciSendString(string command,StringBuilder output,int size,IntPtr callback);
  [DllImport("winmm.dll",CharSet=CharSet.Unicode)] public static extern bool mciGetErrorString(int error,StringBuilder text,int size);
 }
}
'@
 }
 $buf=New-Object Text.StringBuilder 256;$code=[VI612.Mci]::mciSendString($command,$buf,256,[IntPtr]::Zero)
 if($code){$err=New-Object Text.StringBuilder 256;[void][VI612.Mci]::mciGetErrorString($code,$err,256);throw ('Micro / audio : '+$err.ToString())}
 return $buf.ToString()
}
function Start-V612Voice($voice){
 if($voice.recording){return}
 $voice.alias='vi'+[guid]::NewGuid().ToString('N');$voice.path=Join-Path ([IO.Path]::GetTempPath()) ($voice.alias+'.wav')
 try{
  $null=Invoke-V612Mci ('open new type waveaudio alias '+$voice.alias)
  $null=Invoke-V612Mci ('set '+$voice.alias+' time format milliseconds')
  $null=Invoke-V612Mci ('set '+$voice.alias+' format tag pcm channels 1 samplespersec 16000 bitspersample 16 alignment 2 bytespersec 32000')
  $null=Invoke-V612Mci ('record '+$voice.alias)
  $voice.recording=$true;$voice.started=[datetime]::UtcNow
 }catch{try{$null=Invoke-V612Mci ('close '+$voice.alias)}catch{};$voice.alias='';throw}
}
function Stop-V612Voice($voice,[bool]$keep){
 if(!$voice.recording){return}
 try{
  try{$null=Invoke-V612Mci ('stop '+$voice.alias);if($keep){$null=Invoke-V612Mci ('save '+$voice.alias+' "'+$voice.path+'"')}}finally{try{$null=Invoke-V612Mci ('close '+$voice.alias)}catch{};$voice.recording=$false;$voice.alias=''}
  if($keep){$f=Get-Item -LiteralPath $voice.path;if($f.Length -lt 45 -or $f.Length -gt 1920044){throw 'Vocal vide ou trop volumineux.'};$voice.audio=[Convert]::ToBase64String([IO.File]::ReadAllBytes($voice.path))}
 }finally{if(Test-Path -LiteralPath $voice.path){Remove-Item -LiteralPath $voice.path -Force}}
}
function Play-V612Voice($voice,[string]$audio){
 if($audio.Length -gt 2600000){throw 'Vocal trop volumineux.'}
 if($voice.player){$voice.player.Stop();$voice.player.Dispose();$voice.player=$null};if($voice.stream){$voice.stream.Dispose()}
 $bytes=[Convert]::FromBase64String($audio)
 if($bytes.Length -lt 44 -or $bytes.Length -gt 1920044 -or [Text.Encoding]::ASCII.GetString($bytes,0,4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($bytes,8,4) -ne 'WAVE'){throw 'Format audio invalide.'}
 $voice.stream=[IO.MemoryStream]::new($bytes,$false);$voice.player=[Media.SoundPlayer]::new($voice.stream);$voice.player.Load();$voice.player.Play()
}


function Get-V613GuestPath { Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'VIStudio-Community\guest-session.bin' }
function Read-V613Guest {
 try{
  Add-Type -AssemblyName System.Security
  $path=Get-V613GuestPath;if(!(Test-Path -LiteralPath $path -PathType Leaf)){return}
  Assert-V608SavePath (Split-Path -Parent $path)
  $f=Get-Item -LiteralPath $path -Force;if($f.Length -gt 16384 -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){return}
  $bytes=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($path),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
  try{$token=[Text.Encoding]::UTF8.GetString($bytes);if($token.Length -le 4096 -and $token -match '^[A-Za-z0-9._-]+$'){return $token}}finally{[Array]::Clear($bytes,0,$bytes.Length)}
 }catch{}
}
function Save-V613Guest([string]$token){
 if(!$token -or $token.Length -gt 4096 -or $token -notmatch '^[A-Za-z0-9._-]+$'){return}
 try{
  Add-Type -AssemblyName System.Security
  $path=Get-V613GuestPath;$dir=Split-Path -Parent $path;Ensure-Dir $dir;Assert-V608SavePath $dir
  if(Test-Path -LiteralPath $path){if((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){return}}
  $bytes=[Text.Encoding]::UTF8.GetBytes($token)
  try{$cipher=[Security.Cryptography.ProtectedData]::Protect($bytes,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser);[IO.File]::WriteAllBytes($path,$cipher)}finally{[Array]::Clear($bytes,0,$bytes.Length)}
 }catch{}
}


function Set-V615Badge([int]$count){
 $previous=[int]$script:v615Unread
 $script:v615Unread=[Math]::Max(0,$count)
 $b=$hubView.FindName('V615Badge');$label=$hubView.FindName('V615BadgeText')
 if($b -and $label){$b.Visibility=if($count -gt 0){'Visible'}else{'Collapsed'};$label.Text=if($count -gt 99){'99+'}else{[string]$count}}
 if(!$SelfTest -and $count -gt $previous -and $b -and [Windows.SystemParameters]::ClientAreaAnimation){Animate-Workspace $b}
 if($script:v615NativeBadge -and $script:v615NativeBadgeText){$script:v615NativeBadge.Visibility=if($count -gt 0){'Visible'}else{'Collapsed'};$script:v615NativeBadgeText.Text=if($count -gt 99){'99+'}else{[string]$count}}
 if($script:v6010NativeBubble){$script:v6010NativeBubble.ToolTip=if($count){'Community : '+$count+' nouveaux messages'}else{'VIStudio Community'};$script:v6010NativeBubble.Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($count){'#F55D85'}else{'#9A3973'}))}
}
function Start-V615Badge {
 if($SelfTest){return}
 Add-Type -AssemblyName System.Net.Http
 $handler=[Net.Http.HttpClientHandler]::new();$handler.AllowAutoRedirect=$false
 $script:v615Http=[Net.Http.HttpClient]::new($handler);$script:v615Http.Timeout=[TimeSpan]::FromSeconds(10);$script:v615Http.MaxResponseContentBufferSize=1MB
 $script:v615State=@{task=$null;req=$null;op='';token='';until=[datetime]::MinValue;user='';seen=[datetime]::UtcNow;next=[datetime]::MinValue}
 $script:v615Timer=New-Object Windows.Threading.DispatcherTimer;$script:v615Timer.Interval=[TimeSpan]::FromSeconds(1)
 $script:v615Timer.Add_Tick({
  $s=$script:v615State
  if($s.task -and $s.task.IsCompleted){
   try{
    $res=$s.task.GetAwaiter().GetResult()
    try{if(!$res.IsSuccessStatusCode){throw 'Notification service unavailable'};$body=$res.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json}finally{$res.Dispose()}
    if($s.op -eq 'refresh'){
     if(!$body.access_token -or !$body.refresh_token -or !$body.user.id){throw 'Invalid session'}
     $s.token=[string]$body.access_token;$s.until=[datetime]::UtcNow.AddSeconds([int]$body.expires_in);$s.user=[string]$body.user.id
     $script:v613GuestRefresh=[string]$body.refresh_token;Save-V613Guest $script:v613GuestRefresh
    }elseif(!$script:v609ChatOpen){Set-V615Badge (@($body|Where-Object {$_ -and $_.id}).Count)}
   }catch{$s.next=[datetime]::UtcNow.AddMinutes(2)}finally{$s.req.Dispose();$s.req=$null;$s.task=$null}
  }
  if($script:v609ChatOpen -or $s.task -or [datetime]::UtcNow -lt $s.next){return}
  $s.next=[datetime]::UtcNow.AddSeconds(15)
  if(!$script:v613GuestRefresh){$script:v613GuestRefresh=Read-V613Guest}
  if(!$script:v613GuestRefresh){return}
  try{
   if(!$s.token -or [datetime]::UtcNow -ge $s.until.AddSeconds(-90)){
    $s.op='refresh';$req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post,((Get-V613Project)+'/auth/v1/token?grant_type=refresh_token'))
    $req.Content=[Net.Http.StringContent]::new((@{refresh_token=$script:v613GuestRefresh}|ConvertTo-Json -Compress),[Text.Encoding]::UTF8,'application/json')
   }else{
    $s.op='feed';$since=[Uri]::EscapeDataString($s.seen.ToString('o'));$req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get,((Get-V613Project)+'/rest/v1/vi_messages?select=id&sender_id=neq.'+$s.user+'&at=gt.'+$since+'&limit=100'))
    $req.Headers.Authorization=[Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$s.token)
   }
   [void]$req.Headers.TryAddWithoutValidation('apikey',(Get-V613PublicKey));$s.req=$req;$s.task=$script:v615Http.SendAsync($req)
  }catch{if($s.req){$s.req.Dispose();$s.req=$null};$s.task=$null}
 })
 $script:v615Timer.Start();$win.Add_Closed({$script:v615Timer.Stop();$script:v615Http.Dispose()})
}

function Show-V609Chat {
 if($script:hubBusy -or $script:job -or $script:v609ChatOpen){return}
 if($script:v615State -and $script:v615State.task -and $script:v615State.op -eq 'refresh'){Set-V60UpdateStatus 'Community : synchronisation de session, réessaie dans un instant.';return}
 Add-Type -AssemblyName System.Net.Http
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio Community" Width="1120" Height="780" MinWidth="780" MinHeight="540" Background="#15101F" Foreground="#ECF1FA" WindowStartupLocation="CenterOwner" WindowStyle="None">
<Window.Resources>
<Style TargetType="Button"><Setter Property="Foreground" Value="#EEF2FC"/><Setter Property="Background" Value="#34223F"/><Setter Property="BorderBrush" Value="#60416D"/><Setter Property="Padding" Value="13,9"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="11" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="0" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value=".78"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value=".4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="TextBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="PasswordBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ScrollBar"><Setter Property="Width" Value="6"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/></Track.DecreaseRepeatButton><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="#475569" CornerRadius="3"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb><Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/></Track.IncreaseRepeatButton></Track><ControlTemplate.Triggers><Trigger Property="Orientation" Value="Horizontal"><Setter Property="Height" Value="6"/><Setter Property="Width" Value="Auto"/><Setter TargetName="PART_Track" Property="IsDirectionReversed" Value="False"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ComboBoxItem"><Setter Property="Foreground" Value="#E5EAF3"/><Setter Property="Background" Value="#202938"/><Setter Property="Padding" Value="10,7"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem"><Border x:Name="Item" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" CornerRadius="5"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Item" Property="Background" Value="#394A61"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Item" Property="Background" Value="#64375D"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ComboBox"><Setter Property="Foreground" Value="#E5EAF3"/><Setter Property="Background" Value="#171D2A"/><Setter Property="MinHeight" Value="34"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox"><Grid><ToggleButton Focusable="False" IsChecked="{Binding IsDropDownOpen,Mode=TwoWay,RelativeSource={RelativeSource TemplatedParent}}"><ToggleButton.Template><ControlTemplate TargetType="ToggleButton"><Border CornerRadius="8" Background="#171D2A" BorderBrush="#3C465B" BorderThickness="1"><TextBlock Text="⌄" Foreground="#A5B4C7" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,11,0"/></Border></ControlTemplate></ToggleButton.Template></ToggleButton><ContentPresenter Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" Margin="10,6,30,6" VerticalAlignment="Center" IsHitTestVisible="False"/><Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False"><Border Background="#202938" BorderBrush="#46546A" BorderThickness="1" CornerRadius="8" Padding="4" MinWidth="{Binding ActualWidth,RelativeSource={RelativeSource TemplatedParent}}"><ScrollViewer MaxHeight="260" HorizontalScrollBarVisibility="Disabled"><ItemsPresenter/></ScrollViewer></Border></Popup></Grid></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="ListBoxItem"><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="Foreground" Value="#D5DFEC"/><Setter Property="Padding" Value="9,9"/><Setter Property="Margin" Value="0,0,0,3"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="Row" Background="Transparent" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#273347"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Row" Property="Background" Value="#314454"/><Setter Property="Foreground" Value="#FFD3B3"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>

<Grid Background="#15101F" Margin="0">
<Grid.RowDefinitions><RowDefinition Height="64"/><RowDefinition Height="*"/></Grid.RowDefinitions>
<Grid.ColumnDefinitions><ColumnDefinition Width="188"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
<Border Grid.ColumnSpan="2" BorderBrush="#4A2F58" BorderThickness="0,0,0,1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#46204D" Offset="0"/><GradientStop Color="#713055" Offset=".45"/><GradientStop Color="#25203F" Offset="1"/></LinearGradientBrush></Border.Background><DockPanel Margin="16,0">
<StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="ConnectionToggle" Content="&#xE713;" FontFamily="Segoe MDL2 Assets" ToolTip="Paramètres du salon" Padding="12,9" Margin="0,0,6,0"/><Button x:Name="Full" Content="&#xE922;" FontFamily="Segoe MDL2 Assets" ToolTip="Agrandir ou réduire" Padding="12,9" Margin="0,0,6,0"/><Button x:Name="Close" Content="← Bibliothèque" Padding="12,9" Margin="0"/></StackPanel>
<StackPanel Orientation="Horizontal" VerticalAlignment="Center"><Border Background="#6D306D" CornerRadius="11" Width="39" Height="39" Margin="0,0,10,0"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" Foreground="#FFE5ED" FontSize="20" VerticalAlignment="Center" HorizontalAlignment="Center"/></Border><StackPanel><TextBlock Text="VIStudio Community" FontSize="22" FontWeight="SemiBold" Foreground="#EFF4FC"/><TextBlock x:Name="State" Text="Salon privé · non connecté" Foreground="#98A8BD" FontSize="11" TextTrimming="CharacterEllipsis" MaxWidth="330"/></StackPanel></StackPanel></DockPanel></Border>
<Border Grid.Row="1" Background="#211629" Padding="12,18,12,12" BorderBrush="#4A2F58" BorderThickness="0,0,1,0">
<DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="VICE SOCIAL  /  SALONS" Foreground="#8090A7" FontWeight="Bold" FontSize="10" Margin="8,0,0,12"/><ListBox x:Name="Filter" SelectedIndex="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Disabled" Background="Transparent" BorderThickness="0" Padding="0">
<ListBoxItem Content="▦  Accueil du club"/><ListBoxItem Content="#  Discussion"/><ListBoxItem Content="◈  Profils"/><ListBoxItem Content="◇  Mods"/><ListBoxItem Content="▱  Moteurs"/><ListBoxItem Content="★  Catalogue"/>
</ListBox></StackPanel><StackPanel DockPanel.Dock="Bottom"><Button x:Name="Admin" Content="Mon espace admin" Visibility="Collapsed" Background="#49385F" Margin="0,0,0,8"/><Button x:Name="Disconnect" Content="Déconnecter" Visibility="Collapsed" Margin="0,0,0,7"/><TextBlock Text="ESPACE COMMUNAUTAIRE" FontSize="10" Foreground="#8295A9" FontWeight="Bold" Margin="7,5,0,0"/><TextBlock Text="Communauté ouverte aux invités. Respecte les autres joueurs." TextWrapping="Wrap" Foreground="#8A9AB0" FontSize="11" Margin="7,4,0,0"/></StackPanel><Border/></DockPanel></Border>
<Grid Grid.Row="1" Grid.Column="1" Background="#15101F" Margin="16,10,16,12">
<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<Border Background="#291C37" CornerRadius="12" Padding="13,10" Margin="0,0,0,10"><DockPanel><Border DockPanel.Dock="Right" Background="#4B284C" CornerRadius="8" Padding="8,5" VerticalAlignment="Center"><TextBlock x:Name="FeedState" Text="Hors ligne" FontSize="11" Foreground="#FFC0DA"/></Border><StackPanel><TextBlock x:Name="Heading" Text="Accueil du club" FontSize="22" FontWeight="SemiBold" Foreground="#EFF4FC"/><TextBlock x:Name="ChannelHint" Text="Retrouve les dernières publications." Foreground="#CAB7D2" FontSize="12" Margin="0,3,0,0"/></StackPanel></DockPanel></Border>
<Expander Grid.Row="1" x:Name="Connection" IsExpanded="False" Margin="0,0,0,10"><Expander.Template><ControlTemplate TargetType="Expander"><ContentPresenter x:Name="Details" ContentSource="Content" Visibility="Collapsed"/><ControlTemplate.Triggers><Trigger Property="IsExpanded" Value="True"><Setter TargetName="Details" Property="Visibility" Value="Visible"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Expander.Template>
<Border Background="#1B2635" CornerRadius="13" BorderBrush="#62446B" BorderThickness="1" Padding="15"><StackPanel><DockPanel><Button x:Name="CloseConnection" Content="✕" DockPanel.Dock="Right" Padding="10,5"/><TextBlock Text="Rejoindre le salon privé" Foreground="#EAF2FB" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel><TextBlock Text="Choisis un pseudo pour rejoindre le club. Ton accès invité est conservé sur ton compte Windows." FontSize="12" Foreground="#9DADC3" TextWrapping="Wrap" Margin="0,4,0,9"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><StackPanel Grid.ColumnSpan="3"><TextBlock Text="Ton pseudo" Foreground="#B7C7DA" FontSize="12" FontWeight="SemiBold"/><TextBox x:Name="Endpoint" MaxLength="24" Margin="0,5,0,0"/></StackPanel><PasswordBox x:Name="Token" Visibility="Collapsed"/></Grid><Button x:Name="Refresh" Content="Rejoindre en invité  →" Background="#9A3973" HorizontalAlignment="Right" Margin="0,10,0,0"/></StackPanel></Border></Expander>
<Grid Grid.Row="2" ClipToBounds="True">
<ScrollViewer x:Name="Empty" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" MaxWidth="450" Margin="12,26">
<Border CornerRadius="19" Padding="24" BorderBrush="#71466E" BorderThickness="1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#45254C" Offset="0"/><GradientStop Color="#30203E" Offset=".7"/><GradientStop Color="#291A34" Offset="1"/></LinearGradientBrush></Border.Background><StackPanel><Border Background="#693363" Width="64" Height="64" CornerRadius="19" HorizontalAlignment="Center"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" FontSize="28" Foreground="#FFC0DA" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock x:Name="EmptyTitle" Text="Bienvenue au club" FontSize="26" Foreground="#EDF2FA" FontWeight="Bold" TextAlignment="Center" Margin="0,16,0,0"/><TextBlock x:Name="EmptyText" Text="Choisis un pseudo et retrouve tes amis." TextWrapping="Wrap" Foreground="#C9B5CF" FontSize="13" TextAlignment="Center" Margin="0,8,0,15"/><Button x:Name="ConnectEmpty" Content="Rejoindre Community  →" Background="#9A3973" HorizontalAlignment="Center" Padding="18,11" Margin="0"/></StackPanel></Border>
<UniformGrid Columns="3" Margin="0,12,0,0"><Border Background="#1C2534" CornerRadius="10" Padding="9" Margin="0,0,6,0"><StackPanel><TextBlock Text="🎙" FontSize="19" HorizontalAlignment="Center"/><TextBlock Text="Vocaux" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border><Border Background="#1C2534" CornerRadius="10" Padding="9" Margin="0,0,6,0"><StackPanel><TextBlock Text="◈" FontSize="19" Foreground="#ACDBD0" HorizontalAlignment="Center"/><TextBlock Text="Profils" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border><Border Background="#1C2534" CornerRadius="10" Padding="9"><StackPanel><TextBlock Text="◇" FontSize="19" Foreground="#C5BAE8" HorizontalAlignment="Center"/><TextBlock Text="Projets" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border></UniformGrid>
</StackPanel></ScrollViewer>
<ListBox x:Name="Messages" Visibility="Collapsed" Background="Transparent" BorderThickness="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Auto">
<ListBox.ItemTemplate><DataTemplate><Grid Margin="0,4,0,4"><Grid.ColumnDefinitions><ColumnDefinition Width="45"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border x:Name="Avatar" Background="#5E3B66" Width="37" Height="37" CornerRadius="18" HorizontalAlignment="Left" VerticalAlignment="Top"><TextBlock Text="{Binding avatar}" Foreground="#FFE0C3" FontWeight="Bold" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><StackPanel Grid.Column="1"><WrapPanel><TextBlock Text="{Binding label}" Foreground="#E7EFF9" FontWeight="SemiBold" FontSize="13"/><TextBlock Text="{Binding time}" Foreground="#8999B0" FontSize="11" Margin="10,1,0,0"/></WrapPanel><Border x:Name="MessageCard" Background="#2A1D36" CornerRadius="0,13,13,13" Padding="13,10" Margin="0,6,0,2" HorizontalAlignment="Left" MaxWidth="720"><StackPanel><TextBlock x:Name="TypeLabel" Text="" Foreground="#FFC0DA" FontWeight="SemiBold" FontSize="10" Visibility="Collapsed" Margin="0,0,0,5"/><TextBlock Text="{Binding text}" Foreground="#E4EBF5" TextWrapping="Wrap" FontSize="14"/><Button x:Name="MessageAction" Content="Ouvrir" Tag="{Binding}" Visibility="Collapsed" HorizontalAlignment="Left" Margin="0,8,0,0" Padding="10,6" Background="#8A356D"/></StackPanel></Border></StackPanel></Grid><DataTemplate.Triggers><DataTrigger Binding="{Binding mine}" Value="True"><Setter TargetName="MessageCard" Property="Background" Value="#48304D"/><Setter TargetName="Avatar" Property="Background" Value="#80506D"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="file"><Setter TargetName="MessageCard" Property="Background" Value="#35263F"/><Setter TargetName="TypeLabel" Property="Text" Value="PIÈCE JOINTE"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Enregistrer"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="voice"><Setter TargetName="MessageCard" Property="Background" Value="#422747"/><Setter TargetName="TypeLabel" Property="Text" Value="VOCAL"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="▶ Écouter"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="profile"><Setter TargetName="MessageCard" Property="Background" Value="#48305D"/><Setter TargetName="TypeLabel" Property="Text" Value="PROFIL GRAPHIQUE"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Importer le profil"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="mod"><Setter TargetName="MessageCard" Property="Background" Value="#403153"/><Setter TargetName="TypeLabel" Property="Text" Value="MOD / GITHUB"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Voir le dépôt"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="engine"><Setter TargetName="MessageCard" Property="Background" Value="#403153"/><Setter TargetName="TypeLabel" Property="Text" Value="MOTEUR / GITHUB"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Voir le dépôt"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger></DataTemplate.Triggers></DataTemplate></ListBox.ItemTemplate></ListBox>
</Grid>
<StackPanel Grid.Row="3"><WrapPanel Margin="0,4,0,0"><Button x:Name="Copy" Content="Copier" Visibility="Collapsed"/><Button x:Name="Apply" Content="Appliquer le profil" Visibility="Collapsed"/><Button x:Name="Open" Content="Ouvrir le dépôt" Visibility="Collapsed"/><Button x:Name="SaveFile" Content="Enregistrer le fichier" Visibility="Collapsed"/><Button x:Name="Listen" Content="▶ Écouter le vocal" Visibility="Collapsed" Background="#9A3973"/><Button x:Name="StopAudio" Content="■ Arrêter" Visibility="Collapsed"/></WrapPanel>
<Border x:Name="Composer" Visibility="Collapsed" Background="#2A1D36" CornerRadius="14" BorderBrush="#533958" BorderThickness="1" Padding="10" Margin="0,6,0,0"><StackPanel>
<WrapPanel><ComboBox x:Name="Kind" SelectedIndex="0" Width="166" Margin="0,0,7,6"><ComboBoxItem Content="Discussion"/><ComboBoxItem Content="Profil graphique"/><ComboBoxItem Content="Mod (GitHub)"/><ComboBoxItem Content="Moteur (GitHub)"/></ComboBox><Button x:Name="Fill" Content="＋ Joindre mon profil" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="Attach" Content="＋ Joindre" IsEnabled="False" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="Record" Content="🎙 Vocal" IsEnabled="False" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="PreviewVoice" Content="▶ Préécouter" Visibility="Collapsed" Padding="9,6"/><Button x:Name="SendVoice" Content="Envoyer vocal" Visibility="Collapsed" Padding="9,6" Background="#9A3973"/><Button x:Name="CancelVoice" Content="Annuler" Visibility="Collapsed" Padding="9,6"/></WrapPanel>
<TextBlock x:Name="VoiceState" Text="" Foreground="#FFC0DA" TextWrapping="Wrap" FontSize="12" Margin="0,0,0,4"/><ProgressBar x:Name="VoiceProgress" Height="4" Maximum="18" Value="0" Visibility="Collapsed" Background="#3A4658" Foreground="#FF9AC6" Margin="0,0,0,6"/>
<DockPanel><Button x:Name="Send" Content="Envoyer  ➜" DockPanel.Dock="Right" Background="#9A3973" IsEnabled="False" Margin="8,0,0,0" Padding="15,8"/><TextBox x:Name="Message" MaxLength="2000" AcceptsReturn="True" TextWrapping="Wrap" Height="52" VerticalScrollBarVisibility="Auto" ToolTip="Entrée pour envoyer · Maj+Entrée pour une nouvelle ligne"/></DockPanel></StackPanel></Border>
</StackPanel></Grid></Grid></Window>
'@))
 $dialog.Owner=$win
 $frame=[Windows.Threading.DispatcherFrame]::new();$rootGrid=if($script:v612ContentRoot){$script:v612ContentRoot}else{$win.Content};$embedded=$rootGrid -is [Windows.Controls.Grid];$overlay=$null;$content=$null;$disabled=@();$dialogClosing=$false
 $closeChat={if($embedded){$frame.Continue=$false}else{$dialog.Close()}}
 $c=@{};foreach($n in 'Endpoint','Token','Messages','Message','Kind','State','Filter','Heading','Connection','Refresh','Disconnect','Full','Close','Admin','Copy','Apply','Open','Fill','Send','Empty','EmptyTitle','EmptyText','ConnectEmpty','Listen','StopAudio','Record','PreviewVoice','SendVoice','CancelVoice','VoiceState','ConnectionToggle','CloseConnection','Composer','FeedState','ChannelHint','VoiceProgress','Attach','SaveFile'){$c[$n]=$dialog.FindName($n)}
 $c.Endpoint.Text=''
 if(!$script:v613GuestRefresh){$script:v613GuestRefresh=Read-V613Guest}
 if($script:v613AdminKnown -or (Test-Path -LiteralPath (Get-V6010DevicePath) -PathType Leaf)){$c.Admin.Visibility='Visible'}
 $handler=New-Object Net.Http.HttpClientHandler;$handler.AllowAutoRedirect=$false
 $http=[Net.Http.HttpClient]::new($handler);$http.Timeout=[TimeSpan]::FromSeconds(12);$http.MaxResponseContentBufferSize=3MB
 $voice=@{recording=$false;alias='';path='';audio='';player=$null;stream=$null;started=[datetime]::MinValue};$ctx=@{url=(Get-V613Project);userId='';token='';refreshToken='';expires=[datetime]::MinValue;connected=$false;voiceEnabled=$false;task=$null;req=$null;op='';messages=@();catalog=@();last='';next=[datetime]::MinValue;sent=''}
 $render={
  $filter=$c.Filter.SelectedIndex;$c.FeedState.Text=if($ctx.connected){'● Connecté'}else{'Hors ligne'};$c.ChannelHint.Text=@('Les dernières publications du club.','Messages texte uniquement','Réglages graphiques à importer.','Découvrir les projets partagés.','Moteurs proposés par la communauté.',"Sélection de l’administration.")[[Math]::Max(0,$filter)];$c.Heading.Text=@('Accueil du club','Discussion','Profils graphiques','Mods','Moteurs','Catalogue recommandé')[[Math]::Max(0,$filter)]
  $rows=@(if($filter -eq 5){foreach($m in $ctx.catalog){[pscustomobject]@{id=$m.id;kind=$m.kind;label=('RECOMMANDÉ / '+$m.title);mine=$false;avatar='★';time='';text=($m.description+[Environment]::NewLine+$m.url);raw=$m.url}}}else{
   foreach($m in $ctx.messages){if($filter -eq 0 -or ($filter -eq 1 -and $m.kind -in 'voice','file') -or $m.kind -eq @('','chat','profile','mod','engine')[$filter]){[pscustomobject]@{id=$m.id;kind=$m.kind;label=if($m.pinned -and $m.is_admin){'📌 '+(Get-VIText 'Annonce épinglée')}elseif($m.is_admin){'VIStudio · ADMIN'}else{[string]$m.name};mine=([string]$m.sender_id -eq $ctx.userId);avatar=if($m.name){([string]$m.name).Substring(0,1).ToUpperInvariant()}else{'?'};time=try{([datetime]$m.at).ToLocalTime().ToString('dd/MM HH:mm')}catch{''};text=if($m.kind -eq 'voice'){('Message vocal · '+$m.duration+' s')}elseif($m.kind -eq 'profile'){try{$profile=Convert-V609Profile ([string]$m.text);($profile.engine+'  /  '+$profile.console+$(if($profile.profile){'  /  '+$profile.profile}))}catch{'Profil non reconnu'}}else{[string]$m.text};raw=[string]$m.text}}}
  })
  $c.Composer.Visibility=if($ctx.connected -and $filter -ne 5){'Visible'}else{'Collapsed'};$c.Disconnect.Visibility=if($ctx.connected){'Visible'}else{'Collapsed'};$c.Empty.Visibility=if($rows.Count){'Collapsed'}else{'Visible'};$c.Messages.Visibility=if($rows.Count){'Visible'}else{'Collapsed'}
  $c.EmptyTitle.Text=if($ctx.connected){'Tout commence ici'}else{'Bienvenue au club'}
  $c.EmptyText.Text=if($ctx.connected){'Aucune publication dans cette rubrique. Lance la discussion.'}else{'Choisis un pseudo pour rejoindre le club. Aucun serveur a configurer.'}
  $c.ConnectEmpty.Visibility=if($ctx.connected){'Collapsed'}else{'Visible'}
  $signature=($rows|ForEach-Object {$_.id+':'+$_.label}) -join '|';$signature=[string]$filter+'|'+$signature
  if($signature -ne $ctx.last){$oldSignature=$ctx.last;$ctx.last=$signature;$c.Messages.ItemsSource=$rows;if($rows.Count){if($ctx.messages|Where-Object {$_.pinned}){$c.Messages.ScrollIntoView($rows[0])}else{$c.Messages.ScrollIntoView($rows[-1])};if($oldSignature){Animate-Workspace $c.Messages}}}
 }
 $start={param($op,$path,$method,$data)
  if($op -in 'file-send','voice-send'){return}
  if($ctx.task){return}
  if($op -notin 'login','refresh','guest' -and !$ctx.token){return}
  switch($op){
   'login' {$path='/auth/v1/token?grant_type=password'}
   'guest' {$path='/auth/v1/signup';$data=@{}}
   'join' {$path='/rest/v1/rpc/vi_join_guest';$method='POST';$data=@{p_name=$c.Endpoint.Text.Trim()}}
   'refresh' {$path='/auth/v1/token?grant_type=refresh_token'}
   'me' {$path='/rest/v1/rpc/vi_me';$method='POST';$data=@{}}
   'messages' {$path='/rest/v1/vi_messages?select=id,sender_id,name,kind,text,duration,at,is_admin,pinned&kind=eq.chat&order=pinned.desc,at.desc,id.desc&limit=100'}
   'catalog' {$path='/rest/v1/vi_catalog?select=id,title,description,kind,url,at&order=at.desc&limit=100'}
   'send' {$path='/rest/v1/rpc/vi_send';$data=@{p_kind=$data.kind;p_text=$data.text}}
   'file-send' {$path='/rest/v1/rpc/vi_send_file';$data=@{p_name=$data.name;p_data=$data.data}}
   'file-get' {$id=($path -split '/')[-1];$path='/rest/v1/rpc/vi_get_file';$method='POST';$data=@{p_id=$id}}
   'voice-send' {$path='/rest/v1/rpc/vi_send_voice';$data=@{p_audio=$data.audio}}
   'voice-play' {$id=($path -split '/')[-1];$path='/rest/v1/rpc/vi_get_voice';$method='POST';$data=@{p_id=$id}}
   default {throw 'Route Community inconnue.'}
  }
  $req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method),((Get-V613Project)+$path))
  [void]$req.Headers.TryAddWithoutValidation('apikey',(Get-V613PublicKey))
  if($op -notin 'login','refresh','guest'){$req.Headers.Authorization=[Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$ctx.token)}
  if($null -ne $data){$req.Content=[Net.Http.StringContent]::new(($data|ConvertTo-Json -Depth 8 -Compress),[Text.Encoding]::UTF8,'application/json')}
  $ctx.op=$op;$ctx.req=$req;$ctx.task=$http.SendAsync($req);$c.Send.IsEnabled=$false
 }
 $disconnect={
  if($voice.recording){try{Stop-V612Voice $voice $false}catch{}};if($voice.player){$voice.player.Stop()};$voice.audio='';$c.VoiceState.Text='';$ctx.connected=$false;$ctx.voiceEnabled=$false;$ctx.token='';$ctx.refreshToken='';$ctx.expires=[datetime]::MinValue;$ctx.messages=@();$ctx.catalog=@();$c.Token.Clear();$c.Send.IsEnabled=$false;$c.State.Text='Salon privé · hors ligne';$c.Endpoint.IsEnabled=$true;$c.Token.IsEnabled=$true;$c.Connection.IsExpanded=$true;& $render
 }
 $c.ConnectEmpty.Add_Click({$c.Connection.IsExpanded=$true;[void]$c.Endpoint.Focus()})
 $c.ConnectionToggle.Add_Click({$c.Connection.IsExpanded=!$c.Connection.IsExpanded})
 $c.CloseConnection.Add_Click({$c.Connection.IsExpanded=$false})
 $c.Messages.Add_SelectionChanged({$m=$c.Messages.SelectedItem;$c.Copy.Visibility=if($m -and $m.kind -eq 'chat'){'Visible'}else{'Collapsed'};$c.Apply.Visibility='Collapsed';$c.Open.Visibility='Collapsed';$c.Listen.Visibility='Collapsed';$c.SaveFile.Visibility='Collapsed'})
 $refreshVoice={
  foreach($n in 'Attach','Record','PreviewVoice','SendVoice','CancelVoice','VoiceProgress','Fill','Kind'){$c[$n].Visibility='Collapsed';$c[$n].IsEnabled=$false}
 }
 & $refreshVoice

 $c.Attach.Add_Click({try{
  if(!$ctx.connected -or $ctx.task){return}
  $f=New-Object Microsoft.Win32.OpenFileDialog;$f.Filter='Images, PDF, texte|*.png;*.jpg;*.jpeg;*.webp;*.pdf;*.txt';$f.CheckFileExists=$true
  if(!$f.ShowDialog($win)){return};$item=Get-Item -LiteralPath $f.FileName
  if($item.Length -lt 1 -or $item.Length -gt 1MB -or $item.Name -notmatch '^[\p{L}\p{N} _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' -or $item.Name -match '\.\.'){throw 'Fichier non pris en charge (1 Mo maximum).'}
  if(!(Confirm ('Partager ce fichier avec tous les membres : '+$item.Name+' ?'))){return}
  $bytes=[IO.File]::ReadAllBytes($item.FullName);if($bytes.Length -gt 1MB){throw 'Fichier trop grand.'}
  & $start 'file-send' '' 'POST' @{name=($item.BaseName+$item.Extension.ToLowerInvariant());data=[Convert]::ToBase64String($bytes)}
  $c.VoiceState.Text='Envoi du fichier...'
 }catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.SaveFile.Add_Click({try{$m=$c.Messages.SelectedItem;if($ctx.connected -and !$ctx.task -and $m.kind -eq 'file' -and $m.id -match '^[a-f0-9-]{36}$'){& $start 'file-get' ('/file/'+$m.id) 'GET' $null}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.Record.Add_Click({try{
  if($voice.recording){Stop-V612Voice $voice $true;$c.VoiceState.Text='Vocal pret. Ecoute ou envoie.'}elseif($ctx.connected -and !$ctx.task){Start-V612Voice $voice;$c.VoiceState.Text='Enregistrement... 0 / 18 s'}
 }catch{$c.VoiceState.Text=$_.Exception.Message};& $refreshVoice})
 $c.PreviewVoice.Add_Click({try{if($voice.audio){Play-V612Voice $voice $voice.audio;$c.StopAudio.Visibility='Visible'}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.CancelVoice.Add_Click({try{if($voice.recording){Stop-V612Voice $voice $false};if($voice.player){$voice.player.Stop()};$voice.audio='';$c.VoiceState.Text=''}catch{};& $refreshVoice})
 $c.SendVoice.Add_Click({try{if($ctx.connected -and !$ctx.task -and $voice.audio){& $start 'voice-send' '/v1/voice' 'POST' @{audio=$voice.audio};$c.VoiceState.Text='Envoi du vocal...'}}catch{$c.VoiceState.Text=$_.Exception.Message};& $refreshVoice})
 $c.Listen.Add_Click({try{$m=$c.Messages.SelectedItem;if($ctx.connected -and !$ctx.task -and $m.kind -eq 'voice' -and $m.id -match '^[a-f0-9-]{36}$'){& $start 'voice-play' ('/v1/voice/'+$m.id) 'GET' $null}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.StopAudio.Add_Click({if($voice.player){$voice.player.Stop()};$c.StopAudio.Visibility='Collapsed'})
 $c.Refresh.Add_Click({try{
  if($ctx.task -or $ctx.connected){return};$nick=$c.Endpoint.Text.Trim();if(!$script:v613GuestRefresh -and ($nick.Length -lt 2 -or $nick.Length -gt 24)){throw 'Pseudo : 2 à 24 caractères.'};$c.State.Text='Connexion en cours…';$c.Endpoint.IsEnabled=$false;if($script:v613GuestRefresh){& $start 'refresh' '' 'POST' @{refresh_token=$script:v613GuestRefresh}}else{& $start 'guest' '' 'POST' @{}}
 }catch{$c.State.Text=$_.Exception.Message}})
 $c.Disconnect.Add_Click({& $disconnect})
 $c.Full.Add_Click({if($embedded -and $overlay){$overlay.Padding=if($overlay.Padding.Left -gt 0){[Windows.Thickness]::new(0)}else{[Windows.Thickness]::new(12)};$c.Full.ToolTip=if($overlay.Padding.Left -gt 0){'Agrandir'}else{'Réduire'}}else{$dialog.WindowState=if($dialog.WindowState -eq 'Maximized'){'Normal'}else{'Maximized'}}})
 $c.Close.Add_Click($closeChat)
 $c.Filter.Add_SelectionChanged({if($c.Filter.SelectedIndex -in 1,2,3,4){$c.Kind.SelectedIndex=$c.Filter.SelectedIndex-1};& $render;if($c.Filter.SelectedIndex -eq 5 -and $ctx.connected -and !$ctx.task){& $start 'catalog' '/v1/catalog' 'GET' $null}})
 $c.Admin.Add_Click({$script:v6010OpenAfterChat=$true;& $closeChat})
 $c.Copy.Add_Click({$m=$c.Messages.SelectedItem;if($m){[Windows.Clipboard]::SetText([string]$m.raw)}})
 $c.Apply.Add_Click({try{$m=$c.Messages.SelectedItem;if(!$m -or $m.kind -ne 'profile'){throw 'Selectionne un profil graphique.'};Import-V609Profile (Convert-V609Profile $m.raw)}catch{$c.State.Text=$_.Exception.Message}})
 $c.Open.Add_Click({try{$m=$c.Messages.SelectedItem;if(!$m -or $m.kind -notin 'mod','engine'){throw 'Selectionne un lien de mod ou moteur.'};$u=[Uri]::new([string]$m.raw);if($u.Scheme -cne 'https' -or $u.Host -cne 'github.com' -or !$u.IsDefaultPort -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -cnotmatch '^/[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_.-]{1,100}(/releases)?/?$'){throw 'Lien refuse.'};if(Confirm ('Ouvrir ce depot externe ? '+$u.AbsoluteUri)){Start-Process $u.AbsoluteUri}}catch{$c.State.Text=$_.Exception.Message}})
 $c.Messages.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent,[Windows.RoutedEventHandler]{
  param($sender,$eventArgs)
  $source=$eventArgs.OriginalSource
  if($source -isnot [Windows.Controls.Button] -or !$source.Tag){return}
  $m=$source.Tag;if(!$m.id){return}
  $c.Messages.SelectedItem=$m
  $target=switch($m.kind){'file'{'SaveFile'};'voice'{'Listen'};'profile'{'Apply'};'mod'{'Open'};'engine'{'Open'}}
  if($target){$eventArgs.Handled=$true;$c[$target].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 })
 $c.Fill.Add_Click({try{$c.Message.Text=(Get-V609CurrentProfile $script:hubId|ConvertTo-Json -Compress);$c.Kind.SelectedIndex=1}catch{$c.State.Text=$_.Exception.Message}})
 $c.Message.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::Enter -and [Windows.Input.Keyboard]::Modifiers -eq [Windows.Input.ModifierKeys]::None -and $c.Send.IsEnabled){$eventArgs.Handled=$true;$c.Send.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}})
 $c.Send.Add_Click({try{
  if(!$ctx.connected -or $ctx.task){return};$k='chat';$body=$c.Message.Text.Trim();if(!$body){return}
  if($k -eq 'profile'){$body=Convert-V609Profile $body|ConvertTo-Json -Compress}
  $ctx.sent=$c.Message.Text;$c.Send.IsEnabled=$false;& $start 'send' '/v1/messages' 'POST' @{kind=$k;text=$body}
 }catch{$c.State.Text=$_.Exception.Message;$c.Send.IsEnabled=$ctx.connected}})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(300)
 $timer.Add_Tick({
  if($voice.recording){
   $elapsed=([datetime]::UtcNow-$voice.started).TotalSeconds;$c.VoiceProgress.Value=[Math]::Min(18,$elapsed);$c.VoiceState.Text=('● Enregistrement · '+[int]$elapsed+' / 18 s')
   if($elapsed -ge 18){try{Stop-V612Voice $voice $true;$c.VoiceState.Text='Vocal pret. Ecoute ou envoie.'}catch{$c.VoiceState.Text=$_.Exception.Message}}
  }
  & $refreshVoice
  if($ctx.task -and $ctx.task.IsCompleted){
   $op=$ctx.op
   try{
    $res=$ctx.task.GetAwaiter().GetResult()
    try{if(!$res.IsSuccessStatusCode){throw 'Serveur refuse'};$r=$res.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json}finally{$res.Dispose()}
    if(!$ctx.token -and $op -notin 'login','guest','refresh'){return}
    if($op -in 'login','refresh','guest'){
     if(!$r.access_token -or !$r.refresh_token){throw 'Session invalide.'};$ctx.token=[string]$r.access_token;$ctx.refreshToken=[string]$r.refresh_token;$ctx.expires=[datetime]::UtcNow.AddSeconds([int]$r.expires_in);$script:v613GuestRefresh=$ctx.refreshToken;Save-V613Guest $ctx.refreshToken;if($script:v615State){$script:v615State.token=$ctx.token;$script:v615State.until=$ctx.expires;$script:v615State.user=[string]$r.user.id}
    }
    if($op -in 'me','join'){if(!$r.id){throw 'Compte non autorise.'};$ctx.userId=[string]$r.id;if($script:v615State){$script:v615State.user=$ctx.userId};$ctx.voiceEnabled=[bool]$r.voice;$ctx.connected=$true;$c.Endpoint.Text=[string]$r.name;$c.Connection.IsExpanded=$false;$ctx.next=[datetime]::MinValue}
    if($op -eq 'messages'){$ctx.messages=@($r|Where-Object {$_}|Sort-Object @{Expression={$_.pinned};Descending=$true},at,id);if($script:v615State){if($ctx.messages.Count){$last=[datetimeoffset]::Parse([string]$ctx.messages[-1].at).UtcDateTime;if($last -gt $script:v615State.seen){$script:v615State.seen=$last}}};Set-V615Badge 0}
    if($op -eq 'catalog'){$ctx.catalog=@($r|Where-Object {$_})}
    if($op -eq 'file-send'){$c.VoiceState.Text='Fichier envoyé';$ctx.next=[datetime]::MinValue}
    if($op -eq 'file-get'){
     if([string]$r.name -notmatch '^[\p{L}\p{N} _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' -or [string]$r.name -match '\.\.' -or ([string]$r.data).Length -gt 1398104){throw 'Fichier invalide.'}
     $bytes=[Convert]::FromBase64String([string]$r.data);if(!$bytes.Length -or $bytes.Length -gt 1MB){throw 'Fichier invalide.'}
     $f=New-Object Microsoft.Win32.SaveFileDialog;$f.FileName=[string]$r.name;$f.DefaultExt=[IO.Path]::GetExtension([string]$r.name);$f.Filter='Fichier reçu|*'+$f.DefaultExt;$f.OverwritePrompt=$true
     if($f.ShowDialog($win)){if([IO.Path]::GetExtension($f.FileName) -ine $f.DefaultExt){throw 'Extension invalide.'};[IO.File]::WriteAllBytes($f.FileName,$bytes);try{[IO.File]::WriteAllText(($f.FileName+':Zone.Identifier'),"[ZoneTransfer]"+[Environment]::NewLine+"ZoneId=3")}catch{};$c.VoiceState.Text='Fichier enregistré. Analyse-le avant ouverture.'}
    }
    if($op -eq 'voice-send'){$voice.audio='';$c.VoiceState.Text='Vocal envoye';$ctx.next=[datetime]::MinValue}
    if($op -eq 'voice-play'){Play-V612Voice $voice ([string]$r.audio);$c.StopAudio.Visibility='Visible'}
    if($op -eq 'send'){if($c.Message.Text -ceq $ctx.sent){$c.Message.Clear()};$ctx.next=[datetime]::MinValue}
    & $render;if($ctx.connected){$c.State.Text='Connecté au club';$c.Send.IsEnabled=$true}
   }catch{if($op -in 'send','voice-send','voice-play','file-send','file-get' -and $ctx.connected){$c.State.Text='Action non confirmée. Réessaie ou vérifie ta connexion.';$c.Send.IsEnabled=$true}else{& $disconnect;$c.State.Text=if($op -eq 'refresh'){"Session invitée expirée ou indisponible. Contacte l’administrateur si le problème persiste."}else{'Connexion impossible : pseudo, accès invité ou configuration Supabase à vérifier.'}}}
   finally{$ctx.req.Dispose();$ctx.req=$null;$ctx.task=$null;if($op -notin 'send','voice-send','file-send','me','login','refresh','guest','join'){$ctx.next=[datetime]::UtcNow.AddSeconds(8)}}
   if($op -in 'guest','refresh' -and $ctx.token -and !$ctx.connected){& $start 'join' '' 'POST' @{};return}
  }
  if($ctx.connected -and !$ctx.task -and !$voice.recording -and [datetime]::UtcNow -ge $ctx.expires.AddSeconds(-90)){& $start 'refresh' '' 'POST' @{refresh_token=$ctx.refreshToken};return}
  if($ctx.connected -and !$ctx.task -and !$voice.recording -and [datetime]::UtcNow -ge $ctx.next){
   if($c.Filter.SelectedIndex -eq 5){& $start 'catalog' '/v1/catalog' 'GET' $null}else{& $start 'messages' '/v1/messages' 'GET' $null}
  }
 })
 $timer.Start();$script:v609ChatOpen=$true;$script:v6010OpenAfterChat=$false
 if($script:v613GuestRefresh){$c.Endpoint.IsEnabled=$false;& $start 'refresh' '' 'POST' @{refresh_token=$script:v613GuestRefresh}}
 $closedHandler={ $frame.Continue=$false };$escHandler={param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::Escape){$eventArgs.Handled=$true;& $closeChat}}
 try{
  if($embedded){
   $content=$dialog.Content;$dialog.Content=$null;$content.Resources.MergedDictionaries.Add($dialog.Resources)
   $overlay=New-Object Windows.Controls.Border;$overlay.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#15101F');$overlay.Padding=[Windows.Thickness]::new(12);$overlay.Child=$content
   [Windows.Controls.Grid]::SetRowSpan($overlay,[Math]::Max(1,$rootGrid.RowDefinitions.Count));[Windows.Controls.Grid]::SetColumnSpan($overlay,[Math]::Max(1,$rootGrid.ColumnDefinitions.Count));[Windows.Controls.Panel]::SetZIndex($overlay,200)
   foreach($child in @($rootGrid.Children)){if($child -is [Windows.UIElement] -and $child.IsEnabled){$disabled+=,$child;$child.IsEnabled=$false}}
   [void]$rootGrid.Children.Add($overlay);[Windows.Input.KeyboardNavigation]::SetTabNavigation($overlay,[Windows.Input.KeyboardNavigationMode]::Cycle);[void]$c.Close.Focus();$win.Add_Closed($closedHandler);$win.Add_PreviewKeyDown($escHandler);Animate-Workspace $overlay
   [Windows.Threading.Dispatcher]::PushFrame($frame)
  }else{[void]$dialog.ShowDialog()}
 }finally{
  if($embedded){$win.Remove_Closed($closedHandler);$win.Remove_PreviewKeyDown($escHandler);if($overlay){$rootGrid.Children.Remove($overlay);$overlay.Child=$null};foreach($child in $disabled){$child.IsEnabled=$true};try{$dialog.Close()}catch{}}
  $timer.Stop();try{if($voice.recording){Stop-V612Voice $voice $false};if($voice.player){$voice.player.Stop();$voice.player.Dispose()};if($voice.stream){$voice.stream.Dispose()}}catch{};$voice.audio='';$http.Dispose();if($ctx.req){$ctx.req.Dispose()};$c.Token.Clear();$ctx.token='';$ctx.refreshToken='';$script:v609ChatOpen=$false}
 if($script:v6010OpenAfterChat -and $win.IsVisible){$script:v6010OpenAfterChat=$false;Show-V6010Admin}
}

function Set-V613Home($view,[bool]$game,[int]$installed,[int]$ready,[bool]$preview=$false){
 $new=!$game -or !$installed -or !$ready
 $view.FindName('V613HomeTitle').Text=Get-VIText ($(if($new){'Bienvenue dans VIStudio'}else{'Prêt pour ta prochaine session'}))
 $view.FindName('V613HomeSubtitle').Text=Get-VIText ($(if($new){'Prépare ton jeu, choisis ton moteur et rejoins le club.'}else{'Ta bibliothèque, tes réglages et ta communauté.'}))
 $view.FindName('V613Onboarding').Visibility=if($new){'Visible'}else{'Collapsed'}
 $view.FindName('V613StartGuide').Visibility=if($new){'Visible'}else{'Collapsed'}
 $view.FindName('V613StartGuide').Content=Get-VIText ($(if($game -or $installed){"Continuer l’installation"}else{"Commencer l’installation"}))
 $view.FindName('V60QuickPlay').Visibility=if($new){'Collapsed'}else{'Visible'}
 $view.FindName('V613GameStep').Text=Get-VIText ($(if($game){'Jeu sélectionné'}else{'Sélectionner le jeu'}))
 $view.FindName('V613EngineStep').Text=Get-VIText ($(if($installed){'Moteur installé'}else{'Choisir un moteur'}))
 $view.FindName('V613PlayStep').Text=Get-VIText ($(if($ready){'Prêt à jouer'}else{'Vérifier la compatibilité'}))
 if($preview){
  foreach($n in 'VodkaVersion','LarpVersion','MiniVersion','AmdVersion','BogdyVersion'){$view.FindName($n).Text='À installer'}
  foreach($n in 'V609Installed','V609Ready'){$view.FindName($n).Text='0'}
  $view.FindName('V609Count').Text='—';$view.FindName('V609UpdateDetail').Text='Non vérifié';$view.FindName('V608GameState').Text='Aucune installation sélectionnée'
  $view.FindName('V611Admin').Visibility='Collapsed'
 }
}

function Get-V614GameCandidate {
 # Known local selections only; never execute or download anything during detection.
 $paths=@()
 if($hubUI.GamePath.Text){$paths+= $hubUI.GamePath.Text}
 if($ui.GamePath.Text){try{$paths+=Join-Path $ui.GamePath.Text 'game_scarlett_master.exe'}catch{}}
 if($hubGameDir -and (Test-Path -LiteralPath $hubGameDir -PathType Leaf)){try{$saved=(Get-Content -LiteralPath $hubGameDir -Raw -Encoding UTF8).Trim();if(Test-Path -LiteralPath $saved -PathType Container){$paths+=Join-Path $saved 'game_scarlett_master.exe'}else{$paths+=$saved}}catch{}}
 foreach($path in $paths){if($path -and [IO.Path]::GetExtension($path) -ieq '.exe' -and (Test-Path -LiteralPath $path -PathType Leaf)){return $path}}
}
function Get-V614GuideCanAdvance([int]$step,[string]$engine,[bool]$game,[bool]$ready,[bool]$busy){
 if($busy){return $false};switch($step){2{return [bool]$engine};3{return $game};4{return $ready};default{return $true}}
}
function Show-V613InstallGuide([bool]$preview=$false){
 if($script:v614GuideOpen -or (!$preview -and ($script:hubBusy -or $script:job))){return}
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio / Installation" Width="1040" Height="700" MinWidth="830" MinHeight="600" Background="#15101F" Foreground="#EDF2F9" FontFamily="Segoe UI" FontSize="14" WindowStartupLocation="CenterOwner" WindowStyle="None" ResizeMode="CanResizeWithGrip"><Window.Resources><Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="TextWrapping" Value="Wrap"/></Style><Style TargetType="Button"><Setter Property="Foreground" Value="#EFF5FA"/><Setter Property="Background" Value="#382641"/><Setter Property="Padding" Value="15,10"/><Setter Property="Margin" Value="0,0,8,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".83"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#2B1E39"/><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="BorderBrush" Value="#62446B"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style></Window.Resources>
<Grid><Grid.ColumnDefinitions><ColumnDefinition Width="218"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border Padding="20"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#552A59" Offset="0"/><GradientStop Color="#30203F" Offset=".46"/><GradientStop Color="#1C1428" Offset="1"/></LinearGradientBrush></Border.Background><DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="VIStudio" FontSize="22" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock Text="VICE PREMIUM / SETUP" FontSize="10" Foreground="#9BAEC2" Margin="0,4,0,26"/><ItemsControl x:Name="Steps"><ItemsControl.ItemTemplate><DataTemplate><Border Background="{Binding bg}" CornerRadius="9" Padding="12,11" Margin="0,0,0,6"><TextBlock Text="{Binding label}" Foreground="{Binding fg}" FontWeight="SemiBold" FontSize="13"/></Border></DataTemplate></ItemsControl.ItemTemplate></ItemsControl></StackPanel><StackPanel DockPanel.Dock="Bottom"><TextBlock x:Name="Mode" Text="Configuration locale" FontWeight="SemiBold" Foreground="#FFC0DA"/><TextBlock Text="Tes sauvegardes ne sont jamais remplacées par cet assistant." Foreground="#97A8BB" FontSize="12" Margin="0,5,0,0"/></StackPanel><Border/></DockPanel></Border>
<Grid Grid.Column="1" Margin="36,24,34,20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><DockPanel><Button x:Name="Close" Content="✕" DockPanel.Dock="Right" Padding="12,7" Margin="0"/><StackPanel><TextBlock x:Name="Kicker" Foreground="#FFC18C" FontSize="11" FontWeight="Bold"/><TextBlock x:Name="Title" FontSize="35" FontWeight="SemiBold" Margin="0,4,0,0"/><TextBlock x:Name="Subtitle" Foreground="#9FA9BC" Margin="0,6,0,12"/></StackPanel></DockPanel>
<ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto"><Grid Margin="0,6,8,8">
<StackPanel x:Name="P0"><Border Background="#3E264A" CornerRadius="19" Padding="24"><StackPanel><TextBlock Text="CONFIGURATION GUIDÉE" Foreground="#FFC18C" FontSize="11" FontWeight="Bold"/><TextBlock Text="Ta prochaine aventure commence ici." FontSize="27" FontWeight="SemiBold" Margin="0,8,0,0"/><TextBlock Text="Choisis une copie autorisée, identifie son dossier, sélectionne un moteur compatible puis configure ses options. Les étapes sont vérifiées sur ton PC." Margin="0,10,0,0" Foreground="#BCCDDD"/></StackPanel></Border><UniformGrid Columns="3" Margin="0,14,0,0"><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="01  /  JEU" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Copie autorisée et dossier" Margin="0,6,0,0"/></StackPanel></Border><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="02  /  MOTEUR" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Installation et dépendances" Margin="0,6,0,0"/></StackPanel></Border><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="03  /  JOUER" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Profils et vérifications" Margin="0,6,0,0"/></StackPanel></Border></UniformGrid></StackPanel>
<StackPanel x:Name="P1" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock Text="Centre de téléchargement" FontSize="24" FontWeight="Bold"/><TextBlock Text="Pour un fichier torrent distribué avec autorisation, ouvre le centre de téléchargement, sélectionne ton fichier local et le dossier de destination. Aucun jeu ni torrent non autorisé n’est fourni." Margin="0,8,0,14" Foreground="#D4C0E2" TextWrapping="Wrap"/><WrapPanel><Button x:Name="LocalTorrent" Content="Ouvrir le Download Center" Background="#9A3973"/><Button x:Name="Qbit" Content="Installer qBittorrent"/></WrapPanel><TextBlock x:Name="TorrentState" Text="Le téléchargement et le choix des fichiers internes sont gérés par qBittorrent." Foreground="#D4C0E2" TextWrapping="Wrap" Margin="0,5,0,0"/></StackPanel></Border><TextBlock Text="Si ton jeu est déjà installé, continue directement." Margin="0,15,0,0" Foreground="#FFC0DA"/></StackPanel>
<StackPanel x:Name="P2" Visibility="Collapsed"><TextBlock Text="Choisis le moteur que tu souhaites configurer." Foreground="#A9BCCD" Margin="0,0,0,8"/><UniformGrid Columns="2"><Button x:Name="Evodka" Tag="vodka" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="VODKA" FontSize="20" FontWeight="Bold"/><TextBlock Text="NVIDIA / DX12" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Elarp" Tag="larp" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="LarpCity" FontSize="20" FontWeight="Bold"/><TextBlock Text="NVIDIA / profils natifs" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Eminixs" Tag="minixs" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="MiniXS" FontSize="20" FontWeight="Bold"/><TextBlock Text="Presets graphiques" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Eamd" Tag="amd" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="LARP AMD" FontSize="20" FontWeight="Bold"/><TextBlock Text="Panneau graphique natif" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Ebogdy" Tag="bogdy" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="Bogdy" FontSize="20" FontWeight="Bold"/><TextBlock Text="Radeon / lancement non validé" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button></UniformGrid><TextBlock x:Name="EngineNote" Foreground="#FFC0DA" Margin="0,10,0,0"/></StackPanel>
<StackPanel x:Name="P3" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="14" Padding="18"><StackPanel><TextBlock Text="Dossier du jeu / exécutable local" FontSize="20" FontWeight="SemiBold"/><TextBox x:Name="Path" IsReadOnly="True" Margin="0,10,0,10"/><WrapPanel><Button x:Name="Detect" Content="Détecter automatiquement"/><Button x:Name="Browse" Content="Choisir le fichier du jeu" Background="#9A3973"/><Button x:Name="Folder" Content="Choisir un dossier"/></WrapPanel><TextBlock x:Name="GameState" Foreground="#FFC0DA" Margin="0,7,0,0"/></StackPanel></Border><TextBlock Text="La détection vérifie uniquement les chemins déjà connus. Elle ne lance aucun exécutable et ne parcourt pas tous tes disques." Foreground="#A5B6C7" Margin="0,12,0,0"/></StackPanel>
<StackPanel x:Name="P4" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock x:Name="InstallTitle" FontSize="22" FontWeight="Bold"/><TextBlock x:Name="InstallState" Margin="0,10,0,12"/><ProgressBar x:Name="Progress" Height="8" Maximum="100" Foreground="#FF9AC6" Background="#37495A" Visibility="Collapsed"/><TextBlock x:Name="InstallLog" Foreground="#B4C7D7" Margin="0,8,0,10" TextWrapping="Wrap"/><Button x:Name="Install" Content="Installer / compléter le moteur" Background="#9A3973" HorizontalAlignment="Left"/></StackPanel></Border></StackPanel>
<StackPanel x:Name="P5" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock Text="Profil graphique de départ" FontSize="22" FontWeight="Bold"/><ListBox x:Name="Presets" DisplayMemberPath="name" Background="#1A2532" Foreground="#EDF2F9" BorderBrush="#40566A" Margin="0,12,0,8" MaxHeight="220"/><TextBlock x:Name="PresetHint" Foreground="#BCCDDD"/><Button x:Name="Apply" Content="Enregistrer ce profil" Background="#9A3973" HorizontalAlignment="Left" Margin="0,12,0,0"/><TextBlock x:Name="PresetState" Foreground="#FFC0DA" Margin="0,8,0,0"/></StackPanel></Border></StackPanel>
<StackPanel x:Name="P6" Visibility="Collapsed"><Border Background="#432A4A" CornerRadius="16" Padding="24"><StackPanel><TextBlock x:Name="FinalTitle" Text="Vérification finale" FontSize="26" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock x:Name="FinalState" Margin="0,10,0,14"/><WrapPanel><Button x:Name="Play" Content="Lancer le jeu" Background="#9A3973"/><Button x:Name="Optimize" Content="Ouvrir les optimisations"/><Button x:Name="Community" Content="Community"/></WrapPanel></StackPanel></Border></StackPanel>
</Grid></ScrollViewer><Border Grid.Row="2" BorderBrush="#4E355C" BorderThickness="0,1,0,0" Padding="0,12,0,0"><DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="Back" Content="← Retour"/><Button x:Name="Next" Content="Continuer →" Background="#9A3973" MinWidth="142" Margin="0,0,0,6"/></StackPanel><StackPanel><TextBlock x:Name="StepCount" Foreground="#FFC0DA" FontWeight="SemiBold"/><ProgressBar x:Name="GuideProgress" Height="4" Minimum="0" Maximum="7" Foreground="#FF9AC6" Background="#3D2949" Width="140" HorizontalAlignment="Left" Margin="0,5,0,5"/><TextBlock x:Name="Hint" Foreground="#9FA9BC" FontSize="11" TextWrapping="Wrap" MaxWidth="340"/></StackPanel></DockPanel></Border></Grid></Grid></Window>
'@))
 if(!$SelfTest -or !$preview){$d.Owner=if($script:v614PreviewOwner){$script:v614PreviewOwner}else{$win}}
 $c=@{};foreach($n in 'Steps','Mode','Kicker','Title','Subtitle','Close','Back','Next','StepCount','GuideProgress','Hint','P0','P1','P2','P3','P4','P5','P6','Qbit','LocalTorrent','TorrentState','Evodka','Elarp','Eminixs','Eamd','Ebogdy','EngineNote','Path','Detect','Browse','Folder','GameState','InstallTitle','InstallState','Progress','InstallLog','Install','Presets','PresetHint','Apply','PresetState','FinalTitle','FinalState','Play','Optimize','Community'){$c[$n]=$d.FindName($n)}
 $state=@{step=0;engine='';game='';health=$null;fakeReady=$false;lastBusy=$false;action='';presetsFor=''}
 $labels=@('Bienvenue','Obtenir le jeu','Choisir le moteur','Dossier du jeu','Installation','Optimisation','Première session')
 $sub=@('Prépare ta configuration sans perdre tes données.','Sources autorisées uniquement.','Sélectionne le moteur adapté à ton PC.','Vérifie le chemin local avant de poursuivre.','Installation contrôlée par le moteur existant du launcher.','Choisis un point de départ adapté à ta machine.','Vérifie le résultat et ouvre ta première session.')
 $labels=@($labels|ForEach-Object {Get-VIText $_});$sub=@($sub|ForEach-Object {Get-VIText $_})
 if($preview){$c.Mode.Text=(Get-VIText 'APERÇU · simulation sans écriture')}else{$state.game=Get-V614GameCandidate}
 $refresh={
  $busy=!$preview -and ($script:hubBusy -or $script:job)
  $game=if($preview){[bool]$state.game}else{[bool]($state.game -and (Test-Path -LiteralPath $state.game -PathType Leaf))}
  if($state.engine -and !$preview -and !$busy){try{$state.health=Get-EngineReadiness $state.engine $state.game}catch{$state.health=$null}}
  $h=$state.health;$ready=if($preview){$state.fakeReady}else{[bool]($h -and $h.ready)}
  $c.Kicker.Text='VI STUDIO  /  SETUP'
  $c.Title.Text=$labels[$state.step];$c.Subtitle.Text=$sub[$state.step];$c.StepCount.Text=((Get-VIText 'ÉTAPE')+' '+($state.step+1)+' / 7');$c.GuideProgress.Value=$state.step+1
  $c.Steps.ItemsSource=@(for($i=0;$i -lt 7;$i++){[pscustomobject]@{label=(('{0:00}' -f ($i+1))+'  '+$labels[$i]);bg=if($i -eq $state.step){'#693363'}else{'#211629'};fg=if($i -le $state.step){'#FFE0C3'}else{'#91A3B8'}}})
  for($i=0;$i -lt 7;$i++){$c['P'+$i].Visibility=if($i -eq $state.step){'Visible'}else{'Collapsed'}}
  foreach($id in 'vodka','larp','minixs','amd','bogdy'){$c['E'+$id].Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($id -eq $state.engine){'#9A3973'}else{'#35243F'}))}
  $c.EngineNote.Text=if($state.engine){'Sélection : '+$state.engine}else{'Sélectionne un moteur pour continuer.'}
  $c.Path.Text=if($state.game){$state.game}else{'Aucun fichier sélectionné'}
  $c.GameState.Text=if($game){"Fichier local détecté · compatibilité vérifiée à l’étape installation."}else{'Choisis un exécutable local autorisé.'}
  $c.InstallTitle.Text=if($state.engine){'Configuration / '+$state.engine}else{'Installation'}
  $c.InstallState.Text=if($busy){'Opération en cours…'}elseif($ready){'Le moteur est signalé prêt par le launcher.'}elseif($preview){'Simulation : clique sur Installer pour poursuivre.'}elseif(!$h){'État du moteur indisponible.'}elseif(!$h.supported){'Compatibilité non validée sur ce PC. Aucun lancement forcé.'}elseif(!$h.installed){'Moteur non installé ou à réactiver.'}elseif(!$h.deps){'Dépendances à compléter dans le moteur. MiniXS peut les installer ici.'}else{'Installation locale à vérifier.'}
  $c.Progress.Visibility=if($busy){'Visible'}else{'Collapsed'};if($busy){$c.Progress.IsIndeterminate=$hubUI.Progress.IsIndeterminate;$c.Progress.Value=$hubUI.Progress.Value;$c.InstallLog.Text=$hubUI.ActivityDetail.Text+[Environment]::NewLine+$hubUI.LastLine.Text}elseif($state.lastBusy){$c.InstallLog.Text=$hubUI.Status.Text+[Environment]::NewLine+$hubUI.LastLine.Text}
  $state.lastBusy=$busy
  $c.Install.IsEnabled=!$busy -and !$ready -and ($preview -or ($h -and $h.supported -and (!$h.installed -or (!$h.deps -and $state.engine -eq 'minixs'))))
  if($state.step -eq 5 -and $state.presetsFor -ne $state.engine){$state.presetsFor=$state.engine;$c.Presets.ItemsSource=@(Get-V608Presets $state.engine);$c.Presets.SelectedIndex=0}
  $c.Apply.IsEnabled=!$busy -and $state.engine -in 'vodka','amd','minixs' -and [bool]$c.Presets.SelectedItem
  $c.FinalTitle.Text=if($ready){'Prêt pour la première session'}else{'Configuration à vérifier'}
  $c.FinalState.Text=if($preview){"Aperçu simulé : aucun jeu ni moteur réel n’a été modifié."}elseif($ready){'Le contrôle local signale le moteur prêt. Le résultat en jeu reste à confirmer.'}else{'Retourne à Installation pour compléter les éléments manquants.'}
  $c.Play.IsEnabled=$ready -and !$busy -and !$preview -and $state.engine -ne 'bogdy';$c.Optimize.IsEnabled=!$preview -and !$busy;$c.Community.IsEnabled=!$preview -and !$busy
  $c.Next.Content=if($state.step -eq 6){'Terminer'}else{'Continuer →'};$c.Next.IsEnabled=Get-V614GuideCanAdvance $state.step $state.engine $game $ready $busy
  $c.Back.IsEnabled=$state.step -gt 0 -and !$busy;$c.Close.IsEnabled=!$busy
  $c.Hint.Text=if($busy){"L’installation doit se terminer avant de fermer."}elseif($state.step -eq 4 -and !$ready){'Complète les vérifications avant de continuer.'}else{'Tu peux revenir aux étapes précédentes.'}
  foreach($n in 'Mode','EngineNote','GameState','InstallTitle','InstallState','FinalTitle','FinalState','Hint'){$c[$n].Text=Get-VIText ([string]$c[$n].Text)}
  $c.Next.Content=Get-VIText ([string]$c.Next.Content)
 }
 $c.Close.Add_Click({$d.Close()})
 $d.Add_Closing({param($sender,$eventArgs)if(!$preview -and ($script:hubBusy -or $script:job)){$eventArgs.Cancel=$true}})
 $c.Back.Add_Click({if($state.step -gt 0){$state.step--;& $refresh;Animate-Workspace $c['P'+$state.step]}})
 $c.Next.Add_Click({try{
  if(!$c.Next.IsEnabled){return}
  if($state.step -eq 3 -and !$preview){
   if(!$state.game -or !(Test-Path -LiteralPath $state.game -PathType Leaf)){throw 'Fichier local introuvable.'}
   Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs;$hubUI.GamePath.Text=$state.game;$ui.GamePath.Text=Split-Path -Parent $state.game;Store-Preferences;Save-Prefs
  }
  if($state.step -eq 6){$d.Close()}else{$state.step++;& $refresh;Animate-Workspace $c['P'+$state.step]}
 }catch{$c.Hint.Text=$_.Exception.Message}})
 $c.Qbit.Add_Click({if(!$preview){Start-Process 'https://www.qbittorrent.org/download'}})
 $c.LocalTorrent.Add_Click({if($preview){return};try{Open-VIDownloadCenter -Owner $d}catch{$c.TorrentState.Text=$_.Exception.Message}}) foreach($id in 'vodka','larp','minixs','amd','bogdy'){$c['E'+$id].Add_Click({param($sender,$eventArgs)$state.engine=[string]$sender.Tag;$state.fakeReady=$false;& $refresh})}
 $c.Detect.Add_Click({if($preview){$state.game='Exemple / jeu local (simulation)'}else{$state.game=Get-V614GameCandidate};& $refresh})
 $c.Browse.Add_Click({if($preview){$state.game='Exemple / jeu local (simulation)'}else{$f=New-Object Microsoft.Win32.OpenFileDialog;$f.Filter='Exécutable Windows (*.exe)|*.exe';$f.CheckFileExists=$true;if($f.ShowDialog($d)){$state.game=$f.FileName}};& $refresh})
 $c.Folder.Add_Click({try{
  if($preview){$state.game='Exemple / jeu local (simulation)'}else{
   Add-Type -AssemblyName System.Windows.Forms
   $folder=New-Object Windows.Forms.FolderBrowserDialog;$folder.Description='Sélectionner le dossier de ton jeu autorisé';$folder.ShowNewFolderButton=$false
   try{if($folder.ShowDialog() -eq [Windows.Forms.DialogResult]::OK){
    $path=Join-Path $folder.SelectedPath 'game_scarlett_master.exe'
    if(Test-Path -LiteralPath $path -PathType Leaf){$state.game=$path}else{$c.Hint.Text=(Get-VIText 'Aucun fichier attendu ici. Choisis directement le fichier du jeu.');return}
   }}finally{$folder.Dispose()}
  };& $refresh
 }catch{$c.Hint.Text=$_.Exception.Message}})
 $c.Install.Add_Click({try{
  if($preview){$state.fakeReady=$true;& $refresh;return}
  if($script:hubBusy -or $script:job -or !$state.game -or !$state.engine){return}
  if(!(Confirm ('Configurer '+$state.engine+' avec ce fichier local ?'))){return}
  Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs;$hubUI.GamePath.Text=$state.game;$ui.GamePath.Text=Split-Path -Parent $state.game;Store-Preferences;Save-Prefs
  $h=Get-EngineReadiness $state.engine $state.game
  if(!$h.supported){throw 'Moteur non compatible.'}
  if(!$h.installed){
   if($h.recovery.Count -eq 1){Start-Task 'recover' 'Réactivation locale' $false ([string]$h.recovery[0])}
   elseif($h.recovery.Count -gt 1){throw 'Plusieurs versions locales : choisis la version dans la bibliothèque.'}
   elseif($state.engine -eq 'larp'){Start-Task 'install-larp' 'Installation LarpCity'}
   else{Start-Task 'install' ('Installation '+$state.engine)}
  }elseif(!$h.deps -and $state.engine -eq 'minixs'){$hubUI.Deps.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
  else{Update-UI}
  & $refresh
 }catch{$c.InstallLog.Text=$_.Exception.Message}})
 $c.Presets.Add_SelectionChanged({$c.PresetHint.Text=[string]$c.Presets.SelectedItem.hint;$c.Apply.IsEnabled=$state.engine -in 'vodka','amd','minixs' -and [bool]$c.Presets.SelectedItem})
 $c.Apply.Add_Click({try{if(!$preview){if($script:hubId -ne $state.engine){Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs};Invoke-V608Preset $c.Presets.SelectedItem};$c.PresetState.Text=if($preview){'Simulation : profil enregistré'}else{'Profil enregistré pour le prochain lancement.'}}catch{$c.PresetState.Text=$_.Exception.Message}})
 $c.Play.Add_Click({$state.action='play';$d.Close()})
 $c.Optimize.Add_Click({$state.action='optimize';$d.Close()})
 $c.Community.Add_Click({$state.action='community';$d.Close()})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(1)
 $timer.Add_Tick({if($state.step -eq 4 -and ($script:hubBusy -or $state.lastBusy)){& $refresh}})
 & $refresh
 if($preview -and $SelfTest -and $script:v614GuideTest){try{& $script:v614GuideTest $c $state}finally{$d.Close()};return}
 $timer.Start();$script:v614GuideOpen=$true
 try{[void]$d.ShowDialog()}finally{$timer.Stop();$script:v614GuideOpen=$false}
 if(!$preview -and $state.action){
  if($state.action -eq 'community'){Show-V609Chat;return}
  Enter-Engine $state.engine
  if($state.action -eq 'optimize'){Invoke-V60Nav 'Optimize'}
  elseif($state.action -eq 'play' -and (Get-EngineReadiness $state.engine $state.game).ready){$hubUI.Play.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 }
}

function Show-V613NewPlayerPreview {
 # Clone the same visual tree from disk. No real launcher event handlers or writes.
 $view=[Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $hubRoot 'hub-embedded.xaml'),[Text.Encoding]::UTF8))
 Set-V613Home $view $false 0 0 $true
 $view.FindName('LibraryPanel').Visibility='Visible';$view.FindName('WorkspacePanel').Visibility='Collapsed'
 foreach($n in 'V60Hero','V611VodkaArt','V611LarpArt','V611MiniArt','V611AmdArt','V611BogdyArt'){if($hubView.FindName($n).Source){$view.FindName($n).Source=$hubView.FindName($n).Source}}
 $d=New-Object Windows.Window;$d.Owner=$win;$d.Title='VIStudio / Aperçu nouveau joueur';$d.Width=1100;$d.Height=820;$d.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#111925');$d.WindowStartupLocation='CenterOwner'
 $root=New-Object Windows.Controls.DockPanel
 $banner=New-Object Windows.Controls.TextBlock;$banner.Text='APERÇU EN LECTURE SEULE · aucun fichier, moteur ou réglage modifié';$banner.Foreground=[Windows.Media.Brushes]::White;$banner.Margin=[Windows.Thickness]::new(15);[Windows.Controls.DockPanel]::SetDock($banner,'Top');[void]$root.Children.Add($banner)
 [void]$root.Children.Add($view);$d.Content=$root
 foreach($n in 'V613StartGuide','V613GuideHome'){$view.FindName($n).Add_Click({Show-V613InstallGuide $true})}
 foreach($n in 'VISupportHome','VISupportHero','V614CommunityHero','V609Chat','V6010Bubble','V609Share','V609Import','V609Discover','OpenStorage','Check','UpdateAll','V58Updates','V608Export','V608Import','V608Game','V608Publisher','V608LarpGraphics','V608BogdyInfo','VodkaCard','LarpCard','MiniCard','AmdCard','BogdyCard'){$ctrl=$view.FindName($n);if($ctrl){$ctrl.ToolTip='Aperçu : action réelle désactivée';$ctrl.IsEnabled=$false}}
 $script:v614PreviewOwner=$d;try{[void]$d.ShowDialog()}finally{$script:v614PreviewOwner=$null}
}

function Initialize-V609Community {
 foreach($n in 'V609Share','V609ShareGraphics'){($hubView.FindName($n)).Add_Click({try{Show-V609Share}catch{Show-Error $_.Exception.Message}})}
 foreach($n in 'V609Import','V609ImportGraphics'){($hubView.FindName($n)).Add_Click({try{Show-V609Import}catch{Show-Error $_.Exception.Message}})}
 ($hubView.FindName('V609Chat')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V614CommunityHero')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 foreach($n in 'V613StartGuide','V613GuideHome'){($hubView.FindName($n)).Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}})}
 if($ui.NativeNavigation.Parent -is [Windows.Controls.Panel]){
  $guide=New-Object Windows.Controls.Button;$guide.Content="Guide d’installation";$guide.HorizontalContentAlignment='Left';$guide.Padding=[Windows.Thickness]::new(11,10,11,10);$guide.Margin=[Windows.Thickness]::new(0,5,0,4)
  $guide.Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Parent.Children.Add($guide)
 }
 ($hubView.FindName('V612Explore')).Add_Click({($hubView.FindName('V608Favorites')).BringIntoView()})
 ($hubView.FindName('V611Admin')).Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V6010Bubble')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 if($ui.NativeNavigation -is [Windows.Controls.Panel]){
  $communityButton=New-Object Windows.Controls.Button;$communityButton.Content='Community';$communityButton.Margin=[Windows.Thickness]::new(0,5,0,0);$communityButton.Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Children.Add($communityButton)
  $script:v611NativeAdmin=New-Object Windows.Controls.Button;$script:v611NativeAdmin.Content='Mon espace admin';$script:v611NativeAdmin.Margin=[Windows.Thickness]::new(0,5,0,0);$script:v611NativeAdmin.Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Children.Add($script:v611NativeAdmin)
 }
 Sync-V611AdminButton
 # Native Larp pages also get a floating button, outside the embedded hub.
 if($win.Content -is [Windows.Controls.Grid]){
  $script:v6010NativeBubble=New-Object Windows.Controls.Button;$b=$script:v6010NativeBubble;$b.FontSize=22;$b.Content=[Windows.Markup.XamlReader]::Parse('<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="48" Height="48"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" FontSize="22" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/><Border x:Name="Badge" Visibility="Collapsed" Background="#E84E65" CornerRadius="10" HorizontalAlignment="Right" VerticalAlignment="Top" Padding="4,2"><TextBlock x:Name="Count" FontSize="10" FontWeight="Bold" Foreground="White"/></Border></Grid>');$script:v615NativeBadge=$b.Content.FindName('Badge');$script:v615NativeBadgeText=$b.Content.FindName('Count');$b.Width=54;$b.Height=54;$b.HorizontalAlignment='Right';$b.VerticalAlignment='Bottom';$b.Margin=[Windows.Thickness]::new(0,0,20,60);$b.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#9A3973');$b.Style=$hubView.FindResource('V611BubbleStyle');$b.Foreground=[Windows.Media.Brushes]::White;$b.ToolTip='VIStudio Community';$b.Visibility='Collapsed';[Windows.Controls.Grid]::SetColumn($b,1);[Windows.Controls.Grid]::SetRowSpan($b,[Math]::Max(1,$win.Content.RowDefinitions.Count));[Windows.Controls.Panel]::SetZIndex($b,50);[void]$win.Content.Children.Add($b)
  $b.Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
  $toggle={if($script:v6010NativeBubble){$script:v6010NativeBubble.Visibility=if($ui.NativeNavigation.IsVisible -and !$hubView.IsVisible -and $ui.WizardBar.Visibility -ne 'Visible'){'Visible'}else{'Collapsed'}}}
  $hubView.Add_IsVisibleChanged($toggle);$ui.NativeNavigation.Add_IsVisibleChanged($toggle);$ui.WizardBar.Add_IsVisibleChanged($toggle);& $toggle
 }
 $win.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::A -and [Windows.Input.Keyboard]::Modifiers -eq ([Windows.Input.ModifierKeys]::Control -bor [Windows.Input.ModifierKeys]::Shift)){$eventArgs.Handled=$true;try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}}})
 ($hubView.FindName('V609Discover')).Add_Click({try{Show-V43Extensions}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V609InstallApp')).Add_Click({if(!$script:hubBusy -and !$script:job){Open-V58Updates}})
 ($hubView.FindName('V609UpdateEngines')).Add_Click({$hubUI.UpdateAll.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))})
 ($hubView.FindName('V609Dismiss')).Add_Click({$script:v609Dismissed=$script:v609UpdateKey;($hubView.FindName('V609Alert')).Visibility='Collapsed'})

 # Separate artwork layer, with readable gradient overlay even on first launch.
 foreach($pair in @(@('V611VodkaArt',2),@('V611LarpArt',0),@('V611MiniArt',1),@('V611AmdArt',2),@('V611BogdyArt',1))){
  if($script:v60Images.Count){try{$img=[Windows.Media.Imaging.BitmapImage]::new();$img.BeginInit();$img.CacheOption='OnLoad';$img.DecodePixelWidth=900;$img.UriSource=[Uri]::new($script:v60Images[$pair[1]%$script:v60Images.Count],[UriKind]::Absolute);$img.EndInit();$img.Freeze();($hubView.FindName($pair[0])).Source=$img}catch{}}
 }
 if(!$SelfTest){$script:v609Scan=New-Object Windows.Threading.DispatcherTimer;$script:v609Scan.Interval=[TimeSpan]::FromMinutes(15);$script:v609Scan.Add_Tick({try{Start-HubScan}catch{}});$script:v609Scan.Start();$win.Add_Closed({$script:v609Scan.Stop()})}
}
Initialize-V609Community
Initialize-V612Chrome
Start-V615Badge

Load-EnginePrefs;Resolve-HubGame;Update-UI;Select-Tab 'Play'
){
   $rows += [pscustomobject]@{Section=$section;Key=$Matches[2];Value=$Matches[3];Original=$Matches[3];Prefix=$Matches[1];Index=$i}
  }
 }
 [pscustomobject]@{parts=$parts;rows=$rows;encoding=$encoding;hash=(Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash}
}
function Save-VINativeIni([string]$Path,$Document){
 if((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -cne $Document.hash){throw 'Le fichier a changé depuis sa lecture. Recharge les réglages.'}
 $parts=@($Document.parts);$changed=$false
 foreach($row in $Document.rows){
  $v=[string]$row.Value;if($v -ceq [string]$row.Original){continue}
  if($v.Length -gt 2048 -or $v -match '[\x00-\x1f]'){throw ('Valeur invalide : '+$row.Key)}
  $parts[$row.Index]=$row.Prefix+$v;$changed=$true
 }
 if(!$changed){return ''}
 $tmp=$Path+'.vi-'+[guid]::NewGuid().ToString('N')+'.tmp';$backup=$Path+'.vi-backup-'+[guid]::NewGuid().ToString('N')
 try{[IO.File]::WriteAllText($tmp,($parts -join ''),$Document.encoding);[IO.File]::Replace($tmp,$Path,$backup);return $backup}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
}
function Show-VINativeConfig([string]$Id,[switch]$TestOnly){
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="Réglages natifs avancés" Width="810" Height="680" MinWidth="520" MinHeight="460" WindowStartupLocation="CenterOwner" Background="#21182E" Foreground="#F6F2FA" FontFamily="Segoe UI"><Grid Margin="20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><StackPanel><TextBlock x:Name="Heading" FontSize="25" FontWeight="Bold"/><TextBlock Text="Clés présentes dans la configuration locale. Ferme le moteur avant modification. Les options de lancement peuvent avoir priorité." TextWrapping="Wrap" Margin="0,6,0,10"/><ComboBox x:Name="File" DisplayMemberPath="label" MinHeight="34" Margin="0,0,0,8"/></StackPanel><DataGrid x:Name="Values" Grid.Row="1" AutoGenerateColumns="False" CanUserAddRows="False" CanUserDeleteRows="False" HeadersVisibility="Column" Background="#F8F5FC" Foreground="#21182E" RowBackground="#FFFFFF" AlternatingRowBackground="#E8E2EF"><DataGrid.Columns><DataGridTextColumn Header="Section" Binding="{Binding Section}" IsReadOnly="True" Width="1*"/><DataGridTextColumn Header="Réglage natif" Binding="{Binding Key}" IsReadOnly="True" Width="2*"/><DataGridTextColumn Header="Valeur" Binding="{Binding Value, UpdateSourceTrigger=PropertyChanged}" Width="2*"/></DataGrid.Columns></DataGrid><StackPanel Grid.Row="2" Margin="0,10,0,0"><TextBlock x:Name="Status" TextWrapping="Wrap" Foreground="#FFD0AE" Margin="0,0,0,8"/><WrapPanel><Button x:Name="Save" Content="Sauvegarder et appliquer" IsEnabled="False" Padding="12,8" Margin="0,0,6,0"/><Button x:Name="Reload" Content="Recharger" Padding="12,8" Margin="0,0,6,0"/><Button x:Name="Close" Content="Fermer" Padding="12,8"/></WrapPanel></StackPanel></Grid></Window>
'@))
 if($TestOnly){return $d}
 if($script:hubBusy -or $script:job){return};Assert-Idle
 $health=Get-EngineReadiness $Id $hubUI.GamePath.Text;$d.Owner=$win
 $d.FindName('Heading').Text=$Catalog[$Id].label+' · paramètres natifs'
 $select=$d.FindName('File');$grid=$d.FindName('Values');$status=$d.FindName('Status');$save=$d.FindName('Save');$state=@{document=$null}
 $select.ItemsSource=@(Get-VINativeConfigPaths $health.runtime)
 $load={
  $state.document=$null;$grid.ItemsSource=$null;$save.IsEnabled=$false
  if(!$select.SelectedItem){$status.Text='Aucun fichier natif reconnu. Initialise le moteur ou utilise son launcher officiel.';return}
  try{$state.document=Read-VINativeIni $select.SelectedItem.path;$grid.ItemsSource=@($state.document.rows);$save.IsEnabled=$state.document.rows.Count -gt 0;$status.Text='Modifie uniquement les valeurs documentées pour cette version. Une sauvegarde sera créée.'}catch{$status.Text=$_.Exception.Message}
 }
 $select.Add_SelectionChanged({& $load});$d.FindName('Reload').Add_Click({& $load})
 $save.Add_Click({try{
  Assert-Idle;if(!$state.document -or !$select.SelectedItem){return}
  [void]$grid.CommitEdit([Windows.Controls.DataGridEditingUnit]::Cell,$true);[void]$grid.CommitEdit([Windows.Controls.DataGridEditingUnit]::Row,$true)
  $valid=@(Get-VINativeConfigPaths $health.runtime|Where-Object {$_.path -ceq $select.SelectedItem.path});if($valid.Count -ne 1){throw 'Configuration locale non reconnue.'}
  if(!(Confirm 'Enregistrer ces valeurs natives ? Le fichier original sera sauvegardé.')){return}
  $backup=Save-VINativeIni $valid[0].path $state.document;& $load
  $status.Text=if($backup){'Enregistré. Original : '+[IO.Path]::GetFileName($backup)}else{'Aucun changement.'}
 }catch{$status.Text=$_.Exception.Message}})
 $d.FindName('Close').Add_Click({$d.Close()})
 if($select.Items.Count){$select.SelectedIndex=0}else{& $load};[void]$d.ShowDialog()
}
function Update-V612Optimization {
 $heading=$hubView.FindName('V612GraphicsTitle');$info=$hubView.FindName('V612OptimizeInfo');$hint=$hubView.FindName('V612OptimizeText')
 if(!$heading -or !$info -or !$hint){return}
 $active=$script:hubTab -eq 'Graphics' -and $script:v612Optimizing
 $heading.Text=if($active){'Optimisation / '+$Catalog[$script:hubId].label}else{'Graphismes'};$nativeHelp=$hubView.FindName('VINativeHelp');$nativeHelp.Text=switch($script:hubId){'vodka'{'VODKA : Settings > Graphics, PC Setup et F10 en jeu ; F9 pour les mesures. Le lanceur officiel gère les réglages natifs de sa version.'};'minixs'{'MiniXS : presets GPU/VRAM, budget streaming, composants et Lab Runs dans MiniXS Launcher.'};'amd'{'LARP AMD : ouvre le panneau natif AMD installé ; ne pas appliquer de profil NVIDIA.'};'bogdy'{'VIctory Bogdy : consulter la documentation de la version et les réglages Radeon ; aucun preset non vérifié.'};default{'LarpCity : les profils et diagnostics natifs sont disponibles dans son espace NVIDIA dès installation.'}};$hubView.FindName('VINativeLauncher').Content=if($script:hubId -eq 'vodka'){'Ouvrir le launcher natif Vodka'}elseif($script:hubId -eq 'amd'){'Ouvrir le panneau AMD natif'}else{'Ouvrir le projet / launcher officiel'}
 $info.Visibility=if($active){'Visible'}else{'Collapsed'};$hubView.FindName('TabOptimize').Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($active){'#62456D'}else{'#252D40'}));if($active){$hubUI.TabGraphics.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#252D40');$hubView.FindName('VITabTitle').Text=Get-VIText 'Optimisations'}
 $hint.Text=switch($script:hubId){'vodka'{'Series S ou X, puis F10 en jeu. NVIDIA : profil valide requis.'};'minixs'{'Presets et Auto Intelligence selon compatibilite.'};'amd'{'Series S ou X et panneau natif AMD. Aucun profil NVIDIA.'};'bogdy'{'Radeon uniquement. Aucun preset automatique valide.'};default{'Reglages natifs du moteur.'}}
}
function Show-Library {if($script:hubBusy){return};Save-EnginePrefs;$script:hubWorkspace=$false;Update-UI;Update-VIExtraEngines;$quick=$win.FindName('VIQuickSidebar');if($quick){$quick.Visibility='Visible'};$ui.WorkspaceCaption.Text=Get-VIText 'BIBLIOTHÈQUE';$ui.PageTitle.Text=Get-VIText 'Bibliothèque';$ui.PageSubtitle.Text=Get-VIText 'Choisis ton moteur';Animate-Workspace $hubUI.LibraryPanel}
function Enter-Engine([string]$Id){if($script:hubBusy -or $script:job){return};Save-EnginePrefs;$script:v612Optimizing=$false;$script:hubId=$Id;Load-EnginePrefs;Save-Prefs;if($Id -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)){$script:hubWorkspace=$false;Select-Page 'Home';return};$script:hubWorkspace=$true;Update-UI;Select-Tab 'Play';Animate-Workspace $hubUI.WorkspacePanel}
function Start-Task([string]$Action,[string]$Label,[bool]$Preview=$false,[string]$Version='',[bool]$ModValue=$false){
 if($script:hubBusy -or $script:job){return};if($script:hubScanProcess -and !$script:hubScanProcess.HasExited){$script:hubScanProcess.Kill();$script:hubScanProcess.Dispose();$script:hubScanProcess=$null;$script:hubScanTimer.Stop();$hubUI.ScanState.Text=(Get-VIText 'Recherche remplacée par une opération manuelle')};Save-Prefs;$dir=Join-Path $Hub 'operations';Ensure-Dir $dir;$stamp=(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,6);$script:hubRequest=Join-Path $dir ($stamp+'.json');$script:hubLog=Join-Path $dir ($stamp+'.log');$script:hubErrlog=Join-Path $dir ($stamp+'.err.log');Write-Json $script:hubRequest ([ordered]@{action=$Action;id=$script:hubId;preview=$Preview;version=$Version;game=$hubUI.GamePath.Text;profile=[string]$hubUI.Profile.SelectedItem.Content;console=[string]$hubUI.ConsoleMode.SelectedItem.Content;scene=$hubUI.Scene.Text;mod=if($Action -eq 'toggle-mod'){$ModValue}else{[bool]$hubUI.UseMod.IsChecked};auto=$false});$ps=Join-Path $PSHOME 'powershell.exe';$workerFile=if($Action -in 'home-place','home-spa','home-loader'){New-V605Worker}else{Join-Path $hubRoot 'worker.ps1'};$arg='-NoLogo -NoProfile -ExecutionPolicy Bypass -File "'+$workerFile+'" -Request "'+$script:hubRequest+'"';$script:hubWorker=Start-Process -FilePath $ps -ArgumentList $arg -WorkingDirectory $hubRoot -WindowStyle Hidden -RedirectStandardOutput $script:hubLog -RedirectStandardError $script:hubErrlog -PassThru;$script:hubActivity=$Label;$script:hubAction=$Action;if($Action -eq 'play-vodka'){try{$runtime=Engine-Runtime 'vodka' (Engine-State 'vodka');$gp='-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "'+(Join-Path $hubRoot 'v41-guide-overlay.ps1')+'" -Engine vodka -Runtime "'+$runtime+'" -WorkerPid '+$script:hubWorker.Id+' -SessionStart "'+[datetimeoffset]::Now.ToString('o')+'" -Metrics';if(!$hubUI.UseMod.IsChecked){$gp+=' -SuppressMod'};$null=Start-V60Hidden (Join-Path $PSHOME 'powershell.exe') $gp}catch{Write-Startup ('Vodka guide : '+$_.Exception.Message)}};$script:hubStarted=Get-Date;$script:hubBusy=$true;$script:hubLastOutcome='';$hubUI.LogText.Text='';$hubUI.V43ActivitySteps.Text='';$hubUI.V43ActivitySteps.Visibility='Collapsed';$hubUI.Status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#C6B3F5');$hubUI.ActivityDetail.Text='Préparation…';try{$null=$script:hubWorker.Handle}catch{};$hubUI.CancelCheck.Visibility=if($Action -eq 'check' -and !$hubUI.AutoUpdate.IsChecked){'Visible'}else{'Collapsed'};$hubUI.Progress.Visibility='Visible';$hubUI.Progress.IsIndeterminate=$true;$hubUI.Status.Text=$Label;$hubUI.LastLine.Text='Operation en cours...';Update-UI
}
function Find-LastHubLog {
 if($script:hubLog -and (Test-Path -LiteralPath $script:hubLog)){return}
 $dir=Join-Path $Hub 'operations';if(Test-Path -LiteralPath $dir){$last=Get-ChildItem -LiteralPath $dir -File -Filter '*.log'|Where-Object {$_.Name -notmatch '^(scan-)|\.err\.log$'}|Sort-Object LastWriteTime -Descending|Select-Object -First 1;if($last){$script:hubLog=$last.FullName}}
}
function Read-HubLog {
 Find-LastHubLog
 if(!$script:hubLog -or !(Test-Path -LiteralPath $script:hubLog)){return}
 $raw=@(Get-Content -LiteralPath $script:hubLog -Tail 160 -ErrorAction SilentlyContinue)
 $lines=@($raw|Where-Object {$_ -and $_ -notmatch '^(PROGRESS|STUDIO_PROGRESS|RESULT|STUDIO_WORKER_RESULT)='})
 if($lines.Count){$hubUI.LastLine.Text=[string]$lines[-1];$newText=$lines -join "`r`n";if($hubUI.LogPanel.Visibility -eq 'Visible' -and $hubUI.LogText.Text -ne $newText){$hubUI.LogText.Text=$newText;$hubUI.LogText.ScrollToEnd()}}
 $stageText=$raw -join "`n";$stages=@();if($stageText -match 'SHA-256 et taille verifies|Archive deja telechargee et verifiee'){$stages+='✓ Téléchargement vérifié'};if($stageText -match 'Moteur verifie et installe|Version locale reconnue'){$stages+='✓ Moteur installé'};if($stageText -match 'Agility SDK et DLSS presents'){$stages+='✓ Dépendances présentes'};if($stageText -match 'Copie independante de la progression|Progression importee'){$stages+='✓ Progression copiée'};if($stageText -match 'RESULT=0'){$stages+='✓ Opération réussie'};if($stages.Count){$hubUI.V43ActivitySteps.Text=$stages -join '  ·  ';$hubUI.V43ActivitySteps.Visibility='Visible'};$progress=$raw|Where-Object {$_ -match '^(?:STUDIO_)?PROGRESS=(?:\d+|indeterminate)$'}|Select-Object -Last 1
 if($progress -match '^(?:STUDIO_)?PROGRESS=indeterminate$'){$hubUI.Progress.IsIndeterminate=$true}elseif($progress -match '^(?:STUDIO_)?PROGRESS=(\d+)$'){$hubUI.Progress.IsIndeterminate=$false;$hubUI.Progress.Value=[int]$Matches[1]}
 if($script:hubBusy -and $script:hubStarted){$elapsed=(Get-Date)-$script:hubStarted;$hubUI.ActivityDetail.Text=('{0:mm\:ss}' -f $elapsed)+$(if(!$hubUI.Progress.IsIndeterminate){' · Téléchargement '+[int]$hubUI.Progress.Value+' %'}else{' · Traitement en cours'})}
}
function Complete-HubTask {
 $process=$script:hubWorker;if(!$process){return};$code=$null;$result=$null;$message=''
 try{$process.WaitForExit();try{$code=$process.ExitCode}catch{};try{$result=Read-Json ($script:hubRequest+'.result.json')}catch{};if($result -and $null -ne $result.code){if($null -eq $code -or $code -eq 0){$code=[int]$result.code};$message=[string]$result.message};if($null -eq $code -and (Test-Path -LiteralPath $script:hubLog)){$mark=Get-Content -LiteralPath $script:hubLog -Tail 40|Where-Object {$_ -match '^RESULT=[01]$'}|Select-Object -Last 1;if($mark -match '^RESULT=([01])$'){$code=[int]$Matches[1]}}}catch{$message=$_.Exception.Message}finally{$process.Dispose();$script:hubWorker=$null;$script:hubBusy=$false;$hubUI.CancelCheck.Visibility='Collapsed';$hubUI.Progress.IsIndeterminate=$false;$hubUI.Progress.Visibility='Collapsed'}
 $ok=$null -ne $code -and $code -eq 0
 try{Read-HubLog}catch{}
 $script:hubLastOutcome=if($ok){'Terminé'}else{'À vérifier'};$hubUI.Status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($ok){'#91E2B1'}else{'#FF9A9A'}));$hubUI.Status.Text=if($ok){'✓  '+$script:hubActivity+' terminée'}else{'!  '+$script:hubActivity+' : échec ou résultat partiel'};$hubUI.ActivityDetail.Text=if($ok){'Opération terminée · état local actualisé'}else{'Consulte le journal pour le détail'}
 if(!$ok){if(!$message -and (Test-Path -LiteralPath $script:hubLog)){$message=Get-Content -LiteralPath $script:hubLog -Tail 60|Where-Object {$_ -match '^ERREUR :'}|Select-Object -Last 1};$hubUI.LogPanel.Visibility='Visible';$hubUI.LogToggle.Content='Masquer le journal';try{Read-HubLog}catch{};if($message){$hubUI.LastLine.Text=$message}}
 if($ok -and $script:hubId -eq 'minixs' -and $script:hubAction -in 'mod','toggle-mod','rollback-mod','prepare-v43'){try{$ms=Get-EngineModStatus 'minixs';$hubUI.UseMod.IsChecked=[bool]($ms -and $ms.enabled);Save-Prefs}catch{}}
 try{if($ok -and $script:hubAction -in 'home-place','home-spa','home-loader' -and $script:hubId -in 'vodka','minixs'){$hubUI.UseMod.IsChecked=$true;Save-Prefs};if($ok -and $script:hubAction -in 'install','recover','switch'){$script:hubLocalEngine=''};Update-UI;Update-Metrics;if($ok -and $script:hubAction -in 'install','deps','recover','switch','import','prepare-v43' -and $script:hubWorkspace){Select-Tab 'Play';$health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if($health.ready){$hubUI.LastLine.Text='Moteur prêt : clique sur Jouer.'}elseif($health.installed){$hubUI.LastLine.Text='Moteur installé : termine les étapes restantes.'}else{$hubUI.LastLine.Text='Installation terminée, état local à vérifier.'}};$script:hubRefreshError=''}catch{$script:hubRefreshError=$_.Exception.Message;Write-Startup ('Actualisation moteur : '+$script:hubRefreshError);$hubUI.ActivityDetail.Text='Actualisation à réessayer · bouton Actualiser'}
 try{Refresh-Status}catch{}
}
$hubTimer=New-Object System.Windows.Threading.DispatcherTimer;$hubTimer.Interval=[TimeSpan]::FromSeconds(1)
$hubTimer.Add_Tick({
 if($script:hubWorker){try{if($script:hubWorker.HasExited){Complete-HubTask}else{Read-HubLog}}catch{Write-Startup ('Suivi opération : '+$_.Exception.Message);$hubUI.ActivityDetail.Text='Suivi interrompu : '+$_.Exception.Message};return}
 if($script:job -or $script:hubBusy -or $script:page -ne 'Engines' -or $hubUI.LocalVersions.IsDropDownOpen -or $hubUI.Profile.IsDropDownOpen -or $hubUI.ConsoleMode.IsDropDownOpen){return}
 if(((Get-Date)-$script:hubRefreshAt).TotalSeconds -ge 5){$script:hubRefreshAt=Get-Date;try{Update-UI;$script:hubRefreshError=''}catch{if($script:hubRefreshError -ne $_.Exception.Message){$script:hubRefreshError=$_.Exception.Message;Write-Startup ('Actualisation moteur : '+$script:hubRefreshError)};$hubUI.ActivityDetail.Text='Actualisation à réessayer'}}
});if(!$SelfTest){$hubTimer.Start()}
$hubUI.LarpCard.Add_Click({Enter-Engine 'larp'});$hubUI.MiniCard.Add_Click({Enter-Engine 'minixs'});$hubUI.AmdCard.Add_Click({Enter-Engine 'amd'});$hubUI.BogdyCard.Add_Click({Enter-Engine 'bogdy'});$hubUI.VodkaCard.Add_Click({Enter-Engine 'vodka'})
$hubUI.BackLibrary.Add_Click({Show-Library});$hubView.FindName('VINativeLauncher').Add_Click({try{
  if($script:hubBusy -or $script:job){return}
  switch($script:hubId){
    'vodka'{$health=Get-EngineReadiness 'vodka' $hubUI.GamePath.Text;$native=if($health.runtime){Join-Path $health.runtime 'vodka-launcher.exe'}else{$null};if($native -and (Test-Path -LiteralPath $native -PathType Leaf)){Start-Process -FilePath $native -WorkingDirectory $health.runtime}else{Start-Process 'https://github.com/skuza-oss/vodka/releases'}}
    'minixs'{Start-Process 'https://github.com/Androtim/MiniXS-Launcher/releases'}
    'amd'{if((Get-EngineReadiness 'amd' $hubUI.GamePath.Text).installed){Start-Task 'amd-settings' 'Reglages natifs AMD'}else{Start-Process 'https://github.com/iceboerg00/larp-amd'}}
    'bogdy'{Start-Process 'https://github.com/ByBogdy/victory-bogdy'}
    'larp'{if(Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf){Open-Legacy 'Profiles'}else{Start-Process 'https://github.com/larpcity/larp'}}
  }
}catch{Show-Error $_.Exception.Message}});$hubUI.TabPlay.Add_Click({Select-Tab 'Play'});$hubUI.TabGraphics.Add_Click({Invoke-V60Nav 'Graphics'});$hubView.FindName('TabOptimize').Add_Click({Invoke-V60Nav 'Optimize'});$hubUI.TabVersions.Add_Click({Select-Tab 'Versions'});$hubUI.TabSaves.Add_Click({Select-Tab 'Saves'});$hubUI.TabMods.Add_Click({Select-Tab 'Mods'});$hubUI.TabMetrics.Add_Click({Invoke-V60Nav 'Metrics'});$hubUI.QuickGraphics.Add_Click({Select-Tab 'Graphics'});$hubUI.GraphicsDone.Add_Click({Save-Prefs;Update-Workspace;Select-Tab 'Play'})
$hubUI.UseMod.Add_Click({if(!$script:hubLoading){Save-Prefs}});$hubUI.Scene.Add_LostFocus({if(!$script:hubLoading){Save-Prefs}})
$hubUI.Profile.Add_SelectionChanged({if(!$script:hubLoading){Update-Plan;Save-Prefs;Update-Workspace}});$hubUI.ConsoleMode.Add_SelectionChanged({if(!$script:hubLoading){Update-Plan;Save-Prefs;Update-Workspace}})
$hubUI.SetupAction.Add_Click({try{if($script:hubNext -eq 'recover'){$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if($h.recovery.Count -eq 1){Start-Task 'recover' 'Réactivation locale' $false ([string]$h.recovery[0])};return};if($script:hubNext -eq 'choose-version'){Select-Tab 'Versions';return};if($script:hubNext -eq 'open-larp'){Enter-Engine 'larp';return};if($script:hubNext -eq 'install-larp'){if(Confirm 'Télécharger et installer LarpCity NVIDIA 1.3.0 officiel ? Aucun écrasement des données existantes.') {Start-Task 'install-larp' 'Installation LarpCity NVIDIA'};return};$target=switch($script:hubNext){'install'{'Install'};'deps'{'Deps'};'browse'{'Browse'};'import'{'ImportSave'}};if($target){$hubUI[$target].RaiseEvent([System.Windows.RoutedEventArgs]::new([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent))}}catch{Show-Error $_.Exception.Message}})
$hubUI.Browse.Add_Click({try{$d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Executable Windows (*.exe)|*.exe';$d.Title='Sélectionner ton jeu local autorisé';if($d.ShowDialog($win)){$hubUI.GamePath.Text=$d.FileName;$ui.GamePath.Text=(Split-Path -Parent $d.FileName);Store-Preferences;Save-Prefs;Update-UI}}catch{Show-Error $_.Exception.Message}})
$hubUI.CancelCheck.Add_Click({try{if($script:hubWorker -and !$script:hubWorker.HasExited -and $hubUI.CancelCheck.Visibility -eq 'Visible'){$script:hubWorker.Kill();$script:hubWorker.WaitForExit();$script:hubWorker.Dispose();$script:hubWorker=$null;$script:hubBusy=$false;$hubUI.Progress.Visibility='Collapsed';$hubUI.CancelCheck.Visibility='Collapsed';$hubUI.Status.Text=(Get-VIText 'Recherche ignorée');$hubUI.LastLine.Text=(Get-VIText 'Tu peux jouer sans vérifier les versions.');Update-UI}}catch{Show-Error $_.Exception.Message}});$hubUI.UpdateAll.Add_Click({try{if(Confirm 'Mettre a jour les moteurs et Menyoo deja installes ? Versions stables seulement, backups conserves.'){Start-Task 'check-all' 'Mise a jour globale'}}catch{Show-Error $_.Exception.Message}});$hubUI.Check.Add_Click({try{Start-Task 'check' 'Recherche des versions officielles'}catch{Show-Error $_.Exception.Message}})
$hubUI.NativeGraphics.Add_Click({Open-Legacy 'Profiles'});$hubUI.NativeNvidia.Add_Click({Open-Legacy 'Adaptive'});$hubUI.NativeMods.Add_Click({Open-Legacy 'Mods'});$hubUI.NativeVersions.Add_Click({Open-Legacy 'Settings'});$hubUI.OpenLegacy.Add_Click({try{Open-Legacy}catch{Show-Error $_.Exception.Message}});$hubUI.OpenLegacyMetrics.Add_Click({try{Open-Legacy 'Diagnostics'}catch{Show-Error $_.Exception.Message}})
$hubUI.Play.Add_Click({try{switch($script:hubId){'larp'{Open-Legacy 'Home';Start-JobAction 'launch'};'minixs'{if($hubUI.ConsoleMode.SelectedItem.Content -eq 'Series X' -and !(Confirm 'Series X : surveiller la VRAM. Tester en Series S si instable. Continuer ?')){return};Start-Task 'play-mini' 'Session MiniXS'};'amd'{Start-Task 'play-amd' 'Session LARP AMD'};'vodka'{Start-Task 'play-vodka' 'Session VODKA'}}}catch{Show-Error $_.Exception.Message}})
$hubUI.Install.Add_Click({try{if(Confirm ('Installer la dernière version stable de '+$Catalog[$script:hubId].label+' depuis GitHub ?'+$(if($script:hubId -eq 'vodka'){' Chaque version a ses propres sauvegardes et mods. Les anciens restent sur disque ; pas de migration automatique.'}else{''}))){Start-Task 'install' ('Installation '+$script:hubId)}}catch{Show-Error $_.Exception.Message}})
$hubUI.Preview.Add_Click({try{if(Confirm 'Installer une version RC expérimentale dans un dossier distinct ?') {Start-Task 'install' 'Installation RC' $true}}catch{Show-Error $_.Exception.Message}})
$hubUI.Switch.Add_Click({try{if($hubUI.LocalVersions.SelectedItem){$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$h.installed){Start-Task 'recover' 'Réactivation locale' $false ([string]$hubUI.LocalVersions.SelectedItem);return};Start-Task 'switch' 'Changement de version' $false ([string]$hubUI.LocalVersions.SelectedItem)}}catch{Show-Error $_.Exception.Message}})
$hubUI.AmdNative.Add_Click({try{Start-Task 'amd-settings' 'Reglages natifs AMD'}catch{Show-Error $_.Exception.Message}});$hubUI.Deps.Add_Click({try{if($script:hubId -eq 'vodka'){if(Confirm 'Télécharger les composants vérifiés via le script officiel Vodka ?'){Start-Task 'deps' 'Composants Vodka'};return};if(Confirm 'Exécuter les commandes officielles MiniXS get-d3d12 et get-dlss pour télécharger les dépendances ?'){Start-Task 'deps' 'Installation Agility + DLSS'}}catch{Show-Error $_.Exception.Message}})
$hubUI.ImportSave.Add_Click({try{if(Confirm 'Copier la progression LarpCity dans cette version ? Aucun écrasement si elle existe.'){Start-Task 'import' 'Copie de progression'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V43PrepareSetup.Add_Click({try{if(Confirm 'Préparer le moteur, ses composants, la progression et Menyoo ?'){Start-Task 'prepare-v43' 'Préparation automatique'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V43Extensions.Add_Click({try{Show-V43Extensions}catch{Show-Error $_.Exception.Message}})
$hubUI.V43GuidePrefs.Add_Click({try{Show-V43GuideDialog;Update-UI}catch{Show-Error $_.Exception.Message}})
$hubUI.V43Prepare.Add_Click({try{if(Confirm 'Préparer les dépendances, importer la progression si absente et installer Menyoo ? Aucun écrasement des sauvegardes.'){Start-Task 'prepare-v43' 'Préparation automatique'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V41HubKeys.Add_Click({try{if($script:hubBusy -or $script:job){return};Show-V41KeyDialog $script:hubId (Engine-Runtime $script:hubId (Engine-State $script:hubId));Update-UI}catch{Show-Error $_.Exception.Message}})
$hubUI.InstallMod.Add_Click({try{if(Confirm 'Installer ou mettre a jour Menyoo depuis sa release officielle ? Les anciens fichiers seront sauvegardes.'){Start-Task 'mod' 'Installation / mise a jour Menyoo'}}catch{Show-Error $_.Exception.Message}})
$hubUI.RollbackHubMod.Add_Click({try{if(Confirm 'Restaurer la version precedente de Menyoo ?'){Start-Task 'rollback-mod' 'Restauration Menyoo'}}catch{Show-Error $_.Exception.Message}});$hubUI.ModOn.Add_Click({try{Start-Task 'toggle-mod' 'Activation Menyoo' $false '' $true}catch{Show-Error $_.Exception.Message}});$hubUI.ModOff.Add_Click({try{Start-Task 'toggle-mod' 'Desactivation Menyoo' $false '' $false}catch{Show-Error $_.Exception.Message}});$hubUI.AutoUpdate.Add_Click({try{if($hubUI.AutoUpdate.IsChecked -and !(Confirm 'Installer les futures versions stables des moteurs deja installes ? Les anciennes versions seront conservees.')){$hubUI.AutoUpdate.IsChecked=$false};Save-Prefs}catch{Show-Error $_.Exception.Message}});$hubUI.ModPage.Add_Click({Start-Process 'https://github.com/joeplenty/menyoo-dx12/blob/main/docs/INSTALL.md'|Out-Null});$hubUI.OpenStorage.Add_Click({try{Open-Location $Hub}catch{Show-Error $_.Exception.Message}});$hubUI.Folder.Add_Click({try{if($script:hubId -eq 'larp'){Open-Location (Join-Path $Base 'Larp')}else{Open-Location (Engine-Runtime $script:hubId (Engine-State $script:hubId))}}catch{Show-Error $_.Exception.Message}})
$hubUI.RefreshLocal.Add_Click({try{Update-UI;Update-Metrics;$hubUI.ActivityDetail.Text='État des fichiers actualisé'}catch{Show-Error $_.Exception.Message}})
$hubUI.LogToggle.Add_Click({if($hubUI.LogPanel.Visibility -eq 'Visible'){$hubUI.LogPanel.Visibility='Collapsed';$hubUI.LogToggle.Content='Afficher le journal'}else{$hubUI.LogPanel.Visibility='Visible';$hubUI.LogToggle.Content='Masquer le journal';try{Read-HubLog}catch{}}})
$hubUI.CopyLog.Add_Click({try{if($hubUI.LogText.Text){[System.Windows.Clipboard]::SetText($hubUI.LogText.Text);$hubUI.ActivityDetail.Text='Journal copié'}}catch{Show-Error $_.Exception.Message}})
$hubUI.OpenLog.Add_Click({try{if($script:hubLog -and (Test-Path -LiteralPath $script:hubLog)){Start-Process notepad.exe -ArgumentList ('"'+$script:hubLog+'"')|Out-Null}else{Open-Location $Hub}}catch{Show-Error $_.Exception.Message}});$hubUI.RefreshMetrics.Add_Click({Update-Metrics})
function Refresh-EmbeddedHub {Update-UI;Update-VIExtraEngines;if($script:hubWorkspace -and $script:hubTab -eq 'Metrics'){Update-Metrics}}
function Show-EmbeddedHub {Resolve-HubGame;Show-Library;Update-VIExtraEngines}
$script:hubScanProcess=$null
$script:hubScanTimer=New-Object System.Windows.Threading.DispatcherTimer;$script:hubScanTimer.Interval=[TimeSpan]::FromSeconds(2)
$script:hubScanTimer.Add_Tick({try{if($script:hubScanProcess -and $script:hubScanProcess.HasExited){$code=$script:hubScanProcess.ExitCode;$script:hubScanProcess.Dispose();$script:hubScanProcess=$null;$script:hubScanTimer.Stop();$hubUI.ScanState.Text=if($code -eq 0){'Versions officielles vérifiées'}else{'Vérification partielle : réessayer depuis la bibliothèque'};if(!$script:hubBusy -and !$script:job){Refresh-EmbeddedHub}}}catch{$hubUI.ScanState.Text='Vérification interrompue';$script:hubScanTimer.Stop()}})
function Start-HubScan {if($SelfTest -or $script:hubScanProcess -or $script:hubBusy -or $script:job){return};if($hubUI.AutoUpdate.IsChecked){Start-Task 'check-all' 'Mises à jour automatiques';return};if($prefs.autoupdates){Start-Task 'check-native-auto' 'Mise à jour automatique NVIDIA';return};$dir=Join-Path $Hub 'operations';Ensure-Dir $dir;$stamp='scan-'+[guid]::NewGuid().ToString('N');$req=Join-Path $dir ($stamp+'.json');Write-Json $req @{action='check';auto=$false};$arg='-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+(Join-Path $hubRoot 'worker.ps1')+'" -Request "'+$req+'"';$script:hubScanProcess=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -WindowStyle Hidden -RedirectStandardOutput (Join-Path $dir ($stamp+'.log')) -RedirectStandardError (Join-Path $dir ($stamp+'.err.log')) -PassThru;$hubUI.ScanState.Text='Recherche des versions en arrière-plan…';$script:hubScanTimer.Start()}
. (Join-Path $hubRoot 'v52-ui.ps1')
. (Join-Path $hubRoot 'v53\actions.ps1')
. (Join-Path $hubRoot 'v54\actions.ps1')
# V58 software releases are distinct from native engine updates.
$hubUI.V58Updates=$hubView.FindName('V58Updates');$hubUI.V58UpdatesWorkspace=$hubView.FindName('V58UpdatesWorkspace');$hubUI.V58Version=$hubView.FindName('V58Version')
if(!$hubUI.V58Updates -or !$hubUI.V58UpdatesWorkspace -or !$hubUI.V58Version){throw 'V58 update controls absent'}
$hubUI.V58Version.Text='Launcher V'+(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
function Set-V60UpdateStatus([string]$text){
 foreach($n in 'V60UpdateStatus','V60WorkspaceStatus','V60NativeStatus'){if($hubUI[$n]){$hubUI[$n].Text=$text}}
}
function Start-V60Hidden([string]$file,[string]$arguments){
 $psi=New-Object Diagnostics.ProcessStartInfo
 $psi.FileName=$file;$psi.Arguments=$arguments;$psi.WorkingDirectory=$Base;$psi.UseShellExecute=$false;$psi.CreateNoWindow=$true
 return [Diagnostics.Process]::Start($psi)
}
function Start-V606Detached([string]$file,[string]$arguments){
 # Use the Windows breakaway flag when the parent job allows it. No console window.
 try{
  if(!('VI606.ProcessStart' -as [type])){Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace VI606 {
 public static class ProcessStart {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
  private struct STARTUPINFO {
   public int cb; public string lpReserved,lpDesktop,lpTitle; public int dwX,dwY,dwXSize,dwYSize,dwXCountChars,dwYCountChars,dwFillAttribute,dwFlags;
   public short wShowWindow,cbReserved2; public IntPtr lpReserved2,hStdInput,hStdOutput,hStdError;
  }
  [StructLayout(LayoutKind.Sequential)] private struct PROCESS_INFORMATION {public IntPtr hProcess,hThread; public int dwProcessId,dwThreadId;}
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
  private static extern bool CreateProcessW(string app,StringBuilder cmd,IntPtr pa,IntPtr ta,bool inherit,uint flags,IntPtr env,string cwd,ref STARTUPINFO si,out PROCESS_INFORMATION pi);
  [DllImport("kernel32.dll")] private static extern bool CloseHandle(IntPtr h);
  public static int Start(string file,string args,string cwd){
   STARTUPINFO si=new STARTUPINFO();si.cb=Marshal.SizeOf(typeof(STARTUPINFO));
   PROCESS_INFORMATION pi;var cmd=new StringBuilder("\""+file+"\" "+args);
   if(!CreateProcessW(file,cmd,IntPtr.Zero,IntPtr.Zero,false,0x09000000,IntPtr.Zero,cwd,ref si,out pi))return -Marshal.GetLastWin32Error();
   try{return pi.dwProcessId;}finally{CloseHandle(pi.hThread);CloseHandle(pi.hProcess);}
  }
 }
}
'@}
  $id=[VI606.ProcessStart]::Start($file,$arguments,$Base)
  if($id -gt 0){return [Diagnostics.Process]::GetProcessById($id)}
  Write-Startup ('Updater breakaway indisponible : '+$id)
 }catch{Write-Startup ('Updater breakaway : '+$_.Exception.Message)}
 try{
  # No optional startup structure: some Windows providers reject its creation flags.
  $r=Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine=('"'+$file+'" -WindowStyle Hidden '+$arguments);CurrentDirectory=$Base}
  if($r.ReturnValue -eq 0 -and $r.ProcessId){return [Diagnostics.Process]::GetProcessById([int]$r.ProcessId)}
  Write-Startup ('Updater WMI indisponible : '+$r.ReturnValue)
 }catch{Write-Startup ('Updater WMI : '+$_.Exception.Message)}
 # Standard hidden subprocess remains available; persistent logging and restart finally still apply.
 return (Start-V60Hidden $file $arguments)
}
function Open-V58Updates([string]$channel='Preview') {
 if($script:hubBusy -or $script:job){Set-V60UpdateStatus 'Une operation est en cours. Reessaie apres sa fin.';return}
 if($script:viUpdateProcess -and !$script:viUpdateProcess.HasExited){return}
 $file=Join-Path $hubRoot 'v58\Update-Studio.ps1';if(!(Test-Path -LiteralPath $file)){throw 'Gestionnaire de mise a jour absent.'}
 $name='Local\VIStudioUpdate-'+[guid]::NewGuid().ToString('N')
 $script:viStatusPath=Join-Path ([IO.Path]::GetTempPath()) ($name.Substring(6)+'.txt')
 $script:viCloseEvent=[Threading.EventWaitHandle]::new($false,[Threading.EventResetMode]::AutoReset,$name)
 $args='-NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'" -Channel '+$channel+' -CloseEvent "'+$name+'" -StatusPath "'+$script:viStatusPath+'" -LauncherPid '+$PID
 try{$script:viUpdateProcess=Start-V606Detached (Join-Path $PSHOME 'powershell.exe') $args}catch{$script:viCloseEvent.Dispose();$script:viCloseEvent=$null;throw}
 foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){$button.IsEnabled=$false;$button.Content='Mise a jour en cours...'}
 Set-V60UpdateStatus 'Recherche des mises a jour...'
 $script:viClosePending=$false
 $script:viUpdateTimer=New-Object Windows.Threading.DispatcherTimer
 $script:viUpdateTimer.Interval=[TimeSpan]::FromMilliseconds(250)
 $script:viUpdateTimer.Add_Tick({
  try{
   if(Test-Path -LiteralPath $script:viStatusPath){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($script:viStatusPath))}catch{}}
   if($script:viCloseEvent -and $script:viCloseEvent.WaitOne(0)){$script:viClosePending=$true}
   if($script:viClosePending -and !$script:viUpdateProcess.HasExited -and !$script:hubBusy -and !$script:job -and !($script:hubScanProcess -and !$script:hubScanProcess.HasExited)){$script:viClosePending=$false;$win.Close()}
   if($script:viUpdateProcess.HasExited){
    $script:viUpdateTimer.Stop();$script:viCloseEvent.Dispose();$script:viCloseEvent=$null;$exit=$script:viUpdateProcess.ExitCode;$script:viUpdateProcess.Dispose();$script:viUpdateProcess=$null
    if(Test-Path -LiteralPath $script:viStatusPath){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($script:viStatusPath))}catch{};Remove-Item -LiteralPath $script:viStatusPath -Force -ErrorAction SilentlyContinue}elseif($exit -ne 0){Set-V60UpdateStatus 'Verification impossible. Reessaie.'}
    foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){$button.Content=if($script:v607Available){'Installer V'+$script:v607Available}else{'Verifier les mises a jour'};$button.IsEnabled=$true}
   }
  }catch{$script:viUpdateTimer.Stop();Set-V60UpdateStatus $_.Exception.Message}
 })
 $script:viUpdateTimer.Start()
}

function Set-V607Availability([string]$state){
 $script:v607Available=$null
 if($state -match '^AVAILABLE ([0-9]+\.[0-9]+\.[0-9]+)$'){
  $script:v607Available=$Matches[1];$label='Installer V'+$script:v607Available
  Set-V60UpdateStatus ('Mise a jour disponible : V'+$script:v607Available)
 }elseif($state -eq 'CURRENT'){
  $label='Verifier les mises a jour';Set-V60UpdateStatus 'Aucune nouvelle mise a jour disponible.'
 }else{
  $label='Verifier les mises a jour';Set-V60UpdateStatus 'Verification indisponible. Clique pour reessayer.'
 }
 foreach($button in @($hubUI.V58Updates,$hubUI.V58UpdatesWorkspace,$hubUI.V60NativeUpdate)|Where-Object {$_}){
  $button.Content=$label;$button.IsEnabled=$true
  if($script:v607Available){$button.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#FFC0DA');$button.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#321D3C')}
  else{$button.ClearValue([Windows.Controls.Control]::BackgroundProperty);$button.ClearValue([Windows.Controls.Control]::ForegroundProperty)}
 }
 if(Get-Command Update-V609Dashboard -ErrorAction SilentlyContinue){$rel=@();try{$rel=@(Read-Json (Join-Path $Hub 'releases.json'))}catch{};Update-V609Dashboard $rel}
}
function Start-V607Check {
 if($script:viUpdateProcess -or $script:v607CheckProcess){return}
 $file=Join-Path $hubRoot 'v58\Update-Studio.ps1';if(!(Test-Path -LiteralPath $file)){return}
 $script:v607CheckPath=Join-Path ([IO.Path]::GetTempPath()) ('VIStudio-check-'+[guid]::NewGuid().ToString('N')+'.txt')
 $args='-NoLogo -NoProfile -STA -NonInteractive -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'" -CheckOnly -StatusPath "'+$script:v607CheckPath+'"'
 try{$script:v607CheckProcess=Start-V60Hidden (Join-Path $PSHOME 'powershell.exe') $args}catch{Set-V607Availability 'ERROR';return}
 $script:v607CheckStarted=[datetime]::UtcNow
 Set-V60UpdateStatus 'Recherche des mises a jour...'
 $script:v607CheckPoll=New-Object Windows.Threading.DispatcherTimer;$script:v607CheckPoll.Interval=[TimeSpan]::FromMilliseconds(300)
 $script:v607CheckPoll.Add_Tick({
  if(!$script:v607CheckProcess){$script:v607CheckPoll.Stop();return}
  if(!$script:v607CheckProcess.HasExited){
   if(([datetime]::UtcNow-$script:v607CheckStarted).TotalSeconds -lt 90){return}
   try{$script:v607CheckProcess.Kill()}catch{}
  }
  $script:v607CheckPoll.Stop();$script:v607CheckProcess.Dispose();$script:v607CheckProcess=$null
  $state='ERROR';if(Test-Path -LiteralPath $script:v607CheckPath){try{$state=[IO.File]::ReadAllText($script:v607CheckPath).Trim()}catch{};Remove-Item -LiteralPath $script:v607CheckPath -Force -ErrorAction SilentlyContinue}
  if(!$script:viUpdateProcess){Set-V607Availability $state}
 })
 $script:v607CheckPoll.Start()
}

function Register-V60UpdateButton($button){
 $button.Content='Verifier les mises a jour'
 $button.ToolTip='Verification automatique. Clique sur Installer quand une version est disponible. Clic droit : canal stable ou restauration.'
 $button.Add_Click({try{if($script:v607Available){Open-V58Updates}else{Start-V607Check}}catch{Set-V60UpdateStatus $_.Exception.Message}})
 $menu=New-Object Windows.Controls.ContextMenu
 $stable=New-Object Windows.Controls.MenuItem;$stable.Header='Versions stables uniquement';$stable.Add_Click({try{Open-V58Updates 'Stable'}catch{Set-V60UpdateStatus $_.Exception.Message}})
 $restore=New-Object Windows.Controls.MenuItem;$restore.Header='Restaurer la version precedente';$restore.Add_Click({try{Open-V58Updates 'Restore'}catch{Set-V60UpdateStatus $_.Exception.Message}})
 [void]$menu.Items.Add($stable);[void]$menu.Items.Add($restore);$button.ContextMenu=$menu
}
$hubUI.V60UpdateStatus=$hubView.FindName('V60UpdateStatus');$hubUI.V60WorkspaceStatus=$hubView.FindName('V60WorkspaceStatus')
foreach($button in $hubUI.V58Updates,$hubUI.V58UpdatesWorkspace){Register-V60UpdateButton $button}



# V59 glass skin: retain existing named controls, command bindings and engine logic.
function New-V59Brush([string]$a,[string]$b){
 $c=[System.Windows.Media.ColorConverter];$g=[System.Windows.Media.LinearGradientBrush]::new($c::ConvertFromString($a),$c::ConvertFromString($b),[System.Windows.Point]::new(0,0),[System.Windows.Point]::new(1,1));$g.Freeze();return $g
}
function Set-V59Glass {
 $script:v59Root=$win.Content
 if($script:v59Root -isnot [System.Windows.Controls.Grid] -or $script:v59Root.ColumnDefinitions.Count -ne 2){return}
 $script:v59Sidebar=$script:v59Root.Children[0];$script:v59Main=$ui.WizardBar.Parent
 $script:v59Footer=$script:v59Root.Children[2]
 $script:v59Header=@($script:v59Main.Children|Where-Object {$_ -is [System.Windows.Controls.Border] -and [System.Windows.Controls.Grid]::GetRow($_) -eq 0})|Select-Object -First 1
 $win.Title='VIStudio | '+(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
 $win.Background=New-V59Brush '#FF10151E' '#FF151C29'
 $panel=New-V59Brush '#FF1B2331' '#FF151C27'
 $inset=New-V59Brush '#FF202B39' '#FF171E2A'
 $edge=[System.Windows.Media.BrushConverter]::new().ConvertFromString('#665F759B')
 $q=New-Object 'System.Collections.Generic.Queue[System.Windows.DependencyObject]';$q.Enqueue($script:v59Root)
 while($q.Count -gt 0){
  $node=$q.Dequeue()
  if($node -is [System.Windows.Controls.Border] -and $node.Background -is [System.Windows.Media.SolidColorBrush]){
   $color=$node.Background.Color.ToString()
   if($color -in '#FF141B29','#FF111522','#FF141A27','#FF1D2739','#FF101725','#FF182234','#FF1A2232'){
    $node.Background=$panel
    if($node.CornerRadius.TopLeft -ge 10){$node.BorderBrush=$edge;$node.BorderThickness=[System.Windows.Thickness]::new(1)}
   }elseif($color -in '#FF1B2435','#FF202740','#FF222A3B'){$node.Background=$inset}
  }
  if($node -is [System.Windows.Controls.TextBlock]){
   if($node.Text -eq 'ULTIMATE UX / V43'){$node.Text='GLASS EDITION / V59'}
   elseif($node.Text -eq 'V55 · Projet non officiel'){$node.Text='V59 · Projet indépendant'}
   elseif($node.Text -like 'VI STUDIO V43*'){$node.Text='VISTUDIO  /  GLASS EDITION  •  Moteurs indépendants'}
  }
  foreach($child in [System.Windows.LogicalTreeHelper]::GetChildren($node)){if($child -is [System.Windows.DependencyObject]){$q.Enqueue($child)}}
 }
 if($script:v59Sidebar -is [System.Windows.Controls.Border]){$script:v59Sidebar.Background=New-V59Brush '#FF171E29' '#FF121821';$script:v59Sidebar.CornerRadius=[System.Windows.CornerRadius]::new(24);$script:v59Sidebar.BorderBrush=$edge}
 $script:v59Root.ColumnDefinitions[0].Width=[System.Windows.GridLength]::new(218);if($script:v59Header){$script:v59Header.Padding=[Windows.Thickness]::new(4,0,4,5)};$ui.PageTitle.FontSize=21;$ui.PageSubtitle.FontSize=11
 $legacy=$win.FindName('V52Construction');if($legacy){$legacy.Visibility='Collapsed'}
 # Construction & Spa removed from navigation; old files are left untouched.
 $ui.WizardBar.Background=New-V59Brush '#F02C435E' '#F039294C';$ui.WizardBar.CornerRadius=[System.Windows.CornerRadius]::new(24);$ui.WizardBar.BorderBrush=$edge;$ui.WizardBar.BorderThickness=[System.Windows.Thickness]::new(1);$ui.WizardBar.Padding=[System.Windows.Thickness]::new(28,20,28,20)
 $ui.WizardTitle.FontSize=32;$ui.WizardHint.FontSize=16;$ui.WizardProgress.Height=7
 $ui.WizardNext.MinWidth=176;$ui.WizardBack.MinWidth=120;$ui.WizardCancel.MinWidth=165
 $ui.WizardNext.Content='Continuer'
 $script:v59WizardActive=$false
 $ui.WizardBar.Add_IsVisibleChanged({try{Update-V59WizardLayout}catch{Write-Startup ('V59 assistant : '+$_.Exception.Message)}})
 $win.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [System.Windows.Input.Key]::Escape -and $script:v59WizardActive -and !$script:job){$eventArgs.Handled=$true;Invoke-Safe {Store-Preferences;Close-Wizard}}})
}
function Update-V59WizardLayout {
 if($ui.WizardBar.Visibility -eq 'Visible' -and !$script:v59WizardActive){
  $script:v59WizardActive=$true;$script:v59OldWindowState=$win.WindowState;$script:v59OldColumn=$script:v59Root.ColumnDefinitions[0].Width
  $script:v59Sidebar.Visibility='Collapsed';$script:v59Root.ColumnDefinitions[0].Width=[System.Windows.GridLength]::new(0)
  if($script:v59Footer){$script:v59Footer.Visibility='Collapsed'};if($script:v59Header){$script:v59Header.Visibility='Collapsed'}
  $win.WindowState='Maximized'
 }elseif($ui.WizardBar.Visibility -ne 'Visible' -and $script:v59WizardActive){
  $script:v59WizardActive=$false;$script:v59Root.ColumnDefinitions[0].Width=$script:v59OldColumn;$script:v59Sidebar.Visibility='Visible'
  if($script:v59Footer){$script:v59Footer.Visibility='Visible'};if($script:v59Header){$script:v59Header.Visibility='Visible'}
  $win.WindowState=$script:v59OldWindowState
 }
}
Set-V59Glass

# V60 common engine navigation and local-image home.
function Sync-V60Navigation {
 if(!$script:v60Nav){return}
 $active=$hubUI.WorkspacePanel.IsVisible -and $script:hubWorkspace
 $script:v60Nav.Visibility=if($active){'Visible'}else{'Collapsed'}
 $quick=$win.FindName('VIQuickSidebar');if($quick){$quick.Visibility=if($active -or $ui.NativeNavigation.Visibility -eq 'Visible'){'Collapsed'}else{'Visible'}}
 if(!$active){return}
 $hubUI.WorkspaceTabs.Visibility='Visible';$hubView.FindName('TabOptimize').Visibility='Visible';$hubView.FindName('TabOptimize').IsEnabled=!$script:hubBusy;if(Get-Command Sync-V604EngineImage -ErrorAction SilentlyContinue){Sync-V604EngineImage}
 $nativeReady=$script:hubId -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf)
 foreach($key in $script:v60NavButtons.Keys){
  $b=$script:v60NavButtons[$key]
  $target=if($key -eq 'Optimize'){'Graphics'}else{$key}
  $t=$hubUI['Tab'+$target]
  $available=$nativeReady -or $key -in 'Graphics','Optimize','Metrics' -or ($t -and $t.IsEnabled -and $t.Visibility -eq 'Visible');$b.Visibility=if($available){'Visible'}else{'Collapsed'};$b.IsEnabled=(!$script:hubBusy -and !$script:job -and $available)
  $b.Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if(($key -eq 'Optimize' -and $script:v612Optimizing -and $script:hubTab -eq 'Graphics') -or ($key -ne 'Optimize' -and $script:hubTab -eq $target -and !($key -eq 'Graphics' -and $script:v612Optimizing))){'#3C3554'}else{'#111522'}))
 }
}
function Invoke-V60Nav([string]$key){
 if($script:hubBusy -or $script:job -or $key -notin 'Play','Graphics','Optimize','Metrics','Saves','Mods','Versions'){return}
 if($script:hubId -eq 'larp' -and (Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf) -and $key -ne 'Construction'){
  $native=@{Play='Home';Graphics='Profiles';Optimize='Adaptive';Metrics='Diagnostics';Saves='Saves';Mods='Mods';Versions='Settings'}
  Select-Page $native[$key];return
 }
 if($key -eq 'Optimize'){if(!$hubUI.TabGraphics.IsEnabled -or $hubUI.TabGraphics.Visibility -ne 'Visible'){return};$script:v612Optimizing=$true;Select-Tab 'Graphics';if(Get-Command Update-V612Optimization -ErrorAction SilentlyContinue){Update-V612Optimization}}
 else{$script:v612Optimizing=$false;Select-Tab $key}
 Sync-V60Navigation
}
function Show-V60Hero {
 if(!$script:v60Images.Count){return}
 try{
  $bitmap=New-Object Windows.Media.Imaging.BitmapImage;$bitmap.BeginInit();$bitmap.CacheOption='OnLoad';$bitmap.DecodePixelWidth=1600
  $bitmap.UriSource=[Uri]::new($script:v60Images[$script:v60ImageIndex],[UriKind]::Absolute);$bitmap.EndInit();$bitmap.Freeze()
  $first=$hubView.FindName('V60Hero');$second=$hubView.FindName('V607HeroNext')
  $dots=$hubView.FindName('V607ImageDots');$dots.Text=(@(for($i=0;$i -lt $script:v60Images.Count;$i++){if($i -eq $script:v60ImageIndex){[char]0x25CF}else{[char]0x25CB}}) -join '  ')
  if(!$first.Source -or $SelfTest -or ![Windows.SystemParameters]::ClientAreaAnimation){$first.Source=$bitmap;$second.Source=$null;return}
  $second.Source=$bitmap
  $fade=[Windows.Media.Animation.DoubleAnimation]::new(0.0,0.86,[Windows.Duration]::new([TimeSpan]::FromMilliseconds(650)))
  $fade.Add_Completed({$front=$hubView.FindName('V607HeroNext');$back=$hubView.FindName('V60Hero');$back.Source=$front.Source;$front.BeginAnimation([Windows.UIElement]::OpacityProperty,$null);$front.Opacity=0;$front.Source=$null})
  $second.BeginAnimation([Windows.UIElement]::OpacityProperty,$fade)
 }catch{Write-Startup ('Image locale ignoree : '+$_.Exception.Message)}
}
function Initialize-V60Layout {
 $script:v60Nav=New-Object Windows.Controls.StackPanel;$script:v60Nav.Visibility='Collapsed'
 $script:v60NavButtons=@{}
 if($ui.NativeNavigation.Parent -is [Windows.Controls.Panel]){
  $parent=$ui.NativeNavigation.Parent;$idx=$parent.Children.IndexOf($ui.NativeNavigation);$parent.Children.Insert($idx+1,$script:v60Nav)
  foreach($spec in @(@('Play','Jouer',0xE80F),@('Graphics','Graphismes',0xE7F4),@('Optimize','Optimisations',0xE950),@('Metrics','Performances',0xE9D2),@('Saves','Progression',0xE8B7),@('Mods','Mods',0xE74C),@('Versions','Versions',0xE713))){
   $button=New-Object Windows.Controls.Button;$button.Tag=$spec[0];$button.HorizontalContentAlignment='Left';$button.BorderThickness=[Windows.Thickness]::new(0);$button.Padding=[Windows.Thickness]::new(11,10,11,10);$button.Margin=[Windows.Thickness]::new(0,0,0,4);$button.MinHeight=34
   $row=New-Object Windows.Controls.StackPanel;$row.Orientation='Horizontal';$icon=New-Object Windows.Controls.TextBlock;$icon.Text=[string][char]$spec[2];$icon.FontFamily=[Windows.Media.FontFamily]::new('Segoe MDL2 Assets');$icon.Width=28;$icon.FontSize=16;$icon.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#D3C0F2');$label=New-Object Windows.Controls.TextBlock;$label.Text=Get-VIText $spec[1];$label.FontSize=13;[void]$row.Children.Add($icon);[void]$row.Children.Add($label);$button.Content=$row
   $button.Add_Click({param($sender,$eventArgs)try{Invoke-V60Nav ([string]$sender.Tag)}catch{Show-Error $_.Exception.Message}})
   [void]$script:v60Nav.Children.Add($button);$script:v60NavButtons[$spec[0]]=$button
  }
  $hubUI.WorkspacePanel.Add_IsVisibleChanged({Sync-V60Navigation})
  $ui.NativeNavigation.Add_IsVisibleChanged({Sync-V60Navigation})
  $native=New-Object Windows.Controls.Button;$native.HorizontalContentAlignment='Left';$native.Margin=[Windows.Thickness]::new(0,9,0,4);$native.Padding=[Windows.Thickness]::new(11,10,11,10);$hubUI.V60NativeUpdate=$native;Register-V60UpdateButton $native
  [void]$ui.NativeNavigation.Children.Add($native)
  $status=New-Object Windows.Controls.TextBlock;$status.TextWrapping='Wrap';$status.FontSize=12;$status.Margin=[Windows.Thickness]::new(5,0,0,6);$status.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString('#D7C6EB');$hubUI.V60NativeStatus=$status;[void]$ui.NativeNavigation.Children.Add($status)
 }
 $script:v60Images=@(1..3|ForEach-Object {Join-Path $Base ('assets\vice-'+$_+'.jpg')}|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf})
 $script:v60ImageIndex=0;Show-V60Hero
 $next=$hubView.FindName('V60NextImage');$next.Visibility='Collapsed';$next.IsEnabled=$false
 $next.Add_Click({if($script:v60Images.Count){$script:v60ImageIndex=($script:v60ImageIndex+1)%$script:v60Images.Count;Show-V60Hero}})
 ($hubView.FindName('V60QuickPlay')).Add_Click({$id=$script:hubId;if($script:hubHealth -and !$script:hubHealth[$id].ready){$other=@('vodka','larp','minixs','amd','bogdy'|Where-Object {$script:hubHealth[$_].ready}|Select-Object -First 1);if($other.Count){$id=$other[0]}};Enter-Engine $id})
 if(!$SelfTest -and $script:v60Images.Count -gt 1){$script:v60ImageTimer=New-Object Windows.Threading.DispatcherTimer;$script:v60ImageTimer.Interval=[TimeSpan]::FromSeconds(6);$script:v60ImageTimer.Add_Tick({if($hubUI.LibraryPanel.IsVisible -and !$script:hubBusy){$script:v60ImageIndex=($script:v60ImageIndex+1)%$script:v60Images.Count;Show-V60Hero}});$script:v60ImageTimer.Start();$win.Add_Closed({$script:v60ImageTimer.Stop()})}
 $result=Join-Path $Base 'VI59-update-result.txt';if(!$SelfTest -and (Test-Path -LiteralPath $result -PathType Leaf)){try{Set-V60UpdateStatus ([IO.File]::ReadAllText($result));Remove-Item -LiteralPath $result -Force}catch{}}
 Sync-V60Navigation
}
Initialize-V60Layout

# V59.0.4 compact studio: capability-based installation, no blind loader copying.
function Get-V604Capabilities([string]$id,[string]$runtime,[bool]$installed){
 $o=[ordered]@{runtime=$runtime;hook='';mods='';place=$false;spa=$false;scene=$false;pad=$false;message='Installe le moteur pour commencer.';sceneMessage='Scene3D non verifie.'}
 if(!$installed -or !$runtime){return [pscustomobject]$o}
 try{
  $hooks=@(foreach($rel in 'bin\ViceHook.dll','mods\ViceHook.dll','bin\mods\ViceHook.dll','ViceHook.dll','localappdata\larp\mods\ViceHook.dll','localappdata\victory\mods\ViceHook.dll'){ $p=Join-Path $runtime $rel;if(Test-V52PE $p){$p}})
  if($hooks.Count -ne 1){$o.message=if($hooks.Count){'Plusieurs ViceHook detectes : chargeur ambigu.'}else{'ViceHook x64 absent. Installe un chargeur compatible avec ce moteur.'};return [pscustomobject]$o}
  $o.hook=$hooks[0]
  $known=@(foreach($rel in 'mods','bin\mods','localappdata\larp\mods','localappdata\victory\mods'){ $d=Join-Path $runtime $rel;if(Test-Path -LiteralPath $d -PathType Container){if(@(Get-ChildItem -LiteralPath $d -Filter '*.asi' -File -ErrorAction SilentlyContinue|Where-Object {Test-V52PE $_.FullName}).Count){$d}}})
  if($known.Count -gt 1){$o.message='Plusieurs dossiers ASI possibles : installation refusee.';return [pscustomobject]$o}
  if($known.Count -eq 1){$o.mods=$known[0]}elseif($id -in 'larp','vodka'){$o.mods=Join-Path $runtime 'mods'}else{$o.message='Dossier ASI non confirme : installe un mod compatible au moteur en premier.';return [pscustomobject]$o}
  if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
  $ex=[VI53.PeExports]::Read($o.hook)
  $required=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion')
  $missing=@($required|Where-Object {$_ -cnotin $ex});if($missing.Count){$o.message='ViceHook incomplet : '+($missing -join ', ');return [pscustomobject]$o}
  $o.pad='getPadState' -cin $ex
  $o.spa=Test-V52PE (Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native\bin\VISpaLab.asi')
  $o.place=(@('spawnObject','createTexture','drawImage'|Where-Object {$_ -cnotin $ex}).Count -eq 0) -and (Test-V52PE (Join-Path $hubRoot 'v53\VIPlaceLab.asi'))
  $o.message='ViceHook et dossier ASI detectes. Compatibilite statique uniquement : test en jeu requis.'
  $hosts=@(foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){ $p=Join-Path $runtime $rel;if(Test-V52PE $p){$p}})
  if($hosts.Count -eq 1 -and 'spawnObject' -cin $ex){$he=[VI53.PeExports]::Read($hosts[0]);$o.scene=('viper_scene3d_register_glb' -cin $he -and 'viper_scene3d_submit' -cin $he -and (Test-V52PE (Join-Path $hubRoot 'v54\VISceneLab.asi')))}
  $o.sceneMessage=if($o.scene){'Scene3D disponible (test en jeu requis).'}else{'Scene3D absent ou incomplet : le jacuzzi anime ne peut pas etre charge.'}
 }catch{$o.message='Verification impossible : '+$_.Exception.Message}
 return [pscustomobject]$o
}
function Get-V604Current {
 $health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text
 Get-V604Capabilities $script:hubId $health.runtime ([bool]$health.installed)
}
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
function Update-V604Construction {
 if(!$hubView.FindName('V604Compatibility')){return}
 $t=Get-V604Current
 $busy=$script:hubBusy -or $script:job
 ($hubView.FindName('V604Compatibility')).Text=$t.message
 $f=$hubView.FindName('V604InstallFurniture');$s=$hubView.FindName('V604InstallSpa')
 $f.IsEnabled=!$busy;$s.IsEnabled=!$busy
 $f.Content=if($t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){'Meubles : Riptide installe'}elseif($t.mods -and (Test-V52PE (Join-Path $t.mods 'VIPlaceLab.asi'))){'Meubles : installer / verifier'}else{'Installer les meubles'}
 ($hubView.FindName('V604FurnitureState')).Text=if($t.place){'Catalogue natif disponible · Ctrl+Maj+B'}else{$t.message}
 ($hubView.FindName('V604SpaState')).Text=if($t.scene){'Jacuzzi anime Scene3D disponible.'}elseif($t.spa){'Spa natif disponible. '+$t.sceneMessage}else{$t.sceneMessage}
 ($hubView.FindName('V604Prepare')).IsEnabled=(!$busy -and $script:hubId -in 'larp','minixs','amd','vodka' -and !$t.hook -and [bool]$t.runtime)
 ($hubView.FindName('V604OpenMods')).IsEnabled=[bool]$t.mods
 $allowed=if($script:hubId -in 'vodka','minixs'){[bool]$hubUI.UseMod.IsChecked}else{$true}
 $keys=Get-V604Keys $script:hubId $t.runtime $allowed
 ($hubView.FindName('V604Commands')).Text=$keys
 $hubUI.V41PlayKeys.Text=$keys
}
function Install-V604Native([string]$kind){
 if($script:hubBusy -or $script:job){throw 'Operation en cours.'};Assert-Idle
 $t=Get-V604Current
 if($kind -eq 'place' -and $t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){throw 'Riptide est deja installe. Utilise son constructeur pour eviter deux menus de placement concurrents.'}
 if($kind -eq 'place' -and !$t.place){throw $t.message}
 if($kind -eq 'spa' -and !$t.spa){throw $t.message}
 if($kind -eq 'scene' -and !$t.scene){throw $t.sceneMessage}
 $plan=@()
 if($kind -eq 'place'){
  if(Test-Path -LiteralPath (Join-Path $t.mods 'VIHomeStudio.asi')){throw 'Ancien constructeur detecte. Aucun remplacement.'}
  $plan+=@{src=(Join-Path $hubRoot 'v53\VIPlaceLab.asi');dst=(Join-Path $t.mods 'VIPlaceLab.asi');keep=$false}
  for($i=0;$i -lt 9;$i++){$n='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$n));dst=(Join-Path (Split-Path -Parent $t.hook) ('VIPlaceArt\'+$n));keep=$false}}
 }elseif($kind -eq 'spa'){
  $dir=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native'
  $plan+=@{src=(Join-Path $dir 'bin\VISpaLab.asi');dst=(Join-Path $t.mods 'VISpaLab.asi');keep=$false}
  $plan+=@{src=(Join-Path $dir 'spa-native.ini');dst=(Join-Path $t.mods 'VISpaLab\spa-native.ini');keep=$true}
 }else{
  $dir=Join-Path $hubRoot 'v54'
  $plan+=@{src=(Join-Path $dir 'VISceneLab.asi');dst=(Join-Path $t.mods 'VISceneLab.asi');keep=$false}
  $plan+=@{src=(Join-Path $dir 'scene55.ini');dst=(Join-Path $t.mods 'VISceneLab\scene55.ini');keep=$true}
  for($i=0;$i -lt 24;$i++){$n='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $dir ('frames\'+$n));dst=(Join-Path $t.mods ('VISceneLab\'+$n));keep=$false}}
 }
 foreach($p in $plan){if(!(Test-Path -LiteralPath $p.src -PathType Leaf)){throw ('Fichier local absent : '+(Split-Path -Leaf $p.src))}}
 if(!(Confirm ('Installer '+$kind+' pour '+$Catalog[$script:hubId].label+' ? Mode Histoire hors ligne. Compatibilite statique seulement. Aucun fichier existant different ne sera remplace.'))){return}
 Copy-V52ModFiles $plan
 if($script:hubId -in 'vodka','minixs'){$hubUI.UseMod.IsChecked=$true;Save-Prefs}
 Update-UI;Update-V604Construction
 $hubUI.Status.Text=(Get-VIText 'Mod installe');$hubUI.LastLine.Text=(Get-VIText 'Fichiers verifies. Teste le chargement en jeu.')
}

# V59.0.5: prepare the documented loader and local plugin in one background operation.
function Get-V605Layout([string]$id,[string]$runtime){
 switch($id){
 'larp' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=''}}
 'amd' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=(Join-Path $runtime 'bin\xinput1_4.dll')}}
 'vodka' {[pscustomobject]@{mods=(Join-Path $runtime 'mods');proxy=(Join-Path $runtime 'xinput1_4.dll')}}
 'minixs' {[pscustomobject]@{mods=(Join-Path $runtime 'localappdata\larp\mods');proxy=''}}
 default {throw 'Ce fork exige un chargeur deja valide. Aucune installation automatique forcee.'}
 }
}
function Get-V605LoaderPlan($layout,[string]$stage){
 $src=Join-Path $stage 'mods'
 $hook=Join-Path $src 'ViceHook.dll';$asi=Join-Path $src 'Kerosene.asi'
 foreach($p in $hook,$asi){if(!(Test-V52PE $p)){throw 'Archive Kerosene non reconnue.'}}
 if(!(Test-Path -LiteralPath (Join-Path $src 'Kerosene') -PathType Container)){throw 'Donnees Kerosene absentes.'}
 $plan=@(@{src=$hook;dst=(Join-Path $layout.mods 'ViceHook.dll');keep=$false},@{src=$asi;dst=(Join-Path $layout.mods 'Kerosene.asi');keep=$false})
 if($layout.proxy){$p=Join-Path $stage 'bin\xinput1_4.dll';if(!(Test-V52PE $p)){throw 'Chargeur x64 absent.'};$plan+=@{src=$p;dst=$layout.proxy;keep=$false}}
 foreach($f in Get-ChildItem -LiteralPath (Join-Path $src 'Kerosene') -File -Recurse){$rel=$f.FullName.Substring($src.Length+1);$plan+=@{src=$f.FullName;dst=(Join-Path $layout.mods $rel);keep=($f.Name -in 'settings.ini','state.ini')}}
 return $plan
}
function Invoke-V605Install([string]$id,[string]$game,[string]$kind){
 Assert-Idle
 if($kind -notin 'place','spa','loader'){throw 'Action construction invalide.'}
 $health=Get-EngineReadiness $id $game
 if(!$health.installed -or !$health.runtime){throw 'Installe ce moteur avant de continuer.'}
 $t=Get-V604Capabilities $id $health.runtime $true;$plan=@();$stage=$null
 try{
  if(!$t.hook){
   $all=@(foreach($relative in 'ViceHook.dll','bin\ViceHook.dll','mods\ViceHook.dll','bin\mods\ViceHook.dll','localappdata\larp\mods\ViceHook.dll','localappdata\victory\mods\ViceHook.dll'){if(Test-Path -LiteralPath (Join-Path $health.runtime $relative)){$relative};if(Test-Path -LiteralPath (Join-Path $health.runtime ($relative+'.disabled'))){$relative+'.disabled'}})
   if($all.Count){throw 'ViceHook present mais ambigu, desactive ou incompatible. Aucun remplacement.'}
   $layout=Get-V605Layout $id $health.runtime
   if($id -eq 'larp' -and $health.version -notmatch '^v?1\.[3-9]\.') {throw 'Version LarpCity native non confirmee. Utilise Installer Riptide dans les options avancees.'}
   $release=[pscustomobject]@{name='Kerosene-0.10.2-alpha-larp.zip';url='https://github.com/ACDevkit/Kerosene/releases/download/v0.10.2-alpha/Kerosene-0.10.2-alpha-larp.zip';hash='09f676c91e06bfd9a51e638588f7f458307cdb94a07adc0d8b2ce0551d1b7c2b';size=3977108}
   Write-Host 'Preparation du chargeur officiel Kerosene 0.10.2.'
   $zip=Fetch-Asset $release;$stage=Join-Path $Hub ('.home-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage;Expand-Safe $zip $stage
   $plan+=@(Get-V605LoaderPlan $layout $stage);$t.hook=Join-Path $stage 'mods\ViceHook.dll';$t.mods=$layout.mods;$hookDestination=Join-Path $layout.mods 'ViceHook.dll'
  }else{if(!$t.mods){throw $t.message};$hookDestination=$t.hook}
  if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
  $ex=[VI53.PeExports]::Read($t.hook)
  $required=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion')
  if($kind -eq 'place'){$required+=@('spawnObject','createTexture','drawImage')}
  $missing=@($required|Where-Object {$_ -cnotin $ex});if($missing.Count){throw ('ViceHook incomplet : '+($missing -join ', '))}
  if($kind -eq 'place'){
   foreach($n in 'Riptide.asi','VIHomeStudio.asi'){if(Test-Path -LiteralPath (Join-Path $t.mods $n)){throw ('Constructeur deja present : '+$n+'. Aucun doublon installe.')}}
   $src=Join-Path $hubRoot 'v53\VIPlaceLab.asi';if(!(Test-V52PE $src)){throw 'Plugin meubles x64 absent.'}
   $plan+=@{src=$src;dst=(Join-Path $t.mods 'VIPlaceLab.asi');keep=$false}
   for($i=0;$i -lt 9;$i++){$n='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$n));dst=(Join-Path (Split-Path -Parent $hookDestination) ('VIPlaceArt\'+$n));keep=$false}}
  }elseif($kind -eq 'spa'){
   $hosts=@(foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){$p=Join-Path $health.runtime $rel;if(Test-V52PE $p){$p}})
   $scene=$false
   if($hosts.Count -eq 1 -and 'spawnObject' -cin $ex){try{$he=[VI53.PeExports]::Read($hosts[0]);$scene='viper_scene3d_register_glb' -cin $he -and 'viper_scene3d_submit' -cin $he}catch{}}
   if($scene){
    $dir=Join-Path $hubRoot 'v54';$src=Join-Path $dir 'VISceneLab.asi';if(!(Test-V52PE $src)){throw 'Plugin Scene3D absent.'}
    $plan+=@{src=$src;dst=(Join-Path $t.mods 'VISceneLab.asi');keep=$false};$plan+=@{src=(Join-Path $dir 'scene55.ini');dst=(Join-Path $t.mods 'VISceneLab\scene55.ini');keep=$true}
    for($i=0;$i -lt 24;$i++){$n='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $dir ('frames\'+$n));dst=(Join-Path $t.mods ('VISceneLab\'+$n));keep=$false}}
    Write-Host 'Scene3D disponible : jacuzzi anime experimental.'
   }else{
    $dir=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native';$src=Join-Path $dir 'bin\VISpaLab.asi';if(!(Test-V52PE $src)){throw 'Spa natif x64 absent.'}
    $plan+=@{src=$src;dst=(Join-Path $t.mods 'VISpaLab.asi');keep=$false};$plan+=@{src=(Join-Path $dir 'spa-native.ini');dst=(Join-Path $t.mods 'VISpaLab\spa-native.ini');keep=$true}
    Write-Host 'Scene3D absent : spa natif pour les jacuzzis existants (pas de nouveau GLB).'
   }
  }
  foreach($p in $plan){if(!(Test-Path -LiteralPath $p.src -PathType Leaf)){throw ('Fichier absent : '+(Split-Path -Leaf $p.src))}}
  Assert-Idle;if($plan.Count){Copy-V52ModFiles $plan}
  Write-Host 'Installation terminee. Compatibilite sur disque verifiee. Test en jeu requis.'
 }finally{if($stage -and (Test-Path -LiteralPath $stage)){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function New-V605Worker {
 $dir=Join-Path $Hub 'operations';Ensure-Dir $dir
 $path=Join-Path $dir ('home-worker-'+[guid]::NewGuid().ToString('N')+'.ps1')
 $src=@'
param([Parameter(Mandatory=$true)][string]$Request)
$ErrorActionPreference='Stop'
try{
 $hubRoot=Join-Path (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)) 'VI Studio'
 . (Join-Path $hubRoot 'core.ps1')
 $q=Read-Json $Request
'@
 foreach($n in 'Get-V604Capabilities','Get-V605Layout','Get-V605LoaderPlan','Invoke-V605Install'){$definition=(Get-Command $n -CommandType Function).Definition;$src+=[Environment]::NewLine+"function $n {"+$definition+[Environment]::NewLine+"}"}
 $src+=[Environment]::NewLine+@'
 if($q.action -notin 'home-place','home-spa','home-loader'){throw 'Action non autorisee.'}
 Invoke-V605Install $q.id $q.game ($q.action.Substring(5))
 exit 0
}catch{Write-Host ('ERREUR : '+$_.Exception.Message);exit 1}
finally{Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue}
'@
 [IO.File]::WriteAllText($path,$src,[Text.UTF8Encoding]::new($true))
 return $path
}
function Start-V605Install([string]$kind){
 if($script:hubBusy -or $script:job){return}
 $health=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$health.installed){throw 'Installe le moteur avant le mod.'}
 $t=Get-V604Current
 if($kind -eq 'place' -and $t.mods -and (Test-V52PE (Join-Path $t.mods 'Riptide.asi'))){$hubUI.LastLine.Text='Riptide deja installe : voir les commandes.';return}
 if(!(Confirm ('Installer '+$(switch($kind){'place'{'les meubles'};'spa'{'le spa compatible'};default{'le chargeur'}})+' sur '+$Catalog[$script:hubId].label+' ? Si necessaire, Kerosene officiel sera telecharge. Aucun fichier different ne sera remplace. Mode Histoire hors ligne, test en jeu requis.'))){return}
 Start-Task ('home-'+$kind) ('Home Studio : '+$kind)
}

function Initialize-V604Construction {
 ($hubView.FindName('V604Refresh')).Add_Click({try{Update-UI;Update-V604Construction}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604Guide')).Add_Click({try{Update-V604Construction}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604OpenMods')).Add_Click({try{$t=Get-V604Current;if($t.mods){Open-Location $t.mods}}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604Prepare')).Add_Click({try{Start-V605Install 'loader'}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604InstallFurniture')).Add_Click({try{Start-V605Install 'place'}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V604InstallSpa')).Add_Click({try{Start-V605Install 'spa'}catch{Show-Error $_.Exception.Message}})
}
function Sync-V604EngineImage {
 $image=$hubView.FindName('V604EngineHero');if(!$image -or !$script:v60Images.Count){return}
 $index=@{larp=0;minixs=1;amd=2;bogdy=1;vodka=2}[$script:hubId]%$script:v60Images.Count
 if($script:v604ImageIndex -eq $index -and $image.Source){return}
 try{$bitmap=New-Object Windows.Media.Imaging.BitmapImage;$bitmap.BeginInit();$bitmap.CacheOption='OnLoad';$bitmap.DecodePixelWidth=1200;$bitmap.UriSource=[Uri]::new($script:v60Images[$index],[UriKind]::Absolute);$bitmap.EndInit();$bitmap.Freeze();$image.Source=$bitmap;$script:v604ImageIndex=$index}catch{Write-Startup ('Engine image : '+$_.Exception.Message)}
}
# Construction bindings intentionally not initialized.

# V59.0.6: copy progression between Larp-based engines. No live shared saves.
function Get-V606SaveRoot([string]$id){
 if($id -eq 'larp'){return (Join-Path $Base 'Larp\data\7952987A')}
 if($id -notin 'minixs','amd','vodka'){throw 'Format de sauvegarde non valide pour ce moteur.'}
 $st=Engine-State $id;if(!$st){throw 'Moteur non installe.'}
 $runtime=Engine-Runtime $id $st
 if(!(Validate-Runtime $id $runtime)){throw 'Runtime non reconnu.'}
 return (Join-Path $runtime 'data\7952987A')
}
function Get-V606Sources([string]$destination){
 foreach($id in 'larp','minixs','amd','vodka'){
  if($id -eq $destination){continue}
  try{$p=Get-V606SaveRoot $id;if((Test-Path -LiteralPath (Join-Path $p 'saves') -PathType Container) -and (Test-Path -LiteralPath (Join-Path $p 'storage') -PathType Container) -and @(Get-ChildItem -LiteralPath (Join-Path $p 'saves') -File -Recurse -Force -ErrorAction Stop).Count){[pscustomobject]@{Id=$id;Label=$Catalog[$id].label;Path=$p}}}catch{}
 }
}
function Get-V606TreeHashes([string]$path){
 $m=@{};if(!(Test-Path -LiteralPath $path -PathType Container)){throw 'Dossier de progression absent.'}
 Assert-PlainTree $path
 foreach($f in Get-ChildItem -LiteralPath $path -File -Recurse -Force){$relative=$f.FullName.Substring($path.Length+1);$m[$relative]=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash}
 return ,$m
}
function Copy-V606Progress([string]$source,[string]$destination,[bool]$replace=$false){
 Assert-Idle
 $source=[IO.Path]::GetFullPath($source);$destination=[IO.Path]::GetFullPath($destination)
 if($source -ieq $destination){throw 'Source et destination identiques.'}
 foreach($root in $source,$destination){$p=[IO.DirectoryInfo]::new($root);while($p){if($p.Exists -and ($p.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Lien de sauvegarde refuse.'};$p=$p.Parent}}
 $names=@('saves','storage');foreach($n in $names){$p=Join-Path $source $n;if(!(Test-Path -LiteralPath $p -PathType Container)){throw "Source incomplete : $n"};Assert-PlainTree $p}
 if(!(Get-V606TreeHashes (Join-Path $source 'saves')).Count){throw 'Aucune sauvegarde source.'}
 Ensure-Dir $destination
 $stage=Join-Path $destination ('.import-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $stage
 $backup=Join-Path $destination ('VI-progression-backup-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $moved=@();$installed=@()
 try{
  foreach($n in $names){
   $from=Join-Path $source $n;$to=Join-Path $stage $n;$old=Join-Path $destination $n
   if(Test-Path -LiteralPath $old){if(!(Test-Path -LiteralPath $old -PathType Container)){throw 'Destination non standard.'};Assert-PlainTree $old;if(!$replace -and @(Get-ChildItem -LiteralPath $old -Force).Count){throw 'Progression cible existante : autorisation de sauvegarde/remplacement requise.'}}
   $before=Get-V606TreeHashes $from;Copy-Item -LiteralPath $from -Destination $to -Recurse -Force;$after=Get-V606TreeHashes $to
   if($before.Count -ne $after.Count){throw 'Copie incomplete.'};foreach($k in $before.Keys){if($before[$k] -ne $after[$k]){throw 'Empreinte de copie incorrecte.'}}
  }
  Assert-Idle
  Ensure-Dir $backup
  foreach($n in $names){$old=Join-Path $destination $n;if(Test-Path -LiteralPath $old){Move-Item -LiteralPath $old -Destination (Join-Path $backup $n);$moved+= $n}}
  foreach($n in $names){Move-Item -LiteralPath (Join-Path $stage $n) -Destination (Join-Path $destination $n);$installed+= $n}
  Write-Host ('Progression importee. Ancienne progression conservee : '+$backup)
 }catch{
  foreach($n in $installed){Move-Item -LiteralPath (Join-Path $destination $n) -Destination (Join-Path $stage $n)}
  foreach($n in $moved){Move-Item -LiteralPath (Join-Path $backup $n) -Destination (Join-Path $destination $n)}
  throw
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Update-V606Saves {
 if(!$hubView.FindName('V606Source') -or !$script:hubWorkspace){return}
 $id=$script:hubId;$combo=$hubView.FindName('V606Source');$button=$hubView.FindName('V606Import')
 if($script:hubTab -ne 'Saves'){return}
 $combo.Items.Clear();$script:v606Sources=@()
 if($id -notin 'minixs','amd','vodka'){$button.IsEnabled=$false;return}
 try{$dest=Get-V606SaveRoot $id;$script:v606Sources=@(Get-V606Sources $id);foreach($s in $script:v606Sources){[void]$combo.Items.Add($s.Label)};if($combo.Items.Count){$combo.SelectedIndex=0};$button.IsEnabled=(!$script:hubBusy -and !$script:job -and $combo.Items.Count -gt 0);$hubUI.SaveHint.Text='Choisis une progression existante. La copie est independante ; toute progression cible est sauvegardee.'}catch{$button.IsEnabled=$false;$hubUI.SaveHint.Text=$_.Exception.Message}
}
function Initialize-V606Saves {
 $button=$hubView.FindName('V606Import')
 $button.Add_Click({try{
  if($script:hubBusy -or $script:job){return};$combo=$hubView.FindName('V606Source');if($combo.SelectedIndex -lt 0){return}
  $src=$script:v606Sources[$combo.SelectedIndex];$dest=Get-V606SaveRoot $script:hubId
  $exists=@(foreach($n in 'saves','storage'){$p=Join-Path $dest $n;if(Test-Path -LiteralPath $p){$p}}).Count -gt 0
  if(!(Confirm ('Importer '+$src.Label+' vers '+$Catalog[$script:hubId].label+' ? '+$(if($exists){'La progression deja presente sera sauvegardee avant remplacement.'}else{'Aucun fichier source modifie.'})))){return}
  Copy-V606Progress $src.Path $dest $exists;Update-UI;Update-V606Saves;$hubUI.LastLine.Text='Progression importee. Ancienne copie conservee dans le dossier du moteur.'
 }catch{Show-Error $_.Exception.Message}})
}
Initialize-V606Saves
if(!$SelfTest){$script:v607Refresh=New-Object Windows.Threading.DispatcherTimer;$script:v607Refresh.Interval=[TimeSpan]::FromSeconds(3);$script:v607Refresh.Add_Tick({$script:v607Refresh.Interval=[TimeSpan]::FromMinutes(10);Start-V607Check});$script:v607Refresh.Start();$win.Add_Closed({$script:v607Refresh.Stop();if($script:v607CheckPoll){$script:v607CheckPoll.Stop()}})}


# V59.0.8: engine-specific presets and local progression exchange.
function Get-V608Presets([string]$id){
 switch($id){
  'minixs'{
   @(
    [pscustomobject]@{name='Fluidite';profile='Action';console='Series S';hint='MiniXS : Action + Series S. Priorite a la fluidite ; FPS non garantis.'}
    [pscustomobject]@{name='Equilibre';profile='Equilibre';console='Series S';hint='MiniXS : Equilibre + Series S. Bon point de depart.'}
    [pscustomobject]@{name='Qualite intelligente';profile='Smart Quality';console='Series S';hint='MiniXS : Smart Quality + Series S.'}
    [pscustomobject]@{name='Cinema';profile='Cinema';console='Series X';hint='MiniXS : Cinema + Series X. Charge GPU/VRAM plus importante.'}
    [pscustomobject]@{name='Ultra HD';profile='Ultra HD';console='Series X';hint='MiniXS : Ultra HD + Series X. Tester la stabilite.'}
    [pscustomobject]@{name='Auto Intelligence';profile='Auto Intelligence';console='Series S';hint='MiniXS : comparaison des sessions existantes. Aucun FPS garanti.'}
   )
  }
  'amd'{
   @([pscustomobject]@{name='Fluidite / Series S';console='Series S';hint='Mode Series S applique au lancement. Ajuste ensuite les options dans le panneau natif AMD.'},[pscustomobject]@{name='Qualite / Series X';console='Series X';hint='Mode Series X applique au lancement. Verifie la VRAM et ajuste les options natives.'})
  }
  'vodka'{
   @([pscustomobject]@{name='Fluidite / Series S';console='Series S';hint='Mode Series S applique au lancement. Reglages detailles dans F10 en jeu.'},[pscustomobject]@{name='Qualite / Series X';console='Series X';hint='Mode Series X applique au lancement. Ajuste la resolution et les options natives dans F10.'})
  }
  'larp'{[pscustomobject]@{name='Profils NVIDIA natifs';hint='Les profils LarpCity sont geres dans son panneau Graphismes existant.'}}
  'bogdy'{[pscustomobject]@{name='Radeon / configuration native';hint='Compatibilite et format de configuration non valides. Aucun preset ne sera injecte.'}}
 }
}
function Update-V608Presets {
 $c=$hubView.FindName('V608Preset');if(!$c){return}
 $script:v608Presets=@(Get-V608Presets $script:hubId);$c.Items.Clear()
 foreach($p in $script:v608Presets){[void]$c.Items.Add($p.name)}
 ($hubView.FindName('V608PresetTitle')).Text=$Catalog[$script:hubId].label+' / Profils graphiques'
 ($hubView.FindName('V608PresetState')).Text=''
 $matching=@($script:v608Presets|Where-Object {$_.console -eq [string]$hubUI.ConsoleMode.SelectedItem.Content -and (!$_.profile -or $_.profile -eq [string]$hubUI.Profile.SelectedItem.Content)}|Select-Object -First 1);$c.SelectedIndex=if($matching.Count){$c.Items.IndexOf($matching[0].name)}else{0}
}
function Invoke-V608Preset($p){
 if(!$p -or $script:hubBusy -or $script:job){return}
 if($script:hubId -eq 'larp'){Open-Legacy 'Profiles';return}
 if($script:hubId -notin 'minixs','amd','vodka'){throw 'Configuration native non validee pour ce moteur.'}
 $profile=$null
 if($script:hubId -eq 'minixs'){
  $profile=$hubUI.Profile.Items|Where-Object {$_.Content -ceq $p.profile}|Select-Object -First 1
  if(!$profile){throw 'Profil MiniXS inconnu.'}
 }
 $console=$hubUI.ConsoleMode.Items|Where-Object {$_.Content -ceq $p.console}|Select-Object -First 1
 if(!$console){throw 'Mode console inconnu.'}
 $script:hubLoading=$true
 try{if($profile){$hubUI.Profile.SelectedItem=$profile};$hubUI.ConsoleMode.SelectedItem=$console}finally{$script:hubLoading=$false}
 Update-Plan;Save-Prefs;Update-Workspace
 ($hubView.FindName('V608PresetState')).Text='Profil enregistre pour ce moteur. Effectif au prochain lancement.'
}
function Assert-V608SavePath([string]$path){
 $p=[IO.DirectoryInfo]::new([IO.Path]::GetFullPath($path))
 while($p){if($p.Exists -and ($p.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Lien de progression refuse.'};$p=$p.Parent}
}
function Export-V608Progress([string]$source,[string]$zip){
 Assert-Idle;Assert-V608SavePath $source
 if(Test-Path -LiteralPath $zip){throw 'Choisis un nouveau nom de fichier ZIP.'}
 $target=[IO.Path]::GetFullPath($zip);Assert-V608SavePath (Split-Path -Parent $target)
 $temp=$target+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
 Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
 try{
  $before=@{};foreach($n in 'saves','storage'){$before[$n]=Get-V606TreeHashes (Join-Path $source $n)}
  if(!$before['saves'].Count){throw 'Aucune progression a exporter.'}
  $arc=[IO.Compression.ZipFile]::Open($temp,[IO.Compression.ZipArchiveMode]::Create)
  try{foreach($n in 'saves','storage'){
   [void]$arc.CreateEntry($n+'/')
   foreach($key in $before[$n].Keys){$file=Join-Path (Join-Path $source $n) $key;[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($arc,$file,($n+'/'+$key.Replace('\','/')),[IO.Compression.CompressionLevel]::Optimal)}
  }}finally{$arc.Dispose()}
  # Verify the exact archived bytes against the original hashes, then check the source did not change.
  $arc=[IO.Compression.ZipFile]::OpenRead($temp)
  try{foreach($n in 'saves','storage'){
   $after=Get-V606TreeHashes (Join-Path $source $n)
   if($before[$n].Count -ne $after.Count){throw 'Progression modifiee pendant la copie.'}
   foreach($key in $before[$n].Keys){
    if($before[$n][$key] -ne $after[$key]){throw 'Progression modifiee pendant la copie.'}
    $entry=$arc.GetEntry($n+'/'+$key.Replace('\','/'));if(!$entry){throw 'Fichier absent du ZIP.'}
    $stream=$entry.Open();$sha=[Security.Cryptography.SHA256]::Create()
    try{$hash=([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','')}finally{$sha.Dispose();$stream.Dispose()}
    if($hash -ne $before[$n][$key]){throw 'Verification ZIP incorrecte.'}
   }
  }}finally{$arc.Dispose()}
  Assert-Idle;[IO.File]::Move($temp,$target)
 }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}}
}
function Import-V608Progress([string]$zip,[string]$destination,[bool]$replace=$false){
 Assert-Idle;Assert-V608SavePath $destination
 Add-Type -AssemblyName System.IO.Compression.FileSystem,System.IO.Compression
 $stage=Join-Path ([IO.Path]::GetTempPath()) ('VI-progress-'+[guid]::NewGuid().ToString('N'))
 Ensure-Dir $stage
 try{
  $arc=[IO.Compression.ZipFile]::OpenRead($zip);$seen=@{};[long]$total=0
  try{
   if($arc.Entries.Count -gt 10000){throw 'Trop de fichiers.'}
   foreach($entry in $arc.Entries){
    $name=$entry.FullName
    if($name -cnotmatch '^(saves|storage)/' -or $name.Contains('\') -or $name.Contains(':')){throw 'Entree ZIP refusee.'}
    $parts=$name.TrimEnd('/').Split('/')
    foreach($part in $parts){if(!$part -or $part -in '.','..' -or $part.EndsWith('.') -or $part.EndsWith(' ') -or $part.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $part -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)'){throw 'Nom ZIP interdit.'}}
    $relative=$name.TrimEnd('/').Replace('/','\');if($seen.ContainsKey($relative)){throw 'Entree ZIP en double.'};$seen[$relative]=$true
    $path=[IO.Path]::GetFullPath((Join-Path $stage $relative))
    if(!$path.StartsWith($stage+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Chemin ZIP hors dossier.'}
    $total+=$entry.Length;if($total -gt 512MB){throw 'Progression trop volumineuse.'}
    if($name.EndsWith('/')){Ensure-Dir $path;continue}
    if($parts.Count -lt 2){throw 'Fichier ZIP hors progression.'}
    Ensure-Dir (Split-Path -Parent $path)
    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$path,$false)
   }
  }finally{$arc.Dispose()}
  Copy-V606Progress $stage $destination $replace
 }finally{if(Test-Path -LiteralPath $stage){Remove-Item -LiteralPath $stage -Recurse -Force}}
}
function Initialize-V608Share {
 $c=$hubView.FindName('V608Preset')
 $c.Add_SelectionChanged({
  $i=$hubView.FindName('V608Preset').SelectedIndex
  ($hubView.FindName('V608Apply')).IsEnabled=($i -ge 0 -and $script:hubId -ne 'bogdy' -and !$script:hubBusy -and !$script:job)
  if($i -ge 0 -and $i -lt $script:v608Presets.Count){($hubView.FindName('V608PresetHint')).Text=$script:v608Presets[$i].hint}
 })
 $hubView.FindName('V608Apply').Add_Click({try{$i=$hubView.FindName('V608Preset').SelectedIndex;if($i -ge 0){Invoke-V608Preset $script:v608Presets[$i]}}catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Publisher').Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Game').Add_Click({try{
  if($script:hubBusy -or $script:job){return}
  $hubUI.Browse.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
  ($hubView.FindName('V608GameState')).Text=if(Test-Path -LiteralPath $hubUI.GamePath.Text -PathType Leaf){'Installation locale selectionnee. Verifie la compatibilite du moteur.'}else{'Aucune installation valide selectionnee.'}
 }catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608LarpGraphics').Add_Click({if($script:hubBusy -or $script:job){return};if(Test-Path -LiteralPath (Join-Path $Base 'Larp\bin\larp.exe') -PathType Leaf){Save-EnginePrefs;$script:hubId='larp';Load-EnginePrefs;Save-Prefs;Open-Legacy 'Profiles'}else{Enter-Engine 'larp'}})
 $hubView.FindName('V608BogdyInfo').Add_Click({if($script:hubBusy -or $script:job){return};[void][Windows.MessageBox]::Show($win,'Bogdy : Radeon requise. Utilise ses reglages natifs et commence par les valeurs par defaut. Aucun profil automatique valide.','Profils Bogdy','OK','Information')})
 $hubView.FindName('V608Export').Add_Click({try{
  if($script:hubBusy -or $script:job){return};$id=@('larp','minixs','amd','vodka')[$hubView.FindName('V608SaveEngine').SelectedIndex]
  $source=Get-V606SaveRoot $id
  if(!(Confirm 'Ferme le jeu avant de continuer. Ce ZIP contient les donnees de progression, potentiellement personnelles. Partage-le uniquement avec ton collegue. Continuer ?')){return}
  $d=New-Object Microsoft.Win32.SaveFileDialog;$d.Filter='Progression ZIP (*.zip)|*.zip';$d.FileName='VI-Progression-'+$id+'-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.zip'
  if($d.ShowDialog($win)){Export-V608Progress $source $d.FileName;($hubView.FindName('V608SaveStatus')).Text='ZIP verifie et cree : '+$d.FileName}
 }catch{Show-Error $_.Exception.Message}})
 $hubView.FindName('V608Import').Add_Click({try{
  if($script:hubBusy -or $script:job){return};$id=@('larp','minixs','amd','vodka')[$hubView.FindName('V608SaveEngine').SelectedIndex]
  $dest=Get-V606SaveRoot $id;$d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Progression ZIP (*.zip)|*.zip'
  if(!$d.ShowDialog($win)){return}
  if(!(Confirm 'Ferme le jeu. Importe uniquement une progression autorisee, compatible avec ce moteur. Une ancienne progression sera sauvegardee avant remplacement. Continuer ?')){return}
  Import-V608Progress $d.FileName $dest $true;Update-UI;($hubView.FindName('V608SaveStatus')).Text='Import termine ; progression precedente conservee dans le dossier du moteur.'
 }catch{Show-Error $_.Exception.Message}})
}
Initialize-V608Share

# V59.0.9: safe share cards and notification dashboard.
function Convert-V609Profile([string]$json){
 if([Text.Encoding]::UTF8.GetByteCount($json) -gt 4096){throw 'Profil trop volumineux.'}
 $o=ConvertFrom-Json -InputObject $json -ErrorAction Stop
 if($o -is [array] -or $null -eq $o -or $o.schema -ne 1 -or $o.kind -cne 'vistudio-profile'){throw 'Format de profil inconnu.'}
 foreach($prop in $o.PSObject.Properties.Name){if($prop -cnotin 'schema','kind','engine','console','profile'){throw 'Champ non autorise.'}}
 if($o.engine -cnotin 'minixs','amd','vodka' -or $o.console -cnotin 'Series S','Series X'){throw 'Moteur ou mode non pris en charge.'}
 if($o.engine -eq 'minixs' -and $o.profile -cnotin 'Cinema','Ultra HD','Smart Quality','Equilibre','Action','Auto Intelligence'){throw 'Profil MiniXS inconnu.'}
 if($o.engine -ne 'minixs' -and $o.profile){throw 'Profil natif non portable.'}
 return [pscustomobject]@{schema=1;kind='vistudio-profile';engine=[string]$o.engine;console=[string]$o.console;profile=if($o.engine -eq 'minixs'){[string]$o.profile}else{''}}
}
function New-V609Profile([string]$id,[string]$console,[string]$profile){
 if($id -ne 'minixs'){$profile=''}
 $json=[ordered]@{schema=1;kind='vistudio-profile';engine=$id;console=$console;profile=$profile}|ConvertTo-Json -Compress
 return (Convert-V609Profile $json)
}
function Get-V609CurrentProfile([string]$id){
 Save-EnginePrefs
 $v=$script:hubEnginePrefs[$id]
 if(!$v){throw 'Ouvre le moteur et choisis ses reglages avant de partager.'}
 return New-V609Profile $id ([string]$v.console) ([string]$v.profile)
}
function Show-V609Share {
 if($script:hubBusy -or $script:job){return}
 $id=$script:hubId
 if($id -notin 'minixs','amd','vodka'){throw 'Les reglages natifs de LarpCity et Bogdy ne sont pas encore portables. Partage uniquement les profils launcher MiniXS, AMD ou Vodka.'}
 $o=Get-V609CurrentProfile $id
 $d=New-Object Microsoft.Win32.SaveFileDialog;$d.Filter='Profil VIStudio (*.json)|*.json';$d.FileName='VI-Profil-'+$id+'.json'
 if($d.ShowDialog($win)){[IO.File]::WriteAllText($d.FileName,($o|ConvertTo-Json),[Text.UTF8Encoding]::new($false));$hubUI.Status.Text=(Get-VIText 'Profil exporte')}
}
function Import-V609Profile($o){
 if($script:hubBusy -or $script:job){return}
 Assert-Idle
 if(!(Confirm ('Appliquer le profil '+$o.engine+' / '+$o.console+' '+$o.profile+' ? Les mods, fichiers du jeu et sauvegardes ne sont pas modifies.'))){return}
 Save-EnginePrefs
 $prior=$script:hubEnginePrefs[$o.engine]
 $script:hubEnginePrefs[$o.engine]=[ordered]@{profile=if($o.profile){$o.profile}else{'Smart Quality'};console=$o.console;scene=if($prior -and $prior.scene){$prior.scene}else{'Ville - parcours A'};mod=if($prior){[bool]$prior.mod}else{$false}}
 $script:hubId=$o.engine;Load-EnginePrefs;Save-Prefs;$script:hubWorkspace=$true;Update-UI;Select-Tab 'Play'
 $hubUI.Status.Text=(Get-VIText 'Profil importe. Verifie la compatibilite avec ton PC.')
}
function Show-V609Import {
 if($script:hubBusy -or $script:job){return}
 $d=New-Object Microsoft.Win32.OpenFileDialog;$d.Filter='Profil VIStudio (*.json)|*.json'
 if($d.ShowDialog($win)){if((Get-Item -LiteralPath $d.FileName).Length -gt 4096){throw 'Profil trop volumineux.'};Import-V609Profile (Convert-V609Profile ([IO.File]::ReadAllText($d.FileName)))}
}
function Get-V609Updates($releases,$health){
 $result=@()
 foreach($id in 'vodka','larp','minixs','amd','bogdy'){
  $h=$health[$id];$r=$releases|Where-Object {$_.id -eq $id}|Select-Object -First 1
  if($h -and $h.installed -and $r -and (Version-Rank $h.version) -and (Version-Rank $r.stable) -gt (Version-Rank $h.version)){$result+=("$id : "+$h.version+' -> '+$r.stable)}
 }
 $mod=$releases|Where-Object {$_.id -eq 'mod'}|Select-Object -First 1
 if($mod){foreach($id in 'minixs','amd'){
  if($health[$id] -and $health[$id].installed){try{$m=Get-EngineModStatus $id;if($m -and $m.present -and (Version-Rank $m.version) -and (Version-Rank $mod.stable) -gt (Version-Rank $m.version)){$result+=("Menyoo ($id) : "+$m.version+' -> '+$mod.stable)}}catch{}}
 }}
 return $result
}

function Show-V614UpdateNotice($items,[string]$version){
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="650" Height="520" MinHeight="440" Background="#111720" Foreground="#EDF2F9" WindowStyle="None" WindowStartupLocation="CenterOwner" FontFamily="Segoe UI" FontSize="14"><Window.Resources><Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="TextWrapping" Value="Wrap"/></Style><Style TargetType="Button"><Setter Property="Foreground" Value="#EFF5FA"/><Setter Property="Background" Value="#382641"/><Setter Property="Padding" Value="15,10"/><Setter Property="Margin" Value="0,0,8,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".83"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#2B1E39"/><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="BorderBrush" Value="#62446B"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style></Window.Resources><Grid Margin="25"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><DockPanel><Button x:Name="LaterTop" Content="✕" DockPanel.Dock="Right" Padding="12,7"/><StackPanel><TextBlock Text="VI STUDIO  /  UPDATE CENTER" Foreground="#91E2D1" FontSize="11" FontWeight="Bold"/><TextBlock Text="De nouvelles versions sont disponibles" FontSize="25" FontWeight="Bold" Margin="0,6,0,0"/><TextBlock Text="Choisis ce que tu souhaites mettre à jour." Foreground="#A5B8C9" Margin="0,6,0,14"/></StackPanel></DockPanel><ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto"><StackPanel><Border x:Name="AppPanel" Background="#233B44" CornerRadius="13" Padding="16" Margin="0,0,0,9"><StackPanel><TextBlock Text="APPLICATION" Foreground="#A1E2D6" FontWeight="Bold" FontSize="11"/><TextBlock x:Name="AppVersion" FontSize="22" FontWeight="SemiBold" Margin="0,5"/><Button x:Name="App" Content="Installer VIStudio" Background="#346F66" HorizontalAlignment="Left"/></StackPanel></Border><Border x:Name="EnginePanel" Background="#243344" CornerRadius="13" Padding="16" Margin="0,0,0,9"><StackPanel><TextBlock Text="MOTEURS" Foreground="#ADCFF1" FontWeight="Bold"/><TextBlock x:Name="EngineList" Margin="0,6"/></StackPanel></Border><Border x:Name="ModPanel" Background="#302B43" CornerRadius="13" Padding="16"><StackPanel><TextBlock Text="MODS" Foreground="#D4B9F4" FontWeight="Bold"/><TextBlock x:Name="ModList" Margin="0,6"/></StackPanel></Border></StackPanel></ScrollViewer><WrapPanel Grid.Row="2" HorizontalAlignment="Right" Margin="0,12,0,0"><Button x:Name="Details" Content="Voir la bibliothèque" Background="#346F66"/><Button x:Name="Later" Content="Plus tard"/></WrapPanel></Grid></Window>
'@))
 $d.Owner=$win;$choice=@{value='later'}
 $eng=@($items|Where-Object {$_ -notmatch '^Menyoo'});$mods=@($items|Where-Object {$_ -match '^Menyoo'})
 $d.FindName('AppPanel').Visibility=if($version){'Visible'}else{'Collapsed'};$d.FindName('AppVersion').Text='VIStudio V'+$version
 $d.FindName('EnginePanel').Visibility=if($eng.Count){'Visible'}else{'Collapsed'};$d.FindName('EngineList').Text=$eng -join [Environment]::NewLine
 $d.FindName('ModPanel').Visibility=if($mods.Count){'Visible'}else{'Collapsed'};$d.FindName('ModList').Text=$mods -join [Environment]::NewLine
 $d.FindName('App').Add_Click({$choice.value='app';$d.Close()});$d.FindName('Details').Add_Click({$choice.value='details';$d.Close()})
 foreach($n in 'Later','LaterTop'){$d.FindName($n).Add_Click({$d.Close()})}
 $script:v614NoticeOpen=$true;try{[void]$d.ShowDialog()}finally{$script:v614NoticeOpen=$false}
 if($choice.value -eq 'app'){Open-V58Updates}elseif($choice.value -eq 'details'){Show-Library}
}

function Update-V609Dashboard($releases){
 $banner=$hubView.FindName('V609Alert');if(!$banner -or !$script:hubHealth){return}
 $items=@(Get-V609Updates $releases $script:hubHealth)
 $all=@($items);if($script:v607Available){$all=@('VIStudio V'+$script:v607Available)+$all}
 ($hubView.FindName('V609Installed')).Text=[string]@($script:hubHealth.Values|Where-Object {$_.installed}).Count
 ($hubView.FindName('V609Ready')).Text=[string]@($script:hubHealth.Values|Where-Object {$_.ready}).Count
 ($hubView.FindName('V609Count')).Text=if($script:v607Available -or $releases){[string]$all.Count}else{'—'}
 ($hubView.FindName('V609UpdateDetail')).Text=if($all.Count){'Versions detectees'}elseif($releases){'Selon le dernier controle'}else{'Versions non verifiees'}
 ($hubView.FindName('V609AlertText')).Text=$all -join '  ·  '
 ($hubView.FindName('V609InstallApp')).Visibility=if($script:v607Available){'Visible'}else{'Collapsed'}
 ($hubView.FindName('V609UpdateEngines')).Visibility=if($items.Count){'Visible'}else{'Collapsed'}
 $key=$all -join '|';$script:v609UpdateKey=$key
 $banner.Visibility=if($all.Count -and $key -ne $script:v609Dismissed){'Visible'}else{'Collapsed'}
 if(!$SelfTest -and $all.Count -and $key -ne $script:v609Notified -and !$script:hubBusy -and !$script:job -and !$script:viUpdateProcess -and $win.IsVisible -and !$script:v609ChatOpen -and !$script:v614GuideOpen -and !$script:v614NoticeOpen -and !$script:v6010AdminOpen -and !$script:v614PreviewOwner){
  $script:v609Notified=$key
  Show-V614UpdateNotice $items $script:v607Available
 }
}
function Get-V609CommunityUrl([string]$text){
 $u=$null
 if(![Uri]::TryCreate($text,[UriKind]::Absolute,[ref]$u) -or $u.Scheme -cne 'https' -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -ne '/'){throw 'Adresse HTTPS racine du serveur requise.'}
 return $u.AbsoluteUri.TrimEnd('/')
}

# V6010: full community lounge, local Windows-bound admin device and server-verified session.
function Get-V6010DevicePath {
 Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'VIStudio-Admin\device.bin'
}
function Get-V6010Device([bool]$create=$false){
 Add-Type -AssemblyName System.Security
 $path=Get-V6010DevicePath
 if(!(Test-Path -LiteralPath $path -PathType Leaf)){
  if(!$create){return}
  $dir=Split-Path -Parent $path;Ensure-Dir $dir;Assert-V608SavePath $dir
  $b=New-Object byte[] 32;$rng=[Security.Cryptography.RandomNumberGenerator]::Create()
  try{$rng.GetBytes($b)}finally{$rng.Dispose()}
  $secret=([BitConverter]::ToString($b)).Replace('-','').ToLowerInvariant()
  $encrypted=[Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($secret),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
  $fs=[IO.File]::Open($path,[IO.FileMode]::CreateNew);try{$fs.Write($encrypted,0,$encrypted.Length)}finally{$fs.Dispose()}
 }
 Assert-V608SavePath (Split-Path -Parent $path)
 $f=Get-Item -LiteralPath $path -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Cle locale invalide.'}
 $plain=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($path),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
 try{$value=[Text.Encoding]::UTF8.GetString($plain);if($value -cnotmatch '^[a-f0-9]{64}$'){throw 'Cle locale invalide.'};return $value}finally{[Array]::Clear($plain,0,$plain.Length)}
}
function Get-V6010DeviceHash([string]$secret){
 $sha=[Security.Cryptography.SHA256]::Create();try{return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($secret)))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
function Invoke-V6010Api([string]$url,[string]$path,[string]$token,[string]$method='GET',$data=$null){
 $args=@{Uri=((Get-V609CommunityUrl $url)+$path);Method=$method;TimeoutSec=5;MaximumRedirection=0;ErrorAction='Stop'}
 if($token){$args.Headers=@{Authorization=('Bearer '+$token)}}
 if($null -ne $data){$args.ContentType='application/json; charset=utf-8';$args.Body=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Compress))}
 Invoke-RestMethod @args
}
function Sync-V611AdminButton {
 $exists=($script:v613AdminKnown -or (Test-Path -LiteralPath (Get-V6010DevicePath) -PathType Leaf))
 if($script:v612ChromeBar){$top=$script:v612ChromeBar.FindName('AdminTop');if($top){$top.Visibility=if($exists){'Visible'}else{'Collapsed'}}}
 $button=$hubView.FindName('V611Admin');if($button){$button.Visibility=if($exists){'Visible'}else{'Collapsed'}}
 if($script:v611NativeAdmin){$script:v611NativeAdmin.Visibility=if($exists){'Visible'}else{'Collapsed'}}
}

# V59.0.13 fixed project; public key is NOT a credential for privileged access.
function Get-V613Project { 'https://xteacriwezjievvxikuy.supabase.co' }
function Get-V613PublicKey { 'sb_publishable_3QQjlp7dmBh5PRqzEhFosg_9gqjgNnk' }
function Invoke-V613Rest([string]$path,[string]$token,[string]$method='GET',$data=$null){
 if($path -notmatch '^/(auth/v1/|rest/v1/)'){throw 'Route Supabase invalide.'}
 $headers=@{apikey=(Get-V613PublicKey)}
 if($token){$headers.Authorization='Bearer '+$token}
 $args=@{Uri=((Get-V613Project)+$path);Method=$method;Headers=$headers;TimeoutSec=10;MaximumRedirection=0;ErrorAction='Stop'}
 if($null -ne $data){$args.ContentType='application/json; charset=utf-8';$args.Body=[Text.Encoding]::UTF8.GetBytes(($data|ConvertTo-Json -Depth 8 -Compress))}
 Invoke-RestMethod @args
}
function Invoke-V613Admin([string]$path,[string]$token,$data=$null){
 $device=''
 try{
  if($path -eq '/v1/admin/state'){return Invoke-V613Rest '/rest/v1/rpc/vi_admin_state' $token 'POST' @{p_device=$device}}
  if($path -eq '/v1/admin/logout'){return Invoke-V613Rest '/auth/v1/logout?scope=local' $token 'POST'}
  $action='';$payload=$data
  switch -Regex ($path){
   '^/v1/admin/catalog$' {$action='publish';break}
   '^/v1/admin/messages/([a-f0-9-]{36})$' {$action='delete_message';$payload=@{id=$Matches[1]};break}
   '^/v1/admin/catalog/([a-f0-9-]{36})$' {$action='delete_catalog';$payload=@{id=$Matches[1]};break}
   '^/v1/admin/members/([a-f0-9-]{36})$' {$action='block';$payload=@{id=$Matches[1];blocked=[bool]$data.blocked};break}
   default {throw 'Action inconnue.'}
  }
  return Invoke-V613Rest '/rest/v1/rpc/vi_admin_action' $token 'POST' @{p_device=$device;p_action=$action;p_data=$payload}
 }finally{$device=$null}
}


# Temporary owner tool. Only creates a local reviewable staging directory; never uploads or compiles.
function Get-V617PackageFiles([string]$source){
 $base=(Get-Item -LiteralPath $source -Force).FullName.TrimEnd('\')
 $required=@('VI Studio.exe','LARP-Studio.ps1','VI Studio\core.ps1','VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\Update-Studio.ps1','VI Studio\v58\Update-Core.ps1','VI Studio\v58\version.txt')
 $list=New-Object 'System.Collections.Generic.List[string]'
 $skipped=New-Object 'System.Collections.Generic.List[string]'
 $dirs=New-Object 'System.Collections.Generic.Queue[string]';$dirs.Enqueue($base)
 $deny='(?i)(^|\\)(saves?|storage|data|cache|logs?|operations|sessions?|credentials|secrets|\.git|\.env|Larp|engines|versions|mods|backups?|temp|tmp|downloads?|runtime|runtimes|game|games)(\\|$)|(^|\\)VI58-backup-|game-dir|studio\.json|settings\.json|prefs\.json|game_scarlett|password|token|secret|credential|device\.bin|guest-session|\.torrent$|\.magnet$'
 while($dirs.Count){
  $dir=$dirs.Dequeue()
  foreach($item in Get-ChildItem -LiteralPath $dir -Force){
   $rel=$item.FullName.Substring($base.Length+1)
   if($item.Attributes -band [IO.FileAttributes]::ReparsePoint -or $rel -match $deny -or $item.Name.StartsWith('.')){continue}
   if($item.PSIsContainer){
    if($rel -match '^(VI Studio|assets|resources|icons|images)(\\|$)'){$dirs.Enqueue($item.FullName)}
    continue
   }
   if($rel -match '[:{}";*?]' -or $item.Length -gt 20MB){$skipped.Add($rel);continue}
   $ext=$item.Extension.ToLowerInvariant()
   $allowed=$rel -in $required -or (
    ($rel -match '^(VI Studio|assets|resources|icons|images)\\') -and
    $ext -in '.ps1','.psm1','.psd1','.xaml','.cs','.inc','.cmd','.bat','.ico','.png','.jpg','.jpeg','.webp','.svg','.ttf','.otf','.md','.txt' -and
    ($ext -notin '.txt','.md' -or $item.Name -match '^(version|readme|license|licence|notice|guide)[._-]'))
   if(!$allowed){$skipped.Add($rel);continue}
   # Detect common credential assignments in text, without recording contents in the report.
   if($ext -in '.ps1','.psm1','.psd1','.cmd','.bat','.txt','.md','.xaml','.cs','.inc'){
    $raw=[IO.File]::ReadAllText($item.FullName)
    if($raw -match '(?i)sb_secret_[a-z0-9_-]+|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|(?m)^\s*[^#\r\n]*(?:password|service_role|api[_-]?secret)\s*[:=]\s*["''][^$"''\r\n]{8,}["'']'){$skipped.Add($rel);continue}
   }
   $list.Add($rel)
   if($list.Count -gt 10000){throw 'Trop de fichiers candidats.'}
  }
 }
 foreach($n in $required){if($n -cnotin $list){throw ('Fichier obligatoire absent ou exclu : '+$n)}}
 return [pscustomobject]@{files=@($list.ToArray()|Sort-Object);skipped=@($skipped.ToArray()|Sort-Object)}
}
function Export-V617Package([string]$source,[string]$destination){
 Add-Type -AssemblyName System.Drawing
 $source=(Get-Item -LiteralPath $source -Force).FullName.TrimEnd('\')
 $parent=Get-Item -LiteralPath $destination -Force
 if(!$parent.PSIsContainer){throw 'Dossier de sortie invalide.'}
 foreach($dir in @((Get-Item -LiteralPath $source),$parent)){while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien de dossier interdit.'};$dir=$dir.Parent}}
 if($parent.FullName.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or $parent.FullName -ieq $source){throw 'Choisis un dossier en dehors du launcher.'}
 $ver=(Get-Content -LiteralPath (Join-Path $source 'VI Studio\v58\version.txt') -Raw).Trim()
 if($ver -ne '59.0.22'){throw 'Version locale incorrecte : installe V59.0.22.'}
 $inventory=Get-V617PackageFiles $source
 $target=Join-Path $parent.FullName ('VIStudio-Kit-59.0.22-'+[guid]::NewGuid().ToString('N').Substring(0,8))
 $stage=Join-Path $target 'launcher';[void][IO.Directory]::CreateDirectory($stage)
 try{
  foreach($rel in $inventory.files){
   $from=Join-Path $source $rel;$to=Join-Path $stage $rel
   $f=Get-Item -LiteralPath $from -Force;if($f.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien interdit.'}
   $dir=$f.Directory;while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Lien interdit.'};$dir=$dir.Parent}
   [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
   if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw 'Fichier modifie pendant la copie.'}
  }
  $inventory.files|Set-Content -LiteralPath (Join-Path $target 'Launcher-files.txt') -Encoding UTF8
  @('Fichiers non inclus automatiquement (liste de candidats a examiner).','Completer le dossier launcher et le manifeste si une dependance autorisee manque.','Ne pas ajouter jeu, moteur, sauvegarde, secret, session ou archive.')+@($inventory.skipped)|Set-Content -LiteralPath (Join-Path $target 'A-VERIFIER.txt') -Encoding UTF8
  $ico=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'));if(!$ico){throw 'Icone originale absente.'}
  $stream=[IO.File]::Create((Join-Path $target 'VIStudio.ico'));try{$ico.Save($stream)}finally{$stream.Dispose();$ico.Dispose()}
  $rows=@(foreach($rel in $inventory.files){$dir=Split-Path -Parent $rel;$dest=if($dir){'{app}\'+$dir}else{'{app}'};'Source: "launcher\'+$rel+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'})
  $iss=@('[Setup]','AppId={{D2852478-DA51-41BA-B76A-187E008CD608}','AppName=VIStudio','AppVersion=59.0.22','DefaultDirName={localappdata}\Programs\VIStudio','DefaultGroupName=VIStudio','PrivilegesRequired=lowest','WizardStyle=modern','Compression=lzma2','SolidCompression=yes','SetupIconFile=VIStudio.ico','UninstallDisplayIcon={app}\VI Studio.exe','OutputDir=output','OutputBaseFilename=VIStudio-Setup','[Languages]','Name: "french"; MessagesFile: "compiler:Languages\French.isl"','[Files]')+$rows+@('[Icons]','Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"','Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"','[Run]','Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent')
  [IO.File]::WriteAllLines((Join-Path $target 'VIStudio.iss'),[string[]]$iss,[Text.UTF8Encoding]::new($true))
  $builder=@'
# Windows PowerShell 5.1; Inno Setup 6 must already be installed.
[CmdletBinding()]
param(
 [Parameter(Mandatory=$true)][string]$LauncherSource,
 [Parameter(Mandatory=$true)][string]$Manifest,
 [Parameter(Mandatory=$true)][string]$OutputZip,
 [string]$ProgressionZip,
 [string]$Compiler,
 [switch]$PublicDistribution
)
$ErrorActionPreference='Stop'
if($PublicDistribution -and $ProgressionZip){throw 'Public package cannot contain private saves.'}
Add-Type -AssemblyName System.Drawing,System.IO.Compression.FileSystem,System.IO.Compression
function Assert-NoLink([string]$p){
 $item=Get-Item -LiteralPath $p -Force
 if($item.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}
 $dir=if($item.PSIsContainer){$item}else{$item.Directory}
 while($dir){if($dir.Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $($dir.FullName)"};$dir=$dir.Parent}
}
$source=(Get-Item -LiteralPath $LauncherSource).FullName.TrimEnd('\')
if(!(Test-Path -LiteralPath $source -PathType Container)){throw 'Dossier launcher invalide.'}
Assert-NoLink $source
if($PublicDistribution){$v=Join-Path $source 'VI Studio\v58\version.txt';if(!(Test-Path -LiteralPath $v -PathType Leaf) -or (Get-Content -LiteralPath $v -Raw).Trim() -ne '59.0.22'){throw 'Update the clean launcher to 59.0.22 before packaging.'}}
$output=[IO.Path]::GetFullPath($OutputZip)
if([IO.Path]::GetExtension($output) -ine '.zip' -or (Test-Path -LiteralPath $output)){throw 'Choisis un nouveau fichier ZIP.'}
Assert-NoLink (Split-Path -Parent $output)
if(!$Compiler){
 $candidates=@()
 foreach($dir in @([Environment]::GetEnvironmentVariable('ProgramFiles(x86)'),$env:ProgramFiles)){if($dir){$candidates+=Join-Path $dir 'Inno Setup 6\ISCC.exe'}}
 $Compiler=$candidates|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf}|Select-Object -First 1
}
if(!$Compiler -or !(Test-Path -LiteralPath $Compiler -PathType Leaf)){throw 'Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php, puis relance.'}
# Explicit manifest of reviewed, redistributable files only. No recursive copy of an installation.
$paths=@(Get-Content -LiteralPath $Manifest -Encoding UTF8|ForEach-Object {$_.Trim()}|Where-Object {$_ -and !$_.StartsWith('#')})
if(!$paths.Count -or $paths.Count -gt 10000){throw 'Manifeste vide ou trop grand.'}
if('VI Studio.exe' -cnotin $paths -or 'LARP-Studio.ps1' -cnotin $paths -or 'VI Studio\core.ps1' -cnotin $paths){throw 'Launcher complet manquant : VI Studio.exe, LARP-Studio.ps1 et VI Studio\core.ps1 requis.'}
if($PublicDistribution -and 'VI Studio\v58\version.txt' -cnotin $paths){throw 'Version file missing from public manifest.'}
$work=Join-Path ([IO.Path]::GetTempPath()) ('VI-setup-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$tempZip=$output+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
try{
 $stage=Join-Path $work 'launcher';$pack=Join-Path $work 'package'
 [void][IO.Directory]::CreateDirectory($stage);[void][IO.Directory]::CreateDirectory($pack)
 $seen=@{};$rows=New-Object 'System.Collections.Generic.List[string]'
 foreach($relative in $paths){
  if([IO.Path]::IsPathRooted($relative) -or $relative.Contains('/') -or $relative -match '[:{}";*?]' -or $relative -match '(^|\\)(\.{1,2}|)(\\|$)'){throw "Chemin non autorise : $relative"}
  if($relative -match '(?i)(^|\\)(saves|storage|data|cache|logs?|operations|sessions|credentials|secrets|\.git|\.env|Larp|engines|versions|mods)(\\|$)' -or $relative -match '(?i)(game-dir\.txt|studio\.json|settings\.json|prefs\.json|game_scarlett|\.torrent$|\.magnet$|\.rpf$|\.zip$|\.7z$|\.rar$|\.key$|\.pfx$)'){throw "Donnee personnelle, jeu, runtime ou archive exclus : $relative"}
  if($seen.ContainsKey($relative)){throw "Doublon : $relative"};$seen[$relative]=$true
  $from=[IO.Path]::GetFullPath((Join-Path $source $relative))
  if(!$from.StartsWith($source+'\',[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath $from -PathType Leaf)){throw "Fichier absent : $relative"}
  Assert-NoLink $from
  $to=Join-Path $stage $relative;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $to));Copy-Item -LiteralPath $from -Destination $to
  if((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash){throw "Copie incorrecte : $relative"}
  $parent=Split-Path -Parent $relative
  $dest=if($parent){'{app}\'+$parent}else{'{app}'}
  $rows.Add(('Source: "'+$to.Replace('{','{{')+'"; DestDir: "'+$dest+'"; Flags: ignoreversion'))
 }
 $iconFile=Join-Path $work 'VIStudio.ico'
 $icon=[Drawing.Icon]::ExtractAssociatedIcon((Join-Path $stage 'VI Studio.exe'))
 if(!$icon){throw 'Icone originale introuvable.'}
 $stream=[IO.File]::Create($iconFile);try{$icon.Save($stream)}finally{$stream.Dispose();$icon.Dispose()}
 $iss=Join-Path $work 'VIStudio.iss'
 $setup=@(
  '[Setup]',
  'AppId={{D2852478-DA51-41BA-B76A-187E008CD608}',
  'AppName=VIStudio',
  'AppVersion=59.0.22',
  'DefaultDirName={localappdata}\Programs\VIStudio',
  'DefaultGroupName=VIStudio',
  'PrivilegesRequired=lowest',
  'DisableProgramGroupPage=yes',
  'WizardStyle=modern',
  'Compression=lzma2',
  'SolidCompression=yes',
  'CloseApplications=yes',
  'RestartApplications=no',
  'UninstallDisplayIcon={app}\VI Studio.exe',
  ('SetupIconFile='+$iconFile),
  ('OutputDir='+$pack),
  'OutputBaseFilename=VIStudio-Setup',
  '[Languages]',
  'Name: "french"; MessagesFile: "compiler:Languages\French.isl"',
  '[Tasks]',
  'Name: "desktopicon"; Description: "Creer un raccourci sur le Bureau"; Flags: unchecked',
  '[Files]'
 )+@($rows.ToArray())+@(
  '[Icons]',
  'Name: "{autoprograms}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"',
  'Name: "{autodesktop}\VIStudio"; Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Tasks: desktopicon',
  '[Run]',
  'Filename: "{app}\VI Studio.exe"; WorkingDir: "{app}"; Description: "Ouvrir VIStudio"; Flags: nowait postinstall skipifsilent'
 )
 [IO.File]::WriteAllLines($iss,[string[]]$setup,[Text.UTF8Encoding]::new($true))
 & $Compiler $iss
 if($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Compilation Inno Setup echouee.'}
 @('VIStudio - Installation Windows','1. Extrais le ZIP.','2. Lance VIStudio-Setup.exe. Ce logiciel n''est pas signe tant qu''un certificat editeur n''est pas fourni.','3. Ouvre VIStudio puis choisis une copie autorisee et compatible du jeu.','4. Si VI-Progression.zip est present, ferme le jeu, choisis le moteur compatible et utilise Importer un ZIP dans le launcher.','5. Ne publie pas la progression privee. Aucun jeu ni moteur tiers inclus.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
 if($ProgressionZip){
  Assert-NoLink $ProgressionZip
  $arc=[IO.Compression.ZipFile]::OpenRead((Get-Item -LiteralPath $ProgressionZip).FullName)
  try{
   if(!$arc.Entries.Count -or @($arc.Entries|Where-Object {$_.FullName -cnotmatch '^(saves|storage)/' -or $_.FullName -match '(^|/)\.\.(/|$)|[:\\]'}).Count){throw 'Utilise un ZIP exporte depuis VIStudio.'}
  }finally{$arc.Dispose()}
  Copy-Item -LiteralPath $ProgressionZip -Destination (Join-Path $pack 'VI-Progression.zip')
 }
 if($PublicDistribution){
  @('VIStudio - Guide rapide','1. Extrais le ZIP dans un dossier de ton choix.','2. Verifie SHA256.txt et analyse VIStudio-Setup.exe avant execution.','3. Lance le setup et ouvre VIStudio. Le logiciel est independant et non signe.','4. Dans le menu gauche, ouvre Guide d''installation. Suis les sept etapes, selectionne une copie autorisee et compatible du jeu et un moteur compatible.','5. Rejoins Community avec un pseudo.','Le jeu, les moteurs tiers et les sauvegardes ne sont pas inclus. Aucune compatibilite avec une edition officielle n''est garantie.')|Set-Content -LiteralPath (Join-Path $pack 'LIRE-MOI.txt') -Encoding UTF8
  if(!(Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) -or !(Get-Command Start-MpScan -ErrorAction SilentlyContinue)){throw 'Microsoft Defender unavailable; public package not produced.'}
  $status=Get-MpComputerStatus
  if(!$status.AntivirusEnabled -or !$status.RealTimeProtectionEnabled -or $status.AntivirusSignatureAge -gt 3){throw 'Defender inactive or signatures outdated.'}
  Start-MpScan -ScanType CustomScan -ScanPath $stage -ErrorAction Stop
  Start-MpScan -ScanType CustomScan -ScanPath $pack -ErrorAction Stop
  $hits=@(Get-MpThreatDetection -ErrorAction Stop|Where-Object {($_.Resources -join ' ') -like ('*'+$work+'*')})
  if($hits.Count -or !(Test-Path -LiteralPath (Join-Path $pack 'VIStudio-Setup.exe'))){throw 'Defender detection or missing installer; publication blocked.'}
  @('Local Microsoft Defender custom scans completed without matching detections.','UTC: '+[datetime]::UtcNow.ToString('o'),'Signature: '+$status.AntivirusSignatureVersion,'No antivirus guarantees safety. Installer unsigned unless independently signed.')|Set-Content -LiteralPath (Join-Path $pack 'SECURITY.txt') -Encoding UTF8
 }
 $hashes=Get-ChildItem -LiteralPath $pack -File|ForEach-Object { (Get-FileHash -LiteralPath $_.FullName).Hash+'  '+$_.Name }
 $hashes|Set-Content -LiteralPath (Join-Path $pack 'SHA256.txt') -Encoding ASCII
 [IO.Compression.ZipFile]::CreateFromDirectory($pack,$tempZip)
 [IO.File]::Move($tempZip,$output)
 Write-Host "ZIP cree : $output"
}finally{if(Test-Path -LiteralPath $tempZip){Remove-Item -LiteralPath $tempZip -Force};if(Test-Path -LiteralPath $work){Remove-Item -LiteralPath $work -Recurse -Force}}

'@
  [IO.File]::WriteAllText((Join-Path $target 'Build-ShareInstaller.ps1'),$builder,[Text.UTF8Encoding]::new($true))
  @('@echo off','cd /d "%~dp0"','powershell.exe -NoProfile -File "%~dp0Build-ShareInstaller.ps1" -LauncherSource "%~dp0launcher" -Manifest "%~dp0Launcher-files.txt" -OutputZip "%~dp0VIStudio-59.0.22.zip" -PublicDistribution','pause')|Set-Content -LiteralPath (Join-Path $target 'Creer-Installateur-Public.cmd') -Encoding ASCII
  @('VIStudio / Kit local V59.0.22','1. Installer Inno Setup 6 depuis https://jrsoftware.org/isinfo.php.','2. Relire Launcher-files.txt, A-VERIFIER.txt et les contenus. Le manifeste est un inventaire de candidats, pas une preuve de completude ou de droits. Ajouter uniquement les dependances redistribuables necessaires.','3. Double-cliquer Creer-Installateur-Public.cmd pour compiler, analyser avec Defender et creer le ZIP. Si tu preferes Inno manuellement, ouvrir VIStudio.iss et compiler (F9) ; cette voie ne fait PAS le scan ni le ZIP.','4. Tester sur une machine Windows propre, sans moteurs ni sauvegardes. Analyser le ZIP final. Aucun avertissement de securite ne doit etre contourne.','5. Ne partager que le ZIP final du launcher, pas le dossier de fabrication, les jeux ou torrents non autorises.','L''installateur est non signe. Aucun resultat antivirus n''est garanti avant le scan reel.')|Set-Content -LiteralPath (Join-Path $target 'GUIDE-INNO.txt') -Encoding UTF8
  return $target
 }catch{Remove-Item -LiteralPath $target -Recurse -Force -ErrorAction SilentlyContinue;throw}
}
function Show-V617Package {
 if($script:hubBusy -or $script:job -or ($script:viUpdateProcess -and !$script:viUpdateProcess.HasExited)){throw 'Termine les operations en cours.'}
 $f=New-Object Windows.Forms.FolderBrowserDialog;$f.Description='Choisir un dossier de sortie pour le kit local'
 try{if($f.ShowDialog() -ne [Windows.Forms.DialogResult]::OK){return};$dest=$f.SelectedPath}finally{$f.Dispose()}
 if(!(Confirm 'Creer un kit local a relire ? Aucun moteur, jeu ou sauvegarde ne sera inclus.')){return}
 $path=Export-V617Package $Base $dest
 if(Confirm ("Kit prepare : "+$path+[Environment]::NewLine+'Relis le manifeste et teste une installation propre. Ouvrir le dossier ?')){Open-Location $path}
}

function Show-V6010Admin {
 if($script:hubBusy -or $script:job -or $script:v6010AdminOpen -or $script:v609ChatOpen){return}
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio / Administration privee" Width="1050" Height="740" MinWidth="780" MinHeight="560" Background="#121827" Foreground="#E8EDF7" WindowStartupLocation="CenterOwner">
<Window.Resources><Style TargetType="Button"><Setter Property="Padding" Value="14,8"/><Setter Property="Margin" Value="0,3,7,3"/><Setter Property="Background" Value="#34415D"/><Setter Property="Foreground" Value="White"/><Setter Property="BorderBrush" Value="#52668A"/></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="PasswordBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TabItem"><Setter Property="Foreground" Value="#D7E1EE"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem"><Border x:Name="Tab" CornerRadius="8" Background="#202A3A" Padding="12,9" Margin="0,0,6,5"><ContentPresenter ContentSource="Header"/></Border><ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="Tab" Property="Background" Value="#385B60"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TabControl"><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabControl"><DockPanel><TabPanel IsItemsHost="True" DockPanel.Dock="Top"/><Border Background="#172131" CornerRadius="10"><ContentPresenter ContentSource="SelectedContent"/></Border></DockPanel></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ListBox"><Setter Property="Background" Value="#182333"/><Setter Property="Foreground" Value="#E2E9F3"/><Setter Property="BorderBrush" Value="#354359"/></Style><Style TargetType="ListBoxItem"><Setter Property="Foreground" Value="#E2E9F3"/><Setter Property="Padding" Value="8,6"/><Setter Property="HorizontalContentAlignment" Value="Stretch"/></Style></Window.Resources>
<Grid Margin="20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
<StackPanel><TextBlock Text="VI STUDIO   /   CONTROL ROOM" FontSize="12" Foreground="#C5B2F2" FontWeight="Bold"/><TextBlock Text="Administration privee" FontSize="29" FontWeight="Bold" Margin="0,3"/><TextBlock Text="Authentification serveur : compte administrateur Supabase autorise." TextWrapping="Wrap" Foreground="#A9BBD4"/></StackPanel>
<Border Grid.Row="1" Background="#233049" CornerRadius="12" Padding="12" Margin="0,12,0,12"><StackPanel><TextBlock Text="E-mail de ton compte Supabase"/><TextBox x:Name="Endpoint"/><TextBlock Text="Mot de passe de ton compte"/><PasswordBox x:Name="Password" Padding="8" Margin="0,3,0,5"/><WrapPanel><Button x:Name="Enroll" Content="Aperçu nouveau joueur" IsEnabled="False"/><Button x:Name="V617Package" Content="Créer mon kit installateur" IsEnabled="False" Background="#9A3973"/><Button x:Name="Login" Content="Deverrouiller" Background="#6953A1"/><Button x:Name="Logout" Content="Verrouiller"/><Button x:Name="Refresh" Content="Actualiser"/></WrapPanel><TextBlock x:Name="State" Text="Verrouille" Foreground="#A7E4D9" TextWrapping="Wrap"/></StackPanel></Border>
<TabControl Grid.Row="2" x:Name="AdminTabs" IsEnabled="False">
<TabItem Header="Moderation"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Top" Margin="0,0,0,10"><TextBlock Text="Annonce administrative"/><TextBox x:Name="AdminAnnouncement" MaxLength="2000" AcceptsReturn="True" Height="65" TextWrapping="Wrap"/><WrapPanel><Button x:Name="AdminPin" Content="Publier et épingler"/><Button x:Name="AdminUnpin" Content="Retirer l’épingle"/></WrapPanel></StackPanel><WrapPanel DockPanel.Dock="Bottom"><Button x:Name="DeleteMessage" Content="Supprimer le message selectionne"/></WrapPanel><ListBox x:Name="Messages" DisplayMemberPath="label" HorizontalContentAlignment="Stretch"/></DockPanel></TabItem>
<TabItem Header="Catalogue moteurs et mods"><DockPanel Margin="10"><StackPanel DockPanel.Dock="Bottom"><ComboBox x:Name="Kind" SelectedIndex="0"><ComboBoxItem Content="Moteur"/><ComboBoxItem Content="Mod"/></ComboBox><TextBlock Text="Titre"/><TextBox x:Name="TitleInput" MaxLength="80"/><TextBlock Text="Depot GitHub (HTTPS)"/><TextBox x:Name="Url"/><TextBlock Text="Description"/><TextBox x:Name="Description" MaxLength="500"/><WrapPanel><Button x:Name="Publish" Content="Publier dans le catalogue"/><Button x:Name="Remove" Content="Retirer la selection"/></WrapPanel></StackPanel><ListBox x:Name="Catalog" DisplayMemberPath="label"/></DockPanel></TabItem>
<TabItem Header="Membres"><DockPanel Margin="10"><WrapPanel DockPanel.Dock="Bottom"><Button x:Name="Block" Content="Bloquer"/><Button x:Name="Unblock" Content="Debloquer"/></WrapPanel><ListBox x:Name="Members" DisplayMemberPath="label"/></DockPanel></TabItem>
</TabControl></Grid></Window>
'@))
 $dialog.Owner=$win
 $c=@{};foreach($n in 'Endpoint','Password','State','AdminTabs','Messages','Catalog','Members','Kind','TitleInput','Url','Description','Enroll','V617Package','Login','Logout','Refresh','AdminAnnouncement','AdminPin','AdminUnpin','DeleteMessage','Publish','Remove','Block','Unblock'){$c[$n]=$dialog.FindName($n)}
 $c.Endpoint.Text='';$session=@{token='';until=[datetime]::MinValue;url=''}
 $lock={$session.token='';$session.url='';$c.Password.Clear();$c.AdminTabs.IsEnabled=$false;$c.Enroll.IsEnabled=$false;$c.V617Package.IsEnabled=$false;$c.Messages.ItemsSource=$null;$c.Catalog.ItemsSource=$null;$c.Members.ItemsSource=$null;$c.State.Text=(Get-VIText 'Verrouille')}
 $refresh={try{
  if(!$session.token -or [datetime]::UtcNow -ge $session.until){& $lock;return}
  $r=Invoke-V613Admin '/v1/admin/state' $session.token
  $c.Messages.ItemsSource=@(foreach($m in @($r.messages)){if($m){[pscustomobject]@{id=$m.id;label=($m.name+' ['+$m.kind+'] '+$m.text)}}})
  $c.Catalog.ItemsSource=@(foreach($m in @($r.catalog)){if($m){[pscustomobject]@{id=$m.id;label=($m.kind+' / '+$m.title+' / '+$m.url)}}})
  $c.Members.ItemsSource=@(foreach($m in @($r.members)){if($m){[pscustomobject]@{id=$m.id;label=($m.name+$(if($m.blocked){' / bloque'}else{' / actif'}))}}})
  $c.AdminTabs.IsEnabled=$true;$c.Enroll.IsEnabled=$true;$c.V617Package.IsEnabled=$true;$script:v613AdminKnown=$true;Sync-V611AdminButton;$c.State.Text='Session autorisee / expiration apres 15 minutes'
 }catch{& $lock;$c.State.Text='Session expiree ou serveur indisponible.'}}
 $c.V617Package.Add_Click({if($session.token -and [datetime]::UtcNow -lt $session.until){try{$null=Invoke-V613Admin '/v1/admin/state' $session.token;Show-V617Package}catch{Show-Error $_.Exception.Message}}})
 $c.Enroll.Add_Click({if($session.token -and [datetime]::UtcNow -lt $session.until){try{$null=Invoke-V613Admin '/v1/admin/state' $session.token;Show-V613NewPlayerPreview}catch{& $lock}}})
 $c.Login.Add_Click({try{
  $url=Get-V613Project;$device='';if(!$c.Endpoint.Text.Trim()){throw 'E-mail requis.'}
  $pw=$c.Password.Password;if(!$pw){throw 'Mot de passe requis.'}
  try{$r=Invoke-V613Rest '/auth/v1/token?grant_type=password' '' 'POST' @{email=$c.Endpoint.Text.Trim();password=$pw};if(!$r.access_token){throw 'Connexion refusee.'};$null=Invoke-V613Admin '/v1/admin/state' ([string]$r.access_token)}finally{$c.Password.Clear();$pw=$null;$device=$null}
  if(!$r.access_token){throw 'Session refusee.'}
  $session.token=[string]$r.access_token;$session.url=$url;$session.until=[datetime]::UtcNow.AddSeconds([Math]::Min(900,[int]$r.expires_in));$script:v609Endpoint=$url;& $refresh
 }catch{& $lock;$c.State.Text='Acces refuse ou non configure : compte administrateur Supabase requis.'}})
 $c.Logout.Add_Click({try{if($session.token){$null=Invoke-V613Admin '/v1/admin/logout' $session.token}}catch{};& $lock})
 $c.Refresh.Add_Click($refresh)
 $c.AdminPin.Add_Click({try{if(!$session.token -or [datetime]::UtcNow -ge $session.until){return};if(!(Confirm 'Publier cette annonce pour tous les membres ?')){return};$null=Invoke-V613Rest '/rest/v1/rpc/vi_owner_announce' $session.token 'POST' @{p_text=$c.AdminAnnouncement.Text};$c.AdminAnnouncement.Clear();& $refresh}catch{$c.State.Text=$_.Exception.Message}})
 $c.AdminUnpin.Add_Click({try{if(!$session.token -or [datetime]::UtcNow -ge $session.until){return};$null=Invoke-V613Rest '/rest/v1/rpc/vi_owner_unpin' $session.token 'POST' @{};& $refresh}catch{$c.State.Text=$_.Exception.Message}})
 $c.DeleteMessage.Add_Click({try{$m=$c.Messages.SelectedItem;if($m -and (Confirm 'Supprimer ce message pour tous les membres ?')){$null=Invoke-V613Admin ('/v1/admin/messages/'+$m.id) $session.token;& $refresh}}catch{$c.State.Text='Action refusee ou non confirmee.'}})
 $c.Publish.Add_Click({try{if(!(Confirm 'Publier ce depot dans le catalogue recommande ? Verifie les droits et la source.')){return};$null=Invoke-V613Admin '/v1/admin/catalog' $session.token @{title=$c.TitleInput.Text;description=$c.Description.Text;url=$c.Url.Text;kind=@('engine','mod')[$c.Kind.SelectedIndex]};& $refresh}catch{$c.State.Text='Publication non confirmee. Verifie le depot et les champs.'}})
 $c.Remove.Add_Click({try{$m=$c.Catalog.SelectedItem;if($m -and (Confirm 'Retirer cette entree du catalogue ?')){$null=Invoke-V613Admin ('/v1/admin/catalog/'+$m.id) $session.token;& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $c.Block.Add_Click({try{$m=$c.Members.SelectedItem;if($m -and (Confirm 'Bloquer ce membre ?')){$null=Invoke-V613Admin ('/v1/admin/members/'+$m.id) $session.token @{blocked=$true};& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $c.Unblock.Add_Click({try{$m=$c.Members.SelectedItem;if($m){$null=Invoke-V613Admin ('/v1/admin/members/'+$m.id) $session.token @{blocked=$false};& $refresh}}catch{$c.State.Text='Action non confirmee.'}})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(5);$timer.Add_Tick({if($session.token -and [datetime]::UtcNow -ge $session.until){& $lock}});$timer.Start()
 $script:v6010AdminOpen=$true
 try{[void]$dialog.ShowDialog()}finally{$timer.Stop();try{if($session.token){$null=Invoke-V613Admin '/v1/admin/logout' $session.token}}catch{};& $lock;$script:v6010AdminOpen=$false}
}

function Initialize-V612Chrome {
 if($SelfTest -or $win.Content -isnot [Windows.Controls.Grid]){return}
 $old=$win.Content;$wrapper=$null
 try{
  $bar=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Height="42" Background="#10141D"><Grid.Resources><Style TargetType="Button"><Setter Property="Background" Value="Transparent"/><Setter Property="Foreground" Value="#D7DFEB"/><Setter Property="Width" Value="44"/><Setter Property="Height" Value="38"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Background" Value="#344054"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style></Grid.Resources><DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="AdminTop" Content="Admin" Width="62" Visibility="Collapsed" ToolTip="Mon espace administrateur"/><Button x:Name="Min" Content="&#xE921;" FontFamily="Segoe MDL2 Assets" ToolTip="Reduire"/><Button x:Name="Max" Content="&#xE922;" FontFamily="Segoe MDL2 Assets" ToolTip="Agrandir ou restaurer"/><Button x:Name="Quit" Content="&#xE8BB;" FontFamily="Segoe MDL2 Assets" ToolTip="Fermer"/></StackPanel><StackPanel Orientation="Horizontal" Margin="14,0" VerticalAlignment="Center"><Border Background="#475E77" CornerRadius="6" Padding="6,3"><TextBlock Text="VI" FontSize="13" FontWeight="Bold" Foreground="White"/></Border><TextBlock Text="VIStudio" FontSize="15" FontWeight="SemiBold" Foreground="#F1F4F9" Margin="9,0,0,0" VerticalAlignment="Center"/><TextBlock x:Name="Version" Foreground="#8999B0" FontSize="11" Margin="12,0,0,0" VerticalAlignment="Center"/></StackPanel></DockPanel></Grid>
'@))
  $bar.FindName('Version').Text=(Get-Content -LiteralPath (Join-Path $hubRoot 'v58\version.txt') -Raw).Trim()
  $wrapper=New-Object Windows.Controls.Grid;$r0=New-Object Windows.Controls.RowDefinition;$r0.Height=[Windows.GridLength]::new(42);$r1=New-Object Windows.Controls.RowDefinition;$r1.Height=[Windows.GridLength]::new(1,[Windows.GridUnitType]::Star);[void]$wrapper.RowDefinitions.Add($r0);[void]$wrapper.RowDefinitions.Add($r1)
  $win.Content=$null;[Windows.Controls.Grid]::SetRow($old,1);[void]$wrapper.Children.Add($old);[void]$wrapper.Children.Add($bar);$win.Content=$wrapper
  $chrome=New-Object Windows.Shell.WindowChrome;$chrome.CaptionHeight=42;$chrome.ResizeBorderThickness=[Windows.Thickness]::new(6);$chrome.GlassFrameThickness=[Windows.Thickness]::new(0);$chrome.CornerRadius=[Windows.CornerRadius]::new(0);$chrome.UseAeroCaptionButtons=$false
  [Windows.Shell.WindowChrome]::SetWindowChrome($win,$chrome);$win.WindowStyle='None'
  foreach($n in 'AdminTop','Min','Max','Quit'){[Windows.Shell.WindowChrome]::SetIsHitTestVisibleInChrome($bar.FindName($n),$true)}
  $bar.FindName('Min').Add_Click({$win.WindowState='Minimized'});$bar.FindName('Max').Add_Click({$win.WindowState=if($win.WindowState -eq 'Maximized'){'Normal'}else{'Maximized'}});$bar.FindName('Quit').Add_Click({$win.Close()})
  $script:v612ChromeBar=$bar;$script:v612ContentRoot=$old;$bar.FindName('AdminTop').Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}});Sync-V611AdminButton
  $win.Add_StateChanged({if($script:v612ChromeBar){$script:v612ChromeBar.FindName('Max').Content=[string][char]$(if($win.WindowState -eq 'Maximized'){0xE923}else{0xE922})}})
 }catch{try{[Windows.Shell.WindowChrome]::SetWindowChrome($win,$null);$win.WindowStyle='SingleBorderWindow';if($wrapper){$wrapper.Children.Remove($old);$win.Content=$null;$win.Content=$old}}catch{};Write-Startup ('V612 barre de titre : '+$_.Exception.Message)}
}
function Invoke-V612Mci([string]$command){
 if(!('VI612.Mci' -as [type])){
 Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
namespace VI612 {
 public static class Mci {
  [DllImport("winmm.dll",CharSet=CharSet.Unicode)] public static extern int mciSendString(string command,StringBuilder output,int size,IntPtr callback);
  [DllImport("winmm.dll",CharSet=CharSet.Unicode)] public static extern bool mciGetErrorString(int error,StringBuilder text,int size);
 }
}
'@
 }
 $buf=New-Object Text.StringBuilder 256;$code=[VI612.Mci]::mciSendString($command,$buf,256,[IntPtr]::Zero)
 if($code){$err=New-Object Text.StringBuilder 256;[void][VI612.Mci]::mciGetErrorString($code,$err,256);throw ('Micro / audio : '+$err.ToString())}
 return $buf.ToString()
}
function Start-V612Voice($voice){
 if($voice.recording){return}
 $voice.alias='vi'+[guid]::NewGuid().ToString('N');$voice.path=Join-Path ([IO.Path]::GetTempPath()) ($voice.alias+'.wav')
 try{
  $null=Invoke-V612Mci ('open new type waveaudio alias '+$voice.alias)
  $null=Invoke-V612Mci ('set '+$voice.alias+' time format milliseconds')
  $null=Invoke-V612Mci ('set '+$voice.alias+' format tag pcm channels 1 samplespersec 16000 bitspersample 16 alignment 2 bytespersec 32000')
  $null=Invoke-V612Mci ('record '+$voice.alias)
  $voice.recording=$true;$voice.started=[datetime]::UtcNow
 }catch{try{$null=Invoke-V612Mci ('close '+$voice.alias)}catch{};$voice.alias='';throw}
}
function Stop-V612Voice($voice,[bool]$keep){
 if(!$voice.recording){return}
 try{
  try{$null=Invoke-V612Mci ('stop '+$voice.alias);if($keep){$null=Invoke-V612Mci ('save '+$voice.alias+' "'+$voice.path+'"')}}finally{try{$null=Invoke-V612Mci ('close '+$voice.alias)}catch{};$voice.recording=$false;$voice.alias=''}
  if($keep){$f=Get-Item -LiteralPath $voice.path;if($f.Length -lt 45 -or $f.Length -gt 1920044){throw 'Vocal vide ou trop volumineux.'};$voice.audio=[Convert]::ToBase64String([IO.File]::ReadAllBytes($voice.path))}
 }finally{if(Test-Path -LiteralPath $voice.path){Remove-Item -LiteralPath $voice.path -Force}}
}
function Play-V612Voice($voice,[string]$audio){
 if($audio.Length -gt 2600000){throw 'Vocal trop volumineux.'}
 if($voice.player){$voice.player.Stop();$voice.player.Dispose();$voice.player=$null};if($voice.stream){$voice.stream.Dispose()}
 $bytes=[Convert]::FromBase64String($audio)
 if($bytes.Length -lt 44 -or $bytes.Length -gt 1920044 -or [Text.Encoding]::ASCII.GetString($bytes,0,4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($bytes,8,4) -ne 'WAVE'){throw 'Format audio invalide.'}
 $voice.stream=[IO.MemoryStream]::new($bytes,$false);$voice.player=[Media.SoundPlayer]::new($voice.stream);$voice.player.Load();$voice.player.Play()
}


function Get-V613GuestPath { Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'VIStudio-Community\guest-session.bin' }
function Read-V613Guest {
 try{
  Add-Type -AssemblyName System.Security
  $path=Get-V613GuestPath;if(!(Test-Path -LiteralPath $path -PathType Leaf)){return}
  Assert-V608SavePath (Split-Path -Parent $path)
  $f=Get-Item -LiteralPath $path -Force;if($f.Length -gt 16384 -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint)){return}
  $bytes=[Security.Cryptography.ProtectedData]::Unprotect([IO.File]::ReadAllBytes($path),$null,[Security.Cryptography.DataProtectionScope]::CurrentUser)
  try{$token=[Text.Encoding]::UTF8.GetString($bytes);if($token.Length -le 4096 -and $token -match '^[A-Za-z0-9._-]+$'){return $token}}finally{[Array]::Clear($bytes,0,$bytes.Length)}
 }catch{}
}
function Save-V613Guest([string]$token){
 if(!$token -or $token.Length -gt 4096 -or $token -notmatch '^[A-Za-z0-9._-]+$'){return}
 try{
  Add-Type -AssemblyName System.Security
  $path=Get-V613GuestPath;$dir=Split-Path -Parent $path;Ensure-Dir $dir;Assert-V608SavePath $dir
  if(Test-Path -LiteralPath $path){if((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){return}}
  $bytes=[Text.Encoding]::UTF8.GetBytes($token)
  try{$cipher=[Security.Cryptography.ProtectedData]::Protect($bytes,$null,[Security.Cryptography.DataProtectionScope]::CurrentUser);[IO.File]::WriteAllBytes($path,$cipher)}finally{[Array]::Clear($bytes,0,$bytes.Length)}
 }catch{}
}


function Set-V615Badge([int]$count){
 $previous=[int]$script:v615Unread
 $script:v615Unread=[Math]::Max(0,$count)
 $b=$hubView.FindName('V615Badge');$label=$hubView.FindName('V615BadgeText')
 if($b -and $label){$b.Visibility=if($count -gt 0){'Visible'}else{'Collapsed'};$label.Text=if($count -gt 99){'99+'}else{[string]$count}}
 if(!$SelfTest -and $count -gt $previous -and $b -and [Windows.SystemParameters]::ClientAreaAnimation){Animate-Workspace $b}
 if($script:v615NativeBadge -and $script:v615NativeBadgeText){$script:v615NativeBadge.Visibility=if($count -gt 0){'Visible'}else{'Collapsed'};$script:v615NativeBadgeText.Text=if($count -gt 99){'99+'}else{[string]$count}}
 if($script:v6010NativeBubble){$script:v6010NativeBubble.ToolTip=if($count){'Community : '+$count+' nouveaux messages'}else{'VIStudio Community'};$script:v6010NativeBubble.Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($count){'#F55D85'}else{'#9A3973'}))}
}
function Start-V615Badge {
 if($SelfTest){return}
 Add-Type -AssemblyName System.Net.Http
 $handler=[Net.Http.HttpClientHandler]::new();$handler.AllowAutoRedirect=$false
 $script:v615Http=[Net.Http.HttpClient]::new($handler);$script:v615Http.Timeout=[TimeSpan]::FromSeconds(10);$script:v615Http.MaxResponseContentBufferSize=1MB
 $script:v615State=@{task=$null;req=$null;op='';token='';until=[datetime]::MinValue;user='';seen=[datetime]::UtcNow;next=[datetime]::MinValue}
 $script:v615Timer=New-Object Windows.Threading.DispatcherTimer;$script:v615Timer.Interval=[TimeSpan]::FromSeconds(1)
 $script:v615Timer.Add_Tick({
  $s=$script:v615State
  if($s.task -and $s.task.IsCompleted){
   try{
    $res=$s.task.GetAwaiter().GetResult()
    try{if(!$res.IsSuccessStatusCode){throw 'Notification service unavailable'};$body=$res.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json}finally{$res.Dispose()}
    if($s.op -eq 'refresh'){
     if(!$body.access_token -or !$body.refresh_token -or !$body.user.id){throw 'Invalid session'}
     $s.token=[string]$body.access_token;$s.until=[datetime]::UtcNow.AddSeconds([int]$body.expires_in);$s.user=[string]$body.user.id
     $script:v613GuestRefresh=[string]$body.refresh_token;Save-V613Guest $script:v613GuestRefresh
    }elseif(!$script:v609ChatOpen){Set-V615Badge (@($body|Where-Object {$_ -and $_.id}).Count)}
   }catch{$s.next=[datetime]::UtcNow.AddMinutes(2)}finally{$s.req.Dispose();$s.req=$null;$s.task=$null}
  }
  if($script:v609ChatOpen -or $s.task -or [datetime]::UtcNow -lt $s.next){return}
  $s.next=[datetime]::UtcNow.AddSeconds(15)
  if(!$script:v613GuestRefresh){$script:v613GuestRefresh=Read-V613Guest}
  if(!$script:v613GuestRefresh){return}
  try{
   if(!$s.token -or [datetime]::UtcNow -ge $s.until.AddSeconds(-90)){
    $s.op='refresh';$req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Post,((Get-V613Project)+'/auth/v1/token?grant_type=refresh_token'))
    $req.Content=[Net.Http.StringContent]::new((@{refresh_token=$script:v613GuestRefresh}|ConvertTo-Json -Compress),[Text.Encoding]::UTF8,'application/json')
   }else{
    $s.op='feed';$since=[Uri]::EscapeDataString($s.seen.ToString('o'));$req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::Get,((Get-V613Project)+'/rest/v1/vi_messages?select=id&sender_id=neq.'+$s.user+'&at=gt.'+$since+'&limit=100'))
    $req.Headers.Authorization=[Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$s.token)
   }
   [void]$req.Headers.TryAddWithoutValidation('apikey',(Get-V613PublicKey));$s.req=$req;$s.task=$script:v615Http.SendAsync($req)
  }catch{if($s.req){$s.req.Dispose();$s.req=$null};$s.task=$null}
 })
 $script:v615Timer.Start();$win.Add_Closed({$script:v615Timer.Stop();$script:v615Http.Dispose()})
}

function Show-V609Chat {
 if($script:hubBusy -or $script:job -or $script:v609ChatOpen){return}
 if($script:v615State -and $script:v615State.task -and $script:v615State.op -eq 'refresh'){Set-V60UpdateStatus 'Community : synchronisation de session, réessaie dans un instant.';return}
 Add-Type -AssemblyName System.Net.Http
 $dialog=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio Community" Width="1120" Height="780" MinWidth="780" MinHeight="540" Background="#15101F" Foreground="#ECF1FA" WindowStartupLocation="CenterOwner" WindowStyle="None">
<Window.Resources>
<Style TargetType="Button"><Setter Property="Foreground" Value="#EEF2FC"/><Setter Property="Background" Value="#34223F"/><Setter Property="BorderBrush" Value="#60416D"/><Setter Property="Padding" Value="13,9"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="11" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="0" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value=".78"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value=".4"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="TextBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="PasswordBox"><Setter Property="Background" Value="#171D2A"/><Setter Property="Foreground" Value="#F3F4FC"/><Setter Property="CaretBrush" Value="#F3F4FC"/><Setter Property="BorderBrush" Value="#3C465B"/><Setter Property="Padding" Value="11,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="PasswordBox"><Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="8" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ScrollBar"><Setter Property="Width" Value="6"/><Setter Property="Background" Value="Transparent"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar"><Track x:Name="PART_Track" IsDirectionReversed="True"><Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/></Track.DecreaseRepeatButton><Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="#475569" CornerRadius="3"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb><Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/></Track.IncreaseRepeatButton></Track><ControlTemplate.Triggers><Trigger Property="Orientation" Value="Horizontal"><Setter Property="Height" Value="6"/><Setter Property="Width" Value="Auto"/><Setter TargetName="PART_Track" Property="IsDirectionReversed" Value="False"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ComboBoxItem"><Setter Property="Foreground" Value="#E5EAF3"/><Setter Property="Background" Value="#202938"/><Setter Property="Padding" Value="10,7"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem"><Border x:Name="Item" Background="{TemplateBinding Background}" Padding="{TemplateBinding Padding}" CornerRadius="5"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Item" Property="Background" Value="#394A61"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Item" Property="Background" Value="#64375D"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="ComboBox"><Setter Property="Foreground" Value="#E5EAF3"/><Setter Property="Background" Value="#171D2A"/><Setter Property="MinHeight" Value="34"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox"><Grid><ToggleButton Focusable="False" IsChecked="{Binding IsDropDownOpen,Mode=TwoWay,RelativeSource={RelativeSource TemplatedParent}}"><ToggleButton.Template><ControlTemplate TargetType="ToggleButton"><Border CornerRadius="8" Background="#171D2A" BorderBrush="#3C465B" BorderThickness="1"><TextBlock Text="⌄" Foreground="#A5B4C7" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,11,0"/></Border></ControlTemplate></ToggleButton.Template></ToggleButton><ContentPresenter Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" Margin="10,6,30,6" VerticalAlignment="Center" IsHitTestVisible="False"/><Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False"><Border Background="#202938" BorderBrush="#46546A" BorderThickness="1" CornerRadius="8" Padding="4" MinWidth="{Binding ActualWidth,RelativeSource={RelativeSource TemplatedParent}}"><ScrollViewer MaxHeight="260" HorizontalScrollBarVisibility="Disabled"><ItemsPresenter/></ScrollViewer></Border></Popup></Grid></ControlTemplate></Setter.Value></Setter></Style>
<Style TargetType="ListBoxItem"><Setter Property="HorizontalContentAlignment" Value="Stretch"/><Setter Property="Foreground" Value="#D5DFEC"/><Setter Property="Padding" Value="9,9"/><Setter Property="Margin" Value="0,0,0,3"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ListBoxItem"><Border x:Name="Row" Background="Transparent" CornerRadius="8" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#273347"/></Trigger><Trigger Property="IsSelected" Value="True"><Setter TargetName="Row" Property="Background" Value="#314454"/><Setter Property="Foreground" Value="#FFD3B3"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>

<Grid Background="#15101F" Margin="0">
<Grid.RowDefinitions><RowDefinition Height="64"/><RowDefinition Height="*"/></Grid.RowDefinitions>
<Grid.ColumnDefinitions><ColumnDefinition Width="188"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
<Border Grid.ColumnSpan="2" BorderBrush="#4A2F58" BorderThickness="0,0,0,1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,0"><GradientStop Color="#46204D" Offset="0"/><GradientStop Color="#713055" Offset=".45"/><GradientStop Color="#25203F" Offset="1"/></LinearGradientBrush></Border.Background><DockPanel Margin="16,0">
<StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center"><Button x:Name="ConnectionToggle" Content="&#xE713;" FontFamily="Segoe MDL2 Assets" ToolTip="Paramètres du salon" Padding="12,9" Margin="0,0,6,0"/><Button x:Name="Full" Content="&#xE922;" FontFamily="Segoe MDL2 Assets" ToolTip="Agrandir ou réduire" Padding="12,9" Margin="0,0,6,0"/><Button x:Name="Close" Content="← Bibliothèque" Padding="12,9" Margin="0"/></StackPanel>
<StackPanel Orientation="Horizontal" VerticalAlignment="Center"><Border Background="#6D306D" CornerRadius="11" Width="39" Height="39" Margin="0,0,10,0"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" Foreground="#FFE5ED" FontSize="20" VerticalAlignment="Center" HorizontalAlignment="Center"/></Border><StackPanel><TextBlock Text="VIStudio Community" FontSize="22" FontWeight="SemiBold" Foreground="#EFF4FC"/><TextBlock x:Name="State" Text="Salon privé · non connecté" Foreground="#98A8BD" FontSize="11" TextTrimming="CharacterEllipsis" MaxWidth="330"/></StackPanel></StackPanel></DockPanel></Border>
<Border Grid.Row="1" Background="#211629" Padding="12,18,12,12" BorderBrush="#4A2F58" BorderThickness="0,0,1,0">
<DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="VICE SOCIAL  /  SALONS" Foreground="#8090A7" FontWeight="Bold" FontSize="10" Margin="8,0,0,12"/><ListBox x:Name="Filter" SelectedIndex="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Disabled" Background="Transparent" BorderThickness="0" Padding="0">
<ListBoxItem Content="▦  Accueil du club"/><ListBoxItem Content="#  Discussion"/><ListBoxItem Content="◈  Profils"/><ListBoxItem Content="◇  Mods"/><ListBoxItem Content="▱  Moteurs"/><ListBoxItem Content="★  Catalogue"/>
</ListBox></StackPanel><StackPanel DockPanel.Dock="Bottom"><Button x:Name="Admin" Content="Mon espace admin" Visibility="Collapsed" Background="#49385F" Margin="0,0,0,8"/><Button x:Name="Disconnect" Content="Déconnecter" Visibility="Collapsed" Margin="0,0,0,7"/><TextBlock Text="ESPACE COMMUNAUTAIRE" FontSize="10" Foreground="#8295A9" FontWeight="Bold" Margin="7,5,0,0"/><TextBlock Text="Communauté ouverte aux invités. Respecte les autres joueurs." TextWrapping="Wrap" Foreground="#8A9AB0" FontSize="11" Margin="7,4,0,0"/></StackPanel><Border/></DockPanel></Border>
<Grid Grid.Row="1" Grid.Column="1" Background="#15101F" Margin="16,10,16,12">
<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<Border Background="#291C37" CornerRadius="12" Padding="13,10" Margin="0,0,0,10"><DockPanel><Border DockPanel.Dock="Right" Background="#4B284C" CornerRadius="8" Padding="8,5" VerticalAlignment="Center"><TextBlock x:Name="FeedState" Text="Hors ligne" FontSize="11" Foreground="#FFC0DA"/></Border><StackPanel><TextBlock x:Name="Heading" Text="Accueil du club" FontSize="22" FontWeight="SemiBold" Foreground="#EFF4FC"/><TextBlock x:Name="ChannelHint" Text="Retrouve les dernières publications." Foreground="#CAB7D2" FontSize="12" Margin="0,3,0,0"/></StackPanel></DockPanel></Border>
<Expander Grid.Row="1" x:Name="Connection" IsExpanded="False" Margin="0,0,0,10"><Expander.Template><ControlTemplate TargetType="Expander"><ContentPresenter x:Name="Details" ContentSource="Content" Visibility="Collapsed"/><ControlTemplate.Triggers><Trigger Property="IsExpanded" Value="True"><Setter TargetName="Details" Property="Visibility" Value="Visible"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Expander.Template>
<Border Background="#1B2635" CornerRadius="13" BorderBrush="#62446B" BorderThickness="1" Padding="15"><StackPanel><DockPanel><Button x:Name="CloseConnection" Content="✕" DockPanel.Dock="Right" Padding="10,5"/><TextBlock Text="Rejoindre le salon privé" Foreground="#EAF2FB" FontSize="16" FontWeight="SemiBold" VerticalAlignment="Center"/></DockPanel><TextBlock Text="Choisis un pseudo pour rejoindre le club. Ton accès invité est conservé sur ton compte Windows." FontSize="12" Foreground="#9DADC3" TextWrapping="Wrap" Margin="0,4,0,9"/><Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><StackPanel Grid.ColumnSpan="3"><TextBlock Text="Ton pseudo" Foreground="#B7C7DA" FontSize="12" FontWeight="SemiBold"/><TextBox x:Name="Endpoint" MaxLength="24" Margin="0,5,0,0"/></StackPanel><PasswordBox x:Name="Token" Visibility="Collapsed"/></Grid><Button x:Name="Refresh" Content="Rejoindre en invité  →" Background="#9A3973" HorizontalAlignment="Right" Margin="0,10,0,0"/></StackPanel></Border></Expander>
<Grid Grid.Row="2" ClipToBounds="True">
<ScrollViewer x:Name="Empty" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><StackPanel VerticalAlignment="Center" HorizontalAlignment="Center" MaxWidth="450" Margin="12,26">
<Border CornerRadius="19" Padding="24" BorderBrush="#71466E" BorderThickness="1"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#45254C" Offset="0"/><GradientStop Color="#30203E" Offset=".7"/><GradientStop Color="#291A34" Offset="1"/></LinearGradientBrush></Border.Background><StackPanel><Border Background="#693363" Width="64" Height="64" CornerRadius="19" HorizontalAlignment="Center"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" FontSize="28" Foreground="#FFC0DA" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock x:Name="EmptyTitle" Text="Bienvenue au club" FontSize="26" Foreground="#EDF2FA" FontWeight="Bold" TextAlignment="Center" Margin="0,16,0,0"/><TextBlock x:Name="EmptyText" Text="Choisis un pseudo et retrouve tes amis." TextWrapping="Wrap" Foreground="#C9B5CF" FontSize="13" TextAlignment="Center" Margin="0,8,0,15"/><Button x:Name="ConnectEmpty" Content="Rejoindre Community  →" Background="#9A3973" HorizontalAlignment="Center" Padding="18,11" Margin="0"/></StackPanel></Border>
<UniformGrid Columns="3" Margin="0,12,0,0"><Border Background="#1C2534" CornerRadius="10" Padding="9" Margin="0,0,6,0"><StackPanel><TextBlock Text="🎙" FontSize="19" HorizontalAlignment="Center"/><TextBlock Text="Vocaux" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border><Border Background="#1C2534" CornerRadius="10" Padding="9" Margin="0,0,6,0"><StackPanel><TextBlock Text="◈" FontSize="19" Foreground="#ACDBD0" HorizontalAlignment="Center"/><TextBlock Text="Profils" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border><Border Background="#1C2534" CornerRadius="10" Padding="9"><StackPanel><TextBlock Text="◇" FontSize="19" Foreground="#C5BAE8" HorizontalAlignment="Center"/><TextBlock Text="Projets" Foreground="#C5D1E2" HorizontalAlignment="Center" Margin="0,5,0,0"/></StackPanel></Border></UniformGrid>
</StackPanel></ScrollViewer>
<ListBox x:Name="Messages" Visibility="Collapsed" Background="Transparent" BorderThickness="0" ScrollViewer.HorizontalScrollBarVisibility="Disabled" ScrollViewer.VerticalScrollBarVisibility="Auto">
<ListBox.ItemTemplate><DataTemplate><Grid Margin="0,4,0,4"><Grid.ColumnDefinitions><ColumnDefinition Width="45"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border x:Name="Avatar" Background="#5E3B66" Width="37" Height="37" CornerRadius="18" HorizontalAlignment="Left" VerticalAlignment="Top"><TextBlock Text="{Binding avatar}" Foreground="#FFE0C3" FontWeight="Bold" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><StackPanel Grid.Column="1"><WrapPanel><TextBlock Text="{Binding label}" Foreground="#E7EFF9" FontWeight="SemiBold" FontSize="13"/><TextBlock Text="{Binding time}" Foreground="#8999B0" FontSize="11" Margin="10,1,0,0"/></WrapPanel><Border x:Name="MessageCard" Background="#2A1D36" CornerRadius="0,13,13,13" Padding="13,10" Margin="0,6,0,2" HorizontalAlignment="Left" MaxWidth="720"><StackPanel><TextBlock x:Name="TypeLabel" Text="" Foreground="#FFC0DA" FontWeight="SemiBold" FontSize="10" Visibility="Collapsed" Margin="0,0,0,5"/><TextBlock Text="{Binding text}" Foreground="#E4EBF5" TextWrapping="Wrap" FontSize="14"/><Button x:Name="MessageAction" Content="Ouvrir" Tag="{Binding}" Visibility="Collapsed" HorizontalAlignment="Left" Margin="0,8,0,0" Padding="10,6" Background="#8A356D"/></StackPanel></Border></StackPanel></Grid><DataTemplate.Triggers><DataTrigger Binding="{Binding mine}" Value="True"><Setter TargetName="MessageCard" Property="Background" Value="#48304D"/><Setter TargetName="Avatar" Property="Background" Value="#80506D"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="file"><Setter TargetName="MessageCard" Property="Background" Value="#35263F"/><Setter TargetName="TypeLabel" Property="Text" Value="PIÈCE JOINTE"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Enregistrer"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="voice"><Setter TargetName="MessageCard" Property="Background" Value="#422747"/><Setter TargetName="TypeLabel" Property="Text" Value="VOCAL"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="▶ Écouter"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="profile"><Setter TargetName="MessageCard" Property="Background" Value="#48305D"/><Setter TargetName="TypeLabel" Property="Text" Value="PROFIL GRAPHIQUE"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Importer le profil"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="mod"><Setter TargetName="MessageCard" Property="Background" Value="#403153"/><Setter TargetName="TypeLabel" Property="Text" Value="MOD / GITHUB"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Voir le dépôt"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger><DataTrigger Binding="{Binding kind}" Value="engine"><Setter TargetName="MessageCard" Property="Background" Value="#403153"/><Setter TargetName="TypeLabel" Property="Text" Value="MOTEUR / GITHUB"/><Setter TargetName="TypeLabel" Property="Visibility" Value="Visible"/><Setter TargetName="MessageAction" Property="Content" Value="Voir le dépôt"/><Setter TargetName="MessageAction" Property="Visibility" Value="Visible"/></DataTrigger></DataTemplate.Triggers></DataTemplate></ListBox.ItemTemplate></ListBox>
</Grid>
<StackPanel Grid.Row="3"><WrapPanel Margin="0,4,0,0"><Button x:Name="Copy" Content="Copier" Visibility="Collapsed"/><Button x:Name="Apply" Content="Appliquer le profil" Visibility="Collapsed"/><Button x:Name="Open" Content="Ouvrir le dépôt" Visibility="Collapsed"/><Button x:Name="SaveFile" Content="Enregistrer le fichier" Visibility="Collapsed"/><Button x:Name="Listen" Content="▶ Écouter le vocal" Visibility="Collapsed" Background="#9A3973"/><Button x:Name="StopAudio" Content="■ Arrêter" Visibility="Collapsed"/></WrapPanel>
<Border x:Name="Composer" Visibility="Collapsed" Background="#2A1D36" CornerRadius="14" BorderBrush="#533958" BorderThickness="1" Padding="10" Margin="0,6,0,0"><StackPanel>
<WrapPanel><ComboBox x:Name="Kind" SelectedIndex="0" Width="166" Margin="0,0,7,6"><ComboBoxItem Content="Discussion"/><ComboBoxItem Content="Profil graphique"/><ComboBoxItem Content="Mod (GitHub)"/><ComboBoxItem Content="Moteur (GitHub)"/></ComboBox><Button x:Name="Fill" Content="＋ Joindre mon profil" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="Attach" Content="＋ Joindre" IsEnabled="False" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="Record" Content="🎙 Vocal" IsEnabled="False" Padding="9,6" Margin="0,0,6,6"/><Button x:Name="PreviewVoice" Content="▶ Préécouter" Visibility="Collapsed" Padding="9,6"/><Button x:Name="SendVoice" Content="Envoyer vocal" Visibility="Collapsed" Padding="9,6" Background="#9A3973"/><Button x:Name="CancelVoice" Content="Annuler" Visibility="Collapsed" Padding="9,6"/></WrapPanel>
<TextBlock x:Name="VoiceState" Text="" Foreground="#FFC0DA" TextWrapping="Wrap" FontSize="12" Margin="0,0,0,4"/><ProgressBar x:Name="VoiceProgress" Height="4" Maximum="18" Value="0" Visibility="Collapsed" Background="#3A4658" Foreground="#FF9AC6" Margin="0,0,0,6"/>
<DockPanel><Button x:Name="Send" Content="Envoyer  ➜" DockPanel.Dock="Right" Background="#9A3973" IsEnabled="False" Margin="8,0,0,0" Padding="15,8"/><TextBox x:Name="Message" MaxLength="2000" AcceptsReturn="True" TextWrapping="Wrap" Height="52" VerticalScrollBarVisibility="Auto" ToolTip="Entrée pour envoyer · Maj+Entrée pour une nouvelle ligne"/></DockPanel></StackPanel></Border>
</StackPanel></Grid></Grid></Window>
'@))
 $dialog.Owner=$win
 $frame=[Windows.Threading.DispatcherFrame]::new();$rootGrid=if($script:v612ContentRoot){$script:v612ContentRoot}else{$win.Content};$embedded=$rootGrid -is [Windows.Controls.Grid];$overlay=$null;$content=$null;$disabled=@();$dialogClosing=$false
 $closeChat={if($embedded){$frame.Continue=$false}else{$dialog.Close()}}
 $c=@{};foreach($n in 'Endpoint','Token','Messages','Message','Kind','State','Filter','Heading','Connection','Refresh','Disconnect','Full','Close','Admin','Copy','Apply','Open','Fill','Send','Empty','EmptyTitle','EmptyText','ConnectEmpty','Listen','StopAudio','Record','PreviewVoice','SendVoice','CancelVoice','VoiceState','ConnectionToggle','CloseConnection','Composer','FeedState','ChannelHint','VoiceProgress','Attach','SaveFile'){$c[$n]=$dialog.FindName($n)}
 $c.Endpoint.Text=''
 if(!$script:v613GuestRefresh){$script:v613GuestRefresh=Read-V613Guest}
 if($script:v613AdminKnown -or (Test-Path -LiteralPath (Get-V6010DevicePath) -PathType Leaf)){$c.Admin.Visibility='Visible'}
 $handler=New-Object Net.Http.HttpClientHandler;$handler.AllowAutoRedirect=$false
 $http=[Net.Http.HttpClient]::new($handler);$http.Timeout=[TimeSpan]::FromSeconds(12);$http.MaxResponseContentBufferSize=3MB
 $voice=@{recording=$false;alias='';path='';audio='';player=$null;stream=$null;started=[datetime]::MinValue};$ctx=@{url=(Get-V613Project);userId='';token='';refreshToken='';expires=[datetime]::MinValue;connected=$false;voiceEnabled=$false;task=$null;req=$null;op='';messages=@();catalog=@();last='';next=[datetime]::MinValue;sent=''}
 $render={
  $filter=$c.Filter.SelectedIndex;$c.FeedState.Text=if($ctx.connected){'● Connecté'}else{'Hors ligne'};$c.ChannelHint.Text=@('Les dernières publications du club.','Messages texte uniquement','Réglages graphiques à importer.','Découvrir les projets partagés.','Moteurs proposés par la communauté.',"Sélection de l’administration.")[[Math]::Max(0,$filter)];$c.Heading.Text=@('Accueil du club','Discussion','Profils graphiques','Mods','Moteurs','Catalogue recommandé')[[Math]::Max(0,$filter)]
  $rows=@(if($filter -eq 5){foreach($m in $ctx.catalog){[pscustomobject]@{id=$m.id;kind=$m.kind;label=('RECOMMANDÉ / '+$m.title);mine=$false;avatar='★';time='';text=($m.description+[Environment]::NewLine+$m.url);raw=$m.url}}}else{
   foreach($m in $ctx.messages){if($filter -eq 0 -or ($filter -eq 1 -and $m.kind -in 'voice','file') -or $m.kind -eq @('','chat','profile','mod','engine')[$filter]){[pscustomobject]@{id=$m.id;kind=$m.kind;label=if($m.pinned -and $m.is_admin){'📌 '+(Get-VIText 'Annonce épinglée')}elseif($m.is_admin){'VIStudio · ADMIN'}else{[string]$m.name};mine=([string]$m.sender_id -eq $ctx.userId);avatar=if($m.name){([string]$m.name).Substring(0,1).ToUpperInvariant()}else{'?'};time=try{([datetime]$m.at).ToLocalTime().ToString('dd/MM HH:mm')}catch{''};text=if($m.kind -eq 'voice'){('Message vocal · '+$m.duration+' s')}elseif($m.kind -eq 'profile'){try{$profile=Convert-V609Profile ([string]$m.text);($profile.engine+'  /  '+$profile.console+$(if($profile.profile){'  /  '+$profile.profile}))}catch{'Profil non reconnu'}}else{[string]$m.text};raw=[string]$m.text}}}
  })
  $c.Composer.Visibility=if($ctx.connected -and $filter -ne 5){'Visible'}else{'Collapsed'};$c.Disconnect.Visibility=if($ctx.connected){'Visible'}else{'Collapsed'};$c.Empty.Visibility=if($rows.Count){'Collapsed'}else{'Visible'};$c.Messages.Visibility=if($rows.Count){'Visible'}else{'Collapsed'}
  $c.EmptyTitle.Text=if($ctx.connected){'Tout commence ici'}else{'Bienvenue au club'}
  $c.EmptyText.Text=if($ctx.connected){'Aucune publication dans cette rubrique. Lance la discussion.'}else{'Choisis un pseudo pour rejoindre le club. Aucun serveur a configurer.'}
  $c.ConnectEmpty.Visibility=if($ctx.connected){'Collapsed'}else{'Visible'}
  $signature=($rows|ForEach-Object {$_.id+':'+$_.label}) -join '|';$signature=[string]$filter+'|'+$signature
  if($signature -ne $ctx.last){$oldSignature=$ctx.last;$ctx.last=$signature;$c.Messages.ItemsSource=$rows;if($rows.Count){if($ctx.messages|Where-Object {$_.pinned}){$c.Messages.ScrollIntoView($rows[0])}else{$c.Messages.ScrollIntoView($rows[-1])};if($oldSignature){Animate-Workspace $c.Messages}}}
 }
 $start={param($op,$path,$method,$data)
  if($op -in 'file-send','voice-send'){return}
  if($ctx.task){return}
  if($op -notin 'login','refresh','guest' -and !$ctx.token){return}
  switch($op){
   'login' {$path='/auth/v1/token?grant_type=password'}
   'guest' {$path='/auth/v1/signup';$data=@{}}
   'join' {$path='/rest/v1/rpc/vi_join_guest';$method='POST';$data=@{p_name=$c.Endpoint.Text.Trim()}}
   'refresh' {$path='/auth/v1/token?grant_type=refresh_token'}
   'me' {$path='/rest/v1/rpc/vi_me';$method='POST';$data=@{}}
   'messages' {$path='/rest/v1/vi_messages?select=id,sender_id,name,kind,text,duration,at,is_admin,pinned&kind=eq.chat&order=pinned.desc,at.desc,id.desc&limit=100'}
   'catalog' {$path='/rest/v1/vi_catalog?select=id,title,description,kind,url,at&order=at.desc&limit=100'}
   'send' {$path='/rest/v1/rpc/vi_send';$data=@{p_kind=$data.kind;p_text=$data.text}}
   'file-send' {$path='/rest/v1/rpc/vi_send_file';$data=@{p_name=$data.name;p_data=$data.data}}
   'file-get' {$id=($path -split '/')[-1];$path='/rest/v1/rpc/vi_get_file';$method='POST';$data=@{p_id=$id}}
   'voice-send' {$path='/rest/v1/rpc/vi_send_voice';$data=@{p_audio=$data.audio}}
   'voice-play' {$id=($path -split '/')[-1];$path='/rest/v1/rpc/vi_get_voice';$method='POST';$data=@{p_id=$id}}
   default {throw 'Route Community inconnue.'}
  }
  $req=[Net.Http.HttpRequestMessage]::new([Net.Http.HttpMethod]::new($method),((Get-V613Project)+$path))
  [void]$req.Headers.TryAddWithoutValidation('apikey',(Get-V613PublicKey))
  if($op -notin 'login','refresh','guest'){$req.Headers.Authorization=[Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer',$ctx.token)}
  if($null -ne $data){$req.Content=[Net.Http.StringContent]::new(($data|ConvertTo-Json -Depth 8 -Compress),[Text.Encoding]::UTF8,'application/json')}
  $ctx.op=$op;$ctx.req=$req;$ctx.task=$http.SendAsync($req);$c.Send.IsEnabled=$false
 }
 $disconnect={
  if($voice.recording){try{Stop-V612Voice $voice $false}catch{}};if($voice.player){$voice.player.Stop()};$voice.audio='';$c.VoiceState.Text='';$ctx.connected=$false;$ctx.voiceEnabled=$false;$ctx.token='';$ctx.refreshToken='';$ctx.expires=[datetime]::MinValue;$ctx.messages=@();$ctx.catalog=@();$c.Token.Clear();$c.Send.IsEnabled=$false;$c.State.Text='Salon privé · hors ligne';$c.Endpoint.IsEnabled=$true;$c.Token.IsEnabled=$true;$c.Connection.IsExpanded=$true;& $render
 }
 $c.ConnectEmpty.Add_Click({$c.Connection.IsExpanded=$true;[void]$c.Endpoint.Focus()})
 $c.ConnectionToggle.Add_Click({$c.Connection.IsExpanded=!$c.Connection.IsExpanded})
 $c.CloseConnection.Add_Click({$c.Connection.IsExpanded=$false})
 $c.Messages.Add_SelectionChanged({$m=$c.Messages.SelectedItem;$c.Copy.Visibility=if($m -and $m.kind -eq 'chat'){'Visible'}else{'Collapsed'};$c.Apply.Visibility='Collapsed';$c.Open.Visibility='Collapsed';$c.Listen.Visibility='Collapsed';$c.SaveFile.Visibility='Collapsed'})
 $refreshVoice={
  foreach($n in 'Attach','Record','PreviewVoice','SendVoice','CancelVoice','VoiceProgress','Fill','Kind'){$c[$n].Visibility='Collapsed';$c[$n].IsEnabled=$false}
 }
 & $refreshVoice

 $c.Attach.Add_Click({try{
  if(!$ctx.connected -or $ctx.task){return}
  $f=New-Object Microsoft.Win32.OpenFileDialog;$f.Filter='Images, PDF, texte|*.png;*.jpg;*.jpeg;*.webp;*.pdf;*.txt';$f.CheckFileExists=$true
  if(!$f.ShowDialog($win)){return};$item=Get-Item -LiteralPath $f.FileName
  if($item.Length -lt 1 -or $item.Length -gt 1MB -or $item.Name -notmatch '^[\p{L}\p{N} _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' -or $item.Name -match '\.\.'){throw 'Fichier non pris en charge (1 Mo maximum).'}
  if(!(Confirm ('Partager ce fichier avec tous les membres : '+$item.Name+' ?'))){return}
  $bytes=[IO.File]::ReadAllBytes($item.FullName);if($bytes.Length -gt 1MB){throw 'Fichier trop grand.'}
  & $start 'file-send' '' 'POST' @{name=($item.BaseName+$item.Extension.ToLowerInvariant());data=[Convert]::ToBase64String($bytes)}
  $c.VoiceState.Text='Envoi du fichier...'
 }catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.SaveFile.Add_Click({try{$m=$c.Messages.SelectedItem;if($ctx.connected -and !$ctx.task -and $m.kind -eq 'file' -and $m.id -match '^[a-f0-9-]{36}$'){& $start 'file-get' ('/file/'+$m.id) 'GET' $null}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.Record.Add_Click({try{
  if($voice.recording){Stop-V612Voice $voice $true;$c.VoiceState.Text='Vocal pret. Ecoute ou envoie.'}elseif($ctx.connected -and !$ctx.task){Start-V612Voice $voice;$c.VoiceState.Text='Enregistrement... 0 / 18 s'}
 }catch{$c.VoiceState.Text=$_.Exception.Message};& $refreshVoice})
 $c.PreviewVoice.Add_Click({try{if($voice.audio){Play-V612Voice $voice $voice.audio;$c.StopAudio.Visibility='Visible'}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.CancelVoice.Add_Click({try{if($voice.recording){Stop-V612Voice $voice $false};if($voice.player){$voice.player.Stop()};$voice.audio='';$c.VoiceState.Text=''}catch{};& $refreshVoice})
 $c.SendVoice.Add_Click({try{if($ctx.connected -and !$ctx.task -and $voice.audio){& $start 'voice-send' '/v1/voice' 'POST' @{audio=$voice.audio};$c.VoiceState.Text='Envoi du vocal...'}}catch{$c.VoiceState.Text=$_.Exception.Message};& $refreshVoice})
 $c.Listen.Add_Click({try{$m=$c.Messages.SelectedItem;if($ctx.connected -and !$ctx.task -and $m.kind -eq 'voice' -and $m.id -match '^[a-f0-9-]{36}$'){& $start 'voice-play' ('/v1/voice/'+$m.id) 'GET' $null}}catch{$c.VoiceState.Text=$_.Exception.Message}})
 $c.StopAudio.Add_Click({if($voice.player){$voice.player.Stop()};$c.StopAudio.Visibility='Collapsed'})
 $c.Refresh.Add_Click({try{
  if($ctx.task -or $ctx.connected){return};$nick=$c.Endpoint.Text.Trim();if(!$script:v613GuestRefresh -and ($nick.Length -lt 2 -or $nick.Length -gt 24)){throw 'Pseudo : 2 à 24 caractères.'};$c.State.Text='Connexion en cours…';$c.Endpoint.IsEnabled=$false;if($script:v613GuestRefresh){& $start 'refresh' '' 'POST' @{refresh_token=$script:v613GuestRefresh}}else{& $start 'guest' '' 'POST' @{}}
 }catch{$c.State.Text=$_.Exception.Message}})
 $c.Disconnect.Add_Click({& $disconnect})
 $c.Full.Add_Click({if($embedded -and $overlay){$overlay.Padding=if($overlay.Padding.Left -gt 0){[Windows.Thickness]::new(0)}else{[Windows.Thickness]::new(12)};$c.Full.ToolTip=if($overlay.Padding.Left -gt 0){'Agrandir'}else{'Réduire'}}else{$dialog.WindowState=if($dialog.WindowState -eq 'Maximized'){'Normal'}else{'Maximized'}}})
 $c.Close.Add_Click($closeChat)
 $c.Filter.Add_SelectionChanged({if($c.Filter.SelectedIndex -in 1,2,3,4){$c.Kind.SelectedIndex=$c.Filter.SelectedIndex-1};& $render;if($c.Filter.SelectedIndex -eq 5 -and $ctx.connected -and !$ctx.task){& $start 'catalog' '/v1/catalog' 'GET' $null}})
 $c.Admin.Add_Click({$script:v6010OpenAfterChat=$true;& $closeChat})
 $c.Copy.Add_Click({$m=$c.Messages.SelectedItem;if($m){[Windows.Clipboard]::SetText([string]$m.raw)}})
 $c.Apply.Add_Click({try{$m=$c.Messages.SelectedItem;if(!$m -or $m.kind -ne 'profile'){throw 'Selectionne un profil graphique.'};Import-V609Profile (Convert-V609Profile $m.raw)}catch{$c.State.Text=$_.Exception.Message}})
 $c.Open.Add_Click({try{$m=$c.Messages.SelectedItem;if(!$m -or $m.kind -notin 'mod','engine'){throw 'Selectionne un lien de mod ou moteur.'};$u=[Uri]::new([string]$m.raw);if($u.Scheme -cne 'https' -or $u.Host -cne 'github.com' -or !$u.IsDefaultPort -or $u.UserInfo -or $u.Query -or $u.Fragment -or $u.AbsolutePath -cnotmatch '^/[A-Za-z0-9][A-Za-z0-9-]{0,38}/[A-Za-z0-9_.-]{1,100}(/releases)?/?$'){throw 'Lien refuse.'};if(Confirm ('Ouvrir ce depot externe ? '+$u.AbsoluteUri)){Start-Process $u.AbsoluteUri}}catch{$c.State.Text=$_.Exception.Message}})
 $c.Messages.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent,[Windows.RoutedEventHandler]{
  param($sender,$eventArgs)
  $source=$eventArgs.OriginalSource
  if($source -isnot [Windows.Controls.Button] -or !$source.Tag){return}
  $m=$source.Tag;if(!$m.id){return}
  $c.Messages.SelectedItem=$m
  $target=switch($m.kind){'file'{'SaveFile'};'voice'{'Listen'};'profile'{'Apply'};'mod'{'Open'};'engine'{'Open'}}
  if($target){$eventArgs.Handled=$true;$c[$target].RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 })
 $c.Fill.Add_Click({try{$c.Message.Text=(Get-V609CurrentProfile $script:hubId|ConvertTo-Json -Compress);$c.Kind.SelectedIndex=1}catch{$c.State.Text=$_.Exception.Message}})
 $c.Message.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::Enter -and [Windows.Input.Keyboard]::Modifiers -eq [Windows.Input.ModifierKeys]::None -and $c.Send.IsEnabled){$eventArgs.Handled=$true;$c.Send.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}})
 $c.Send.Add_Click({try{
  if(!$ctx.connected -or $ctx.task){return};$k='chat';$body=$c.Message.Text.Trim();if(!$body){return}
  if($k -eq 'profile'){$body=Convert-V609Profile $body|ConvertTo-Json -Compress}
  $ctx.sent=$c.Message.Text;$c.Send.IsEnabled=$false;& $start 'send' '/v1/messages' 'POST' @{kind=$k;text=$body}
 }catch{$c.State.Text=$_.Exception.Message;$c.Send.IsEnabled=$ctx.connected}})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromMilliseconds(300)
 $timer.Add_Tick({
  if($voice.recording){
   $elapsed=([datetime]::UtcNow-$voice.started).TotalSeconds;$c.VoiceProgress.Value=[Math]::Min(18,$elapsed);$c.VoiceState.Text=('● Enregistrement · '+[int]$elapsed+' / 18 s')
   if($elapsed -ge 18){try{Stop-V612Voice $voice $true;$c.VoiceState.Text='Vocal pret. Ecoute ou envoie.'}catch{$c.VoiceState.Text=$_.Exception.Message}}
  }
  & $refreshVoice
  if($ctx.task -and $ctx.task.IsCompleted){
   $op=$ctx.op
   try{
    $res=$ctx.task.GetAwaiter().GetResult()
    try{if(!$res.IsSuccessStatusCode){throw 'Serveur refuse'};$r=$res.Content.ReadAsStringAsync().GetAwaiter().GetResult()|ConvertFrom-Json}finally{$res.Dispose()}
    if(!$ctx.token -and $op -notin 'login','guest','refresh'){return}
    if($op -in 'login','refresh','guest'){
     if(!$r.access_token -or !$r.refresh_token){throw 'Session invalide.'};$ctx.token=[string]$r.access_token;$ctx.refreshToken=[string]$r.refresh_token;$ctx.expires=[datetime]::UtcNow.AddSeconds([int]$r.expires_in);$script:v613GuestRefresh=$ctx.refreshToken;Save-V613Guest $ctx.refreshToken;if($script:v615State){$script:v615State.token=$ctx.token;$script:v615State.until=$ctx.expires;$script:v615State.user=[string]$r.user.id}
    }
    if($op -in 'me','join'){if(!$r.id){throw 'Compte non autorise.'};$ctx.userId=[string]$r.id;if($script:v615State){$script:v615State.user=$ctx.userId};$ctx.voiceEnabled=[bool]$r.voice;$ctx.connected=$true;$c.Endpoint.Text=[string]$r.name;$c.Connection.IsExpanded=$false;$ctx.next=[datetime]::MinValue}
    if($op -eq 'messages'){$ctx.messages=@($r|Where-Object {$_}|Sort-Object @{Expression={$_.pinned};Descending=$true},at,id);if($script:v615State){if($ctx.messages.Count){$last=[datetimeoffset]::Parse([string]$ctx.messages[-1].at).UtcDateTime;if($last -gt $script:v615State.seen){$script:v615State.seen=$last}}};Set-V615Badge 0}
    if($op -eq 'catalog'){$ctx.catalog=@($r|Where-Object {$_})}
    if($op -eq 'file-send'){$c.VoiceState.Text='Fichier envoyé';$ctx.next=[datetime]::MinValue}
    if($op -eq 'file-get'){
     if([string]$r.name -notmatch '^[\p{L}\p{N} _.-]{1,100}\.(png|jpg|jpeg|webp|pdf|txt)$' -or [string]$r.name -match '\.\.' -or ([string]$r.data).Length -gt 1398104){throw 'Fichier invalide.'}
     $bytes=[Convert]::FromBase64String([string]$r.data);if(!$bytes.Length -or $bytes.Length -gt 1MB){throw 'Fichier invalide.'}
     $f=New-Object Microsoft.Win32.SaveFileDialog;$f.FileName=[string]$r.name;$f.DefaultExt=[IO.Path]::GetExtension([string]$r.name);$f.Filter='Fichier reçu|*'+$f.DefaultExt;$f.OverwritePrompt=$true
     if($f.ShowDialog($win)){if([IO.Path]::GetExtension($f.FileName) -ine $f.DefaultExt){throw 'Extension invalide.'};[IO.File]::WriteAllBytes($f.FileName,$bytes);try{[IO.File]::WriteAllText(($f.FileName+':Zone.Identifier'),"[ZoneTransfer]"+[Environment]::NewLine+"ZoneId=3")}catch{};$c.VoiceState.Text='Fichier enregistré. Analyse-le avant ouverture.'}
    }
    if($op -eq 'voice-send'){$voice.audio='';$c.VoiceState.Text='Vocal envoye';$ctx.next=[datetime]::MinValue}
    if($op -eq 'voice-play'){Play-V612Voice $voice ([string]$r.audio);$c.StopAudio.Visibility='Visible'}
    if($op -eq 'send'){if($c.Message.Text -ceq $ctx.sent){$c.Message.Clear()};$ctx.next=[datetime]::MinValue}
    & $render;if($ctx.connected){$c.State.Text='Connecté au club';$c.Send.IsEnabled=$true}
   }catch{if($op -in 'send','voice-send','voice-play','file-send','file-get' -and $ctx.connected){$c.State.Text='Action non confirmée. Réessaie ou vérifie ta connexion.';$c.Send.IsEnabled=$true}else{& $disconnect;$c.State.Text=if($op -eq 'refresh'){"Session invitée expirée ou indisponible. Contacte l’administrateur si le problème persiste."}else{'Connexion impossible : pseudo, accès invité ou configuration Supabase à vérifier.'}}}
   finally{$ctx.req.Dispose();$ctx.req=$null;$ctx.task=$null;if($op -notin 'send','voice-send','file-send','me','login','refresh','guest','join'){$ctx.next=[datetime]::UtcNow.AddSeconds(8)}}
   if($op -in 'guest','refresh' -and $ctx.token -and !$ctx.connected){& $start 'join' '' 'POST' @{};return}
  }
  if($ctx.connected -and !$ctx.task -and !$voice.recording -and [datetime]::UtcNow -ge $ctx.expires.AddSeconds(-90)){& $start 'refresh' '' 'POST' @{refresh_token=$ctx.refreshToken};return}
  if($ctx.connected -and !$ctx.task -and !$voice.recording -and [datetime]::UtcNow -ge $ctx.next){
   if($c.Filter.SelectedIndex -eq 5){& $start 'catalog' '/v1/catalog' 'GET' $null}else{& $start 'messages' '/v1/messages' 'GET' $null}
  }
 })
 $timer.Start();$script:v609ChatOpen=$true;$script:v6010OpenAfterChat=$false
 if($script:v613GuestRefresh){$c.Endpoint.IsEnabled=$false;& $start 'refresh' '' 'POST' @{refresh_token=$script:v613GuestRefresh}}
 $closedHandler={ $frame.Continue=$false };$escHandler={param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::Escape){$eventArgs.Handled=$true;& $closeChat}}
 try{
  if($embedded){
   $content=$dialog.Content;$dialog.Content=$null;$content.Resources.MergedDictionaries.Add($dialog.Resources)
   $overlay=New-Object Windows.Controls.Border;$overlay.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#15101F');$overlay.Padding=[Windows.Thickness]::new(12);$overlay.Child=$content
   [Windows.Controls.Grid]::SetRowSpan($overlay,[Math]::Max(1,$rootGrid.RowDefinitions.Count));[Windows.Controls.Grid]::SetColumnSpan($overlay,[Math]::Max(1,$rootGrid.ColumnDefinitions.Count));[Windows.Controls.Panel]::SetZIndex($overlay,200)
   foreach($child in @($rootGrid.Children)){if($child -is [Windows.UIElement] -and $child.IsEnabled){$disabled+=,$child;$child.IsEnabled=$false}}
   [void]$rootGrid.Children.Add($overlay);[Windows.Input.KeyboardNavigation]::SetTabNavigation($overlay,[Windows.Input.KeyboardNavigationMode]::Cycle);[void]$c.Close.Focus();$win.Add_Closed($closedHandler);$win.Add_PreviewKeyDown($escHandler);Animate-Workspace $overlay
   [Windows.Threading.Dispatcher]::PushFrame($frame)
  }else{[void]$dialog.ShowDialog()}
 }finally{
  if($embedded){$win.Remove_Closed($closedHandler);$win.Remove_PreviewKeyDown($escHandler);if($overlay){$rootGrid.Children.Remove($overlay);$overlay.Child=$null};foreach($child in $disabled){$child.IsEnabled=$true};try{$dialog.Close()}catch{}}
  $timer.Stop();try{if($voice.recording){Stop-V612Voice $voice $false};if($voice.player){$voice.player.Stop();$voice.player.Dispose()};if($voice.stream){$voice.stream.Dispose()}}catch{};$voice.audio='';$http.Dispose();if($ctx.req){$ctx.req.Dispose()};$c.Token.Clear();$ctx.token='';$ctx.refreshToken='';$script:v609ChatOpen=$false}
 if($script:v6010OpenAfterChat -and $win.IsVisible){$script:v6010OpenAfterChat=$false;Show-V6010Admin}
}

function Set-V613Home($view,[bool]$game,[int]$installed,[int]$ready,[bool]$preview=$false){
 $new=!$game -or !$installed -or !$ready
 $view.FindName('V613HomeTitle').Text=Get-VIText ($(if($new){'Bienvenue dans VIStudio'}else{'Prêt pour ta prochaine session'}))
 $view.FindName('V613HomeSubtitle').Text=Get-VIText ($(if($new){'Prépare ton jeu, choisis ton moteur et rejoins le club.'}else{'Ta bibliothèque, tes réglages et ta communauté.'}))
 $view.FindName('V613Onboarding').Visibility=if($new){'Visible'}else{'Collapsed'}
 $view.FindName('V613StartGuide').Visibility=if($new){'Visible'}else{'Collapsed'}
 $view.FindName('V613StartGuide').Content=Get-VIText ($(if($game -or $installed){"Continuer l’installation"}else{"Commencer l’installation"}))
 $view.FindName('V60QuickPlay').Visibility=if($new){'Collapsed'}else{'Visible'}
 $view.FindName('V613GameStep').Text=Get-VIText ($(if($game){'Jeu sélectionné'}else{'Sélectionner le jeu'}))
 $view.FindName('V613EngineStep').Text=Get-VIText ($(if($installed){'Moteur installé'}else{'Choisir un moteur'}))
 $view.FindName('V613PlayStep').Text=Get-VIText ($(if($ready){'Prêt à jouer'}else{'Vérifier la compatibilité'}))
 if($preview){
  foreach($n in 'VodkaVersion','LarpVersion','MiniVersion','AmdVersion','BogdyVersion'){$view.FindName($n).Text='À installer'}
  foreach($n in 'V609Installed','V609Ready'){$view.FindName($n).Text='0'}
  $view.FindName('V609Count').Text='—';$view.FindName('V609UpdateDetail').Text='Non vérifié';$view.FindName('V608GameState').Text='Aucune installation sélectionnée'
  $view.FindName('V611Admin').Visibility='Collapsed'
 }
}

function Get-V614GameCandidate {
 # Known local selections only; never execute or download anything during detection.
 $paths=@()
 if($hubUI.GamePath.Text){$paths+= $hubUI.GamePath.Text}
 if($ui.GamePath.Text){try{$paths+=Join-Path $ui.GamePath.Text 'game_scarlett_master.exe'}catch{}}
 if($hubGameDir -and (Test-Path -LiteralPath $hubGameDir -PathType Leaf)){try{$saved=(Get-Content -LiteralPath $hubGameDir -Raw -Encoding UTF8).Trim();if(Test-Path -LiteralPath $saved -PathType Container){$paths+=Join-Path $saved 'game_scarlett_master.exe'}else{$paths+=$saved}}catch{}}
 foreach($path in $paths){if($path -and [IO.Path]::GetExtension($path) -ieq '.exe' -and (Test-Path -LiteralPath $path -PathType Leaf)){return $path}}
}
function Get-V614GuideCanAdvance([int]$step,[string]$engine,[bool]$game,[bool]$ready,[bool]$busy){
 if($busy){return $false};switch($step){2{return [bool]$engine};3{return $game};4{return $ready};default{return $true}}
}
function Show-V613InstallGuide([bool]$preview=$false){
 if($script:v614GuideOpen -or (!$preview -and ($script:hubBusy -or $script:job))){return}
 $d=[Windows.Markup.XamlReader]::Parse((Convert-VITextMarkup @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Title="VIStudio / Installation" Width="1040" Height="700" MinWidth="830" MinHeight="600" Background="#15101F" Foreground="#EDF2F9" FontFamily="Segoe UI" FontSize="14" WindowStartupLocation="CenterOwner" WindowStyle="None" ResizeMode="CanResizeWithGrip"><Window.Resources><Style TargetType="TextBlock"><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="TextWrapping" Value="Wrap"/></Style><Style TargetType="Button"><Setter Property="Foreground" Value="#EFF5FA"/><Setter Property="Background" Value="#382641"/><Setter Property="Padding" Value="15,10"/><Setter Property="Margin" Value="0,0,8,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button"><Border x:Name="Surface" Background="{TemplateBinding Background}" CornerRadius="11" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Surface" Property="Opacity" Value=".83"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="Surface" Property="Opacity" Value=".35"/></Trigger></ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter></Style><Style TargetType="TextBox"><Setter Property="Background" Value="#2B1E39"/><Setter Property="Foreground" Value="#EDF2F9"/><Setter Property="BorderBrush" Value="#62446B"/><Setter Property="Padding" Value="10,8"/><Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox"><Border CornerRadius="9" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Padding="{TemplateBinding Padding}"><ScrollViewer x:Name="PART_ContentHost"/></Border></ControlTemplate></Setter.Value></Setter></Style></Window.Resources>
<Grid><Grid.ColumnDefinitions><ColumnDefinition Width="218"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions><Border Padding="20"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#552A59" Offset="0"/><GradientStop Color="#30203F" Offset=".46"/><GradientStop Color="#1C1428" Offset="1"/></LinearGradientBrush></Border.Background><DockPanel><StackPanel DockPanel.Dock="Top"><TextBlock Text="VIStudio" FontSize="22" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock Text="VICE PREMIUM / SETUP" FontSize="10" Foreground="#9BAEC2" Margin="0,4,0,26"/><ItemsControl x:Name="Steps"><ItemsControl.ItemTemplate><DataTemplate><Border Background="{Binding bg}" CornerRadius="9" Padding="12,11" Margin="0,0,0,6"><TextBlock Text="{Binding label}" Foreground="{Binding fg}" FontWeight="SemiBold" FontSize="13"/></Border></DataTemplate></ItemsControl.ItemTemplate></ItemsControl></StackPanel><StackPanel DockPanel.Dock="Bottom"><TextBlock x:Name="Mode" Text="Configuration locale" FontWeight="SemiBold" Foreground="#FFC0DA"/><TextBlock Text="Tes sauvegardes ne sont jamais remplacées par cet assistant." Foreground="#97A8BB" FontSize="12" Margin="0,5,0,0"/></StackPanel><Border/></DockPanel></Border>
<Grid Grid.Column="1" Margin="36,24,34,20"><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions><DockPanel><Button x:Name="Close" Content="✕" DockPanel.Dock="Right" Padding="12,7" Margin="0"/><StackPanel><TextBlock x:Name="Kicker" Foreground="#FFC18C" FontSize="11" FontWeight="Bold"/><TextBlock x:Name="Title" FontSize="35" FontWeight="SemiBold" Margin="0,4,0,0"/><TextBlock x:Name="Subtitle" Foreground="#9FA9BC" Margin="0,6,0,12"/></StackPanel></DockPanel>
<ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto"><Grid Margin="0,6,8,8">
<StackPanel x:Name="P0"><Border Background="#3E264A" CornerRadius="19" Padding="24"><StackPanel><TextBlock Text="CONFIGURATION GUIDÉE" Foreground="#FFC18C" FontSize="11" FontWeight="Bold"/><TextBlock Text="Ta prochaine aventure commence ici." FontSize="27" FontWeight="SemiBold" Margin="0,8,0,0"/><TextBlock Text="Choisis une copie autorisée, identifie son dossier, sélectionne un moteur compatible puis configure ses options. Les étapes sont vérifiées sur ton PC." Margin="0,10,0,0" Foreground="#BCCDDD"/></StackPanel></Border><UniformGrid Columns="3" Margin="0,14,0,0"><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="01  /  JEU" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Copie autorisée et dossier" Margin="0,6,0,0"/></StackPanel></Border><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="02  /  MOTEUR" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Installation et dépendances" Margin="0,6,0,0"/></StackPanel></Border><Border Background="#2A1D36" CornerRadius="12" Padding="14" Margin="0,0,8,0"><StackPanel><TextBlock Text="03  /  JOUER" Foreground="#FFD2A6" FontWeight="Bold"/><TextBlock Text="Profils et vérifications" Margin="0,6,0,0"/></StackPanel></Border></UniformGrid></StackPanel>
<StackPanel x:Name="P1" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock Text="Centre de téléchargement" FontSize="24" FontWeight="Bold"/><TextBlock Text="Pour un fichier torrent distribué avec autorisation, ouvre le centre de téléchargement, sélectionne ton fichier local et le dossier de destination. Aucun jeu ni torrent non autorisé n’est fourni." Margin="0,8,0,14" Foreground="#D4C0E2" TextWrapping="Wrap"/><WrapPanel><Button x:Name="LocalTorrent" Content="Ouvrir le Download Center" Background="#9A3973"/><Button x:Name="Qbit" Content="Installer qBittorrent"/></WrapPanel><TextBlock x:Name="TorrentState" Text="Le téléchargement et le choix des fichiers internes sont gérés par qBittorrent." Foreground="#D4C0E2" TextWrapping="Wrap" Margin="0,5,0,0"/></StackPanel></Border><TextBlock Text="Si ton jeu est déjà installé, continue directement." Margin="0,15,0,0" Foreground="#FFC0DA"/></StackPanel>
<StackPanel x:Name="P2" Visibility="Collapsed"><TextBlock Text="Choisis le moteur que tu souhaites configurer." Foreground="#A9BCCD" Margin="0,0,0,8"/><UniformGrid Columns="2"><Button x:Name="Evodka" Tag="vodka" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="VODKA" FontSize="20" FontWeight="Bold"/><TextBlock Text="NVIDIA / DX12" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Elarp" Tag="larp" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="LarpCity" FontSize="20" FontWeight="Bold"/><TextBlock Text="NVIDIA / profils natifs" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Eminixs" Tag="minixs" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="MiniXS" FontSize="20" FontWeight="Bold"/><TextBlock Text="Presets graphiques" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Eamd" Tag="amd" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="LARP AMD" FontSize="20" FontWeight="Bold"/><TextBlock Text="Panneau graphique natif" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button><Button x:Name="Ebogdy" Tag="bogdy" Background="#35243F" Padding="16,12" HorizontalContentAlignment="Stretch"><StackPanel><TextBlock Text="Bogdy" FontSize="20" FontWeight="Bold"/><TextBlock Text="Radeon / lancement non validé" Foreground="#A7BBCD" FontSize="12" Margin="0,4,0,0"/></StackPanel></Button></UniformGrid><TextBlock x:Name="EngineNote" Foreground="#FFC0DA" Margin="0,10,0,0"/></StackPanel>
<StackPanel x:Name="P3" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="14" Padding="18"><StackPanel><TextBlock Text="Dossier du jeu / exécutable local" FontSize="20" FontWeight="SemiBold"/><TextBox x:Name="Path" IsReadOnly="True" Margin="0,10,0,10"/><WrapPanel><Button x:Name="Detect" Content="Détecter automatiquement"/><Button x:Name="Browse" Content="Choisir le fichier du jeu" Background="#9A3973"/><Button x:Name="Folder" Content="Choisir un dossier"/></WrapPanel><TextBlock x:Name="GameState" Foreground="#FFC0DA" Margin="0,7,0,0"/></StackPanel></Border><TextBlock Text="La détection vérifie uniquement les chemins déjà connus. Elle ne lance aucun exécutable et ne parcourt pas tous tes disques." Foreground="#A5B6C7" Margin="0,12,0,0"/></StackPanel>
<StackPanel x:Name="P4" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock x:Name="InstallTitle" FontSize="22" FontWeight="Bold"/><TextBlock x:Name="InstallState" Margin="0,10,0,12"/><ProgressBar x:Name="Progress" Height="8" Maximum="100" Foreground="#FF9AC6" Background="#37495A" Visibility="Collapsed"/><TextBlock x:Name="InstallLog" Foreground="#B4C7D7" Margin="0,8,0,10" TextWrapping="Wrap"/><Button x:Name="Install" Content="Installer / compléter le moteur" Background="#9A3973" HorizontalAlignment="Left"/></StackPanel></Border></StackPanel>
<StackPanel x:Name="P5" Visibility="Collapsed"><Border Background="#2D203B" CornerRadius="15" Padding="20"><StackPanel><TextBlock Text="Profil graphique de départ" FontSize="22" FontWeight="Bold"/><ListBox x:Name="Presets" DisplayMemberPath="name" Background="#1A2532" Foreground="#EDF2F9" BorderBrush="#40566A" Margin="0,12,0,8" MaxHeight="220"/><TextBlock x:Name="PresetHint" Foreground="#BCCDDD"/><Button x:Name="Apply" Content="Enregistrer ce profil" Background="#9A3973" HorizontalAlignment="Left" Margin="0,12,0,0"/><TextBlock x:Name="PresetState" Foreground="#FFC0DA" Margin="0,8,0,0"/></StackPanel></Border></StackPanel>
<StackPanel x:Name="P6" Visibility="Collapsed"><Border Background="#432A4A" CornerRadius="16" Padding="24"><StackPanel><TextBlock x:Name="FinalTitle" Text="Vérification finale" FontSize="26" FontWeight="Bold" Foreground="#FFC0DA"/><TextBlock x:Name="FinalState" Margin="0,10,0,14"/><WrapPanel><Button x:Name="Play" Content="Lancer le jeu" Background="#9A3973"/><Button x:Name="Optimize" Content="Ouvrir les optimisations"/><Button x:Name="Community" Content="Community"/></WrapPanel></StackPanel></Border></StackPanel>
</Grid></ScrollViewer><Border Grid.Row="2" BorderBrush="#4E355C" BorderThickness="0,1,0,0" Padding="0,12,0,0"><DockPanel><StackPanel DockPanel.Dock="Right" Orientation="Horizontal"><Button x:Name="Back" Content="← Retour"/><Button x:Name="Next" Content="Continuer →" Background="#9A3973" MinWidth="142" Margin="0,0,0,6"/></StackPanel><StackPanel><TextBlock x:Name="StepCount" Foreground="#FFC0DA" FontWeight="SemiBold"/><ProgressBar x:Name="GuideProgress" Height="4" Minimum="0" Maximum="7" Foreground="#FF9AC6" Background="#3D2949" Width="140" HorizontalAlignment="Left" Margin="0,5,0,5"/><TextBlock x:Name="Hint" Foreground="#9FA9BC" FontSize="11" TextWrapping="Wrap" MaxWidth="340"/></StackPanel></DockPanel></Border></Grid></Grid></Window>
'@))
 if(!$SelfTest -or !$preview){$d.Owner=if($script:v614PreviewOwner){$script:v614PreviewOwner}else{$win}}
 $c=@{};foreach($n in 'Steps','Mode','Kicker','Title','Subtitle','Close','Back','Next','StepCount','GuideProgress','Hint','P0','P1','P2','P3','P4','P5','P6','Qbit','LocalTorrent','TorrentState','Evodka','Elarp','Eminixs','Eamd','Ebogdy','EngineNote','Path','Detect','Browse','Folder','GameState','InstallTitle','InstallState','Progress','InstallLog','Install','Presets','PresetHint','Apply','PresetState','FinalTitle','FinalState','Play','Optimize','Community'){$c[$n]=$d.FindName($n)}
 $state=@{step=0;engine='';game='';health=$null;fakeReady=$false;lastBusy=$false;action='';presetsFor=''}
 $labels=@('Bienvenue','Obtenir le jeu','Choisir le moteur','Dossier du jeu','Installation','Optimisation','Première session')
 $sub=@('Prépare ta configuration sans perdre tes données.','Sources autorisées uniquement.','Sélectionne le moteur adapté à ton PC.','Vérifie le chemin local avant de poursuivre.','Installation contrôlée par le moteur existant du launcher.','Choisis un point de départ adapté à ta machine.','Vérifie le résultat et ouvre ta première session.')
 $labels=@($labels|ForEach-Object {Get-VIText $_});$sub=@($sub|ForEach-Object {Get-VIText $_})
 if($preview){$c.Mode.Text=(Get-VIText 'APERÇU · simulation sans écriture')}else{$state.game=Get-V614GameCandidate}
 $refresh={
  $busy=!$preview -and ($script:hubBusy -or $script:job)
  $game=if($preview){[bool]$state.game}else{[bool]($state.game -and (Test-Path -LiteralPath $state.game -PathType Leaf))}
  if($state.engine -and !$preview -and !$busy){try{$state.health=Get-EngineReadiness $state.engine $state.game}catch{$state.health=$null}}
  $h=$state.health;$ready=if($preview){$state.fakeReady}else{[bool]($h -and $h.ready)}
  $c.Kicker.Text='VI STUDIO  /  SETUP'
  $c.Title.Text=$labels[$state.step];$c.Subtitle.Text=$sub[$state.step];$c.StepCount.Text=((Get-VIText 'ÉTAPE')+' '+($state.step+1)+' / 7');$c.GuideProgress.Value=$state.step+1
  $c.Steps.ItemsSource=@(for($i=0;$i -lt 7;$i++){[pscustomobject]@{label=(('{0:00}' -f ($i+1))+'  '+$labels[$i]);bg=if($i -eq $state.step){'#693363'}else{'#211629'};fg=if($i -le $state.step){'#FFE0C3'}else{'#91A3B8'}}})
  for($i=0;$i -lt 7;$i++){$c['P'+$i].Visibility=if($i -eq $state.step){'Visible'}else{'Collapsed'}}
  foreach($id in 'vodka','larp','minixs','amd','bogdy'){$c['E'+$id].Background=[Windows.Media.BrushConverter]::new().ConvertFromString($(if($id -eq $state.engine){'#9A3973'}else{'#35243F'}))}
  $c.EngineNote.Text=if($state.engine){'Sélection : '+$state.engine}else{'Sélectionne un moteur pour continuer.'}
  $c.Path.Text=if($state.game){$state.game}else{'Aucun fichier sélectionné'}
  $c.GameState.Text=if($game){"Fichier local détecté · compatibilité vérifiée à l’étape installation."}else{'Choisis un exécutable local autorisé.'}
  $c.InstallTitle.Text=if($state.engine){'Configuration / '+$state.engine}else{'Installation'}
  $c.InstallState.Text=if($busy){'Opération en cours…'}elseif($ready){'Le moteur est signalé prêt par le launcher.'}elseif($preview){'Simulation : clique sur Installer pour poursuivre.'}elseif(!$h){'État du moteur indisponible.'}elseif(!$h.supported){'Compatibilité non validée sur ce PC. Aucun lancement forcé.'}elseif(!$h.installed){'Moteur non installé ou à réactiver.'}elseif(!$h.deps){'Dépendances à compléter dans le moteur. MiniXS peut les installer ici.'}else{'Installation locale à vérifier.'}
  $c.Progress.Visibility=if($busy){'Visible'}else{'Collapsed'};if($busy){$c.Progress.IsIndeterminate=$hubUI.Progress.IsIndeterminate;$c.Progress.Value=$hubUI.Progress.Value;$c.InstallLog.Text=$hubUI.ActivityDetail.Text+[Environment]::NewLine+$hubUI.LastLine.Text}elseif($state.lastBusy){$c.InstallLog.Text=$hubUI.Status.Text+[Environment]::NewLine+$hubUI.LastLine.Text}
  $state.lastBusy=$busy
  $c.Install.IsEnabled=!$busy -and !$ready -and ($preview -or ($h -and $h.supported -and (!$h.installed -or (!$h.deps -and $state.engine -eq 'minixs'))))
  if($state.step -eq 5 -and $state.presetsFor -ne $state.engine){$state.presetsFor=$state.engine;$c.Presets.ItemsSource=@(Get-V608Presets $state.engine);$c.Presets.SelectedIndex=0}
  $c.Apply.IsEnabled=!$busy -and $state.engine -in 'vodka','amd','minixs' -and [bool]$c.Presets.SelectedItem
  $c.FinalTitle.Text=if($ready){'Prêt pour la première session'}else{'Configuration à vérifier'}
  $c.FinalState.Text=if($preview){"Aperçu simulé : aucun jeu ni moteur réel n’a été modifié."}elseif($ready){'Le contrôle local signale le moteur prêt. Le résultat en jeu reste à confirmer.'}else{'Retourne à Installation pour compléter les éléments manquants.'}
  $c.Play.IsEnabled=$ready -and !$busy -and !$preview -and $state.engine -ne 'bogdy';$c.Optimize.IsEnabled=!$preview -and !$busy;$c.Community.IsEnabled=!$preview -and !$busy
  $c.Next.Content=if($state.step -eq 6){'Terminer'}else{'Continuer →'};$c.Next.IsEnabled=Get-V614GuideCanAdvance $state.step $state.engine $game $ready $busy
  $c.Back.IsEnabled=$state.step -gt 0 -and !$busy;$c.Close.IsEnabled=!$busy
  $c.Hint.Text=if($busy){"L’installation doit se terminer avant de fermer."}elseif($state.step -eq 4 -and !$ready){'Complète les vérifications avant de continuer.'}else{'Tu peux revenir aux étapes précédentes.'}
  foreach($n in 'Mode','EngineNote','GameState','InstallTitle','InstallState','FinalTitle','FinalState','Hint'){$c[$n].Text=Get-VIText ([string]$c[$n].Text)}
  $c.Next.Content=Get-VIText ([string]$c.Next.Content)
 }
 $c.Close.Add_Click({$d.Close()})
 $d.Add_Closing({param($sender,$eventArgs)if(!$preview -and ($script:hubBusy -or $script:job)){$eventArgs.Cancel=$true}})
 $c.Back.Add_Click({if($state.step -gt 0){$state.step--;& $refresh;Animate-Workspace $c['P'+$state.step]}})
 $c.Next.Add_Click({try{
  if(!$c.Next.IsEnabled){return}
  if($state.step -eq 3 -and !$preview){
   if(!$state.game -or !(Test-Path -LiteralPath $state.game -PathType Leaf)){throw 'Fichier local introuvable.'}
   Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs;$hubUI.GamePath.Text=$state.game;$ui.GamePath.Text=Split-Path -Parent $state.game;Store-Preferences;Save-Prefs
  }
  if($state.step -eq 6){$d.Close()}else{$state.step++;& $refresh;Animate-Workspace $c['P'+$state.step]}
 }catch{$c.Hint.Text=$_.Exception.Message}})
 $c.Qbit.Add_Click({if(!$preview){Start-Process 'https://www.qbittorrent.org/download'}})
 $c.LocalTorrent.Add_Click({if($preview){return};try{Open-VIDownloadCenter -Owner $d}catch{$c.TorrentState.Text=$_.Exception.Message}}) foreach($id in 'vodka','larp','minixs','amd','bogdy'){$c['E'+$id].Add_Click({param($sender,$eventArgs)$state.engine=[string]$sender.Tag;$state.fakeReady=$false;& $refresh})}
 $c.Detect.Add_Click({if($preview){$state.game='Exemple / jeu local (simulation)'}else{$state.game=Get-V614GameCandidate};& $refresh})
 $c.Browse.Add_Click({if($preview){$state.game='Exemple / jeu local (simulation)'}else{$f=New-Object Microsoft.Win32.OpenFileDialog;$f.Filter='Exécutable Windows (*.exe)|*.exe';$f.CheckFileExists=$true;if($f.ShowDialog($d)){$state.game=$f.FileName}};& $refresh})
 $c.Folder.Add_Click({try{
  if($preview){$state.game='Exemple / jeu local (simulation)'}else{
   Add-Type -AssemblyName System.Windows.Forms
   $folder=New-Object Windows.Forms.FolderBrowserDialog;$folder.Description='Sélectionner le dossier de ton jeu autorisé';$folder.ShowNewFolderButton=$false
   try{if($folder.ShowDialog() -eq [Windows.Forms.DialogResult]::OK){
    $path=Join-Path $folder.SelectedPath 'game_scarlett_master.exe'
    if(Test-Path -LiteralPath $path -PathType Leaf){$state.game=$path}else{$c.Hint.Text=(Get-VIText 'Aucun fichier attendu ici. Choisis directement le fichier du jeu.');return}
   }}finally{$folder.Dispose()}
  };& $refresh
 }catch{$c.Hint.Text=$_.Exception.Message}})
 $c.Install.Add_Click({try{
  if($preview){$state.fakeReady=$true;& $refresh;return}
  if($script:hubBusy -or $script:job -or !$state.game -or !$state.engine){return}
  if(!(Confirm ('Configurer '+$state.engine+' avec ce fichier local ?'))){return}
  Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs;$hubUI.GamePath.Text=$state.game;$ui.GamePath.Text=Split-Path -Parent $state.game;Store-Preferences;Save-Prefs
  $h=Get-EngineReadiness $state.engine $state.game
  if(!$h.supported){throw 'Moteur non compatible.'}
  if(!$h.installed){
   if($h.recovery.Count -eq 1){Start-Task 'recover' 'Réactivation locale' $false ([string]$h.recovery[0])}
   elseif($h.recovery.Count -gt 1){throw 'Plusieurs versions locales : choisis la version dans la bibliothèque.'}
   elseif($state.engine -eq 'larp'){Start-Task 'install-larp' 'Installation LarpCity'}
   else{Start-Task 'install' ('Installation '+$state.engine)}
  }elseif(!$h.deps -and $state.engine -eq 'minixs'){$hubUI.Deps.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
  else{Update-UI}
  & $refresh
 }catch{$c.InstallLog.Text=$_.Exception.Message}})
 $c.Presets.Add_SelectionChanged({$c.PresetHint.Text=[string]$c.Presets.SelectedItem.hint;$c.Apply.IsEnabled=$state.engine -in 'vodka','amd','minixs' -and [bool]$c.Presets.SelectedItem})
 $c.Apply.Add_Click({try{if(!$preview){if($script:hubId -ne $state.engine){Save-EnginePrefs;$script:hubId=$state.engine;Load-EnginePrefs};Invoke-V608Preset $c.Presets.SelectedItem};$c.PresetState.Text=if($preview){'Simulation : profil enregistré'}else{'Profil enregistré pour le prochain lancement.'}}catch{$c.PresetState.Text=$_.Exception.Message}})
 $c.Play.Add_Click({$state.action='play';$d.Close()})
 $c.Optimize.Add_Click({$state.action='optimize';$d.Close()})
 $c.Community.Add_Click({$state.action='community';$d.Close()})
 $timer=New-Object Windows.Threading.DispatcherTimer;$timer.Interval=[TimeSpan]::FromSeconds(1)
 $timer.Add_Tick({if($state.step -eq 4 -and ($script:hubBusy -or $state.lastBusy)){& $refresh}})
 & $refresh
 if($preview -and $SelfTest -and $script:v614GuideTest){try{& $script:v614GuideTest $c $state}finally{$d.Close()};return}
 $timer.Start();$script:v614GuideOpen=$true
 try{[void]$d.ShowDialog()}finally{$timer.Stop();$script:v614GuideOpen=$false}
 if(!$preview -and $state.action){
  if($state.action -eq 'community'){Show-V609Chat;return}
  Enter-Engine $state.engine
  if($state.action -eq 'optimize'){Invoke-V60Nav 'Optimize'}
  elseif($state.action -eq 'play' -and (Get-EngineReadiness $state.engine $state.game).ready){$hubUI.Play.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))}
 }
}

function Show-V613NewPlayerPreview {
 # Clone the same visual tree from disk. No real launcher event handlers or writes.
 $view=[Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $hubRoot 'hub-embedded.xaml'),[Text.Encoding]::UTF8))
 Set-V613Home $view $false 0 0 $true
 $view.FindName('LibraryPanel').Visibility='Visible';$view.FindName('WorkspacePanel').Visibility='Collapsed'
 foreach($n in 'V60Hero','V611VodkaArt','V611LarpArt','V611MiniArt','V611AmdArt','V611BogdyArt'){if($hubView.FindName($n).Source){$view.FindName($n).Source=$hubView.FindName($n).Source}}
 $d=New-Object Windows.Window;$d.Owner=$win;$d.Title='VIStudio / Aperçu nouveau joueur';$d.Width=1100;$d.Height=820;$d.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#111925');$d.WindowStartupLocation='CenterOwner'
 $root=New-Object Windows.Controls.DockPanel
 $banner=New-Object Windows.Controls.TextBlock;$banner.Text='APERÇU EN LECTURE SEULE · aucun fichier, moteur ou réglage modifié';$banner.Foreground=[Windows.Media.Brushes]::White;$banner.Margin=[Windows.Thickness]::new(15);[Windows.Controls.DockPanel]::SetDock($banner,'Top');[void]$root.Children.Add($banner)
 [void]$root.Children.Add($view);$d.Content=$root
 foreach($n in 'V613StartGuide','V613GuideHome'){$view.FindName($n).Add_Click({Show-V613InstallGuide $true})}
 foreach($n in 'VISupportHome','VISupportHero','V614CommunityHero','V609Chat','V6010Bubble','V609Share','V609Import','V609Discover','OpenStorage','Check','UpdateAll','V58Updates','V608Export','V608Import','V608Game','V608Publisher','V608LarpGraphics','V608BogdyInfo','VodkaCard','LarpCard','MiniCard','AmdCard','BogdyCard'){$ctrl=$view.FindName($n);if($ctrl){$ctrl.ToolTip='Aperçu : action réelle désactivée';$ctrl.IsEnabled=$false}}
 $script:v614PreviewOwner=$d;try{[void]$d.ShowDialog()}finally{$script:v614PreviewOwner=$null}
}

function Initialize-V609Community {
 foreach($n in 'V609Share','V609ShareGraphics'){($hubView.FindName($n)).Add_Click({try{Show-V609Share}catch{Show-Error $_.Exception.Message}})}
 foreach($n in 'V609Import','V609ImportGraphics'){($hubView.FindName($n)).Add_Click({try{Show-V609Import}catch{Show-Error $_.Exception.Message}})}
 ($hubView.FindName('V609Chat')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V614CommunityHero')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 foreach($n in 'V613StartGuide','V613GuideHome'){($hubView.FindName($n)).Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}})}
 if($ui.NativeNavigation.Parent -is [Windows.Controls.Panel]){
  $guide=New-Object Windows.Controls.Button;$guide.Content="Guide d’installation";$guide.HorizontalContentAlignment='Left';$guide.Padding=[Windows.Thickness]::new(11,10,11,10);$guide.Margin=[Windows.Thickness]::new(0,5,0,4)
  $guide.Add_Click({try{Show-V613InstallGuide}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Parent.Children.Add($guide)
 }
 ($hubView.FindName('V612Explore')).Add_Click({($hubView.FindName('V608Favorites')).BringIntoView()})
 ($hubView.FindName('V611Admin')).Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V6010Bubble')).Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
 if($ui.NativeNavigation -is [Windows.Controls.Panel]){
  $communityButton=New-Object Windows.Controls.Button;$communityButton.Content='Community';$communityButton.Margin=[Windows.Thickness]::new(0,5,0,0);$communityButton.Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Children.Add($communityButton)
  $script:v611NativeAdmin=New-Object Windows.Controls.Button;$script:v611NativeAdmin.Content='Mon espace admin';$script:v611NativeAdmin.Margin=[Windows.Thickness]::new(0,5,0,0);$script:v611NativeAdmin.Add_Click({try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}});[void]$ui.NativeNavigation.Children.Add($script:v611NativeAdmin)
 }
 Sync-V611AdminButton
 # Native Larp pages also get a floating button, outside the embedded hub.
 if($win.Content -is [Windows.Controls.Grid]){
  $script:v6010NativeBubble=New-Object Windows.Controls.Button;$b=$script:v6010NativeBubble;$b.FontSize=22;$b.Content=[Windows.Markup.XamlReader]::Parse('<Grid xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" Width="48" Height="48"><TextBlock Text="&#xE8BD;" FontFamily="Segoe MDL2 Assets" FontSize="22" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/><Border x:Name="Badge" Visibility="Collapsed" Background="#E84E65" CornerRadius="10" HorizontalAlignment="Right" VerticalAlignment="Top" Padding="4,2"><TextBlock x:Name="Count" FontSize="10" FontWeight="Bold" Foreground="White"/></Border></Grid>');$script:v615NativeBadge=$b.Content.FindName('Badge');$script:v615NativeBadgeText=$b.Content.FindName('Count');$b.Width=54;$b.Height=54;$b.HorizontalAlignment='Right';$b.VerticalAlignment='Bottom';$b.Margin=[Windows.Thickness]::new(0,0,20,60);$b.Background=[Windows.Media.BrushConverter]::new().ConvertFromString('#9A3973');$b.Style=$hubView.FindResource('V611BubbleStyle');$b.Foreground=[Windows.Media.Brushes]::White;$b.ToolTip='VIStudio Community';$b.Visibility='Collapsed';[Windows.Controls.Grid]::SetColumn($b,1);[Windows.Controls.Grid]::SetRowSpan($b,[Math]::Max(1,$win.Content.RowDefinitions.Count));[Windows.Controls.Panel]::SetZIndex($b,50);[void]$win.Content.Children.Add($b)
  $b.Add_Click({try{Show-V609Chat}catch{Show-Error $_.Exception.Message}})
  $toggle={if($script:v6010NativeBubble){$script:v6010NativeBubble.Visibility=if($ui.NativeNavigation.IsVisible -and !$hubView.IsVisible -and $ui.WizardBar.Visibility -ne 'Visible'){'Visible'}else{'Collapsed'}}}
  $hubView.Add_IsVisibleChanged($toggle);$ui.NativeNavigation.Add_IsVisibleChanged($toggle);$ui.WizardBar.Add_IsVisibleChanged($toggle);& $toggle
 }
 $win.Add_PreviewKeyDown({param($sender,$eventArgs)if($eventArgs.Key -eq [Windows.Input.Key]::A -and [Windows.Input.Keyboard]::Modifiers -eq ([Windows.Input.ModifierKeys]::Control -bor [Windows.Input.ModifierKeys]::Shift)){$eventArgs.Handled=$true;try{Show-V6010Admin}catch{Show-Error $_.Exception.Message}}})
 ($hubView.FindName('V609Discover')).Add_Click({try{Show-V43Extensions}catch{Show-Error $_.Exception.Message}})
 ($hubView.FindName('V609InstallApp')).Add_Click({if(!$script:hubBusy -and !$script:job){Open-V58Updates}})
 ($hubView.FindName('V609UpdateEngines')).Add_Click({$hubUI.UpdateAll.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))})
 ($hubView.FindName('V609Dismiss')).Add_Click({$script:v609Dismissed=$script:v609UpdateKey;($hubView.FindName('V609Alert')).Visibility='Collapsed'})

 # Separate artwork layer, with readable gradient overlay even on first launch.
 foreach($pair in @(@('V611VodkaArt',2),@('V611LarpArt',0),@('V611MiniArt',1),@('V611AmdArt',2),@('V611BogdyArt',1))){
  if($script:v60Images.Count){try{$img=[Windows.Media.Imaging.BitmapImage]::new();$img.BeginInit();$img.CacheOption='OnLoad';$img.DecodePixelWidth=900;$img.UriSource=[Uri]::new($script:v60Images[$pair[1]%$script:v60Images.Count],[UriKind]::Absolute);$img.EndInit();$img.Freeze();($hubView.FindName($pair[0])).Source=$img}catch{}}
 }
 if(!$SelfTest){$script:v609Scan=New-Object Windows.Threading.DispatcherTimer;$script:v609Scan.Interval=[TimeSpan]::FromMinutes(15);$script:v609Scan.Add_Tick({try{Start-HubScan}catch{}});$script:v609Scan.Start();$win.Add_Closed({$script:v609Scan.Stop()})}
}
Initialize-V609Community
Initialize-V612Chrome
Start-V615Badge

Load-EnginePrefs;Resolve-HubGame;Update-UI;Select-Tab 'Play'
