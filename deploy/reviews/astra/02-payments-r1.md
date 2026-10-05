# Review of 02-payments

## Summary

The largest risks are rewards surviving failed coin deductions, incomplete Founder delivery, overwritten VIP time, and incorrect refund/dispute transitions.  
Several failures can leave players without paid benefits or let refunded value remain usable.  
The best improvements are payment reconciliation, durable failure reporting, and tests covering interrupted delivery and reordered events.  
I read the complete ZIP. This was a static, read-only review: no files were changed and no project scripts or tests were executed.

## Part A

File paths and line numbers identify the versions inside the reviewed ZIP; links point to the corresponding workspace locations.

### A-01 · Critical · Store benefits can survive a failed coin deduction

- File: [deploy/server-overrides/data/libs/gamestore/parsers.lua:299](C:/Users/svega/TibiaOT/deploy/server-overrides/data/libs/gamestore/parsers.lua:299) (`parseBuyStoreOffer`, also lines 374–375 and `parseTransferableCoins` at 100–101); [deploy/server-overrides/data/libs/gamestore/purchases.lua:383](C:/Users/svega/TibiaOT/deploy/server-overrides/data/libs/gamestore/purchases.lua:383) (`HandleHirelingNameChange`, also name change at 267 and hireling purchase at 341–346).
- Problem: The ordinary purchase path delivers the benefit before attempting the final debit; a failed debit only displays an error. Hireling renaming changes `hireling.name` before checking payment, while character renaming and hireling creation ignore the transaction result. Coin transfers similarly credit the recipient before an unchecked sender deduction.
- Trigger: Open the hireling rename selection with sufficient coins, spend enough coins on website VIP to leave less than the rename price, then select the hireling. The callback changes its name and subsequently reports a failed transaction. For ordinary purchases, a website debit or refund between the initial balance check and final debit produces the same delivery-without-payment ordering.
- Impact: Players can receive unpaid services or goods. Transfer failure can also leave the credited recipient’s balance uncompensated.
- Fix: Finish validation first, then require a successful atomic debit before applying the benefit. Check every transaction result, including configured offers. Refund a reserved debit if delivery fails, and roll back partially delivered items. Transfers need one transaction covering both accounts. Advance XP-purchase counters and write success history only after payment succeeds.
- Confidence: High. The delayed hireling callback provides a concrete trigger without requiring simultaneous game callbacks. The precise engine implementation needed for atomic deductions is missing from this ZIP.

### A-02 · Critical · Founder delivery is marked complete before its rewards are safely recorded

- File: [deploy/server-overrides/data/libs/systems/founder.lua:65](C:/Users/svega/TibiaOT/deploy/server-overrides/data/libs/systems/founder.lua:65) (`deliverAccountPart`); [website/plugins/lunaris-payments/lib/Payments.php:636](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:636) (`apply`, undelivered Founder refund branch).
- Problem: `delivered_at` is committed before separate operations grant coins, update `coins_credited`, insert accounting records, and grant VIP. These operations have no encompassing transaction, and their success is not checked. Consequently, “delivered” does not reliably mean the rewards were delivered or can be recovered.
- Trigger: Interrupt the game process after line 66 but before line 79: the next login sees an already delivered pack and skips its coins and VIP. Alternatively, interrupt after adding coins but before updating `coins_credited`; a subsequent refund sees zero credited coins and takes none back.
- Impact: Permanent loss of purchased Founder benefits, or refunded coins remaining on an account. A refund running between the delivery claim and subsequent reward writes can produce another inconsistent outcome.
- Fix: Lock the payment and Founder entitlement in a consistent order with the website, recheck revocation, and commit the account rewards, accounting records, credited amount, and delivery marker as one database transaction. Apply character cosmetics afterward through the existing repeatable login synchronization. If the Lua database interface cannot safely provide that transaction, use one narrowly scoped engine helper.
- Confidence: High.

### A-03 · Critical · An in-game VIP purchase can erase VIP time bought on the website

