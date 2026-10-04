# F. Balance References for Custom Content (LunarisOT)

Research only, 2026-10-04. Built from our own datapack (`server/data-otservbr-global/monster/**`, `server/data/items/items.xml`,
CipSoft's trade data inside `server/data/items/appearances.dat`, `startup/tables/chest.lua`, quest scripts, `stages.lua`,
`config.lua`) plus the TibiaWiki snapshot the loot audit saved on 2026-10-01 (`logs/loot-audit-20261001/wiki/items.json`).
Nothing in the repo was changed. Scripts and raw outputs: `scratchpad/research/F-work/` (see the file index at the end).

## 0. The Short Version (numbers to design against)

- **Gold enters the game at about 0.2 to 0.3 gold per point of base (raw) experience.** For regular monsters the median
  NPC-sellable loot is 216 to 285 gold per 1,000 base exp in every band from level 8 to about 350 (12k-20k exp monsters:
  379). Coins alone are about a quarter to a third of that. Market value (TibiaWiki prices) is about 1.5 to 2 times the
  NPC value.
- **Loot is x1 but experience is x12 to x80, so gold per hour at a level is real Tibia's, while gold per level is 8 to 64
  times lower.** A player reaching level 400 has earned only about 19M gold of gross NPC loot (real Tibia: about 265M).
  Fixed per-character rewards (quest gold, sellable items) therefore weigh 10 to 60 times more here than in real Tibia.
  This is the main risk for custom quests.
- **Monster shape:** exp/HP is 0.55 to 0.85 (median) at every band; 12k+ exp monsters are tankier (0.66 to 0.73).
  Bestiary: 3 stars (25 charm points, 1,000 kills) up to about 3k exp; 4 stars (50, 2,500) for 3k-12k; 5 stars (100,
  5,000) above 12k.
- **Bosses:** Archfoe (lever bosses) median 150k HP, 50k exp, 20 h cooldown, about 29 loot lines (7 equipment), NPC loot
  17k per kill plus rare items; Bane (quest/easy) median 17k HP; Nemesis (rare spawns/raids) mostly without a lever.
  Reward-chest loot: a solo kill rolls the table at **2x** the chances, a 5-player kill creates **4.6x** the table in
  total (0.93x each); the boosted boss adds 2.5 extra equipment-only rolls.
- **Gear ceilings rise in steps** at 100 (Wrath of the Emperor, Inquisition), 200 (Gnome, Fireheart, ornate), 250 (lion,
  cobra, eldritch, umbral master), 300 (falcon), 400 (soul war, primal: spiritthorn/alicorn/arcanomancer/arboreal),
  500-600 (sanguine). Custom gear should sit one step below the ceiling for its level, or be cosmetic.
- **Economy-safe rewards:** cosmetics that are not sold for coins: **13 locked outfits and 21 mounts have no way to get them
  in our datapack** (section 7), achievements, titles, Moon Hunts-style marks spent in a shop, and bound
  (store-inbox) items. Avoid gold, NPC-sellable items, forge resources and anything coin-only in the store.
- **Time to level (estimate, mid assumption):** 100 in about 2 h of hunting, 200 in about 9 h, 300 in about 26 h, 400 in
  about 52 h, 500 in about 94 h (section 5).


## Method and Sources

- **Monsters:** all 1,658 `Game.createMonsterType` files parsed (health, experience, speed, Bestiary block, bosstiary,
  flags, loot, attacks, defenses, elements, immunities). Melee written as `skill`/`attack` was converted with the engine's
  formula (max = ceil(skill x attack x 0.05 + attack x 0.5)). Spawns counted from `world/otservbr-monster.xml`.
- **Item values:** "NPC value" = the highest gold price any NPC pays for the item in CipSoft's own trade data in
  `appearances.dat` (the same data `tools/npc-shops.php` synced our shops to), falling back to TibiaWiki `npcvalue`;
  coins at face value. "Market value" = TibiaWiki's `value` (a range: its midpoint; notes such as "backpack of worms"
  rejected), never below the NPC value. Expected loot per kill = sum of chance x average count x value (count uniform
  between minCount and maxCount, as `generateLootRoll` does).
- **Regular hunting monsters** = no bosstiary entry, not `rewardBoss`, not in `monster/bosses/`, experience > 0,
  attackable, spawning on the real map, not in event/trap/trainer/familiar folders: **724** types.
- **Equipment:** every items.xml entry with a body slot or weapon type (1,398 after merging same-name copies such as worn
  ring ids). Level = the moveevent/weapon `level`, else the market minimum level from appearances.dat. Forge class =
  appearances.dat upgrade classification. Sources: monster loot (regular vs boss), chest.lua rewards, quest/NPC/system
  scripts that give the id (`addItem`, reward tables, `reward_bags.lua`), CipSoft NPC sale data.
- **Bosses:** the 250 monsters with a bosstiary entry; cooldowns read from every `BossLever` config and
  `timeToFightAgain` (the default `bossDefaultTimeToFightAgain` = 20 h from config.lua when a lever sets none).


## 1. Monster Balance by Experience Band

All gold values are at loot rate x1, before stamina (no loot at 14:00 stamina and below), prey loot bonus, boosted
creature and the charm "Gut". "Max melee" and "max spell hit" are the largest single hit the file allows (before armor
and resistances). Speed is the file's base speed.

Regular hunting monsters = not a boss (no bosstiary entry, not rewardBoss, not in monster/bosses/), experience > 0, attackable, and spawning on the real map (otservbr-monster.xml), excluding event/trap/trainer/familiar folders: **724** of 1658 monster types.

### A. Combat profile (median and IQR; `/` = median / 90th percentile)

| Exp band | n | Exp | Health | Exp per HP | Max melee | Max spell hit | Raw DPS* | Armor / Def / Mitig. | Speed |
|---|---|---|---|---|---|---|---|---|---|
| <500 | 279 | 100 (40–195) | 185 (80–325) | 0.56 (0.40–0.69) | 50 / 147 | 60 / 160 | 15 / 46 | 11 / 15 / 0.45 | 88 |
| 500-1.5k | 135 | 900 (710–1.1k) | 1.2k (900–1.5k) | 0.78 (0.69–0.88) | 200 / 320 | 200 / 410 | 73 / 125 | 35 / 28 / 1.18 | 115 |
| 1.5k-3k | 98 | 2.1k (1.8k–2.4k) | 2.7k (2.0k–3.4k) | 0.79 (0.68–0.92) | 300 / 499 | 300 / 502 | 108 / 190 | 40 / 35 / 1.37 | 139 |
| 3k-5k | 55 | 4.1k (3.7k–4.5k) | 4.6k (3.8k–5.9k) | 0.84 (0.69–0.95) | 400 / 501 | 450 / 890 | 153 / 243 | 55 / 35 / 1.62 | 160 |
| 5k-8k | 82 | 6.1k (5.6k–6.9k) | 7.9k (6.5k–8.5k) | 0.85 (0.75–0.92) | 450 / 600 | 545 / 998 | 225 / 387 | 74 / 50 / 2.16 | 163 |
| 8k-12k | 18 | 10k (8.6k–11k) | 12k (9.0k–17k) | 0.78 (0.69–1.01) | 525 / 1.1k | 655 / 1.2k | 274 / 447 | 76 / 40 / 2.04 | 185 |
| 12k-20k | 34 | 16k (13k–18k) | 22k (19k–27k) | 0.66 (0.63–0.73) | 900 / 1.3k | 1.3k / 1.5k | 566 / 683 | 92 / 100 / 2.45 | 215 |
| 20k+ | 23 | 22k (21k–25k) | 30k (28k–32k) | 0.73 (0.69–0.77) | 1.1k / 1.6k | 1.7k / 1.9k | 657 / 905 | 107 / 104 / 3.13 | 205 |

*Raw DPS = sum over attacks of chance x average damage / interval, before armor, resistances and targeting: a relative threat index, not real damage taken.

### B. Bestiary and loot per kill (gold values at loot rate x1)

| Exp band | Stars (count) | Charm pts (mode) | Kills to complete (mode) | NPC value/kill | Coins/kill | NPC gold per 1,000 exp | ...spawn-weighted | Market value/kill / per 1k exp |
|---|---|---|---|---|---|---|---|---|
| <500 | 1★:26 2★:140 3★:69 | 15 | 500 | 22 (6.65–44) | 7.20 | 216 (144–327) | 249 | 36 / 402 |
| 500-1.5k | 3★:122 4★:2 | 25 | 1000 | 196 (125–303) | 47 | 220 (158–316) | 223 | 363 / 390 |
| 1.5k-3k | 3★:68 4★:21 | 25 | 1000 | 565 (299–809) | 141 | 267 (161–351) | 276 | 772 / 379 |
| 3k-5k | 3★:10 4★:41 | 50 | 2500 | 1.1k (856–1.5k) | 300 | 284 (233–388) | 269 | 1.7k / 467 |
| 5k-8k | 3★:2 4★:75 5★:3 | 50 | 2500 | 1.9k (1.3k–2.5k) | 495 | 285 (214–377) | 281 | 3.1k / 507 |
| 8k-12k | 4★:14 5★:4 | 50 | 2500 | 1.6k (740–4.4k) | 218 | 173 (75–404) | 141 | 3.2k / 334 |
| 12k-20k | 4★:9 5★:25 | 100 | 5000 | 5.2k (4.5k–9.0k) | 3.5k | 379 (341–512) | 414 | 8.2k / 529 |
| 20k+ | 4★:1 5★:16 | 100 | 5000 | 4.0k (2.6k–6.2k) | 1.1k | 186 (122–274) | 186 | 6.2k / 272 |

### C. Elemental profile (median % / share immune / share weak)

| Exp band | Physical | Fire | Earth | Energy | Ice | Holy | Death |
|---|---|---|---|---|---|---|---|
| <500 | 0% · 3% imm · 11% weak | 0% · 9% imm · 31% weak | 0% · 22% imm · 13% weak | 0% · 4% imm · 13% weak | 0% · 8% imm · 20% weak | 0% · 3% imm · 12% weak | 0% · 11% imm · 31% weak |
| 500-1.5k | 0% · 0% imm · 12% weak | 5% · 17% imm · 30% weak | 50% · 38% imm · 18% weak | 0% · 5% imm · 28% weak | 5% · 13% imm · 23% weak | 0% · 1% imm · 26% weak | 5% · 13% imm · 17% weak |
| 1.5k-3k | 0% · 0% imm · 11% weak | 15% · 16% imm · 21% weak | 35% · 28% imm · 18% weak | 5% · 4% imm · 21% weak | 5% · 13% imm · 24% weak | 0% · 0% imm · 21% weak | 10% · 3% imm · 10% weak |
| 3k-5k | 0% · 2% imm · 16% weak | 10% · 29% imm · 29% weak | 20% · 35% imm · 15% weak | 0% · 5% imm · 38% weak | 0% · 7% imm · 27% weak | 0% · 0% imm · 33% weak | 10% · 16% imm · 2% weak |
| 5k-8k | 0% · 1% imm · 15% weak | 8% · 13% imm · 15% weak | 5% · 21% imm · 18% weak | 0% · 0% imm · 33% weak | 0% · 4% imm · 32% weak | 0% · 0% imm · 44% weak | 10% · 12% imm · 13% weak |
| 8k-12k | 0% · 0% imm · 17% weak | 0% · 11% imm · 11% weak | 0% · 0% imm · 22% weak | 0% · 17% imm · 11% weak | 0% · 6% imm · 33% weak | 0% · 0% imm · 22% weak | 0% · 0% imm · 39% weak |
| 12k-20k | 0% · 0% imm · 26% weak | 0% · 6% imm · 26% weak | 0% · 6% imm · 21% weak | 0% · 6% imm · 21% weak | 0% · 6% imm · 32% weak | 0% · 15% imm · 32% weak | 0% · 3% imm · 29% weak |
| 20k+ | 0% · 0% imm · 30% weak | 0% · 0% imm · 43% weak | 0% · 0% imm · 43% weak | 0% · 0% imm · 30% weak | 0% · 0% imm · 22% weak | 0% · 0% imm · 30% weak | 0% · 4% imm · 22% weak |

