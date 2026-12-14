# V31 tools; no changes to game data or cache.
. (Join-Path $PSScriptRoot 'v31-nvidia.ps1')
. (Join-Path $PSScriptRoot 'v32-presentmon-install.ps1')
function Get-V29System {
    $result=[ordered]@{timestamp=(Get-Date -Format o);hags='Inconnu';refresh_hz=$null;commit_free_gib=$null;heap_output='Non mesure';streamline_ready=$false}
    try {$h=(Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name HwSchMode -ErrorAction Stop).HwSchMode;$result.hags=if($h -eq 2){'Active dans le registre (redemarrage eventuel)'}elseif($h -eq 1){'Desactive dans le registre'}else{'Defaut Windows'}}catch{}
    try {$rates=@(Get-CimInstance Win32_VideoController -OperationTimeoutSec 10 -ErrorAction Stop | Where-Object {$_.CurrentRefreshRate -gt 1} | Select-Object -ExpandProperty CurrentRefreshRate);if($rates.Count){$result.refresh_hz=($rates|Measure-Object -Maximum).Maximum}}catch{}
    try {$m=Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -OperationTimeoutSec 10 -ErrorAction Stop;$result.commit_free_gib=[math]::Round(($m.CommitLimit-$m.CommittedBytes)/1GB,1)}catch{}
    try {$result.heap_output=(Read-V31Heap)}catch{$result.heap_output=$_.Exception.Message}
    $result.streamline_ready=Test-V29Streamline
    $result
}
function Test-V29Streamline {
    try {Test-V31SLDirectory (Join-Path $Root 'bin\streamline');return $true}catch{return $false}
}
function Get-V29Recommendation([string]$Scene){
    $path=Join-Path $Root 'logs\v29-benchmarks.jsonl'
    if(!(Test-Path -LiteralPath $path)){return 'Aucune session de comparaison. Choisir un nom de parcours et jouer dans la meme scene.'}
    $rows=@(foreach($line in Get-Content -LiteralPath $path -Encoding UTF8){try{$x=$line|ConvertFrom-Json;if($x.scene -eq $Scene -and $x.real_samples -ge 5 -and $x.success -eq $true){$x}}catch{}})
    if(!$rows.Count){return 'Aucune session valide pour ce parcours (5 mesures moteur minimum).'}
    $out=@('Comparaison indicative : meme parcours declare ; verifier la qualite, les mods et le FG avant de choisir.')
    foreach($group in ($rows | Group-Object -Property comparison_key)){
        $best=@($group.Group | Sort-Object -Property median_real_fps -Descending | Select-Object -First 5)
        $out+=('Groupe : '+$group.Name)
        foreach($b in $best){$out+=('{0} | {1} | {2} | {3} FPS reels | {4} ms medianes | {5} mesures' -f $b.resolution,($b.profile+'/'+$b.dlss),$b.engine,$b.median_real_fps,$b.median_sample_ms,$b.real_samples)}
    }
    return ($out -join [Environment]::NewLine)
}
function Save-V29Benchmark($Request,$Plan,[bool]$Success){
    if(!([string]$Request.scene).Trim()){return}
    $p=Join-Path $Root 'logs\engine-session.json';if(!(Test-Path -LiteralPath $p)){return}
    $r=Get-Content -LiteralPath $p -Raw -Encoding UTF8|ConvertFrom-Json
    $setting=Join-Path $Data 'settings.ini';$actual='inconnue';$dlss='inconnu'
    if(Test-Path -LiteralPath $setting){foreach($line in Get-Content -LiteralPath $setting){if($line -match '^\s*resolution\s*=\s*(\d+x\d+)'){$actual=$Matches[1]};if($line -match '^\s*upscaler_mode\s*=\s*(\w+)'){$dlss=$Matches[1]}}}
    $row=[ordered]@{timestamp=(Get-Date -Format o);scene=([string]$Request.scene).Trim();success=$Success;resolution=$actual;dlss=$dlss;profile=$r.profile;engine=$r.mode;backend=$Plan.environment['LARP_FG_BACKEND'];model=$r.model;real_samples=$r.real_samples;median_real_fps=$r.median_real_fps;median_sample_ms=$r.median_sample_ms;median_shown_fps=$r.median_shown_fps;comparison_key=($Request.engineVersion+' | Menyoo '+$Request.modVersion+' | '+$r.console+' | mod='+$r.mod+' | '+$r.reported_generation_state+' | boost='+$r.boost+' | '+$r.model+' | backend='+$Request.backend);note='Resolution lue apres session ; changements F10 possibles. Mesures echantillonnees, pas p99.'}
    [IO.File]::AppendAllText((Join-Path $Root 'logs\v29-benchmarks.jsonl'),(($row|ConvertTo-Json -Compress)+[Environment]::NewLine),$Utf8)
}
