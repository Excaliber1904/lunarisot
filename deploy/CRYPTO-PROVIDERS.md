# Crypto payments for US and EU buyers (research, website chat 2, Part 8)

Researched 2026-10-03 (pages read that day; a few came from a fetch cache of 1-2 Oct 2026). **Not legal or financial
advice:** each provider's own terms decide, and the owner confirms with the provider before anything is built.

**Why:** NOWPayments (built in `website/plugins/lunaris-payments`, off at launch, D-W11) excludes residents and citizens
of the US, EU, UK and UAE in its terms of 31 Aug 2026. Most of our buyers are in the Americas and Europe.

## Short answer

**Recommended: Stripe's stablecoin payments** ("Stablecoins and Crypto" on the Stripe account we already use for cards),
**only if Stripe approves it for us.** If Stripe says no: **cards and PayPal are enough at launch**. Second choice:
PayPal's Pay with Crypto (ask PayPal first whether EU buyers can pay and whether "gaming" covers us).

Checked by hand on 2026-10-03 (not only by the research agent):
- Stripe's Prohibited and Restricted Businesses page, "Nonfiat currency and stored value", restricts "Sale of in-game
  currency or game items, unless the business is the operator of the virtual world": we are the operator. The same
  section says seller-maintained credits "may be subject to limits".
- Stripe's stablecoin page: customers "Global" (sanctioned countries excluded); USDC on Tempo, Ethereum, Solana,
  Polygon and Base (USDP and USDG US-only); payments settle in the Stripe balance in our currency; refunds and partial
  refunds yes, returned as stablecoins to the customer's wallet.
- Not confirmed on the page itself (its business-location row did not load): that it is open to US businesses only and
  not in New York; Stripe's support page (edited 2026-09-16) says it is "only available to a limited set of US
  merchants". Fee: 1.5% (stripe.com/pricing). **Ask Stripe.**

## The providers

| Provider | US buyers | EU buyers | Our in-game currency | Merchant checks | Fees | Money arrives as | API and webhooks | Refunds |
|---|---|---|---|---|---|---|---|---|
| **Stripe stablecoins** | yes | yes | allowed for the game's operator | our Stripe account + a review; US business, not NY (to confirm) | 1.5% | USD in the Stripe balance | Stripe's own (signed `Stripe-Signature`) | yes, partial too, as stablecoins |
| PayPal Pay with Crypto | yes | unclear: ask | "gaming" merchants need PayPal's due diligence | verified US business account, Expanded Checkout; not NY | 1.5% (from 1 Aug 2026) | USD in the PayPal balance | Orders v2 (`payment_source.crypto`) | yes, paid in PYUSD, we pay the network fee; no seller protection |
| Coinbase Business (Commerce closed 31 Mar 2026) | yes | likely, not stated | allowed for the operator | a registered US (or Singapore) business and a business bank account | not published (1% for moved Commerce merchants) | USDC (custodial), bank payout | JWT API, HMAC webhooks | yes, from our USDC balance |
| BitPay | yes | yes | no games clause; IP infringement prohibited | full business checks | 2% + 25¢ (more for "high-risk") | USD/EUR to a bank, or crypto | REST API, HMAC notifications + a GET to confirm | yes, same coin, the buyer pays the network fee |
| BTCPay Server (self-hosted) | yes | yes | no provider rules | none | 0% + network fees + hosting | bitcoin we hold ourselves | Greenfield API, HMAC webhooks | a link where the buyer claims it |

**Left out:** NOWPayments (excludes US, EU, UK, UAE), CoinGate (the US not supported), Binance Pay (US, UK and NL
merchants not supported), Cryptomus (a large Canadian AML fine in Oct 2025, under appeal; high freeze risk), Plisio (no
named company, no refunds), CoinPayments (3% + network fee, offshore companies), OpenNode (bitcoin only, "internet
gaming" listed under illegal gambling), Triple-A (enterprise sales only), Crypto.com Pay (mostly its app's users),
Request Finance (business invoicing).

**A risk for every provider:** all of them forbid selling what infringes someone else's rights, and a fan-made server
built on CipSoft's game could be flagged in any review. The card providers carry the same risk today (D14).

## If the owner says yes (Stripe)

1. Check that the owner's US state is not New York.
2. Stripe Dashboard > Payment methods: request "Stablecoins and Crypto". Describe the business as it is: our own game,
   Lunari only usable in the game, never resold or cashed out.
3. Ask Stripe support before we build: is a sole proprietor eligible, and is our in-game currency fine with this method?
4. Then we build it behind the same payments plugin: a Checkout Session with `payment_method_types` `crypto` (or the
   Dashboard switch if Checkout's dynamic payment methods are used), credit on `checkout.session.completed` with
   `payment_status` `paid` and on `checkout.session.async_payment_succeeded`, never on "processing"; expired sessions
   marked expired; refunds through the Refunds API take the Lunari back as for cards; no disputes for crypto. The
   wallet flow pays the exact amount, so there is no underpayment (avoid the private-preview "deposit mode"). Tests in
   `p5_payments_logic.php` (scratch database); never `p2_payments.ps1` from a website chat.

## Pages read (2026-10-03)

Stripe: docs.stripe.com/payments/stablecoin-payments, /payments/accept-stablecoin-payments,
/payments/deposit-mode-stablecoin-payments, /changelog/basil/2025-06-30/crypto-payment-method,
/payments/payment-methods/payment-method-support; support.stripe.com/questions/crypto-supportability-and-availability-by-region,
/questions/get-started-with-stablecoin-payments; stripe.com/pricing; stripe.com/legal/restricted-businesses.
PayPal: paypal.com/us/cshelp/article/what-is-pay-with-crypto-help1236; developer.paypal.com/crypto,
/api/orders-v2/crypto; paypal.com/us/legalhub/paypal/crypto-payment-method; paypal.com/us/business/paypal-business-fees;
newsroom.paypal-corp.com (2025-07-28 crypto payments release).
Coinbase: help.coinbase.com/transitioning-from-coinbase-commerce-to-coinbase-business,
/coinbase/other-topics/business/us-entity-non-us-beneficial-owner-eligibility; coinbase.com/legal/prohibited_use;
docs.cdp.coinbase.com/coinbase-business/checkout-apis/overview, /webhooks.
BitPay: bitpay.com/legal/terms-of-use, bitpay.com/pricing, developer.bitpay.com/docs/invoice-webhooks,
/docs/api-integrations-additional-information. BTCPay: docs.btcpayserver.org/API/Greenfield/v1/,
/Development/ecommerce-integration-guide/. CoinGate: coingate.com/supported-countries, /pricing,
/policy/merchant-terms-of-services. CoinPayments: coinpayments.net/legal, /help-fees. OpenNode:
opennode.com/terms-and-conditions. NOWPayments: nowpayments.io/doc/fd-tos.pdf. Binance: binance.com support FAQ
(merchant regions). Cryptomus: trmlabs.com/resources/intel-library/cryptomus. Plisio: plisio.net/docs/plisio-terms-of-use.pdf.
Triple-A: triple-a.io/restricted-prohibited-businesses.