### D. Representative monsters (the three most-spawned in the band)

| Exp band | Monsters |
|---|---|
| <500 | Rotworm (40 xp/65 hp, 1575 sp.); Larva (44 xp/70 hp, 1447 sp.); Ghoul (85 xp/100 hp, 1216 sp.) |
| 500-1.5k | Lizard High Guard (1.5k xp/1.8k hp, 519 sp.); Dragon (700 xp/1.0k hp, 499 sp.); Bonebeast (580 xp/515 hp, 372 sp.) |
| 1.5k-3k | Draken Warmaster (2.4k xp/4.2k hp, 521 sp.); Hellspawn (2.6k xp/3.5k hp, 399 sp.); Dragon Lord (2.1k xp/1.9k hp, 356 sp.) |
| 3k-5k | Dark Torturer (4.7k xp/7.4k hp, 391 sp.); Plaguesmith (3.8k xp/8.3k hp, 256 sp.); Draken Spellweaver (3.1k xp/5.0k hp, 246 sp.) |
| 5k-8k | Grim Reaper (5.5k xp/3.9k hp, 434 sp.); Grimeleech (7.2k xp/9.5k hp, 346 sp.); Vexclaw (6.2k xp/8.5k hp, 307 sp.) |
| 8k-12k | Spellreaper Inferniarch (8.4k xp/12k hp, 361 sp.); Hellhunter Inferniarch (8.1k xp/11k hp, 285 sp.); Hellflayer (12k xp/14k hp, 210 sp.) |
| 12k-20k | Brachiodemon (16k xp/25k hp, 136 sp.); Mould Phantom (18k xp/28k hp, 127 sp.); Infernal Demon (17k xp/32k hp, 120 sp.) |
| 20k+ | Mirror Image (27k xp/35k hp, 187 sp.); Brinebrute Inferniarch (20k xp/32k hp, 99 sp.); Mycobiontic Beetle (21k xp/30k hp, 89 sp.) |

### E. Bestiary difficulty (all non-boss bestiary monsters, spawning or not)

| Stars | n | Charm points (mode) | Kills (mode) | Exp median (IQR) | HP median |
|---|---|---|---|---|---|
| 1 | 28 | 5 | 250 | 18 (10–20) | 32 |
| 2 | 150 | 15 | 500 | 75 (45–145) | 150 |
| 3 | 296 | 25 | 1000 | 950 (489–1.7k) | 1.2k |
| 4 | 181 | 50 | 2500 | 5.5k (4.1k–7.0k) | 7.0k |
| 5 | 53 | 100 | 5000 | 19k (13k–21k) | 26k |

### F. Highest NPC gold per 1,000 exp among regular monsters with >= 500 exp (economy hot spots)

| Monster | Exp | HP | NPC value/kill | per 1k exp | Spawns |
|---|---|---|---|---|---|
| Orclops Doomhauler | 1.5k | 1.7k | 1.8k | 1.2k | 26 |
| Minotaur Cult Follower | 950 | 1.6k | 973 | 1.0k | 67 |
| Pirat Cutthroat | 1.8k | 2.6k | 1.7k | 955 | 73 |
| Lost Husher | 1.1k | 1.6k | 1.0k | 941 | 169 |
| Iks Pututu | 980 | 1.3k | 796 | 812 | 75 |
| Foam Stalker | 3.1k | 4.5k | 2.5k | 799 | 42 |
| Boogy | 950 | 1.3k | 739 | 778 | 41 |
| Arachnophobica | 4.7k | 5.0k | 3.6k | 774 | 195 |
| Ice Dragon | 2.3k | 2.5k | 1.8k | 763 | 12 |
| Sight of Surrender | 17k | 28k | 13k | 757 | 9 |
| Tremendous Tyrant | 6.1k | 12k | 4.5k | 734 | 31 |
| Two-Headed Turtle | 2.9k | 5.0k | 2.1k | 715 | 114 |
| Iks Chuka | 1.1k | 1.2k | 715 | 681 | 119 |
| Icecold Book | 13k | 21k | 8.6k | 675 | 91 |
| Afflicted Strider | 5.7k | 10k | 3.8k | 661 | 21 |


**Notes on the table**

- Bestiary classes by band (top 4): <500 Humanoid/Mammal/Human (44 have no Bestiary block: quest copies); 500-1.5k
  Undead, Humanoid, Human; 1.5k-3k Humanoid, Lycanthrope, Construct; 3k-5k Magical, Demon, Undead; 5k-8k Undead, Demon,
  Human, Magical; 8k-12k Magical, Demon; 12k-20k Magical, Undead; 20k+ Magical, Undead, Vermin. Almost all have
  Occurrence 0 (common); rare/very rare ones (Occurrence 1-3) are about 10% of each band.
- Coin share of the NPC value per kill (median): 37% (<500), 27%, 30%, 23%, 25%, 31%, **70%** (12k-20k: the 2021+
  areas such as Rotten Blood, Gnomprona and Ingol drop 30-70 platinum coins a kill), 22% (20k+).
- 20k+ exp: five Soul War creatures (Mirror Image 187 spawns, Dreadful Harvester, Malicious Soul, Spiteful Spitter, Mean
  Maw) have empty loot tables in our files, which pulls that band's loot median down; without them the median is about
  4.8k NPC gold per kill (about 230 per 1,000 exp).
- The 8k-12k band is small (18 types: Inferniarchs, Hellflayer) and split between rich and poor loot, hence the wide IQR.
- Per-monster rows: `F-work/bands-members.csv`; all monsters: `F-work/monsters.csv`.


## 2. Boss Reference

In our datapack the bosstiary class follows real Tibia's rule of thumb: **Bane** = quest or easy bosses (often no lever,
low HP), **Archfoe** = the lever bosses of quests and hunting areas (20 h cooldown is the norm), **Nemesis** = rare
spawns and raid bosses (no lever: their "cooldown" is their spawn chance) plus a few top quest finales.

250 monster types carry a bosstiary entry (221 of them reward bosses with a reward chest). Lever/cooldown configs found for 86 boss names.

| Class | n | HP median (IQR) | HP max | Exp median (IQR) | Exp per HP | Max spell hit median / p90 | Loot entries median | NPC value/kill median (IQR) | Market/kill median | Equipment entries median | Cooldown (levers) median, range | Lever level median |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| BANE | 61 | 17k (3.0k–54k) | 350k | 10k (1.8k–18k) | 0.59 | 730 / 1.5k | 11 | 2.1k (234–7.5k) | 7.2k | 3 | 10 h (10–48 h, n=5) | - |
| ARCHFOE | 105 | 150k (30k–300k) | 1,000k | 50k (10k–75k) | 0.53 | 950 / 2.5k | 29 | 17k (5.7k–54k) | 70k | 7 | 20 h (10–44 h, n=65) | 250 (n=44) |
| NEMESIS | 84 | 5.6k (566–51k) | 750k | 3.0k (434–15k) | 0.69 | 630 / 2.1k | 15 | 3.8k (365–41k) | 23k | 4 | 44 h (20–336 h, n=4) | 250 (n=4) |

**BANE examples (10th/30th/50th/70th/90th percentile by HP):**

| Boss | HP | Exp | Max spell | Loot entries | NPC value/kill | Equipment entries | Rarest equipment drop | Cooldown | Lever level / slots |
|---|---|---|---|---|---|---|---|---|---|
| Heoni | 900 | 515 | 240 | 0 | 0 | 0 |  | no lever found | - |
| Vashresamun | 4.0k | 3.0k | 750 | 11 | 328 | 4 | ancient tiara 0.3% | no lever found | - |
| Grand Commander Soeren | 17k | 12k | 1.0k | 22 | 982 | 5 | mastermind shield 0.12% | no lever found | - |
| Annihilon | 47k | 15k | 700 | 44 | 33k | 19 | skullcracker armor 0.27% | no lever found | - |
| Jaul | 90k | 30k | 2.0k | 8 | 3.5k | 8 | ornate chestplate 0.65% | no lever found | - |

**ARCHFOE examples (10th/30th/50th/70th/90th percentile by HP):**

| Boss | HP | Exp | Max spell | Loot entries | NPC value/kill | Equipment entries | Rarest equipment drop | Cooldown | Lever level / slots |
|---|---|---|---|---|---|---|---|---|---|
| Yirkas Blue Scales | 6.3k | 4.9k | 500 | 27 | 9.4k | 12 | demonrage sword 0.55% | 20 h | 250 / 0 |
| Mawhawk | 45k | 14k | 685 | 19 | 9.1k | 4 | fire sword 10% | no lever found | - |
| The Time Guardian | 150k | 50k | 2.0k | 44 | 32k | 10 | phoenix shield 0.1% | 20 h | 250 / 5 |
| The Brainstealer | 300k | 72k | 1.9k | 45 | 87k | 23 | gilded eldritch bow 0.05% | 20 h | 250 / 5 |
| Arbaziloth | 360k | 500k | - | 62 | 11k | 37 | inferniarch arbalest 0.1% | 20 h | 250 / 5 |

**NEMESIS examples (10th/30th/50th/70th/90th percentile by HP):**

| Boss | HP | Exp | Max spell | Loot entries | NPC value/kill | Equipment entries | Rarest equipment drop | Cooldown | Lever level / slots |
|---|---|---|---|---|---|---|---|---|---|
| Fleabringer | 265 | 100 | - | 3 | 28 | 0 |  | no lever found | - |
| Ocyakao | 700 | 490 | 185 | 12 | 591 | 3 | mammoth whopper 25.05% | no lever found | - |
| The Voice of Ruin | 5.5k | 3.5k | 820 | 11 | 2.9k | 2 | Zaoan shoes 3.8% | no lever found | - |
| The Welter | 25k | 11k | 660 | 20 | 1.6k | 9 | triple bolt crossbow 0.2% | no lever found | - |
| Omrafir | 322k | 50k | 10k | 32 | 21k | 6 | crystalline armor 1% | no lever found | - |

**Cooldown values across all lever/encounter scripts (hours: count):** 10 h: 9, 20 h: 65, 44 h: 7, 48 h: 2, 68 h: 1, 332 h: 1, 336 h: 1


