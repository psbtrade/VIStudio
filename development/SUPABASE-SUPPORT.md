# Supabase support activation — 59.0.19

No Render required. Use the existing VIStudio Supabase project. Payment creation is disabled until explicitly enabled. No provider credentials are in Git.

1. Rotate previously exposed provider keys in their dashboards. Verify voluntary support is permitted; check merchant identity, legal/refund information, and payout destination.
2. Apply community/supabase/text-only-owner.sql after checking the compatibility of the deployed schema and testing on staging. Apply community/supabase/support-rate-limit.sql separately.
3. Deploy the directory supabase/functions/vistudio-support as the Edge Function vistudio-support. Keep the platform JWT check where compatible; the function also validates the user against Supabase Auth and checks active community membership via a service-role-only rate-limit RPC.
4. Set Edge Function secrets WHOP_API_KEY, WHOP_ACCOUNT_ID (biz_ ID), NOWPAYMENTS_API_KEY and VI_SUPPORT_ENABLED=false. Supabase supplies SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY automatically. Never send these server credentials to the launcher. Verify provider test checkout schemas and exact amounts, including tax treatment, before enabling production. No live payment or charge is initiated by deployment.
5. Set VI_SUPPORT_ENABLED=true only after merchant review and integration tests. If any response differs from the expected amount, currency, billing mode, account or allowed checkout host, the function fails closed. Provider minimums/fees may apply.
6. Verify authenticated and unauthenticated access, blocked-member behavior and rate limits. Test Windows UI and upgrade before publishing. The launcher requires a current community session for payment; open the chat first if necessary. The 1–500 EUR range is an initial operational cap; each attempt creates a hosted checkout only, never a charge. No callback claiming payment success or entitlement.

Tests: deno test supabase/functions/vistudio-support/core_test.ts. These tests use mock providers. Live deployment is not performed by committing code.
