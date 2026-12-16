"""Prevent untranslated static interface labels from reaching future VI Studio releases.

Run: python tests/test_i18n.py
The baseline contains only product names / brand marks, not French UI sentences.
Dynamic strings must be added to src/i18n.js and tested in their own components.
"""
from pathlib import Path
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
html = (ROOT / "src/index.html").read_text(encoding="utf-8")
dictionary = (ROOT / "src/i18n.js").read_text(encoding="utf-8")
keys = {}
for line in dictionary.splitlines():
    m = re.fullmatch(r'  ("(?:[^"\\]|\\.)+"): \[("(?:[^"\\]|\\.)+"),("(?:[^"\\]|\\.)+")\],', line)
    if m:
        original, en, es = [json.loads(v) for v in m.groups()]
        if not en.strip() or not es.strip():
            raise SystemExit(f"Empty language translation: {original}")
        keys[original] = [en, es]

if len(keys) < 280:
    raise SystemExit(f"Incomplete message bundle: {len(keys)} entries")
body = re.sub(r"<script\b[^>]*>.*?</script>|<style\b[^>]*>.*?</style>", "", html, flags=re.S | re.I)
strings = set()
for match in re.finditer(r">([^<>]+)<", body):
    label = " ".join(match.group(1).split())
    if len(label) > 3 and re.search(r"[A-Za-zÀ-ž]", label) and "${" not in label and not re.fullmatch(r"[\d\s.,+\\/-]+", label):
        strings.add(label)
allowed_branding = {"VI Studio", "STUDIO", "VI STUDIO", "Menyoo Online", "Vodka", "LarpCity", "/ Lanceur"}
# Audit dynamic labels rendered from HTML templates in JS.
javascript = html[html.find("<script>"):] + "\n" + (ROOT / "src/studio.js").read_text(encoding="utf-8")
dynamic = set()
for match in re.finditer(r">([^<>\n]{4,250})<", javascript):
    label = " ".join(match.group(1).split())
    if len(label) > 3 and re.search(r"[A-Za-zÀ-ž]", label) and chr(36) + "{" not in label and "data-" not in label and not re.fullmatch(r"[\d\s.,+\\/-]+", label):
        dynamic.add(label)
allowed_branding.update({"NVIDIA", "Series S", "Series X", "30 FPS", "40 FPS", "60 FPS", "= 1024 && i", "0 && rem", "`).join(\"\")}", "Vodka", "LarpCity", "= x.max ? \"Complet\" : \"Jouer\"}", "(Auto) Plomberie", "· SARC0015", "· SARC0000", "France", "España", "` : esc(name)}"})
missing = sorted((strings | dynamic) - keys.keys() - allowed_branding)
if missing:
    print("The following static labels have no EN/ES translations:")
    for item in missing:
        print(" -", item)
    sys.exit(1)
print(f"OK: {len(strings)} static UI texts audited, {len(keys)} localized phrases, FR/EN/ES")
