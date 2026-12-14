# Releases — Guide mainteneur / Maintainer guide

## Distribution recommandée : portable

Le logiciel complet est dans `launcher/`. Le manifeste `development/distribution/launcher-files.txt` liste les fichiers autorisés pour la distribution. Ne pas ajouter de jeu, moteur tiers non redistribuable, torrent non autorisé, identifiant, sauvegarde ou cache personnel.

1. Modifier les sources revues dans `launcher/`. Pour une nouvelle version, synchroniser la version du launcher, les métadonnées et le tag de mise à jour. Le tag bêta est `studio-vX.Y.Z-beta` ; le tag stable est `studio-vX.Y.Z`.
2. Examiner licences et provenance et tester manuellement sur un Windows propre, y compris le démarrage, l'interface et la migration d'une installation précédente. Ne pas ignorer les alertes antivirus.
3. Préparer les assets incrémentaux compatibles `VI-Studio-update.zip` et `release.json` avec les empreintes exactes attendues par l'updater. Le pipeline historique doit être adapté à la nouvelle version, pas relancé avec ses anciens paramètres.
4. Ouvrir [Actions — portable](https://github.com/psbtrade/VIStudio/actions/workflows/portable-release.yml), choisir main, version et canal. Pour le premier contrôle, laisser publish décoché.
5. Le workflow prépare l'archive, contrôle le manifeste et la syntaxe, effectue un scan Defender à la demande avec signatures récentes, extrait le ZIP et exécute la validation du launcher et l'autotest WPF. Tout échec bloque la publication.
6. Après vérification des résultats et essai réel du logiciel, relancer avec publish activé. Le workflow joint `VIStudio-Portable.zip` et `VIStudio-Portable.sha256.txt` à la release correspondante existante, sans écraser un asset. Publier le brouillon manuellement le cas échéant.
7. Vérifier le lien direct en navigation privée et l'empreinte du ZIP, puis afficher le lien exact de la release validée dans le README. Les préversions ne sont pas nécessairement accessibles via `releases/latest`.

## English summary

Keep `launcher/` as the application source of truth. Update version and incremental metadata together. Review licensing and security, run a clean Windows and upgrade test, then use the portable workflow with publish disabled. Review the logs before running it again with publish enabled. It attaches the portable ZIP and checksum to an existing matching release; it never replaces existing assets. Check the public download and update the landing page after publication.

## Optional Inno Setup installer

The installer is optional. See [Inno Setup guide](../ci/GUIDE-INNO-PUBLIC.md) and [full-source build](../../.github/workflows/build-full-from-source.yml).

For the separate [staged installer workflow](../../.github/workflows/full-installer.yml), prepare the reviewed public package, upload `VIStudio-Public-Package.zip` to an unpublished staging release `installer-input-X.Y.Z`, provide its SHA-256 and test with publish disabled. Only publish after successful checks and manual review. Remove the staging draft when no longer needed.

## Security / Sécurité

The scanner must be operational and return success with current signatures. The portable workflow uses the documented on-demand custom scan without automatic remediation, so detections fail the check. No real-time protection settings are changed. A hash proves integrity, not safety. The EXE may be unsigned. A real Windows test and review of redistribution rights remain required. Do not overwrite or delete old release assets in routine maintenance.
