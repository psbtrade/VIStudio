param([switch]$All)
$ErrorActionPreference = 'Stop'
$targets = @('LARP-Studio.ps1','studio-bootstrap.ps1','studio-validate.ps1','Larp\v33-profiles.ps1','VI Studio\hub-embedded.ps1','VI Studio\v52-native.ps1','VI Studio\v52-ui.ps1','VI Studio\core.ps1','VI Studio\worker.ps1','VI Studio\hub.ps1','VI Studio\test-v37-mod.ps1','VI Studio\test-v39-install.ps1','VI Studio\test-v40-state.ps1','VI Studio\v43-extensions.ps1','VI Studio\v43-extensions-ui.ps1','VI Studio\v43-worker.ps1','VI Studio\v41-guide-core.ps1','VI Studio\v41-guide-overlay.ps1','VI Studio\test-v43.ps1')
if ($All) {
    $targets += @('Larp\v33-test-profiles.ps1','Larp\v35-updates.ps1','Larp\v35-test-updates.ps1','Larp\v26-intelligence.ps1','Larp\v28-engine.ps1','Larp\v29-tools.ps1','Larp\v31-nvidia.ps1','Larp\v32-uac-broker.ps1','Larp\v32-elevated.ps1','Larp\v32-presentmon-install.ps1','Larp\v29-presentmon.ps1','Larp\v30-tuning.ps1','Larp\v30-overlay.ps1','Larp\v30-test-tuning.ps1','Larp\bin\studio-launch-v28.ps1','Larp\v22-core.ps1','Larp\v22-worker.ps1','Larp\menyoo-rtx4070.ps1','Larp\launcher-rtx4070.ps1')
}
$failed = $false
foreach ($relative in $targets) {
    $file = Join-Path $PSScriptRoot $relative
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) {
        [Console]::Error.WriteLine("Fichier absent : $relative")
        $failed = $true
        continue
    }
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($file,[ref]$tokens,[ref]$errors)
    if ($errors.Count -gt 0) {
        $failed = $true
        foreach ($err in $errors) {
            [Console]::Error.WriteLine(('{0}:{1}:{2} : {3}' -f $relative,$err.Extent.StartLineNumber,$err.Extent.StartColumnNumber,$err.Message))
        }
    } else {
        Write-Output "SYNTAXE OK : $relative"
    }
}
if ($failed) { exit 1 }
exit 0
