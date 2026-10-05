## Summary

The remaining risks are prematurely consumed dispute events, incorrect lock ownership, and incomplete store failure handling.
I found no Critical issue, and no separate proven endless-retry defect for a matched payment.
The supplied website paths keep provider calls and receipt e-mail outside transactions holding account rows.
The Founder holdback arithmetic and XP boost count look consistent; actual Founder SQL lock order still needs confirmation.
This was a static review of the two supplied text exports, using extra1 wherever duplicated; no files were changed and no tests were run.

## Part A

### A-12 · Medium · Retry diagnostics can consume a dispute win — correction A-04/B-03

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:571–575,764–766,839–844` (`processEvent`, `apply`, `recordProblem`).
- **Problem:** The “has a dispute been seen?” query also matches diagnostic rows for disputes that were rolled back. A recorded retry can therefore make `dispute_won` return `ignored`, although the dispute has never applied.
- **Trigger:** A PayPal `PAYMENT.CAPTURE.REVERSED` carrying the order’s `custom_id` reaches a pending payment and returns `retry`. Its diagnostic row records that payment and `action='dispute'`. The payment completion then credits the order. Deliver the favorable dispute resolution before retrying the reversal: the diagnostic row makes the win get consumed as `ignored`. Retrying the reversal afterward removes coins and can lock the account. This extends the existing sequence in `deploy/tests/p5_payments_logic.php:909–917` by inserting the win before the reversal retry.
- **Impact:** A resolved dispute leaves the customer charged back or locked, with its corrective event already consumed.
- **Fix:** Base this decision on an applied dispute transition, not merely an event row’s action. Exclude diagnostic attempts and distinguish previously resolved disputes from disputes that have never applied.
- **Confidence:** High.

### A-13 · Medium · A disputed payment in review can later deliver — correction A-04/A-09/A-10

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:630–654,738–743,1074–1088,1114–1123`; `website/plugins/lunaris-payments/lib/providers/PayPal.php:169–186,210–219`.
- **Problem:** A dispute against a payment in review with no credited entitlement is consumed without recording the disputed state. The payment remains eligible for an admin refund and for later processing as a successful payment.
- **Trigger:** P1 owns a Founder pack. P2’s PayPal `CHECKOUT.ORDER.APPROVED` captures another purchase of that pack, which enters review. P2’s `CUSTOMER.DISPUTE.CREATED` is then consumed as `ignored`. Fully refund P1. Now deliver P2’s delayed original `PAYMENT.CAPTURE.COMPLETED`, which has a different event ID: P2 still has no Founder row, its review status passes the payment guards, and the duplicate check finds no active pack. P2 receives its Founder entitlement despite its dispute. A subsequent buyer-favorable resolution maps to `ignore`.
- **Impact:** A disputed purchase can become deliverable, and the admin action’s intended prohibition on refunding disputed payments is bypassed. Whether the provider accepts an additional refund is provider-dependent.
- **Fix:** Record the dispute state even when there is nothing to reclaim. Preserve the prior review state so a favorable resolution restores review rather than silently approving delivery.
- **Confidence:** High.

### A-14 · Medium · A partial refund strands an undelivered Founder pack after a dispute win

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:675–681,731–735,762–766,795–796`.
- **Problem:** The zero-credit Founder refund branch overwrites `chargeback` with `part_refunded`. The later win then concludes that there is no dispute to undo and skips restoring the pack.
- **Trigger:** Buy an undelivered Founder pack; apply its dispute, which revokes the pack and sets `chargeback`; apply a partial refund; then apply the favorable dispute resolution. `dispute_coins` is zero because delivery never occurred, and the payment is now `part_refunded`. The earlier dispute event makes the win return `ignored`.
- **Impact:** The customer permanently loses the remaining paid entitlement until support intervenes.
- **Fix:** Preserve the active dispute state in the undelivered Founder refund branch, as the credited-payment refund branch already does at line 722. On a win, restore the pack with its refunded share held back.
- **Confidence:** High.

### A-15 · Medium · A new dispute revives debt an admin forgave — correction A-05

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:748–758,779–788,1126–1129`.
- **Problem:** `locked` describes current lock ownership, but the win calculation also uses it to decide whether historical `refund_short` was forgiven. A later dispute sets that same flag again, reviving the old debt.
- **Trigger:** Credit 250 Lunari for $9.99 and spend 200. Refund $5.00: the target is 126, recovery is 50, and `refund_short=76`. Admin unlock forgives those 76 by setting `locked=0`. A later dispute cannot recover the remaining nominal 124 and sets `locked=1` again. Win that dispute: no new refund shortfall exists, but line 782 adds the old 76 because the flag is now one.
- **Impact:** An account stays banned for debt explicitly forgiven by an admin.
- **Fix:** Track outstanding debt or forgiveness separately from historical shortfall and current lock ownership. Preserve the audit history, but exclude forgiven amounts from subsequent refund/dispute calculations.
- **Confidence:** High.

