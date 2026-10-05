## Summary

Nine remaining findings: payment-state transitions, one cached VIP write, and incomplete failure recovery.
The revised locking and D82 `vip_taken` arithmetic appear consistent with the stated rules.
The failures below include specific ordering or injected-failure conditions; none establishes a Critical exploit.
Reviewed the supplied snapshots with extra2 taking precedence. No files were changed, and no project code or tests were run.

## Part A

### A-25 · Low · A stale cancellation can reopen a fully refunded order

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:467–473,650–679,705–709,1250–1253`.
- **Problem:** Cancellation checks the status in PHP, then writes `cancelled` unconditionally. It can overwrite a refund committed after that check.
- **Trigger:** Start with a pending coin order whose payment event is delayed. Let its full-refund transaction lock the payment row. A concurrent cancellation reads the previously committed `pending` status and waits to update it. The refund commits `refunded`, with zero credited coins; cancellation then overwrites it with `cancelled`. Deliver the delayed payment event: it credits the full coin amount despite `refunded_cents == amount_cents`.
- **Impact:** A fully refunded purchase receives spendable coins. Redelivery of the already-consumed refund event does not remove them.
- **Fix:** Make cancellation conditional on the database row still being pending when updated. The earlier PHP check cannot enforce that condition across concurrent webhooks.
- **Confidence:** High. The refund-before-credit premise is already exercised at `deploy/tests/p5_payments_logic.php:895–900`; the concurrent cancellation is missing.

### A-26 · Low · Refunds disappear while a reviewed payment is disputed — correction A-13

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:692–717,770–773,830–835`.
- **Problem:** The new disputed-review state has zero credited coins, no Founder row, and status `chargeback`. The refund branch does not handle that combination: it consumes the event without recording the refunded amount.
- **Trigger:** Hold a duplicate Founder payment in review; apply its dispute; apply a partial or full provider refund; then apply a favorable resolution. The refund returns `ignored`. The win restores review with the old `refunded_cents`, potentially zero despite a full refund.
- **Impact:** Payment accounting and the remaining refundable amount become wrong. The panel again offers a refund on money already refunded.
- **Fix:** Record refund totals for disputed payments originating in review while preserving their dispute state. On resolution, a full refund must take precedence over restoring review.
- **Confidence:** High. Insert the refund between dispute and resolution in `deploy/tests/p5_payments_logic.php:1012–1028`.

