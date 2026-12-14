# V54 experimental visual bridge. It requires the two APIs in the same process.
function Get-V54Target {
 $id=$script:hubId;$h=Get-EngineReadiness $id $hubUI.GamePath.Text
 if(!$h.installed -or $id -notin 'larp','vodka'){throw 'Test guide uniquement pour LarpCity et Vodka installes. Aucun support Scene3D presume.'}
 $r=$h.runtime;$mods=Join-Path $r 'mods';$hook=if($id -eq 'larp'){Join-Path $r 'bin\ViceHook.dll'}else{Join-Path $mods 'ViceHook.dll'}
 if(!('VI53.PeExports' -as [type])){Add-Type -Path (Join-Path $hubRoot 'v53\PeExports.cs')}
 if(!(Test-V52PE $hook)){throw 'ViceHook absent ou incompatible. Installe le mod natif compatible en premier.'}
 $hx=[VI53.PeExports]::Read($hook);foreach($s in 'scriptRegister','scriptUnregister','scriptWait','nativeInit','nativePush64','nativeCall','nativeExists','keyboardHandlerRegister','keyboardHandlerUnregister','blockGameInput','drawRect','drawText','showNotification','logLine','getGameVersion','getHookVersion','spawnObject'){if($s -cnotin $hx){throw "Export ViceHook absent : $s"}}
 $hosts=@();foreach($rel in 'default_emulator.dll','bin\default_emulator.dll'){$p=Join-Path $r $rel;if(Test-V52PE $p){$hosts+=$p}}
 if($hosts.Count -ne 1){throw 'Scene3D non detecte de facon univoque. Le moteur actuel ne peut pas etre declare compatible GLB. Aucun fichier installe.'}
 $ex=[VI53.PeExports]::Read($hosts[0]);foreach($s in 'viper_scene3d_register_glb','viper_scene3d_submit'){if($s -cnotin $ex){throw "Scene3D indisponible : $s. Aucun fichier installe."}}
 [pscustomobject]@{mods=$mods;host=$hosts[0];hook=$hook}
}
function Test-V54Glb([string]$path){
 $f=Get-Item -LiteralPath $path -Force;if($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -lt 20 -or $f.Length -gt 16MB){throw 'GLB invalide ou superieur a 16 Mo.'}
 $b=[IO.File]::ReadAllBytes($f.FullName);if([Text.Encoding]::ASCII.GetString($b,0,4) -cne 'glTF' -or [BitConverter]::ToUInt32($b,4) -ne 2 -or [BitConverter]::ToUInt32($b,8) -ne $b.Length){throw 'En-tete GLB 2.0 invalide.'}
 $n=[BitConverter]::ToUInt32($b,12);if($n -lt 2 -or $n -gt ($b.Length-20) -or $n%4 -ne 0 -or [BitConverter]::ToUInt32($b,16) -ne 0x4e4f534a){throw 'Bloc JSON GLB invalide.'}
 $j=[Text.Encoding]::UTF8.GetString($b,20,[int]$n)|ConvertFrom-Json;if(!$j.asset -or $j.asset.version -ne '2.0' -or !@($j.meshes).Count -or !$j.meshes){throw 'Modele glTF 2.0 absent.'}
 foreach($v in @($j.buffers)+@($j.images)){if($v -and $v.uri -and !([string]$v.uri).StartsWith('data:')){throw 'Fichier externe interdit. Utilise un GLB autonome.'}}
 $offset=20+[long]$n;while($offset -lt $b.Length){if($offset+8 -gt $b.Length){throw 'Bloc tronque.'};$len=[BitConverter]::ToUInt32($b,[int]$offset);if($len%4 -ne 0 -or $offset+8+$len -gt $b.Length){throw 'Longueur de bloc invalide.'};$offset+=8+$len};return $f.FullName
}
function Install-V54Scene([bool]$Custom){
 if($script:hubBusy -or $script:job){throw 'Operation en cours.'};Assert-Idle;$target=Get-V54Target
 $src=Join-Path $hubRoot 'v54';$dst=Join-Path $target.mods 'VISceneLab';$plugin=Join-Path $target.mods 'VISceneLab.asi'
 $path=$null;if($Custom){$d=New-Object Windows.Forms.OpenFileDialog;$d.Filter='Modele glTF binaire (*.glb)|*.glb';try{if($d.ShowDialog() -ne 'OK'){return};$path=Test-V54Glb $d.FileName}finally{$d.Dispose()}}
 if(!(Confirm 'Installer une EXPERIENCE Scene3D visuelle ? Les deux APIs doivent cohabiter en jeu. Collision APPROXIMATIVE via baignoire native visible (C). Assises experimentales avec hash capture. Pas d eau RAGE ni sauvegarde en jeu. Desactive les autres mods Scene3D (slots 32 a 56 partages), puis teste en mode Histoire hors ligne.')){return}
 $plan=@(@{src=(Join-Path $src 'VISceneLab.asi');dst=$plugin;keep=$false});for($i=0;$i -lt 24;$i++){$name='frame{0:00}.glb' -f $i;$plan+=@{src=(Join-Path $src ('frames\'+$name));dst=(Join-Path $dst $name);keep=$false}}
 if($path){$dest=Join-Path $dst 'custom.glb';if(Test-Path -LiteralPath $dest){Assert-PlainTree $dst;if((Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash -LiteralPath $path).Hash){throw 'Un modele personnalise est deja installe. Retire-le avec Retirer le GLB avant de changer de modele.'}};$plan+=@{src=$path;dst=$dest;keep=$false}}
 $plan+=@{src=(Join-Path $src 'scene55.ini');dst=(Join-Path $dst 'scene55.ini');keep=$true}
 # Only a byte-identical previous V54 plugin may be archived automatically. No other binaries replaced.
 $arch=$null; $newHash=(Get-FileHash -LiteralPath (Join-Path $src 'VISceneLab.asi')).Hash
 if(Test-Path -LiteralPath $plugin){Assert-PlainTree $target.mods;$oldHash=(Get-FileHash -LiteralPath $plugin).Hash;if($oldHash -ne $newHash){if($oldHash -notin @('66938c4c3b12621d12511712e51504be56601157686672343921ec0aa6035e8a','fb49558faf4f7a4328c78ab62e82b8d41ad290cbaa9c0dfe5c39e2bb5dc40852')){throw 'Plugin local different de V54 : aucun remplacement.'};$arch=Join-Path $target.mods ('VISceneLab-V54-'+[guid]::NewGuid().ToString('N')+'.bak');[IO.File]::Move($plugin,$arch)}}
 try{Copy-V52ModFiles $plan}catch{if($arch -and !(Test-Path -LiteralPath $plugin)){[IO.File]::Move($arch,$plugin)};throw}
 $hubUI.V54Status.Text='V56 installee. Ctrl+Maj+G / LB+RB+X. Y : mode EDIT / SPA ; assises avec hash requis. Test GTA requis.' 
}
function Remove-V54Custom {
 Assert-Idle;$target=Get-V54Target;$dir=Join-Path $target.mods 'VISceneLab';$file=Join-Path $dir 'custom.glb';if(!(Test-Path -LiteralPath $file -PathType Leaf)){throw 'Aucun modele personnalise.'};Assert-PlainTree $dir
 if(!(Confirm 'Archiver le modele personnalise ? Le jacuzzi reste disponible.')){return};$archive=Join-Path $dir ('custom-'+[guid]::NewGuid().ToString('N')+'.bak');[IO.File]::Move($file,$archive);$hubUI.V54Status.Text='Modele archive : '+$archive
}
$hubUI.V54Check.Add_Click({try{$t=Get-V54Target;$hubUI.V54Status.Text='Exports Scene3D et ViceHook presents sur disque. La cohabitation dans le processus reste a tester.'}catch{$hubUI.V54Status.Text=$_.Exception.Message}})
$hubUI.V54Spa.Add_Click({try{Install-V54Scene $false}catch{Show-Error $_.Exception.Message}})
$hubUI.V54Import.Add_Click({try{Install-V54Scene $true}catch{Show-Error $_.Exception.Message}})
$hubUI.V54Remove.Add_Click({try{Remove-V54Custom}catch{Show-Error $_.Exception.Message}})
$hubUI.V54Docs.Add_Click({Start-Process 'https://github.com/viper-community/viper'})

function Save-V55Scenario {
 Assert-Idle;$t=Get-V54Target;$dir=Join-Path $t.mods 'VISceneLab';$file=Join-Path $dir 'scene55.ini';if(!(Test-Path -LiteralPath $file -PathType Leaf)){throw 'Installe le plugin jacuzzi V55 avant de configurer les assises.'};Assert-PlainTree $dir
 $h=$hubUI.V55Scenario.Text.Trim();if($h -notmatch '^(?:0[xX])?[0-9a-fA-F]{1,8}$' -or ($h -replace '^0[xX]','') -match '^0+$'){throw 'Saisis un hash hexadecimal non nul capture dans le jeu (32 bits).'}
 if(!(Confirm 'Ce hash doit provenir d un vrai scenario assis capture dans GTA. Enregistrer pour les deux assises ?')){return}
 $backup=Join-Path $dir ('scene55-'+[guid]::NewGuid().ToString('N')+'.bak');[IO.File]::Copy($file,$backup,$false);$tmp=$file+'.'+[guid]::NewGuid().ToString('N')+'.tmp';$swap=$tmp+'.bak';try{[IO.File]::WriteAllText($tmp,('[spa]'+[Environment]::NewLine+'scenario='+$h+[Environment]::NewLine),[Text.Encoding]::ASCII);[IO.File]::Replace($tmp,$file,$swap)}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force};if(Test-Path -LiteralPath $swap){Remove-Item -LiteralPath $swap -Force}};$hubUI.V54Status.Text='Hash assis enregistre (non valide en jeu).'
}
$hubUI.V55SaveScenario.Add_Click({try{Save-V55Scenario}catch{Show-Error $_.Exception.Message}})
