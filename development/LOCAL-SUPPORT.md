# Local supporter screen — activation

No Render service, API key, account secret, payment backend or dynamic invoice creation is required for the local edition. The application opens provider-hosted public checkout URLs, and users enter the amount at the provider if supported. Never distribute private keys. Rotate keys previously shared in chat.

1. In Whop create a one-time public checkout link for the verified business, confirm voluntary support is permitted. If custom amount is not supported, use explicitly labeled fixed price links or leave the provider disabled until a suitable link exists.
2. In NOWPayments create a public donation/contribution link for the verified recipient, confirm amounts, fees and legal terms.
3. Review both hosted pages, recipient identity, payment currency, refund/privacy information and permitted purpose.
4. Insert only the public verified HTTPS URLs in Get-VISupportLink in launcher/LARP-Studio.ps1. The default empty values disable both payment buttons. No keys are needed. Do not construct arbitrary checkout URLs from amounts.
5. Re-run local UI and update tests. No payment is considered confirmed by the launcher.

The former optional backend prototype is not required and is not deployed.
