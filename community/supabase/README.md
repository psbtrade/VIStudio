# VIStudio Community Next / Supabase (59.0.13)
Dedicated project: https://xteacriwezjievvxikuy.supabase.co . Only the publishable key is used by the desktop client.
1. Open SQL Editor and run setup.sql as postgres. No user is granted access automatically.
2. Authentication > Sign In / Providers: enable email/password; disable public signup. Create confirmed users yourself under Authentication > Users, with unique passwords conveyed privately. Do not reuse the previous admin password.
3. On the owner PC open VIStudio Ctrl+Shift+A and copy the device fingerprint. Run enroll.sql after replacing the owner UUID and fingerprint; create other members with the commented insert. The fingerprint alone is not the device secret.
4. Sign in from the launcher with email/password. No invitation URL/server field. Normal accounts cannot moderate or grant themselves access. Admin calls require the owner's Auth session and actual DPAPI device secret.
5. The client polls every 8 seconds, no Realtime subscription yet. Messages are limited to 500; up to 40 latest voices at 16 kHz mono, 20 s, about 25.6 MB raw. Images bucket is private and intentionally inaccessible until image upload is implemented. No E2E encryption.
6. SQL is not executed by GitHub. Run security-smoke.sql in the SQL Editor for privilege assertions. CI runs setup and role tests in disposable PostgreSQL with mock Supabase auth/storage schemas; that does not verify the live project. Dashboard access is not available from this chat. No live setup or UI tests performed against this project.
