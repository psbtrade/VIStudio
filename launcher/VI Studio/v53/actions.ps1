# V53 actions - called from the existing launcher window, not a separate app.
function Get-V53EngineExe {
 $id=$script:hubId;$h=Get-EngineReadiness $id $hubUI.GamePath.Text;if(!$h.installed){throw 'Installe ce moteur avant de modifier son profil NVIDIA.'}
 $rel=switch($id){'larp'{'bin\larp.exe'};'minixs'{'MiniXS.exe'};'amd'{'bin\larp.exe'};'vodka'{'vodka.exe'};'bogdy'{'victory-amd.exe'};default{throw 'Moteur non reconnu.'}}
 $exe=Join-Path $h.runtime $rel;if(!(Test-V52PE $exe)){throw 'Executable moteur x64 non reconnu.'};return [IO.Path]::GetFullPath($exe)
}
function Open-V53Driver {
 if(!('VI53.Driver' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\NvProfiles.cs') -ErrorAction Stop};return [VI53.Driver]::new((Get-V53EngineExe))
}
function Get-V53BackupPath {
 $exe=Get-V53EngineExe;$sha=[Security.Cryptography.SHA256]::Create();try{$key=([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($exe.ToLowerInvariant())))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()};$dir=Join-Path $Hub 'nvidia-profile-backups';Ensure-Dir $dir;return Join-Path $dir ($key+'.json')
}
function Get-V53SnapshotText($s){$lines=@('Profil : '+$s.Profile);for($i=0;$i -lt 4;$i++){$kind=@('Absent','Herite','Predefini','Personnalise')[[int]$s.State[$i]];$lines+=([VI53.Driver]::Names[$i]+': '+$s.Value[$i]+' ('+$kind+')')};return ($lines -join "`r`n")}
function Invoke-V53Nvidia([string]$action){
 if($script:hubBusy -or $script:job){throw 'Une operation est en cours.'};Assert-Idle;$d=$null
 try{$d=Open-V53Driver;$current=$d.ReadAll();$backup=Get-V53BackupPath;$hubUI.V53NvStatus.Text=(Get-V53SnapshotText $current)
  if($action -eq 'read'){return}
  if($action -eq 'apply'){
   if(Test-Path -LiteralPath $backup){throw 'Une sauvegarde active existe. Restaure les reglages avant de reappliquer.'}
   $fps=switch($hubUI.V53Fps.SelectedIndex){1{60};2{90};default{0}};[bool[]]$mask=@($true,$true,$true,($fps -ne 0));[uint32[]]$target=@(1,0,0x60925292,$fps)
   if(!(Confirm ('Appliquer au profil '+$current.Profile+' : performance maximale, FXAA desactive, VSync geree par le jeu, limite FPS '+$(if($fps){$fps}else{'inchangee'})+' ? Le mode performance augmente la consommation. Les profils globaux ne sont pas modifies.'))){return}
   # Write recovery information BEFORE changing the driver. Never replace an active backup.
   $rec=[ordered]@{version=1;exe=(Get-V53EngineExe);profile=$current.Profile;state=@($current.State);value=@($current.Value);mask=@($mask);target=@($target);created=(Get-Date -Format o)}
   $data=ConvertTo-Json -InputObject $rec -Depth 5;$stream=[IO.File]::Open($backup,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None);try{$bytes=[Text.Encoding]::UTF8.GetBytes($data);$stream.Write($bytes,0,$bytes.Length);$stream.Flush($true)}finally{$stream.Dispose()}
   $d.Apply($current.Profile,$current.State,$current.Value,$mask,$target);$d.Dispose();$d=$null;$d=Open-V53Driver;$after=$d.ReadAll();for($i=0;$i -lt 4;$i++){if($mask[$i] -and $after.Value[$i] -ne $target[$i]){throw 'Lecture de controle differente. Sauvegarde conservee : utilise Restaurer.'}}
   $hubUI.V53NvStatus.Text='Applique et relu dans le pilote.'+"`r`n"+(Get-V53SnapshotText $after);return
  }
  if($action -eq 'restore'){
   if(!(Test-Path -LiteralPath $backup)){throw 'Aucune sauvegarde active pour cet executable.'};$rec=Read-Json $backup;if($rec.version -ne 1 -or $rec.exe -ine (Get-V53EngineExe)){throw 'Sauvegarde non reconnue.'}
   if(!(Confirm 'Restaurer seulement les parametres modifies par VI Studio ?')){return};$d.Restore([string]$rec.profile,[int[]]$rec.state,[uint32[]]$rec.value,[bool[]]$rec.mask,[uint32[]]$rec.target);$d.Dispose();$d=$null;$d=Open-V53Driver;$after=$d.ReadAll();for($i=0;$i -lt 4;$i++){if($rec.mask[$i] -and ($after.State[$i] -ne $rec.state[$i] -or $after.Value[$i] -ne $rec.value[$i])){throw 'Restitution non identique (un parametre herite a pu changer). Sauvegarde conservee.'}}
   $archive=$backup+'.restored-'+[guid]::NewGuid().ToString('N');[IO.File]::Move($backup,$archive);$hubUI.V53NvStatus.Text='Reglages anterieurs restaures et relus.'+"`r`n"+(Get-V53SnapshotText $after)
  }
 }finally{if($d){$d.Dispose()}}
}
function Install-V53Native([bool]$Spa){
 if($script:hubBusy -or $script:job){throw 'Une operation est en cours.'};Assert-Idle;$id=$script:hubId;$h=Get-EngineReadiness $id $hubUI.GamePath.Text;if(!$h.installed -or $id -notin 'larp','vodka'){throw 'Installation guidee limitee a LarpCity et Vodka. Autres moteurs non valides.'}
 $r=$h.runtime;$mods=Join-Path $r 'mods';$hook=if($id -eq 'larp'){Join-Path $r 'bin\ViceHook.dll'}else{Join-Path $mods 'ViceHook.dll'};if(!(Test-V52PE $hook)){throw 'Installe Riptide (LarpCity) ou Kerosene (Vodka) depuis VI Studio avant le plugin.'}
 # Parse exports without loading a third-party DLL into the launcher process.
 if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')};$exports=[VI53.PeExports]::Read($hook)
 $src=if($Spa){Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native\bin\VISpaLab.asi'}else{Join-Path $hubRoot 'v53\VIPlaceLab.asi'}
 $need=@('scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion');if(!$Spa){$need+=@('spawnObject','createTexture','drawImage')};foreach($s in $need){if($s -cnotin $exports){throw "ViceHook incompatible : export $s absent."}}
 if(!(Test-V52PE $src)){throw 'Plugin source x64 absent.'};if(!$Spa -and (Test-Path -LiteralPath (Join-Path $mods 'VIHomeStudio.asi'))){throw 'Ancien plugin Home Studio detecte. Ne pas charger deux versions.'}
 if(!(Confirm ('Installer le plugin experimental '+$(if($Spa){'Spa (jacuzzi natif existant)'}else{'VI Place (152 meubles natifs)'})+' pour '+$Catalog[$id].label+' ? Mode Histoire hors ligne seulement. Aucun test en jeu effectue.'))){return}
 $dst=Join-Path $mods (Split-Path -Leaf $src);$plan=@(@{src=$src;dst=$dst;keep=$false});if($Spa){$plan+=@{src=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\native\spa-native.ini';dst=Join-Path $mods 'VISpaLab\spa-native.ini';keep=$true}}
 if(!$Spa){for($i=0;$i -lt 9;$i++){$name='cat'+$i+'.png';$plan+=@{src=(Join-Path $hubRoot ('v53\art\'+$name));dst=(Join-Path (Split-Path -Parent $hook) ('VIPlaceArt\'+$name));keep=$false}}}
 $arch=$null;if(!$Spa -and (Test-Path -LiteralPath $dst)){Assert-PlainTree $mods;$old=(Get-FileHash -LiteralPath $dst).Hash;$new=(Get-FileHash -LiteralPath $src).Hash;if($old -ne $new){if($old -ne '4ab570cf8d964fee26fff36fd3e6c7b677ac97e668a805875f6ceac0619109eb'){throw 'VIPlace local inconnu : aucun remplacement.'};$arch=$dst+'.v55-'+[guid]::NewGuid().ToString('N')+'.bak';[IO.File]::Move($dst,$arch)}}
 try{Copy-V52ModFiles $plan}catch{if($arch -and !(Test-Path -LiteralPath $dst)){[IO.File]::Move($arch,$dst)};throw}
 $hubUI.V53NativeStatus.Text=if($Spa){'Spa installe, desactive par defaut. Calibre un jacuzzi existant. Ctrl+Maj+J.'}else{'Catalogue V56 installe. Ctrl+Maj+B / LB+RB+Y. Riptide : Num +. Images par categorie (illustrations).'}
}
function Import-V53HotTubs {
 $dlg=New-Object Windows.Forms.OpenFileDialog;$dlg.Filter='Export SixNG pools.json|pools.json|JSON|*.json';try{if($dlg.ShowDialog() -ne 'OK'){return};$f=Get-Item -LiteralPath $dlg.FileName;if($f.Length -gt 40MB){throw 'Export trop volumineux.'};$j=Read-Json $f.FullName;$rows=@();foreach($s in @($j.pools)){if($s.kind -notmatch '^(hot.?tub|hot tubs|jacuzzi)$'){continue};if(@($s.position).Count -ne 3){continue};if($s.interior){continue};$xyz=@($s.position|ForEach-Object {[double]$_});if(@($xyz|Where-Object {[double]::IsNaN($_) -or [double]::IsInfinity($_) -or [math]::Abs($_) -gt 100000}).Count){continue};$str=($xyz|ForEach-Object {$_.ToString('0.000',[Globalization.CultureInfo]::InvariantCulture)}) -join ' ';$rows+=[pscustomobject]@{label=([string]$s.name+' | '+$str);xyz=$str};if($rows.Count -ge 500){break}};$hubUI.V53HotTubs.ItemsSource=$rows;$hubUI.V53HotTubs.DisplayMemberPath='label';$hubUI.V53NativeStatus.Text=($rows.Count.ToString()+' jacuzzis exterieurs candidats. Coordonnees a verifier en jeu ; pas de modele importable.')}finally{$dlg.Dispose()}
}
$hubUI.V53NvRead.Add_Click({try{Invoke-V53Nvidia 'read'}catch{Show-Error $_.Exception.Message}})
$hubUI.V53NvApply.Add_Click({try{Invoke-V53Nvidia 'apply'}catch{Show-Error $_.Exception.Message}})
$hubUI.V53NvRestore.Add_Click({try{Invoke-V53Nvidia 'restore'}catch{Show-Error $_.Exception.Message}})
$hubUI.V53NvPanel.Add_Click({try{$exe=Get-V53EngineExe;[System.Windows.Clipboard]::SetText($exe);Start-Process 'control.exe' -ArgumentList '/name NVIDIA.ControlPanel' ;$hubUI.V53NvStatus.Text='Chemin copie : '+$exe+'. Si le panneau ne s ouvre pas, ouvre-le depuis le Bureau.'}catch{Show-Error $_.Exception.Message}})
$hubUI.V53Place.Add_Click({try{Install-V53Native $false}catch{Show-Error $_.Exception.Message}})
$hubUI.V53Spa.Add_Click({try{Install-V53Native $true}catch{Show-Error $_.Exception.Message}})
$hubUI.V53HotImport.Add_Click({try{Import-V53HotTubs}catch{Show-Error $_.Exception.Message}})
$hubUI.V53HotCopy.Add_Click({if($hubUI.V53HotTubs.SelectedItem){[System.Windows.Clipboard]::SetText($hubUI.V53HotTubs.SelectedItem.xyz)}})
$hubUI.V53SpaCfg.Add_Click({try{$h=Get-EngineReadiness $script:hubId $hubUI.GamePath.Text;if(!$h.runtime){throw 'Moteur absent.'};$file=Join-Path $h.runtime 'mods\VISpaLab\spa-native.ini';if(!(Test-Path -LiteralPath $file -PathType Leaf)){throw 'Installe le plugin Spa d abord.'};Start-Process notepad.exe -ArgumentList ('"'+$file+'"')}catch{Show-Error $_.Exception.Message}})
