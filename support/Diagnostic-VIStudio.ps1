# Windows PowerShell 5.1. Read-only inspection of a local VIStudio installation.
[CmdletBinding()]
param([string]$Base = (Get-Location).Path)
$ErrorActionPreference = 'Stop'
$root = (Get-Item -LiteralPath $Base).FullName
if (-not (Test-Path -LiteralPath $root -PathType Container)) { throw 'Select the installation directory.' }
$report = New-Object 'System.Collections.Generic.List[string]'
function Record([string]$s) { $report.Add($s); Write-Host $s }
$failed = $false
Record 'VIStudio - diagnostic de demarrage (lecture seule)'
Record ('Windows: ' + [Environment]::OSVersion.Version.ToString())
Record ('PowerShell: ' + $PSVersionTable.PSVersion.ToString())
Record ('64 bits: ' + [Environment]::Is64BitOperatingSystem)
try {
 Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase
 Record 'WPF: OK'
} catch { Record 'WPF: ECHEC'; $failed = $true }
$required = @('VI Studio.exe','studio-bootstrap.ps1','studio-validate.ps1','studio.xaml','Larp\v33-profiles.ps1','LARP-Studio.ps1','VI Studio\core.ps1','VI Studio\hub-embedded.ps1','VI Studio\hub-embedded.xaml','VI Studio\v43-extensions-ui.ps1','VI Studio\v58\version.txt','VI Studio\v58\Update-Core.ps1','VI Studio\v58\Update-Studio.ps1')
foreach ($rel in $required) {
 $path = Join-Path $root $rel
 if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
  Record ('MANQUANT: ' + $rel); $failed = $true; continue
 }
 if ((Get-Item -LiteralPath $path).Length -eq 0) {
  Record ('VIDE: ' + $rel); $failed = $true; continue
 }
 Record ('PRESENT: ' + $rel)
 if ($rel.EndsWith('.ps1')) {
  $tokens = $null; $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$tokens,[ref]$errors)
  foreach ($err in $errors) {
   Record ('SYNTAXE: ' + $rel + ' ligne ' + $err.Extent.StartLineNumber + ' (' + $err.ErrorId + ')')
   $failed = $true
  }
 }
}
$v = Join-Path $root 'VI Studio\v58\version.txt'
if (Test-Path -LiteralPath $v -PathType Leaf) {
 $value = (Get-Content -LiteralPath $v -Raw).Trim()
 if ($value -match '^\d+\.\d+\.\d+$') { Record ('Version: ' + $value) }
 else { Record 'Version: format inattendu'; $failed = $true }
}
Record 'Aucun script du launcher execute; aucune modification de l installation.'
if ($failed) { Record 'RESULTAT: fichier ou composant manquant/invalide.' }
else { Record 'RESULTAT: controles statiques OK; le lancement reel reste a tester.' }
$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'VIStudio-diagnostic.txt'
if (-not (Test-Path -LiteralPath (Split-Path -Parent $out) -PathType Container)) {
 $out = Join-Path ([IO.Path]::GetTempPath()) 'VIStudio-diagnostic.txt'
}
$report.ToArray() | Set-Content -LiteralPath $out -Encoding UTF8
Write-Host ('Rapport: ' + $out)
if ($failed) { exit 1 }