**Lever settings found (86 boss names):** 20 h for 65 of them (the config default), 10 h for 9 (Prince Drazzak, the
three Dangerous Depths bosses, Brain Head and Cerebellum, the three Kilmaresh minis), 44-48 h for 9 (Ferumbras' Ascension
bosses, "1 day 20 hours" as their kill message says), 68 h for Bakragore, 13 days 20 hours for Ascending Ferumbras and
14 days for The Last Lore Keeper. Lever level: 250 is the usual `requiredLevel` where
one is set. File-level detail: `F-work/levers.json`, per boss: `F-work/bosses.csv`.

**How reward-chest loot scales** (`data/scripts/systems/reward_chest.lua`, `generateLootRoll`): each participant with a
score rolls the boss's whole table with every chance multiplied by
`f = n^(-1/3) x (1 + n^(-1/3))^(score / expected score)` (n = participants, +-5% noise), times `SCHEDULE_BOSS_LOOT_RATE`.
With equal scores:

| Players | Factor per player | Loot created in total (x one table) |
|---|---|---|
| 1 | 2.00 | 2.0 |
| 2 | 1.42 | 2.8 |
| 3 | 1.17 | 3.5 |
| 4 | 1.03 | 4.1 |
| 5 | 0.93 | 4.6 |
| 10 | 0.68 | 6.8 |

On top: the boosted boss (`boostedBossLootBonus = 250`) gives 2.5 extra rolls of the equipment-only part, and a
bosstiary slot gives its own bonus rolls; `unique = true` items go only to the top scorer. **A custom boss's rare item at
chance c is found by a solo player at about 2c per kill and appears about 4.6c times per 5-player kill.**

**Loot shape (medians):** Bane 11 loot lines / 3 equipment; Archfoe 29 / 7; Nemesis 15 / 4. Archfoe tables are typically
platinum/crystal coins + 5-10 gems and creature products + 5-10 equipment items at 0.05-2% + a "very rare" signature
item (gilded/umbral/cobra/inferniarch tier at 0.05-0.3%). Soul War, Primal Ordeal and Rotten Blood bosses drop a reward bag
(`reward_bags.lua`: bag you desire = soul gear, primal bag = spiritthorn/alicorn/arcanomancer/arboreal, bag you covet =
sanguine, one item picked by weight) instead of listing the gear.


## 3. Equipment Reference

### Best-in-slot steps (summary of the ceiling tables below)

| Level | What sets the ceiling (source) | Typical top numbers |
|---|---|---|
| 0-79 | Classic drops/quests without level: magic plate armor (17), demon helmet (10, Demon Helmet Quest), golden/demon legs (9), golden boots / boots of haste, great shield (38) / demon shield (35); weapons atk 45-46 at L50 (thaian sword, war hammer, guardian axe), 51 at L75 (crude umbral) | armor 17 / 10 / 9 / 4; no permanent skills; resistances 5-10% |
| 80-149 | Yalahar (L80) and Inquisition/WotE (L100) quest pieces; robe of the ice queen (12% ice, L75); weapons atk 52-53 (L95-120), first +1 skill weapons at L120; arena weapons L35/L60/L75 | +2-3 to one skill or ML, 5-12% to one element, armor 12-16 |
| 150-199 | Bigfoot Warzone jewellery (prismatic/gill, L120-150, token NPC; timed), void boots (10%, timed), book of lies (ML+4), depth/ornate pieces (L130-185), nightmare boots (ML+1) | ML+4 on an off-hand, 5-9% boots |
| 200-249 | **Fireheart cuirass (arm 18, +4)**, firemind raiment (ML+4), gnome set (helmet 11%, legs ML+2, shield 14%, L200), ornate chestplate (8% phys) | +4 skill/ML on the armor, 11-14% total resist per piece |
| 250-299 | **Lion set** (lion shield def 39 / 17%, lion amulet 10%), cobra set (L220-250), eldritch (cuirass 10% phys), umbral master weapons (+3) | +3 on weapons, 10% phys armor |
| 300-399 | **Falcon set** (plate 18 / 12% phys / shield+4, coif 13%, greaves 14% / +3, escutcheon def 40 / 22%), falcon weapons (+4) | +4 on weapons, 12-14% resist per piece |
| 400-499 | **Soul War** (bag you desire: soul weapons +5 / ML+5, soulshell 18%, soulmantle ML+4, soulshanks ML+3, soulbastion def 42) and **Primal** (spiritthorn armor 20 / 13% phys, alicorn headguard 35% total, arcanomancer regalia ML+3) | +5 on weapons, ML+4-5, up to 35% resist on a helmet |
| 500+ | **Sanguine** (bag you covet: legs 12 / +4, greaves 16%, boots ML+2, weapons L600) | the absolute ceiling |

Weapon attack barely grows after level 120 (53 → 57-58 at the very top); what grows is the skill bonus (+1 at 120-150,
+3 at 220-250, +4 at 300, +5 at 400), crit/leech stats, augments and imbuement slots. For bows and crossbows the attack
column is the weapon's own bonus (the ammunition carries the damage), so compare their skill bonus instead. Charged and
timed items (glooth weapons, ice rapier, stone skin amulet 80/80%, might ring 20% all, plasma collars/rings, prismatic
and gill jewellery) are left out of the ceilings because they wear out; they are the reference for consumable rewards.

These are base item stats. On top come imbuements (up to 3 slots: life/mana leech, crit, skill, element protection),
forge tiers (class 4 items reach tier 10; most 250+ gear is class 4), the Wheel of Destiny and charms, so custom items
should compare against the base stats here.

### Equipment counts by required level band and slot (deduplicated by name; items with no source found included)

| Slot | 0 | 50 | 100 | 150 | 200 | 250 | 300 | 400+ | of which no source found |
|---|---|---|---|---|---|---|---|---|---|
| helmet | 95 | 6 | 4 | 6 | 5 | 7 | 7 | 5 | 24 |
| armor | 62 | 29 | 13 | 6 | 31 | 11 | 7 | 6 | 22 |
| legs | 32 | 4 | 3 | 5 | 4 | 8 | 4 | 6 | 9 |
| boots | 27 | 8 | 3 | 7 | 2 | 9 | 1 | 5 | 7 |
| shield | 67 | 1 | 8 | 5 | 3 | 3 | 2 | 1 | 22 |
| spellbook | 4 | 6 | 1 | 4 | 3 | 1 | 2 | 2 | 1 |
| amulet | 53 | 11 | 3 | 12 | 10 | 1 | 0 | 0 | 17 |
| ring | 35 | 1 | 7 | 0 | 5 | 0 | 0 | 10 | 12 |
| quiver | 3 | 0 | 0 | 1 | 1 | 2 | 0 | 1 | 0 |
| sword | 98 | 28 | 8 | 1 | 5 | 7 | 12 | 6 | 35 |
| axe | 86 | 34 | 6 | 3 | 3 | 5 | 12 | 5 | 29 |
| club | 96 | 36 | 8 | 2 | 5 | 5 | 12 | 6 | 34 |
| distance | 39 | 16 | 8 | 2 | 4 | 6 | 12 | 6 | 17 |
| wand | 24 | 2 | 1 | 1 | 2 | 4 | 6 | 3 | 10 |
| rod | 20 | 3 | 0 | 3 | 3 | 4 | 6 | 3 | 6 |
| fist | 9 | 4 | 3 | 1 | 1 | 5 | 7 | 3 | 11 |

#### Where gear comes from, by level band (share of items in the band)

| Band | Items | Regular drop | Boss drop/bag only | Quest chest | Other script | NPC only | None found |
|---|---|---|---|---|---|---|---|
| 0 | 750 | 30% | 8% | 15% | 5% | 22% | 20% |
| 50 | 189 | 43% | 28% | 8% | 3% | 0% | 17% |
| 100 | 76 | 14% | 53% | 7% | 8% | 0% | 18% |
| 150 | 59 | 7% | 64% | 0% | 24% | 0% | 5% |
| 200 | 87 | 0% | 49% | 0% | 6% | 40% | 5% |
| 250 | 78 | 0% | 88% | 0% | 0% | 0% | 12% |
| 300 | 90 | 0% | 53% | 0% | 1% | 0% | 46% |
| 400+ | 68 | 0% | 90% | 0% | 6% | 0% | 4% |

### Best-in-slot ceilings (usable at level T = required level <= T; only items with a known source; charged/timed items such as stone skin amulet, might ring, power ring excluded)

Each cell: best value, the item, its level. Resist = sum of positive elemental+physical protection %. Imbue = imbuement slots; Tier = forge upgrade classification (0 = cannot be forged).

#### Helmet

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 10 demon helmet | - | 1 wood cape | 2 cobra crown | 5% Zaoan helmet | 5% Zaoan helmet | 5% cobra crown | 2 ancient tiara | 4 Ferumbras' hat |
| 50 | 10 demon helmet | - | 2 jade conical hat (L35) | 2 cobra crown | 5% Zaoan helmet | 5% Zaoan helmet | 5% cobra crown | 2 ancient tiara | 4 Ferumbras' hat |
| 100 | 10 demon helmet | - | 2 jade conical hat (L35) | 2 cobra crown | 5% Zaoan helmet | 5% Zaoan helmet | 5% cobra crown | 2 ancient tiara | 4 Ferumbras' hat |
| 150 | 10 demon helmet | - | 2 jade conical hat (L35) | 2 cobra crown | 6% gill gugel (L150) | 5% Zaoan helmet | 6% gill gugel (L150) | 2 ancient tiara | 4 Ferumbras' hat |
| 200 | 10 demon helmet | - | 2 jade conical hat (L35) | 2 cobra crown | 11% gnome helmet (L200) | 5% Zaoan helmet | 8% gnome helmet (L200) | 2 ancient tiara | 4 Ferumbras' hat |
| 250 | 10 demon helmet | - | 2 jade conical hat (L35) | 2 cobra crown | 11% gnome helmet (L200) | 5% Zaoan helmet | 8% gnome helmet (L200) | 2 ancient tiara | 4 Ferumbras' hat |
| 300 | 10 demon helmet | - | 2 jade conical hat (L35) | 2 cobra crown | 13% falcon coif (L300) | 5% Zaoan helmet | 10% falcon coif (L300) | 2 ancient tiara | 4 Ferumbras' hat |
| 400 | 12 spiritthorn helmet (L400) | - | 3 spiritthorn helmet (L400) | 3 arcanomancer regalia (L400) | 35% alicorn headguard (L400) | 6% spiritthorn helmet (L400) | 10% falcon coif (L300) | 2 ancient tiara | 4 Ferumbras' hat |
| any | 12 spiritthorn helmet (L400) | - | 3 spiritthorn helmet (L400) | 3 arcanomancer regalia (L400) | 35% alicorn headguard (L400) | 6% spiritthorn helmet (L400) | 10% falcon coif (L300) | 2 ancient tiara | 4 Ferumbras' hat |

