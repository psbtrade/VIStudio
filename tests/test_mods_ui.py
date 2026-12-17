"""VI Studio regression checks for mod tab routing, safe uninstall and release notes."""
from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
html=(r/"src/index.html").read_text(encoding="utf-8")
js=(r/"src/studio.js").read_text(encoding="utf-8")
mods=(r/"src/featured-mods.js").read_text(encoding="utf-8")
rust=(r/"src/main.rs").read_text(encoding="utf-8")
ext=(r/"src/extensions.rs").read_text(encoding="utf-8")
admin=(r/"src/improvements.js").read_text(encoding="utf-8")
workflow=(r/".github/workflows/release.yml").read_text(encoding="utf-8")
for term in ['data-modsub="available"','data-modsub="installed"','data-modsub="saves"',
             'id="modCatalogInline"','id="modSaveInline"','id="files"','id="emoteRemove"',
             'data-tab="improvements"','data-pane="setup" title="Guide d’installation">Guide',
             'id="homeUpdate"','id="pinnedLegalTorrents"']:
    assert term in html, f"UI missing: {term}"
assert 'switchModSubTab' in html and 'switchModSubTab("installed"' in js
assert 'Nouvelle mise à jour disponible : Installer !' in html
assert 'data-uninstall' in html and 'uninstall-mod' in html and 'uninstall-mod' in mods
assert 'fn uninstall_mod_backup' in rust and '"uninstall-mod" =>' in rust
assert 'ModBackups' in rust and 'fs::rename' in rust
assert '"ext-emotes-remove"' in ext and 'remove_emotes' in ext
assert '"catalog-stage"' in js and 'Installer et activer' in js
assert '"idea-list"' in admin and '"idea-new"' in admin and '"idea-vote"' in admin
assert '"idea-admin"' in admin and '"idea-state"' in admin
assert '"pinned-download"' in admin and '"pinned-save"' in admin
assert 'api.github.com/repos/psbtrade/VIStudio/releases' in admin
assert '--notes-file release-notes.md' in workflow and 'fetch-depth: 0' in workflow
assert (r/"release/notes.py").exists()
print("VI Studio mod routing, safe removal, suggestions, downloads and release notes: OK")