- File: [deploy/server-overrides/data/libs/systems/vip.lua:74](C:/Users/svega/TibiaOT/deploy/server-overrides/data/libs/systems/vip.lua:74) (`setVipUntil` and `addVipDays` at 98–99); [website/plugins/lunaris-payments/lib/Payments.php:875](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:875) (`buyVip`).
- Problem: Lua calculates the new expiration from an account cache that may be 60 seconds old, then overwrites `accounts.vip_until` with that absolute value. The website correctly increments the current database value, but the next Lua write can overwrite that purchase.
- Trigger: While the game cache contains approximately 30 remaining VIP days, buy 90 days on the website, then buy 30 days in-game before the cache refreshes. The website raises the database to approximately 120 days; Lua subsequently writes approximately 60 days instead of the expected 150.
- Impact: A player loses 90 purchased VIP days in this example. The reverse interaction with a Founder revocation can also restore time that the website just removed.
- Fix: Make additions an atomic database expression using the current stored expiration, equivalent to `GREATEST(vip_until, current_time) + added_seconds`. Check success and invalidate/reload the cache afterward. A forced cache refresh alone still leaves a read/write race.
- Confidence: High.

### A-04 · Critical · Reordered payment events can permanently lose refunds or disputes

- File: [website/plugins/lunaris-payments/lib/Payments.php:542](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:542) (`processEvent`, plus `apply` at 636–645, 686–687 and 705–707); [website/plugins/lunaris-payments/lib/providers/Stripe.php:169](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/providers/Stripe.php:169) (`parseWebhook`).
- Problem: An unmatched or currently inapplicable event is committed as processed, so its later retry is permanently treated as a duplicate. The code relies on financial events arriving in the expected sequence, although Stripe explicitly does not guarantee that sequence. [Stripe event-ordering documentation](https://docs.stripe.com/webhooks#event-ordering)
- Trigger: Deliver a Stripe dispute event before the successful-checkout event has stored its PaymentIntent ID. The dispute becomes `unknown_order`; the later checkout credits the coins, and replaying the dispute returns `duplicate`. Another trigger is delivering a won-dispute event before its creation event: the win is ignored, then the late creation removes coins and may lock the account permanently. A partial refund arriving before credit can instead mark a pending order fully `refunded` and block all later delivery.
- Impact: Refunded or disputed purchases can retain their value, while legitimate customers can lose coins or remain locked after a resolved dispute.
- Fix: Distinguish event receipt from successful application. Retain unmatched events for reconciliation and allow them to become applicable once their payment is identified. Resolve missing provider identifiers through the provider API, and reconcile current dispute/refund state before applying late transitions. Do not use timestamps alone to order events.
- Confidence: High.

### A-05 · Critical · Winning a dispute clears an earlier unpaid refund on the same payment

- File: [website/plugins/lunaris-payments/lib/Payments.php:712](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:712) (`apply`, `dispute_won` branch, especially lines 720–738).
- Problem: The decision to retain the account lock considers only the refund shortfall newly calculated during dispute resolution. It ignores an existing `refund_short` on that same payment, then excludes that payment when checking whether another payment holds the lock.
- Trigger: Buy the $29.99 package granting 790 coins and spend 690, leaving 100. Process a $15 partial refund: 396 coins are owed back, only 100 are recovered, and `refund_short` becomes 296. Open a dispute over the remaining payment and later resolve it in the seller’s favor; `refundNew` is zero, so the code clears the lock despite the outstanding 296-coin refund shortfall.
- Impact: A player can regain access to benefits funded by refunded money without settling the existing shortfall. The existing tests for refunds occurring *during* disputes do not cover this order.
- Fix: Base lock retention on the payment’s total outstanding, non-forgiven refund shortfall, including the existing value. Preserve the explicit admin-forgiveness behavior rather than treating every historical shortfall as automatically enforceable.
- Confidence: High.

### A-06 · Critical · Partial refunds before Founder delivery do not reduce the coins delivered

- File: [website/plugins/lunaris-payments/lib/Payments.php:636](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:636) (`apply`, Founder refund handling); [deploy/server-overrides/data/libs/systems/founder.lua:43](C:/Users/svega/TibiaOT/deploy/server-overrides/data/libs/systems/founder.lua:43) (`founderRows`, followed by delivery at 79).
- Problem: A partial refund on an undelivered pack records refunded money but leaves the original coin entitlement intact. The game never reads the payment’s refund amount and delivers the full coins, whereas a partial refund after delivery proportionally removes coins.
- Trigger: Purchase Full Moon for $99.99, process a $50 partial refund before its first eligible login, then claim the pack. It grants all 2,700 coins. Under the existing post-delivery calculation, that refund removes 1,351 coins, leaving 1,349.
- Impact: The amount retained depends on whether the character logged in before or after the refund. Refunded value can become spendable with no later event to recover it.
- Fix: Apply an explicit, consistent partial-refund policy at delivery. If the existing proportional coin-recovery rule is intended, calculate and record that recovery inside the atomic Founder transaction before making coins available. Preserve the original purchase quantities for accounting.
- Confidence: High on the inconsistent accounting and resulting balances. The intended treatment of partially refunded Founder cosmetics and VIP needs confirmation.

### A-07 · Critical · Pending and subsequently failed refunds are treated as completed

- File: [website/plugins/lunaris-payments/lib/providers/Stripe.php:236](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/providers/Stripe.php:236) (`refund`); [website/plugins/lunaris-payments/lib/providers/PayPal.php:310](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/providers/PayPal.php:310) (`refund`); [website/plugins/lunaris-payments/lib/Payments.php:1017](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:1017) (`adminRefund`).
- Problem: Both adapters return success for pending refunds, after which `adminRefund` immediately applies a completed refund locally. Refund failure/cancellation transitions are not handled, so the system cannot distinguish money returned to the buyer from money still owed. These are real provider states. [Stripe failed refunds](https://docs.stripe.com/refunds#handle-failed-refunds), [PayPal refund states](https://developer.paypal.com/api/payments/v2/definitions/refund/)
- Trigger: A refund request returns `pending`/`PENDING`, then later fails or is cancelled. Lunaris has already removed the coins and possibly revoked delivered Founder benefits; the later failure does not correct the payment state or create an actionable refund obligation.
- Impact: A customer can lose both access to purchased benefits and the expected monetary refund, while local records say the payment was refunded.
- Fix: Persist the refund resource ID and its lifecycle separately. Track pending refunds as pending, finalize completed refunds idempotently, and handle failures/cancellations through reconciliation and an explicit support state. Any provisional benefit restriction must have a defined recovery path.
- Confidence: High.

### A-08 · Critical · Refunding the remaining amount uses the wrong cumulative total

- File: [website/plugins/lunaris-payments/lib/providers/Stripe.php:239](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/providers/Stripe.php:239) (`refund`); [website/plugins/lunaris-payments/lib/providers/PayPal.php:313](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/providers/PayPal.php:313) (`refund`); [website/plugins/lunaris-payments/lib/Payments.php:1012](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:1012) (`adminRefund`).
- Problem: The adapters return the amount of the newly created refund, but `adminRefund` treats it as the lifetime refunded total using `max(previous, returned)`. PayPal’s documented response explicitly distinguishes the individual refund amount from `total_refunded_amount`. [PayPal refund response](https://developer.paypal.com/api/payments/v2/captures-refund)
- Trigger: Buy 250 coins for $9.99, refund $2 through the provider, then use the admin action to refund the remaining $7.99. The local total becomes `max(200, 799) = 799` cents instead of 999. Only 200 of the original 250 coins are accounted for as refunded, leaving 50 until a corrective webhook arrives.
- Impact: Fully refunded purchases retain spendable coins, and local payment status is wrong. A later webhook can attempt additional recovery after those coins have been spent, despite the admin having approved a full refund.
- Fix: Normalize adapters to the documented cumulative-total contract. For a successfully completed full-remaining refund, the cumulative target is the original payment amount; use an authoritative cumulative provider field when available. Track the refund resource ID so API responses and webhooks refer to the same operation.
- Confidence: High.

### A-09 · Medium · The admin panel cannot refund an undelivered Founder pack

- File: [website/plugins/lunaris-payments/lib/Payments.php:1001](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:1001) (`adminRefund`); [website/plugins/lunaris-payments/admin-pages/payments.php:133](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/admin-pages/payments.php:133) (refund controls).
- Problem: Both the interface and backend require `coins_credited > 0`. Every undelivered Founder purchase intentionally has zero credited coins, including all prelaunch purchases during the advertised refund window.
- Trigger: Buy a Founder pack before launch and try to refund it from the payment’s admin page. The controls are absent; submitting the action directly returns “This payment was never credited.”
- Impact: Support cannot use either the provider-refund action or the “already refunded by hand” action for these purchases. The owner must use the provider dashboard and depend on its webhook.
- Fix: Treat a paid, unrefunded Founder entitlement as refundable even when its coins have not been delivered. Share that eligibility check between the page and backend, while retaining dispute restrictions.
- Confidence: High.

### A-10 · Medium · The once-per-account Founder limit can be bypassed with open checkouts

- File: [website/plugins/lunaris-payments/lib/Payments.php:401](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:401) (`createOrder`), line 443 (`handleReturn`), and line 613 (`apply`); [deploy/server-overrides/data/libs/systems/founder.lua:28](C:/Users/svega/TibiaOT/deploy/server-overrides/data/libs/systems/founder.lua:28) (entitlement uniqueness).
- Problem: The limit checks selected local payment statuses and only one hour of pending orders. Cancelling locally does not invalidate the provider checkout, and successful payment processing checks uniqueness per payment rather than per account and pack.
- Trigger: Start checkout A for a Founder pack, visit its local return URL with `cancel=1`, then start checkout B for the same pack. Complete both retained provider checkouts. Both payments can create Founder rows and receive full delivery. Concurrent checkout creation also passes the unlocked preliminary count.
- Impact: An account can buy the same supposedly limited pack repeatedly. Ordinary navigation or retries can also produce unintended duplicate purchases.
- Fix: Serialize Founder purchase eligibility per account, preserve reservations while provider checkouts remain payable, and recheck account/pack entitlement during settlement. Handle an already-paid duplicate explicitly through support/refund handling rather than silently granting a second pack or accepting money without benefits.
- Confidence: High.

### A-11 · Medium · Balance synchronization can permanently skip a committed payment

- File: [deploy/server-overrides/data/scripts/globalevents/tibiaot_store_balance.lua:42](C:/Users/svega/TibiaOT/deploy/server-overrides/data/scripts/globalevents/tibiaot_store_balance.lua:42) (`storeBalance.onThink`); [website/plugins/lunaris-payments/lib/Payments.php:804](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php:804) (`record`).
- Problem: The poll advances its timestamp boundary regardless of whether older ledger rows are still uncommitted. It also advances before checking whether the query returned a result, so a failed read can discard an entire interval.
- Trigger: A payment inserts a ledger row with `created_at` just before a polling boundary but commits after that poll has read its snapshot. The poll does not see the row, advances `lastCheck`, and every later query excludes the row’s older timestamp.
- Impact: An already open store can retain an obsolete balance indefinitely until another balance refresh occurs. Players may be unable to spend newly purchased coins despite the database containing them.
- Fix: Add a periodic authoritative balance refresh for online accounts as a recovery path. For notifications, use an overlapping ledger window with deduplication and distinguish failed reads from empty results where the database interface permits. A simple increasing-ID cursor alone does not solve transactions committing out of order.
- Confidence: High.

## Part B

### B-01 · Impact High · Effort M · Add a daily payment reconciliation report

- What: Compare provider transactions, local payment state, Founder entitlements, and coin accounting in one report.
- Why it helps: Finds money received without delivery, refunded payments retaining value, unmatched events, and incomplete Founder deliveries before customers have to report them.
- How: Extend [Payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php) and [admin-pages/payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/admin-pages/payments.php) with an on-demand report and a scheduled CLI entry point using the existing provider HTTP code. Match gross customer payments and refunds by provider identifiers; show taxes, fees and payout totals separately. Flag discrepancies for review rather than automatically editing balances.
- Fits our rules? Yes. Existing PHP, database and scheduling facilities are sufficient.

### B-02 · Impact High · Effort M · Cover money-path interruptions and event permutations

- What: Extend the existing tests with the exact combined cases missing from this ZIP.
- Why it helps: Current tests cover many individual operations, but several findings occur only when individually valid operations overlap or arrive in a different order.
- How: Extend [p5_payments_logic.php](C:/Users/svega/TibiaOT/deploy/tests/p5_payments_logic.php), [p2_founder.lua](C:/Users/svega/TibiaOT/deploy/tests/p2_founder.lua), [p2_store.lua](C:/Users/svega/TibiaOT/deploy/tests/p2_store.lua), and [p2_store_balance.lua](C:/Users/svega/TibiaOT/deploy/tests/p2_store_balance.lua). Specifically cover: dispute before payment; resolution before dispute creation; an existing refund shortfall followed by dispute resolution; partial refund before Founder delivery; interruption between each Founder write; website VIP followed immediately by game VIP; failed debit after a configured purchase opens; pending then failed refund; and a ledger transaction committing after a poll boundary.
- Fits our rules? Yes. These use the existing test infrastructure. I did not execute them during this review.

### B-03 · Impact High · Effort S · Make processing failures visible and retryable

- What: Preserve failed processing attempts separately from successful-event deduplication and expose them in the admin panel.
- Why it helps: `processEvent` rolls back its event record on an exception, while the admin page searches that same table for `result = 'error'`. Consequently, a real transaction failure can be absent from “Webhook problems.”
- How: In [Payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php), record a bounded failure attempt after rollback, without marking the event successfully applied. Show it in [admin-pages/payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/admin-pages/payments.php), with attempt count, age and a controlled reconciliation action. Alert on persistent authenticated-event failures and unresolved `unknown_order` entries.
- Fits our rules? Yes. A small schema addition and existing logging/mail facilities suffice.

### B-04 · Impact Medium · Effort S · Reuse checkouts and measure actual purchase velocity

- What: Offer “Continue payment” for an existing usable checkout, and measure recent attempts independently of their current status.
- Why it helps: Reduces abandoned orders and unnecessary provider calls. The current pending-count limit can be reset by cancelling each order, so it does not bound creation velocity.
- How: Extend [Payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php) and [pages/coins.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/pages/coins.php). Count all checkout creations in the rolling window, keep a separate concurrent-pending limit, and reuse a verified unexpired checkout where appropriate. Use account limits primarily and IP signals cautiously because players may share addresses.
- Fits our rules? Yes. No new payment provider or dependency.

### B-05 · Impact Medium · Effort S · Make receipts recoverable from purchase history

- What: Provide an authenticated receipt view and retry failed receipt delivery.
- Why it helps: A mail failure currently leaves `mail_failed`; replaying the paid event does not send the receipt again because the credit is already deduplicated. Players need a reliable reference when contacting support.
- How: Extend [Payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php) and [pages/coins/return.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/pages/coins/return.php) with an owner-checked receipt view showing purchased quantity, refunded amount, delivery state and support reference. Retry only failed/pending receipts with a bounded attempt count, independently of coin crediting.
- Fits our rules? Yes. Reuses the current account checks and mail system.

### B-06 · Impact Medium · Effort S · Freeze Founder contents when checkout is created

- What: Store the exact Founder benefits and delivery date promised at checkout.
- Why it helps: The payment records the price and coin quantity, but `addFounder` and receipt generation consult the current catalog. A catalog correction between checkout and settlement can change what an already-paying customer receives or what their receipt describes.
- How: Add a compact entitlement snapshot during `createOrder` in [Payments.php](C:/Users/svega/TibiaOT/website/plugins/lunaris-payments/lib/Payments.php). Use it for Founder creation and receipts; retain a compatibility fallback for existing orders.
- Fits our rules? Yes. Small payment-specific schema change, with no client or protocol changes.

## Questions and files I need

1. **The engine implementations of coin reads, additions, deductions and combined deductions**, including `getTibiaCoins`, `addTibiaCoins`, `removeTibiaCoins`, transferable equivalents, and their Lua bindings. These are needed to determine whether website/game concurrency can additionally overwrite balances or permit double spending inside the engine.

2. **The database transaction interface exposed to Lua and its connection/thread ownership.** This determines whether the Founder transaction can safely be implemented in Lua or requires one small C++ helper.

3. **The stock hireling implementation, configured-offer helpers and store senders used by this build.** These would complete verification of delayed purchase callbacks, persistent hireling updates, and the success/error behavior on both 15.11 clients.

4. **The payment-lock enforcement paths for login and already-online characters, including temporary-ban expiry.** The supplied code uses the shared `account_bans` row and can decline to create a payment lock when another ban already exists; the missing paths determine whether financial restrictions remain effective afterward.

5. **Redacted real Stripe Managed Payments and PayPal sandbox payloads, plus the configured API/webhook versions and enabled event types.** Particularly useful are partial and cumulative refunds, pending/failed refunds, and dispute resolution. The mocks do not establish the exact production payload contract. No secrets are needed.

6. **The intended policy for partial Founder refunds and duplicate/late checkouts.** Should a partial refund reduce coins only, also reduce VIP, or retain the entire pack as an explicit courtesy? May a fully refunded pack be purchased again, and should a checkout completed after the sale cutoff still be honored?

7. **Results from the existing payment/store tests for this ZIP’s commit on both clients.** The scripts were included, but this read-only review did not establish that they passed against the packaged build or the real providers.
