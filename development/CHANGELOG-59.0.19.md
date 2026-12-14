# 59.0.19 — Support and library refresh (draft)

- Local trilingual supporter dialog. No required Render instance or API credentials in the client. The two payment buttons stay disabled until merchant-verified public checkout links are configured; the provider controls the amount. No transaction has been performed.
- Library quick actions: add engine, add mod, engine settings, extensions.
- Redesigned Extension Lab: preselected engine/mod type, validated GitHub paste, release selection, isolated package setup, existing SHA-256 checks and launch confirmations. Unknown engines are not assigned invented native parameters.
- Engine settings navigator opens the existing native/integrated configuration for LarpCity, MiniXS, Vodka, LARP AMD and Bogdy where supported. Generic engines keep native options; documented MiniXS-compatible profiles use the existing declarative adapter. No universal clone of third-party GUIs.
- qBittorrent official download guide and local authorized torrent picker. No game torrent or proprietary game build is bundled or distributed.

Requires Windows smoke tests and upgrade/rollback verification. Manual visual and engine-specific checks remain necessary. See LOCAL-SUPPORT.md for activating hosted payments without a backend.
