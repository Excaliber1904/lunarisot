Round 2 for zip 02-payments. Thank you: every one of your 11 findings was real, and your triggers were precise enough
to turn straight into tests. We fixed them all, plus one in the engine that you could not see (X-01 below). The
attached `LunarisOT-02-payments-extra1.zip` holds the fixed files and the files you asked for (list at the end). Its
`00-BRIEF.md` is the same brief as before; the answer format is unchanged.

## First: stay inside the zip, and change nothing on this computer

Your round-1 answer linked files in our working folder on this computer (`C:/Users/svega/TibiaOT/...`), so your tools
can reach it. Please:

- **read only the files inside the zips we attach** (this one and the first zip-02 one), even when your tools can
  reach more: some files on that disk are secrets;
- **never create, change, move or delete any file or folder on this computer, and never run anything there** (no
  program, script, test, shell or git command): other work is going on in that folder right now, and any change
  would collide with it;
- **answer in this chat only**, as text (no files written anywhere);
- if you need a file that is not in the zips, ask for it at the end; it comes in the next extra zip.

## What we need from you in this round

1. **Check our fixes for mistakes and new holes.** Read the fixed files and tell us where a fix is wrong, incomplete,
   or opens something new. In particular:
   - `Payments.php` `processEvent` and `apply` (A-04, B-03): a refund or dispute that can't apply yet is rolled back
     and answered 503 "retry later". Is there an event that now retries forever, or one we consume that we should
     retry? Does it fit PayPal's one-transmission-one-event rule (a rolled-back delivery does not use up its
     transmission id) and the problem rows (`recordProblem`)?
   - `founder.lua` `deliverAccountPart` (A-02, A-06): one multi-table UPDATE (`JOIN accounts`, `LEFT JOIN
     lunaris_payments`). Lock order and deadlocks against the website's refund transaction (`setFounderRevoked`), the
     held-back share against the website's own refund rule, and what a later refund or dispute does after such a
     delivery.
   - `parsers.lua`, `player.lua` (`payForOffer`, `refundOffer`, `recordOfferPaid`), `purchases.lua` (A-01): every
     offer type through pay-first and give-back; partial deliveries; the XP boost count; the offers that charge on
     their own (name change, hirelings); coin transfers.
   - `vip.lua` `addVipDays` (A-03): any other path that still writes `vip_until` from the cache.
   - `apply` `dispute_won` (A-05), `adminRefund` and `canAdminRefund` (A-07 to A-09), the duplicate-pack review
     (A-10), the checkout cap in `createOrder` (B-04).
   - The engine diff `h01-coins-one-step.diff` (X-01): its transaction and `SELECT ... FOR UPDATE` run on the game's
     only thread, so the whole game waits while the website holds the account row. Check that no website path keeps
     an account row locked across a provider call, an e-mail or anything slow, and look for deadlocks between the
     game's lock and the website's transactions (the website locks `lunaris_payments` before `accounts`).
2. **Look harder** wherever the game and the website write the same rows: `accounts.coins`, `coins_transferable`,
   `vip_until`, `vip_days_bought`, `lunaris_founders`, `lunaris_payments`, `account_bans`. And at the refund, dispute
   and lock life cycle end to end, now that some events wait.
3. **New findings** that you see with the extra files (the hireling code, the store senders).

## Ground rules (please keep to them)

- **Read and report only** (see "First" above). Do not send replacement files, whole rewritten functions, patches or
  diffs to apply, scripts, or commands for us to run, and do not return a modified zip or modified copies of our
  files. Describe each fix in words, with at most 30 lines of code as a hint, as the brief says. A Claude chat checks
  every finding against our real code and writes the fix; nothing you send is pasted in unread.
- **Only new findings or corrections.** Do not repeat A-01 to A-11, B-01 to B-06 or X-01, unless our fix of one is
  wrong or incomplete: then a correction that names the ID. Number new findings A-12, A-13 ... and B-07, B-08 ...
- **The same format as round 1** (`00-BRIEF.md`): Part A, Part B, then questions; every Part A item with a concrete
  trigger tied to specific lines in these files.
- **No secrets.** You need no keys, passwords, server addresses, `config.lua` or `.local` files, and we won't send
  them; ask for the code instead.
- If something you need is missing, list it at the end (at most 10 items, each with the reason).

## Our verdicts on round 1

