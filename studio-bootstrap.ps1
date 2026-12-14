$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$log=Join-Path $root 'studio-console.log'
try {
    $ps=Join-Path $PSHOME 'powershell.exe'
    & $ps -NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File (Join-Path $root 'studio-validate.ps1') *> $log
    if($LASTEXITCODE -ne 0){throw 'Validation du demarrage impossible. Voir le journal.'}
    & $ps -NoLogo -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File (Join-Path $root 'LARP-Studio.ps1') *>> $log
    exit $LASTEXITCODE
} catch {
    $message=$_.Exception.Message
    try { $_ | Out-String | Add-Content -LiteralPath $log } catch {}
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $details=if(Test-Path -LiteralPath $log){(Get-Content -LiteralPath $log -Tail 10) -join "`n"}else{''}
        [void][System.Windows.Forms.MessageBox]::Show("$message`n`n$details`n`nJournal : $log",'LARP Studio - erreur de demarrage','OK','Error')
    } catch {}
    exit 1
}