#### Armor

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 17 magic plate armor | - | 2 paladin armor | 1 spirit cloak | 5% dwarven armor | 5% dwarven armor | 5% summer dress | 3 elven mail | 3 dwarven armor |
| 50 | 17 magic plate armor | - | 2 paladin armor | 1 spirit cloak | 10% fur armor (L50) | 5% dwarven armor | 8% terra mantle (L50) | 3 elven mail | 3 dwarven armor |
| 100 | 17 magic plate armor | - | 3 royal draken mail (L100) | 2 royal scale robe (L100) | 12% robe of the ice queen (L75) | 5% dwarven armor | 12% robe of the ice queen (L75) | 3 elven mail | 4 dark lord's cape (L65) |
| 150 | 17 magic plate armor | - | 3 royal draken mail (L100) | 2 royal scale robe (L100) | 12% robe of the ice queen (L75) | 5% dwarven armor | 12% robe of the ice queen (L75) | 3 elven mail | 4 dark lord's cape (L65) |
| 200 | 18 Fireheart cuirass (L200) | - | 4 Fireheart cuirass (L200) | 4 firemind raiment (L200) | 12% robe of the ice queen (L75) | 8% ornate chestplate (L200) | 12% robe of the ice queen (L75) | 3 elven mail | 4 dark lord's cape (L65) |
| 250 | 18 Fireheart cuirass (L200) | - | 4 Fireheart cuirass (L200) | 4 firemind raiment (L200) | 12% robe of the ice queen (L75) | 10% eldritch cuirass (L250) | 12% robe of the ice queen (L75) | 3 elven mail | 4 dark lord's cape (L65) |
| 300 | 18 Fireheart cuirass (L200) | - | 4 Fireheart cuirass (L200) | 4 firemind raiment (L200) | 12% robe of the ice queen (L75) | 12% falcon plate (L300) | 12% robe of the ice queen (L75) | 3 elven mail | 4 dark lord's cape (L65) |
| 400 | 20 spiritthorn armor (L400) | - | 4 Fireheart cuirass (L200) | 4 firemind raiment (L200) | 18% soulshell (L400) | 13% spiritthorn armor (L400) | 15% soulshell (L400) | 3 elven mail | 4 dark lord's cape (L65) |
| any | 20 spiritthorn armor (L400) | - | 4 Fireheart cuirass (L200) | 4 firemind raiment (L200) | 18% soulshell (L400) | 13% spiritthorn armor (L400) | 15% soulshell (L400) | 3 elven mail | 4 dark lord's cape (L65) |

#### Legs

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 9 golden legs | - | - | - | 8% icy culottes | 3% dwarven legs | 8% icy culottes | - | 4 demon legs |
| 50 | 9 golden legs | - | 1 legs of enlightenment (L40) | - | 8% icy culottes | 3% dwarven legs | 8% icy culottes | - | 4 demon legs |
| 100 | 9 golden legs | - | 2 yalahari leg piece (L80) | - | 8% icy culottes | 3% dwarven legs | 8% icy culottes | - | 4 demon legs |
| 150 | 9 golden legs | - | 2 yalahari leg piece (L80) | 1 gill legs (L150) | 8% icy culottes | 4% exotic legs (L130) | 8% icy culottes | - | 4 demon legs |
| 200 | 9 golden legs | - | 2 yalahari leg piece (L80) | 2 gnome legs (L200) | 8% icy culottes | 5% ornate legs (L185) | 8% icy culottes | - | 4 demon legs |
| 250 | 9 golden legs | - | 2 yalahari leg piece (L80) | 2 gnome legs (L200) | 9% eldritch breeches (L250) | 5% ornate legs (L185) | 8% icy culottes | 1 jade legs (L210) | 4 demon legs |
| 300 | 10 falcon greaves (L300) | - | 3 falcon greaves (L300) | 2 gnome legs (L200) | 14% falcon greaves (L300) | 7% falcon greaves (L300) | 8% icy culottes | 1 jade legs (L210) | 4 demon legs |
| 400 | 10 falcon greaves (L300) | - | 3 falcon greaves (L300) | 3 soulshanks (L400) | 14% falcon greaves (L300) | 7% falcon greaves (L300) | 10% soulshanks (L400) | 1 jade legs (L210) | 4 demon legs |
| any | 12 sanguine legs (L500) | - | 4 sanguine legs (L500) | 3 soulshanks (L400) | 16% sanguine greaves (L500) | 9% sanguine legs (L500) | 10% soulshanks (L400) | 1 jade legs (L210) | 4 demon legs |

#### Boots

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 4 golden boots | - | - | - | - | - | - | 1 boots of haste | 4 patched boots |
| 50 | 4 golden boots | - | 1 boots of enlightenment (L8) | - | 5% terra boots (L35) | 1% metal spats (L50) | 5% terra boots (L35) | 1 boots of haste | 4 patched boots |
| 100 | 4 golden boots | - | 2 yalahari footwraps (L80) | - | 9% yalahari footwraps (L80) | 3% yalahari footwraps (L80) | 6% yalahari footwraps (L80) | 1 boots of haste | 4 patched boots |
| 150 | 4 golden boots | - | 2 yalahari footwraps (L80) | 1 pair of nightmare boots (L140) | 9% yalahari footwraps (L80) | 5% depth calcei (L150) | 6% yalahari footwraps (L80) | 1 boots of haste | 4 patched boots |
| 200 | 4 golden boots | - | 2 yalahari footwraps (L80) | 1 pair of nightmare boots (L140) | 9% yalahari footwraps (L80) | 5% depth calcei (L150) | 8% pair of dreamwalkers (L180) | 1 boots of haste | 4 patched boots |
| 250 | 4 golden boots | - | 2 yalahari footwraps (L80) | 1 pair of nightmare boots (L140) | 9% yalahari footwraps (L80) | 6% cobra boots (L220) | 8% pair of dreamwalkers (L180) | 1 boots of haste | 4 patched boots |
| 300 | 4 golden boots | - | 2 yalahari footwraps (L80) | 1 pair of nightmare boots (L140) | 10% frostflower boots (L270) | 6% cobra boots (L220) | 8% pair of dreamwalkers (L180) | 1 boots of haste | 4 patched boots |
| 400 | 4 golden boots | - | 3 soulsoles (L400) | 1 pair of nightmare boots (L140) | 12% pair of soulwalkers (L400) | 7% pair of soulwalkers (L400) | 8% pair of dreamwalkers (L180) | 1 boots of haste | 4 patched boots |
| any | 4 golden boots | - | 3 soulsoles (L400) | 2 sanguine boots (L500) | 12% pair of soulwalkers (L400) | 7% pair of soulwalkers (L400) | 8% pair of dreamwalkers (L180) | 1 boots of haste | 4 patched boots |

#### Shield

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | - | 38 great shield | - | - | - | - | - | 1 steel shield | - |
| 50 | - | 38 great shield | - | - | - | - | - | 1 steel shield | - |
| 100 | - | 38 great shield | 3 shield of corruption (L80) | 3 snake god's wristguard (L100) | - | - | - | 1 steel shield | - |
| 150 | - | 38 great shield | 3 shield of corruption (L80) | 4 book of lies (L150) | 5% ornate shield (L130) | 5% ornate shield (L130) | - | 1 steel shield | - |
| 200 | - | 38 great shield | 3 shield of corruption (L80) | 4 book of lies (L150) | 14% gnome shield (L200) | 6% gnome shield (L200) | 8% gnome shield (L200) | 1 steel shield | - |
| 250 | - | 39 lion shield (L250) | 3 shield of corruption (L80) | 4 book of lies (L150) | 17% lion shield (L250) | 7% lion shield (L250) | 10% lion shield (L250) | 1 steel shield | - |
| 300 | - | 40 falcon escutcheon (L300) | 3 shield of corruption (L80) | 4 book of lies (L150) | 22% falcon escutcheon (L300) | 7% lion shield (L250) | 15% falcon escutcheon (L300) | 1 steel shield | - |
| 400 | - | 42 soulbastion (L400) | 3 shield of corruption (L80) | 4 book of lies (L150) | 22% falcon escutcheon (L300) | 10% soulbastion (L400) | 15% falcon escutcheon (L300) | 1 steel shield | - |
| any | - | 42 soulbastion (L400) | 3 shield of corruption (L80) | 4 book of lies (L150) | 22% falcon escutcheon (L300) | 10% soulbastion (L400) | 15% falcon escutcheon (L300) | 1 steel shield | - |

#### Spellbook

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | - | 14 spellbook | - | - | - | - | - | 1 spellbook | - |
| 50 | - | 22 spellbook of warding (L40) | - | 2 spellbook of mind control (L50) | - | - | - | 1 spellbook | - |
| 100 | - | 22 spellbook of warding (L40) | - | 3 spellscroll of prophecies (L70) | 8% crude umbral spellbook (L75) | - | 5% wooden spellbook (L80) | 1 spellbook | - |
| 150 | - | 22 spellbook of warding (L40) | - | 4 spellbook of ancient arcana (L150) | 12% umbral spellbook (L150) | - | 5% wooden spellbook (L80) | 1 spellbook | - |
| 200 | - | 26 shoulder plate (L180) | - | 4 spellbook of ancient arcana (L150) | 12% umbral spellbook (L150) | 2% shoulder plate (L180) | 6% shoulder plate (L180) | 1 spellbook | - |
| 250 | - | 26 shoulder plate (L180) | - | 4 spellbook of ancient arcana (L150) | 20% umbral master spellbook (L250) | 3% lion spellbook (L220) | 7% lion spellbook (L220) | 1 spellbook | - |
| 300 | - | 26 shoulder plate (L180) | - | 4 spellbook of ancient arcana (L150) | 20% umbral master spellbook (L250) | 3% lion spellbook (L220) | 7% lion spellbook (L220) | 1 spellbook | - |
| 400 | - | 26 shoulder plate (L180) | - | 5 arcanomancer folio (L400) | 20% umbral master spellbook (L250) | 4% arboreal tome (L400) | 8% arcanomancer folio (L400) | 1 spellbook | - |
| any | - | 26 shoulder plate (L180) | - | 5 arcanomancer folio (L400) | 20% umbral master spellbook (L250) | 4% arboreal tome (L400) | 8% arcanomancer folio (L400) | 1 spellbook | - |

#### Amulet

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 2 platinum amulet | - | - | - | 8% Koshei's ancient amulet | - | 8% Koshei's ancient amulet | - | - |
| 50 | 2 platinum amulet | - | 1 harmony amulet (L8) | - | 8% Koshei's ancient amulet | - | 8% Koshei's ancient amulet | - | - |
| 100 | 3 gearwheel chain (L75) | - | 1 harmony amulet (L8) | - | 8% Koshei's ancient amulet | - | 8% Koshei's ancient amulet | - | - |
| 150 | 3 gearwheel chain (L75) | - | 1 harmony amulet (L8) | - | 8% Koshei's ancient amulet | - | 8% Koshei's ancient amulet | - | - |
| 200 | 3 gearwheel chain (L75) | - | 1 harmony amulet (L8) | - | 9% exotic amulet (L180) | 4% exotic amulet (L180) | 8% Koshei's ancient amulet | - | - |
| 250 | 4 cobra amulet (L250) | - | 1 harmony amulet (L8) | - | 10% lion amulet (L230) | 4% exotic amulet (L180) | 9% cobra amulet (L250) | - | - |
| 300 | 4 cobra amulet (L250) | - | 1 harmony amulet (L8) | - | 10% lion amulet (L230) | 4% exotic amulet (L180) | 9% cobra amulet (L250) | - | - |
| 400 | 4 cobra amulet (L250) | - | 1 harmony amulet (L8) | - | 10% lion amulet (L230) | 4% exotic amulet (L180) | 9% cobra amulet (L250) | - | - |
| any | 4 cobra amulet (L250) | - | 1 harmony amulet (L8) | - | 10% lion amulet (L230) | 4% exotic amulet (L180) | 9% cobra amulet (L250) | - | - |