### A-16 · Medium · Admin unlock can leave a permanent ban with no payment owning it

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:790–794,1026–1028,1126–1132`.
- **Problem:** Deleting the ban and clearing payment lock flags are separate autocommitted operations.
- **Trigger:** Admin unlock deletes the existing payment ban. Before its following UPDATE, another refund or dispute creates a new ban and commits `locked=1`. The admin UPDATE then clears that new flag too. Later, winning the new dispute sees `locked=0` and skips `releaseLock`.
- **Impact:** A permanent payment ban remains while every payment says it does not hold the lock. Automatic resolution cannot remove it.
- **Fix:** Serialize ban deletion and payment-flag changes as one transaction, with lock ordering consistent with event processing. Adding account-first locking only to this function would create another ordering conflict.
- **Confidence:** High.

### A-17 · Medium · Store give-back can restore coins already counted as unrecoverable — correction A-01

- **File:** `deploy/server-overrides/data/libs/gamestore/parsers.lua:304,380–381`; `deploy/server-overrides/data/libs/gamestore/player.lua:95–99,295–301`; `deploy/server-overrides/data/libs/gamestore/purchases.lua:309–312`; `website/plugins/lunaris-payments/lib/Payments.php:699–724`.
- **Problem:** A failed store purchase temporarily removes coins. A concurrent website refund can count them as spent, finish its take-back accounting, and lock the account. The store subsequently returns those coins without settling the recorded shortfall.
- **Trigger:** A $9.99/250-Lunari purchase has 50 coins remaining. The character owns 48 prey cards and buys the five-card, 50-coin bundle. The precheck accepts 48, and payment reduces the balance to zero. Before delivery rejects 48+5, process a $1.99 refund: its target is 50, so it records a 50-coin shortfall and locks the account. Delivery then fails and `refundOffer` restores 50 coins.
- **Impact:** The account has 50 spendable coins and a 50-coin payment shortfall simultaneously. An already-online character can spend them, while the payment lock remains. Replaying the refund does not reclaim them because `refund_coins` already includes that share.
- **Fix:** Move predictable capacity refusals before payment. Also coordinate compensation with outstanding payment take-backs: a returned debit must settle any debt caused by that debit before becoming spendable. Prevalidation alone does not cover unexpected delivery failures.
- **Confidence:** High; requires the stated interleaving.

### A-18 · Medium · Failed mutations still report delivery or give-back success — correction A-01

- **File:** `deploy/server-overrides/data/libs/systems/vip.lua:108–127`; `deploy/server-overrides/data/libs/gamestore/purchases.lua:81–87`; `deploy/server-overrides/data/libs/gamestore/player.lua:295–302`; `deploy/server-overrides/data/libs/gamestore/parsers.lua:102–110,380–392`.
- **Problem:** Several essential mutations ignore their failure result. Pay-first is insufficient when delivery or compensation then fails silently.
- **Trigger:** Any of these isolates the problem:
  1. After a VIP offer’s debit succeeds, make only the `vip_until` UPDATE fail. `addVipDays` returns normally; the purchase retains the charge and can separately increase `vip_days_bought`.
  2. Reject an offer’s delivery, then make `addTibiaCoins` or `addTransferableCoins` fail during `refundOffer`. The cancellation path completes without recovering the corresponding coins.
  3. Let a transferable-coin sender’s debit succeed, then fail the recipient UPDATE. Both histories and the success response still follow.
- **Impact:** Customers can lose coins without receiving the purchase, refund, or transfer; VIP time and purchased-day accounting can disagree.
- **Fix:** Check and propagate mutation results. Update purchased VIP time and purchased-day credit together. Confirm compensation before treating it as complete, and retain a recoverable operation record when compensation cannot finish. A failed recipient credit must enter checked sender recovery rather than the success path.
- **Confidence:** High for the stated database/write failures.

### A-19 · Medium · The five-set blessing bundle can charge 650 for one set

- **File:** `deploy/server-overrides/data/modules/scripts/gamestore/catalog/consumables_blessings.lua:16–27`; `deploy/server-overrides/data/libs/gamestore/player.lua:47–58`; `deploy/server-overrides/data/libs/gamestore/purchases.lua:61–65`.
- **Problem:** Eligibility checks only whether a blessing is already at five. Delivery silently clamps each blessing to its remaining capacity, while payment charges the entire bundle.
- **Trigger:** Give the character four copies of every regular blessing, then buy the five-set bundle for 650 coins. Eligibility passes. Delivery adds only one copy of each regular blessing—the regular-blessing delivery available from the 130-coin single-set offer.
- **Impact:** The customer pays 520 extra coins for regular blessings that never arrive.
- **Fix:** Require enough capacity for the complete advertised count before charging. Use the same count-aware condition for display and purchase validation.
- **Confidence:** High.

### A-20 · Medium · A failed hireling recall leaves the hireling unusable

- **File:** `deploy/server-overrides/data/libs/systems/hireling.lua:333–381,388–408,468`.
- **Problem:** `returnToLamp` clears `active` before its delayed capacity and owner checks. Failure paths neither restore the flag nor create a lamp.
- **Trigger:** With a spawned hireling and a full store inbox, request return to its lamp. The callback refuses delivery, but `active` is already zero. Free inbox space and retry: lines 334–335 return immediately. Logging out during the one-second delay produces the same state. The inactive flag is also saved.
- **Impact:** The paid hireling becomes stranded without a usable lamp or working recall, requiring repair.
- **Fix:** Keep a separate recall-in-progress guard. Validate the destination and successfully create the lamp before committing the inactive state and removing the NPC; clear the guard and restore normal operation on every failure.
- **Confidence:** High.

### A-21 · Low · Dispute, repurchase, and win bypass “one pack each” — correction A-10

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:406–410,645,731–735,795–796`.
- **Problem:** An unresolved dispute frees the pack reservation, but winning that dispute restores the original pack without checking for a replacement.
- **Trigger:** Before launch, dispute an undelivered Founder pack. Its status becomes `chargeback`, its Founder row is revoked, and no coin-shortfall lock is needed. Buy the same pack again: checkout excludes `chargeback`, and settlement excludes revoked Founder rows. Win the first dispute: it is unconditionally unrevoked. Both packs are now active.
- **Impact:** Two paid copies can be delivered despite the owner’s one-per-account rule. This does not require simultaneous requests.
- **Fix:** Keep the reservation during an unresolved dispute and recheck entitlement when restoring it. Release the reservation for the owner’s permitted final full-refund case.
- **Confidence:** High.

