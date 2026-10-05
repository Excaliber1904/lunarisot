# Area 02: Payments, coins, the store and VIP

**Why now:** live payments start Fri 30 Oct 2026. This is real money: a bug here means free coins, double charges,
chargebacks or a closed Stripe account.

## What is in this zip

The website's payments plugin (`website/plugins/lunaris-payments/`: Stripe and PayPal checkout, webhooks, the return
page, coin crediting, VIP and Founder packs, the admin page), the database setup (`setup/myaac-bootstrap.php`), the
website's CSRF and rate-limit classes, the in-game store in Lua (`data/libs/gamestore/`,
`data/modules/scripts/gamestore/`), VIP, Founder and Loyalty systems, the scripts that keep the store balance and
VIP in sync, the payments tests and a local mock of the providers, and our plans and audits (`VIP-LOYALTY-PLAN.md`,
`STORE-AUDIT.md`, `PAYPAL-WEBHOOKS.md`, `CRYPTO-PROVIDERS.md`).

Flow in short: a player picks an offer on the website, pays at Stripe or PayPal, and coins are credited to their
account in the database from the webhook and/or the return page. The game reads the coins for the in-game store;
VIP is account time (`accounts.vip_until`). Stripe runs with Managed Payments (Stripe is the merchant of record).

## Reading order

1. `website/plugins/lunaris-payments/lib/Payments.php`
2. `website/plugins/lunaris-payments/lib/providers/` (`Provider.php`, `Stripe.php`, `PayPal.php`)
3. `website/plugins/lunaris-payments/hooks/webhook.php`, `pages/coins.php`, `pages/coins/return.php`
4. `pages/vip.php`, `pages/founder.php`, `lib/offers.php`, `admin-pages/payments.php`
5. `setup/myaac-bootstrap.php` (the payment tables)
6. `deploy/server-overrides/data/libs/gamestore/` and `data/modules/scripts/gamestore/gamestore.lua`
7. `data/libs/systems/vip.lua`, `founder.lua`, `loyalty.lua`, the `tibiaot_store_*` and `tibiaot_vip_*` scripts
8. the tests and docs

## Part A: hunt for

- Webhook verification: Stripe signatures on the raw body with a time tolerance; PayPal verification done right.
- Double credit: the same event twice, the webhook and the return page both crediting, two webhooks at the same
  moment (transactions, locks, unique keys). Idempotency end to end.
- Paying less than you get: amounts and currency checked against what was actually paid, not what the form sent;
  offer IDs or prices tampered with; currency mismatch; rounding or floats in money math.
- Refunds, disputes and chargebacks: are coins taken back, and what if they are already spent (negative balance,
  items bought, VIP used)? Partial refunds.
- Wrong account: crediting the wrong account or character, an account deleted or renamed mid-payment.
- CSRF and authorization on the purchase pages and the admin page; personal data or secrets written to logs.
- The game side: coins changing while the player is online (cache vs database), transferable vs non-transferable
  coins, gifting, store items that can be sold to NPCs for gold, VIP time stacking or overflow, Founder pack
  limits, loyalty math and date math across time zones.

## Part B: improvements we would like your view on

- Fewer abandoned checkouts; clearer receipts and purchase history.
- A daily reconciliation report: does what Stripe and PayPal paid out match the coins credited?
- Alerts when webhooks fail; fraud signals (purchase velocity limits per account and IP).
- Missing tests for the money path (name the exact cases).

## Out of scope here

Website login and accounts (zip 03), the game login (zip 04).
