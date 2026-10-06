# Research: the Phase Regalia (moon armor and weapons)

Written 2026-10-05/06 by the C2 map chat for the plan `deploy/quests/phase-regalia.md` (the owner's request, D84).
Three parts: our own data read from the repo, real Tibia (TibiaWiki, tibia.com, the Market), and other servers and
games. The raw notes, with a source tag on every line, are in `deploy/content-research/phase-regalia/`:

| File | What |
|---|---|
| `tibia-top-sets.txt` | real Tibia's top sets up to 15.11: every Soul item, Sanguine, Primal, Falcon, Lion, Cobra, Gnome; how each drops; loot statistics; Antica prices; CipSoft's patterns; the monk; rarity words (241 TibiaWiki pages read through its API) |
| `chase-items-and-perks.txt` | other OT servers' custom gear and how players took it; chase-item design in other MMOs (drops, bad-luck protection, trading, announcements, set bonuses); moon and night perks in games; Tibia-specific pitfalls; a perk catalogue and ten recommendations |
| `prices-antica-2025-10.tsv` | Market month averages on Antica, record of 2025-10-13 (api.tibiamarket.top) |
| `client-animation-frames.tsv` | frames, timings and light of the top items, read from our 15.11 client's `appearances.dat` |
| `armor-200-600-items-xml.txt`, `weapons-250-600-items-xml.txt` | our `items.xml`'s armor and weapons at those levels |

Tags in the raw notes: `[S: ...]` sourced, `[I]` inference. Main sources: TibiaWiki (tibia.fandom.com, its API and
page revisions of about October 2025 for 15.11 values; TibiaWiki BR), tibia.com news and CipSoft's 2020 "Best-in-Slot
Items FAQ", TibiaWiki's Loot Statistics pages, api.tibiamarket.top, the servers' own wikis (RubinOT, Gunzodus, IGLA,
Medivia, RetroCores, Kingsvale, Dura, Exordion), OTLand threads, the Old School RuneScape and RuneScape wikis, Blizzard,
Bungie and Path of Exile posts, the BG-Wiki (Final Fantasy XI), Terraria, Liquipedia and UESP wikis.

---

## 1. Our Own Data (the repo)

### 1.1 The armor ladder (our `items.xml`)

| Level | Pieces (examples) |
|---|---|
| 200 | the gnome and elemental "-soul tabard / -heart / -mind raiment" sets: armor 15-18, one element 8% (minus another), skill or magic level +4 |
| 220-270 | cobra, lion, Norcferatu, stoic iks, eldritch pieces: armor 16-22, physical 4-10%, skills +2/+3 |
| **300** | falcon plate (18, physical +12%, shielding +4), falcon greaves (10, physical +7%, ice +7%, skills +3), maliceforged helmet, hellstalker visor, dreadfire headpiece, demonfang mask, demon mengu, the dragon scale armors and robes, dawnfire pantaloons, mutant bone kilt, merudri battle mail, mutant hide trousers |
| **400** | Soul (soulshell, soulmantle, soulshroud, soulshanks, soulstrider, soulgarb), Primal (spiritthorn helmet and armor, alicorn headguard, arcanomancer regalia, arboreal crown, ethereal coned hat) |
| 500-600 | Sanguine legs, greaves, galoshes, boots, trousers |

