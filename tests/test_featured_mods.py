"""Regression checks for the curated VI Studio discovery catalog."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
s=(root/"src/featured-mods.js").read_text(encoding="utf-8")
html=(root/"src/index.html").read_text(encoding="utf-8")
rust=(root/"src/main.rs").read_text(encoding="utf-8")
assert s.count('id:"') >= 7, "Missing featured mods"
for key in ["homestead","home-sweet-home","dispatch-life","bbc-mods","chiev-vi","open-interiors","vi-emotes"]:
    assert 'id:"'+key+'"' in s, f"Missing {key}"
assert 'install:"review"' in s and 'install:"existing"' in s
assert 'id:"homestead"' in s and 'git.gtahub.st/seven/homestead' in s
assert "VI_MOD_PICKS" in s and "viModCard" in s and "viFeaturedMods" in s
assert "engines:[" in s and "compatibility:[" in s
assert "Illustration VI Studio" in s and "Photos du mod" in s
assert "/*VI_FEATURED*/" in html and 'include_str!("featured-mods.js")' in rust
assert "viCuratedGrid" in html
# Curated project discovery must not auto-run third-party binaries.
assert 'install:"review"' in s
assert "autoInstall" not in s and "Command::new" not in s
print("VI Studio featured mods: OK")
