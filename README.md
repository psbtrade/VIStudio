<div align="center">

# VI STUDIO
### Le studio indépendant pour Windows · Rust

Un seul espace pour gérer tes moteurs, tes mods, tes sauvegardes, tes sessions multijoueurs et ta communauté.

[**↓ Télécharger VI Studio pour Windows x64**](https://github.com/psbtrade/VIStudio/releases/latest/download/VIStudio-Windows-x64.zip)  ·  [Dernière version](https://github.com/psbtrade/VIStudio/releases/latest)

</div>

## Ce que tu peux faire

| Fonctionnalité | Dans VI Studio |
| --- | --- |
| **Moteurs** | Vodka et LarpCity : nouvelle installation guidée ou sélection d'une installation existante. Ajout personnel de moteurs via les publications GitHub vérifiables. |
| **Lanceurs** | Lanceur Vodka intégré, assistant LarpCity et prise en charge des lanceurs graphiques compatibles avec Windows. Journal de lancement LarpCity. |
| **Mods et sauvegardes** | Menyoo DX12, VI-Emotes avec VISE, bibliothèque communautaire, configuration des touches par moteur, import et restauration de sauvegardes. |
| **Multijoueur** | Menyoo Online, navigateur de serveurs et sessions par code. Onglet RP séparé utilisant la liste publique et le lanceur officiel de VI:MP. |
| **Communauté** | Messages, profils, avatars, publications, salons vocaux entre pairs, volume individuel, commandes vocales accessibles pendant la navigation. |
| **Téléchargements** | qBittorrent portable intégré, fichiers .torrent et liens magnet autorisés, file disponible après redémarrage, contrôle d’intégrité et transferts directs. |
| **Personnalisation** | Thèmes Vice, sombre et clair, réglages graphiques et profils communautaires. |
| **Mises à jour** | Détection de la dernière release stable sur GitHub, vérification SHA-256 et redémarrage. |

## Démarrage rapide

1. Télécharge le **ZIP Windows x64**, extrais-le **entièrement** dans un nouveau dossier et ouvre **VIStudio.exe**. Garde **Runtime** et **WebView2Loader.dll** à côté de l'exécutable.
2. Choisis ton pseudo et éventuellement ton avatar. Sélectionne un moteur déjà installé ou suis le guide de nouvelle installation.
3. Configure le dossier de ton jeu dans le lanceur, puis joue. Le diagnostic de chaque moteur aide à vérifier les fichiers, la configuration et les sauvegardes.

Windows x64 et Microsoft Edge WebView2 Runtime sont nécessaires. Le logiciel n'est pas signé Authenticode. Conserve les protections de Windows. La branche historique WPF est disponible dans [l'archive](https://github.com/psbtrade/VIStudio/tree/archive/wpf-v59-20261216).

## Extensions et jeu en ligne

- **LarpCity** : la distribution standard fournit des scripts, pas nécessairement un launcher graphique. Le Studio conserve son assistant et permet de sélectionner un launcher .exe réel si ta distribution en possède un. Si le jeu ne démarre pas, consulte le journal.
- **[VI-Emotes](https://github.com/skicarver522/VI-Emotes)** : installation explicite du paquet v1.1.1 et, si nécessaire, de [VISE 0.6.2](https://github.com/letilav0/VISE). Le mod est publié pour Vodka 0.7.6+ et larp-more-better 0.6.1+. La compatibilité avec d'autres forks doit être testée. Les fichiers installés ne sont pas écrasés en cas de conflit.
- **[VI:MP](https://vimp.app/)** : l'onglet RP utilise sa liste publique et installe sa version stable 0.3.3. La fenêtre officielle permet aussi de configurer les versions, les serveurs et l'hébergement. Les versions bêta sont gérées dans ce lanceur. N'utilise pas plusieurs mods multijoueurs simultanément. Un hôte doit rester accessible par le réseau.
- **Moteurs personnalisés** : ZIP Windows de versions stables, SHA-256 GitHub et sélection explicite du lanceur. L'intégration native dépend du type de fenêtre. Aucune compatibilité automatique des mods ou réglages d'un moteur inconnu n'est garantie.

Aucun jeu, fichier de téléchargement de jeu ou abonnement à un serveur n'est fourni. Utilise uniquement des fichiers que tu as le droit d'utiliser et de partager. VI Studio est un projet indépendant, non affilié à Rockstar Games, aux auteurs des moteurs ou à VI:MP.

[Guide complet de démarrage](release/DEMARRER.txt) · [Signaler un problème](https://github.com/psbtrade/VIStudio/issues)

## Données, réseau et sécurité

Le profil et sa clé aléatoire restent dans **%LOCALAPPDATA%\VIStudioNext**. Les messages et publications publics sont conservés par le service communautaire, qui utilise l'empreinte de la clé pour la modération. Les connexions vocales et transferts entre pairs peuvent exposer les adresses réseau et nécessitent une connectivité compatible. Le micro ouvert peut rester actif pendant le jeu tant que VI Studio reste ouvert. Le push-to-talk V est limité à la fenêtre du Studio. Les statistiques d'utilisation sont facultatives et désactivées par défaut.

## Développement

Le code Rust et l'interface sont dans `src/`, le service communautaire dans `community/`, les tests dans `tests/` et le packaging dans `release/`.

```sh
cargo test --locked --release
cargo build --locked --release
```

Le workflow Windows compile, vérifie le ZIP et publie le tag **rust-vX.Y.Z** sur modification de version dans Cargo.toml. Le fichier public à télécharger est toujours **VIStudio-Windows-x64.zip**. Les sources et licences des composants redistribués sont fournies dans l'archive.
