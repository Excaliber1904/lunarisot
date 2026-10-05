# Astra review 02-payments, round 2: verdicts

Astra's answer: `02-payments-r2.md` (a static review of the two zips as text, the extra one where both had a file; it
read nothing else and changed nothing). Checked against the code at HEAD on 2026-10-05 (after round 1's commits). Round
1's verdicts: `02-payments-verdicts.md`.

## Summary

- **13 problems: 11 confirmed, 2 in part (A-17, A-18). None Critical or High.** Most are corrections to our round-1
  fixes in rare orders of events (A-12 to A-16, A-21 to A-23); two are older store bugs that players can actually hit
  (A-19: the five-set blessing bundle charged 650 for one set; A-20: a hireling whose recall failed was stranded).
  Our ratings: 2 Medium (A-19, A-20), 11 Low.
- **Our own find while answering question 2 (X-02, Low):** Canary's `Database::beginTransaction` sends `BEGIN` and only
  then takes the connection's mutex, so another thread's query (the async pool shares the one connection) can land
  inside the transaction and be rolled back with it. Older than h01, but h01 opens a transaction for every in-game coin
  removal. Engine fix later (tracker): another chat is rebuilding the engine today.
- **Part B:** B-08 is a quick win (an offer half delivered is taken back); B-07 and B-09 later (tracker).
- **Questions:** answered below; the owner decided question 6: **D82** "exactly what was taken" (first labelled D80
  in commit 77104b10's message; D80 was already the Almanac chat's).
- **Fixed and tested:** the website in 77104b10 (with D82's column, payments schema 6), the game in f272336a.
  `p5_payments_logic` 125/125 (22 new checks: 15 of them, and the check changed for A-15, fail on round 1's code;
  the others are set-up),
  `p5_payments_schema` 34/34, `p2_store_r2` 27/27 (new; written against Astra's triggers, not run on the code
  before), and the area's suites again on the i-series engine: `p2_store_pay_first` 12/12, `p2_vip_website_race` 9/9,
  `p2_founder_one_step` 10/10, `p2_loyalty_v2` 33/33, `p2_vip` 37/37, `p2_store` 39/39, `p2_payments.ps1` all passed
  (website 107/107).

## Problems (Part A)

| ID | Title | Verdict | Our severity | Evidence | Action | Commit |
|---|---|---|---|---|---|---|
| A-12 | Retry rows let a won dispute be consumed | **Confirmed** | Low | `Payments.php:764`: "a dispute was seen" also matches the problem rows `recordProblem` writes for a dispute that waited (`action` 'dispute', the payment's id, `result` 'retry'). Needs a reorder after an outage, as A-04 | Count only disputes that applied (`result` not 'retry' or 'error') | 77104b10 |
| A-13 | A dispute on a payment in review is forgotten | **Confirmed** | Low | `:738-743`: a dispute on an uncredited payment in review returns 'ignored' and records nothing; a later payment event for it is not blocked (`:633` blocks only refunded/chargeback) and the panel can still refund it (`canAdminRefund`). Astra's sequence needs a second pack, its dispute, a refund of the first and a late payment event | The dispute marks it 'chargeback' (its note says it was in review); a won dispute puts it back in review (nothing was credited) | 77104b10 |
| A-14 | A part refund during a dispute loses an undelivered pack | **Confirmed** | Low | `:677-678` sets 'part_refunded' over 'chargeback' (the credited branch keeps it, `:722`), so the won dispute sees no dispute (`:762`) and never restores the pack | Keep 'chargeback' there too | 77104b10 |
| A-15 | A new dispute revives forgiven debt | **Confirmed** | Low | Our A-05 rule (`:782`) reads `locked` = 1 as "not forgiven", and a later dispute sets it again. Effect: the account stays locked until an admin unlocks it once more | `refund_short` becomes what is still owed: an admin's unlock or own refund clears it (the ledger keeps the history), and the won dispute counts it as is | 77104b10 |
| A-16 | Admin unlock races a new lock | **Confirmed** | Low | `adminUnlock` (`:1126-1132`): the ban's removal and the flags' update are separate statements; a refund or dispute committing in between keeps a ban no payment holds | One transaction that locks the account's payments first (the order events use) | 77104b10 |
| A-17 | A store give-back can return coins a refund counted as spent | **Partly** | Low | Real interleaving, but it needs a refund webhook to commit within the milliseconds between the Store's charge and a delivery that fails, and the account is then locked anyway. The predictable failures can be refused before payment | Prey wildcards and reward tokens refused before the charge when the count would pass the limit (with A-19's check); settling a give-back against open take-backs: No (the lock covers it) | f272336a |
| A-18 | Failed writes reported as success | **Partly** | Low | Only when the database fails between two statements: `addVipDays` ignored its UPDATE's result; `refundOffer` ignored `addTibiaCoins`'s; a transfer's receiver UPDATE was unchecked | Results checked: a VIP purchase whose VIP could not be added is given back, and its VIP time and loyalty days are one update (Astra's "together"); a failed give-back is logged for support and the player is told; a failed transfer credit gives the sender's coins back (and the transfer's unfreed result row is freed) | f272336a |
| A-19 | The five-set blessing bundle charges 650 for one set | **Confirmed** | Medium | `canBuyOffer` (`player.lua:47-58`) refuses only at 5 of a blessing; `processAllBlessingsPurchase` clamps each to 5; the 650-coin offer has `count` 5 (`consumables_blessings.lua`). A player with 4 of each pays 650 for one set (130) | The offer is refused when its whole count does not fit ("at most 5 of each"), single blessings the same (Twist of Fate is greyed out on our no-PvP world anyway) | f272336a |
| A-20 | A failed hireling recall strands the hireling | **Confirmed** | Medium | `hireling.lua:344` sets `active` = 0 before the delayed checks; a full Store inbox, low capacity or a logout in that second leaves it inactive and still standing, and the next recall returns at once (`:334`); after a save it has no lamp | Inactive only once the lamp is in the inbox; a failed recall leaves the hireling as it was; a second recall in the same second is ignored. Also: no capacity check (the lamp goes to the Store inbox, which weighs nothing: D19), and it closes a window where the Store's hireling rename or sex change ("must be inside the lamp") passed while it still stood there | f272336a |
| A-21 | Dispute, rebuy, win: two packs | **Confirmed** | Low | `:795-796` restores the pack on a won dispute without looking for a copy bought meanwhile | The won dispute restores it only when the account has no other copy; otherwise the payment goes to review (support refunds one). Not Astra's "keep the reservation": a player whose bank reversed a payment can buy the pack again at once | 77104b10 |
| A-22 | The duplicate check reads an old snapshot | **Confirmed** | Low | MariaDB 11.4 here runs REPEATABLE READ (its default, nothing sets it): the plain `founderRow` read (`:630`) fixes the snapshot before the account lock (`:644`), so the duplicate check (`:645`) can miss a pack committed meanwhile | A locking read (`FOR UPDATE`, on the `account` index: the account's rows and the gap after them) for the duplicate check | 77104b10 |
| A-23 | Concurrent checkouts pass the cap | **Confirmed** | Low | `createOrder` counts and inserts without serialization (`:413-429`) | Count and insert in a short transaction behind the account row lock; the provider call after the commit | 77104b10 |
| A-24 | Store search takes player text as a Lua pattern | **Confirmed** | Low | `parsers.lua:29`: `string.match(name, search)`; `[` or a trailing `%` raises a script error (stock code) | A plain substring search | f272336a |
| X-02 | `beginTransaction` takes the mutex after `BEGIN` | **Confirmed** (our find) | Low | `database.cpp:178-186`: `executeQuery("BEGIN")` locks, sends and unlocks; only then `databaseLock.lock()`. An async query waiting for the mutex can run inside the transaction and roll back with it | Tracker row (engine; lock before `BEGIN`), after the P0-E2 chat's engine work | tracker |

## Improvements (Part B)

| ID | Title | Verdict | Why | Action | Commit |
|---|---|---|---|---|---|
| B-07 | Retry deadlocks inside `processEvent` | **Later** | Deadlocks are detected (`innodb_deadlock_detect` on) and both sides are safe today: the website answers 500 and the provider sends it again, the game delivers at the next login. Retrying inside would only be faster. One more case for it since A-22: two Founder payments of different accounts whose ids share a gap of the `account` index can deadlock on the gap locks (both lock, both insert) | Tracker row | tracker |
| B-08 | A half-delivered offer | **Quick win** | `processItemPurchase` and `processStackablePurchase` gave back the price but kept what had arrived when a later item failed (rare: the slots are checked first and items are added without a limit) | What arrived is taken back; stacks are added without stacking onto ones already in the inbox (`FLAG_IGNOREAUTOSTACK`), so each piece is exactly the item to remove; tests fail the 2nd rope and the 2nd stack | f272336a |
| B-09 | Bind duplicate PayPal deliveries | **Later** | A forged body would still need a leaked signed delivery; low | Tracker row | tracker |

## Astra's questions (answers for the reply)

1. MariaDB 11.4.13, REPEATABLE READ (the default; nothing sets it), `innodb_lock_wait_timeout` 50 s, deadlock
   detection on. The Founder statement's plan: `f`, `a`, `p`, all `const` by primary key, so it locks the Founder row,
   the account, then the payment. The website's refund of an undelivered pack locks the payment, then the Founder row:
   a deadlock between them is possible, detected at once, and safe either way (the game delivers at the next login;
   the provider sends the refund again).
2. Canary's layer: one connection and a recursive mutex. `beginTransaction` sends `BEGIN` and then takes the mutex
   (X-02); `commit` and `rollback` release it. `executeQuery` and `storeQuery` retry only lost connections (1 s sleeps),
   never a deadlock or a lock-wait timeout, so h01's removal fails cleanly (rolled back; the Store refuses the
   purchase). The game thread waits at most `innodb_lock_wait_timeout` behind a website transaction; the website's
   transactions on `accounts` make no provider or mail call (as Astra checked).
