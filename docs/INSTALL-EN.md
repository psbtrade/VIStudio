# VIStudio installation — English

[Français](INSTALL-FR.md) · [Home](../README.md) · [Español](INSTALL-ES.md) · [Releases](https://github.com/psbtrade/VIStudio/releases)

## 1. Download and install on Windows

1. Open [Releases](https://github.com/psbtrade/VIStudio/releases), select the latest official release and download **VIStudio-Portable.zip** under Assets.
2. Create a new folder named **VIStudio** on your Windows desktop.
3. In Downloads, right-click the ZIP, select **Extract All…**, choose the VIStudio folder on your desktop and click **Extract**.
4. On your desktop, open **VIStudio**, then the inner **VIStudio** folder. Double-click **LARP Studio** (Application, `LARP Studio.exe`). No CMD script is needed.
5. From version 59.0.18, select Français, English or Español at first launch. Use the **Language / Langue / Idioma** button to change your choice; it applies after restart.
6. Open the **Installation guide** and follow the steps.

Before launching, check the SHA-256 checksum in the Assets for the same release and scan the files. Keep the subfolders together. No separate installer required.

## 2. Prepare an authorized copy of the game

VIStudio does not supply the game. If an authorized distributor supplies a lawful torrent file, there are two options:

- **In VIStudio:** open Download Center, install the local aria2 engine with the built-in button if needed (64-bit Windows), choose the .torrent file and destination, then start the transfer.
- **With qBittorrent:** install [qBittorrent](https://www.qbittorrent.org/download), open the authorized .torrent file, choose the destination and start.

Check disk space and integrity following the distributor's instructions, scan the files and follow its installation instructions. Skip this step if your game is already installed. No unauthorized games or torrents are distributed.

## 3. Configure VIStudio
Open the in-app **Installation guide** (Guide d'installation). Choose a compatible engine (LarpCity suggested for NVIDIA, LARP AMD for Radeon), manually select your local game, check dependencies and apply a suitable profile. Compatibility with a given edition and engine must be verified; the app does not guarantee game execution.

## 4. Updates and support
Use the built-in updater and the channel matching your installed version. Keep separate backups of personal data. Close the game before updating. For startup errors, check that the entire archive was extracted and review Windows protection history, then use `DIAGNOSTIC.cmd` if present. Do not disable antivirus. Open an [issue](https://github.com/psbtrade/VIStudio/issues) with the version, Windows version and a log with private data removed.
