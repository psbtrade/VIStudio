# V28: per-launch allowlisted engine experiments. No global env changes.
function Get-V28EnginePlan($Request,$Hardware) {
    $mode='off'; if($Request.engineboost){$mode=[string]$Request.engineboost}
    $model='default'; if($Request.dlssmodel){$model=[string]$Request.dlssmodel}
    $requested='profile'; if($Request.boostfg){$requested=[string]$Request.boostfg}
    if($mode -notin 'off','safe','world','cpu','storage','vram','descriptor','spin','reflex','texturecache','copymemo','hostfloat'){throw 'Engine Boost inconnu.'}
    if($model -notin 'default','K','L','M'){throw 'Modele DLSS inconnu.'}
    if($requested -notin 'profile','fsr2','dlss2','dlss3','dlss4','dlss5','dlss6','mvfg2','mvfg3','mvfg4','off'){throw 'Generation inconnue.'}
    $vars=[ordered]@{}; $notes=New-Object 'System.Collections.Generic.List[string]'
    $fg=$requested
    if($model -ne 'default'){$vars['LARP_DLSS_PRESET']=$model}
    if($requested -match '^dlss[3-6]$'){
        $external=@()
        $dirs=@((Join-Path $Root 'bin\mfg'),(Join-Path $Root 'mfg'))
        if($env:LOCALAPPDATA){foreach($rel in 'larp\mfg','larp\mfg-unlocker','darner\mfg','darner\mfg-unlocker'){$dirs+=(Join-Path $env:LOCALAPPDATA $rel)}}
        foreach($d in $dirs){foreach($n in 'winmm.dll','MFGUnlocker.dll'){$f=Join-Path $d $n;if(Test-Path -LiteralPath $f -PathType Leaf){$external+=$f}}}
        if(Test-Path -LiteralPath (Join-Path $Root 'bin\winmm.dll') -PathType Leaf){$external+='bin\winmm.dll'}
        if($Hardware -and $Hardware.gpu -match '(?i)RTX\s*[45]0\d{2}' -and !$external.Count -and (Test-Path -LiteralPath (Join-Path $Root 'bin\dlss\nvngx_dlssg.dll') -PathType Leaf)){
            $vars['LARP_MFG_UNLOCKER']='1';$vars['LARP_FG_BACKEND']='ngx'
            $notes.Add('MFG natif demande ; le multiplicateur effectif depend du moteur et du pilote.')
        }else{
            $fg=if($Hardware -and $Hardware.gpu -match '(?i)RTX'){'dlss2'}else{'fsr2'}
            $vars['LARP_MFG_UNLOCKER']='0'
            $notes.Add("MFG natif non active (GPU/DLL non confirme ou DLL externe presente) ; retour $fg.")
        }
    }elseif($requested -ne 'profile'){$vars['LARP_MFG_UNLOCKER']='0'}
    $headroom=$null
    if($mode -ne 'off'){
        # Only the selected experiment is applied. No forced all-PSO retention on 32 GiB.
        $vars['LARP_PIPELINE_WAIT_MS']='8'
        if(!$Hardware -or $Hardware.ram_gib -lt 64){$vars['LARP_KEEP_GRAPHICS_PIPELINES']='0'}
        switch($mode){
            'world' {
                try {$mem=Get-CimInstance Win32_PerfFormattedData_PerfOS_Memory -ErrorAction Stop;$headroom=[math]::Round(($mem.CommitLimit-$mem.CommittedBytes)/1GB,1)}catch{}
                if($Hardware -and $Hardware.ram_free_gib -ge 8 -and $null -ne $headroom -and $headroom -ge 16){$vars['LARP_KEEP_WORLD_LOAD']='1'}else{$notes.Add('Cache monde non force : RAM libre ou marge de commit insuffisante/non mesuree.')}
            }
            'cpu' {
                if($Hardware -and $Hardware.threads -ge 4 -and $Hardware.ram_gib -ge 16){$cap=if($Hardware.ram_gib -lt 24){4}elseif($Hardware.ram_gib -lt 31){6}else{8};$vars['LARP_PRELOAD_THREADS']=[string][math]::Min($cap,[math]::Max(2,[math]::Floor($Hardware.threads/2)))}else{$notes.Add('Workers shaders : automatique, materiel non confirme.')}
            }
            'storage' {
                if($Hardware -and $Hardware.threads -ge 4 -and $Hardware.ram_gib -ge 16){$cap=if($Hardware.ram_gib -lt 24){4}else{6};$vars['LARP_DSTORAGE_WORKERS']=[string][math]::Min($cap,[math]::Max(2,[math]::Floor($Hardware.threads/2)))}
                try {$drive=[IO.Path]::GetPathRoot([string]$Request.game);if($drive -match '^[A-Za-z]:\\$'){$disk=Get-Partition -DriveLetter $drive.Substring(0,1) -ErrorAction Stop | Get-Disk -ErrorAction Stop;if($disk.BusType -eq 'NVMe'){$vars['LARP_DSTORAGE_STAGING_MB']='64'}}}catch{}
                if(!$vars.Contains('LARP_DSTORAGE_STAGING_MB')){$notes.Add('Buffer DirectStorage : valeur native (NVMe non confirme).')}
            }
            'vram' { if($Hardware -and $Hardware.vram_mib -ge 7000 -and $Hardware.vram_mib -le 13000){$vars['LARP_KEPT_MIPS_MB']='256';$notes.Add('Cache mips reduit : peut augmenter les relectures de textures.')}else{$notes.Add('Cache mips natif : VRAM hors plage ou inconnue.')} }
            'descriptor' { $vars['LARP_DESCRIPTOR_STRIPES']='1' }
            'spin' { $vars['LARP_WAIT_SPIN_US']='20';$notes.Add('Spin CPU experimental : peut augmenter la consommation.') }
            'texturecache' { $vars['LARP_TEXTURE_AT_CACHE']='1';$notes.Add('Test experimental ; gain Windows non demontre.') }
            'copymemo' { $vars['LARP_COPY_MEMO']='1';$notes.Add('Test experimental ; non valide sur Windows.') }
            'hostfloat' { if($Hardware -and $Hardware.gpu -match 'NVIDIA|RTX|GTX'){$vars['LARP_HOST_FLOAT']='1';$notes.Add('ATTENTION : variante de shaders distincte ; compilation possible.')} }
            'reflex' { $vars['LARP_REFLEX_SLEEP']='0';$notes.Add('Test experimental : peut augmenter la latence. Non recommande pour le jeu normal.') }
        }
    }
    if($Request.backend -eq 'streamline'){
        if($fg -notmatch '^dlss[2-6]$'){$notes.Add('Streamline ignore : selectionner explicitement DLSS FG.')}
        elseif(Test-V29Streamline){$vars['LARP_FG_BACKEND']='streamline'}else{$notes.Add('Streamline absent ou signatures non validees ; NGX conserve.');$vars['LARP_FG_BACKEND']='ngx'}
    }elseif($Request.backend -eq 'ngx'){$vars['LARP_FG_BACKEND']='ngx'}
    if($Request.skipintro){$vars['LARP_SKIP_INTRO']='1'}
    $risk=@($vars.Keys | Where-Object {$_ -notin 'LARP_PIPELINE_WAIT_MS','LARP_KEEP_GRAPHICS_PIPELINES','LARP_KEEP_WORLD_LOAD','LARP_PRELOAD_THREADS'})
    if($risk.Count){$notes.Add('Certaines variables peuvent invalider le manifeste chaud ; les fichiers de cache restent en place.')}
    return [ordered]@{version=28;timestamp=(Get-Date -Format o);mode=$mode;dlssmodel=$model;requested_fg=$requested;effective_request_fg=$fg;environment=$vars;notes=@($notes.ToArray());cache_manifest_may_change=($risk.Count -gt 0);commit_headroom_gib=$headroom}
}
function Save-V28EnginePlan($Plan){
    $dir=Join-Path $Root 'logs';New-Item -ItemType Directory -Path $dir -Force|Out-Null
    $path=Join-Path $dir 'engine-boost.json';[IO.File]::WriteAllText($path,($Plan|ConvertTo-Json -Depth 6),$Utf8)
    foreach($note in $Plan.notes){Write-Host "Engine Boost : $note"}
    Write-Host "Engine Boost : $($Plan.mode) | modele $($Plan.dlssmodel) | FG $($Plan.requested_fg) -> $($Plan.effective_request_fg)."
    return $path
}
function Get-V28Median($Values){
    $s=@($Values|Sort-Object);if(!$s.Count){return $null};$mid=[int][math]::Floor($s.Count/2);if($s.Count%2){return [math]::Round($s[$mid],2)};return [math]::Round(($s[$mid-1]+$s[$mid])/2,2)
}
function Write-V28SessionReport($Plan,$Request,[string]$PlayLog){
    $real=New-Object 'System.Collections.Generic.List[double]';$times=New-Object 'System.Collections.Generic.List[double]';$shown=New-Object 'System.Collections.Generic.List[double]';$longest=New-Object 'System.Collections.Generic.List[double]';$evidence=New-Object 'System.Collections.Generic.List[string]'
    $culture=[Globalization.CultureInfo]::InvariantCulture
    $lastState='Non confirme';$lastDlssFeature=$null;$lastConfigured=$null;$availableDlss=$null
    foreach($line in [IO.File]::ReadLines($PlayLog)){
        $clean=$line -replace '\x1b\[[0-9;]*m',''
        if($clean -match '(?i)(\d+(?:\.\d+)?)\s+fps,\s*(\d+(?:\.\d+)?)\s+ms/frame.*?,\s*(\d+) draws/frame' -and [int]$Matches[3] -ge 1000){$real.Add([double]::Parse($Matches[1],$culture));$times.Add([double]::Parse($Matches[2],$culture))}
        if($clean -match 'pictures shown\s+(\d+(?:\.\d+)?)\s+a second'){$shown.Add([double]::Parse($Matches[1],$culture))}
        if($clean -match 'pictures shown.*?longest\s+(\d+(?:\.\d+)?)'){$longest.Add([double]::Parse($Matches[1],$culture))}
        if($clean -match 'frame generation by DLSS available:.*?\((\d)x\)'){$availableDlss=[int]$Matches[1]}
        if($clean -match '(?i)(DLSS|FSR|MVFG|DittoSR) frame generation: on,.*?\((\d)x\)'){$lastState=$Matches[1]+' '+$Matches[2]+'x (configuration active annoncee)';$lastConfigured=[int]$Matches[2];$lastDlssFeature=$null}
        if($clean -match 'DLSS frame generation: feature made.*?generated_each[=:]\s*(\d+)'){$lastDlssFeature=1+[int]$Matches[1];$lastState='DLSS '+$lastDlssFeature+'x (feature creee)'}
        if($clean -match '(?i)frame generation: off;|frame generation is off for the rest of the run'){$lastState='Generation arretee selon moteur';$lastConfigured=1;$lastDlssFeature=$null}
        if($clean -match '(?i)MFG|unlocker|DLSS: feature made|frame generation by DLSS|frame generation: on|frame generation: feature made|frame generation: off|frame generation is off|LARP_PIPELINE_WAIT_MS|LARP_KEEP_WORLD_LOAD|LARP_PRELOAD_THREADS|LARP_DSTORAGE|LARP_KEPT_MIPS_MB|LARP_DESCRIPTOR_STRIPES|LARP_REFLEX_SLEEP|LARP_WAIT_SPIN_US|residency: WDDM'){
            if($evidence.Count -lt 400){$evidence.Add($clean)}
        }
    }
    $dir=Join-Path $Root 'logs'
    [IO.File]::WriteAllLines((Join-Path $dir 'engine-evidence.log'),$evidence.ToArray(),$Utf8)
    $report=[ordered]@{timestamp=(Get-Date -Format o);profile=[string]$Request.profile;console=[string]$Request.console;mod=[bool]$Request.mod;boost=[string]$Request.boost;mode=$Plan.mode;model=$Plan.dlssmodel;requested_fg=$Plan.requested_fg;effective_request_fg=$Plan.effective_request_fg;reported_generation_state=$lastState;reported_dlss_available_max=$availableDlss;reported_configured_multiplier=$lastConfigured;last_confirmed_dlss_feature_multiplier=$lastDlssFeature;actual_multiplier='Etat issu du journal, pas un multiplicateur deduit des FPS';real_samples=$real.Count;median_real_fps=(Get-V28Median ($real.ToArray()));median_sample_ms=(Get-V28Median ($times.ToArray()));shown_samples=$shown.Count;median_shown_fps=(Get-V28Median ($shown.ToArray()));max_reported_present_gap_ms=if($longest.Count){($longest|Measure-Object -Maximum).Maximum}else{$null};note='Echantillons (draws >= 1000 pour FPS reels), pas des 1% lows ni p99 image par image. Comparer dans la meme scene, meme profil, meme FG et meme mod.'}
    [IO.File]::WriteAllText((Join-Path $dir 'engine-session.json'),($report|ConvertTo-Json -Depth 5),$Utf8)
    [IO.File]::AppendAllText((Join-Path $dir 'engine-history.jsonl'),(($report|ConvertTo-Json -Compress -Depth 5)+[Environment]::NewLine),$Utf8)
    Write-Host "Diagnostic moteur : $($report.real_samples) mesures FPS reels ; historique enregistre."
}
