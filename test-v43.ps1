$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'core.ps1')
. (Join-Path $PSScriptRoot 'v43-extensions.ps1')
function Assert-True([bool]$Condition,[string]$Message){if(!$Condition){throw $Message}}
function Assert-Rejected([scriptblock]$Action){$rejected=$false;try{& $Action|Out-Null}catch{$rejected=$true};if(!$rejected){throw 'Entree non rejetee.'}}
$tmp=Join-Path ([IO.Path]::GetTempPath()) ('vi43-test-'+[guid]::NewGuid().ToString('N'));Ensure-Dir $tmp;$Hub=$tmp
try{
 Assert-True ((Get-V43Repo 'https://github.com/Test-Owner/test_repo/releases/latest') -ceq 'Test-Owner/test_repo') 'Repo valide refuse.'
 foreach($bad in 'http://github.com/test/repo','https://github.com.evil.example/test/repo','https://user@github.com/test/repo','https://github.com/test/repo/../../foo','https://github.com/test/repo?x=1','https://github.com/test/repo/blob/main/script.ps1'){Assert-Rejected {Get-V43Repo $bad}}
 $repo='Fixture/Test';$root=Get-V43Root $repo 'engine';$p=Join-Path (Join-Path $root 'versions') 'v1-abcdef123456';Ensure-Dir $p
 $b=New-Object byte[] 512;$b[0]=0x4D;$b[1]=0x5A;$b[60]=128;$b[128]=0x50;$b[129]=0x45;$b[132]=0x64;$b[133]=0x86;[IO.File]::WriteAllBytes((Join-Path $p 'MiniXS.exe'),$b)
 $entry=[pscustomobject]@{repo=$repo;kind='engine';version='v1-abcdef123456';tag='v1';asset='MiniXS.exe';hash=('a'*64);previous='';entrypoint='MiniXS.exe';adapter='mini'}
 Assert-True (Test-V43X64 (Join-Path $p 'MiniXS.exe')) 'Detection PE x64 echouee.'
 Assert-True (@(Get-V43Files $entry).Count -eq 1) 'Detection binaire echouee.'
 Assert-Rejected {Get-V43File $entry '..\MiniXS.exe'}
 Assert-True (@(Get-V43Profiles $entry).Count -eq 5) 'Profils par defaut absents.'
 Write-Json (Join-Path $p 'vi-studio.json') @{schema=1;adapter='minixs';profiles=@(@{name='Test Qualite';res='1440p';dlss='quality';fg='2x'})}
 Assert-True ((Get-V43Plan $entry 'Test Qualite' 'Series S').res -eq '1440p') 'Profil manifeste absent.'
 Write-Json (Join-Path $p 'vi-studio.json') @{schema=1;adapter='minixs';profiles=@(@{name='Test';res='; invalid';dlss='quality';fg='2x'})}
 Assert-True (@(Get-V43Profiles $entry).Count -eq 5) 'Manifest invalide non ignore.'
 Write-Json (Join-Path $root 'current.json') $entry;Assert-True (@(Get-V43Entries).Count -eq 1) 'Catalogue non conserve.'
 Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
 $w=[Windows.Markup.XamlReader]::Parse([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'v43-extensions.xaml')));try{foreach($n in 'RepoUrl','Library','Kind','Discover','Assets','Install','State','Files','Adapter','Profile','Play','Target','ModOn','ModOff','Rollback','Activity','Log'){Assert-True ([bool]$w.FindName($n)) ('Controle absent '+$n)}}finally{$w.Close()}
 foreach($id in 'larp','minixs','amd','bogdy'){$pref=Get-V43GuidePref $id;Assert-True ($pref.mode -in 'Complet','Compact','Minimal') 'Guide invalide.'}
 Write-Host 'OK : catalogue, liens, binaire x64, profils valides et invalides, controles WPF, preferences guide. Aucun code tiers execute.'
}finally{Remove-Item -LiteralPath $tmp -Recurse -Force}
