param([Parameter(Mandatory=$true)][string]$Base)
$ErrorActionPreference='Stop'
$helper=Join-Path $PSScriptRoot 'Installer-Precompile.ps1'
$tmp=$null
try {
 if(!(Test-Path -LiteralPath $helper -PathType Leaf)){throw 'Installateur local absent.'}
 $Base=[IO.Path]::GetFullPath($Base)
 $repo='psbtrade/VIStudio'
 $headers=@{'User-Agent'='VI-Studio-V57';'Accept'='application/vnd.github+json'}
 [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
 try{$releases=Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases?per_page=100" -Headers $headers -TimeoutSec 30}catch{Start-Process 'https://github.com/psbtrade/VIStudio/releases';throw 'Depot prive ou connexion indisponible. Connecte-toi sur GitHub, telecharge le ZIP Riptide precompile et utilise le choix 2.'}
 $release=$releases | Where-Object {!$_.draft -and $_.prerelease -and $_.tag_name -match '^riptide-v57\.[0-9]+-beta\.[0-9]+$'} | Sort-Object -Property @{Expression={[int](($_.tag_name -split '[.-]')[2])}},@{Expression={[int](($_.tag_name -split '[.-]')[4])}} -Descending | Select-Object -First 1
 if(!$release){Write-Host 'Aucune beta publiee. Le mod actuel reste intact.' -ForegroundColor Yellow;return}
 $zipName='Riptide-V57-Windows-x64.zip'
 $zipAsset=@($release.assets|Where-Object {$_.name -ceq $zipName})
 $hashAsset=@($release.assets|Where-Object {$_.name -ceq ($zipName+'.sha256')})
 if($zipAsset.Count -ne 1 -or $hashAsset.Count -ne 1){throw 'Release incomplete.'}
 if($zipAsset[0].size -le 0 -or $zipAsset[0].size -gt 50MB -or $hashAsset[0].size -le 0 -or $hashAsset[0].size -gt 1024){throw 'Taille de release non valide.'}
 foreach($asset in @($zipAsset[0],$hashAsset[0])){
  $expectedUrl="https://github.com/$repo/releases/download/$($release.tag_name)/$($asset.name)"
  if($asset.browser_download_url -cne $expectedUrl){throw 'URL de release inattendue.'}
 }
 Write-Host ('Beta disponible : '+$release.tag_name+' - mode histoire uniquement, test en jeu requis.')
 if((Read-Host 'Telecharger et verifier cette beta (O/N)') -notmatch '^[Oo]$'){return}
 $tmp=Join-Path ([IO.Path]::GetTempPath()) ('VI-Riptide-'+[guid]::NewGuid().ToString('N'))
 [void][IO.Directory]::CreateDirectory($tmp)
 $zip=Join-Path $tmp $zipName;$hash=Join-Path $tmp ($zipName+'.sha256')
 Invoke-WebRequest -UseBasicParsing -Uri $zipAsset[0].browser_download_url -OutFile $zip -TimeoutSec 120
 Invoke-WebRequest -UseBasicParsing -Uri $hashAsset[0].browser_download_url -OutFile $hash -TimeoutSec 30
 if((Get-Item -LiteralPath $zip).Length -ne $zipAsset[0].size -or (Get-Item -LiteralPath $hash).Length -gt 1024){throw 'Telechargement incomplet.'}
 $expected=(Get-Content -LiteralPath $hash -Raw).Trim()
 if($expected -notmatch '^[a-fA-F0-9]{64}$' -or (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $expected){throw 'Empreinte archive invalide.'}
 if($zipAsset[0].digest -and $zipAsset[0].digest -ne ('sha256:'+$expected.ToLowerInvariant())){throw 'Empreinte GitHub invalide.'}
 Add-Type -AssemblyName System.IO.Compression.FileSystem
 $archive=[IO.Compression.ZipFile]::OpenRead($zip)
 try {
  foreach($name in 'Riptide.asi','Riptide.sha256'){
   $entries=@($archive.Entries|Where-Object {$_.FullName -ceq $name})
   if($entries.Count -ne 1){throw 'Archive incomplete.'}
   $limit=if($name -eq 'Riptide.asi'){50MB}else{1024}
   if($entries[0].Length -le 0 -or $entries[0].Length -gt $limit){throw 'Taille de fichier non valide.'}
   [IO.Compression.ZipFileExtensions]::ExtractToFile($entries[0],(Join-Path $tmp $name),$false)
  }
 }finally{$archive.Dispose()}
 $installed=Join-Path $Base 'Larp\mods\Riptide.asi'
 $binary=Join-Path $tmp 'Riptide.asi'
 $binaryExpected=(Get-Content -LiteralPath (Join-Path $tmp 'Riptide.sha256') -Raw).Trim()
 if($binaryExpected -notmatch '^[a-fA-F0-9]{64}$' -or (Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash -ne $binaryExpected){throw 'Empreinte binaire invalide.'}
 if((Test-Path -LiteralPath $installed -PathType Leaf) -and (Get-FileHash -LiteralPath $installed -Algorithm SHA256).Hash -eq $binaryExpected){Write-Host 'Cette version est deja installee.';return}
 # No downloaded scripts are executed. Use the local helper only.
 $local=Join-Path $tmp 'Installer-Precompile.ps1'
 Copy-Item -LiteralPath $helper -Destination $local
 & (Join-Path $PSHOME 'powershell.exe') -NoLogo -NoProfile -ExecutionPolicy Bypass -File $local -Base $Base
 if($LASTEXITCODE -ne 0){throw 'Installation interrompue.'}
}catch{Write-Host ('Arret : '+$_.Exception.Message) -ForegroundColor Red;exit 1}
finally{if($tmp -and (Test-Path -LiteralPath $tmp)){Remove-Item -LiteralPath $tmp -Recurse -Force}}
