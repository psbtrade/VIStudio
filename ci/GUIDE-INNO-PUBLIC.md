# Fabrication du ZIP public VIStudio

Le kit contient le fabricant Inno, le patch et un manifeste EXEMPLE incomplet. Ce n'est pas le launcher autonome. Le dépôt ne contient pas VI Studio.exe, LARP-Studio.ps1 ni VI Studio/core.ps1.

1. Mets à jour ton launcher local via son mécanisme de mise à jour, jusqu'à la version que tu veux publier. Ferme le logiciel. Utilise le fabricant actuel du dépôt, qui lit la version installée.
2. Prépare un dossier propre séparé, par exemple C:\VIStudio-Clean. Copie uniquement tes fichiers de launcher redistribuables (EXE, scripts, XAML, ressources autorisées). Garde tes moteurs, saves, jeu, logs, fichiers de préférences, clés et sessions à part. Ne téléverse rien de privé.
3. Copie Launcher-files.example.txt sous C:\VIStudio-Clean-files.txt. Complète avec TOUS les fichiers nécessaires à ton launcher. Un chemin relatif Windows par ligne, pas de jokers. Relis et vérifie leur provenance/licence. Le manifeste fourni n'est pas exhaustif. Ne copie pas automatiquement toute l'installation.
4. Installe Inno Setup 6 depuis https://jrsoftware.org/isinfo.php. Vérifie que Microsoft Defender est actif et à jour.
5. Double-clique sur Creer-Installateur-Public.cmd dans le kit. Indique C:\VIStudio-Clean, C:\VIStudio-Clean-files.txt et un chemin ZIP neuf, par exemple C:\Users\Public\VIStudio-59.0.17.zip.
6. Si le fabricant réussit, le ZIP contient VIStudio-Setup.exe, LIRE-MOI.txt, SHA256.txt et SECURITY.txt. Ce dernier atteste les commandes de scan local, pas une certification. Analyse également le ZIP final et teste l'installation/désinstallation sur un Windows propre, sans tes fichiers personnels.
7. Si tout est vérifié, suis le [workflow de publication](../distribution/RELEASES.md) pour joindre VIStudio-Setup.exe, SHA256.txt, SECURITY.txt et LIRE-MOI.txt à la release GitHub correspondant à la version testée. Les clients n'ont plus besoin de télécharger un ZIP ni de compiler le launcher. N'inclus aucun jeu/build/torrent non autorisé. Le client obtient sa copie autorisée séparément et suit le guide intégré. Les moteurs et dépendances ne sont pas inclus dans le ZIP; leur disponibilité et compatibilité restent à vérifier.

Commande équivalente (depuis le dossier du kit) :

```powershell
powershell.exe -NoProfile -File .\Build-ShareInstaller.ps1 -LauncherSource 'C:\VIStudio-Clean' -Manifest 'C:\VIStudio-Clean-files.txt' -OutputZip 'C:\Users\Public\VIStudio-59.0.17.zip' -PublicDistribution
```

Aucun contournement antivirus ou SmartScreen : si un avertissement apparaît, vérifie la provenance et les résultats de sécurité. Sans certificat, l'EXE reste non signé. Ne pas publier de résultat antivirus avant le scan réel.

In V59.0.17, sign in to the owner console (Ctrl+Shift+A) and select Créer mon kit installateur. This exports a local candidate manifest, staging folder, original executable icon, Inno project and public builder. Review A-VERIFIER.txt and test dependencies on clean Windows. The tool does not upload or compile. The owner button is temporary.
