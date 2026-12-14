# V31 NVIDIA maintenance. Dot-sourced by v29-tools.ps1, Windows PowerShell 5.1.
$script:V31SLNames=@('sl.interposer.dll','sl.common.dll','sl.dlss_g.dll','sl.reflex.dll','sl.pcl.dll','nvngx_dlssg.dll')
$script:V31SLUrl='https://github.com/NVIDIA-RTX/Streamline/releases/download/v2.14.16/streamline-sdk-v2.14.16.zip'
$script:V31SLHash='32041e51db0cab709a271b72a352281b690c2abbd669a827809401a5dd23956b'
function Test-V31SLDirectory([string]$Path) {
    foreach($name in $script:V31SLNames){if(!(Test-Path -LiteralPath (Join-Path $Path $name) -PathType Leaf)){throw "Streamline : fichier manquant $name"}}
    # Separate subprocess so a stalled certificate lookup cannot freeze maintenance.
    $encodedPath=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Path))
    $code=@'
$ErrorActionPreference='Stop'
try {
    foreach($name in 'sl.interposer.dll','sl.common.dll','sl.dlss_g.dll','sl.reflex.dll','sl.pcl.dll','nvngx_dlssg.dll') {
        $f=Join-Path ([Text.Encoding]::Unicode.GetString([Convert]::FromBase64String('__STUDIO_DIR__'))) $name
        $sig=Get-AuthenticodeSignature -LiteralPath $f
        if($sig.Status -ne 'Valid' -or !$sig.SignerCertificate -or $sig.SignerCertificate.Subject -notmatch 'NVIDIA'){throw "Signature NVIDIA non valide : $name ($($sig.Status))"}
    }
    [Console]::WriteLine('STUDIO_SIGNATURES_OK');exit 0
} catch {[Console]::Error.WriteLine($_.Exception.Message);exit 1}
'@
    $code=$code.Replace('__STUDIO_DIR__',$encodedPath)
    $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($code))
    $pi=New-Object Diagnostics.ProcessStartInfo
    $pi.FileName=Join-Path $PSHOME 'powershell.exe';$pi.Arguments="-NoProfile -NonInteractive -EncodedCommand $encoded"; $pi.UseShellExecute=$false;$pi.CreateNoWindow=$true;$pi.RedirectStandardOutput=$true;$pi.RedirectStandardError=$true
    $p=[Diagnostics.Process]::Start($pi)
    try {
        $a=$p.StandardOutput.ReadToEndAsync();$b=$p.StandardError.ReadToEndAsync()
        if(!$p.WaitForExit(90000)){try{$p.Kill()}catch{};throw 'Verification des signatures NVIDIA : delai de 90 secondes depasse. Verifie Internet et les certificats Windows.'}
        $out=$a.GetAwaiter().GetResult();$err=$b.GetAwaiter().GetResult()
        if($p.ExitCode -ne 0 -or $out -notmatch 'STUDIO_SIGNATURES_OK'){throw "Verification des signatures refusee : $err $out"}
    }finally{$p.Dispose()}
}
function Read-V31Heap {
    $exe=Join-Path $Root 'bin\larp.exe'
    $pi=New-Object Diagnostics.ProcessStartInfo
    $pi.FileName=$exe;$pi.Arguments='nv-profile';$pi.WorkingDirectory=$Root
    $pi.UseShellExecute=$false;$pi.CreateNoWindow=$true;$pi.RedirectStandardOutput=$true;$pi.RedirectStandardError=$true
    $p=[Diagnostics.Process]::Start($pi)
    try {
        $a=$p.StandardOutput.ReadToEndAsync();$b=$p.StandardError.ReadToEndAsync()
        if(!$p.WaitForExit(20000)){try{$p.Kill()}catch{};throw 'Lecture NVIDIA : delai de 20 secondes depasse.'}
        $out=$a.GetAwaiter().GetResult();$err=$b.GetAwaiter().GetResult()
        if($p.ExitCode -ne 0){throw "Lecture NVIDIA : code $($p.ExitCode) $err $out"}
        return (($out+"`n"+$err).Trim())
    }finally{$p.Dispose()}
}
function Set-V31Heap([string]$Size) {
    if($Size -notin '1024','2048'){throw 'Valeur Shader Heap non autorisee.'}
    Write-Host 'Lecture du profil NVIDIA avant modification...'
    $before=Read-V31Heap
    Write-Host $before
    $rec=[ordered]@{timestamp=(Get-Date -Format o);requested_mib=[int]$Size;before=$before;after='';state='pending'}
    $record=Join-Path $Root 'logs\v31-heap.json'
    [IO.File]::WriteAllText($record,($rec|ConvertTo-Json),$Utf8)
    try {
        if($before -match ('(?i)shader heap\s+'+$Size+'\s+MiB\b') -and $before -notmatch '(?i)basename lookup did not identify the same profile'){
            $rec.after=$before;$rec.state='verified';Write-Host "Shader Heap deja a $Size Mio.";return
        }
        $ticket=[guid]::NewGuid().ToString('N')
        $deadline=[DateTime]::UtcNow.AddSeconds(90).Ticks
        $result=Join-Path $Root ('logs\heap-admin-'+$ticket+'.json')
        $broker=Join-Path $Root 'v32-uac-broker.ps1'
        $arg='-NoLogo -NoProfile -ExecutionPolicy Bypass -File "'+$broker+'" -Size '+$Size+' -Ticket '+$ticket+' -Deadline '+$deadline
        Write-Host 'Autorisation Windows : une fenetre dediee va demander les droits administrateur.'
        Write-Host 'Si aucune demande ne s affiche, utiliser SHADER-HEAP-ADMIN.cmd (clic droit administrateur).'
        $bp=Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arg -WorkingDirectory $Root -WindowStyle Normal -PassThru
        $clock=[Diagnostics.Stopwatch]::StartNew()
        try {
            while(!(Test-Path -LiteralPath $result -PathType Leaf)){
                if($clock.Elapsed.TotalSeconds -gt 160){throw 'Autorisation ou execution non confirmee. La demande expire apres 90 s. Relire le statut NVIDIA avant de reessayer.'}
                Start-Sleep -Milliseconds 500
            }
            $admin=Get-Content -LiteralPath $result -Raw -Encoding UTF8|ConvertFrom-Json
            if($admin.output){Write-Host $admin.output}
            if($admin.state -ne 'completed'){throw ('Autorisation ou commande refusee : '+$admin.error)}
        }finally{$bp.Dispose()}
        Write-Host 'Relecture independante du profil NVIDIA...'
        $rec.after=Read-V31Heap
        Write-Host $rec.after
        # A basename status with another profile is not proof of the effective executable setting.
        $own=[regex]::Escape((Join-Path $Root 'bin\larp.exe'))
        $lines=@($rec.after -split '\r?\n' | Where-Object {$_ -match ('(?i)^\s*(?:larp\.exe|'+$own+')\s*:.*shader heap\s+')})
        if($lines.Count -ne 1 -or $lines[0] -notmatch ('(?i)shader heap\s+'+$Size+'\s+MiB\b') -or $rec.after -match '(?i)basename lookup did not identify the same profile'){
            $rec.state='unconfirmed';throw 'Commande terminee mais valeur effective non confirmee pour larp.exe. Consulte le journal.'
        }
        $rec.state='verified'
        Write-Host "Shader Heap $Size Mio confirme. Applicable au prochain lancement du jeu."
    }catch{if($rec.state -ne 'unconfirmed'){$rec.state='error'};$rec['error']=$_.Exception.Message;throw}
    finally{[IO.File]::WriteAllText($record,($rec|ConvertTo-Json),$Utf8)}
}
function Get-V31Download([string]$Path) {
    [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $req=[Net.HttpWebRequest]::Create($script:V31SLUrl)
    $req.UserAgent='LARP-Studio-V31';$req.Timeout=30000;$req.ReadWriteTimeout=30000;$req.AllowAutoRedirect=$true
    $resp=$req.GetResponse()
    try {
        if($resp.ResponseUri.Scheme -ne 'https'){throw 'Redirection non HTTPS refusee.'}
        $total=$resp.ContentLength
        if($total -gt 350MB){throw 'Archive NVIDIA trop grande.'}
        $inputStream=$resp.GetResponseStream();$outputStream=[IO.File]::Open($Path,[IO.FileMode]::CreateNew)
        try {
            $buf=New-Object byte[] 262144;$received=[long]0;$last=-5;$lastMiB=-16;$clock=[Diagnostics.Stopwatch]::StartNew()
            while(($n=$inputStream.Read($buf,0,$buf.Length)) -gt 0){
                $received+=$n;if($received -gt 350MB -or $clock.Elapsed.TotalMinutes -gt 15){throw 'Limite de taille ou de temps du telechargement atteinte.'}
                $outputStream.Write($buf,0,$n)
                if($total -le 0 -and [math]::Floor($received/1MB) -ge ($lastMiB+16)){$lastMiB=[int][math]::Floor($received/1MB);Write-Host "Streamline : $lastMiB Mio recus"}
                if($total -gt 0){$pct=[int][math]::Floor(100*$received/$total);if($pct -ge $last+5){Write-Host "STUDIO_PROGRESS=$pct";Write-Host "Streamline : $pct % telecharges";$last=$pct}}
            }
            if($total -gt 0 -and $received -ne $total){throw 'Telechargement incomplet.'}
        }finally{$outputStream.Dispose();$inputStream.Dispose()}
    }finally{$resp.Dispose()}
}
function Install-V31Streamline([string]$Source) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $temp=Join-Path $Root ('bin\.studio-sl-'+[guid]::NewGuid().ToString('N'))
    $stage=Join-Path $temp 'ready';$archive=Join-Path $temp 'sdk.zip';$dest=Join-Path $Root 'bin\streamline'
    New-Item -ItemType Directory -Path $stage -Force|Out-Null
    $backup=$null;$swapped=$false
    try {
        if($Source){$archive=(Resolve-Path -LiteralPath $Source).Path;if([IO.Path]::GetExtension($archive) -ine '.zip'){throw 'Choisis le ZIP SDK officiel.'}}
        else{Write-Host 'Telechargement officiel NVIDIA Streamline SDK 2.14.16 (263 Mio)...';Get-V31Download $archive}
        Write-Host 'STUDIO_PROGRESS=indeterminate'
        Write-Host 'Verification SHA256 du SDK officiel...'
        if((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ine $script:V31SLHash){throw 'SHA256 incorrect : seul streamline-sdk-v2.14.16.zip officiel est accepte.'}
        $zip=[IO.Compression.ZipFile]::OpenRead($archive)
        try {
            foreach($name in $script:V31SLNames){
                $pattern='(?i)(^|/)bin/x64/'+[regex]::Escape($name)+'$'
                $entries=@($zip.Entries|Where-Object {($_.FullName -replace '\\','/') -match $pattern})
                if($entries.Count -ne 1 -or $entries[0].Length -le 0 -or $entries[0].Length -gt 150MB){throw "DLL SDK absente ou ambigue : $name"}
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entries[0],(Join-Path $stage $name),$false)
            }
        }finally{$zip.Dispose()}
        Write-Host 'Verification des six signatures NVIDIA (Windows peut contacter les serveurs de certificats)...'
        Test-V31SLDirectory $stage
        Assert-Closed
        if(Test-Path -LiteralPath $dest){Assert-PlainDirectory $dest;$backup=Join-Path (New-Backup 'streamline-v31') 'streamline';Move-Item -LiteralPath $dest -Destination $backup}
        try {
            Move-Item -LiteralPath $stage -Destination $dest;$swapped=$true
            Test-V31SLDirectory $dest
        }catch{
            if($swapped -and (Test-Path -LiteralPath $dest)){Move-Item -LiteralPath $dest -Destination (Join-Path $temp 'rejected')}
            if($backup -and (Test-Path -LiteralPath $backup) -and !(Test-Path -LiteralPath $dest)){Move-Item -LiteralPath $backup -Destination $dest}
            throw
        }
        $record=[ordered]@{timestamp=(Get-Date -Format o);version='2.14.16';sha256=$script:V31SLHash;files=$script:V31SLNames;backup=$backup;state='verified'}
        [IO.File]::WriteAllText((Join-Path $Root 'logs\v31-streamline.json'),($record|ConvertTo-Json),$Utf8)
        Write-Host 'Streamline installe : six DLL signees verifiees. Activation dans Graphismes au prochain lancement.'
    }finally{if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue}}
}