#### Ring

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 1 horn | - | - | - | - | - | - | - | - |
| 50 | 2 butterfly ring (L50) | - | - | - | 3% butterfly ring (L50) | - | 3% butterfly ring (L50) | - | - |
| 100 | 2 butterfly ring (L50) | - | - | - | 3% butterfly ring (L50) | - | 3% butterfly ring (L50) | - | - |
| 150 | 2 butterfly ring (L50) | - | - | - | 3% butterfly ring (L50) | - | 3% butterfly ring (L50) | - | - |
| 200 | 2 butterfly ring (L50) | - | - | - | 3% butterfly ring (L50) | - | 3% butterfly ring (L50) | - | - |
| 250 | 2 butterfly ring (L50) | - | - | - | 3% butterfly ring (L50) | - | 3% butterfly ring (L50) | - | - |
| 300 | 2 butterfly ring (L50) | - | - | - | 3% butterfly ring (L50) | - | 3% butterfly ring (L50) | - | - |
| 400 | 2 butterfly ring (L50) | - | - | - | 18% spiritthorn ring (L400) | 2% spiritthorn ring (L400) | 4% spiritthorn ring (L400) | - | - |
| any | 2 butterfly ring (L50) | - | - | - | 18% spiritthorn ring (L400) | 2% spiritthorn ring (L400) | 4% spiritthorn ring (L400) | - | - |

#### Quiver

| T | Armor | Defense | Best skill | ML | Resist total | Phys % | Best single elem % | Imbue | Tier |
|---|---|---|---|---|---|---|---|---|---|
| 0 | - | - | - | - | - | - | - | - | - |
| 50 | - | - | - | - | - | - | - | - | - |
| 100 | - | - | - | - | - | - | - | - | - |
| 150 | - | - | - | - | - | - | - | - | - |
| 200 | - | - | - | - | 2% candy-coated quiver (L200) | - | 2% candy-coated quiver (L200) | - | - |
| 250 | - | - | - | - | 2% candy-coated quiver (L200) | - | 2% candy-coated quiver (L200) | - | - |
| 300 | - | - | - | - | 2% candy-coated quiver (L200) | - | 2% candy-coated quiver (L200) | - | - |
| 400 | - | - | - | 1 alicorn quiver (L400) | 2% candy-coated quiver (L200) | - | 2% candy-coated quiver (L200) | - | - |
| any | - | - | - | 1 alicorn quiver (L400) | 2% candy-coated quiver (L200) | - | 2% candy-coated quiver (L200) | - | - |

#### Sword

| T | Attack (phys+elem) | Defense | Best skill | ML | Imbue | Tier |
|---|---|---|---|---|---|---|
| 0 | 26 serpent sword | 23 broadsword | - | - | 3 broadsword | 3 Ron the Ripper's sabre |
| 50 | 45 thaian sword (L50) | 30 bright sword (L30) | - | - | 3 broadsword | 3 Ron the Ripper's sabre |
| 100 | 51 crude umbral slayer (L75) | 38 avenger (L75) | - | - | 3 broadsword | 3 Ron the Ripper's sabre |
| 150 | 53 warlord sword (L120) | 38 avenger (L75) | 1 shiny blade (L120) | - | 3 broadsword | 4 warlord sword (L120) |
| 200 | 53 warlord sword (L120) | 38 avenger (L75) | 1 shiny blade (L120) | - | 3 broadsword | 4 warlord sword (L120) |
| 250 | 56 tagralt blade (L250) | 38 avenger (L75) | 3 cobra sword (L220) | - | 3 broadsword | 4 warlord sword (L120) |
| 300 | 56 tagralt blade (L250) | 38 avenger (L75) | 4 falcon longsword (L300) | - | 3 broadsword | 4 warlord sword (L120) |
| 400 | 57 soulshredder (L400) | 38 avenger (L75) | 5 soulcutter (L400) | - | 3 broadsword | 4 warlord sword (L120) |
| any | 58 sanguine razor (L600) | 38 avenger (L75) | 5 soulcutter (L400) | - | 3 broadsword | 4 warlord sword (L120) |

#### Axe

| T | Attack (phys+elem) | Defense | Best skill | ML | Imbue | Tier |
|---|---|---|---|---|---|---|
| 0 | 28 ripper lance | 12 orcish axe | - | - | - | 2 golden sickle |
| 50 | 46 guardian axe (L50) | 30 titan axe (L40) | - | - | 3 Zaoan halberd (L25) | 3 twin axe (L50) |
| 100 | 52 great axe (L95) | 30 titan axe (L40) | - | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |
| 150 | 53 demonwing axe (L120) | 31 plague bite (L150) | 2 throwing axe (L150) | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |
| 200 | 54 phantasmal axe (L180) | 32 phantasmal axe (L180) | 2 throwing axe (L150) | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |
| 250 | 54 phantasmal axe (L180) | 34 umbral master chopper (L250) | 3 umbral master chopper (L250) | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |
| 300 | 57 falcon battleaxe (L300) | 34 umbral master chopper (L250) | 4 falcon battleaxe (L300) | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |
| 400 | 57 falcon battleaxe (L300) | 34 umbral master chopper (L250) | 5 soulbiter (L400) | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |
| any | 58 sanguine battleaxe (L600) | 35 sanguine battleaxe (L600) | 5 soulbiter (L400) | - | 3 Zaoan halberd (L25) | 4 ravenwing (L65) |

#### Club

| T | Attack (phys+elem) | Defense | Best skill | ML | Imbue | Tier |
|---|---|---|---|---|---|---|
| 0 | 25 morning star | 25 staff | - | - | - | 2 banana staff |
| 50 | 45 war hammer (L50) | 30 silver mace (L45) | - | - | 3 lunar staff (L30) | 3 silver mace (L45) |
| 100 | 51 crude umbral hammer (L75) | 40 rotten demonbone (L80) | - | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |
| 150 | 53 umbral hammer (L120) | 40 rotten demonbone (L80) | 1 mycological mace (L120) | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |
| 200 | 53 umbral hammer (L120) | 40 rotten demonbone (L80) | 1 mycological mace (L120) | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |
| 250 | 57 resizer (L230) | 40 rotten demonbone (L80) | 3 umbral master hammer (L250) | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |
| 300 | 57 resizer (L230) | 40 rotten demonbone (L80) | 4 inferniarch warhammer (L300) | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |
| 400 | 57 resizer (L230) | 40 rotten demonbone (L80) | 5 soulcrusher (L400) | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |
| any | 58 sanguine bludgeon (L600) | 40 rotten demonbone (L80) | 5 soulcrusher (L400) | - | 3 lunar staff (L30) | 4 one hit wonder (L70) |

#### Distance

| T | Attack (phys+elem) | Defense | Best skill | ML | Imbue | Tier |
|---|---|---|---|---|---|---|
| 0 | 30 throwing star | - | - | - | 3 crossbow | 2 elvish bow |
| 50 | 35 royal spear (L25) | - | - | - | 3 crossbow | 2 elvish bow |
| 100 | 65 assassin star (L80) | - | - | - | 3 crossbow | 4 chain bolter (L60) |
| 150 | 66 royal star (L120) | - | 1 jungle bow (L150) | - | 3 crossbow | 4 chain bolter (L60) |
| 200 | 66 royal star (L120) | - | 1 jungle bow (L150) | - | 3 crossbow | 4 chain bolter (L60) |
| 250 | 66 royal star (L120) | - | 3 umbral master bow (L250) | - | 3 crossbow | 4 chain bolter (L60) |
| 300 | 66 royal star (L120) | - | 3 umbral master bow (L250) | - | 3 crossbow | 4 chain bolter (L60) |
| 400 | 66 royal star (L120) | - | 4 soulbleeder (L400) | - | 3 crossbow | 4 chain bolter (L60) |
| any | 66 royal star (L120) | - | 4 soulbleeder (L400) | - | 3 crossbow | 4 chain bolter (L60) |

#### Wand

| T | Avg damage | ML | Resist total | Imbue | Tier |
|---|---|---|---|---|---|
| 0 | - | - | - | - | 1 plain mayhem wand |
| 50 | 65 wand of inferno (L33) | - | - | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| 100 | 85 wand of defiance (L65) | 1 wand of defiance (L65) | - | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| 150 | 90 jungle wand (L150) | 1 wand of defiance (L65) | 3% jungle wand (L150) | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| 200 | 95 wand of destruction (L200) | 1 wand of defiance (L65) | 3% jungle wand (L150) | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| 250 | 105 naga wand (L250) | 2 lion wand (L220) | 4% eldritch wand (L250) | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| 300 | 105 naga wand (L250) | 3 falcon wand (L300) | 8% falcon wand (L300) | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| 400 | 110 soultainter (L400) | 5 soultainter (L400) | 12% soultainter (L400) | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |
| any | 119 sanguine coil (L600) | 5 soultainter (L400) | 12% soultainter (L400) | 2 wand of dragonbreath (L13) | 4 wand of dimensions (L37) |

#### Rod

| T | Avg damage | ML | Resist total | Imbue | Tier |
|---|---|---|---|---|---|
| 0 | - | - | - | - | 1 plain mayhem rod |
| 50 | 65 hailstorm rod (L33) | - | - | 2 northwind rod (L22) | 2 ogre scepta (L37) |
| 100 | 85 muck rod (L65) | 1 muck rod (L65) | - | 2 northwind rod (L22) | 2 ogre scepta (L37) |
| 150 | 90 jungle rod (L150) | 1 muck rod (L65) | 3% jungle rod (L150) | 2 northwind rod (L22) | 4 jungle rod (L150) |
| 200 | 98 energized limb (L180) | 2 deepling ceremonial dagger (L180) | 10% energized limb (L180) | 2 northwind rod (L22) | 4 jungle rod (L150) |
| 250 | 100 deepling fork (L230) | 2 deepling ceremonial dagger (L180) | 10% energized limb (L180) | 2 northwind rod (L22) | 4 jungle rod (L150) |
| 300 | 100 deepling fork (L230) | 3 falcon rod (L300) | 10% energized limb (L180) | 2 northwind rod (L22) | 4 jungle rod (L150) |
| 400 | 108 soulhexer (L400) | 5 soulhexer (L400) | 12% soulhexer (L400) | 2 northwind rod (L22) | 4 jungle rod (L150) |
| any | 112 sanguine rod (L600) | 5 soulhexer (L400) | 12% soulhexer (L400) | 2 northwind rod (L22) | 4 jungle rod (L150) |

#### Fist

