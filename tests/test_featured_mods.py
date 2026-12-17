"""Regression checks for the curated VI Studio discovery catalog."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
s=(root/"src/featured-mods.js").read_text(encoding="utf-8")
html=(root/"src/index.html").read_text(encoding="utf-8")
rust=(root/"src/main.rs").read_text(encoding="utf-8")
assert len(re.findall(r'(?:\\bid:|"id":)',s)) >= 20, "Expected at least 20 featured mods"
for key in ["homestead","home-sweet-home","dispatch-life","bbc-mods","chiev-vi","open-interiors","vi-emotes","viper","leonida-first-response","viduty","kerosene","vice-visor","grand-theft-menu","hot-cofvie","romance-mod","mandy-love","vice-menu","vi-ultrawide","viper-vr","friendzone"]:
    assert ('id:"'+key+'"' in s or '"id":"'+key+'"' in s), f"Missing {key}"
assert 'install:"review"' in s and 'install:"existing"' in s
assert 'id:"homestead"' in s and 'git.gtahub.st/seven/homestead' in s
assert "VI_MOD_PICKS" in s and "viModCard" in s and "viFeaturedMods" in s
assert "engines:[" in s and "compatibility:[" in s
assert "Illustration VI Studio" in s and "Photos du mod" in s
assert "/*VI_FEATURED*/" in html and 'include_str!("featured-mods.js")' in rust
assert "viCuratedGrid" in html
assert "viCuratedPhoto" in html and "viModHero" in html
assert "function viFindAuthorImage" in s and "function viSafeImage" in s
assert 'adultAllowed=false' in s and '(!x.adult || adultAllowed)' in s
assert 'https://api.github.com/repos/' in s
assert 'if(item.adult) return null;' in s
assert "viImageCache" in s
assert 'install:"review"' in s
# Curated project discovery must not auto-run third-party binaries.
assert 'install:"review"' in s
assert "autoInstall" not in s and "Command::new" not in s
print("VI Studio featured mods: OK")