Severity is ours, on the brief's scale (Critical needs free value at will, duplication, takeover or data loss).

- **A-01 · Confirmed (Medium).** The hireling rename was deterministic (name set before the charge, in a window the
  player answers whenever they like); the rest needs a millisecond race. Fixed: a normal offer is paid first
  (`payForOffer`), delivered second, and given back exactly (Lunari, then transferable) if the delivery fails
  (`refundOffer`); the history row and the XP boost count only after delivery (`recordOfferPaid`). The renames and
  the hireling purchase charge before they act; the coin transfer debits the sender first.
- **A-02 · Confirmed (Medium).** Fixed with one multi-table UPDATE in `deliverAccountPart`: the claim, the Lunari,
  `coins_credited`, the VIP time and the VIP days bought in one statement; history and ledger rows follow. A pack
  without a payment row (granted by hand) is delivered whole.
- **A-03 · Confirmed (High).** Fixed: `Player.addVipDays` is one relative update
  (`GREATEST(vip_until, now) + seconds`), then the cache is dropped.
- **A-04 · Partly (Medium).** Real, but the providers send a refund or dispute only after the payment succeeded, and
  the payment event arrives within seconds, so it needs our webhook to have failed first (an outage) and retries to
  come back out of order; "won before created" needs a weeks-long reorder. Fixed: a refund or dispute that matches no
  payment, or a payment not credited yet, is not used up: rolled back and answered 503 "retry later" (a full refund
  before the credit still closes the order); a "won" with no dispute seen yet waits too. Such answers and errors now
  get a row of their own (your B-03).
