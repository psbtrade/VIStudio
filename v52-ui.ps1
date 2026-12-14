# Native WPF controls in the existing VI Studio window.
$script:v52BuildRows=@();$script:v52SpaRows=@();$cat=Join-Path $Base 'VI-Construction-V50\VI-Home-Studio-0.4\native\native-catalog.tsv'
if(Test-Path -LiteralPath $cat){$script:v52BuildRows=@(Get-Content -LiteralPath $cat -Encoding UTF8|Where-Object {$_ -match '^[0-9A-Fa-f]{16}\s+\w+$'}|ForEach-Object {$p=$_ -split '\s+',2;[pscustomobject]@{key=$p[0];name=$p[1];label=$p[1]+'   ·   '+$p[0]}})}
$spa=Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\prefabs';if(Test-Path -LiteralPath $spa){foreach($f in Get-ChildItem -LiteralPath $spa -Filter '*.json' -File){try{$s=Read-Json $f.FullName;$script:v52SpaRows+=[string]$s.name+'  ·  '+@($s.seat_anchors).Count+' places (prototype)'}catch{}}}
function Filter-V52Catalogue {$q=$hubUI.V52Search.Text.Trim();$hubUI.V52Catalogue.ItemsSource=@($script:v52BuildRows|Where-Object {!$q -or $_.label.IndexOf($q,[StringComparison]::OrdinalIgnoreCase) -ge 0});$hubUI.V52Catalogue.DisplayMemberPath='label'}
function Update-V52Construction {
 $id=$script:hubId;$h=$script:hubHealth[$id];$larp=$id -eq 'larp';$busy=$script:hubBusy -or $script:job;$runtime=if($h){$h.runtime}else{''};$rip=$false
 if($larp -and $runtime){$rip=Test-V52PE (Join-Path $runtime 'mods\Riptide.asi')};$hubUI.V52InstallBuilder.IsEnabled=(!$busy -and $larp -and $h.installed);$hubUI.V52Favorites.IsEnabled=(!$busy -and $larp -and $rip);$hubUI.V52RefreshBuild.IsEnabled=!$busy;$hubUI.V57Build.IsEnabled=(!$busy -and $larp -and $rip);$hubUI.V57Restore.IsEnabled=(!$busy -and $larp -and $rip);$hubUI.V57Thumbs.IsEnabled=(!$busy -and $larp -and $rip);$hubUI.TabConstruction.IsEnabled=!$busy;$hubUI.V52OpenConstruction.IsEnabled=!$busy;$hubUI.V52Kerosene.Visibility=if($id -eq 'vodka'){'Visible'}else{'Collapsed'};$hubUI.V52Kerosene.IsEnabled=(!$busy -and $id -eq 'vodka' -and $h.installed);$hubUI.V52Audit.IsEnabled=!$busy;$hubUI.V52ModsConstruction.IsEnabled=!$busy;$hubUI.V52PlayFromBuild.IsEnabled=!$busy
 $hubUI.V53Place.IsEnabled=(!$busy -and $id -in 'larp','vodka' -and $h.installed);$hubUI.V53Spa.IsEnabled=$hubUI.V53Place.IsEnabled;$hubUI.V53SpaCfg.IsEnabled=$hubUI.V53Place.IsEnabled;foreach($n in 'V53NvRead','V53NvApply','V53NvRestore','V53NvPanel'){$hubUI[$n].IsEnabled=(!$busy -and $h.installed)}
 $hubUI.V52BuildStatus.Text=($Catalog[$id].label+' · '+$script:v52BuildRows.Count+' références. ')+$(if($larp){if($rip){'Riptide détecté : synchroniser Num + et le catalogue.'}else{'Installer Riptide depuis cette page. Test en jeu requis.'}}else{'Catalogue disponible ; Riptide non validé pour ce profil. Aucune installation forcée.'})
 if($script:v52AuditId -ne $id){$script:v52AuditId='';$hubUI.V52ModReport.Text=if($id -eq 'vodka'){'Kerosene : support documenté (F4). Riptide et VISpaLab : non validés. Active Charger les mods Vodka pour les charger.'}else{'Compatibilité spécifique à chaque moteur. Vérification statique disponible ; aucun test en jeu implicite.'}}
}
function Open-V52Construction([string]$Id){if($script:hubBusy -or $script:job){return};Save-EnginePrefs;$script:hubId=$Id;Load-EnginePrefs;$script:hubWorkspace=$true;Update-UI;Select-Tab 'Construction'}
function Get-V52AuditReport {
 $lines=@('Audit statique · aucun chargement en jeu.');$notes=@{larp='Riptide et Kerosene documentés ; attention aux conflits';minixs='Kerosene documenté ; Riptide à tester';amd='Kerosene documenté ; Riptide à tester';bogdy='Radeon ; compatibilité non validée';vodka='Kerosene documenté ; Riptide à tester'}
 foreach($id in 'larp','minixs','amd','bogdy','vodka'){$h=Get-EngineReadiness $id $hubUI.GamePath.Text;$lines+="`r`n$($Catalog[$id].label) : $($h.installed) · $($notes[$id])";if($h.runtime -and $h.installed){$files=@();foreach($rel in 'mods','bin\mods','localappdata\larp\mods','bin','.'){$p=Join-Path $h.runtime $rel;if(Test-Path -LiteralPath $p -PathType Container){foreach($f in Get-ChildItem -LiteralPath $p -File -ErrorAction SilentlyContinue){if($f.Extension -ieq '.asi' -or $f.Name -match '^(ViceHook|Kerosene|Riptide|MenyooDX12|VISpaLab|xinput1_4)\.dll$'){$files+=$f;$lines+='  '+$rel+' / '+$f.Name+' : '+$(if(Test-V52PE $f.FullName){'PE x64'}else{'architecture à vérifier'})}}}};foreach($g in $files|Group-Object Name|Where-Object Count -gt 1){$lines+='  Doublon potentiel : '+$g.Name};if(@($files|Where-Object Name -eq 'Riptide.asi').Count -and @($files|Where-Object Name -eq 'Kerosene.asi').Count){$lines+='  Conflit potentiel : deux trainers.'}}};$lines+='';$lines+='Autres profils : Darner (Riptide/Kerosene documentés), Foxhound, VIctory, Nerr, Ocean Drive, Bandaid (Kerosene documenté). Frontier, DropItLikeItsHot et autres forks : à tester. Extensions GitHub reste disponible.';return $lines -join "`r`n"
}
$hubUI.V52Search.Add_TextChanged({Filter-V52Catalogue});Filter-V52Catalogue;$hubUI.V52SpaList.ItemsSource=$script:v52SpaRows
$hubUI.V52OpenConstruction.Add_Click({Open-V52Construction $script:hubId});$hubUI.TabConstruction.Add_Click({Select-Tab 'Construction'});$hubUI.V52ModsConstruction.Add_Click({Select-Tab 'Construction'});$hubUI.V52RefreshBuild.Add_Click({Update-UI});$hubUI.V52CopyKey.Add_Click({if($hubUI.V52Catalogue.SelectedItem){[System.Windows.Clipboard]::SetText('0x'+$hubUI.V52Catalogue.SelectedItem.key)}})
$hubUI.V52InstallBuilder.Add_Click({try{if(Confirm 'Télécharger Riptide depuis son GitHub, vérifier SHA-256, installer sans écrasement ? Mode histoire uniquement.'){Start-Task 'v52-builder' 'Installation Riptide'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V52Favorites.Add_Click({try{if(Confirm 'Sauvegarder et synchroniser le catalogue Riptide et Num + ?'){Start-Task 'v52-favorites' 'Catalogue construction'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V52Kerosene.Add_Click({try{if(Confirm 'Installer Kerosene officiel pour Vodka (plugins tiers, accès à ton PC) ? Aucun fichier existant ne sera écrasé.'){Start-Task 'v52-kerosene' 'Installation Kerosene'}}catch{Show-Error $_.Exception.Message}})
$hubUI.V52Audit.Add_Click({try{$script:v52AuditId=$script:hubId;$hubUI.V52ModReport.Text=Get-V52AuditReport}catch{Show-Error $_.Exception.Message}})
$hubUI.V52PreviewSpa.Add_Click({try{Open-Location (Join-Path $Base 'VI-Construction-V50\Spa-Water-Deluxe\index.html')}catch{Show-Error $_.Exception.Message}});$hubUI.V52PreviewHome.Add_Click({try{Open-Location (Join-Path $Base 'VI-Construction-V50\VI-Home-Studio-0.4\editor\index.html')}catch{Show-Error $_.Exception.Message}});$hubUI.V52PlayFromBuild.Add_Click({if($script:hubId -eq 'larp'){Enter-Engine 'larp'}else{Select-Tab 'Play'}})

$hubUI.V52BuildAudit.Add_Click({try{[void][System.Windows.MessageBox]::Show($win,(Get-V52AuditReport),'Diagnostic mods','OK','Information')}catch{Show-Error $_.Exception.Message}})

# V57: optional upstream-source build, independent of WPF startup.
function Start-V57Riptide([bool]$Restore){
 if($script:hubBusy -or $script:job){return}
 if($script:hubId -ne 'larp'){throw 'V57 Riptide experimental reserve a LarpCity.'}
 $file=Join-Path $hubRoot 'v57\Installer-Riptide.ps1'
 $args='-NoLogo -NoProfile -NoExit -ExecutionPolicy Bypass -File "'+$file+'" -Base "'+$Base+'"'
 if($Restore){$args+=' -Restore'}
 Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $args -WorkingDirectory $Base
}
$hubUI.V57Build.Add_Click({try{Start-V57Riptide $false}catch{Show-Error $_.Exception.Message}})
$hubUI.V57Restore.Add_Click({try{Start-V57Riptide $true}catch{Show-Error $_.Exception.Message}})
$hubUI.V57Thumbs.Add_Click({try{$d=Join-Path $Base 'Larp\mods\Riptide\thumbnails';if(!(Test-Path -LiteralPath $d)){throw 'Installer Riptide V57 avant de copier les miniatures.'};Open-Location $d}catch{Show-Error $_.Exception.Message}})
