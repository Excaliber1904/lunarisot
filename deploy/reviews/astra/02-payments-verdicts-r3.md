# Astra review 02-payments, round 3: verdicts

Astra's answer: `02-payments-r3.md` (a static review of the round-2 fixes, extra2 first; it changed and ran nothing).
Checked against the code at HEAD on 2026-10-05 (after round 2's commits 77104b10, f272336a, e68f2196). Earlier rounds:
`02-payments-verdicts.md`, `02-payments-verdicts-r2.md`. **This is the last round for zip 02** (at most two follow-up
rounds per Astra chat): no reply for Astra.

## Summary

- **9 problems, all confirmed (A-25 to A-33), all Low.** None is free value at will: each needs a millisecond race, a
  rare order of provider events, or the database or an inbox insertion failing. The website ones are holes left by
  round 2's state changes (A-26 to A-28 come from combining A-13, A-15 and A-21 with a refund); the game ones finish
  round 2's checked writes (A-29 to A-33).
- **Part B:** B-10 (lifecycle chains across the fixes) is a quick win: done with the fixes.
- **Astra's question** (which copy support refunds after A-21): answered within D79 (2), no owner decision: either
  refund leaves the account one pack (a copy held for that reason comes back when the other copy goes), and the note
  says which to refund.
- **Fixed and tested:** the website in b91bc747, the game in 76afbeea (overrides and their `server/` copies).
  `p5_payments_logic` 139/139 (14 new checks: 10 fail on round 2's code, the rest are set-up and the B-10 chains),
  `p2_store_r3` 20/20 (new), and on server 1 (the P0-E2 chat's i08 exe): `p2_store_r2` 27/27, `p2_store_pay_first`
  12/12, `p3_moon_hunts_shop` 13/13, `p2_vip` 37/37, `p2_loyalty_v2` 33/33, `p2_store` 39/39, `p2_payments.ps1` all
  passed (website 107/107), storage-check 0. `a5_broken_commands`: its `/inbox` checks pass; its two `/attr` checks
  failed again (the P0-E2 chat's test set-up, 0e7b71d8; told). Resolved there in b0911047: the GOD stood where the
  bot could not be placed; the test now moves both to an open square first (23/23).

## Problems (Part A)

| ID | Title | Verdict | Our severity | Evidence | Action | Commit |
|---|---|---|---|---|---|---|
| A-25 | A stale cancellation reopens a refunded order | **Confirmed** | Low | `Payments.php:471-473`: `handleReturn` reads the payment without a lock and `setStatus` (`:1250`) writes 'cancelled' unconditionally; a refund-before-credit committing in between (`:705-709`, row locked) is overwritten, and a late payment event then credits a cancelled order (`:650` blocks only refunded and chargeback). Needs the provider's refund before its payment event (an outage) and a cancel click at that moment | The cancel is a conditional update (`status = 'pending'`); a payment event also refuses an order whose refunds cover it | b91bc747 |
| A-26 | A refund while a held payment is disputed is lost | **Confirmed** | Low | Round 2's A-13 state ('chargeback', nothing credited, no Founder row) falls through the refund branch to `return ['ignored', 'nothing was credited']` (`:717`) without `refunded_cents`; the won dispute then puts it back in review (`:833-835`) and the panel offers a refund again | Record the refund there (keep 'chargeback'); a won dispute leaves it 'refunded' when the refunds cover it, else in review | b91bc747 |
| A-27 | An unlock misses a refund's shortfall still inside a dispute | **Confirmed** | Low | A refund during a dispute takes nothing (`remaining` 0, `:720`); its shortfall appears only at the win (`:813`), after an admin's unlock cleared `refund_short` (`:1211`): Astra's numbers re-lock the account for 126 | The unlock also forgives that latent shortfall: the part of the refund's share the dispute's recovered coins don't cover is counted as accounted (`refund_coins`), so the win neither re-locks nor gives back coins for refunded money; later refunds still count | b91bc747 |
| A-28 | A part refund makes a held pack unrefundable | **Confirmed** | Low | The undelivered-pack refund branch (`:696`) turns 'review' into 'part_refunded'; `canAdminRefund` (`:1185-1194`) then refuses (nothing credited, Founder row revoked) | Keep 'review' through a part refund | b91bc747 |
| A-29 | `/vip removedays` still writes 0 from the cache | **Confirmed** | Low | `manage_vip.lua:61-66`: more days than the cached count (`:33`) still `setVipUntil(0)`: VIP bought on the website in the last minute goes too | `removedays` always removes relatively; "all removed" only when the result says so | 76afbeea |
| A-30 | The inbox helper hides a failed insertion | **Confirmed** | Low | `player.lua:526`: `addItemStoreInboxEx` ignores `addItemEx`'s result (a number, 0 = success). With `FLAG_NOLIMIT`, `Container::queryAdd` (`container.cpp:552-611`) still refuses an item that isn't pickupable, one owned by someone else, and an inbox past its item limit (`storeInboxMaxLimit`, which the Store checks first) or `maxContainer` containers (not checked first). Callers: the Store (checks, but gets the item anyway), the Moon Hunts shop (`moon_hunts.lua:810`: takes the Moon Marks after), the reward bags (check), GM `/inbox add` | The helper returns nil when the item did not arrive and takes back the stacks of a split amount (new stacks no longer merge into old ones, so the take-back is exact); the Moon Hunts shop and `/inbox add` check it | 76afbeea |
| A-31 | The give-back log overstates what is missing | **Confirmed** | Low | `refundOffer` (`player.lua:318-329`) logs both amounts when either credit failed | Log only what was not given back, per coin kind | 76afbeea |
| A-32 | Two give-backs still ignore failure | **Confirmed** | Low | `removeAnyCoinsBalance` (`:265-278`): the regular coins given back after a failed transferable debit are unchecked; the hireling purchase (`purchases.lua:376-379`) ignores `refundOffer`'s false and says "try again later" | Checked and logged for support; the hireling buyer is told to contact support | 76afbeea |
| A-33 | Hireling creation and the start-up return still commit failed lamps | **Confirmed** | Low | `addNewHireling` (`hireling.lua:572-582`) saves the row, then a failed lamp returns false and leaves the row (loaded at the next start, counted against the limit, no lamp); `PersistHireling` (`:522`) picks an id "not in memory" without an order. `checkHouseAccess` (`:101-110`) marks the hireling inactive and clears its place whether or not the lamp arrived | A failed lamp deletes the new row; the id lookup takes the newest; the start-up return changes nothing unless the lamp arrived (it tries again at the next start) | 76afbeea |

## Improvements (Part B)

| ID | Title | Verdict | Why | Action | Commit |
|---|---|---|---|---|---|
| B-10 | Lifecycle chains across the fixes | **Quick win** | A-26 to A-28 came from one fix's state meeting another branch | Two chains in `p5_payments_logic`: an undelivered pack (dispute, part refund, win, the game's delivery, full refund) and a delivered pack with 10 VIP days left (dispute, part refund, win, full refund), checking coins, counters, debt, the ban, the pack and VIP after every step | b91bc747 |

## Astra's question

1. **Which copy support refunds after A-21** (a won dispute while the account bought the pack again): the one held in
   review, as D79 (2) does for any second copy, and the note now says so. Either choice leaves the account one pack: a
   copy held for that reason (in review, its pack revoked) comes back when the account loses its other copy by a full
   refund or a dispute.