- **A-05 · Confirmed (Medium).** Your trace reproduced exactly (296 short). Fixed: the lock stays while the payment
  still misses refunded Lunari: the new shortfall plus its earlier `refund_short` while it still holds the lock (an
  admin's unlock sets `locked` = 0, which we treat as forgiveness).
- **A-06 · Confirmed (Medium).** The owner chose your first option: the refunded share is held back at delivery,
  recorded as already taken (`refund_coins`), the rule after a delivery; VIP, outfits and mounts as after a part
  refund. Inside the A-02 statement.
- **A-07 · Partly (Low).** The coins going at once is intended (the admin chose the refund); the gap is a later
  failure, which is rare for cards. Fixed now: the admin's message says the refund is pending and what to do if it
  fails. Handling Stripe's `refund.failed` is on our tracker (the event must be added to the endpoint at go-live).
- **A-08 · Confirmed (Low).** The provider's webhook corrected it within seconds, but a take-back in that gap could
  lock the account although the admin chose the refund. Fixed: after a successful "refund the rest" the total is the
  whole payment.
- **A-09 · Confirmed (Medium).** Fixed: `Payments::canAdminRefund`, one check for the button and the action (paid
  Founder packs, delivered or not, and payments in review).
- **A-10 · Confirmed (Low).** No free value (each copy is paid), but it broke "each pack once per account". Owner's
  choice: a second paid copy is held for review (support refunds it); payments of one account settle one after the
  other (the account row is locked first).
- **A-11 · Confirmed (Low).** Fixed: every look reads a 2-minute window and remembers the ledger ids it handled.
- **X-01 · our own find, Confirmed (High).** Your question 1 was right to ask: the engine's single-type
  `Account::addCoins` and `removeCoins` read the balance and wrote an absolute number (`setCoins(coins ± amount)`),
  so a website change committing in between was lost. Only the two-type removal was a locked transaction. Fixed with
  the engine diff `h01-coins-one-step.diff`: add is one relative UPDATE, remove a `SELECT ... FOR UPDATE` and relative
  UPDATE in one transaction.
- **B-01 · Later:** a chat builds the report before live payments (internal checks first, then the providers' lists).
- **B-02 · Done** with each fix (your cases, except "interruption between each Founder write", which the single
  statement removes).
- **B-03 · Done** (see A-04). **B-04 · Done** in part: at most 10 checkouts an hour per account whatever became of
  them (5 open at a time as before); no checkout reuse. **B-05 · Mostly there:** each order in "Your Payments" links
  to its order page, which is the receipt; a failed receipt e-mail is not retried (tracker). **B-06 · No:** the packs
  are fixed by a decision and settle within minutes; it pointed us to `deliver_after` being copied at purchase, so a
  moved launch date must move existing packs (tracker).

## Answers to your questions

1. Engine coin functions: X-01 above. The Lua bindings (`getTibiaCoins`, `addTibiaCoins`, `removeTibiaCoins`, the
   transferable ones) call `Account::getCoins/addCoins/removeCoins` directly; `removeTransferableAndTibiaCoins` calls
   the two-type removal. Nothing caches the balance in the engine.
2. Lua has `db.query`, `db.storeQuery`, `db.asyncQuery`, `db.asyncStoreQuery`, `db.escapeString` and no transaction
   call. The game uses one database connection guarded by a recursive mutex: a C++ transaction holds it until it
   commits, and the async queries run on the thread pool over that same connection, one at a time. A transaction
   opened from Lua by hand would share it with everything else, hence one statement for the Founder delivery.
3. In the extra zip: our `hireling.lua` and the stock store `helpers.lua` and `senders.lua`.
4. A payment lock is a permanent row in `account_bans` (one row per account, the account id is its key). The game
   server checks it whenever a character enters the game (Canary's `IOBan::isAccountBanned`, expiry 0 = never, an
   expired ban moves to the history) and refuses the login; the website refuses new purchases. Your hint is right: if
   the account already has another ban (say a temporary one), the lock is not written; the event log says "NOT
   locked", the payment's `locked` stays 0, and when the other ban ends nothing locks it. On our tracker as low (rare:
   a chargeback while already banned).
5. No real payloads yet (sandbox purchases only; live from 30 Oct). Stripe API version 2026-08-26.dahlia; the events
   are the seven listed at the top of `Stripe.php` and `PayPal.php`.
6. Policy (owner, this week): a part refund before delivery follows the rule after delivery; a duplicate pack is held
   and refunded; a fully refunded pack may be bought again; a checkout started before the launch and paid after it is
   honoured (its pack is delivered at the next login).
7. Test results: below. The store and payment suites drive the game with a 15.11 protocol bot; the client side of the
   store is unchanged by these fixes.

## Test results

Every new test was run on the code before its fix too, and fails there. On the fixed code:

- website, on a scratch database: `p5_payments_logic` 103/103 (21 new; the plugin before fails 12 of them),
  `p5_payments_schema` 34/34;
- game, on our build with h01: `p2_coins_one_step` 4/4 (the exe before loses the website's +100 twice),
  `p2_store_pay_first` 12/12, `p2_vip_website_race` 9/9, `p2_founder_one_step` 10/10, `p2_store_balance_window` 4/4;
- the area's suites: `p2_store` 39/39 (every offer bought), `p2_vip` 37/37, `p2_vip_perks` 20/20, `p2_loyalty_v2`
  33/33, `p2_vip_engine` 21/21, and `p2_payments.ps1` end to end on the providers' mock (purchases with the store open,
  Stripe and PayPal rounds, Founder delivery and refund, VIP ending, 107 website cases): all passed; 0 startup warnings.

## Files in the extra zip

The fixed files: `website/plugins/lunaris-payments/lib/Payments.php`, `lib/providers/Stripe.php`, `PayPal.php`,
`Provider.php`, `admin-pages/payments.php`; `deploy/server-overrides/data/libs/gamestore/player.lua`, `parsers.lua`,
`purchases.lua`; `data/libs/systems/vip.lua`, `founder.lua`; `data/scripts/globalevents/tibiaot_store_balance.lua`;
the engine diff `deploy/canary/fixes/h01-coins-one-step.diff`; the new tests (`deploy/tests/p5_payments_logic.php`,
`p2_coins_one_step.*`, `p2_store_pay_first.lua`, `p2_founder_one_step.lua`, `p2_vip_website_race.lua`,
`p2_store_balance_window.lua`). For your questions: `deploy/server-overrides/data/libs/systems/hireling.lua`,
`server/data/libs/gamestore/helpers.lua`, `senders.lua`. Engine sources other than our diff are not in git, so the
diff's context lines are the before and after of `account.cpp`.

Round 2: only new findings or corrections, same format, numbering on from A-11/B-06 (X-01 is ours, not yours to
continue). Look harder at: our fixes (the "retry later" rule in `processEvent`/`apply`, the single Founder statement,
the store's pay-first and give-back, the engine's locked coin step), and wherever the game and the website write the
same rows (coins, VIP time, Founder rows, locks).
