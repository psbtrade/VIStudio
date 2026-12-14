# Publier VIStudio sur GitHub

## Deux types de téléchargements, une seule release par version

- Nouvelle installation : `VIStudio-Setup.exe`, `SHA256.txt`, `SECURITY.txt`, `LIRE-MOI.txt`.
- Mise à jour intégrée : `VI-Studio-update.zip` et `release.json` (et récupération si disponible).
- Tag : `studio-vX.Y.Z-beta` pour une bêta, `studio-vX.Y.Z` pour une stable. Ne jamais modifier rétroactivement les fichiers distribués ; publier une nouvelle version en cas de correction.

## Première installation et versions suivantes

1. Préparer une copie complète et propre du launcher, comprenant ses sources, scripts, XAML et ressources redistribuables. Exclure jeu, moteurs tiers non autorisés, paramètres personnels, identifiants, caches, sauvegardes. Compléter le manifeste et conserver ces sources revues dans le dépôt lorsque disponibles.
2. Préparer la mise à jour compatible avec la version précédente et sa release, en brouillon si possible. Conserver le format de métadonnées attendu par le système de mise à jour existant.
3. Construire le ZIP via `ci/Build-ShareInstaller.ps1 -PublicDistribution` selon le [guide](../ci/GUIDE-INNO-PUBLIC.md). La version est lue depuis `VI Studio/v58/version.txt`. Ne pas utiliser un ancien fabricant extrait d'une release pour une autre version.
4. Vérifier licences et provenance, analyser le ZIP et l'EXE avec un antivirus actif, et tester le démarrage depuis le raccourci sur Windows 10/11, sans installation préalable ni jeu. Tester aussi le passage d'une ancienne version à la nouvelle et la conservation des données. Si une signature éditeur est disponible, préparer le paquet signé et recalculer les empreintes après signature. Ne pas ignorer les alertes.
5. Dans GitHub Releases, créer un **brouillon** de staging avec le tag `installer-input-X.Y.Z` (ne jamais le publier). Joindre le ZIP public sous le nom exact `VIStudio-Public-Package.zip`. Calculer son SHA-256 avec `Get-FileHash -Algorithm SHA256`.
6. Ouvrir [Actions](https://github.com/psbtrade/VIStudio/actions/workflows/full-installer.yml) → **Run workflow**, sur main. Saisir version, canal, empreinte. Laisser publish désactivé pour la première vérification.
7. Le workflow télécharge le ZIP de staging, vérifie ses empreintes, installe dans un dossier Windows vierge avec espaces, contrôle les dépendances et la version, exécute l'autotest WPF réel et désinstalle. Consulter les journaux et corriger tout échec. Le test automatisé ne remplace pas le test graphique manuel.
8. Une fois les contrôles réussis, relancer avec la même empreinte et publish activé. Le workflow joint les assets à la release de mise à jour correspondante sans écraser d'anciens fichiers. Si la release cible est en brouillon, publier manuellement après revue. Une bêta reste une préversion.
9. Vérifier le lien de téléchargement de l'EXE en navigation privée et l'empreinte du fichier téléchargé. Supprimer le brouillon de staging après validation. Pour une stable, choisir la release stable comme Latest dans GitHub. Les liens /releases/latest ne pointent pas vers les seules préversions.
10. Mettre à jour la page d'accueil avec le lien exact de l'EXE vérifié et le changelog. Partager le dépôt public.

## Sécurité et limites

L'exécution du paquet est isolée du job autorisé à joindre les fichiers aux releases. La publication ne se déclenche pas sur un push, et reste volontaire. Une empreinte confirme l'intégrité, pas l'absence de logiciel malveillant. Le rapport de scan doit provenir d'un scan réel ; le workflow ne certifie pas la sécurité du produit. En cas d'alerte, bloquer la publication. Le logiciel peut être non signé tant qu'aucun certificat n'est disponible.

Actuellement le code du launcher principal manque encore au dépôt, donc aucun EXE autonome n'est validé. Ce workflow est prêt à être essayé dès réception du paquet complet, mais n'a pas encore effectué d'installation réelle.
