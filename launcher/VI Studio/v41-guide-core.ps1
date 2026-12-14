# Shared, read-only guide discovery; explicit key change is a separate action.
$script:V41GuideDirectory=$PSScriptRoot
function Get-V41Controls([string]$Engine) {
 switch($Engine){
  'minixs' { [pscustomobject]@{name='MiniXS';settings='F1 / F10';fps='F3';nativeMod='';accent='#96C5FF';reserved=@('F1','F3','F10','F12')} }
  'amd' { [pscustomobject]@{name='LARP AMD';settings='F10';fps='F9';nativeMod='';accent='#F8A29B';reserved=@('F7','F9','F10')} }
  'bogdy' { [pscustomobject]@{name='VIctory Bogdy';settings='F1';fps='F9';nativeMod='F2';accent='#D9B6F4';reserved=@('F1','F2','F9')} }
  default { [pscustomobject]@{name='LarpCity NVIDIA';settings='F10';fps='F9';nativeMod='';accent='#B2E18D';reserved=@('F7','F9','F10')} }
 }
}
function Convert-V41Key([string]$Value) {
 $v=$Value.Trim().ToUpperInvariant();$n=0
 if($v -match '^0X[0-9A-F]{1,4}$'){$n=[Convert]::ToInt32($v.Substring(2),16)}elseif([int]::TryParse($v,[ref]$n)){}else{return $v}
 if($n -ge 112 -and $n -le 135){return ('F'+($n-111))};if($n -eq 45){return 'INSERT'};if($n -ge 65 -and $n -le 90){return ([string][char]$n)};return ('VK '+$n)
}
function Get-V41Mod([string]$Engine,[string]$Runtime,[bool]$Allowed=$true) {
 $runner=if($Engine -in 'larp','amd'){Join-Path $Runtime 'bin'}else{$Runtime}
 $dirs=@((Join-Path $Runtime 'mods'),(Join-Path $runner 'mods'),$runner) | Select-Object -Unique
 $modDirs=@(foreach($d in $dirs){foreach($n in 'MenyooDX12.dll','menyoo.dll'){if(Test-Path -LiteralPath (Join-Path $d $n) -PathType Leaf){$d;break}}})
 $disabled=@(foreach($d in $dirs){if(Test-Path -LiteralPath (Join-Path $d 'MenyooDX12.dll.disabled') -PathType Leaf){$d}})
 if(!$Allowed){return [pscustomobject]@{key='';text='Desactive pour cette session';config='';conflict=$false}}
 if(!$modDirs.Count){return [pscustomobject]@{key='';text=if($disabled.Count){'Desactive'}else{'Non detecte'};config='';conflict=$false}}
 if($modDirs.Count -ne 1 -or $disabled.Count){return [pscustomobject]@{key='';text='Installation ambigue';config='';conflict=$false}}
 $paths=@((Join-Path $modDirs[0] 'menyooStuff\menyooConfig.ini'),(Join-Path $runner 'menyooStuff\menyooConfig.ini'),(Join-Path $Runtime 'menyooStuff\menyooConfig.ini')) | Select-Object -Unique
 $configs=@($paths|Where-Object {Test-Path -LiteralPath $_ -PathType Leaf})
 if($configs.Count -ne 1){return [pscustomobject]@{key='';text='Configuration non unique / absente';config='';conflict=$false}}
 $config=$configs[0];$sec='';$keys=@(foreach($line in [IO.File]::ReadAllLines($config)){if($line -match '^\s*\[([^\]]+)\]'){$sec=$Matches[1].Trim()}elseif($sec -ieq 'settings' -and $line -match '^\s*open_key\s*=\s*([^;#]+)') {Convert-V41Key $Matches[1]}})
 if($keys.Count -ne 1 -or !$keys[0]){return [pscustomobject]@{key='';text='Touche non confirmee';config='';conflict=$false}}
 $key=$keys[0];$conflict=$key -in (Get-V41Controls $Engine).reserved
 [pscustomobject]@{key=$key;text=if($conflict){$key+' (conflit possible)'}else{$key+' (configuration)'};config=$config;conflict=$conflict}
}
function Set-V41ModKey([string]$Engine,[string]$Runtime,[string]$Key){
 if($Key -notin 'F4','F5','F6','INSERT'){throw 'Touche non autorisee.'}
 if(Get-Process -Name larp,MiniXS,victory-amd,game_scarlett_master -ErrorAction SilentlyContinue){throw 'Fermer le jeu avant de modifier la touche.'}
 $m=Get-V41Mod $Engine $Runtime
 if(!$m.config){throw 'Activer Menyoo et verifier son installation avant de modifier la touche.'}
 if($Key -in (Get-V41Controls $Engine).reserved){throw 'Touche reservee au moteur.'}
 $file=Get-Item -LiteralPath $m.config -Force;$node=$file;while($node){if($node.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Configuration liee : modification refusee.'};if($node -is [IO.FileInfo]){$node=$node.Directory}else{$node=$node.Parent}}
 $reader=[IO.StreamReader]::new($m.config,[Text.Encoding]::UTF8,$true);try{$contents=$reader.ReadToEnd();$encoding=$reader.CurrentEncoding}finally{$reader.Dispose()}
 $section='';$count=0;$lines=@(foreach($line in [regex]::Split($contents,'\r?\n')){if($line -match '^\s*\[([^\]]+)\]'){$section=$Matches[1].Trim()};if($section -ieq 'settings' -and $line -match '^\s*open_key\s*='){$count++;$line -replace '^\s*open_key\s*=\s*[^;#]*',('open_key = '+$Key+' ')}else{$line}})
 if($count -ne 1){throw 'Touche ambigue ; aucune modification.'}
 $backup=$m.config+'.vi41-'+[guid]::NewGuid().ToString('N')+'.bak';$temp=$m.config+'.'+[guid]::NewGuid().ToString('N')+'.tmp';try{[IO.File]::WriteAllText($temp,($lines -join "`r`n"),$encoding);[IO.File]::Replace($temp,$m.config,$backup)}finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Force}}
 return $backup
}
function Show-V41KeyDialog([string]$Engine,[string]$Runtime){
 $m=Get-V41Mod $Engine $Runtime;$c=Get-V41Controls $Engine
 $form=New-Object Windows.Forms.Form;$form.Text='VI Studio - Commandes';$form.Width=420;$form.Height=240;$form.StartPosition='CenterScreen';$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false;$form.MinimizeBox=$false;$form.BackColor=[Drawing.Color]::FromArgb(20,25,39);$form.ForeColor=[Drawing.Color]::White
 $label=New-Object Windows.Forms.Label;$label.SetBounds(18,18,370,76);$label.Text="$($c.name)`r`nReglages : $($c.settings)     FPS : $($c.fps)`r`nMenyoo : $($m.text)";$form.Controls.Add($label)
 $choice=New-Object Windows.Forms.ComboBox;$choice.SetBounds(18,100,190,28);$choice.DropDownStyle='DropDownList';$choice.Items.AddRange([object[]]@('F4','F5','F6','INSERT'));$choice.SelectedIndex=0;if($m.key -in $choice.Items){$choice.SelectedItem=$m.key};$form.Controls.Add($choice)
 $apply=New-Object Windows.Forms.Button;$apply.Text='Appliquer';$apply.SetBounds(220,98,150,30);$apply.ForeColor=[Drawing.Color]::Black;$apply.Enabled=[bool]$m.config;$form.Controls.Add($apply)
 $tip=New-Object Windows.Forms.Label;$tip.SetBounds(18,142,370,48);$tip.Text='Guide en jeu : Ctrl + Maj + F11. La modification de Menyoo est facultative et sauvegardee.';$form.Controls.Add($tip)
 $apply.Add_Click({try{$backup=Set-V41ModKey $Engine $Runtime ([string]$choice.SelectedItem);[void][Windows.Forms.MessageBox]::Show('Touche enregistree. Sauvegarde : '+$backup,'VI Studio');$form.Close()}catch{[void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'VI Studio')}})
 try{[void]$form.ShowDialog()}finally{$form.Dispose()}
}
function Start-V41Guide([string]$Engine,[string]$Runtime,[string]$LogPath,[bool]$Allowed=$true,[bool]$Metrics=$false){
 $helper=Join-Path $script:V41GuideDirectory 'v41-guide-overlay.ps1';if(!(Test-Path -LiteralPath $helper)){throw 'Guide V41 absent.'}
 $argsLine='-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "'+$helper+'" -Engine '+$Engine+' -Runtime "'+$Runtime+'" -WorkerPid '+$PID+' -SessionStart "'+[datetimeoffset]::Now.ToString('o')+'" -LogPath "'+$LogPath+'"'
 if(!$Allowed){$argsLine+=' -SuppressMod'};if($Metrics){$argsLine+=' -Metrics'}
 Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $argsLine -WindowStyle Hidden -PassThru
}
function Stop-V41Guide($Process){if($Process){try{if(!$Process.HasExited){$Process.Kill()};$Process.Dispose()}catch{}}}

