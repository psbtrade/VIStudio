# Installation de VIStudio — Français

[English](INSTALL-EN.md) · [Accueil](../README.md) · [Español](INSTALL-ES.md) · [Releases](https://github.com/psbtrade/VIStudio/releases)

## 1. Télécharger et installer sur Windows

1. Ouvrir les [Releases](https://github.com/psbtrade/VIStudio/releases), sélectionner la bêta publiée la plus récente et télécharger **VIStudio-Portable.zip** dans Assets.
2. Sur le Bureau Windows, créer un nouveau dossier nommé **VIStudio**.
3. Dans Téléchargements, faire un clic droit sur le ZIP, choisir **Extraire tout…**, sélectionner le dossier VIStudio créé sur le Bureau, puis cliquer sur **Extraire**.
4. Sur le Bureau, ouvrir **VIStudio**, puis le sous-dossier **VIStudio**. Double-cliquer sur **LARP Studio** (type Application, `LARP Studio.exe`). Aucun script CMD à lancer.
5. À partir de la V59.0.18, choisir Français, English ou Español au premier démarrage. Le bouton **Langue / Language / Idioma** permet de modifier ce choix ; il sera appliqué après redémarrage.
6. Ouvrir le **Guide d'installation** et suivre les étapes.

Avant le lancement, vérifier l'empreinte SHA-256 publiée dans les Assets de la même version et analyser les fichiers avec l'antivirus. Conserver les sous-dossiers. Aucun installateur séparé nécessaire.

## 2. Préparer une copie autorisée du jeu

VIStudio ne fournit pas le jeu. Si un distributeur autorisé fournit un fichier torrent légal, deux méthodes sont possibles :

- **Dans VIStudio :** ouvrir le Download Center, installer le moteur aria2 local depuis le bouton intégré si nécessaire (Windows 64 bits), choisir le fichier .torrent et la destination, puis démarrer le transfert.
- **Avec qBittorrent :** installer [qBittorrent](https://www.qbittorrent.org/download), ouvrir le fichier .torrent autorisé, choisir la destination et démarrer.

Vérifier l'espace disponible et l'intégrité selon les instructions du distributeur, analyser les fichiers et suivre ses instructions d'installation. Si le jeu est déjà installé, passer cette étape. Aucun jeu ou torrent non autorisé n'est distribué.

## 3. Configurer VIStudio
Dans le launcher, ouvrir **Guide d'installation**. Choisir un moteur compatible (LarpCity conseillé pour NVIDIA, LARP AMD pour Radeon, à titre indicatif), sélectionner manuellement le jeu local, vérifier les dépendances, puis appliquer un profil adapté. La compatibilité avec une édition donnée et chaque moteur doit être vérifiée ; l'application ne garantit pas l'exécution du jeu.

## 4. Mises à jour et assistance
Utiliser le système de mise à jour intégré et le canal correspondant à la version installée. Garder une sauvegarde séparée des données personnelles. Fermer le jeu avant une mise à jour. Pour une erreur de lancement, vérifier l'extraction complète et l'historique de protection Windows, puis utiliser `DIAGNOSTIC.cmd` si présent. Ne pas désactiver l'antivirus. Ouvrir une [issue](https://github.com/psbtrade/VIStudio/issues) avec la version, Windows et un journal expurgé de toute donnée privée.
