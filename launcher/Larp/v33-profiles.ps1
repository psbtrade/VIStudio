# V35 independent Series S / Series X profile matrix. Legacy function names retained.
function Get-V33Picture([string]$Mode,$Hardware=$null,[string]$Console='Series S') {
    $p=[ordered]@{language='fr';resolution='2560x1440';upscaler='dlss';upscaler_mode='balanced';upscaler_sharpening='0.2';frame_generation='2x';frame_generator='dlss';reflex='on';texture_detail='full';motion_blur='off';frame_rate='60'}
    $x=($Console -eq 'Series X');$vram=0;if($Hardware){$vram=[int]$Hardware.vram_mib}
    switch($Mode){
        'quality' {$p.upscaler_mode='quality';$p.upscaler_sharpening='0.2';if($x -and $vram -lt 15000){$p.upscaler_mode='balanced'}}
        'balanced' {if($vram -lt 15000){$p.upscaler_mode='performance'}}
        'adaptive' {if($x -and $vram -lt 15000){$p.resolution='1920x1080';$p.upscaler_mode='quality'}elseif($vram -ge 10000){$p.upscaler_mode='balanced'}else{$p.resolution='1920x1080';$p.upscaler_mode='quality'}}
        'performance' {$p.resolution='1920x1080';$p.upscaler_mode='quality';$p.reflex='on';if($x -or ($vram -gt 0 -and $vram -lt 9000)){$p.upscaler_mode='balanced'}}
        'action' {$p.upscaler_mode='performance';$p.upscaler_sharpening='0.3';$p.reflex='boost';$p.frame_generator='fsr'}
        'diagnostic' {$p.frame_generation='off'}
        default {throw 'Profil inconnu.'}
    }
    if($Hardware -and $Hardware.gpu -notmatch 'RTX' -and $Hardware.upscaler -eq 'fsr'){$p.upscaler='fsr';$p.frame_generator='fsr'}
    if($Mode -ne 'action' -and $vram -gt 0 -and $vram -lt 9000 -and $Mode -in 'adaptive','performance'){$p.texture_detail='1 level down'}
    return $p
}
function Get-V33Budget([string]$Console,$Hardware,[bool]$MemoryBoost) {
    # The official RC notes warn that a low stream budget can starve textures.
    # Default = engine-managed. Old managed cap is restored to the pre-V33 baseline by the worker.
    if(!$MemoryBoost -or !$Hardware -or !$Hardware.vram_mib){return ''}
    if($Console -eq 'Series X') {if($Hardware.vram_mib -ge 15000){return '5500'};if($Hardware.vram_mib -ge 10000){return '3000'};return ''}
    if($Hardware.vram_mib -ge 9000){return '3500'};return ''
}