# V42: local launcher artwork, independent of the title and its shaders.
function Get-V42GuideLogo {
 $file=Join-Path $script:V41GuideDirectory 'guide-logo.png'
 if(!(Test-Path -LiteralPath $file -PathType Leaf)){return $null}
 $bitmap=New-Object Windows.Media.Imaging.BitmapImage
 $bitmap.BeginInit();$bitmap.CacheOption=[Windows.Media.Imaging.BitmapCacheOption]::OnLoad
 $bitmap.UriSource=[Uri]::new([IO.Path]::GetFullPath($file),[UriKind]::Absolute)
 $bitmap.EndInit();$bitmap.Freeze();return $bitmap
}

# V43 guide preferences, scoped to each engine. Default Pause/Break, fallback chord unchanged.
function Get-V43GuidePref([string]$Engine,[string]$Runtime='') {
 $file=Join-Path (Split-Path -Parent $script:V41GuideDirectory) 'Engines\guide-keys.json';$key='PAUSE';$mode='Complet'
 try{if(Test-Path -LiteralPath $file){$j=Get-Content -LiteralPath $file -Raw -Encoding UTF8|ConvertFrom-Json;$p=$j.$Engine;if($p.key -in 'PAUSE','SCROLLLOCK','F8','F11'){$key=$p.key};if($p.mode -in 'Complet','Compact','Minimal'){$mode=$p.mode}}}catch{}
 if($Runtime){try{$m=Get-V41Mod $Engine $Runtime;if($m.key -eq $key -or ($key -eq 'PAUSE' -and $m.key -eq 'VK 19') -or ($key -eq 'SCROLLLOCK' -and $m.key -eq 'VK 145')){$key='FALLBACK'}}catch{}}
 $vk=switch($key){'PAUSE'{19};'SCROLLLOCK'{145};'F8'{119};'F11'{122};default{0}};$label=switch($key){'PAUSE'{'Pause'};'SCROLLLOCK'{'Arrêt défil'};'FALLBACK'{'Ctrl + Maj + F11'};default{$key}}
 [pscustomobject]@{key=$key;vk=$vk;label=$label;mode=$mode}
}
function Show-V43GuideDialog {
 Add-Type -AssemblyName System.Windows.Forms,System.Drawing
 $form=New-Object Windows.Forms.Form;$form.Text='VI Studio · Guide en jeu';$form.Width=480;$form.Height=355;$form.StartPosition='CenterScreen';$form.FormBorderStyle='FixedDialog';$form.MaximizeBox=$false;$form.MinimizeBox=$false
 $engineBox=New-Object Windows.Forms.ComboBox;$engineBox.SetBounds(18,18,420,28);$engineBox.DropDownStyle='DropDownList';$engineBox.Items.AddRange([object[]]@('larp','minixs','amd','bogdy'));$engineBox.SelectedIndex=0;$form.Controls.Add($engineBox)
 $keyBox=New-Object Windows.Forms.ComboBox;$keyBox.SetBounds(18,65,420,28);$keyBox.DropDownStyle='DropDownList';$keyBox.Items.AddRange([object[]]@('PAUSE','SCROLLLOCK','F8','F11'));$form.Controls.Add($keyBox)
 $modeBox=New-Object Windows.Forms.ComboBox;$modeBox.SetBounds(18,112,420,28);$modeBox.DropDownStyle='DropDownList';$modeBox.Items.AddRange([object[]]@('Complet','Compact','Minimal'));$form.Controls.Add($modeBox)
 $tip=New-Object Windows.Forms.Label;$tip.SetBounds(18,155,420,96);$tip.Text='Pause est le choix par défaut. F8/F11 peuvent être utilisés par certains mods ou jeux : tester et choisir une autre touche en cas de conflit. Ctrl + Maj + F11 reste toujours disponible. Ctrl + Alt + M change le mode en jeu.';$form.Controls.Add($tip)
 $btn=New-Object Windows.Forms.Button;$btn.SetBounds(18,260,420,35);$btn.Text='Enregistrer pour ce moteur (prochaine session)';$form.Controls.Add($btn)
 $load={ $p=Get-V43GuidePref ([string]$engineBox.SelectedItem);$keyBox.SelectedItem=$p.key;$modeBox.SelectedItem=$p.mode };$engineBox.Add_SelectedIndexChanged($load);& $load
 $btn.Add_Click({try{$file=Join-Path (Split-Path -Parent $script:V41GuideDirectory) 'Engines\guide-keys.json';$j=@{};if(Test-Path -LiteralPath $file){$old=Get-Content -LiteralPath $file -Raw -Encoding UTF8|ConvertFrom-Json;foreach($p in $old.PSObject.Properties){if($p.Name -in 'larp','minixs','amd','bogdy'){$j[$p.Name]=$p.Value}}};$id=[string]$engineBox.SelectedItem;$k=[string]$keyBox.SelectedItem;if($k -in (Get-V41Controls $id).reserved){throw 'Touche utilisée par le moteur.'};$j[$id]=@{key=$k;mode=[string]$modeBox.SelectedItem};[void][IO.Directory]::CreateDirectory((Split-Path -Parent $file));$tmp=$file+'.'+[guid]::NewGuid().ToString('N')+'.tmp';[IO.File]::WriteAllText($tmp,(ConvertTo-Json $j -Depth 5),[Text.UTF8Encoding]::new($false));if(Test-Path -LiteralPath $file){[IO.File]::Replace($tmp,$file,($file+'.bak'))}else{[IO.File]::Move($tmp,$file)};$form.Close()}catch{[void][Windows.Forms.MessageBox]::Show($_.Exception.Message,'VI Studio')}})
 try{[void]$form.ShowDialog()}finally{$form.Dispose()}
}
