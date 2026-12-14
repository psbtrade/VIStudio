# VIStudio — Windows launcher

**[English](#english) · [Français](#français) · [Downloads / Téléchargements](https://github.com/psbtrade/VIStudio/releases)**

[![Download VIStudio](https://img.shields.io/badge/Download-VIStudio%20%7C%20Windows-2563eb?style=for-the-badge)](https://github.com/psbtrade/VIStudio/releases/tag/studio-v59.0.17-beta)

> **Portable release status / État de la version portable :** The full launcher is organized in this repository. The dedicated portable asset is awaiting successful Windows and antivirus verification. / Le logiciel complet est organisé dans ce dépôt. Le ZIP portable dédié reste en attente de validation Windows et antivirus. Existing update ZIPs are not standalone installations.

## English

VIStudio brings together engine selection, guided setup, graphics profiles, local diagnostics, community features and integrated updates. Availability and compatibility vary by engine.

### Download & start

1. Open the **Download VIStudio** link above and look for **VIStudio-Portable.zip** in Assets. If absent, the full release is not yet available.
2. Extract the entire archive and verify its checksum. Scan the files before running.
3. Double-click **00-START-VIStudio.cmd**. No separate installation or compiler is required.

The portable ZIP contains only the start file, quick-start instructions and the application folder. Do not download the incremental update ZIP or Source code for normal installation.

[**Installation guide (EN)**](docs/INSTALL-EN.md) · [Report an issue](https://github.com/psbtrade/VIStudio/issues)

## Français

VIStudio centralise le choix des moteurs, la configuration guidée, les profils graphiques, les diagnostics locaux, les fonctions communautaires et les mises à jour intégrées. La disponibilité et la compatibilité dépendent du moteur.

### Télécharger et démarrer

1. Cliquer sur **Download VIStudio** ci-dessus et chercher **VIStudio-Portable.zip** dans Assets. Si ce fichier est absent, la release complète n'est pas encore disponible.
2. Extraire entièrement le ZIP, vérifier son empreinte et analyser les fichiers.
3. Double-cliquer sur **00-START-VIStudio.cmd**. Aucun installateur séparé ni compilateur nécessaire.

Le ZIP portable ne contient que le raccourci de démarrage, le guide rapide et le dossier du logiciel. Ne pas télécharger le ZIP de mise à jour ou Source code pour une nouvelle installation.

[**Tutoriel complet (FR)**](docs/INSTALL-FR.md) · [Signaler un problème](https://github.com/psbtrade/VIStudio/issues)

## Portable package / Contenu du ZIP portable

```text
00-START-VIStudio.cmd
00-START-HERE.txt
VIStudio/
    VI Studio.exe
    ... (required application files)
```

## Releases / Versions

| Asset | Purpose / Utilisation |
| --- | --- |
| VIStudio-Portable.zip | Full launcher / Launcher complet (pending / à publier) |
| VIStudio-Portable.sha256.txt | Archive checksum / Empreinte |
| VI-Studio-update.zip + release.json | Incremental update / Mise à jour intégrée |
| VIStudio-Recuperation.zip | Existing installation recovery / Récupération |

## Development / Développement

- `launcher/` — full launcher source and resources / logiciel complet.
- `distribution/` — manifests and release tools / manifestes et outils de publication.
- `ci/`, `release/`, `baseline/` — existing incremental update pipeline / système de mises à jour existant.
- `community/` — community service and database scripts / service communautaire.
- `support/` — startup diagnostics / diagnostic de démarrage.

For maintainer testing only: Code → Download ZIP, extract the repository and run `00-START-VIStudio.cmd`. This is not the validated public package.

For future versions, update reviewed launcher sources and corresponding update metadata, test clean installation and upgrade, then publish new versioned assets. Use the [portable workflow](.github/workflows/portable-release.yml) and [maintainer guide](distribution/RELEASES.md). Existing assets must not be overwritten.

## Legal & security / Sécurité et droits

VIStudio is independent and unaffiliated with Rockstar Games, Take-Two or other publishers. Use only authorized copies and redistributable resources. No unauthorized game builds, torrents, credentials or personal saves belong in this repository. Do not disable antivirus. Compatibility with every engine or game edition is not guaranteed.

VIStudio est indépendant, sans affiliation avec les éditeurs cités. Utiliser uniquement des copies autorisées et des ressources redistribuables. Aucun jeu, torrent de build non autorisée, identifiant ou sauvegarde privée ne doit être publié. Ne pas désactiver l'antivirus. La compatibilité avec chaque moteur ou édition n'est pas garantie.
