$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'v33-profiles.ps1')
. (Join-Path $PSScriptRoot 'v26-intelligence.ps1')
$h=[pscustomobject]@{gpu='NVIDIA GeForce RTX 4070';vram_mib=12282;cores=8;upscaler='dlss';dlss='quality';resolution='1920x1080'}
function Check($condition,[string]$message){if(!$condition){throw $message}}
Check ((Get-V33Budget 'Series X' $h $false) -eq '') 'X default native'
Check ((Get-V33Budget 'Series X' $h $true) -eq '3000') 'X optional reduced budget'
Check ((Get-V33Budget 'Series S' $h $false) -eq '') 'S default native'
Check ((Get-V33Budget 'Series S' $h $true) -eq '3500') 'S optional reduced budget'
Check ((Get-V33Budget 'Series X' $null $true) -eq '') 'Unknown VRAM'
$a=Get-V33Picture 'action' $h 'Series S'
Check ($a.resolution -eq '2560x1440' -and $a.upscaler_mode -eq 'performance' -and $a.texture_detail -eq 'full' -and $a.frame_rate -eq '60' -and $a.reflex -eq 'boost' -and $a.frame_generator -eq 'fsr' -and $a.frame_generation -eq '2x' -and $a.upscaler_sharpening -eq '0.3') 'Action unchanged'
$s=Get-V33Picture 'adaptive' $h 'Series S';$x=Get-V33Picture 'adaptive' $h 'Series X'
Check ($s.resolution -eq '2560x1440' -and $s.upscaler_mode -eq 'balanced' -and $x.resolution -eq '1920x1080' -and $x.upscaler_mode -eq 'quality') 'S/X distinct'
Check ($x.texture_detail -eq 'full' -and $x.frame_generator -eq 'dlss') 'RTX quality'
$e=Get-AdvancedPlan 'off' $h 'action' 'Series S';Check ($e.shadow_particle_shadows -eq 'off' -and $e.grass_lod -eq '0.75') 'Action effects'
$s=Get-AdvancedPlan 'off' $h 'adaptive' 'Series S';$x=Get-AdvancedPlan 'off' $h 'adaptive' 'Series X';Check ($s.reflection_quality -eq 'high' -and $x.reflection_quality -eq 'medium' -and $x.object_detail_distance -eq '1') 'S/X effects'
Write-Host 'V35 : tests de profils OK.'
