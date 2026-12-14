$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'v41-guide-core.ps1')
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('VI41-'+[guid]::NewGuid().ToString('N'))
try {
 $mods=Join-Path $fixture 'mods';$stuff=Join-Path $mods 'menyooStuff';[void][IO.Directory]::CreateDirectory($stuff)
 $dll=Join-Path $mods 'MenyooDX12.dll';$ini=Join-Path $stuff 'menyooConfig.ini';[IO.File]::WriteAllText($dll,'fixture');[IO.File]::WriteAllText($ini,"[settings]`r`nopen_key = 118`r`n[other]`r`nopen_key = F10`r`n")
 if((Get-V41Mod 'minixs' $fixture).key -ne 'F7'){throw 'VK 118 incorrect'}
 if(!(Get-V41Mod 'larp' $fixture).conflict){throw 'Conflit F7 absent'}
 if((Get-V41Mod 'minixs' $fixture $false).key){throw 'Mod desactive mal indique'}
 $backup=Set-V41ModKey 'minixs' $fixture 'F4';if(!(Test-Path -LiteralPath $backup) -or (Get-V41Mod 'minixs' $fixture).key -ne 'F4'){throw 'Remapping non confirme'}
 if([IO.File]::ReadAllText($ini) -notmatch '\[other\]\s+open_key = F10'){throw 'Autre section modifiee'}
 Move-Item -LiteralPath $dll -Destination ($dll+'.disabled');if((Get-V41Mod 'minixs' $fixture).key){throw 'DLL inactive mal detectee'}
 foreach($id in 'minixs','larp','amd','bogdy'){if(!(Get-V41Controls $id).fps){throw 'Guide moteur absent'}}
 Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
 $src=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'v41-guide-overlay.ps1'));$x=[regex]::Match($src,'(?s)<Window xmlns=.*?</Window>').Value;if(!$x){throw 'XAML absent'};$w=[Windows.Markup.XamlReader]::Parse($x);foreach($name in 'StudioLogo','EngineName','Status','SettingsKey','FpsKey','ModKey','ModNote','Performance'){if(!$w.FindName($name)){throw "Controle absent : $name"}};try{$art=Get-V42GuideLogo;if(!$art -or $art.PixelWidth -ne 256 -or $art.PixelHeight -ne 256){throw 'Logo V42 absent ou invalide'};$image=$w.FindName('StudioLogo');$image.Source=$art;if($image.Width -ne 88 -or $image.Height -ne 88){throw 'Dimensions du logo de demarrage incorrectes'};$image.Width=44;$image.Height=44;if($image.Width -ne 44){throw 'Logo compact incorrect'}}finally{$w.Close()}
 Write-Host 'OK : touches numeriques, conflits, changement avec sauvegarde, mod desactive et construction WPF avec logo V42.'
} finally {if(Test-Path -LiteralPath $fixture){Remove-Item -LiteralPath $fixture -Recurse -Force}}
