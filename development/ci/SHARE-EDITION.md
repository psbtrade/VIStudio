# VIStudio 59.0.8 — Share Edition (beta candidate)

This change is an incremental update for an existing VIStudio installation, not a complete launcher distribution. The full launcher, icon and personal progression are not present in this repository.

## First use

- Get an authorized copy of the game through its publisher and check platform/runtime compatibility. The launcher cannot guarantee that an official game edition is supported.
- In the library, use **Sélectionner mon jeu**, then choose the engine and install only its authorized dependencies.
- For MiniXS, six profiles map to existing launcher settings; AMD and Vodka use their existing Series S/X mode. LarpCity retains its native profiles. Bogdy is Radeon-only and its preset format is not validated.
- Close the game, choose the source engine in the library, then **Exporter ma progression**. Send the ZIP privately. The receiver selects a compatible installed engine and uses **Importer un ZIP**; existing saves are backed up. No personal data belongs in GitHub.
- The standalone Windows installer needs a clean, complete, redistributable launcher build (including its original icon). Do not use the installed game directory, a personal runtime, or a full machine backup as the source. See the local packaging script.

This beta does not redistribute game content, third-party binaries, proprietary assets or leaked material. No compatibility or FPS guarantee.

## Build a private Windows installer locally

Install Inno Setup 6 from https://jrsoftware.org/isinfo.php. Start with a clean complete redistributable launcher distribution updated to V59.0.8. Write a UTF-8 manifest listing each necessary launcher file, one relative Windows path per line. Include the EXE, LARP-Studio.ps1, VI Studio\core.ps1 and all required launcher scripts, XAML, and authorized assets. Do not list personal settings, saves, game binaries, engines or mods. Review all manifest entries and licenses yourself.

```powershell
powershell.exe -NoProfile -File .\ci\Build-ShareInstaller.ps1 -LauncherSource 'C:\VIStudio-Clean' -Manifest 'C:\VIStudio-Clean-files.txt' -OutputZip 'C:\Users\Public\VIStudio-Partage.zip' -ProgressionZip 'C:\Private\VI-Progression.zip'
```

Omit -ProgressionZip if you do not want to share a save. The result contains VIStudio-Setup.exe, a quick-start note, checksums and the optional private progression archive. The installer uses the launcher icon, installs per-user, creates Start Menu and optional desktop shortcuts, and supports normal Windows uninstall. It is not signed and must be tested on a clean Windows PC. Do not upload the private ZIP to public releases. The manifest is explicit because the complete launcher is absent from the repository.

## Bibliothèque V59.0.8

Vodka puis LarpCity apparaissent en favoris. Le menu Construction & Spa est retiré de la navigation ; les anciens fichiers locaux ne sont pas supprimés. Les options non compatibles restent désactivées. Le kit ZIP de publication contient les fichiers de mise à jour et l'outil de fabrication d'un installateur, pas le launcher complet. Le bouton de sélection du jeu ne fournit pas de jeu.

## V59.0.9 — Community Edition

Les profils JSON MiniXS, AMD et Vodka contiennent uniquement des modes et profils du launcher. Les options natives F10, LarpCity et Bogdy ne sont pas exportées automatiquement. Chat privé : voir community/README.md. Les mises à jour des mods sont détectées pour Menyoo MiniXS/AMD lorsque le manifeste et la version locale sont disponibles ; les autres mods restent à vérifier auprès de leurs auteurs.

## Public package V59.0.15
The update repository is not a standalone launcher. Supply a complete clean, legally redistributable launcher at version 59.0.15; review each manifest path. Use Inno Setup 6 and Windows PowerShell with Microsoft Defender enabled and current signatures. Do not include any game build, third-party runtime, save, guest session or admin credentials.

```powershell
powershell.exe -NoProfile -File .\Build-ShareInstaller.ps1 -LauncherSource 'C:\VIStudio-Clean' -Manifest 'C:\VIStudio-Clean-files.txt' -OutputZip 'C:\Users\Public\VIStudio-59.0.15.zip' -PublicDistribution
```
The public mode rejects a progression archive, requires the current version and scans staging files and the compiled installer locally. It writes SHA256.txt and SECURITY.txt when the commands succeed without matching detections. This is not a certification; test installation and uninstall on a clean Windows machine and scan the final ZIP before uploading. The installer remains unsigned without a signing certificate. No scan of the actual EXE is possible until a clean launcher source is available.

## V59.0.16
See GUIDE-INNO-PUBLIC.md and Creer-Installateur-Public.cmd in the release kit. The complete base launcher is not included; compile locally using a reviewed manifest and authorized files only.
