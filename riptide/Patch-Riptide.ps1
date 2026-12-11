param([Parameter(Mandatory=$true)][string]$SourceRoot)
$ErrorActionPreference='Stop'
$src=Join-Path $SourceRoot 'src\builder.cpp'
if(!(Test-Path -LiteralPath $src -PathType Leaf)){throw 'Source Riptide absente.'}
$utf8=New-Object System.Text.UTF8Encoding($false)
function GitBlobHash([byte[]]$bytes){
 $head=[Text.Encoding]::ASCII.GetBytes(('blob '+$bytes.Length+[char]0))
 $buf=New-Object byte[] ($head.Length+$bytes.Length)
 [Array]::Copy($head,0,$buf,0,$head.Length);[Array]::Copy($bytes,0,$buf,$head.Length,$bytes.Length)
 $sha=[Security.Cryptography.SHA1]::Create();try{([BitConverter]::ToString($sha.ComputeHash($buf))).Replace('-','').ToLowerInvariant()}finally{$sha.Dispose()}
}
$bytes=[IO.File]::ReadAllBytes($src)
$s=$utf8.GetString($bytes).Replace("`r`n","`n")
if((GitBlobHash ($utf8.GetBytes($s))) -ne 'f4adf0169fcf01de8fa3c140fe004204b5ed922c'){throw 'Source builder.cpp differente de Riptide 1.5.6 verifiee. Aucun patch applique.'}
function Change([string]$old,[string]$new){
 $i=$script:s.IndexOf($old,[StringComparison]::Ordinal)
 if($i -lt 0 -or $script:s.IndexOf($old,$i+$old.Length,[StringComparison]::Ordinal) -ge 0){throw ('Ancre unique absente : '+$old.Substring(0,[Math]::Min(70,$old.Length)))}
 $script:s=$script:s.Substring(0,$i)+$new+$script:s.Substring($i+$old.Length)
}
Change 'const char* const kModeName[kModeCount] = {"OBJECTS", "VEHICLES", "PEDS", "MOVE & EDIT"};' ('const char* const kModeName[kModeCount] = {"OBJETS", "VEHICULES", "PERSOS", "RENOVATION"};'+"`n"+'#include "vi57_builder.inc"')
Change '    g_cat[kObjects] = objects::catalog();' ('    g_cat[kObjects] = objects::catalog();'+"`n"+'    vi57Shelves(g_cat[kObjects]);')
Change '    if (!pickable(e)) return flash("Point at something to delete it");' @'
    if (!pickable(e)) return flash("Vise un objet");
    bool owned=false;
    for (const auto& u:g_undo) if (u.e==e && u.placed) { owned=true; break; }
    if (!owned) {
        if (g_mode!=kEdit || e==g_held) return flash("Objet original: mode Renovation, sans le porter");
        if (vi57Hide(e)) return flash("Meuble masque - U ou RB+X pour restaurer");
        return flash("Objet protege ou masquage indisponible");
    }
'@
Change '    if (game::exists(g_held)) return letGo(false);' @'
    if (game::exists(g_held)) return letGo(false);
    if (vi57RestoreOne()) return flash("Meuble original restaure");
'@
Change 'void input(float dt) {' @'
void input(float dt) {
    const bool left=vkDown(VK_GAMEPAD_LEFT_SHOULDER), right=vkDown(VK_GAMEPAD_RIGHT_SHOULDER);
    if (vkDown(VK_GAMEPAD_X) && (left || right)) {
        if (ui::keyPressed(VK_GAMEPAD_X) && left!=right) { if(left) copyHover(); else undo(); }
        for (bool& w:g_was) w=true;
        return;
    }
'@
Change 'void stop() {' ('void stop() {'+"`n"+'    vi57RestoreAll();')
Change 'void drawPanel() {' ('#include "vi57_draw.inc"'+"`n"+'void drawPanel() {')
Change '    if (!typing && !ui::isOpen() && ui::keyPressed(ui::hotkey(ui::Hotkey::Builder))) setActive(!g_on);' @'
    static bool vi57ChordWas=false;
    const bool vi57Chord=vkDown(VK_GAMEPAD_LEFT_SHOULDER) && vkDown(VK_GAMEPAD_RIGHT_SHOULDER) && vkDown(VK_GAMEPAD_Y);
    if (!typing && !ui::isOpen() && (ui::keyPressed(ui::hotkey(ui::Hotkey::Builder)) || (vi57Chord && !vi57ChordWas))) setActive(!g_on);
    vi57ChordWas=vi57Chord;
'@
Change '        input(dt);' ('        if (!vi57Chord) input(dt); else for(bool& w:g_was) w=true;')
Change '    drawPanel();' ('    drawPanel();'+"`n"+'    vi57DrawCatalog();')
foreach($n in 'vi57_builder.inc','vi57_models.inc','vi57_draw.inc'){Copy-Item -LiteralPath (Join-Path $PSScriptRoot $n) -Destination (Join-Path $SourceRoot ('src\'+$n)) -Force}
[IO.File]::WriteAllText($src,$s,$utf8)
Write-Host 'Patch source Riptide V57 applique.' -ForegroundColor Green