| T | Attack (phys+elem) | Defense | Best skill | ML | Imbue | Tier |
|---|---|---|---|---|---|---|
| 0 | 18 jo staff | 12 jo staff | 1 jo staff | - | - | 1 jo staff |
| 50 | 34 nunchaku of enlightenment (L50) | 15 drachaku (L40) | 1 jo staff | - | 2 pair of iron fists (L10) | 2 pair of iron fists (L10) |
| 100 | 42 sai of enlightenment (L100) | 16 sais (L60) | 1 jo staff | - | 2 pair of iron fists (L10) | 2 pair of iron fists (L10) |
| 150 | 42 sai of enlightenment (L100) | 18 depth claws (L135) | 2 depth claws (L135) | 1 depth claws (L135) | 2 pair of iron fists (L10) | 4 depth claws (L135) |
| 200 | 42 sai of enlightenment (L100) | 18 depth claws (L135) | 2 depth claws (L135) | 1 depth claws (L135) | 3 nunchaku of destruction (L200) | 4 depth claws (L135) |
| 250 | 44 cobra bo (L250) | 20 cobra bo (L250) | 4 cobra bo (L250) | 2 eldritch crescent moon spade (L250) | 3 nunchaku of destruction (L200) | 4 depth claws (L135) |
| 300 | 45 lion claws (L270) | 21 naga katar (L300) | 4 cobra bo (L250) | 2 eldritch crescent moon spade (L250) | 3 nunchaku of destruction (L200) | 4 depth claws (L135) |
| 400 | 46 amber kusarigama (L330) | 21 naga katar (L300) | 5 amber kusarigama (L330) | 2 eldritch crescent moon spade (L250) | 3 nunchaku of destruction (L200) | 4 depth claws (L135) |
| any | 47 sanguine claws (L600) | 21 naga katar (L300) | 5 amber kusarigama (L330) | 2 eldritch crescent moon spade (L250) | 3 nunchaku of destruction (L200) | 4 depth claws (L135) |


**Forge class and imbuement slots by level band** (items with a known source):

| Band | Items | Class 0 | Class 1 | Class 2 | Class 3 | Class 4 | 0 imbue slots | 1 | 2 | 3 |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 601 | 160 | 289 | 128 | 15 | 9 | 463 | 55 | 65 | 18 |
| 50 | 156 | 24 | 4 | 101 | 15 | 12 | 86 | 15 | 33 | 22 |
| 100 | 63 | 22 | 1 | 11 | 20 | 9 | 34 | 19 | 5 | 5 |
| 150 | 56 | 23 | 1 | 8 | 13 | 11 | 28 | 17 | 10 | 1 |
| 200 | 83 | 20 | 0 | 36 | 19 | 8 | 40 | 14 | 22 | 7 |
| 250 | 69 | 7 | 0 | 1 | 2 | 59 | 9 | 15 | 41 | 4 |
| 300 | 49 | 4 | 0 | 0 | 0 | 45 | 4 | 8 | 33 | 4 |
| 400+ | 65 | 14 | 0 | 0 | 0 | 51 | 16 | 8 | 25 | 16 |

**Items in items.xml with no source in our datapack** (examples; they exist in the client and real Tibia, but no monster,
chest, script or NPC gives them here): the Norcferatu set (L230-270), amber weapons (L330), the rending/draining/siphoning
Inferniarch weapon variants (L300-330), ring of ending, amulet of theurgy (uncharged id), merudri brooch, umbral master
katar, Genesis serenity armor/legs (L800). Full list: `srcKind = none` in `F-work/equipment.csv`. Reusing any of these as
a custom reward means introducing real Tibia gear through a new path: check it against the ceilings first.

**Value notes:** most quest-only gear has no NPC buyer (Inquisition, Yalahar, WotE armors, firewalker boots: NPC value 0),
so it adds no gold to the game; classic drop gear does (demon helmet 40k, demon shield 30k, steel boots 30k, dragon scale
mail 40k, nightmare blade 35k). Any custom reward that reuses an existing item id inherits that NPC price and market
demand from `appearances.dat`.


## 4. Quest Reward Reference (real Tibia quests in our datapack)

22 quests sampled from `startup/tables/chest.lua` (341 reward chests in 129 groups) and the quest scripts. "Level" is
the usual level to do the quest in real Tibia (approximate; a level door where our data names one). Values: NPC = what
NPCs pay (gold that enters the game), market = TibiaWiki price; sums cover every chest of the quest, so for
"choose one" quests the real take is one of the listed options.

| Quest | Level (approx.) | Rewards in our datapack | Gold and value | Cosmetics / achievements |
|---|---|---|---|---|
| Thieves Guild | 40 | quest items + choose one: modified crossbow (L45), assassin dagger (L40, atk 40), spellbook of warding (L40, def 22, ML+1) | NPC 38k (sum) | - |
| The New Frontier | 30-60 | berserk, mastermind and bullseye potions, 2 gold ingots, piggy bank, 2 Tomes of Knowledge | NPC 12k | Warmaster outfit; Champion of Chazorai |
| Paradox Tower | 30-50 | four reward chests (real Tibia: pick one): phoenix egg, 100 platinum coins, 32 talons, wand of cosmic energy (L26) | 10k gold option; NPC 22k sum | - |
| Black Knight | 50-60 | crown armor (arm 13), crown shield (def 32) | NPC 20k | - |
| Behemoth | 60-80 | guardian halberd (L55, atk 46), demon shield, golden armor (arm 14), 3 small diamonds, 4 small sapphires, crystal ring, life ring, platinum amulet | NPC 66k | - |
| Queen of the Banshees | 60 (level door) | stone skin amulet, stealth ring (+ other seal chests) | NPC 0.7k, market 26k | - |
| Koshei the Deathless | 60 | blue legs (arm 8), 100 platinum + 100 gold, amulet pieces (Koshei's ancient amulet, 8% death) | 10.1k gold; NPC 25k | - |
| Dreamer's Challenge | 60 | small items, 3 small diamonds, certificates | NPC 1k | Nightmare / Brotherhood outfits (scripts) |
| Svargrond Arena: Greenhorn / Scrapper / Warlord | 30 / 60 / 80 (weapons L35 / L60 / L75) | choose one weapon per tier (atk 42 / 44 / 47, 2-3 imbue slots) + candy, dolls, ammo, rune emblems, potions | NPC sums 18k / 115k / 161k (one weapon each) | arena achievements, trophies |
| Demon Helmet | 80-100 (demons) | demon helmet (arm 10), steel boots (arm 3), demon shield (def 35): all three | NPC 100k | - |
| In Service of Yalahar | 80 | choose one: Yalahari armor (L80, arm 16), mask (ML+2), leg piece (dist+2), footwraps (fist+2) | NPC 0 (no NPC buyer) | Yalahari outfit/addons (NPC) |
| Pits of Inferno | 80-100 | 100 platinum, runes, soul orbs, pearls, soft boots, frozen starlight, choose one of arcane staff / avenger / arbalest (L75) | 11k gold; NPC 205k sum | Fountain of Life |
| Annihilator | 100 (level door) | choose one: demon armor (arm 16), magic sword (L80, atk 48), stonecutter axe (L90, atk 50), annihilation bear | NPC ~0 (no NPC buyers) | - |
| Hidden City of Beregar | 60-130 | firewalker boots (L130, timed), 13 platinum, gems, potions | 1.3k gold; NPC 6.9k | - |
| Wrath of the Emperor | 100-150 | **10 crystal + 100 platinum coins (110k gold)**, gems, 2 backpacks; choose one L100 piece: merudri scale mail (fist+2), royal scale robe (ML+2), royal draken mail (shield+3), elite draken helmet (dist+1) | 110k gold; NPC 145k sum | Wayfarer outfit |
| The Inquisition | 100+ | choose one of 9: robe of the underworld (L100, 12% res), spellbook of dark mysteries (ML+3), fireborn giant armor (sword+2), master archer's armor (dist+3), royal crossbow (L130), hellforged axe, obsidian truncheon, emerald sword, warsinger bow | NPC 0; market 300k-950k | Demon Hunter outfit + both addons; Master of the Nexus |
| Bigfoot's Burden (3 Warzones) | 90-150 | each: random boss trophy part, gill necklace / prismatic necklace / prismatic ring (L120-150, timed), mucus plug, **3 / 4 / 5 crystal coins**, crystal shards, 2 major crystalline tokens | 30k / 40k / 50k gold + shards (1.5k NPC each) | 2 achievements per warzone; miniature house |
| The First Dragon | 200+ | porcelain mask (again every 5 days), backpack of 16 creature products + 3 gold tokens, 3 colourful feathers | mostly market value | Treasure Hunter |
| Ferumbras' Ascension | 250+ | 10 crystal coins (100k), 4 rift tapestries, 4 folded rift carpets, Ferumbras' teddy, 5 silver tokens | 100k gold | Rift Warrior + Winter Warden full addons, Rift Runner mount, Hat Hunter |
| Heart of Destruction | 250+ | **20 crystal coins (200k)**, 5 gold tokens, energetic backpack, void carpet, decorations | 200k gold | Ender of the End |
| Feaster of Souls | 250+ | boss loot (lever, 10-20 h) | - | Poltergeist outfit; Beyonder |
| Soul War | 400+ | one random soul weapon at the end (finalRewards), soul gear via bag you desire from the bosses | soul items: no NPC buyer | achievements |

**What real Tibia pays for a quest, by level:** below 60: 0-10k gold, one classic item (NPC 5-40k) or consumables;
60-100: 10-20k gold or one item worth up to 100k at NPCs (Demon Helmet is the high end); 100-150: about 110k gold plus
one L100 piece that has no NPC buyer; 150-250: 30-50k gold per repeatable warzone, timed jewellery; 250+: 100-200k
gold, decorations, full addons and a mount. Outfits, addons and achievements are the constant; big gold is rare.

Generated detail: every chest group with stats in `F-work/out-quests.md`, per-item rows in `F-work/quests-chests.csv`.


## 5. Experience Curve Sanity Check

Our formula (`data/events/scripts/player.lua`): exp gained = monster exp x boosted (x2) x prey x VIP (+10%) x
(1 + XP boost + low-level bonus 0.5 up to level 50 + event) x stamina (1.5 green, 0.5 below 14:00) x stage.

Exp to reach level L = (50L^3 - 150L^2 + 400L)/3 (Canary). Effective multiplier = stage x (1 + 0.5 low-level bonus up to level 50) x stamina (1.0 normal, 1.5 in the first 3 hours of 42 h stamina). Hours = sum over levels of (exp for the level / multiplier) / assumed raw exp per hour.

| Level | Total exp | Base (raw) exp needed from L1 | Stage at L | Hours at low / mid / high raw exp/h (no stamina bonus) | Mid, with green stamina every session (x1.5)* |
|---|---|---|---|---|---|
| 50 | 2.0M | 16k | x80 | 1 / 0 / 0 h | 0 h |
| 100 | 16M | 252k | x60 | 4 / 2 / 1 h | 1 h |
| 150 | 55M | 1.2M | x40 | 9 / 5 / 3 h | 3 h |
| 200 | 131M | 3.8M | x30 | 15 / 9 / 5 h | 6 h |
| 250 | 257M | 12M | x15 | 27 / 16 / 9 h | 10 h |
| 300 | 446M | 25M | x15 | 45 / 26 / 16 h | 17 h |
| 350 | 709M | 46M | x12 | 63 / 37 / 23 h | 25 h |
| 400 | 1,059M | 76M | x12 | 88 / 52 / 33 h | 34 h |
| 450 | 1,509M | 132M | x8 | 116 / 70 / 45 h | 47 h |
| 500 | 2,071M | 202M | x8 | 151 / 94 / 61 h | 63 h |
| 600 | 3,582M | 471M | x5.6 | 259 / 161 / 106 h | 108 h |

*Green stamina: the first 3 hours of a full 42 h stamina give +50%; a 3-hours-a-day player refills it offline (39:00 to 42:00 takes 18 h 10 min logged out), so casual players get x1.5 on nearly all their hunting; long sessions do not.

Assumed raw exp/h (solo, decent spot; parties and boosted creature/prey/XP boost go higher):

| Levels | Low | Mid | High |
|---|---|---|---|
| 1-30 | 15k | 30k | 50k |
| 31-50 | 30k | 60k | 100k |
| 51-100 | 80k | 150k | 300k |
| 101-150 | 200k | 350k | 600k |
| 151-200 | 400k | 650k | 1.0M |
| 201-300 | 700k | 1.2M | 2.0M |
| 301-400 | 1.2M | 2.0M | 3.0M |
| 401-500 | 2.0M | 3.0M | 4.5M |
| 501-600 | 2.5M | 4.0M | 6.0M |

What players see (mid raw x stage, no stamina bonus): L40 ≈ 7.2M/h, L80 ≈ 9.0M/h, L120 ≈ 14M/h, L180 ≈ 20M/h, L250 ≈ 18M/h, L350 ≈ 24M/h, L450 ≈ 24M/h, L550 ≈ 22M/h.


**Assumptions and how credible this is:** the raw exp/h figures are the commonly quoted solo "raw XP/h" of real Tibia's
hunt analyser for good spots at each level (not measured on our server). Real Tibia raw exp/h is the right reference
because monsters, spawns and loot are real Tibia's; our x10 skill stages make characters a bit stronger than real Tibia
players of the same level, while x1 loot makes them poorer (fewer supplies, weaker imbuements), which roughly cancels.
Treat the mid column as "a focused player"; parties, prey, boosted creatures, XP boosts and the Double XP event shorten
it, AFK time and travel lengthen it. Check it against beta hunt-analyser screenshots (14-30 Nov) and correct the table.

**Gold earned on the way up (gross NPC loot at 0.25 gold per raw exp, before supplies):**

| Level | Our raw exp from level 1 | Gold earned (ours) | Real Tibia raw exp | Gold earned (real Tibia) | Real / ours |
|---|---|---|---|---|---|
| 100 | 252k | 63k | 16M | 4.0M | 64x |
| 150 | 1.2M | 0.3M | 55M | 14M | 45x |
| 200 | 3.8M | 0.9M | 131M | 33M | 35x |
| 250 | 12M | 3.0M | 257M | 64M | 21x |
| 300 | 25M | 6.2M | 446M | 111M | 18x |
| 400 | 76M | 19M | 1,059M | 265M | 14x |
| 500 | 202M | 50M | 2,071M | 518M | 10x |
| 600 | 471M | 118M | 3,582M | 896M | 8x |

Gold per **hour** at a level is real Tibia's (about 40-90k/h at 100, 160-360k at 200, 300-600k at 300, 500-900k at 400,
gross NPC value at the mid/high raw exp/h); gold per **level** is 8 to 64 times lower. So prices stay high (good for the
"gold keeps its value" principle and for website gold/coin balance), but every fixed reward is worth far more relative
to a character's wealth than it is in real Tibia.


