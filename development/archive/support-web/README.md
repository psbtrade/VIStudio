# VIStudio Support — deployment

Independent web service, no game distribution and no recurring payment. It is intentionally disabled until the merchant configures new keys and confirms provider permission for voluntary support. Do not copy secrets into GitHub, client builds, chat, logs or URLs.

## Render
Create a Node web service from this repository, branch `v59.0.19-support` for staging (switch to main after review), Root Directory `support-web`, Build Command `node --check server.mjs && node --test server.test.mjs`, Start Command `node server.mjs`, health path `/health`. Node 22+. Use the actual HTTPS service origin, not a guessed URL. Render's RENDER_EXTERNAL_URL is automatically used if SUPPORT_ORIGIN is unset. A free-tier Blueprint is provided in render.yaml; confirm the selected branch, name, current plan limits and settings before creation. No persistent disk needed for this link-only flow.

Set private environment variables:

| Variable | Value |
|---|---|
| SUPPORT_ORIGIN | exact HTTPS origin, no trailing slash |
| SUPPORT_MERCHANT | verified business name |
| SUPPORT_LEGAL_URL | HTTPS merchant identity, contact, terms/refund and privacy notice |
| WHOP_ACCOUNT_ID | actual biz_ account ID from Whop |
| WHOP_API_KEY | newly rotated account API key scoped to checkout_configuration:create |
| NOWPAYMENTS_API_KEY | newly rotated key for invoice creation |
| SUPPORT_ENABLED | false until reviewed; true to activate |

Choose the recipient wallet in NOWPayments dashboard. Check merchant terms and verify both providers permit this voluntary-support activity. Configure real tax/receipt/refund treatment for the business. The page never labels payments charitable donations, never grants access, and does not display unverified payment success. Verify actual payment in the provider dashboard; no webhook or supporter entitlement is implemented. No card data touches this service. Amount range initially €1–€500, crypto minimums and provider fees may apply. 

Test locally with `node --test server.test.mjs`. Tests use simulated providers, no real payments. Validate real sandbox checkouts and provider restrictions before enabling. The project is not yet deployed; the launcher links to the support information on GitHub until a verified public origin is configured.

API documentation:
- https://docs.whop.com/api-reference/checkout-configurations/create-a-checkout-configuration
- https://nowpayments.io/blog/how-to-use-your-nowpayments-payment-api-to-the-full-extent
