# Astra review 02-payments, round 1: verdicts

Zip made from commit 526f66df (2026-10-05 00:38). Checked against the code at HEAD 4e702ec2 (2026-10-05); since the
zip only `vip.lua`, `loyalty.lua`, `premium_time.lua`, `Loyalty.php` and `vip.php` changed, none of it in the lines
these findings name. Astra's answer: `02-payments-r1.md`. Checked by the verify chat of 2026-10-05.

## Summary

- **All 11 problems are real; two only in part (A-04, A-07).** Astra rated eight Critical; by the brief's scale none
  is: no free coins at will, no duplication, no account takeover. Our ratings: 2 High (A-03, X-01), 6 Medium, 3 Low.
- **One more, which Astra could not see (X-01, found by the first check):** the engine's own coin functions
  (`Account::addCoins`, `Account::removeCoins`, `server/src/account/account.cpp:92-145`) read the balance and then
  write an absolute number. A website change that lands in between (a purchase credited, a refund or chargeback taking
  coins back, VIP bought with Lunari) is overwritten: the buyer loses Lunari, or keeps Lunari the website took. The
  header of `Payments.php` (lines 22-24) knew of it and called it a same-millisecond case; it is wider: the game's
  read can fall inside the website's open transaction, and its write then waits for the commit and overwrites it.
- **Where they cluster:** coin and VIP writes that are not atomic (X-01, A-01, A-02, A-03) and refund/dispute events
  that arrive in an unusual order or state (A-04, A-05, A-06, A-08).
- **Part B:** B-02, B-03 and part of B-04 are quick wins done with the fixes; B-01 (reconciliation report) is worth a
  chat before live payments (tracker row); B-05 is mostly there already; B-06 no.
- **Owner's round (D79, every recommended option):** a part refund before a Founder delivery holds back its share
  (A-06); a second paid copy of a pack is held for review and refunded (A-10); at most 10 checkouts an hour (B-04); the
  reconciliation report by a chat of its own before 30 Oct (B-01).
- **Fixed and tested:** everything Confirmed and Partly above, in seven commits (column "Commit"). Every new test was
  run on the code before the fix too and fails there. Results: `p5_payments_logic` 103/103 (21 new; 12 fail on the old
  plugin), `p5_payments_schema` 34/34, `p2_coins_one_step` 4/4 (old exe: 2 fail, the +100 lost both times),
  `p2_store_pay_first` 12/12 (old: 5 fail), `p2_vip_website_race` 9/9 (old: 3 fail), `p2_founder_one_step` 10/10 (old:
  4 fail), `p2_store_balance_window` 4/4 (old: 1 fails), and the area's suites on the new build: `p2_store` 39/39,
  `p2_vip` 37/37, `p2_vip_perks` 20/20, `p2_loyalty_v2` 33/33, `p2_vip_engine` 21/21, `p2_payments.ps1` all passed
  (website cases 107/107), storage-check 0, 0 startup warnings; server 2 ran h01 too (`tombs_full` 161/161). The
  Founder statement was also checked on MariaDB in strict mode (8/8, a pack without a payment row included).
- **Left for later (tracker rows in `deploy/LAUNCH-PLAN.md`, Phase 2):** B-01 (its own chat), A-07's failure events,
  B-05 (receipt retries), B-06's side finding (a moved launch date), Astra's question 4 (a lock while another ban
  runs).

## Problems (Part A, plus X-01)

