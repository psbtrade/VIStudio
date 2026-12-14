# Local updater core; do not dot-source files downloaded from a release.
$ErrorActionPreference='Stop'
$script:VI58Allowed=@('LARP-Studio.ps1','studio.xaml','studio-validate.ps1','VI Studio/core.ps1','VI Studio/worker.ps1','VI Studio/hub-embedded.ps1','VI Studio/hub-embedded.xaml','VI Studio/v52-ui.ps1','VI Studio/v52-native.ps1','VI Studio/v41-guide-overlay.ps1','VI Studio/v57/Installer-Riptide.ps1','VI Studio/v57/Installer-Riptide-GitHub.ps1','VI Studio/v57/Installer-Riptide-Local.ps1','VI Studio/v57/Installer-Precompile.ps1','VI Studio/v57/Patch-Riptide.ps1','VI Studio/v57/vi57_builder.inc','VI Studio/v57/vi57_draw.inc','VI Studio/v57/vi57_models.inc','VI Studio/v58/Update-Core.ps1','VI Studio/v58/Update-Studio.ps1','VI Studio/v58/version.txt')
function VIHash([string]$p){(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant()}
function VIBlobHash([string]$p){
 $bytes=[IO.File]::ReadAllBytes($p);$header=[Text.Encoding]::ASCII.GetBytes(('blob '+$bytes.Length+[char]0));$buf=New-Object byte[] ($header.Length+$bytes.Length);[Array]::Copy($header,0,$buf,0,$header.Length);[Array]::Copy($bytes,0,$buf,$header.Length,$bytes.Length);$sha=[Security.Cryptography.SHA1]::Create();try{([BitConverter]::ToString($sha.ComputeHash($buf))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
function VINoLink([string]$p){if(Test-Path -LiteralPath $p){if((Get-Item -LiteralPath $p -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Lien refuse : $p"}}}
function VISafe([string]$root,[string]$relative){
 $p=[IO.Path]::GetFullPath($root);$parent=New-Object IO.DirectoryInfo($p);while($parent){VINoLink $parent.FullName;$parent=$parent.Parent}
 foreach($s in $relative.Split('/')){if(!$s -or $s -in '.','..' -or $s -match '[:\\<>|?*\x00-\x1f]' -or $s.EndsWith('.') -or $s.EndsWith(' ')){throw 'Chemin non autorise.'};$p=Join-Path $p $s;VINoLink $p};return $p
}
function VIIdle([string]$Base){
 $processes=@(Get-Process -Name 'VI Studio','LARP Studio','larp','MiniXS','victory','victory-amd','vodka','vodka-launcher','darner','foxhound','game_scarlett_master' -ErrorAction SilentlyContinue)
 foreach($p in Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'"){if($p.ProcessId -ne $PID -and $p.CommandLine -and ($p.CommandLine -match '(?i)LARP-Studio\.ps1|studio-bootstrap\.ps1|v22-worker\.ps1|v43-worker\.ps1|\\VI Studio\\worker\.ps1|Installer-Riptide.*\.ps1')){$processes+=@($p)}}
 if($processes.Count){throw 'Ferme VI Studio, le jeu et les operations de mods avant installation.'}
}
function VIAtomic([string]$src,[string]$dst){
 VINoLink $src;VINoLink $dst;[void][IO.Directory]::CreateDirectory((Split-Path -Parent $dst));$tmp=$dst+'.'+[guid]::NewGuid().ToString('N')+'.tmp';$bak=$tmp+'.bak'
 try{[IO.File]::Copy($src,$tmp,$false);if(Test-Path -LiteralPath $dst -PathType Leaf){[IO.File]::Replace($tmp,$dst,$bak)}else{[IO.File]::Move($tmp,$dst)};if((VIHash $dst) -ne (VIHash $src)){throw 'Copie non conforme.'}}finally{foreach($p in $tmp,$bak){if(Test-Path -LiteralPath $p){Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue}}}
}
function VISyntax([string]$p){if($p.EndsWith('.ps1')){$tokens=$null;$errors=$null;[void][System.Management.Automation.Language.Parser]::ParseFile($p,[ref]$tokens,[ref]$errors);if($errors.Count){throw "Syntaxe invalide : $p / $($errors[0].Message)"}}elseif($p.EndsWith('.xaml')){[xml]$xml=Get-Content -LiteralPath $p -Raw -Encoding UTF8}}
function VISelfTest([string]$Base,[string]$backup){
 foreach($language in 'fr','en','es'){
 $psi=New-Object Diagnostics.ProcessStartInfo;$psi.FileName=Join-Path $PSHOME 'powershell.exe';$psi.Arguments='-NoLogo -NoProfile -STA -ExecutionPolicy Bypass -File "'+(VISafe $Base 'LARP-Studio.ps1')+'" -SelfTest -TestLanguage '+$language;$psi.WorkingDirectory=$Base;$psi.UseShellExecute=$false;$psi.CreateNoWindow=$true;$psi.RedirectStandardOutput=$true;$psi.RedirectStandardError=$true
 $proc=New-Object Diagnostics.Process;$proc.StartInfo=$psi;$out='';$err='';$code=-1;$timeout=$false
 try{if(!$proc.Start()){throw 'Test WPF impossible.'};$o=$proc.StandardOutput.ReadToEndAsync();$e=$proc.StandardError.ReadToEndAsync();if(!$proc.WaitForExit(90000)){$timeout=$true;$proc.Kill();if(!$proc.WaitForExit(5000)){throw 'Test non arrete.'}};$code=$proc.ExitCode;if(!$o.Wait(5000) -or !$e.Wait(5000)){throw 'Journaux indisponibles.'};$out=$o.Result;$err=$e.Result}finally{[IO.File]::WriteAllText((Join-Path $backup ('selftest-'+$language+'.log')),$out);[IO.File]::WriteAllText((Join-Path $backup ('selftest-'+$language+'.err.log')),$err);$proc.Dispose()}
 if($timeout -or $code -ne 0 -or $out -notmatch '(?m)^AUTOTEST OK[ \t\r]*$' -or ![string]::IsNullOrWhiteSpace($err)){throw "Test WPF echoue ($language). Journaux : $backup"}
 }
}
function VIRestore([string]$Base,[string]$backup,$rows){
 foreach($r in @($rows)){if($r.path -cnotin $script:VI58Allowed){throw 'Chemin de sauvegarde interdit.'};$dst=VISafe $Base $r.path;if(!(Test-Path -LiteralPath $dst -PathType Leaf) -or (VIHash $dst) -ne $r.target){throw "Fichier change : $($r.path)"};if($r.existed){$src=VISafe $backup ('files/'+$r.path);if((VIHash $src) -ne $r.old){throw 'Sauvegarde alteree.'}}}
 foreach($r in @($rows)){ $dst=VISafe $Base $r.path;if($r.existed){VIAtomic (VISafe $backup ('files/'+$r.path)) $dst}else{Remove-Item -LiteralPath $dst -Force}}
}
function VIApply([string]$Base,[string]$payload,$manifest,[switch]$Bootstrap){
 VIIdle $Base;foreach($p in 'VI Studio.exe','LARP-Studio.ps1','VI Studio/hub-embedded.ps1'){if(!(Test-Path -LiteralPath (VISafe $Base $p) -PathType Leaf)){throw 'Dossier VI Studio non reconnu.'}}
 $seen=@{};$plan=@();if(@($manifest.files).Count -lt 1 -or @($manifest.files).Count -gt $script:VI58Allowed.Count){throw 'Manifeste incomplet.'}
 foreach($r in $manifest.files){
  if($r.path -cnotin $script:VI58Allowed -or $seen.ContainsKey([string]$r.path)){throw "Chemin interdit ou doublon : $($r.path)"};$seen[[string]$r.path]=$true
  if($r.sha -cnotmatch '^[a-f0-9]{64}$' -or @($r.allowed|Where-Object {$_ -cnotmatch '^[a-f0-9]{64}$'}).Count){throw 'Empreinte invalide.'}
  $src=VISafe $payload $r.path;$dst=VISafe $Base $r.path;if(!(Test-Path -LiteralPath $src -PathType Leaf) -or (VIHash $src) -ne $r.sha){throw "Fichier fourni altere : $($r.path)"};VISyntax $src
  $exists=Test-Path -LiteralPath $dst -PathType Leaf;if(!$exists -and (Test-Path -LiteralPath $dst)){throw 'Destination non standard.'};$old=if($exists){VIHash $dst}else{''};if($old -eq $r.sha){continue};$legacy=$false;if($Bootstrap -and $exists -and $r.legacyBlob){$legacy=(VIBlobHash $dst) -eq $r.legacyBlob};if(($exists -and $old -notin @($r.allowed) -and !$legacy) -or (!$exists -and $r.new -ne $true)){throw "Version locale inconnue : $($r.path)"}
  $plan+= [pscustomobject]@{path=$r.path;old=$old;target=$r.sha;existed=$exists}
 }
 if(!$seen.ContainsKey('VI Studio/v58/version.txt')){throw 'Fichier version obligatoire.'}
 if(!$plan.Count){Write-Host 'Deja installe.';return}
 $backup=VISafe $Base ('VI58-backup-'+[guid]::NewGuid().ToString('N'));[void][IO.Directory]::CreateDirectory($backup)
 foreach($r in $plan){if($r.existed){$src=VISafe $Base $r.path;$dst=VISafe $backup ('files/'+$r.path);VIAtomic $src $dst;if((VIHash $dst) -ne $r.old){throw 'Sauvegarde invalide.'}}}
 ConvertTo-Json -InputObject @($plan) -Depth 6|Set-Content -LiteralPath (Join-Path $backup 'records.json') -Encoding UTF8
 $done=@();try{VIIdle $Base;foreach($r in $plan){$dst=VISafe $Base $r.path;if(($r.existed -and (!(Test-Path -LiteralPath $dst -PathType Leaf) -or (VIHash $dst) -ne $r.old)) -or (!$r.existed -and (Test-Path -LiteralPath $dst))){throw 'Fichier change pendant la verification.'}}
  foreach($r in $plan){$dst=VISafe $Base $r.path;try{VIAtomic (VISafe $payload $r.path) $dst;$done+=@($r)}catch{if((Test-Path -LiteralPath $dst -PathType Leaf) -and (VIHash $dst) -eq $r.target){$done+=@($r)};throw}}
  VISelfTest $Base $backup;Set-Content -LiteralPath (Join-Path $backup 'committed.txt') -Value 'AUTOTEST OK' -Encoding ASCII
 }catch{$failure=$_;if($done.Count){try{VIRestore $Base $backup $done;Write-Host 'Version precedente restauree.' -ForegroundColor Yellow}catch{Write-Host "Restauration incomplete : $backup / $_" -ForegroundColor Red}};throw $failure}
 Write-Host ('Mise a jour installee. Test WPF OK. Sauvegarde : '+$backup) -ForegroundColor Green
}