## 6. Recommendations: Guardrails for Custom Content

### 6.1 Custom monsters (stay inside the real-Tibia envelope of their band)

| Exp band | HP (target IQR) | Exp per HP, max | Max hit typical → ceiling (melee / spell) | NPC gold per 1k exp: target / hard cap | Coins share | Bestiary |
|---|---|---|---|---|---|---|
| <500 | 80-325 | 0.70 | 50 / 60 → 150 / 160 | 216 / 330 | ≤ 40% | 2★, 15 charm pts, 500 kills |
| 500-1.5k | 900-1.5k | 0.90 | 200 / 200 → 320 / 410 | 220 / 315 | ≤ 30% | 3★, 25, 1,000 |
| 1.5k-3k | 2.0k-3.4k | 0.92 | 300 / 300 → 500 / 500 | 267 / 350 | ≤ 30% | 3★, 25, 1,000 |
| 3k-5k | 3.8k-5.9k | 0.95 | 400 / 450 → 500 / 890 | 284 / 390 | ≤ 25% | 4★, 50, 2,500 |
| 5k-8k | 6.5k-8.5k | 0.92 | 450 / 545 → 600 / 1,000 | 285 / 375 | ≤ 25% | 4★, 50, 2,500 |
| 8k-12k | 9k-17k | 1.00 | 525 / 655 → 1.1k / 1.2k | 175-250 / 400 | ≤ 30% | 4★ (5★ if 12k+ HP) |
| 12k-20k | 19k-27k | 0.75 | 900 / 1.3k → 1.3k / 1.5k | 379 / 510 | ≤ 70% | 5★, 100, 5,000 |
| 20k+ | 28k-32k | 0.77 | 1.1k / 1.7k → 1.6k / 1.9k | 230 / 275 | ≤ 30% | 5★, 100, 5,000 |

