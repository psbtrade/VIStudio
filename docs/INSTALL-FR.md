# Installation de VIStudio — Français

[English](INSTALL-EN.md) · [Accueil](../README.md) · [Releases](https://github.com/psbtrade/VIStudio/releases)

## 1. Télécharger et installer sur Windows

1. Télécharger le fichier [VIStudio-Portable.zip](https://github.com/psbtrade/VIStudio/releases/download/studio-v59.0.17-beta/VIStudio-Portable.zip).
2. Sur le Bureau Windows, créer un nouveau dossier nommé **VIStudio**.
3. Dans Téléchargements, faire un clic droit sur le ZIP, choisir **Extraire tout…**, sélectionner le dossier VIStudio créé sur le Bureau, puis cliquer sur **Extraire**.
4. Ouvrir ce dossier sur le Bureau et double-cliquer sur **00-START-VIStudio.cmd**. Si les extensions sont masquées, le fichier s'appelle simplement **00-START-VIStudio**.
5. Dans le launcher, ouvrir **Guide d'installation** et suivre les étapes de configuration.

Avant le lancement, vérifier l'[empreinte SHA-256](https://github.com/psbtrade/VIStudio/releases/download/studio-v59.0.17-beta/VIStudio-Portable.sha256.txt) et analyser les fichiers avec l'antivirus. Conserver les sous-dossiers. Alternative : ouvrir `VIStudio/VI Studio.exe`. Aucun installateur séparé nécessaire.

## 2. Préparer une copie autorisée du jeu
VIStudio ne fournit pas le jeu. Obtenir une copie auprès de son éditeur ou d'un distributeur explicitement autorisé. Si ce distributeur fournit un fichier torrent légal :
1. Installer [qBittorrent](https://www.qbittorrent.org/download) depuis son site officiel.
2. Ouvrir le fichier .torrent autorisé avec qBittorrent, choisir le dossier de destination et vérifier l'espace disponible.
3. Attendre la fin du téléchargement, vérifier l'intégrité selon les instructions du distributeur, analyser les fichiers et suivre ses instructions d'installation.
4. Si le jeu est déjà installé, passer cette étape.

Aucun torrent de build non autorisée, lien magnet ou jeu propriétaire n'est distribué ici.

## 3. Configurer VIStudio
Dans le launcher, ouvrir **Guide d'installation**. Choisir un moteur compatible, sélectionner le jeu local, vérifier les dépendances, puis appliquer un profil adapté. La compatibilité avec une édition donnée et chaque moteur doit être vérifiée ; l'application ne garantit pas l'exécution du jeu.

## 4. Mises à jour et assistance
Utiliser le système de mise à jour intégré et le canal correspondant à la version installée. Garder une sauvegarde séparée des données personnelles. Fermer le jeu avant une mise à jour. Pour une erreur de lancement, vérifier l'extraction complète et l'historique de protection Windows, puis utiliser `DIAGNOSTIC.cmd` si présent. Ne pas désactiver l'antivirus. Ouvrir une [issue](https://github.com/psbtrade/VIStudio/issues) avec la version, Windows et un journal expurgé de toute donnée privée.
