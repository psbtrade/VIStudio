# VI Studio pour Windows x64

[Télécharger VIStudio-Windows-x64.zip](https://github.com/psbtrade/VIStudio/releases/latest/download/VIStudio-Windows-x64.zip) · [Voir la dernière publication](https://github.com/psbtrade/VIStudio/releases/latest)

Extrais tout le ZIP dans un **nouveau dossier**, puis ouvre **VIStudio.exe**. Garde le dossier Runtime et WebView2Loader.dll à ses côtés. La version portable nécessite Microsoft Edge WebView2 et Windows x64. Elle est compilée sans signature Authenticode. Conserve les protections de Windows.

La version 60 ouvre la série Rust. Pour passer de WPF à Rust, installe d’abord le ZIP séparément et sélectionne tes moteurs existants. L’ancienne version est conservée dans la [branche d’archive](https://github.com/psbtrade/VIStudio/tree/archive/wpf-v59-20261216).

## Première ouverture

Choisis ton pseudo et, si tu le souhaites, une photo. Le profil reste sur ce compte Windows. Si le jeu est déjà installé, tu arrives à l’accueil. Sinon, le guide explique les cinq étapes et affiche une courte vidéo de vérification des fichiers. Le menu Guide reste accessible ensuite.

- **Mes moteurs** permet de choisir une installation existante ou d’en créer une sur le Bureau. Configure le dossier du jeu dans le lanceur. Le bouton **Jouer** apparaît quand VI Studio trouve le fichier attendu dans le dossier du jeu. Clique sur **À vérifier** ou **Jeu détecté** pour ouvrir le diagnostic du moteur. Il indique le chemin des sauvegardes, le nombre de parties détectées et la présence de Menyoo. Il ne valide ni le contenu complet du jeu ni sa compatibilité.
- **Vodka** ouvre son lanceur dans VI Studio. Pour **LarpCity**, utilise **Choisir le dossier du jeu**. VI Studio vérifie la présence de game_scarlett_master.exe et conserve la configuration précédente. Les scripts officiels assurent le lancement. L’assistant externe reste dans les options avancées.
- **Mods** réunit la gestion des raccourcis et de la progression, les profils de réglages et la bibliothèque par moteur. Ouvre une fiche et clique sur **Fichiers** pour télécharger un ZIP de la version stable sur GitHub. L’empreinte est contrôlée. Les modules simples sont ajoutés désactivés avec ton accord. Vérifie l’auteur et le contenu avant toute activation. Les archives restent accessibles dans **Mes fichiers**.
- **Réglages communautaires** affiche tes valeurs et les changements proposés. Décoche une option pour la garder. VI Studio valide la sélection avant une éventuelle relance de Vodka. Dans le lanceur LarpCity, ouvre **Fluidité et mémoire** pour choisir la limite de FPS et le budget de streaming.
- **Communauté** propose trois salons publics et des salons entre pairs avec micro, touche pour parler et volume individuel. Les salons privés et les transferts directs dépendent de la connectivité des participants.
- **Téléchargements** utilise un client qBittorrent indépendant fourni dans Runtime. La file indique le débit, les pairs et la destination. Elle permet de demander une vérification des fichiers. Le jeu n’est pas livré avec VI Studio. Ne télécharge et ne partage que les fichiers que tu as le droit de diffuser.
- **Mises à jour** se trouve dans Réglages et via le numéro de version en bas de fenêtre. La dernière version stable Rust est vérifiée par SHA-256 avant remplacement et redémarrage.

Consulte [DEMARRER.txt](release/DEMARRER.txt) pour les sauvegardes, le réseau et les prérequis.

## Données et administration

Le profil, les chemins locaux et la clé aléatoire du profil Windows sont conservés dans **%LOCALAPPDATA%\VIStudioNext**. Ne partage jamais ce dossier. Le service communautaire reçoit cette clé via HTTPS et utilise son empreinte pour les permissions et la modération. Il conserve les publications publiques avec leur pseudo et avatar. Un pseudo ne constitue pas une identité vérifiée. Le vocal se fait entre pairs. Les connexions réseau impliquent les services de signalisation et peuvent rendre ton adresse visible aux pairs.

Les statistiques sont facultatives et désactivées par défaut. Elles concernent la version, les ouvertures, les lancements demandés par moteur et les retraits via la commande de désinstallation. Décocher la case et enregistrer en ligne demande la suppression des statistiques du profil. La suppression manuelle d’un dossier et les parties lancées ailleurs ne sont pas comptabilisées.

L’accès d’administration est vérifié côté service et limité à un réseau autorisé, avec une session de deux heures liée à l’installation. La publication d’un nouveau moteur affiche une fiche et propose ses ZIP compatibles sur l’accueil. Une intégration native supplémentaire nécessite un adaptateur dans le logiciel.

## Compilation et publication

Avec Rust, Cargo et les outils de compilation Windows x64, lance les commandes suivantes.

```sh
cargo test --locked --release
cargo build --locked --release
```

Le workflow Windows assemble le ZIP portable et publie le tag **rust-vX.Y.Z** sur une modification de version dans Cargo.toml sur main. Garde Cargo.lock à jour. Le nom de l’archive doit rester **VIStudio-Windows-x64.zip**. Le contrôle de l’empreinte s’appuie sur la publication GitHub officielle de ce dépôt. Les versions de test et les paquets WPF sont ignorés.

Les tests d’interface sous Linux utilisent la compilation de développement, Playwright et CHROMIUM. Les tests réseau réels sont distincts des tests simulés. Le dossier community contient la fonction du service et son schéma. Les données d’administration sont configurées séparément du code. Les licences et sources des composants tiers sont indiquées dans le paquet.