3. `manage_vip.lua` (GM `/vip`): `adddays` already goes through `addVipDays`; `removedays` wrote the cached time minus
   the days, now one relative update too. In the next extra zip.
4. `Player:addItemStoreInbox` is Lua (`data/libs/functions/player.lua:530`): it creates the item and adds it with
   `FLAG_NOLIMIT`; it returns the item, or nil when the type, the inbox or the creation fails. Nothing below Lua takes
   back earlier items: B-08 is fixed in Lua.
5. `p2_payments.php` was updated in the same commit as A-04 (an unknown dispute answers 503); the current file goes in
   the next extra zip.
6. **Owner (D82): exactly what was taken.** A chargeback or refund of a delivered pack takes its VIP days, or what is
   left of the account's VIP if less, and keeps that (`lunaris_founders.vip_taken`, payments schema 6); a won dispute
   gives back exactly that, so a pack whose VIP had run out gets nothing back (it gave 30 fresh days before). The VIP
   days bought (loyalty, D78) still go and come back whole.

## Seen while testing (not payments)

`a5_broken_commands` 21/22 on server 1 (16:17): "/attr maxHealth and MAXMANA work" failed (the bot's values did not
change); it last passed on 10-01. `/attr` acts on the top creature on the tile the GOD faces. Not touched by this
chat; the P0-E2 chat took it (LAUNCH-PLAN, Chat 5 table, "A5 follow-up"). **Resolved there (0e7b71d8):** the GOD
faced a blocked tile, so the bot was never placed and `/attr` said "Creature not found." (the command and the engine
were fine); the test now puts the bot on a free tile beside the GOD (23/23).
