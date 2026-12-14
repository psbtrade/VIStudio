# Session-based tuning. No input automation, cache deletion, or global changes.
function Get-V30Hash([string]$Text){
    $sha=[Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text)))).Replace('-','').ToLowerInvariant() } finally {$sha.Dispose()}
}
function Get-V30SettingsFingerprint {
    $lines=@(foreach($p in @((Join-Path $Data 'settings.ini'),(Join-Path $Root 'options.ini'))){
        if(Test-Path -LiteralPath $p){foreach($line in Get-Content -LiteralPath $p){if($line -match '^\s*([^#;=]+?)\s*=\s*(.*?)\s*$'){$Matches[1].Trim().ToLowerInvariant()+'='+$Matches[2].Trim()}}}
    })
    Get-V30Hash (($lines|Sort-Object) -join "`n")
}
function Get-V30Trial($Request){
    if(!$Request.autotune){return $null}
    if(!([string]$Request.scene).Trim()){throw 'Auto-Tuning : indique un nom de parcours dans Diagnostics.'}
    if($Request.profile -eq 'diagnostic'){throw 'Auto-Tuning : choisir un profil avec rendu DLSS.'}
    # Keep every other user option constant, including engine, mod, generation and console.
    $key=Get-V30Hash ((@('v35',$Request.engineVersion,$Request.modVersion,([string]$Request.scene).Trim(),$Request.profile,$Request.console,$Request.game,$Request.mod,$Request.boost,$Request.boostfg,$Request.boostmemory,$Request.boostreflex,$Request.pcboost,$Request.engineboost,$Request.dlssmodel,$Request.backend,$Request.screenwidth,$Request.screenheight,$Request.telemetry,$Request.skipintro) -join '|'))
    $candidates=@(
        [pscustomobject]@{id='A';resolution='2560x1440';dlss='balanced';engine=[string]$Request.engineboost;label='1440p Balanced (reference)'},
        [pscustomobject]@{id='B';resolution='1920x1080';dlss='quality';engine=[string]$Request.engineboost;label='1080p Quality'},
        [pscustomobject]@{id='C';resolution='2560x1440';dlss='performance';engine=[string]$Request.engineboost;label='1440p Performance'}
    )
    if($Request.engineboost -eq 'off'){$candidates+= [pscustomobject]@{id='D';resolution='2560x1440';dlss='balanced';engine='safe';label='1440p Balanced + Anti-Stutter'}}
    $path=Join-Path $Root 'logs\v30-tuning.jsonl'
    $attempts=@(if(Test-Path -LiteralPath $path){foreach($line in Get-Content -LiteralPath $path -Encoding UTF8){try{$x=$line|ConvertFrom-Json;if($x.key -eq $key){$x}}catch{}}})
    $blocked=@(foreach($c in $candidates){$last=@($attempts|Where-Object {$_.candidate -eq $c.id}|Select-Object -Last 2);if($last.Count -eq 2 -and @($last|Where-Object {$_.success -eq $false}).Count -eq 2){$c.id}})
    if('A' -in $blocked){throw 'Auto-Tuning : deux lancements de reference non confirmes. Desactive Auto-Tuning ou change le parcours apres diagnostic.'}
    $candidates=@($candidates|Where-Object {$_.id -notin $blocked})
    $rows=@($attempts|Where-Object {$_.valid -eq $true -and $_.candidate -notin $blocked})
    # Do not mix runs with a different actual generation configuration. A fallback is not a comparable experiment.
    $anchor=@($rows|Where-Object {$_.candidate -eq 'A'}|Select-Object -First 1)
    if($anchor.Count){$rows=@($rows|Where-Object {$_.generation -eq $anchor[0].generation})}else{$rows=@()}
    $picked=$null;$phase='trial';$reason='Deux essais valides par configuration, parcours identique.'
    # Round-robin, not all tests of one configuration in a row.
    for($round=1;$round -le 2 -and !$picked;$round++){
        foreach($c in $candidates){if(@($rows|Where-Object {$_.candidate -eq $c.id}).Count -lt $round){$picked=$c;break}}
    }
    if(!$picked){
        $phase='winner';$picked=$candidates[0]
        $base=@($rows|Where-Object {$_.candidate -eq 'A'}|Select-Object -First 2)
        $baseF=Get-V28Median @($base|ForEach-Object {[double]$_.fps});$baseTail=Get-V28Median @($base|ForEach-Object {[double]$_.slow_window_ms})
        $bestF=$baseF;$reason='Reference conservee : aucun gain suffisamment reproductible.'
        foreach($c in $candidates|Select-Object -Skip 1){
            $runs=@($rows|Where-Object {$_.candidate -eq $c.id}|Select-Object -First 2)
            $f=Get-V28Median @($runs|ForEach-Object {[double]$_.fps});$tail=Get-V28Median @($runs|ForEach-Object {[double]$_.slow_window_ms})
            $min=($runs|Measure-Object -Property fps -Minimum).Minimum;$max=($runs|Measure-Object -Property fps -Maximum).Maximum
            $baseMax=($base|Measure-Object -Property fps -Maximum).Maximum
            # A lower quality candidate must improve FPS and not worsen slow sampled windows.
            if($baseF -gt 0 -and $f -ge 1.10*$baseF -and $min -ge $baseMax -and $tail -le $baseTail*1.05 -and $f -gt $bestF -and $max -le $min*1.20){$picked=$c;$bestF=$f;$reason='Gain median >= 10%, reproductible et sans degradation notable des fenetres lentes.'}
        }
    }
    $plan=[ordered]@{key=$key;candidate=$picked.id;phase=$phase;resolution=$picked.resolution;dlss=$picked.dlss;engine=$picked.engine;label=$picked.label;reason=$reason;valid_runs=$rows.Count;required_runs=2*$candidates.Count;blocked_candidates=$blocked;generation=if($anchor.Count){$anchor[0].generation}else{''};scene=[string]$Request.scene}
    [IO.File]::WriteAllText((Join-Path $Root 'logs\v30-tuning-plan.json'),($plan|ConvertTo-Json),$Utf8)
    Write-Host "Auto-Tuning : $($plan.label) | $phase | $($plan.valid_runs)/$($plan.required_runs). $reason"
    return $plan
}
function Save-V30Trial($Trial,[string]$Log,[bool]$Success,[string]$Before){
    if(!$Trial){return}
    $r=Get-Content -LiteralPath (Join-Path $Root 'logs\engine-session.json') -Raw -Encoding UTF8|ConvertFrom-Json
    $fps=New-Object 'System.Collections.Generic.List[double]';$ms=New-Object 'System.Collections.Generic.List[double]';$stamp=New-Object 'System.Collections.Generic.List[datetimeoffset]'
    $culture=[Globalization.CultureInfo]::InvariantCulture
    foreach($line in [IO.File]::ReadLines($Log)){
        $s=$line -replace '\x1b\[[0-9;]*m',''
        if($s -match '(?i)(\d+(?:\.\d+)?)\s+fps,\s*(\d+(?:\.\d+)?)\s+ms/frame.*?,\s*(\d+) draws/frame' -and [int]$Matches[3] -ge 1000){
            $f=[double]::Parse($Matches[1],$culture);$m=[double]::Parse($Matches[2],$culture)
            if($f -gt 0 -and $m -gt 0){$fps.Add($f);$ms.Add($m);if($s -match '^\s*(\d{4}-\d\d-\d\dT\S+)'){$d=[datetimeoffset]::MinValue;if([datetimeoffset]::TryParse($Matches[1],$culture,[Globalization.DateTimeStyles]::None,[ref]$d)){$stamp.Add($d)}}}
        }
    }
    $fvals=@($fps|Select-Object -Skip 3);$mvals=@($ms|Select-Object -Skip 3|Sort-Object)
    $seconds=0;if($stamp.Count -gt 3){$seconds=($stamp[$stamp.Count-1]-$stamp[3]).TotalSeconds}
    $gen=[string]$r.reported_generation_state;$valid=$Success -and $fvals.Count -ge 12 -and $seconds -ge 45 -and $Before -eq (Get-V30SettingsFingerprint) -and $gen -ne 'Non confirme' -and (!$Trial.generation -or $gen -eq $Trial.generation)
    $row=[ordered]@{timestamp=(Get-Date -Format o);key=$Trial.key;scene=$Trial.scene;candidate=$Trial.candidate;phase=$Trial.phase;valid=[bool]$valid;success=$Success;generation=$gen;fps=(Get-V28Median $fvals);slow_window_ms=if($mvals.Count){$mvals[[int]([math]::Ceiling($mvals.Count*0.90)-1)]}else{$null};samples=$fvals.Count;seconds=[math]::Round($seconds,1);settings_unchanged=($Before -eq (Get-V30SettingsFingerprint));note='P90 des moyennes de fenetres, pas p90/p99 image par image. Parcours declare par le joueur.'}
    [IO.File]::AppendAllText((Join-Path $Root 'logs\v30-tuning.jsonl'),(($row|ConvertTo-Json -Compress)+[Environment]::NewLine),$Utf8)
    [IO.File]::WriteAllText((Join-Path $Root 'logs\v30-tuning-last.json'),($row|ConvertTo-Json),$Utf8)
    Write-Host "Auto-Tuning : essai $($Trial.candidate), valide=$valid, $($row.samples) mesures / $($row.seconds) s."
}

function Save-V30Failure($Trial){
    if(!$Trial){return}
    $row=[ordered]@{timestamp=(Get-Date -Format o);key=$Trial.key;scene=$Trial.scene;candidate=$Trial.candidate;phase=$Trial.phase;valid=$false;success=$false;note='Pas de journal frais ou demarrage non confirme.'}
    [IO.File]::AppendAllText((Join-Path $Root 'logs\v30-tuning.jsonl'),(($row|ConvertTo-Json -Compress)+[Environment]::NewLine),$Utf8)
    [IO.File]::WriteAllText((Join-Path $Root 'logs\v30-tuning-last.json'),($row|ConvertTo-Json),$Utf8)
}