### A-22 · Low · Account locking does not refresh the duplicate-check snapshot — correction A-10

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:630,644–653,894–898`.
- **Problem:** Under **REPEATABLE READ**, the plain `founderRow` query establishes a snapshot before the account lock. Waiting for that lock does not refresh the later plain duplicate query.
- **Trigger:** Settle two different pending payments for the same account and pack concurrently. Both execute the plain read at line 630 before the first settlement commits. The second waits on the account row while the first inserts its Founder entitlement. After acquiring the account lock, the second transaction’s plain query at line 645 still sees its earlier snapshot and inserts another entitlement.
- **Impact:** The account serialization added for A-10 still permits duplicate paid packs under that isolation level.
- **Fix:** Make the duplicate decision a current locking read, or acquire the serialization lock before establishing the relevant snapshot. Check the resulting order against Founder delivery and refunds.
- **Confidence:** High for the interleaving under REPEATABLE READ; the effective deployment isolation level is not established by the exports.

### A-23 · Low · Concurrent requests exceed the new checkout cap — correction B-04

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:413–429`.
- **Problem:** Counting recent orders and inserting the next one are separate operations without account-level serialization.
- **Trigger:** Start with nine cancelled orders in the last hour and no pending orders. Two authenticated sessions for the same account concurrently reach the count before either inserts. Both see nine, both insert, and both call the provider, producing eleven orders. Additional concurrent requests widen the excess.
- **Impact:** The stated ten-per-hour cap and its protection against provider-call bursts are bypassable.
- **Fix:** Serialize the count and insertion in a short transaction using current reads. Commit before calling `createCheckout`; do not extend the account lock across the provider request.
- **Confidence:** High.

### A-24 · Low · Store search treats player input as an unchecked Lua pattern

