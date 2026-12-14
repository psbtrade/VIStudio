# VIStudio — Launcher Windows indépendant

VIStudio est une extension indépendante de launcher Windows. Ce dépôt est public et héberge le code disponible, les mises à jour et les outils de distribution. Il ne distribue pas de jeu ni de build propriétaire.

## Télécharger VIStudio

[**Versions et téléchargements (GitHub Releases)**](https://github.com/psbtrade/VIStudio/releases)

> **Installation complète : pas encore disponible sur GitHub.** Une édition portable (ZIP avec EXE et dépendances, sans compilation) est prévue via le [workflow portable](.github/workflows/portable-release.yml). Les releases 59.x existantes sont des mises à jour bêta pour une installation déjà fonctionnelle, pas des installateurs autonomes. Ne téléchargez pas « Source code (zip) » ni le kit de fabrication en pensant obtenir le launcher prêt à lancer.

| Fichier | Utilisation |
| --- | --- |
| `VIStudio-Portable.zip` | Launcher complet à extraire, sans installateur ; à publier après les tests Windows et la revue de sécurité. |
| `VIStudio-Setup.exe` | Installateur Windows complet, à publier après validation sur Windows propre ; actuellement absent. |
| `VI-Studio-update.zip` | Mise à jour pour une installation compatible existante. |
| `VIStudio-Recuperation.zip` | Récupération d'une installation compatible existante. |
| `VIStudio-Kit-Installateur.zip` | Kit de fabrication réservé au mainteneur, pas un installateur. |

La [version 59.0.17 bêta](https://github.com/psbtrade/VIStudio/releases/tag/studio-v59.0.17-beta) reste une mise à jour, pas une nouvelle installation. Aucun compte GitHub n'est nécessaire pour accéder aux fichiers publics.

## Erreur au démarrage : « Impossible de lancer LARP Studio »

1. Vérifiez que vous avez extrait tout le dossier de votre installation existante et non seulement l'exécutable.
2. Vérifiez l'historique de protection Windows et la provenance des fichiers. Ne désactivez pas l'antivirus et ne restaurez pas un fichier détecté sans vérification.
3. Si votre installation contient `DIAGNOSTIC.cmd`, lancez-le et conservez son résultat. Sinon, le [diagnostic en lecture seule](support/Diagnostic-VIStudio.ps1) vérifie les fichiers essentiels, WPF et la syntaxe des scripts, sans lancer le logiciel.
4. Pour utiliser ce diagnostic, téléchargez le script via GitHub, vérifiez son contenu, ouvrez Windows PowerShell dans son dossier et exécutez :
   ```powershell
   .\Diagnostic-VIStudio.ps1 -Base 'C:\chemin\vers\VIStudio'
   ```
   Le rapport `VIStudio-diagnostic.txt` est enregistré sur le Bureau (ou dans le dossier temporaire si le Bureau est indisponible). Vérifiez son contenu avant de le transmettre au support. Un diagnostic statique réussi ne garantit pas que le launcher démarre.

## Pour le mainteneur : publication de l'installateur complet

Une fois les sources complètes et contrôlées importées dans `launcher/`, avec le manifeste `distribution/launcher-files.txt`, le [workflow de compilation depuis les sources](.github/workflows/build-full-from-source.yml) peut construire un installateur, effectuer les tests Windows et joindre les fichiers à une release existante. Il ne publie rien par défaut et conserve les contrôles antivirus du fabricant. L'import des sources et le premier test Windows restent à réaliser.

Le dépôt ne contient pas encore le launcher intégral. En particulier, `VI Studio.exe`, `LARP-Studio.ps1`, `VI Studio/core.ps1` et plusieurs dépendances du hub manquent. Il faut récupérer le dossier propre du launcher, sans fichiers personnels ni composants tiers non redistribuables. Ne pas reconstruire un EXE fictif à partir d'un patch.

- Préparer les sources et ressources autorisées, et vérifier toutes les dépendances de démarrage, notamment `VI Studio/v43-extensions-ui.ps1`.
- Suivre le [guide Inno Setup](ci/GUIDE-INNO-PUBLIC.md) et compléter le manifeste. Le fabricant déduit désormais la version du fichier installé et refuse les dépendances essentielles manquantes.
- Construire le ZIP public, analyser ses fichiers et tester installation, démarrage, mise à jour et désinstallation sur un Windows propre, sans installation préalable.
- Préparer les fichiers de publication directe :
   ```powershell
   .\distribution\Prepare-GitHubRelease.ps1 -PackageZip 'C:\chemin\VIStudio-public.zip' -OutputDirectory 'C:\chemin\VIStudio-release-assets'
   ```
- Utiliser le [workflow de distribution Windows](.github/workflows/full-installer.yml) selon le [guide mainteneur](distribution/RELEASES.md). Il exige le ZIP contrôlé, effectue une installation neuve, vérifie la version et lance l'autotest WPF avant publication optionnelle, sans écraser les assets existants. Le lancement graphique manuel et le contrôle de sécurité restent nécessaires. Signer l'installateur si un certificat éditeur est disponible ; sinon indiquer explicitement qu'il n'est pas signé.

[**Gérer les releases**](https://github.com/psbtrade/VIStudio/releases)

Ne jamais publier de jetons, secrets, sauvegardes, fichiers de préférences, logs personnels, moteurs ou binaires de jeu non autorisés. Le diagnostic et la préparation des assets ne remplacent ni un scan de sécurité réel, ni un test Windows réel.

## Développement

- `baseline/` : fichiers partiels du bootstrap V58.
- `ci/`, `release/` : scripts de génération et de mise à jour incrémentale, contrôles de chemins et de sommes SHA-256.
- `community/` : service communautaire et scripts Supabase.
- `riptide/` : sources de patch expérimental.
- `.github/workflows/` : compilation et vérification automatisées des mises à jour.
- `support/`, `distribution/` : outils de diagnostic et préparation des fichiers de publication.

Pour les mises à jour incrémentales, modifier les sources concernées et `release/payload/`, préparer les empreintes des fichiers antérieurs dans `release/targets.json` et utiliser les workflows appropriés. Tester les mécanismes de sauvegarde et de rollback avant publication.

VIStudio est un projet indépendant, sans affiliation avec Rockstar Games, Take-Two ou d'autres éditeurs. Les licences et mentions tierces applicables doivent accompagner toute redistribution.
