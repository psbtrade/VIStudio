# Dot-sourced by v29-tools. Install a pinned official console executable only.
function Install-V32PresentMon {
    Assert-Closed
    $dir=Join-Path $Root 'tools\PresentMon';New-Item -ItemType Directory -Force -Path $dir|Out-Null
    $dest=Join-Path $dir 'PresentMon-2.6.1-x64.exe';$tmp=Join-Path $dir ('download-'+[guid]::NewGuid().ToString('N')+'.tmp')
    $url='https://github.com/GameTechDev/PresentMon/releases/download/v2.6.1/PresentMon-2.6.1-x64.exe'
    $hash='809c339627136cb618b1c702a330045614d90bed42a9a4c74f0d817d8142845a'
    try {
        if((Test-Path -LiteralPath $dest -PathType Leaf) -and (Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash -ieq $hash){Write-Host 'PresentMon 2.6.1 deja installe, SHA256 valide.';return}
        Write-Host 'Telechargement de PresentMon console officiel 2.6.1...'
        [Net.ServicePointManager]::SecurityProtocol=[Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $req=[Net.HttpWebRequest]::Create($url);$req.UserAgent='LARP-Studio-V32';$req.Timeout=30000;$req.ReadWriteTimeout=30000
        $resp=$req.GetResponse()
        try{
            if($resp.ResponseUri.Scheme -ne 'https'){throw 'Redirection non HTTPS refusee.'}
            $inputStream=$resp.GetResponseStream();$out=[IO.File]::Open($tmp,[IO.FileMode]::CreateNew)
            try{$buf=New-Object byte[] 65536;$received=0;while(($n=$inputStream.Read($buf,0,$buf.Length)) -gt 0){$received+=$n;if($received -gt 2MB){throw 'Taille inattendue.'};$out.Write($buf,0,$n)}}finally{$out.Dispose();$inputStream.Dispose()}
        }finally{$resp.Dispose()}
        if((Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash -ine $hash){throw 'SHA256 PresentMon incorrect.'}
        if(Test-Path -LiteralPath $dest){$backup=Join-Path (New-Backup 'presentmon-v32') 'PresentMon-2.6.1-x64.exe';Copy-Item -LiteralPath $dest -Destination $backup;[IO.File]::Replace($tmp,$dest,($dest+'.bak'))}else{[IO.File]::Move($tmp,$dest)}
        Write-Host 'PresentMon console installe, empreinte SHA256 officielle verifiee. Aucun service installe.'
    }finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp -Force}}
}
function Get-V32PowerScheme {
    $exe=Join-Path $env:SystemRoot 'System32\powercfg.exe'
    $out=(& $exe /getactivescheme | Out-String)
    if($LASTEXITCODE -ne 0 -or $out -notmatch '[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}'){throw 'Plan alimentation non detecte.'}
    return $Matches[0]
}
function Set-V32PowerScheme([bool]$Restore) {
    Assert-Closed
    $exe=Join-Path $env:SystemRoot 'System32\powercfg.exe';$file=Join-Path $Root 'logs\v32-power-backup.json'
    $before=Get-V32PowerScheme
    $high='8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
    if($Restore){
        if(!(Test-Path -LiteralPath $file)){throw 'Aucun plan precedent sauvegarde.'}
        $rec=Get-Content -LiteralPath $file -Raw -Encoding UTF8|ConvertFrom-Json;$target=[string]$rec.before
        if($target -notmatch '^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$'){throw 'Sauvegarde du plan invalide.'}
    }else{
        $target=$high
        if($before -ieq $high){Write-Host 'Plan haute performance deja actif.';return}
        if(!(Test-Path -LiteralPath $file)){[IO.File]::WriteAllText($file,(@{before=$before;timestamp=(Get-Date -Format o)}|ConvertTo-Json),$Utf8)}
    }
    $list=(& $exe /list|Out-String);if($LASTEXITCODE -ne 0 -or $list -notmatch [regex]::Escape($target)){throw 'Plan absent sur ce PC. Aucun plan cree.'}
    & $exe /setactive $target
    if($LASTEXITCODE -ne 0 -or (Get-V32PowerScheme) -ine $target){throw 'Changement alimentation non confirme.'}
    if($Restore){Remove-Item -LiteralPath $file -Force;Write-Host 'Plan alimentation precedent restaure.'}else{Write-Host 'Haute performance active pour Windows. Restaurer apres le test si souhaite.'}
}
