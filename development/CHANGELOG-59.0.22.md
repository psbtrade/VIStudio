# 59.0.22 layout candidate

Compact fixed 112-DIP engine header; scrollable workspace receives remaining height. Smaller native hero and library hero; updates moved below engine cards, quick actions hidden in engine workspaces, community bubble moved out of content. Detached WPF layout regression test at 960 x 620 content dimensions. Existing download center, game guide, payment and chat unchanged. Manual visual test remains necessary.

- Compact engine header reduced to 88 DIP to preserve the existing 320 DIP minimum content regression test with top navigation.
- Advanced editor for existing local native INI files, with version-local paths, original encoding/line endings, atomic writes, unique backups and stale-write detection. Not complete launcher feature parity; CLI overrides can take precedence.
- Local native launcher shortcuts for MiniXS and Bogdy when installed in the active runtime.

- Installation guide step 2 now presents two explicit workflows: VIStudio-managed local aria2 transfer or standalone qBittorrent. aria2 must be installed locally; no client or torrent files are bundled. Added internal transfer output and limit, stop/restart with integrity checking. Native editor also detects existing controls.ini and additional version-local configuration paths; full launcher parity remains unverified.

- MiniXS advanced launch settings now directly control existing CLI options (resolution, DLSS, DLSS frame generation, FPS cap and streaming budget) per active version, with validation and test fixtures. Other native configuration keys remain accessible through the INI editor; upstream launcher parity is not complete.
