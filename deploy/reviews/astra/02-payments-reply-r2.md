Round 3 for zip 02-payments. Thank you: you stayed inside the two text exports and changed nothing, exactly as asked.
Of your 13 problems, 11 were real as described and 2 in part (A-17, A-18); all are fixed, B-08 too, and we found one
more ourselves (X-02 below). The attached `LunarisOT-02-payments-extra2.zip` (the same files as one text file:
`LunarisOT-02-payments-extra2.txt`, if the zip does not open) holds the fixed files and the files you asked for (list
at the end). Its `00-BRIEF.md` is the same brief as before; the answer format is unchanged.

## First: stay inside the attachments, and change nothing on this computer

- **Read only the files in the attachments of this chat** (the first zip-02 export, extra1 and this extra2), even
  when your tools can reach more: some files on that disk are secrets. Where a file is in several, the newest
  attachment wins.
- **Never create, change, move or delete any file or folder on this computer, and never run anything there** (no
  program, script, test, shell or git command): other work is going on in that folder right now.
- **Answer in this chat only**, as text (no files written anywhere).
- If you need a file that is not attached, ask for it at the end; it comes in the next extra zip.

## What we need from you in this round

1. **Check the round-2 fixes for mistakes and new holes.** In particular:
   - `Payments.php` `apply` (A-12 to A-15, A-21): only a dispute that applied counts as seen (`result` not 'retry'
     or 'error'); a dispute on a payment held for review now makes it 'chargeback', and a won one puts it back in
     review; the undelivered-pack refund keeps 'chargeback' during a dispute; `refund_short` now means "still owed"
     (an admin's unlock, or the admin's own refund, sets it to 0; a provider's refund adds to it); a won dispute
     restores a pack only when the account has no other active copy, else the payment goes to review.
   - The locking (A-16, A-22, A-23): `adminUnlock` is one transaction that locks the account's payment rows first;
     the duplicate check `otherActivePack` is a `SELECT ... FOR UPDATE` on the `account` index of `lunaris_founders`
     (next-key locks on the account's rows and the gap after them); `createOrder` counts and inserts behind
     `SELECT coins FROM accounts ... FOR UPDATE`, and calls the provider after the commit. Look for lock-order
     cycles between these, the event path (the payment row, then the account), the game's Founder delivery (the
     Founder row, the account, the payment) and the game's coin removal (h01: the account row).
   - Owner decision D82 (`vip_taken` in `setFounderRevoked`, payments schema 6): what a chargeback, a refund and a won
     dispute do to `vip_until` and `vip_days_bought`, also when they come in other orders (a refund after a won
     dispute, a part refund, a pack delivered after its dispute was won).
   - The Store: `player.lua` (`canBuyOffer` with counts, `refundOffer`'s result), `purchases.lua`
     (`takeBackDelivered`, `processItemPurchase`, `processStackablePurchase`, `processPremiumPurchase`), `parsers.lua`
     (the search, the give-back message, the transfer), `vip.lua` (`addVipDays(days, bought)`, `removeVipDays`),
     `hireling.lua` `returnToLamp` (the `recalling` guard), `manage_vip.lua`.
2. **Look harder at the payment life cycle as a whole.** For every status (pending, review, paid, part_refunded,
   refunded, chargeback, cancelled, expired, failed) and every event (paid, refund, dispute, dispute_won, failed,
   expired, partial), in any order the providers can send them (retries included): is there a path that gives value
   twice, loses a paid entitlement for good, leaves a lock that no payment holds, or keeps an event waiting forever? A
   short table of the combinations you checked is welcome, so we know what was covered.
3. **New findings** in the extra files (our `data/libs/functions/player.lua`, which holds `Player:addItemStoreInbox`,
   and the GM `/vip` command).

## Ground rules (please keep to them)

- **Read and report only** (see "First" above). Do not send replacement files, rewritten functions, patches, diffs,
  scripts or commands, and do not return modified copies of our files. Describe each fix in words, with at most 30
  lines of code as a hint, as the brief says. A Claude chat checks every finding against our real code and writes
  the fix.
- **Only new findings or corrections.** Do not repeat A-01 to A-24, B-01 to B-09, X-01 or X-02, unless our fix of one
  is wrong or incomplete: then a correction that names the ID. Number new findings A-25, A-26 ... and B-10, B-11 ...
- **The same format as before** (`00-BRIEF.md`): Part A, Part B, then questions; every Part A item with a concrete
  trigger tied to specific lines in the attached files.
- **No secrets.** You need no keys, passwords, server addresses, `config.lua` or `.local` files, and we won't send
  them; ask for the code instead.
- If something you need is missing, list it at the end (at most 10 items, each with the reason).

## Our verdicts on round 2

Severity is ours, on the brief's scale (Critical needs free value at will, duplication, takeover or data loss).

- **A-12 · Confirmed (Low:** an outage and a reorder, as A-04**).** Fixed: only a dispute that applied counts as
  seen; the problem rows of one that waited no longer do. Your sequence is a test: the win now waits until the
  reversal has applied.
- **A-13 · Confirmed (Low).** Fixed: a dispute on a payment held for review (nothing credited) marks it 'chargeback'
  ("disputed while in review: " before its note); a late payment event then delivers nothing and the panel offers no
  refund; a won dispute puts it back in review. Test: your four events.
- **A-14 · Confirmed (Low).** Fixed: the undelivered-pack refund keeps 'chargeback' while a dispute is open, as the
  credited branch did, so the won dispute gives the pack back (part refunded: the game holds back the refunded share
  at delivery, D79).
- **A-15 · Confirmed (Low).** Fixed your way: `refund_short` is what the payment's refunds still owe. An admin's
  unlock clears it on every payment of the account, the admin's own refund on that payment; a provider's refund adds
  its shortfall; the ledger keeps what was spent. The won dispute counts it as it is. Test: your numbers (126 owed,
  50 taken, 76 short; unlock; dispute; won: unlocked).
- **A-16 · Confirmed (Low).** Fixed: `adminUnlock` is one transaction that first locks every payment row of the
  account (the order an event uses: the payment row, then the ban), then removes the ban and clears the flags. Test:
  a second process holds a payment row as a chargeback does, then bans and commits; the unlock waits for it and
  lifts that lock too.
- **A-17 · Partly (Low).** Real, but the refund must commit within the milliseconds between the Store's charge and a
  delivery that fails, and it locks the account. Fixed the predictable part: prey wildcards and reward tokens are
  refused before the payment when the offer's count would pass the limit. Not done: settling a give-back against open
  take-backs (the Store would have to read the website's payment rows for a millisecond window).
- **A-18 · Partly (Low:** the database must fail between two statements**).** All three fixed: `addVipDays` returns
  nil when its UPDATE fails and the Store cancels the purchase (price back); a Store VIP purchase adds the time and
  the loyalty days in one UPDATE (your "together"); `refundOffer` returns false when a give-back fails, logs it for
  support, and the player is told to contact support; a transfer whose credit fails gives the sender the coins back
  before any history row (or logs it if that fails too).
- **A-19 · Confirmed (Medium).** Fixed: an offer is refused when its whole count does not fit under 5 (for the
  bundles, each of blessings 2 to 8), on the display and at the purchase (which has checked `canBuyOffer` since our
  store audit).
  Twist of Fate is greyed out on our no-PvP world anyway.
- **A-20 · Confirmed (Medium).** Fixed your way: a `recalling` guard (a second recall in the same second does
  nothing); the hireling becomes inactive and its NPC goes only after the lamp is in the inbox; every failure leaves
  it active and standing. The capacity check is gone too: the lamp goes to the Store inbox, which weighs nothing for
  the player here (owner decision D19). Test: lamp refused, inbox full, then a recall that works.
- **A-21 · Confirmed (Low).** Fixed differently: a disputed pack keeps no reservation (a player whose bank reversed a
  payment can buy it again at once), but the won dispute restores the pack only when the account has no other active
  copy; otherwise that payment goes to review ("the account bought this pack again") and support refunds one.
- **A-22 · Confirmed (Low).** The isolation here is REPEATABLE READ (question 1). Fixed: the duplicate check is a
  locking read after the account lock. Test: a second process holds the account as the first payment's event and
  commits its pack; the second waits, sees it and goes to review (the code before delivered two).
- **A-23 · Confirmed (Low).** Fixed your way: the limits and the INSERT in one short transaction behind the account
  row lock; the provider call after the commit. Test: a second process holds the account and makes the 10th order;
  the 11th waits and is refused.
- **A-24 · Confirmed (Low,** stock code**).** Fixed: a plain, case-insensitive substring search.
- **X-02 · our own find while answering your question 2 (Low).** Canary's `Database::beginTransaction` sends `BEGIN`
  and only then takes the connection's recursive mutex. The thread pool's async queries share that connection, so
  one can run between the two, land inside the transaction and be rolled back with it. Older than h01, but h01 opens
  a transaction for every in-game coin removal. Engine fix on our tracker (take the mutex before `BEGIN`).
- **B-07 · Later (tracker).** Deadlocks are detected at once and both sides are safe today (the website answers 500
  and the provider sends it again; the game delivers at the next login). A-22's locking read adds one case: two
  Founder payments of different accounts in one gap of the index can deadlock on their gap locks.
- **B-08 · Done.** Your test, and a fix: what arrived is taken back. Stacks are now added without stacking onto ones
  already in the inbox (`FLAG_IGNOREAUTOSTACK`), so each piece added is exactly the item to remove (the stock code
  could merge a new stack into an old one, so even a take-back would have missed it).
- **B-09 · Later (tracker):** a forged body would still need a leaked signed delivery.

## Answers to your questions

1. MariaDB 11.4.13, REPEATABLE READ (the default; nothing sets it), `innodb_lock_wait_timeout` 50 s, deadlock
   detection on. EXPLAIN of the Founder delivery UPDATE on a scratch copy: `f`, `a`, `p`, all `const` by primary key,
   so it locks the Founder row, the account, then the payment. The website's refund of an undelivered pack locks the
   payment, then the Founder row: a deadlock between them is possible, detected at once, and safe either way.
2. Canary's database layer: one connection, one recursive mutex. `executeQuery` and `storeQuery` lock it per
   statement and retry only a lost connection (1 s sleeps), never a deadlock or a lock-wait timeout; so h01's removal
   fails cleanly (rolled back, the Store refuses the purchase). `beginTransaction` sends `BEGIN`, then locks (X-02);
   `commit` and `rollback` unlock. `executeWithinTransactionRollbackOnFailure` runs the function between them and
   rolls back on false or an exception. The game thread can wait up to `innodb_lock_wait_timeout` behind a website
   transaction; no website transaction on `accounts` makes a provider call or sends mail (as you checked). The engine
   sources are not in our git, so they are not attached.
3. `manage_vip.lua` is attached. `adddays` goes through `addVipDays` (now checked); `removedays` wrote the cached time
   minus the days and now calls `removeVipDays`, one relative update; `remove`, and removing more days than are left,
   set 0 (the GM's intent). No other `setVipUntil` caller is left in our files.
4. `Player:addItemStoreInbox` is Lua (`data/libs/functions/player.lua`, attached): it creates the item and adds it
   with `FLAG_NOLIMIT`; `addItemStoreInboxEx` ignores the add's result and returns the item. `Container:addItem` (C++)
   creates the item and calls `internalAddItem`, which stacks a stackable onto an equal stack with room unless
   `FLAG_IGNOREAUTOSTACK` is set; `BatchUpdate` only defers the client's container updates. Nothing below Lua takes
   items back.
5. `deploy/tests/p2_payments.php` is attached: an unmatched dispute is expected to answer 503 "retry later".
6. **The owner chose "exactly what was taken" (D82).** A chargeback or refund of a delivered pack takes its VIP days,
   or what is left of the account's VIP if less, and keeps the seconds taken (`lunaris_founders.vip_taken`); a won
   dispute gives back exactly that, so a pack whose VIP had run out gets nothing back. The VIP days bought (loyalty)
   still go and come back whole. Test: run out, 40 days left (30 taken, 30 back), 10 days left (10 and 10).

## Test results

- Website, on a scratch database: `p5_payments_logic` 125/125 (22 new checks: 15 of them, and the one check we
  changed for A-15, fail on round 1's code; the others set up), with the three locking cases against a second PHP
  process that holds the rows another request would (`p5_payments_holder.php`); `p5_payments_schema` 34/34.
- Game: `p2_store_r2` 27/27 (new: A-17 to A-20, A-24, B-08, question 3; written against your triggers, not run on the
  code before), and the area's suites again: `p2_store_pay_first` 12/12, `p2_vip_website_race` 9/9,
  `p2_founder_one_step` 10/10, `p2_loyalty_v2` 33/33, `p2_vip` 37/37, `p2_store` 39/39 (all 714 offers bought one by
  one), and `p2_payments.ps1` end to end on the providers' mock: all passed (website 107/107).

## Files in the extra zip

The fixed files: `website/plugins/lunaris-payments/lib/Payments.php`;
`deploy/server-overrides/data/libs/gamestore/player.lua`, `parsers.lua`, `purchases.lua`;
`deploy/server-overrides/data/libs/systems/vip.lua`, `hireling.lua`, `founder.lua` (the column only);
`deploy/server-overrides/data/scripts/talkactions/god/manage_vip.lua`. The tests: `deploy/tests/p5_payments_logic.php`,
`p5_payments_holder.php`, `p2_store_r2.lua`, `p2_payments.php`. For your questions:
`deploy/server-overrides/data/libs/functions/player.lua`.

Round 3: only new findings or corrections, same format, numbering on from A-24/B-09 (X-01 and X-02 are ours). Look
hardest at the payment life cycle as a whole (point 2 above) and at our new locking.