- Use the **NPC value** of every loot line (CipSoft's price, `F-work/cache-appearances.json` → `npcbuy`) and keep the
  sum per kill at or below the target; the hard cap is the band's 75th percentile. For tradeable rare items also check
  the market value per 1k exp (band medians 330-530).
- Monster exp is multiplied by the stage, so don't "compensate" a hard monster with extra exp above the band's 75th
  percentile; make it drop more of the normal loot instead (still under the cap).
- New monsters should reuse existing item ids in their loot (their NPC prices are known); no new NPC-sellable items.

### 6.2 Custom hunting areas (per hour, the number that actually matters)

| Target level | Raw exp/h ceiling (solo) | NPC loot/h ceiling (0.3 gold per raw exp) |
|---|---|---|
| 50-100 | 300k | 90k |
| 100-150 | 600k | 180k |
| 150-200 | 1.0M | 300k |
| 200-300 | 2.0M | 600k |
| 300-400 | 3.0M | 900k |
| 400-500 | 4.5M | 1.35M |
| 500+ | 6.0M | 1.8M |

Aim for 80-100% of the best real spot for the level (the "high" column), not above it: a custom area that is strictly
better empties the real map and, through the stage multiplier, speeds up everyone's levelling. Respawn density and
spawn size drive exp/h far more than monster stats: measure with two playtesters and the hunt analyser before launch.
Prefer "different" over "better" (a mechanic, a unique cosmetic drop, a bestiary/charm route).

### 6.3 Custom bosses

| Type | HP | Exp | Cooldown | Loot per kill (one table) | Equipment |
|---|---|---|---|---|---|
| Mini/event boss (bane-like) | 3k-50k (3-6x a band monster) | ~0.6 x HP | none to 10 h | NPC 0.2k-8k | ≤ 3 lines, ≤ 2% each |
| Lever boss (archfoe-like) | 30k-300k | ~0.5 x HP, ≤ 75k | **20 h** (the default) | NPC ≤ 17k median, ≤ 55k max; 25-30 lines | 5-10 lines at 0.05-2%, one signature item at 0.05-0.3% |
| Finale (nemesis-like) | 300k-1M | ≤ 0.5 x HP | 44 h to 14 days | as lever boss + one unique (top scorer) | ceiling gear only here |

- Remember the reward-chest maths: solo = 2x the chances, 5 players = 4.6x the table in total; the boosted boss adds
  2.5 equipment-only rolls. Size rare chances from the expected drops per week on the whole server
  (kills per week x chance x factor), e.g. a ceiling-level item should drop no more than about once or twice a week at
  launch population.
- Gate with `requiredLevel` (250 is our usual lever level) and keep custom levers on `BossLever` so the cooldown, the
  kv scope and the bosstiary work like the rest.

### 6.4 Rewards

- **Gold:** at most about one hour of hunting income at the quest's level: 10k (level 50), 50-100k (100), 200-300k
  (200), 400-600k (300), 0.7-1M (400+). Real Tibia's own precedent: Wrath of the Emperor 110k, Ferumbras' Ascension
  100k, Heart of Destruction 200k. Because level 100 takes about 2 hours, per-character gold invites alt farming:
  give gold and sellable items **once per account** (account-level KV/storage) or not at all.
- **Gear:** tradeable rewards at or one step below the ceiling for the level (section 3); bound rewards may reach the
  ceiling, never exceed it. Prefer ids that have **no NPC buyer** (quest-style gear) so a reward never becomes gold.
  Bind with the store-inbox method Moon Hunts uses (`addItemStoreInboxEx`: cannot be traded or sold).
- **Economy goods to cap or bind:** forge dust/slivers/cores and exalted cores, imbuement materials, potions and runes
  in bulk, prey wildcards and XP boosts (both sold for coins), charm points. Small, once-only amounts are fine.
- **Economy-safe:** achievements and titles, house decorations without an NPC price, outfits/addons/mounts that cannot be
  bought for coins, Hall of Fame entries, Moon Hunts-style marks spent in a capped shop.
- **Do not give away** the 55 coin-only outfits and 145 coin-only mounts of our store (it undercuts coin sales); the tournament exclusives are already reserved for events, bosses and
  founder packs (Dragon Slayer and Lion of War outfits, Jousting Eagle and Cerberus Champion mounts).


## 7. Cosmetics Nobody Can Get Today (the safest custom rewards)

Method: every locked outfit (outfits.xml unlocked="no", 116 outfits) and every mount (mounts.xml, 236) was looked up in the files that grant them: any number in a file that calls addOutfit/addOutfitAddon (NPC appearance lines removed; NPCs not placed on the map skipped: Test Server), the store catalogs, the Moon Hunts shop, VIP and the website founder packs; for mounts only explicit patterns (addMount(n), mountId = n, mount = n, the taming table, catalog ids). This over-counts sources, so the lists below are conservative (anything listed really has no grant we could find).

### Locked outfits with no grant found (13)

- Elementalist (433/432, outfits.xml from="quest")
- Insectoid (466/465, outfits.xml from="quest")
- Jersey (620/619, outfits.xml from="-")
- Discoverer (1095/1094, outfits.xml from="quest")
- Percht Raider (1162/1161, outfits.xml from="quest")
- Orcsoberfest Garb (1252/1251, outfits.xml from="quest")
- Dragon Slayer (1289/1288, outfits.xml from="store")
- Citizen of Issavi (1387/1386, outfits.xml from="quest")
- Royal Bounacean Advisor (1437/1436, outfits.xml from="quest")
- Formal Dress (1461/1460, outfits.xml from="store")
- Draccoon Herald (1723/1722, outfits.xml from="quest")
- Rootwalker (1775/1774, outfits.xml from="quest")
- Illuminator (1861/1860, outfits.xml from="quest")

### Mounts with no grant found (21)

- Blazebringer (id 9, type quest)
- Platesaurian (id 37, type store)
- Azudocus (id 44, type store)
- Carpacosaurus (id 45, type store)
- Glooth Glider (id 71, type quest)
- Cold Percht Sleigh Variant (id 147, type quest)
- Bright Percht Sleigh Variant (id 148, type quest)
- Dark Percht Sleigh Variant (id 149, type quest)
- Cold Percht Sleigh Final (id 150, type quest)
- Bright Percht Sleigh Final (id 151, type quest)
- Dark Percht Sleigh Final (id 152, type quest)
- Blue Rolling Barrel (id 156, type quest)
- Red Rolling Barrel (id 157, type quest)
- Green Rolling Barrel (id 158, type quest)
- Phant (id 182, type arena)
- Shellodon (id 183, type quest)
- Giant Beaver (id 201, type quest)
- Mutated Abomination (id 206, type quest)
- Mystic Jaguar (id 222, type quest)
- Pegasus (id 227, type quest)
- Gloom Maw (id 236, type quest)

### Store-only (coins) today: outfits 55, mounts 145

Outfits: Entrepreneur, Champion, Conjurer, Beastmaster, Chaos Acolyte, Death Herald, Ranger, Ceremonial Garb, Puppeteer, Spirit Caller, Evoker, Seaweaver, Royal Pumpkin, Philosopher, Arena Champion, Grove Keeper, Pharaoh, Trophy Hunter, Retro Warrior, Retro Summoner, Retro Noblewoman, Retro Mage, Retro Knight, Retro Hunter, Retro Citizen, Herbalist, Sun Priest, Siege Master, Mercenary, Sinister Archer, Pumpkin Mummy, Owl Keeper, Guidon Bearer, Void Master, Breezy Garb, Herder, Trailblazer, Jouster, Moth Cape, Merry Garb, Rune Master, Forest Warden, Dragon Knight, Arbalester, Ghost Blade, Fencer, Shadowlotus Disciple, Frost Tracer, Armoured Archer, Flamefury Mage, Blade Dancer, Beekeeper, Winged Druid, Martial Artist, Retro Nobleman

Mounts: Armoured War Horse, Shadow Draptor, Crimson Ray, Steelbeak, Tombstinger, Desert King, Death Crawler, Flamesteed, Jade Lion, Jade Pincer, Nethersteed, Tempest, Winter King, Doombringer, Woodland Prince, Hailstorm Fury, Siegebreaker, Poisonbane, Blackpelt, Golden Dragonfly, Steel Bee, Copper Fly, Tundra Rambler, Highland Yak, Glacier Vagabond, Flying Divan, Magic Carpet, Floating Kashmir, Ringtail Waccoon, Night Waccoon, Emerald Waccoon, Shadow Hart, Black Stag, Emperor Deer, Flitterkatzen, Venompaw, Batcat, Sea Devil, Coralripper, Plumfish, Gorongra, Noctungra, Silverneck, Slagsnare, Nightstinger, Razorcreep, Nightdweller, Frostflare, Cinderhoof, Mouldpincer, Bloodcurl, Leafscuttler, Swamp Snapper, Mould Shell, Reed Lurker, Ivory Fang, Shadow Claw, Snow Pelt, Jackalope, Dreadhare, Wolpertinger, Gold Sphinx, Emerald Sphinx, Shadow Sphinx, Jungle Saurian, Ember Saurian, Lagoon Saurian, Blazing Unicorn, Arctic Unicorn, Prismatic unicorn, Cranium Spider, Cave Tarantula, Gloom Widow, Marsh Toad, Sanguine Frog, Toxic Toad, Ebony Tiger, Feral Tiger, Jungle Tiger, Tawny Owl, Snowy Owl, Boreal Owl, Festive Snowman, Muffled Snowman, Caped Snowman, Rabbit Rickshaw, Bunny Dray, Cony Cart, River Crocovile, Swamp Crocovile, Nightmarish Crocovile, Battle Badger, Ether Badger, Zaoan Badger, Floating Sage, Floating Scholar, Floating Augur, Snow Strider, Dusk Pryer, Dawn Strayer, Savanna Ostrich, Coral Rhea, Eventide Nandu, Voracious Hyaena, Cunning Hyaena, Scruffy Hyaena, Merry Mammoth, Holiday Mammoth, Festive Mammoth, Void Watcher, Rune Watcher, Rift Watcher, Hyacinth, Peony, Dandelion, Rustwurm, Bogwurm, Gloomwurm, Emerald Raven, Mystic Raven, Radiant Raven, Topaz Shrine, Jade Shrine, Obsidian Shrine, Poppy ibex, Mint ibex, Cinnamon ibex, Parade Horse, Jousting Horse, Tourney Horse, Tangerine Flecked Koi, Brass Speckled Koi, Ink Spotted Koi, Frostbringer, Winterstride, Icebreacher, Darkfire Devourer, Doom Skull, Magma Skull, Corpsefire Skull, Gorgon Hydra, Bumblebee, Night Locust, Leaf Locust, Pearl Locust

### Tournament-exclusive offers held back for events/bosses/founder packs (tournament_exclusive_offers.lua, not in the store)

Exclusive Offers, Baby Brain Squid, Baby Vulcongra, Carved Table, Carved Table Centre, Carved Table Corner, Cerberus Champion, Cerberus Champion Puppy, Cozy Couch, Cozy Couch Left End, Cozy Couch Right End, Cozy Couch Corner, Demon Doll, Full Dragon Slayer Outfit, Gilded Blessed Shield, Gilded Crown, Gilded Horned Helmet, Gilded Magic Longsword, Gilded Warlord Sword, Guzzlemaw Grub, Jousting Eagle, Jousting Eagle Baby, Full Lion of War Outfit, Ogre Rowdy Doll, Retching Horror Doll, Sublime Tournament Accolade, Sublime Tournament Carpet, Tournament Accolade, Tournament Carpet, Vexclaw Doll


**How to read the lists for custom rewards:**

- Outfits: **Dragon Slayer** is a tournament exclusive already reserved (STORE-AUDIT: events, bosses, founder packs).
  Seasonal fits: **Percht Raider** (winter), **Orcsoberfest Garb** (autumn), **Jersey**, **Formal Dress** (a store outfit
  in real Tibia that our catalog does not sell). Outfits of real quests we do not have: **Elementalist, Insectoid,
  Discoverer, Citizen of Issavi, Royal Bounacean Advisor, Draccoon Herald, Rootwalker, Illuminator**: free to use for
  custom quests (if the real quest is added later, the outfit simply gets a second source).
- Mounts: seasonal sets are ready-made: six **Percht sleighs** (winter) and three **Rolling Barrels** (Orcsoberfest).
  Real-Tibia store mounts missing from our catalog: **Platesaurian, Azudocus, Carpacosaurus** (could be event prizes).
  Quest/arena mounts without a source here: **Blazebringer, Glooth Glider, Phant, Shellodon, Giant Beaver, Mutated
  Abomination, Mystic Jaguar, Pegasus, Gloom Maw**.
- Every mount gives the same speed (+10 in mounts.xml), so mounts are pure looks. Outfits and addons give no stats on
  this datapack (no outfit bonuses found in outfits.xml), so they are economy-neutral as long as they are not coin-only.
- Verify a candidate before using it: the check is a code search, and a grant built at run time (from the database or a
  computed id) would not show up.


## 8. Data Gaps and Assumptions

- **Market values** are TibiaWiki's real-server prices (snapshot 2026-10-01), not our market. Our market will price
  higher in gold (gold per level is scarcer). NPC values are solid (CipSoft's own trade data, synced into our shops).
- **Raw exp/h by level** is an assumption (community ballparks, section 5), not measured here; gold per hour is derived
  from it. Respawn density and kill speed were not simulated.
- **Spell damage:** attacks whose damage lives only in a separate spell script (no min/max on the attack line) count as
  "no spell"; conditions (poison/fire ticks) are not added. Max hits are before armor and resistances.
- **Loot outside the table** is not in the per-kill values: reward bags (`reward_bags.lua`), Soul War's taint-based bag
  chance, quest-only drops handled by scripts, the boosted creature's extra loot, prey loot bonus and charm "Gut".
  Five Soul War creatures (Mirror Image etc.) have empty loot tables in our files.
- **Boss cooldowns** come from regex on `BossLever` configs and `timeToFightAgain`; bosses without a lever (raid and
  spawn bosses, older scripted quest bosses) show "no lever found". Lever player slots were not counted reliably.
- **Equipment level 0** means no level in items.xml or the market data; a few items may have a script-enforced level we
  did not find. Items whose stats come from augments (15.x spell augments) are counted, but augments are not scored.
- **Outfit/mount availability** is a code search (conservative: it counts any number in a granting file as a possible
  grant). Grants built from the database (founder packs are read from offers.php) or computed ids could be missed.
- **Quest "level"** in section 4 is approximate real-Tibia knowledge, except where our data names a level door.
- Monster population: "regular" requires a spawn on `otservbr-monster.xml`; raid-only and quest-instance monsters are
  excluded from the bands (they are still in `monsters.csv`).

## 9. Side Findings (not fixed here; for LAUNCH-PLAN.md per the owner's rule)

1. **items.xml slot bugs** (client 15.11 disagrees): `stoic iks casque` (44636, L250 helmet) is wearable in the **feet**
   slot; `enchanted werewolf helmet` (22132, L100) in the **necklace** slot. Both should be `head`. (Throwing cake 904 is
   a joke item: ring vs hand.) A player could stack a helmet's stats on top of boots or an amulet.
2. **Paradox Tower rewards** use four separate storages (`TheParadoxTower.Reward.Egg/Gold/Talon/Wand`) in chest.lua; in
   real Tibia you get one of the four. Worth a check that the map/teleports really allow only one (not verified).
3. About 100 real-Tibia items exist in items.xml with **no source** in our datapack (Norcferatu set, amber weapons,
   rending/draining/siphoning Inferniarch variants, Genesis serenity, ...). Informational: they are candidates for later
   content, and must not leak in through custom rewards above the ceilings.
4. Five Soul War creatures have empty loot tables (Mirror Image 187 spawns); check against TibiaWiki if that is intended.

## 10. File Index (all in `scratchpad/research/F-work/`)

| File | What |
|---|---|
| `lib.php` | loaders: appearances.dat (NPC prices, forge class, market level, body slot), TibiaWiki values, items.xml, Lua helpers |
| `monsters.php` → `monsters.json`, `monsters.csv` | every monster with stats, attacks, elements, loot values, spawns |
| `bands.php` → `out-bands.md`, `bands-members.csv` | section 1 tables and per-band members |
| `bosses.php` → `out-bosses.md`, `bosses.csv`, `levers.json` | section 2 |
| `items.php` → `out-equipment.md`, `equipment.csv`, `equipment.json` | section 3 (sources, ceilings) |
| `chests.php`, `quests.php` → `out-quests.md`, `quests-chests.csv`, `chests.json` | section 4 raw data |
| `expcurve.php` → `out-exp.md` | section 5 |
| `unobtainable.php` → `out-unobtainable.md` | section 7 |
| `build.php` | assembles this report from `part*.md` + the generated tables |

Re-run (read-only on the repo): `php monsters.php; php bands.php; php bosses.php; php items.php; php quests.php;
php expcurve.php; php unobtainable.php; php build.php` with `C:\Users\svega\TibiaOT\tools\php\php.exe`. Delete
`cache-*.json` to re-read items.xml, appearances.dat and the TibiaWiki snapshot.