| ID | Title | Verdict | Our severity | Evidence | Action | Commit |
|---|---|---|---|---|---|---|
| X-01 | Engine coin writes overwrite website changes | **Confirmed** (our own find) | High | `account.cpp:102,108` (add: read, then `setCoins(coins + amount)`), `:127,138` (remove: the same); `account_repository_db.cpp:121-142` writes the absolute value. Only the two-type removal (`:144-230`) is a locked transaction. The website changes coins with relative SQL inside a transaction (`Payments.php:785, 794, 869`): the game's plain SELECT during that transaction reads the old value, its UPDATE waits for the commit and then writes old ± amount over it. Every store purchase, Founder delivery and our `removeAnyCoinsBalance` goes through these | Engine diff (D65: money safety, Lua can't do it): single-type add and remove become one locked transaction each, like the two-type removal already is | 06694d5d |
| A-01 | Store benefits survive a failed coin debit | **Confirmed** | Medium | `parsers.lua:278` checks the balance, `:299-354` delivers, `:374` only then debits and on failure shows "Purchase transaction error" with the goods kept. Deterministic case: the hireling rename sets the name (`purchases.lua:383`) before it charges (`:385`) in a window callback the player answers whenever they like (`hireling.lua:677-711`); the name is saved later (`SaveHirelings`, `:388`). So: buy "Hireling Name Change" (250 Lunari), spend the Lunari (e.g. VIP on the website), then pick the hireling: free rename. Character rename (`purchases.lua:267`) and hireling purchase (`:346`) ignore the debit's result (a millisecond race). Coin transfers credit before an unchecked debit (`parsers.lua:100-101`), but nothing outside the game thread writes transferable coins, so that one is theoretical. The XP boost counter goes up before the debit (`player.lua:286`) | Charge first, deliver second, give the coins back if delivery fails (normal offers); the rename, hireling purchase and transfer check the debit before acting | f81135bd |
| A-02 | Founder delivery marked before its rewards are written | **Confirmed** | Medium | `founder.lua:66` claims the pack, then `:79` coins, `:82` `coins_credited`, `:83` ledger, `:86-88` VIP, each its own statement. A crash in between loses the pack's Lunari and VIP for good (marked delivered); a crash after `:79` leaves `coins_credited` 0, so a later refund takes nothing back. A refund webhook landing in those milliseconds revokes after the claim and before the coins (the coins then stay). Needs a crash or a refund in a window of milliseconds at the first login after launch | One SQL statement claims the pack and writes the coins, `coins_credited` and VIP together (all or nothing; it waits for, or blocks, a refund in progress); history and ledger rows follow | 1303c179 |
| A-03 | In-game VIP overwrites VIP bought on the website | **Confirmed** | High | `vip.lua:117-118` adds days to the cached VIP time (cache up to 60 s, `:37`, `:56-71`; the minute sync does not refresh it, `tibiaot_vip_sync.lua:12`) and `:84` writes the absolute value. The website adds relatively (`Payments.php:875`). Buying VIP on the website and then in the in-game store within a minute erases the website's days (Astra's 30 + 90 + 30 example: 60 days left instead of 150). Also undoes a Founder refund's VIP removal (`Payments.php:847`) | `addVipDays` becomes one relative SQL update (`GREATEST(vip_until, now) + days`), then the cache is dropped | e7361eb0 |
| A-04 | Refund or dispute events that arrive early are lost | **Partly** | Medium | `Payments.php:543-544`: an event with no matching payment is stored as `unknown_order` and its retries are duplicates (`:531-537`); `:636-646` and `:686-688` store a refund or dispute on a not yet credited payment as done. Stripe and PayPal send a refund or dispute only after the payment succeeded, and the payment event comes within seconds, so this needs our webhook to have failed first (an outage, the "schema behind" pause) and the provider's retries to come back out of order. Then a dispute or a part refund is lost and the coins stay. Astra's "won before created" needs a weeks-long reorder: not realistic | Such an event is not used up: the website answers "retry later" (HTTP 503) until the payment is credited (a full refund before the credit still closes the order, as now). A dispute closed in our favour with no dispute yet also waits | 36c3c0d3 |
| A-05 | A won dispute lifts the lock an earlier refund still holds | **Confirmed** | Medium | Traced `Payments.php:712-738` with Astra's numbers: 790 Lunari, 690 spent, $15 refunded by the provider (396 owed, 100 taken, `refund_short` 296, locked); dispute (394 owed, 0 taken); dispute won: `refundNew` 0, `refundShort` 0, so `:728-731` releases the lock and the account plays on owing 296 Lunari. Rare order of events | The lock stays while this payment still misses refunded coins (its `refund_short` while it holds the lock, plus any new shortfall); an admin can still unlock | 36c3c0d3 |
| A-06 | A part refund before Founder delivery leaves the full Lunari | **Confirmed** | Medium | `Payments.php:636-641`: "part refunded before delivery, pack kept" records the money only; `founder.lua:79` then delivers all coins. After delivery the same refund takes back the refunded share (`Payments.php:647-653`): Full Moon, $50 of $99.99 refunded: 1,351 of 2,700 back. Part refunds don't come from the panel (it refunds whole payments); only from a provider's dashboard or Stripe itself | At delivery, the refunded share is held back and recorded as already taken (`refund_coins`), the same rule as after delivery; VIP, outfits and mounts stay as they do after delivery (only a full refund takes them) | 1303c179 |
| A-07 | Pending refunds counted as done | **Partly** | Low | `Stripe.php:236` and `PayPal.php:310` accept `pending`; `adminRefund` (`Payments.php:1008-1020`) takes the coins at once. That is what the admin's refund means; the gap is a refund that later fails (rare for cards; Stripe e-mails the account): nothing tells the admin, and the payment stays "Refunded". Nobody gains | The admin's message says plainly when a refund is still pending and what to do if it fails; handling Stripe's `refund.failed` event: tracker row | 36c3c0d3 (the message); the rest: tracker row |
| A-08 | "Refund the rest" stores the wrong total | **Confirmed** | Low | `Stripe.php:239`, `PayPal.php:313` return this refund's amount; `Payments.php:1012` treats it as the total (`max`). Only after an earlier part refund: $9.99, $2 refunded, the panel refunds the other $7.99: total 799 instead of 999, 50 Lunari stay until the provider's own refund event comes (seconds), and if they were spent in that gap that event locks the account although the admin chose the refund | After a successful "refund the rest" the total is the whole payment | 36c3c0d3 |
| A-09 | The panel can't refund an undelivered Founder pack | **Confirmed** | Medium | `Payments.php:1001-1003` and `admin-pages/payments.php:133` need `coins_credited > 0`, which an undelivered pack never has; the Founder page promises "Refundable Until the Launch" (`pages/founder.php:84, 134`), exactly while packs are undelivered | One shared check: a paid pack not yet refunded can be refunded (and a payment held for review) | 36c3c0d3 |
| A-10 | "Each pack once per account" can be broken | **Confirmed** | Low | `createOrder` (`Payments.php:401-406`) counts only paid/review and pending of the last hour; "cancel" on the return page (`:443-446`) frees the slot while the provider's checkout stays payable (Stripe: 24 h); settlement (`:603`, `:613-614`) checks per payment, not per account and pack. Each copy is paid for, so no free value; it breaks the page's promise (`pages/founder.php:126`) and lets a player pay twice by mistake | A second paid copy of a pack the account already has is held for review instead of delivered (support refunds it through the panel) | 36c3c0d3 |
| A-11 | The store balance poll can miss a ledger row | **Confirmed** | Low | `tibiaot_store_balance.lua:42-43` reads `[lastCheck, now)` and moves on; a row inserted just before `now` and committed just after is never seen; a failed read (or no rows: `db.storeQuery` returns false for both) also moves on. Effect: no "Lunari arrived" message and an open store keeps the old balance until reopened; the coins are in the database | Read a 2-minute window every time and remember the row ids already handled | 38ccd0dc |

