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

## 5. The Balance Table (C4, 2026-10-06)

Written by C4 before building (the plan's step 1). Two parts: every reference checked against its 15.11 values, with
our 26 rows set by the plan's rule, and a damage and healing simulation per vocation.

### 5.1 The references at 15.11

**Source:** TibiaWiki, each page's newest revision at or before 2025-10-13 (15.11.9e5d3f came out on 2025-10-14).
They were read through the MediaWiki API (`rvstart=2025-10-13T00:00:00Z`, `rvdir=older`); the date of the revision read
is given per item.

**The rule** (the plan, section 6), as C4 applied it:

1. Armor, the main skill or magic level, attack and defence lie between the best level-300 piece of the slot and the
   level-400 piece (500 where no 400 piece exists), both included.
2. The sum of the protections is never above the 400 piece's sum.
3. No single protection is above the 400 piece's protection of the same type.
4. The moon's elements (ice, death, holy), and never a negative protection.

**Where the plan's v1 used a wrong reference value** (our `items.xml` is not at 15.11 for these; they go to the
tracker's "Item data audit" row):

| Item | Our `items.xml` | 15.11 (TibiaWiki, revision) | Effect on our rows |
|---|---|---|---|
| soulgarb | mantra 19 | mantra 17 (2025-04-08) | meridian tanko's mantra 18 was above it: now 17 |
| merudri battle mail | mantra 17 | mantra 16 (2025-04-11) | the tanko's floor is 16 |
| ethereal coned hat | mantra 10 | mantra 12 (2025-04-26) | meridian mengu may go to 11 |
| arboreal crown | healing magic level +1 | no healing magic level (2025-03-22) | the waning circlet's healing +1 equals the demonfang mask's |
| arcanomancer regalia | fire magic level +1 | no fire magic level (2025-07-26) | none |
| falcon bow | attack 7 | attack 6 (2025-07-23) | the best level-300 bow is the inferniarch bow (attack 7) |
| soulbleeder, soulkamas, soulcutter, soultainter, soulhexer | skill or magic level +5, critical hits, higher leech | +3/+4, no critical hits, 1% leech (2025-07-22/23) | the pre-15.10 values the plan noted (section 3, point 7) |

**Read but not in v1, and they mattered:**

- **The midnight tunic** (300, druid): armor 16, magic level +4, physical +3%, one slot (2023-07-15). It's the best
  level-300 druid armor by magic level. v1's waning mantle (magic level +3, ice magic level +1) was below it for every
  spell that isn't ice.
- **The falcon battleaxe** (300, two-handed axe): attack 10 + energy 47, defence 33, axe +4, energy +12% (2023-07-11).
  It's the best level-300 two-handed weapon (57 attack). v1's two-handed weapons had 56.
- **The falcon mace** (300) and **soulcrusher** (400): defence 33 +3. That sets the one-handed club's defence.
- **The inferniarch wand and rod** (300) also give one elemental magic level (fire, earth). The wand does death
  98-116.

**Our 26 rows (as built).** Changes from v1 are in **bold**; references are 15.11 values.

| Piece | Our numbers | Best level-300 reference | Level-400/500 reference | Why |
|---|---|---|---|---|
| zenith helm | armor 11, sword/axe/club +2, physical +5%, ice +6% | maliceforged helmet: 10, +2, physical 3%, death 6% | spiritthorn helmet: 12, +3, physical 6%, energy 10%, reflect 13 | as v1 |
| zenith plate | armor 19, sword/axe/club +3, physical +10%, **ice +3%** | dauntless dragon scale armor: 18, +3, physical 8%; falcon plate: 18, shielding +4, physical 12% | spiritthorn armor: 20, +4, physical 13%, reflect 19 | v1's 15% in all was above the spiritthorn armor's 13% |
| zenith greaves | armor 11, sword/axe/club +3, **physical +8%, death +6%** | falcon greaves: 10, +3, physical 7%, ice 7% | sanguine legs (500): 12, +4, physical 9%, death 6% | v1's death 7% was above the sanguine legs' 6% |
| ascendant coif | armor 10, distance +2, physical +4%, death +6% | hellstalker visor: 10, +2, physical 3%, death 6% | alicorn headguard: 11, +3, every type +5% (35% in all) | as v1 |
| ascendant mail | armor 18, distance +4, **physical +3%**, ice +8% | unerring dragon scale armor: 17, +3, holy magic level +1, energy 10%, earth -5% | soulshell: 18, +4, physical 3%, fire 15% | v1's physical 4% was above the soulshell's 3% |
| ascendant leggings | armor 11, distance +3, physical +7%, death +7% | falcon greaves (above) | sanguine greaves (500): 11, +4, holy magic level +1, physical 7%, energy 9% | as v1 |
| moonless cowl | armor 8, magic level +2, physical +3%, death +6% | dreadfire headpiece: 8, +2, physical 2%, death 6% | arcanomancer regalia: 9, +3, physical 3%, earth 7% | as v1 |
| moonless robe | armor 16, magic level +3, death magic level +1, physical +3%, ice +6% | arcane dragon robe: 15, +3, energy magic level +1, ice 12%, fire -6% (one slot) | soulmantle: 17, +4, physical 4% | as v1. Its 9% of protection is above the soulmantle's 4%, but the soulmantle's +4 magic level outweighs it; v1 kept the dragon robes' form |
| moonless leggings | armor 9, magic level +2, death magic level +1, physical +2%, death +6% | dawnfire pantaloons: 8, +2, physical 3% | soulshanks: 10, +3, death 10% | as v1 |
| waning circlet | armor 8, magic level +2, healing magic level +1, physical +2%, ice +6% | demonfang mask: 8, +2, healing +1, physical 2%, death 5% | arboreal crown: 9, +3, physical 2%, ice 9% | as v1 |
| waning mantle | armor 16, **magic level +4** (**no ice magic level**), physical +3%, death +6% | **midnight tunic: 16, +4, physical 3% (one slot)**; mystical dragon robe: 15, +3, earth +1, fire 12%, ice -6% | soulshroud: 17, +4, death 10% | it must not be below the midnight tunic. Magic level +4 with ice +1 would pass the soulshroud for ice spells |
| waning sarong | armor 9, magic level +2, ice magic level +1, physical +2%, ice +6% | mutant bone kilt: 8, +2, physical 3% | soulstrider: 10, +3, fire 10% | as v1 |
| meridian mengu | armor 6, **mantra 11**, fist +2, magic level +1, physical +3%, ice +6% | demon mengu: 6, mantra 10, +2, +1, physical 2%, death 6% | ethereal coned hat: 7, **mantra 12**, +3, +2, physical 4%, fire 8% | between 10 and 12 at 15.11 |
| meridian tanko | armor 10, **mantra 17**, fist +4, magic level +1, physical +3%, death +7% | merudri battle mail: 10, **mantra 16**, +4, +1, earth 10%, energy -5% | soulgarb: 11, **mantra 17**, +4, +2, physical 4%, ice 8% | 18 was above the soulgarb's 17 |
| meridian hakama | armor 6, mantra 9, fist +3, magic level +1, physical +3%, ice +5% | mutant hide trousers: 6, mantra 8, +2, +1, physical 2%, earth 5% | sanguine trousers (500): 6, mantra 10, +4, +2, physical 4%, energy 8% | as v1 |
| zenith blade (1h sword) | **attack 8 + ice 44**, defence 32 +3, sword +3 | inferniarch blade: 8 + fire 44, 31 +3, +3 | soulcutter: 7 + death 45, 32 +3, +4 | v1's 53 attack was above the soulcutter's 52 |
| zenith longsword (2h sword) | **attack 10 + holy 47**, defence 34, sword +4 | inferniarch slayer: 8 + energy 48, 33 +4, +4 | soulshredder: 10 + ice 47, 35, +4 | **57 for every two-handed weapon** (see the greataxe) |
| zenith hatchet (1h axe) | **attack 8 + death 44**, defence 32 +3, axe +3 | inferniarch battleaxe: 8 + fire 44, 31 +3, +3 | soulbiter: 7 + death 45, 32 +3, +4 | as the blade |
| zenith greataxe (2h axe) | **attack 10 + ice 47**, defence 34, axe +4 | **falcon battleaxe: 10 + energy 47, 33, +4, energy 12%** | souleater: 10 + ice 47, 34, +4 | v1's 56 was below the falcon battleaxe's 57 |
| zenith mace (1h club) | **attack 8 + holy 44, defence 33 +3**, club +3 | falcon mace: 11 + energy 41, 33 +3, +3, energy 7%; inferniarch flail: 8 + death 44, 31 +3 | soulcrusher: 6 + ice 46, 33 +3, +4 | the club's references have defence 33 |
| zenith warhammer (2h club) | **attack 10 + death 47**, defence 34, club +4 | inferniarch warhammer: 8 + ice 48, 33 +4, +4 | soulmaimer: 10 + energy 47, 35, +4 | as the longsword |
| ascendant bow | attack 8, hit +5, range 6, distance +2, ice +6% | inferniarch bow: 7, +5, 6, +2, earth 5% (falcon bow: 6) | soulbleeder: 8, +5, 6, +3, holy 7% | as v1 |
| ascendant crossbow | attack 9, hit +6, range 6, distance +2, death +5% | naga crossbow: 8, +6, 6, +2, earth 4% | soulpiercer: 9, +6, 6, +3, death 7% | as v1 |
| moonless wand | magic level +3, **death magic level +1**, **death 100-118**, 22 mana, range 6, death +8% | inferniarch wand: +3, fire +1, death 98-116, range 5, earth 5% | soultainter: +4, death 100-120, 22 mana, range 6, death 12% | the inferniarch wand's elemental +1 |
| waning rod | magic level +3, **ice magic level +1**, **ice 96-116**, 21 mana, range 6, ice +8% | inferniarch rod: +3, earth +1, death 5%, range 5 (TibiaWiki gives no damage; ours 90-110); falcon rod 87-101 | soulhexer: +4, ice 98-118, 21 mana, range 6, ice 12% | as the wand |
| meridian claws | attack 46, defence 21, fist +4, elemental bond physical | inferniarch claws: 45, 21, +4, bond energy | soulkamas: 46, 21, +4, magic level +1, bond energy | as v1; **C4b, 2026-10-07:** the bond added (every 15.11 fist weapon has one: the element of a monk's spells; Canary reads physical, energy, earth; the rule keeps energy and earth off the set, so physical, as the falcon sai) |

**Imbuement slots:**

- helmets 2, armors 2, legs none;
- one-handed knight weapons 2, wand and rod 2, bow and crossbow 3;
- **two-handed knight weapons and the claws 2**: every level-300 reference has 2; Soul's have 3.

**The whole set (as built):**

| Vocation | Totals |
|---|---|
| Knight | physical +23%, ice +9%, death +6%, sword/axe/club +8 |
| Paladin | physical +14%, death +13%, ice +8%, distance +9 |
| Sorcerer | physical +8%, death +12%, ice +6%, magic level +7, death magic level +2 |
| Druid | physical +7%, ice +12%, death +6%, magic level +8, ice magic level +1, healing magic level +1 |
| Monk | physical +9%, ice +11%, death +7%, mantra 37, fist +9, magic level +3 |

### 5.2 The simulation (F-balance 6)

**The model:** `deploy/content-research/phase-regalia/balance-sim.lua` (LuaJIT; every assumption is written at its
top).

- **Two places:**
  - **a level-300 hunt:** packs of 5 creatures of the 5k-8k band, with F-balance 1.A's health and hits, 15% of the
    damage over time, 6 squares walked between packs and four close calls an hour;
  - **Antirra:** one target with her own attacks, a team of 3, 1.2 mirrors lit on average and six close calls an
    hour.
- **One character of each vocation** with its attack, spell and heal rhythm, 20 hours a row.
- **Each perk is applied by the plan's rule,** one at a time, then all four of the vocation, then under the full
  moon.
- **Common random numbers:** one random stream per process, so a perk's own rolls never shift the fight's other rolls.
- **The measures:**
  - offence: at the hunt, packs killed an hour (damage to a dead creature counts for nothing); at Antirra, damage
    dealt an hour;
  - damage taken an hour;
  - healing and shield refilled.

**The results** (normal moon; the full moon is about half again):

| Vocation | Hunt: offence / damage taken / healing | Antirra: offence / damage taken / healing | Strongest perk |
|---|---|---|---|
| Knight (all four) | +5.1% / -3.9% / +0.2% | +7.7% / 0% / +0.3% | Moonfall: +4.5% hunt, +6.1% at Antirra (she is undead) |
| Paladin | +1.8% / -0.4% / 0% | +7.5% / 0% / 0% | Rising Focus: +6.0% at a boss, +1.3% at a hunt; Endless Quiver: 10.3% of shots free |
| Sorcerer | +2.2% / -0.2% / +0.2% | +6.2% / -0.1% / +0.2% | Shadowmark: +3.6% at a boss; Final Dark: +2.2-2.5% |
| Druid | 0% / -8.8% / +2.8% | 0% / -5.0% / +2.9% | Receding Wounds: -4.5% at a hunt; Undertow: -4.3% to -5.0% |
| Monk | +3.2% / -4.8% / 0% | +4.9% / -5.0% / 0% | Still Water: -4.0% to -5.0%; Twin Moons: +3.2% at a boss |
| Full moon, all four (most) | knight +7.3% / -5.8% | knight +11.6%, paladin +11.4% | |

**What it says:**

- **Sized as planned.** One perk is worth 1.5-6%, and a vocation's four pieces together 5-8% at a boss (11-12% under
  the full moon). That's about one top forge tier's effect: Onslaught at tier 10 gives about +5.4% average damage,
  Ruse 7.5% dodge.
- **Below the 400 sets.** The numbers' gap to Soul and Primal (magic level 7-8 against 10, skill +8 against +11, a
  third imbuement slot on Soul's two-handed weapons) is worth about as much as the perks. So at 400+ a piece is a real
  choice, not a must, as section 11 of the plan wants.
- **The last stands (Last Light, Starless Veil, Deep Reserve, Low Tide)** barely move the hourly sums (+0.2-0.4%):
  their worth is the deaths they prevent, which a throughput model can't show. Their two-minute cooldowns keep them
  bot-safe.
- **Hunter's Calm is the weakest perk** (-0.3% to -0.4% at a hunt, about 0 at Antirra). C4 tuned it within R8 ("C4
  tunes numbers"): **3 seconds quiet and 30% (45% under the full moon)** instead of 4 seconds and 25% (37%). The model
  hits the paladin about every two seconds, so it still shows little; real kiting leaves more gaps. **The beta (T1)
  measures it.** If it stays weak, the next step is a rule change for the owner, for example "every creature's first
  hit after 3 seconds without being hit".
- **The paladin at hunts** is the lowest offence (+1.8%). Its pieces are made for bosses (Rising Focus) and for gold
  (Endless Quiver saves about 180 arrows an hour at one shot every two seconds). Kept as designed; the beta measures it.
- **No perk breaks a guardrail** of F-balance 6 or the plan's section 7.3:
  - nothing on kill, nothing for the party, nothing against players;
  - no experience or loot;
  - no flat damage against everything (Moonfall is a 10% chance of 40% of a hit, about +4%).

**Changed from v1** (written into the plan, section 6 and 7):

- the zenith plate, zenith greaves, ascendant mail, waning mantle, meridian mengu and meridian tanko rows above;
- the knight weapons' attack and defence;
- the wand's and rod's elemental magic level and damage;
- the two-handed weapons' and claws' imbuement slots (2);
- Hunter's Calm's numbers.
