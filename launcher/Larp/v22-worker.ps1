param([Parameter(Mandatory=$true)][string]$Request)
$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
[Console]::OutputEncoding=New-Object System.Text.UTF8Encoding($false)
. (Join-Path $PSScriptRoot 'v22-core.ps1')
$script:SessionLaunch=$false
$script:V35Mutex=$null;$script:V35LockHeld=$false
function Assert-Engine { Assert-V35Engine }
try {
    $r=Get-Content -LiteralPath $Request -Raw | ConvertFrom-Json
    if($r.action -ne 'updates' -or ([bool]$r.autoupdates -and $r.source -ne 'manual-check')){
        $mutexName='Local\LarpStudioV35-'+(Get-V30Hash $Root.ToLowerInvariant())
        $script:V35Mutex=New-Object Threading.Mutex($false,$mutexName)
        try{$script:V35LockHeld=$script:V35Mutex.WaitOne(0)}catch [Threading.AbandonedMutexException]{$script:V35LockHeld=$true}
        if(!$script:V35LockHeld){throw 'Une autre operation LARP est deja en cours.'};Assert-Closed
    }
    New-Item -ItemType Directory -Path (Join-Path $Root 'logs') -Force|Out-Null
    switch ($r.action) {
        'updates' { Invoke-V35Updates 'updates' ([bool]$r.autoupdates -and $r.source -ne 'manual-check') }
        'update-engine' { Invoke-V35Updates 'update-engine' }
        'update-rc' { Invoke-V35Updates 'update-rc' }
        'update-mod' { Invoke-V35Updates 'update-mod' }
        'rollback-engine' { Invoke-V35Updates 'rollback-engine' }
        'rollback-mod' { Invoke-V35Updates 'rollback-mod' }
        'analyze' { $null=Get-StudioHardware ([int]$r.screenwidth) ([int]$r.screenheight);Write-Host 'Analyse matérielle terminée.' }
        'system' { Assert-Engine;$sys=Get-V29System;[IO.File]::WriteAllText((Join-Path $Root 'logs\v29-system.json'),($sys|ConvertTo-Json -Depth 4),$Utf8);Write-Host 'Diagnostic NVIDIA termine.' }
        'heap' { Assert-Engine;Set-V31Heap ([string]$r.source) }
        'streamline' { Assert-Engine;Install-V31Streamline ([string]$r.source) }
        'presentmon' { Install-V32PresentMon }
        'power-high' { Set-V32PowerScheme $false }
        'power-restore' { Set-V32PowerScheme $true }
        'compare' { Write-Host (Get-V29Recommendation ([string]$r.scene)) }
        'verify' {
            $manifest=Get-Content -LiteralPath (Get-V35ManifestPath) -Raw | ConvertFrom-Json
            foreach($f in $manifest) { $p=Join-Path $Root $f.path; if (!(Test-Path -LiteralPath $p -PathType Leaf) -or (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ine $f.sha256) { throw "Fichier moteur incorrect : $($f.path)" } }
            Assert-BundledSave (Join-Path $Root 'RTX-save-import\7952987A')
            Write-Host "Moteur et sauvegarde fournie vérifiés ($($manifest.Count) fichiers moteur)."
        }
        'import' { if ($r.source) { if((Test-Path -LiteralPath ([string]$r.source) -PathType Leaf) -and ([IO.Path]::GetExtension([string]$r.source) -ieq '.zip')){Import-ZipSave ([string]$r.source)}else{Import-Saves -SourcePath ([string]$r.source) -Confirmed} } else { Import-Saves -Bundled -Confirmed } }
        'mod' { Set-MenyooPreference ([bool]$r.mod); Sync-MenyooRtx }
        'export' { Export-Diagnostics }
        'launch' {
            Assert-Engine
            if ($r.profile -notin 'balanced','performance','quality','action','adaptive','diagnostic') { throw 'Profil inconnu.' }
            if ($r.console -notin 'Series S','Series X') { throw 'Mode console inconnu.' }
            $game=(Resolve-Path -LiteralPath ([string]$r.game)).Path
            if (!(Test-Path -LiteralPath (Join-Path $game 'game_scarlett_master.exe') -PathType Leaf)) { throw 'Le dossier du jeu doit contenir game_scarlett_master.exe.' }
            if ($game -ieq $Root -or $game.StartsWith($Root+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Choisir le dossier externe de ton jeu, pas le dossier Larp.' }
            $game | Set-Content -LiteralPath (Join-Path $Root 'game-dir.txt') -Encoding UTF8
            Write-Host 'V35 - verification de la progression...'
            Ensure-PersonalSave
            $marker=Join-Path $Root 'RTX-v22-profile.txt'
            $boostFile=Join-Path $Root 'RTX-v23-boost.json'
            $previous=''; if(Test-Path -LiteralPath $marker) { $previous=(Get-Content -LiteralPath $marker -Raw).Trim() }
            $mode='off';if($r.boost){$mode=[string]$r.boost}
            $fg='profile';if($r.boostfg){$fg=[string]$r.boostfg}
            if($mode -notin 'off','quality','smart','extreme','auto' -or $fg -notin 'profile','fsr2','dlss2','dlss3','dlss4','dlss5','dlss6','mvfg2','mvfg3','mvfg4','off'){throw 'Option FPS Boost inconnue.'}
            $r|Add-Member -NotePropertyName engineVersion -NotePropertyValue (Get-V35EngineState).tag -Force
            $mRecord=Get-MenyooRecord;$r|Add-Member -NotePropertyName modVersion -NotePropertyValue $(if($mRecord){$mRecord.version}else{'none'}) -Force
            $trial=Get-V30Trial $r
            $tuneId='off'
            if($trial){$r.resolution=$trial.resolution;$r.engineboost=$trial.engine;$tuneId=$trial.key+'|'+$trial.candidate}
            $hardware=$null;$autoKey=''
            if($mode -eq 'auto' -or $r.profile -eq 'adaptive'){$hardware=Get-StudioHardware ([int]$r.screenwidth) ([int]$r.screenheight);$autoKey=($hardware.resolution+'|'+$hardware.upscaler+'|'+$hardware.dlss+'|'+$hardware.cores)}
            if(!$hardware){$hardware=Get-StudioHardware ([int]$r.screenwidth) ([int]$r.screenheight)}
            $script:V28EnginePlan=Get-V28EnginePlan $r $hardware
            # V56: scoped 12 GiB RTX 4070 Smart Quality baseline, never overrides benchmark trials.
            $smart56=($r.profile -eq 'adaptive' -and !$trial -and $hardware.gpu -match '(?i)RTX\s*4070\b' -and $hardware.vram_mib -ge 11000 -and $hardware.vram_mib -le 13000 -and $mode -in 'off','quality','smart')
            if($smart56){$autoKey+='|V56-smart-1440-balanced-40';if(!$r.resolution -or $r.resolution -eq 'profile'){if(([int]$r.screenwidth -ge 2560 -and [int]$r.screenheight -ge 1440) -or $hardware.display -eq '2560x1440'){$r|Add-Member -NotePropertyName resolution -NotePropertyValue '2560x1440' -Force}}}
            $resolution=[string]$r.resolution;if(!$resolution){$resolution='profile'};if($resolution -notin 'profile','2560x1440','1920x1080','1664x936','1280x720'){throw 'Resolution inconnue.'}
            $state=[ordered]@{version=35;tune=$tuneId;resolution=$resolution;mode=$mode;fg=[string]$script:V28EnginePlan.effective_request_fg;memory=[bool]$r.boostmemory;reflex=[bool]$r.boostreflex;console=[string]$r.console;autoKey=$autoKey}
            if($mode -eq 'off'){$state.memory=$false;$state.reflex=$false}
            $state['managedBudget']=Get-V33Budget $state.console $hardware $state.memory
            if($state.console -eq 'Series X' -and (!$hardware.vram_mib -or $hardware.vram_mib -lt 10000)){Write-Warning 'Series X : VRAM insuffisante ou non confirmee ; aucun cap automatique. Series S recommande.'}
            $oldBoost=$null
            if(Test-Path -LiteralPath $boostFile){$oldBoost=Get-Content -LiteralPath $boostFile -Raw | ConvertFrom-Json}
            $baseline=Get-StreamBudget
            if($oldBoost -and ($oldBoost.memory -or $oldBoost.managedBudget)){$baseline=[string]$oldBoost.baseline;if(!$baseline){$baseline='default'}}
            if($baseline -notmatch '^(default|[1-9][0-9]{0,6})$'){throw 'Budget streaming precedent invalide.'}
            $changed=$false
            if($oldBoost){
                $changed=($oldBoost.mode -ne $state.mode -or $oldBoost.fg -ne $state.fg -or [bool]$oldBoost.memory -ne $state.memory -or [bool]$oldBoost.reflex -ne $state.reflex -or $oldBoost.console -ne $state.console -or [string]$oldBoost.managedBudget -ne [string]$state.managedBudget)
            }else{$changed=($mode -ne 'off')}
            if(!$oldBoost -or $oldBoost.version -ne 35 -or $oldBoost.autoKey -ne $autoKey -or (($resolution -ne 'profile' -or $oldBoost.resolution) -and $oldBoost.resolution -ne $resolution)){$changed=$true}
            if($trial -or ($oldBoost -and $oldBoost.tune -and $oldBoost.tune -ne $tuneId)){$changed=$true}
            if ($previous -ne $r.profile -or $r.reapply -or $changed -or !(Test-Path -LiteralPath (Join-Path $Data 'settings.ini'))) {
                Write-Host 'Application du profil graphique...'
                # Preserve exact settings before changing any of the three configuration files.
                $backup=New-Backup 'v23-before-profile'
                foreach($name in 'options.ini'){ $f=Join-Path $Root $name;if(Test-Path -LiteralPath $f){Copy-Item -LiteralPath $f -Destination $backup} }
                foreach($name in 'settings.ini','menu_style.ini'){ $f=Join-Path $Data $name;if(Test-Path -LiteralPath $f){Copy-Item -LiteralPath $f -Destination $backup} }
                Restore-AdvancedPlan
                Apply-Profile ([string]$r.profile) $hardware $state.console
                Apply-FpsBoost $state.mode $state.fg $state.memory $state.reflex $state.console ([string]$r.profile) $hardware
                Apply-AdvancedPlan $state.mode $hardware ([string]$r.profile) $state.console
                if($resolution -ne 'profile'){Set-IniValues (Join-Path $Data 'settings.ini') ([ordered]@{resolution=$resolution}) 'picture'}
                if($smart56){$smartPic=[ordered]@{upscaler='dlss';upscaler_mode='balanced';frame_rate='40'};if($fg -eq 'profile' -and $script:V28EnginePlan.effective_request_fg -eq 'profile'){$smartPic['frame_generator']='dlss';$smartPic['frame_generation']='2x'};Set-IniValues (Join-Path $Data 'settings.ini') $smartPic 'picture';Set-IniValues (Join-Path $Data 'settings.ini') ([ordered]@{desired_fps='40'}) 'untested';Set-IniValues (Join-Path $Root 'options.ini') ([ordered]@{frame_rate='40'}) '';Write-Host 'Smart Quality V56 : DLSS Balanced, cible moteur 40 (pas FPS garantis). F10 pour comparer Quality.'}
                if($trial){Set-IniValues (Join-Path $Data 'settings.ini') ([ordered]@{upscaler='dlss';upscaler_mode=$trial.dlss}) 'picture'}
                [IO.File]::WriteAllText($marker,[string]$r.profile,$Utf8)
                Write-Host "Configuration precedente : $backup"
            } else { Write-Host 'Profil et Boost inchanges : reglages F10 conserves.' }
            # Managed budget follows console/VRAM, independent of graphical Boost.
            $targetBudget=if($state.managedBudget){$state.managedBudget}elseif($oldBoost -and ($oldBoost.memory -or $oldBoost.managedBudget)){$baseline}else{Get-StreamBudget}
            if((Get-StreamBudget) -ne $targetBudget){Set-IniValues (Join-Path $Root 'options.ini') ([ordered]@{stream_budget=$targetBudget}) ''}
            Write-Host "V35 : $($state.console) | streaming $targetBudget Mio (default = moteur)."
            $state['baseline']=$baseline
            [IO.File]::WriteAllText($boostFile,($state|ConvertTo-Json),$Utf8)
            Write-BoostSession $r $state
            $script:V28EnginePlanPath=Save-V28EnginePlan $script:V28EnginePlan
            foreach($n in 'engine-evidence.log','engine-session.json'){ $old=Join-Path $Root ('logs\'+$n);if(Test-Path -LiteralPath $old -PathType Leaf){Remove-Item -LiteralPath $old -Force} }
            $pcFile=Join-Path $Root 'logs\pc-session.json'
            [IO.File]::WriteAllText($pcFile,([ordered]@{timestamp=(Get-Date -Format o);enabled=[bool]$r.pcboost;status=if($r.pcboost){'En attente du processus LARP'}else{'Priorite Windows standard'};changes='Aucun changement global Windows'}|ConvertTo-Json),$Utf8)
            $script:TelemetryEnabled=[bool]$r.telemetry
            $pref=Join-Path $Root 'RTX-telemetry-off.txt'
            if ($script:TelemetryEnabled) { if(Test-Path -LiteralPath $pref){ Remove-Item -LiteralPath $pref -Force } } else { [IO.File]::WriteAllText($pref,'off',$Utf8) }
            Write-Host 'Préparation de Menyoo...'
            Set-MenyooPreference ([bool]$r.mod)
            $script:SessionLaunch=$true
            $logPath=Join-Path $Root 'logs\play.log'
            $started=Get-Date
            $sessionOk=$false
            $script:V30OverlayEnabled=[bool]$r.overlay
            $tuningFingerprint=if($trial){Get-V30SettingsFingerprint}else{''}
            try {
                $cmd='series-s.cmd'; if($r.console -eq 'Series X') { $cmd='series-x.cmd' }
                Write-Host 'Lancement NVIDIA. Laisser le jeu terminer ses shaders, puis Entrée / Start.'
                Start-Official $cmd
                $sessionOk=$true
            } finally {
                if ((Test-Path -LiteralPath $logPath) -and (Get-Item -LiteralPath $logPath).LastWriteTime -ge $started.AddSeconds(-1)) {
                    try { Write-V28SessionReport $script:V28EnginePlan $r $logPath; Save-V29Benchmark $r $script:V28EnginePlan $sessionOk } catch { Write-Warning "Diagnostic moteur / comparaison : $($_.Exception.Message)" }
                    try { Save-V30Trial $trial $logPath $sessionOk $tuningFingerprint } catch { Write-Warning "Auto-Tuning : $($_.Exception.Message)" }
                    try { Export-Diagnostics } catch { Write-Warning "Export : $($_.Exception.Message)" }
                } elseif($trial -and !$sessionOk) { try { Save-V30Failure $trial } catch { Write-Warning $_.Exception.Message } }
            }
        }
        default { throw 'Action inconnue.' }
    }
    Write-Output 'STUDIO_WORKER_RESULT=0'
    exit 0
} catch {
    Write-Output "ERREUR : $($_.Exception.Message)"
    Write-Output "Emplacement : $($_.InvocationInfo.PositionMessage)"
    Write-Output "Pile PowerShell : $($_.ScriptStackTrace)"
    Write-Output 'STUDIO_WORKER_RESULT=1'
    exit 1
}
finally {if($script:V35Mutex){if($script:V35LockHeld){try{$script:V35Mutex.ReleaseMutex()}catch{}};$script:V35Mutex.Dispose()}}
