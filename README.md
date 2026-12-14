# VIStudio — Windows launcher

**[English](#english) · [Français](#français) · [Releases / Téléchargements](https://github.com/psbtrade/VIStudio/releases)**

Independent Windows launcher and configuration interface. No game files included.

> **Distribution status / État de la distribution:** Full launcher files are organized in `launcher/`. The maintainer reported that the previous portable candidate opened successfully. The reorganized package still needs Windows validation before the public portable release is attached. / Le launcher est organisé ; la nouvelle archive portable reste à valider avant publication.

## English

VIStudio brings together engine selection, guided setup, graphics profiles, local diagnostics, community features and integrated updates. Availability and compatibility vary by engine.

### Download & start

1. Open [GitHub Releases](https://github.com/psbtrade/VIStudio/releases).
2. Once available, download **VIStudio-Portable.zip** from the release assets, not Source code or the incremental update ZIP.
3. Extract the entire archive, verify the checksum and scan the files.
4. Double-click **00-START-VIStudio.cmd**, then the in-app installation guide. Alternatively open `VIStudio/VI Studio.exe` directly.

[**Full installation guide (EN)**](docs/INSTALL-EN.md) · [Report an issue](https://github.com/psbtrade/VIStudio/issues)

## Français

VIStudio centralise le choix des moteurs, la configuration guidée, les profils graphiques, les diagnostics locaux, les fonctions communautaires et les mises à jour intégrées. La disponibilité et la compatibilité dépendent du moteur.

### Télécharger et démarrer

1. Ouvrir [GitHub Releases](https://github.com/psbtrade/VIStudio/releases).
2. Dès sa publication, télécharger **VIStudio-Portable.zip** dans les fichiers de la release, et non Source code ou le ZIP de mise à jour.
3. Extraire toute l'archive, vérifier son empreinte et analyser les fichiers.
4. Double-cliquer sur **00-START-VIStudio.cmd**, puis ouvrir le guide intégré. Alternative : `VIStudio/VI Studio.exe`.

[**Tutoriel complet (FR)**](docs/INSTALL-FR.md) · [Signaler un problème](https://github.com/psbtrade/VIStudio/issues)

## Test from repository / Tester depuis le dépôt

For a maintainer smoke test, download the repository ZIP from **Code → Download ZIP**, extract the entire archive and open `00-START-VIStudio.cmd` in the extracted root. The program itself lives in `launcher/`. This source archive is not the final validated portable release. / Pour un essai technique, télécharger le ZIP du dépôt, tout extraire et lancer `00-START-VIStudio.cmd` à la racine. Le logiciel est dans `launcher/`. L'archive des sources n'est pas la release portable validée.

## Releases / Versions

| Asset | Purpose / Utilisation |
| --- | --- |
| VIStudio-Portable.zip | Full launcher / Launcher complet (pending / à publier) |
| VI-Studio-update.zip + release.json | Incremental update / Mise à jour intégrée |
| VIStudio-Recuperation.zip | Existing installation recovery / Récupération |
| VIStudio-Setup.exe | Optional installer / Installateur facultatif (not published / non publié) |

Existing beta releases are incremental updates, not standalone installations.

## Development / Développement

- `launcher/` — full launcher tree / arborescence complète du logiciel.
- `distribution/` — manifests and release tools / manifestes et outils de publication.
- `ci/`, `release/`, `baseline/` — existing incremental update pipeline / système de mises à jour existant.
- `community/` — community service and database scripts / service communautaire.
- `support/` — startup diagnostics / diagnostic de démarrage.

For future versions, update reviewed launcher sources and the corresponding incremental update metadata, test clean installation and upgrade, then publish new versioned assets. Use the [portable workflow](.github/workflows/portable-release.yml) for compiler-free packaging and the [maintainer guide](distribution/RELEASES.md) for release management. Existing assets must not be overwritten. The optional [Inno Setup workflow](.github/workflows/build-full-from-source.yml) is separate.

Pour les prochaines versions, modifier les sources contrôlées et les métadonnées de mise à jour correspondantes, tester le démarrage et la migration, puis publier une nouvelle version. Le workflow portable réutilise l'EXE existant, sans compilation. Les tests Windows de cette arborescence restent à effectuer.

## Legal & security / Sécurité et droits

VIStudio is independent and unaffiliated with Rockstar Games, Take-Two or other publishers. Use only authorized copies and redistributable resources. No unauthorized game builds, torrents, credentials or personal saves belong in this repository. Do not disable antivirus. Compatibility with every engine or game edition is not guaranteed.

VIStudio est indépendant, sans affiliation avec les éditeurs cités. Utiliser uniquement des copies autorisées et des ressources redistribuables. Aucun jeu, torrent de build non autorisée, identifiant ou sauvegarde privée ne doit être publié. Ne pas désactiver l'antivirus. La compatibilité avec chaque moteur ou édition n'est pas garantie.