## Improvements (Part B)

| ID | Title | Verdict | Why | Action | Commit |
|---|---|---|---|---|---|
| B-01 | Daily reconciliation report | **Later** (worth doing before live payments) | Real value (money taken but nothing delivered, a refund that kept its coins), but effort M and it reads the providers' APIs | Tracker row with a scope: internal checks first (paid with nothing credited, delivered packs with `coins_credited` 0, locks vs shortfalls), the providers' lists second | |
| B-02 | Tests for interruptions and orderings | **Quick win** | Each fix above comes with its cases in `p5_payments_logic.php` and the game suites | Done with each fix | |
| B-03 | Failed webhook processing visible | **Quick win** | Confirmed: `processEvent` rolls its event row back on an error (`Payments.php:554-559`), and Admin > Payments looks for `result = 'error'` in that table (`admin-pages/payments.php:191`): a real failure never shows | After a rollback (an error, or the new "retry later"), a row of its own records the attempt; the panel lists them | 36c3c0d3 |
| B-04 | Purchase velocity | **Quick win** (the limit); **No** (checkout reuse) | Confirmed: the cap counts only `pending` orders (`Payments.php:408-411`), and "cancel" resets it, so a script can open checkouts without end (each one a provider API call) | At most 10 checkouts an hour per account whatever their state (5 open stays); reusing an open checkout: not worth it | 36c3c0d3, debccb03 (the end-to-end test under the cap) |
| B-05 | Receipts recoverable | **Mostly there** | Every order in "Your Payments" (`pages/coins.php:118-132`) links to its order page, which is the receipt (`pages/coins/return.php:60-69`); only a failed receipt e-mail is not sent again | Tracker row (low): retry a failed receipt e-mail | |
| B-06 | Freeze Founder contents at checkout | **No** | The packs are fixed by D17 and settle within minutes of checkout. A related gap it led to: `deliver_after` is copied from the launch date when the pack is bought, so moving the launch would not move existing packs | Tracker row: if the launch date ever moves, move `lunaris_founders.deliver_after` with it (one SQL) | |

## Astra's questions (answers for the reply)

1. Engine coin functions: X-01 above (single-type add and remove read then write an absolute value; the two-type
   removal is a locked transaction). Fixed in the engine.
2. Lua has no transaction call (only `db.query`, `db.storeQuery`, `db.asyncQuery` on the game's one connection). The
   Founder fix uses one multi-table UPDATE statement, which is atomic on its own.
3. Hireling code: `data/libs/systems/hireling.lua` (ours) and the stock store helpers; can go into an extra zip.
4. Payment locks: a permanent row in `account_bans` (one row per account: an existing ban makes the lock fail, and the
   event log says "NOT locked"); tracker row.
5. Real payloads: not shared (sandbox only so far; live payments start 30 Oct). API version 2026-08-26.dahlia, the
   seven Stripe and seven PayPal event types listed at the top of `Stripe.php` and `PayPal.php`.
6. Policy: a part refund before delivery follows the rule after delivery (A-06); a duplicate paid pack is held and
   refunded (A-10); a refunded pack may be bought again; a checkout started before the launch and paid after it is
   honoured.
7. Test results: in this chat's commits.