### A-27 · Low · Unlock still misses refund debt deferred until the dispute win — correction A-15

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:719–748,805–823,1198–1211`.
- **Problem:** Clearing `refund_short` forgives only debt already stored there. A refund made during a dispute can have its shortfall calculated later, after the unlock.
- **Trigger:** Credit 250 Lunari for $9.99 and spend all 250. Dispute the payment: `dispute_coins=250`, `dispute_short=250`, and the account locks. Refund $5 while disputed: because `remaining=0`, `refund_coins` and `refund_short` stay zero. Admin unlocks. Winning the dispute now calculates a 126-coin refund shortfall and bans the account again.
- **Impact:** A refund already present when support forgave the account’s debt creates a new lock afterward.
- **Fix:** Preserve forgiveness of the already-recorded refunded share, including debt still represented by dispute accounting. Keep later refunds distinguishable from forgiven amounts, without altering the recovered-coin history used for restoration.
- **Confidence:** High. The new test covers refund → unlock → **new dispute**; this case is dispute → refund → unlock → win.

### A-28 · Low · A partial refund makes a held Founder payment unrefundable in the panel — correction A-21/A-09

- **File:** `website/plugins/lunaris-payments/lib/Payments.php:693–701,836–844,1185–1194`.
- **Problem:** A Founder payment held in review after a dispute win has an existing, revoked Founder row. A partial refund changes its status to `part_refunded`, removing the condition that makes it refundable through the panel.
- **Trigger:** Before delivery, dispute P1, buy replacement P2, then win P1’s dispute. P1 enters review because P2 exists. Partially refund P1. It now has zero credited coins, status `part_refunded`, and a revoked Founder row. Both the refund button and `adminRefund` refuse to refund its remaining amount.
- **Impact:** Support cannot finish the refund through the website, although money remains refundable. The entitlement remains withheld.
- **Fix:** Preserve review through partial refunds of held packs, or explicitly recognize this paid, undelivered entitlement as refundable while an unrefunded balance remains. Keep the chargeback and full-refund exclusions.
- **Confidence:** High.

### A-29 · Low · `/vip removedays` still chooses an absolute write from cached data — correction A-03/question 3

- **File:** `deploy/server-overrides/data/scripts/talkactions/god/manage_vip.lua:33,64–72`; `deploy/server-overrides/data/libs/systems/vip.lua:82–85`.
- **Problem:** The command uses the relative helper only when the requested removal fits within the cached day count. Otherwise it still writes zero.
- **Trigger:** The character’s cache says 30 days. The website adds 90, making the database total 120. Before cache refresh, a GM removes 60 days. Since 60 exceeds the cached 30, the command calls `setVipUntil(0)` and removes all 120 instead of leaving 60.
- **Impact:** An ordinary administrative adjustment erases newly purchased VIP.
- **Fix:** Always use the relative removal helper for `removedays`; derive the result message and perk changes from the refreshed result. The explicit `remove` command can retain its separate meaning.
- **Confidence:** High. `deploy/tests/p2_store_r2.lua:348–351` calls the helper directly and does not exercise this command branch.

### A-30 · Low · The inbox wrapper still hides actual insertion failure — correction A-18/B-08

- **File:** `deploy/server-overrides/data/libs/functions/player.lua:518–528,579–581`; `deploy/server-overrides/data/libs/gamestore/purchases.lua:37–45,59–61`.
- **Problem:** `addItemStoreInboxEx` ignores the result of `inbox:addItemEx` and returns the created item regardless. The purchase layer consequently treats a failed insertion as successful delivery.
- **Trigger:** Create a purchase item successfully, then make the underlying `Container.addItemEx` return a failure result. The helper returns the item anyway; the purchase retains payment and records success although the item never reached the inbox.
- **Impact:** A failed delivery can still charge the player, and the new rollback path never sees that failure.
- **Fix:** Check the binding’s actual success return code, dispose of an undelivered newly created item appropriately, and return failure to the purchase layer. Check the return code explicitly—Lua treats numeric zero as true.
- **Confidence:** High for the stated insertion failure. I have not established an ordinary player-triggered failure under `FLAG_NOLIMIT`. The current test at `deploy/tests/p2_store_r2.lua:274–284` substitutes failure above this wrapper, so it cannot detect the swallowed result.

### A-31 · Low · The compensation log includes coins already returned — correction A-18

- **File:** `deploy/server-overrides/data/libs/gamestore/player.lua:318–329`.
- **Problem:** `refundOffer` remembers only whether either currency failed. Its recovery instruction reports both original amounts rather than the amounts still missing.
- **Trigger:** Refund a receipt containing 40 regular and 10 transferable coins. Let the regular credit succeed and the transferable credit fail. The log reports the original 40/10 amounts with “add them by hand,” although only 10 transferable coins remain outstanding. Reversing which credit fails produces the corresponding error.
- **Impact:** Support’s prescribed recovery can credit a successful portion twice.
- **Fix:** Track each failed amount separately and log only the outstanding regular and transferable amounts.
- **Confidence:** High. Test both mixed-success orderings; `deploy/tests/p2_store_r2.lua:325–330` covers only a regular-only failure.

### A-32 · Low · Other compensation callers still discard failure — correction A-18

- **File:** `deploy/server-overrides/data/libs/gamestore/player.lua:265–278`; `deploy/server-overrides/data/libs/gamestore/purchases.lua:372–379`; `deploy/server-overrides/data/libs/gamestore/parsers.lua:315–320,394–395`.
- **Problem:** The new failure handling covers the parser’s ordinary delivery refund, but not compensation during a split debit or the hireling purchase’s own refund.
- **Trigger:** For a mixed-currency purchase, let the regular debit succeed, the transferable debit fail, and the attempted regular give-back fail. Line 276 ignores that last failure; the parser reports insufficient coins without recording the outstanding compensation. Separately, make hireling delivery and its `refundOffer` fail: the hireling caller ignores the false result and tells the customer to try again, bypassing the parser’s support warning because the parser has no receipt for this offer.
- **Impact:** Coins can remain missing without the appropriate recovery information or customer warning.
- **Fix:** Check compensation results at both call sites. Record the exact unrecovered amount during split-debit rollback, and propagate the support-required outcome from independently charged offers.
- **Confidence:** High for the specified failures.

### A-33 · Low · Other hireling lamp paths still commit failed deliveries — correction A-20

- **File:** `deploy/server-overrides/data/libs/systems/hireling.lua:93–110,462–491,495–531,538–540,572–581`; `deploy/server-overrides/data/libs/gamestore/purchases.lua:376–379`.
- **Problem:** The manual recall path is fixed, but creation and automatic house return still leave persistent hireling state inconsistent when lamp insertion fails.
- **Trigger:** Either:
  - Persist a new hireling successfully, then fail lamp insertion. The purchase returns its price, but leaves an inactive database row without a lamp. Restart loads and counts that refunded, inaccessible hireling against the ownership limit.
  - At startup, find a hireling in a house its owner no longer owns, then fail the forced-return lamp insertion. `checkHouseAccess` still marks it inactive and clears its position despite delivering no lamp.
- **Impact:** Failed creation leaves phantom ownership; failed automatic return strands an existing paid hireling. The creation orphan can also confuse `PersistHireling`’s search for an ID absent from the in-memory list.
- **Fix:** Complete these state transitions only after confirmed lamp delivery. For failed creation, identify the exact inserted row and either undo it or retain an explicit recoverable pending delivery. For failed automatic return, preserve retryable state and report the failure.
- **Confidence:** High for the stated insertion-failure paths; these are failure-recovery findings, not demonstrated repeatable exploits.

## Part B

### B-10 · Impact Medium · Effort S · Add regression chains that cross the individual fixes

- **What:** Extend the existing tests with a few complete lifecycle chains, including delivery and the next support action.
- **Why it helps:** The new tests verify individual fixes, but several remaining failures arise when one fix creates a state another branch does not handle.
- **How:** Besides the precise triggers above, cover an undelivered pack’s dispute → partial refund → win → game delivery → full refund; and a delivered pack with ten VIP days remaining → dispute → partial refund → win → full refund. Assert coins, refund counters, outstanding debt, ban ownership, Founder state, VIP seconds, and purchased days after every transition.
- **Fits our rules?** Yes. Small additions to the existing suites, without dependencies or a new test framework.

The static lifecycle review covered the seven normalized actions—`paid`, `refund`, `dispute`, `dispute_won`, `failed`, `expired`, and `partial`—with these state distinctions:

| State or sequence | Checks covered |
|---|---|
| `pending`, `cancelled`, `expired`, `failed` | Late success, early reversal/refund, full refund before credit, cancellation overlap |
| `review`, no entitlement | Late payment, dispute, refund during dispute, favorable resolution |
| `review`, revoked Founder row | Partial/final refunds and admin-refund eligibility |
| `paid` / `part_refunded`, credited coins | Incremental recovery, repeated events, dispute recovery, forgiveness |
| Undelivered Founder | Refund holdback, dispute/refund/win ordering, subsequent delivery |
| `chargeback` | Zero-credit versus credited cases, refunds, repeated dispute, win, unlock |
| `refunded` | Late payment and reversal handling, repeated refunds, terminal-state preservation |

This describes source review, not additional tests executed.

## Questions and files I need

1. **Which payment should support refund after A-21’s duplicate-pack win?** The note at `Payments.php:844` says “refund one of them.” Refunding the replacement leaves the original revoked in review, with no automatic restoration path in the supplied code. Is support required to refund the held original, or should either choice leave the account owning one pack?

No additional files are needed to substantiate the findings above.
