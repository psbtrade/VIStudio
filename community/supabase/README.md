# VIStudio Community Next / Supabase (59.0.13)
Dedicated project: https://xteacriwezjievvxikuy.supabase.co . Only the publishable key is used by the desktop client.
1. Open SQL Editor and run setup.sql as postgres. No user is granted access automatically.
2. Authentication > Sign In / Providers: enable email/password; disable public signup. Create confirmed users yourself under Authentication > Users, with unique passwords conveyed privately. Do not reuse the previous admin password.
3. On the owner PC open VIStudio Ctrl+Shift+A and copy the device fingerprint. Run enroll.sql after replacing the owner UUID and fingerprint; create other members with the commented insert. The fingerprint alone is not the device secret.
4. Sign in from the launcher with email/password. No invitation URL/server field. Normal accounts cannot moderate or grant themselves access. Admin calls require the owner's Auth session and actual DPAPI device secret.
5. The client polls every 8 seconds, no Realtime subscription yet. Messages are limited to 500; up to 40 latest voices at 16 kHz mono, 20 s, about 25.6 MB raw. Images bucket is private and intentionally inaccessible until image upload is implemented. No E2E encryption.
6. SQL is not executed by GitHub. Run security-smoke.sql in the SQL Editor for privilege assertions. CI runs setup and role tests in disposable PostgreSQL with mock Supabase auth/storage schemas; that does not verify the live project. Dashboard access is not available from this chat. No live setup or UI tests performed against this project.

## Simplified guest mode
Run guest-access.sql after setup.sql, then owner.sql with the confirmed owner's UUID. Enable anonymous sign-ins in Supabase Auth. The owner logs in through Ctrl+Shift+A with their normal email/password; PC proof no longer required. Guests choose a nickname, anonymous Auth refresh token is stored locally with Windows DPAPI CurrentUser and reused across launcher restarts; it cannot be recovered on a different PC. 300 total members and 40 joins/day; configure Auth rate limits and monitor usage. Anonymous users can evade bans by making new accounts; no CAPTCHA integration yet. Admin preview uses a cloned UI with no launcher actions wired. Do not run old enroll.sql for the new mode.

## V59.0.15 attachments
Run attachments.sql in the existing SQL Editor. Private RPCs support PNG/JPEG/WebP/PDF/UTF-8 TXT, 1 MiB per file, 40 retained files (within the 500-message feed). No executables, archives or automatic opening; content header checks are NOT antivirus. Use Defender on downloaded files. No public game distribution.
