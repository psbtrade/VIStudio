#!/usr/bin/env python3
"""Generate factual release notes from commits between the previous Rust release tag and HEAD.
Never claim a feature was tested if no matching test was run.
"""
import argparse
import re
import subprocess
from pathlib import Path

def git(*args):
    return subprocess.check_output(["git", *args], text=True, encoding="utf-8", errors="replace").strip()

def notes(version, sha):
    tags = git("tag", "--list", "rust-v*", "--sort=-version:refname").splitlines()
    current = f"rust-v{version}"
    previous = next((t for t in tags if t != current and re.fullmatch(r"rust-v\d+\.\d+\.\d+",t)), None)
    if previous:
        lines = git("log", "--no-merges", "--format=%s", f"{previous}..HEAD").splitlines()
    else:
        lines = git("log", "--no-merges", "--max-count=50", "--format=%s").splitlines()
    seen = set()
    features, fixes, dev = [], [], []
    for line in lines:
        msg = line.strip()
        if not msg or msg.lower() in seen or msg.startswith("Merge "):
            continue
        seen.add(msg.lower())
        bucket = fixes if re.search(r"fix|correct|repair|prevent|regression|secure|safety",msg,re.I) else dev if re.search(r"test|ci|workflow|lockfile|readme|audit",msg,re.I) else features
        bucket.append("- " + msg)
    result = [
        f"# VI Studio {version} · Windows x64",
        "",
        "**Téléchargement :** extraire entièrement `VIStudio-Windows-x64.zip` et ouvrir `VIStudio.exe`.",
        "",
        "Cette liste est générée automatiquement depuis les commits de la branche principale. "
        "Elle décrit les changements de code, pas une validation en jeu sur toutes les configurations.",
    ]
    if previous:
        result.extend(["",f"**Évolution depuis :** {previous}",f"[Comparer les modifications](https://github.com/psbtrade/VIStudio/compare/{previous}...{current})"])
    for heading, items in [("Nouveautés et améliorations",features),("Correctifs",fixes),("Maintenance et tests",dev)]:
        if items:
            result += ["",f"## {heading}",*items[:45]]
    result.extend(["","## Intégrité de l'archive",f"**SHA-256 :** `{sha}`",
        "", "Vérifie les exigences de tes moteurs et fais une sauvegarde avant d'installer des mods tiers."])
    return "\n".join(result)+"\n"

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--version",required=True)
    p.add_argument("--sha256",required=True)
    p.add_argument("--output",default="release-notes.md")
    a=p.parse_args()
    if not re.fullmatch(r"\d+\.\d+\.\d+",a.version) or not re.fullmatch(r"[a-fA-F0-9]{64}",a.sha256):
        raise SystemExit("Invalid version or checksum")
    Path(a.output).write_text(notes(a.version,a.sha256),encoding="utf-8")
    print("Release notes ready:",a.output)
