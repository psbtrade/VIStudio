# V26 hardware analysis and explicit, reversible experimental settings.
function Get-StudioHardware([int]$Width=0,[int]$Height=0) {
    $cpu=$null;$pc=$null;$gpu=$null;$nvidia=$null;$gpuName='Inconnu';$driver='Inconnu';$vram=0;$ram=0;$cores=0;$threads=0
    try {$cpu=Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1;$cores=[int]$cpu.NumberOfCores;$threads=[int]$cpu.NumberOfLogicalProcessors} catch {}
    try {$pc=Get-CimInstance Win32_ComputerSystem -ErrorAction Stop;$ram=[math]::Round($pc.TotalPhysicalMemory/1GB,1)}catch{}
    try {$gpu=Get-CimInstance Win32_VideoController -ErrorAction Stop | Sort-Object -Property @{Expression={if($_.Name -match 'NVIDIA'){1}else{0}};Descending=$true} | Select-Object -First 1;$gpuName=[string]$gpu.Name;$driver=[string]$gpu.DriverVersion;if(!$Width){$Width=[int]$gpu.CurrentHorizontalResolution};if(!$Height){$Height=[int]$gpu.CurrentVerticalResolution}}catch{}
    $smi=Get-Command nvidia-smi.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if($smi){try {$rows=@(& $smi.Source '--query-gpu=name,memory.total,driver_version' '--format=csv,noheader,nounits' 2>$null);foreach($row in $rows){$parts=([string]$row).Split(',');if($parts.Count -eq 3 -and $parts[1].Trim() -match '^\d+$'){if([int]$parts[1] -gt $vram){$gpuName=$parts[0].Trim();$vram=[int]$parts[1];$driver=$parts[2].Trim()}}}}catch{}}
    $resolution=if($Width -ge 2560 -and $Height -ge 1440 -and ($vram -ge 10000 -or !$vram) -and ($ram -ge 24 -or !$ram)){'2560x1440'}else{'1920x1080'}
    $console=if($vram -ge 16000 -and $ram -ge 32){'Series X'}else{'Series S'}
    $dlss=if($vram -gt 0 -and $vram -lt 9000){'balanced'}else{'quality'}
    if($vram -lt 16000){$resolution='1920x1080'}
    $upscaler=if($gpuName -match 'RTX'){'dlss'}else{'fsr'}
    $reason='Base qualité : textures complètes si la VRAM le permet, DLSS adapté. Tester les FPS réels dans la même scène.'
    if($vram -ge 10000 -and $vram -lt 15000){$reason+=' Series X disponible en test : streaming natif conseille.'}
    if($vram -eq 0){$reason='VRAM inconnue : budget de streaming conservé. Aucun résultat de performance garanti.'}
    $result=[ordered]@{gpu=$gpuName;driver=$driver;vram_mib=$vram;cpu=if($cpu){[string]$cpu.Name}else{'Inconnu'};cores=$cores;threads=$threads;ram_gib=$ram;display="${Width}x${Height}";resolution=$resolution;console=$console;dlss=$dlss;upscaler=$upscaler;reason=$reason;timestamp=(Get-Date -Format o)}
    try {$os=Get-CimInstance Win32_OperatingSystem -ErrorAction Stop;$result['ram_free_gib']=[math]::Round($os.FreePhysicalMemory/1MB,1);$result['virtual_total_gib']=[math]::Round($os.TotalVirtualMemorySize/1MB,1)}catch{}
    try {$result['power_plan']=((& powercfg.exe /getactivescheme 2>$null)|Out-String).Trim()}catch{}
    try {$result['launcher_disk_free_gib']=[math]::Round(([IO.DriveInfo]::new([IO.Path]::GetPathRoot($Root))).AvailableFreeSpace/1GB,1)}catch{}
    try {$result['top_ram']=@(Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 | ForEach-Object { [ordered]@{name=$_.ProcessName;ram_mib=[math]::Round($_.WorkingSet64/1MB)} })}catch{}
    [IO.File]::WriteAllText((Join-Path $Root 'RTX-v26-hardware.json'),($result|ConvertTo-Json),$Utf8)
    return $result
}
function Get-AdvancedPlan([string]$Mode,$Hardware=$null,[string]$Profile='balanced',[string]$Console='Series S') {
    $a=[ordered]@{}
    switch ($Profile) {
        'quality' { $a['directional_shadow_quality']='high';$a['local_shadow_quality']='high';$a['mirror_quality']='medium';$a['reflection_quality']='high';$a['volumetrics_quality']='high';$a['particle_quality']='high';$a['grass_lod']='1';$a['object_detail_distance']='1' }
        'balanced' { $a['directional_shadow_quality']='high';$a['local_shadow_quality']='medium';$a['volumetrics_quality']='medium';$a['mirror_quality']='medium';$a['reflection_quality']='high';$a['particle_quality']='medium';$a['grass_lod']='1';$a['object_detail_distance']='1' }
        'adaptive' { $a['directional_shadow_quality']='high';$a['local_shadow_quality']='medium';$a['volumetrics_quality']='medium';$a['mirror_quality']='medium';$a['grass_lod']='1';$a['object_detail_distance']='1';$a['reflection_quality']='high';$a['particle_quality']='medium' }
        'performance' { $a['directional_shadow_quality']='medium';$a['local_shadow_quality']='medium';$a['mirror_quality']='low';$a['particle_quality']='medium';$a['volumetrics_quality']='medium';$a['reflection_quality']='medium';$a['grass_lod']='0.75';$a['object_detail_distance']='1';$a['water_quality']='medium';$a['tessellation']='medium';$a['shadow_grass_shadows']='low' }
        'action' { $a['directional_shadow_quality']='medium';$a['local_shadow_quality']='low';$a['mirror_quality']='low';$a['particle_quality']='low';$a['volumetrics_quality']='low';$a['reflection_quality']='medium';$a['grass_lod']='0.75';$a['object_detail_distance']='0.75';$a['shadow_particle_shadows']='off';$a['shadow_grass_shadows']='low' }
        'diagnostic' { $a['directional_shadow_quality']='medium' }
    }
    if($Console -eq 'Series X' -and $Profile -in 'quality','balanced','adaptive','performance'){
        # X has a higher native workload. Keep geometry and textures, trim secondary effects.
        $a['local_shadow_quality']='medium';$a['volumetrics_quality']='medium';$a['mirror_quality']='low';$a['reflection_quality']='medium';$a['particle_quality']='medium';$a['grass_lod']='0.75';$a['object_detail_distance']='1'
        if($Profile -eq 'quality'){$a['reflection_quality']='high'}
    }
    if($Mode -in 'smart','auto','extreme') {
        foreach($key in 'local_shadow_quality','particle_quality','reflection_quality','volumetrics_quality'){if(!$a.Contains($key)){$a[$key]='medium'}}
        $a['mirror_quality']='low';if(!$a.Contains('grass_lod')){$a['grass_lod']='0.75'};if(!$a.Contains('object_detail_distance')){$a['object_detail_distance']='0.75'}
        if($Mode -eq 'extreme'){foreach($key in 'directional_shadow_quality','local_shadow_quality','particle_quality','reflection_quality','volumetrics_quality','water_quality','tessellation','shadow_grass_shadows'){$a[$key]='low'};$a['grass_lod']='0.5';$a['object_detail_distance']='0.5';$a['shadow_particle_shadows']='off'}
    }
    if($Profile -eq 'adaptive' -and $Hardware -and $Hardware.cores -gt 0 -and $Hardware.cores -lt 6){$a['object_detail_distance']='0.5';$a['grass_lod']='0.5'}
    return $a
}
function Get-IniSection([string]$Path,[string]$Section) {
    $values=@{};$current=''
    if(Test-Path -LiteralPath $Path){foreach($line in Get-Content -LiteralPath $Path){if($line -match '^\s*\[([^\]]+)\]'){$current=$Matches[1];continue};if($current -ieq $Section -and $line -match '^\s*([^#;\[=]+?)\s*=\s*(.*?)\s*$'){$values[$Matches[1].Trim()]=$Matches[2]}}}
    return $values
}
function Restore-AdvancedPlan {
    $file=Join-Path $Root 'RTX-v26-advanced-baseline.json'
    if(!(Test-Path -LiteralPath $file)){return}
    $saved=Get-Content -LiteralPath $file -Raw|ConvertFrom-Json
    $values=[ordered]@{}
    foreach($key in (Get-AdvancedPlan 'extreme').Keys){$prop=$saved.PSObject.Properties[$key];if($prop){$values[$key]=$prop.Value}}
    if($values.Count){Set-IniValues (Join-Path $Data 'settings.ini') $values 'untested'}
    Remove-Item -LiteralPath $file -Force
}
function Apply-AdvancedPlan([string]$Mode,$Hardware=$null,[string]$Profile='balanced',[string]$Console='Series S') {
    $values=Get-AdvancedPlan $Mode $Hardware $Profile $Console
    if(!$values.Count){return}
    $path=Join-Path $Data 'settings.ini';$before=Get-IniSection $path 'untested';$saved=[ordered]@{}
    foreach($key in $values.Keys){$saved[$key]=if($before.ContainsKey($key)){$before[$key]}else{$null}}
    [IO.File]::WriteAllText((Join-Path $Root 'RTX-v26-advanced-baseline.json'),($saved|ConvertTo-Json),$Utf8)
    Set-IniValues $path $values 'untested'
    Write-Host ('V35 : effets expérimentaux appliqués : '+(($values.GetEnumerator()|ForEach-Object {"$($_.Key)=$($_.Value)"}) -join ', '))
}
