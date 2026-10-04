# PayPal Webhooks: Checking Them Properly (a design; nothing changed)

Written 2026-10-04 by the overnight chat for Phase 5 chat 1 finding (6): "PayPal webhooks: the certificate's chain and
name are not checked (only that it comes from a PayPal host); in sandbox mode any port/path of that host over http;
... stronger: fetch the capture from PayPal before crediting a webhook-only payment." Code:
`website/plugins/lunaris-payments/lib/providers/PayPal.php` (`verify`, `certificate`, `events`), `lib/Payments.php`
(`handleWebhook`, `processEvent`).

**Not built tonight, on purpose:** the change touches the code that credits real money, and the end-to-end payments
test (`deploy/tests/p2_payments.ps1`) needs the bot accounts the Forge chat was using; the certificate checks below rest
on third-party write-ups that must first be checked against PayPal's real sandbox certificate (an assumption that is
wrong would refuse every genuine webhook). Recommended to build when the owner's PayPal sandbox account exists (Owner
to-do: "the payment providers' sandbox accounts").

## What We Check Today

| Check | Where | What it stops |
|---|---|---|
| The four signature headers present, `SHA256withRSA` only | `verify` | malformed or downgraded deliveries |
| The certificate URL is `https://api.paypal.com` or `api-m.paypal.com` (sandbox: the sandbox hosts) | `certificate` | a certificate from any other site |
| The download itself goes over TLS to that host (curl checks PayPal's server certificate) | `Http::request` | a man in the middle swapping the certificate |
| The certificate is valid today (validFrom / validTo) | `certificate` | an expired certificate |
| PayPal's signature over `transmission id|time|our webhook id|crc32(body)` | `verify` | a delivery meant for another merchant, any unsigned body |
| Each transmission id serves one event, kept with the event in the same transaction (S11) | `Payments::processEvent` | one leaked delivery carrying many bodies (CRC32 can be forged) |
| The transmission time within 4 days back and 15 minutes ahead | `verify` | very old deliveries |

PayPal's own page (developer.paypal.com/api/rest/webhooks/rest, read 2026-10-04) describes exactly this offline check
("transmissionId | timeStamp | webhookId | crc32", the certificate "downloaded and cached") and the online postback;
it names no certificate chain or name rule, and does not say whether a retry (up to 25 over 3 days) keeps its
transmission id.

## What Is Left Open

1. **A forged body under a genuine signature.** CRC32 is not a cryptographic hash: whoever holds one genuine delivery
   (its headers) can make another body with the same CRC32. S11 limits this to one event per transmission id and the
   4-day window, but that one event could be "capture completed" for an unpaid order if the genuine delivery was
   never processed by us (for example, it was stolen before it reached us).
2. **The certificate is trusted because of where it was downloaded**, not because of what it is: nothing checks that
   it is PayPal's webhook-signing certificate (its name) or that it chains to a public certificate authority.
3. **Sandbox mode** lets the certificate come over http from the local mock's host (needed for our tests).

## The Design (in order of value)

### 1. Ask PayPal before money moves (recommended)

For every event that changes coins, use PayPal's own answer instead of the webhook body:

| Event | Ask PayPal (with our OAuth token, as `capture` already does) | Use |
|---|---|---|
| `PAYMENT.CAPTURE.COMPLETED` (credits coins) | `GET /v2/payments/captures/{capture id}` | its `status` (must be COMPLETED), `amount`, `custom_id` (our order) |
| `CHECKOUT.ORDER.APPROVED` | already captured through the API today (`capture`) | (unchanged) |
| `PAYMENT.CAPTURE.REFUNDED`, `PAYMENT.CAPTURE.REVERSED` (take coins) | `GET /v2/payments/captures/{capture id}` | `status` (REFUNDED, PARTIALLY_REFUNDED, REVERSED) and `seller_payable_breakdown.total_refunded_amount` |
| `CUSTOMER.DISPUTE.CREATED` / `.RESOLVED` (lock, or give coins back) | `GET /v1/customer/disputes/{dispute id}` (the REST app needs the disputes permission: check in the sandbox) | `status`, `dispute_outcome.outcome_code` |

- A forged or replayed body then never moves coins: the worst it can do is make us ask PayPal about a real payment.
- PayPal unreachable: answer 500 (`ProviderException`), PayPal sends it again (25 times over 3 days); nothing is
  credited on a guess.
- The signature check stays (it keeps strangers from making us call PayPal's API at will), and S11's
  transmission-id rule stays.
- Alternative with the same strength for the signature part only: PayPal's postback
  `POST /v1/notifications/verify-webhook-signature` (the official online check; it needs the body exactly as received).
  It still trusts the body's contents once the signature is genuine, so the resource lookup above is the stronger fix.

### 2. Check the certificate itself (after testing against the real sandbox certificate)

- **Its name:** third-party write-ups (Hookdeck's PayPal guide; "Validating PayPal Webhooks Offline (Almost)",
  bahjeez.com) say the subject's common name starts with `messageverificationcerts.` and ends with `paypal.com`
  (expected `messageverificationcerts.paypal.com`, sandbox `messageverificationcerts.sandbox.paypal.com`). Check the
  real sandbox certificate's subject first (`openssl_x509_parse($pem)['subject']['CN']`), then enforce it.
- **Its chain:** `openssl_x509_checkpurpose($pem, X509_PURPOSE_ANY, [<system CA bundle>], <the intermediates in the
  downloaded file>)` against `/etc/ssl/certs/ca-certificates.crt` on the VPS (PHP on this Windows PC has no CA bundle
  configured: the test needs its own). Check whether PayPal's file carries its intermediates; if not, ship them.
- Keep the 7-day cache, the host allow-list and the validity dates.

### 3. Sandbox's http exception

Allow the plain-http certificate only when `api_base.paypal` points at a loopback address (127.0.0.1, ::1, localhost),
the local mock, never another host, even in sandbox mode.

## Tests to Write With It

- `deploy/tests/payments-mock/router.php`: `GET /paypal/v2/payments/captures/{id}` (the stored capture),
  `GET /paypal/v1/customer/disputes/{id}`.
- `p5_payments_logic.php`: start the mock (like `p2_payments.ps1`) or point the PayPal calls at a small in-process
  stub; new cases: a validly signed `PAYMENT.CAPTURE.COMPLETED` whose body says COMPLETED for an order PayPal says is
  not captured: **not credited**; a body with a bigger amount than PayPal's: credited PayPal's amount or sent to
  review; PayPal unreachable: 500, nothing changed, the retry credits; a forged dispute win: no coins back.
- `p2_payments.ps1` end to end (needs @bot9/@bot10 free), then one payment through the real PayPal sandbox.
- With the sandbox account: record the real certificate's subject and chain; a retried delivery's transmission id
  (if PayPal keeps it, the 4-day window can shrink: finding (6)'s last part).

## Effort

About half a chat for 1 and 3 with the tests above (payments code is small and well tested), a short session with the
owner's sandbox account for 2 and the retry question.