- **File:** `deploy/server-overrides/data/libs/gamestore/parsers.lua:24–35,189–193`.
- **Problem:** The search string goes directly into `string.match`. Malformed patterns throw before the normal search response.
- **Trigger:** Submit an `OPEN_SEARCH` request containing `[` or a trailing `%`.
- **Impact:** An ordinary search produces a script error instead of results or a normal error response. I am not claiming a demonstrated server crash or denial of service.
- **Fix:** Use a case-insensitive literal substring search, or explicitly escape pattern characters if pattern matching remains necessary.
- **Confidence:** High.

## Part B

### B-07 · Impact Medium · Effort M · Handle database deadlocks without repeating provider operations

- **What:** Add bounded retries for the database-only event transaction and make payment-lock ordering consistent.
- **Why it helps:** A concrete website-only cycle remains: a win holds P1, returns coins while holding the account row, then `releaseLock` waits for locked P2 at `Payments.php:997`. Concurrently, a new refund holds P2 and waits for that account row in `takeBack`. Today the victim becomes an error and waits for provider redelivery. The game’s synchronous coin operation can also wait behind the account holder.
- **How:** Retry the already-verified database application only after rollback; do not repeat capture or refund API calls. Record deadlock retries and transaction duration. Review ordering when examining other payments’ lock flags. Separately obtain the actual plan for `founder.lua`’s multi-table UPDATE: table order in its text alone does not prove acquisition order.
- **Fits our rules?** Yes. Targeted transaction handling; no dependency or broad rewrite. X-01’s account-only transaction does not itself establish a payment/account lock cycle.

### B-08 · Impact Medium · Effort S · Test failure after the first item has already arrived

- **What:** Add the specific partial-delivery case missing from the supplied pay-first tests.
- **Why it helps:** `purchases.lua:21–27` and `113–122` can perform several insertions before reporting failure. The outer handler then returns the whole price. The supplied Lua shows no explicit removal of earlier insertions, but the omitted engine behavior prevents me from calling this proven duplication.
- **How:** For a multi-item offer, allow the first insertion and fail the second. Repeat at the second stack insertion. Verify that the outcome is either complete delivery with the charge retained, or complete rollback with the exact coin split restored. Check actual inventory and balance, not just the cancellation response.
- **Fits our rules?** Yes. Small, focused additions to the existing test approach.

### B-09 · Impact Low · Effort M · Bind acknowledged duplicate PayPal deliveries to their event

- **What:** Close the transmission-binding gap for successful duplicate responses while preserving retry behavior.
- **Why it helps:** In `Payments.php:540–550`, accept event E under transmission T1, then deliver E under fresh T2. The duplicate-key rollback returns `duplicate`, but never binds T2 to E. Thus the local one-transmission/one-event check has no record of this acknowledged transmission. An actual forged-body exploit would additionally require usable signed headers; no such acquisition path was established here.
- **How:** Track acknowledged transmission-to-event bindings independently of canonical event uniqueness. A duplicate acknowledged with 200 should bind its transmission to the existing event. A genuinely failed or deferred delivery must roll back that binding and remain reusable, as your rule requires.
- **Fits our rules?** Yes. Small persistence change and a precise extension of the existing replay tests.

## Questions and files I need

1. **Effective transaction isolation and the code that sets it**, plus the query plan for the Founder delivery UPDATE on your scratch schema. These determine A-22’s deployment applicability and whether Founder delivery actually takes locks in an order opposing refunds. No connection settings or credentials are needed.

2. **The C++ transaction/database wrapper implementations used by h01**—especially `executeWithinTransactionRollbackOnFailure`, query retry behavior, rollback, and commit handling. These are needed to finish checking deadlock/error behavior and how long the sole game thread can remain blocked.

3. **`data/scripts/talkactions/god/manage_vip.lua` and any VIP-removal helpers or other `setVipUntil` callers.** No supplied production caller still performs the old cached addition, but the omitted administrative paths prevent closing the absolute-write question completely.

4. **The implementation/bindings behind `Player:addItemStoreInbox`, container insertion, and `BatchUpdate`.** These would establish whether the partial-delivery case in B-08 can retain earlier items and whether any rollback already exists below Lua.

5. **The current `deploy/tests/p2_payments.php`, if newer than the attachment.** Its supplied lines 388–389 expect `unknown_order` for an unmatched dispute, whereas current `processEvent` returns `retry`. The supplied runner executes this test directly, so that assertion does not match the reported all-passing snapshot.

6. **Founder VIP restoration policy after a won dispute:** should it restore unused time, or award the full pack duration again? `Payments.php:925–931` can subtract an already-expired duration and later add a fresh full duration. I have left this as a policy question rather than assuming that behavior is wrong.