Imbuement slots: helmets 2 (the monk's life leech and protections), armors 2, legs none. Our weapons at 250-600: the
file above; the level-300 ceiling is the inferniarch, falcon and naga weapons.

### 1.2 The bosses behind the sets (our monster files)

| Boss | Health | Set |
|---|---|---|
| Scarlett Etzel | 30,000 | Cobra (220-270) |
| Grand Master Oberon | 60,000 | Falcon (300) |
| Drume | 80,000 | Lion (220-270) |
| **Antirra Grayhound** | **170,000 (200,000 under the full moon), a team of 2-5 at level 200+** | **the Phase Regalia (300)** |
| the five Goshnar bosses | 300,000 each | Soul (400) |
| Goshnar's Megalomania | 620,000 | Soul (400) |
| Bakragore | 660,000 | Sanguine (500-600) |

Antirra sits between the Falcon Court's and Soul War's bosses, so the regalia sits between those sets: the numbers of
the best level-300 piece, lifted a little by the perk.

### 1.3 The engine (read in `server/src` and `server/data`)

- **Item stats** (`item_parse.hpp`): protections per element, skills, magic level and per element (`icemagiclevelpoints`,
  `deathmagiclevelpoints`, `healingmagiclevelpoints`...), mantra, imbuement slots, `description` (the Look line),
  `proficiency` (overrides the client's `proficiency_id`; the trees live in `data/items/proficiencies.json`, and the
  client shows them from its own assets, so our weapons reuse their reference's tree). Native but rarely used:
  `reflectpercentall` (0 items), `suppress*` (0), `magicshieldcapacity*` (4 items), `cleavepercent` (6), `perfectshot*`
  (4).
- **Hooks for perks** (`callbacks_definitions.hpp` and their call sites): `creatureOnCombat(caster, target, damage)` in
  `Combat::CombatHealthFunc` before the damage is applied (spells, attacks and healing; the damage carries its origin:
  melee, ranged, spell, condition); `playerOnCombat(attackerPlayer, target, item, damage)`; `creatureOnDrainHealth`
  (no origin); the `HealthChange` creature event (with the origin; register it only on wearers); `playerOnWalk`,
  `playerOnThink`, `playerOnInventoryUpdate`, `playerOnRemoveCount`, `playerOnLook`; creature `kill` events.
- **The monk:** `player:getHarmony()` (0-5) can be read, harmony cannot be written from Lua (builders and spenders
  change it in `Spell::postCastSpell`); the serene state is a condition (`CONDITION_SERENE`), lost only near party
  members with many creatures around (`Player::updateSerenityState`).
- **The full moon:** `GrimvaleMoon.isFull()` (the server-save days 12-14) and `isApex()` (the 13th), in
  `data-otservbr-global/lib/quests/grimvale.lua`.
- **The reward chest** (`data/scripts/systems/reward_chest.lua`, `data/libs/functions/monster.lua`,
  `data/libs/functions/monstertype.lua`): every participant with a score rolls the boss's table; the factor is
  `n^(-1/3) * (1 + n^(-1/3))^(score / expected score)`, with plus or minus 5% noise (a team of 2 rolls about 2.85
  tables in all, 5 about 4.6); "unique" lines roll only for the top scorer; the boosted boss adds 2.5 equipment rolls
  (`boostedBossLootBonus = 250`), Bosstiary slots 25-150% (`IOBosstiary::calculateLootBonus`); `SCHEDULE_BOSS_LOOT_RATE`
  (events) multiplies every chance; a helper with 5% of the expected score still rolls at about 0.6 times. **So the
  piece is rolled by our own code after the chest.**
- **Our rates:** experience by stages (x50-x80 up to level 100, x30 at 151-200, x15 at 201-300, x12 at 301-400), loot
  x1 (`stages.lua`, `config.lua`).

### 1.4 Names already in use (checked)

Our Founder packs Crescent, Half Moon and Full Moon (sold for money: `website/plugins/lunaris-payments/lib/offers.php`);
the loyalty titles (Moonlit Wanderer, Night Watcher, Lantern Bearer, Crescent Guardian, Moonsworn Ranger, Silver
Sentinel, Keeper of the Tides, Starwarden, Eclipse Sage, Celestial Savant, Luminary of Lunaris); the worlds Lunara,
Nocturne, Selene, Eclipse; Moon Marks; real 15.11 items (moonlight rod, lunar staff, moonlight crystals, eldritch
crescent moon spade); CipSoft's 2026 Moonsilver, Stellar Moonsilver, Auric Moon Sigil. The plan's names (zenith,
ascendant, moonless, waning, meridian) are none of these and not in `items.xml`.

---

## 2. Real Tibia's Top Sets (raw: `tibia-top-sets.txt`)

| Set | Year | Level | How it drops | Per player per kill (TibiaWiki loot statistics) | Animated |
|---|---|---|---|---|---|
| Soul | 2020 | 400 | a Bag You Desire (not marketable) from the six Goshnar bosses and the area's creatures, turning into a random piece of any vocation when the reward container opens; taints raise it; Megalomania's chance grows each kill without a bag; the first Megalomania kill gives one piece | about 1.3% bags from the access bosses (5 in 371 reports) | yes, 6-22 frames |
| Sanguine | 2023 | 500/600 | a Bag You Covet from Bakragore and his four children (Bakragore's chance grows each kill without one); a crafting route (hearts + 50 million gold); Grand versions only under Bakragore's Burden (about 18 ever by August 2025) | Bakragore 4.5%, children 0.8% | yes, 9-14 frames |
| Primal | 2022 | 400 | Magma Bubble; the Plunder Patriarch; one bag at Hazard 12 | about 1% from the boss | yes |
| Falcon | 2018 | 300 | Grand Master Oberon's reward chest | 1.2% any piece, about 0.1% a named piece | no |
| Lion | 2020 | 220-270 | Drume, Ancient Lion Knights | 1.0% | no |
| Cobra | 2019 | 220-270 | Scarlett Etzel | 0.5% | no |
| Gnome | 2017 | 200 | three Dangerous Depths bosses | 3.6-5.6% | no |

- **Prices** (Antica, October 2025): Soul 9-370 million gold a piece (Soulkamas the dearest; 13-27 of each sold a
  month on that world), Sanguine 30-375 million (one Grand Sanguine Razor at 2.8 billion), Primal 17-239 million,
  Falcon 1-51 million, Lion and Cobra 1-30 million. The pieces the meta uses cost 5-20 times the rest.
- **Animation** (our client): most Soul pieces hold a still frame for 2 seconds and then run 12-21 frames of 100 ms (a
  glint, black smoke or a shadow swell, about every 3.5 s); the robes loop all the time; one layer, 1x1; light 2-3 with a
  colour (soulshell 3/211, soultainter 3/215). Falcon, Lion, Cobra and Gnome pieces are still pictures.
- **CipSoft's patterns:** each set fills chosen slots per vocation (Soul has no helmets; Primal only the slots Soul
  leaves; Sanguine weapons plus one legs or boots piece); one special per vocation (reflection, perfect shot, augments);
  fatal hits, dodge and the other forge effects are tier effects, not item stats; monks got pieces in the old sets
  (15.00).
- **How rare drops are shown:** value colour frames (yellow from 1,000,000 gold), coloured loot messages, the Drop
  Tracker, the Bestiary revealing a very rare item after its first loot. No world broadcast of CipSoft's own.
- **Moonsilver** (CipSoft, June 2026, after 15.11): helmets and weapons, level 800-1000, from a five-player team boss
  with difficulty levels; a per-character chance that grows after each win without a piece, resets on a drop and is
  shown in the difficulty window; a ranking by the hardest win; a crafted Stellar version. Its helmets carry one
  augment each (+8-12% critical extra damage on one spell). Our 15.11 client does not have it.
- **Out of date in our datapack:** our Soul and Sanguine weapons still have their pre-15.10 values (skill +5, critical
  hits, higher leech); 15.11 has skill +4, no critical hit chance on weapons, lower leech (the proficiency tree took
  their specials). The tracker's "Item data audit" row (every item against 15.11) takes it up.

## 3. Other Servers and Games (raw: `chase-items-and-perks.txt`)

- **The biggest OT servers** (RubinOT, Aurera, Gunzodus) keep real Tibia's gear on top; custom best-in-slot gear
  appeared mostly on smaller or seasonal servers, with power creep, pay-to-win complaints, nerfs after launch and one
  full economy reset (Gunzodus, 2026). Medivia's well-liked legendary items are procs with cooldowns or on-use effects.
- **What players chase:** a tiny base chance with a growing, visible bonus against bad luck (CipSoft's Moonsilver and
  Megalomania, RuneScape, Destiny 2), no unwanted duplicates (Old School RuneScape's Moons of Peril), announcements,
  named or numbered items, a public record.
- **The numbers:** a flat 0.2% leaves the unluckiest 1% of players at about 2,300 kills; 0.1% growing by 0.005% a kill
  (cap 2%) has a median of 148 and puts 99% of players within 410. A growing chance barely moves the median and cuts
  the unlucky tail about tenfold.
- **Perks that worked:** conditional and capped (a cooldown, a proc, a target type, one spell), exact numbers on the
  item, a visible effect; moon perks as a predictable swing (Final Fantasy XI). **What went wrong:** flat damage against
  everything, experience or loot bonuses, on-kill chains (they reward bots and grow with the pull), party-wide buffs
  (one vocation becomes mandatory), paralysis or fear immunity and invisibility (they decide player fights), random
  50/50 buffs (Elder Scrolls Online), night-only bonuses (Terraria merged them), hidden values (myths), full-set stat
  bonuses (hard to retune: Old School RuneScape's Inquisitor's set).
- **Trading:** most raid uniques trade in Old School RuneScape (and draw gold-for-money trade); World of Warcraft binds
  boss loot with a short group window; our own D-QC8 lets bound gear reach the ceiling, tradeable gear one step below.
- **Tibia's own pitfalls:** worn gear is not drawn on the character (prestige must come from look texts, effects,
  broadcasts, titles); our Canary already lets the forge's dodge and fatal hits work in player fights, so a new perk
  does too unless it checks; KV keys reach the database at the player's save (engine chat J).

## 4. How the Research Shaped the Plan

| Finding | The plan |
|---|---|
| Founder pack and loyalty names, CipSoft's Moonsilver | the sets are zenith, ascendant, moonless, waning, meridian (the owner, R1); no "silver"; a night-blue and gold look |
| CipSoft's sealed bags, D-QC8, wrong-vocation drops | the research recommended a sealed reliquary bound on opening; the owner chose pieces that drop directly, any vocation, tradeable (R3), as CipSoft's Soul pieces are |
| Bonus rolls, event rates and 0.6x helpers in our chest | the piece is rolled by our own code, only for players with at least half the expected share |
| Growing, visible chances (Moonsilver, Megalomania) | 0.2% + 0.01% a fight, cap 3% (the owner, R4), reset on a drop, told by Suhayla; rates only go up after the launch |
| Real sets about 1% per player per kill | ours starts at a sixth of that, as "highest rarity" asks |
| Power creep and economy resets elsewhere | numbers between the Falcon and Soul sets (R3), never above the 400 pieces; the perk is the edge |
| The perks that worked and failed | conditional, capped perks against creatures only; no on-kill, party-wide, PvP-deciding, hidden or random perks; two-minute last stands (R8) |
| Full-set stat bonuses | the whole set gives a glow, an achievement and a Hall of Fame entry (R5) |
| Worn gear is invisible | the glow, the finder's name on each piece, announcements, a ledger page (R6) |
| CipSoft's animation pattern | a 2 s still frame and 12-16 frames of 100 ms; light 3 on armors |

## 5. The Balance Table (C4 fills it in)

C4 writes here, before building: each piece's reference checked against its 15.11 values, and a damage and healing
simulation per vocation at a level-300 hunt and at Antirra, with and without each perk, against F-balance 6.
