# Store audit (Phase 2)

The in-game store (`server/data/modules/scripts/gamestore/catalog/`) checked offer by offer on 2026-09-28 against
pillar 3 of the launch plan: **fair monetisation**, with cosmetics and convenience allowed and no gear power you can't
earn in game. 759 offers in total. The per-offer list (category, offer, id, price, decision, reason) is in
[`store-audit-offers.csv`](store-audit-offers.csv).

## Result

| Category | Offers | Decision | Reason |
|---|---|---|---|
| Mounts | 140 | keep | Cosmetic. Every mount gives the same speed as the mounts you can earn in game. |
| Outfits | 56 | keep | Cosmetic. |
| House decorations, furniture, beds, upgrades | 394 | keep | Cosmetic / house convenience. |
| Hireling dresses | 9 | keep | Cosmetic. |
| Hirelings (apprentice, 4 skills, name and sex change) | 7 | keep | Convenience (bank, trade, cook in the house). |
| Blessings | 11 | keep (Twist of Fate greyed out on Optional-PvP) | Convenience: NPCs sell the same blessings for gold. Twist of Fate only works in PvP deaths, so on world 1 it is shown greyed out with the reason and works again on an Open-PvP world. |
| Exercise weapons | 24 | keep | Convenience, as in real Tibia. |
| Casks and kegs | 22 | keep | Convenience: potions from them go to the store inbox. |
| Potions and runes | 48 | keep (owner decision) | Real Tibia sells them. NPCs sell them for gold, and coins already convert to gold on the market. |
| XP Boost, Charm Expansion, Permanent Prey Slot, Permanent Hunting Task Slot | 4 | keep (owner decision) | Real Tibia sells them; nothing you can't earn in game. |
| Prey wildcards, instant reward access, gold converters, gold pouch, temple teleport | 7 | keep | Convenience. |
| Name change, sex change | 2 | keep | Services. |
| Premium Time (30/90/180/360 days) | 4 | change → VIP | Everyone is premium (D5), so premium time sells nothing. These offers become the VIP offers when VIP is switched on (next Phase 2 task). **They must not be sold before that.** |
| Tournament ticket | 1 | removed | Canary has no tournaments; the ticket could never be used. |
| Tournament exclusive offers | 29 | removed from the store (owner decision) | Kept as rewards for our events, bosses and founder packs (Dragon Slayer and Lion of War outfits, Jousting Eagle and Cerberus Champion mounts, gilded trophies, dolls, tournament carpets), so they stay rare. The file `tournament_exclusive_offers.lua` stays as the list. |
| Death Redemption | 1 | removed | The v3.6.1 engine has no death redemption: it took 260 coins and did nothing. |

Prices stay at the real Tibia coin prices (players know them). What a coin costs in money is set by the coin price
ladder (later in Phase 2).

## Bugs found and fixed

| Problem | Fix |
|---|---|
| The server never checked whether an offer was buyable (only the client greyed it out): a modified client could buy a 6th XP boost at 30 coins, a boost while one was active, a second Charm Expansion or Gold Pouch, or an 11th hireling | f046a01 |
| House items and beds checked room for one box, whatever the offer delivers, and a box that did not fit was lost while the coins were taken | fa9251c |
| Name change allowed `?`, `[ ]`, `` ` `` and accented letters | 09e8037 |
| Blood of the Mountain and Heart of the Mountain gave each other's blessing | 05c7822 |
| Six mounts sold the wrong mount (the three badgers gave event sleighs, the three Floating mounts gave the badgers); two mount names misspelt | 740447d |
| Full Trophy Hunter Outfit gave the Lupine Warden outfit | f748db3 |
| Before Phase 2 (D9): failed deliveries charged coins, XP boost price leaked between players, Ultimate Health Keg never delivered, Exercise Wraps gave durable wraps, tournament ticket looked buyable, hireling name/sex change never finished | 5cb5793..30b9e39 |

## Tests

- `deploy\tests\p2_store.ps1`: buys every offer with Bot Tester 10 through the real purchase code and checks the coins
  taken, the store history row and the delivery (items, boxes, charges, outfits, mounts, blessings by name, slots,
  tokens, premium days). Offers the store greys out must be refused without taking coins. It also covers the XP boost
  ladder (30/45/90/180/360) and daily limit, one-time offers bought twice, a full store inbox, sex change, hirelings
  with their selection windows, and name change (valid and invalid names). Results: `logs\p2_store-results.csv`.
- `deploy\tests\store-catalog-check.ps1`: mount ids and outfit looktypes against the server XML, and every mount,
  outfit and item against the 15.11 client (`client\assets\appearances-*.dat`). Run it after any catalog change.

## Still open

- Premium Time → VIP offers (VIP task, 🛑 owner approves perks and price).
- LunarisOT's own cosmetics and the founder packs (later in Phase 2).
- The store logs `[error] Monster with name ... not exist` for every name-change attempt (the name check asks for a
  monster of that name). Only log noise; the purchase works.
