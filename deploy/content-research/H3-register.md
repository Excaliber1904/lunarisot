# H3 - Master quest register (LunarisOT, client 15.11)

Research only, 2026-10-04. Nothing under `C:\Users\svega\TibiaOT` was changed (no edits, no git, no server restart, no DB writes).
This report was written as `H3-register.txt` instead of `.md`: subagents may not write report `.md` files (same rule that stopped H2). The content is Markdown.

**Files** (in `scratchpad\research\`):
- `H3-register.json` - the register: `quests[]` (358 rows), `batches[]` (59 batches), `meta` (legends, unmatched H2 units).
- `H3-register.csv` - the same rows, one per line (UTF-8 with BOM, opens in Excel).
- `H3-register.txt` - this report.
- `H3-work\` - inputs and tools: `curation-1/2/3.txt` (the hand decisions, one line per quest - edit these and re-run), `build.php` (merges H1 + H2 + Crystal + NPC checks + curation), `report.php` (this text), `folders.json` (files/lines per quest folder: ours, Crystal 4.1.7, Crystal main), `storages.txt` (storage namespaces in all three), `npccheck.json`, `kwscan.txt` (name scan of our datapack), `crystal_ql.json`.
- Re-run: `tools\php\php.exe -d memory_limit=1G H3-work\build.php` then `tools\php\php.exe H3-work\report.php`.

## 1. Headline

- **358 canonical quests** (every H1 quest <= 15.11). Status: **230 LIKELY OK, 36 PARTIAL, 6 BROKEN, 5 STUB, 66 MISSING, 15 OUT-OF-SCOPE, 0 VERIFIED**.
- **No canonical quest is VERIFIED as a whole.** The only whole-quest bot runs are An Ancient Feud (af8_full, one part of the Grimvale Quest) and Ravenous Madness (rm7_full, uncommitted, parallel chat). "LIKELY OK" means "no red flag found in a static scan", not "works".
- Of the 230 LIKELY OK rows, 64 rest on a named `startup/tables/chest.lua` group and 16 (match confidence "low") on the assumption that a classic chest exists on the map (handled by `quest_system1.lua`, aid 2000) because nothing in our scripts names them. One automated chest audit (batch P2-K) would settle most of these.
- Quest Log: real Tibia shows 132 of these quests in the quest log; ours shows 66 fully and 4 in part (H2: 54 catalog entries).
- Tiers (proposed): **P0 47 quests, P1 81, P2 157, P3 73.** Work estimate (a guess, sum of batch estimates): **P0 ~184 h in 18 batches, P1 ~209 h in 16 batches, P2 ~307 h in 18 batches, P3 ~98 h in 6 batches**; another ~232 h is deferred/out of scope (seasonal events, unrun world changes) and not counted.
- **P0 is heavy (~180 h before Sat 14 Nov).** The critical path is the new-player path, the monk path, the economy/travel gates and the known bugs (batches P0-A1..P0-G, ~110 h). The endgame verifies (P0-H1..P0-N, ~75 h) can run during the beta with GM-boosted testers (D-L9) if time runs short.
- Five quests belong to the parallel game content chat and are **not** in any batch: Ravenous Madness (being built), Child of Destiny / Isle of Destiny route, Goblin Merchant, Venore Daily Tasks, The Curse Spreads (Grimvale) (designed).
- Big structural findings: (1) imbuements are **not** quest-gated on our server (`toggleImbuementShrineStorage = false` in config.lua), so Forgotten Knowledge / Heart of Destruction / Dangerous Depths / Dream Courts gate only their bosses and areas here; (2) 12 locked quest outfits and 18 quest/seasonal/arena mounts have no grant (F-balance s7), almost all because their quests are missing; (3) several 2020-2025 endgame areas are open without their quests (Marapur, Azzilon, Rotten Blood, Galthen bosses by lever), which makes the missing quests less urgent but changes real-Tibia gating (owner decision pending in LP L315(5)).

## 2. Method and matching rules

1. **Canonical list:** H1-quests.json `quests[]` (358, TibiaWiki, <= 15.11). Post-15.11 (10) and deprecated (4) quests are excluded, as in H1. One row per canonical quest; the id is a stable slug of the title without " Quest".
2. **Our side:** H2-coverage.json (119 quest units + 57 storage-only units) plus a direct read of the datapack: `startup/tables/chest.lua` group comments (129 groups), `lib/core/storages.lua` namespaces (217), the 54 Quest Log catalogs, NPC files and static spawns, `scripts/world_changes`, `events.json`, and a name scan of all Lua/XML/JSON (`kwscan.txt`).
3. **Matching (by hand, recorded per row in `match_confidence`):** exact = our folder or Quest Log entry names the quest; high = a storage namespace, a named chest.lua group or a Tibia Tales/OAQ/Friends-and-Traders mission names it; medium = the quest is implied by an NPC that grants its reward, or one of our units covers it as a part; low = assumed (classic map chest; flow not traced). Many-to-many is allowed: e.g. the Djinn unit "Factions" covers both faction quests; "Outfit and Addon Quests" covers ~19 addon quests; "Tibia Tales" covers 17 members; Barbarian Test sits inside The Ice Islands log as in real Tibia.
4. **Status rules:** VERIFIED = a whole-quest end-to-end bot test exists and passes; LIKELY OK = H2 `complete*` (or a named implementation) with no open red flag - a missing Quest Log entry alone does not demote it (it shows in the Quest Log column and the action says +QL); PARTIAL = a documented gap or an unresolved red flag (dead aid/uid that may block, missing side missions); BROKEN = a documented progression blocker (missing monster type in a finale, a reward that cannot be granted, a chest that is not on the map); STUB = only boss levers of a larger quest; MISSING = no trace (empty storage table counts as no trace); OUT-OF-SCOPE = seasonal/world event not running on LunarisOT, or needs a system we lack (reason in the row).
5. **Evidence** cites H2 (static checks), AR (deploy/AUDIT-REPORT.md finding ids), LP (deploy/LAUNCH-PLAN.md lines/rows), P (PATCHES rows), tests (deploy/tests file names), F-balance s7 (outfit/mount grants) and G-mapspace (missing areas, NPC positions).
6. **Crystal comparison:** for every quest the folders on both sides are compared at Crystal 4.1.7 (protocol 15.11, item ids match ours) and main (15.25). `crystal_larger` = Crystal has more than 1.25x our lines + 50 (or we have nothing). Crystal's map and Lua API differ from ours: a lead, not proof. Crystal PR numbers come from H4 section 7; Canary issue numbers from H4 section 1.
7. **Key NPC check:** H1's key NPCs of each quest against our NPC files and static spawns (`*-npc.xml`), plus Crystal's NPC folders; "file but no static spawn" can be a Lua-placed NPC (Rashid, Dead Bureaucrats), so it is a hint only.
8. **Effort** is a guess: S <2 h (counted 1 h; 0.3 h for a chest-sweep row), M 2-6 h (4 h), L 6-15 h (10 h), XL >15 h (20 h, usually 2-3 chats). Batch hours are row sums, except P2-K and P0-E (stated).

## 3. Totals

### Status x tier

| Status | P0 | P1 | P2 | P3 | Total |
|---|---:|---:|---:|---:|---:|
| VERIFIED | 0 | 0 | 0 | 0 | **0** |
| LIKELY OK | 29 | 65 | 122 | 14 | **230** |
| PARTIAL | 14 | 10 | 9 | 3 | **36** |
| BROKEN | 3 | 1 | 1 | 1 | **6** |
| STUB | 0 | 0 | 5 | 0 | **5** |
| MISSING | 1 | 5 | 20 | 40 | **66** |
| OUT-OF-SCOPE | 0 | 0 | 0 | 15 | **15** |
| **Total** | **47** | **81** | **157** | **73** | **358** |

### By H1 category

| Category | Total | LIKELY OK | PARTIAL | BROKEN | STUB | MISSING | OUT-OF-SCOPE |
|---|---:|---:|---:|---:|---:|---:|---:|
| main quest | 50 | 24 | 8 | 2 | 3 | 12 | 1 |
| seasonal | 14 | 0 | 0 | 0 | 0 | 0 | 14 |
| access quest | 44 | 25 | 13 | 0 | 2 | 4 | 0 |
| mini/side quest | 134 | 118 | 4 | 1 | 0 | 11 | 0 |
| outfit/addon quest | 53 | 39 | 5 | 2 | 0 | 7 | 0 |
| world change | 15 | 3 | 1 | 1 | 0 | 10 | 0 |
| mini world change | 24 | 4 | 0 | 0 | 0 | 20 | 0 |
| Rookgaard/Dawnport (newbie island) | 21 | 16 | 4 | 0 | 0 | 1 | 0 |
| achievement-only | 1 | 0 | 0 | 0 | 0 | 1 | 0 |
| umbrella | 2 | 1 | 1 | 0 | 0 | 0 | 0 |

## 4. Tier rules (proposed)

- **P0 - before the beta (Sat 14 Nov):** (a) everything a new character meets in the first days: Rookgaard, Dawnport, the Isle of Destiny route (parallel chat), the Monk start (The Way of the Monk + Blue Valley); (b) quests that gate core systems for most players: both Djinn factions (main NPC loot sink), Rashid (Travelling Trader), Friends and Traders (Sweaty Cyclops forging), Paw and Fur tasks, Postman (boat fares), Explorer Society (teleport network), Shattered Isles (Liberty Bay archipelago), Barbarian Test (Svargrond); (c) BROKEN/STUB items in popular quests (Kilmaresh, Heart of Destruction finale, In Service of Yalahar 4th chest, Roshamuul stairs, Cults of Tibia); (d) endgame chains that already exist (FK, HoD, Bigfoot/DD, Dream Courts, Soul War, Feaster, Grave Danger, Ferumbras, Secret Library, Primal, Rotten Blood levers): VERIFY/FIX only, because with our rates (x80 at 9-50 down to x15 at 201-300, `data/stages.lua`) the first characters reach 250 within days to weeks of the launch and beta testers can be raised by a GM (D-L9). Building missing endgame quests is P2.
- **P1 - before the launch (Sat 12 Dec):** the ten Hall of Fame classic quests (D25: Annihilator, Demon Oak, Pits of Inferno, Inquisition, In Service of Yalahar, Wrath of the Emperor, Children of the Revolution, New Frontier, Grand Postman, Svargrond Arena Warlord) - a broken last step would show on the Hall of Fame; the classic NPC outfit/addon quests (top-40 #40); mid-level access quests (Ape City, Beregar, Liquid Black, Ice Islands, White Raven, Oramond chain, Zao chain, Feyrist, Blood Brothers); cheap high-value ports (A Pirate's Tail bosses, Blood Brothers).
- **P2 - first months:** missing classic quests (Shadows of Yalahar, Isle of Evil, Scatterbrained, Kissing a Pig, Loose Ends, Repenters, Tibia Tales members), the missing 2020-2025 quests whose areas/bosses are already open (Rotten Blood full, 20 Years a Cook, Bounac, NRftW, Between the Lines, THtH, Cradle, Podzilla, Within the Tides), and the classic chest sweep.
- **P3 - later/optional:** world changes and mini world changes, obscure minis, quests that need large map imports (25 Years, Bloody Tusks, The Cube), seasonal events (OUT-OF-SCOPE until the owner schedules them).
- A row can ride along in an earlier batch when it touches the same files (marked "carried" in the batch list); its own tier is unchanged.

## 5. P0 list (before the beta, Sat 14 Nov) - 47 quests

| # | Quest | Status | Blocker / gap | Next action | Effort | Batch |
|---:|---|---|---|---|---|---|
| 1 | Barbarian Test Quest (top-40 #22) | LIKELY OK | none known (static scan only) | VERIFY | S | P0-D |
| 2 | Bear Room Quest | PARTIAL | map lever uid (Lua map fix or verify a different lever exists) | VERIFY+FIX | S | P0-A1 |
| 3 | Bigfoot's Burden Quest (top-40 #8) | LIKELY OK | Quest Log values 7/12/20/23 show "nil" (recruitment missions); 3 unhandled crystal ids aid 35443 nearby | VERIFY+FIX (QL states) | M | P0-H1 |
| 4 | Captain Iglues Treasure Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 5 | Child of Destiny Quest | MISSING | PARALLEL CHAT: designed; queued in the game content chat (Isle of Destiny route). Salbra, The Destiny Seer, Willow not spawned (files exist) | BUILD (parallel chat) | L | PAR |
| 6 | Citizen Outfits Quest on Rook | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 7 | Citizen of Issavi Outfits Quest | BROKEN | Kilmaresh repair | FIX (with Kilmaresh) | S | P0-F |
| 8 | Combat Knife Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 9 | Cults of Tibia Quest | PARTIAL | AR Q1-030 open (Zarcorix vanish rule), Q1-024 partly (Quest Log placeholders "ASD", "INTERNAL MESSAGE"); Fleshslicer never spawned; tests q1024, mon016, mon018 | FIX+VERIFY | L | P0-L2 |
| 10 | Dangerous Depths Quest (top-40 #9) | LIKELY OK | aid 57303 crude lava pump achievements on no map item (AR MAP-016 not changed) | VERIFY | M | P0-H1 |
| 11 | Dawnport Quest | LIKELY OK | Inigo "rookgaard" line for level 10+ missing (minor) | VERIFY (whole-island bot run) | M | P0-A2 |
| 12 | Doublet Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 13 | Dragon Corpse Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 14 | Druid Outfits Quest on Rook | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 15 | Feaster of Souls Quest (top-40 #14) | PARTIAL | NPCs Para Norbert, The Thaian (no file); 2 Lua positions on no tile | VERIFY+FIX | L | P0-J2 |
| 16 | Ferumbras' Ascension Quest (top-40 #18) | PARTIAL | no Quest Log; 8 aids on no map item (boss teleports 24830-24836, Shulgrax lever 34301; not in the audit); Q1-001/007/014/015/018/028 + MON-013 fixed (7 tests) | VERIFY+FIX (+QL) | L | P0-K |
| 17 | Forgotten Knowledge Quest (top-40 #1) | LIKELY OK | aid 26667 dead (refuted: sealed pocket) | VERIFY+FIX (Q1-016) | L | P0-H2 |
| 18 | Goblin Temple Quest | PARTIAL | chest.lua group exists; red flag: goblin_temple_quest.lua uids 14049/14050 on no map item (two bag rewards unreachable via that script) | VERIFY+FIX | S | P0-A1 |
| 19 | Grave Danger Quest (top-40 #15) | PARTIAL | Kilmaresh floors (uses Kilmaresh puzzle floors) | VERIFY+FIX | M | P0-F |
| 20 | Heart of Destruction Quest (top-40 #3) | BROKEN | missing monster type (rename/define) | FIX+VERIFY (+QL) | M | P0-H2 |
| 21 | In Service of Yalahar Quest (top-40 #5) | PARTIAL | map position of the 4th chest (Lua map fix) | FIX+VERIFY | M | P0-E |
| 22 | Katana Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 23 | Killing in the Name of... Quest (top-40 #19) | LIKELY OK | 3 boss flame positions on no tile (movements_boss.lua:319-352, verify) | VERIFY (boss rooms) | M | P0-C2 |
| 24 | Kilmaresh Quest (top-40 #16) | BROKEN | map positions for the dead hooks (Lua map fixes or RME); NPCs Taya + Rascacoon citizens (no file) | FIX+BUILD+QL | L | P0-F |
| 25 | Minotaur Hell Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 26 | Pick Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 27 | Present Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 28 | Primal Ordeal Quest (top-40 #12) | PARTIAL | Gnomcruiter, Nagging Naga (no file); part needs Within the Tides | VERIFY+QL | M | P0-N |
| 29 | Rapier Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 30 | Ravenous Madness Quest | PARTIAL | PARALLEL CHAT: IN PROGRESS in the game content chat. being built now by the game content chat (uncommitted working tree); whole-quest bot test rm7_full + rm1-rm7, p3_h... | - (parallel chat) | M | PAR |
| 31 | Roshamuul Quest (top-40 #25) | PARTIAL | floor-6 Upper Roshamuul piece missing on our map (G-mapspace 33568-33655,32264-32327); real destinations needed (TibiaMaps) | FIX+MAP | M | P0-G |
| 32 | Short Sword Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 33 | Small Health Potion Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 34 | Soul War Quest (top-40 #10) | PARTIAL | no Quest Log; entrance checks only level 250 (LP L315(5)); Goshnar's Malice HP kept (D30); 71 rock-soil tiles aid 26002 unhandled near the area (verify); Q2-020, MON-0... | VERIFY+QL (+gates: owner decision) | L | P0-J1 |
| 35 | Studded Legs Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 36 | Studded Shield Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-A1 |
| 37 | The Djinn War - Efreet Faction (top-40 #2) | LIKELY OK | Factions log: 3 missions have an empty state | VERIFY+FIX(QL) | M | P0-C1 |
| 38 | The Djinn War - Marid Faction (top-40 #2) | LIKELY OK | Factions log empty states | VERIFY+FIX(QL) | M | P0-C1 |
| 39 | The Dream Courts Quest (top-40 #17) | LIKELY OK | Quest Log 4 (3 empty states); Q2-010/011/023, MON-020 fixed | VERIFY+FIX(QL) | M | P0-M |
| 40 | The Explorer Society Quest (top-40 #23) | LIKELY OK | Quest Log 17 (values 47/50/55/59 show nil); NPC-001, Q3-007 fixed; Canary #4047 taken | VERIFY+FIX(QL) | M | P0-D |
| 41 | The Postman Missions Quest | LIKELY OK | Quest Log 11 (mission 7 value 7 shows nil); NPC-022; Hall of Fame classic (Grand Postman) | VERIFY+FIX(QL) | M | P0-C2 |
| 42 | The Rookie Guard Quest | PARTIAL | Isle of Destiny route (parallel chat); Seymour placeholder line (npc/seymour.lua:203) | FIX+VERIFY | M | P0-A1 |
| 43 | The Secret Library Quest (top-40 #13) | PARTIAL | AR Q3-021 open: Lokathmor and Ghulosh mechanics not implemented; Oberon phases (N4); ~30 map objects (uids 1073-1100, elemental portal aids 64020-64027) without script... | FIX+VERIFY | L | P0-L1 |
| 44 | The Shattered Isles Quest (top-40 #4) | LIKELY OK | Nargor floor-6 piece missing on our map (G-mapspace 31896-31935,32800-32903) | VERIFY+FIX(QL) | M | P0-D |
| 45 | The Travelling Trader Quest (top-40 #31) | LIKELY OK | Rashid placed by Lua per weekday (verify) | VERIFY | M | P0-C2 |
| 46 | The Way of the Monk Quest (top-40 #37) | LIKELY OK | Canary #4057: 3 of 10 shrines unreachable on the map + 2 wrong floors (we fixed 2 floors; reachability unchecked); Blue Valley only 67% present + floor-6 part missing ... | VERIFY+MAP | M | P0-B |
| 47 | Tutorial | PARTIAL | map spot (Dawnport z13) | MAP+NPC (or accept skip) | M | P0-A2 |

## 6. P1 list (before the launch, Sat 12 Dec) - 81 quests

| # | Quest | Status | Blocker / gap | Next action | Effort | Batch |
|---:|---|---|---|---|---|---|
| 1 | A Pirate's Tail Quest (top-40 #32) | PARTIAL | Rascacoon NPCs missing (Captain Coohan, Tik'hi Tak'he, Om'Wake Naha, Eustacio's Spy Rat, Taya; none in Crystal); Krakoloss mount/familiar rewards unverified | PORT (boss mechanics) then NPC+BUILD (P2) | L | P1-I |
| 2 | Afflicted Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 3 | An Uneasy Alliance Quest | LIKELY OK | Quest Log entry missing (real has one) | VERIFY+QL | S | P1-B1 |
| 4 | Assassin Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 5 | Barbarian Arena Quest | LIKELY OK | none known (static scan only) | VERIFY (bot run per mode) | M | P1-C |
| 6 | Barbarian Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 7 | Beggar Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 8 | Blood Brothers Quest (top-40 #34) | PARTIAL | Vengoth castle objects on our map (Crystal #642 warned a map update); NPCs Garzon, A Wandering Soul (Crystal has file) unspawned | PORT | L | P1-H |
| 9 | Brotherhood Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 10 | Cave Explorer Outfits Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 11 | Children of the Revolution Quest (top-40 #21) | LIKELY OK | no file: Lizard Prisoner | VERIFY | M | P1-B1 |
| 12 | Citizen Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 13 | Crystal Warlord Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 14 | Dark Trails Quest (top-40 #26) | PARTIAL | missing monster type "Death Reaper" (creaturescripts/monster/shargon_growth_check.lua) | FIX+QL+VERIFY | M | P1-G2 |
| 15 | Demon Helmet Quest (top-40 #39) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-A1 |
| 16 | Demon Outfits Quest (top-40 #39) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-A1 |
| 17 | Dream Warden Outfits Quest | LIKELY OK | Roshamuul access (MAP-003) | VERIFY | S | P0-G |
| 18 | Dream Warrior Outfits Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-M |
| 19 | Dreamer's Challenge Quest | LIKELY OK | none known (static scan only) | VERIFY+QL | M | P1-F2 |
| 20 | Druid Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 21 | Elemental Spheres Quest | LIKELY OK | aid 9029 (aoe teleport out) on no map item; 6 Lua positions on no tile (verify) | VERIFY+QL | M | P1-F2 |
| 22 | Elementalist Outfits Quest (top-40 #40) | BROKEN | no addOutfit grant found; outfit items come from the Their Master's Voice world change (runs) | FIX | S | P1-E |
| 23 | Fire-Fighter Outfits Quest | LIKELY OK | Primal Ordeal | VERIFY | S | P0-N |
| 24 | Formorgar Mines Hoist Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P1-C |
| 25 | Glooth Engineer Outfits Quest | LIKELY OK | Dark Trails (partial) | VERIFY | S | P1-G1 |
| 26 | Goblin Merchant Quest | MISSING | PARALLEL CHAT: designed, D-GM1..23; 3rd build in the game content chat. shares files with Venore Daily Tasks (never build at the same time) | BUILD (parallel chat) | M | PAR |
| 27 | Grimvale Quest (top-40 #28) | PARTIAL | PARALLEL CHAT: The Curse Spreads designed; queued in the game content chat. Oskayaat area: crack says "too narrow" until the tile exists (MAP-015, map edit); Oskayaat ... | BUILD (Curse Spreads = parallel chat) | L | PAR |
| 28 | Hand of the Inquisition Outfits Quest | LIKELY OK | Grave Danger | VERIFY | S | P0-F |
| 29 | Hero of Rathleton Quest (top-40 #26) | LIKELY OK | Glooth Glider mount has no grant (F-balance; the blueprint reward path unverified) | VERIFY+QL | M | P1-G2 |
| 30 | Hunter Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 31 | Knight Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 32 | Liquid Black Quest (top-40 #38) | LIKELY OK | none known (static scan only) | VERIFY+QL | M | P1-F3 |
| 33 | Mage Outfits Quest (top-40 #40) | LIKELY OK | storage ns U7_8.MageAndSummonerOutfits; Zoltan/Myra fix (Canary #4060, taken) | VERIFY+FIX(QL) | S | P1-D |
| 34 | Makeshift Warrior Outfits Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-H1 |
| 35 | Nightmare Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 36 | Nobleman Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 37 | Norseman Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-C |
| 38 | Oramond Quest (top-40 #26) | PARTIAL | Georgia Rainbird, Yeo (no file) | FIX+VERIFY | L | P1-G1 |
| 39 | Oriental Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 40 | Pilgrimage of Ashes Quest | MISSING | its NPCs exist (Norf, Humphrey, Edala, Pydar, Eremo, Kawill - check) | BUILD | M | P1-J |
| 41 | Pirate Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 42 | Poltergeist Outfits Quest | LIKELY OK | Feaster of Souls | VERIFY | S | P0-J2 |
| 43 | Rascoohan Outfits Quest | PARTIAL | A Pirate's Tail (Rascacoon NPCs) | VERIFY (with the port) | S | P1-I |
| 44 | Rathleton Quest (top-40 #26) | PARTIAL | Oramond Quest votes | VERIFY+BUILD | M | P1-G1 |
| 45 | Revenant Outfits Quest | LIKELY OK | Soul War | VERIFY | S | P0-J1 |
| 46 | Rift Warrior Outfits Quest | LIKELY OK | Ferumbras' Ascension | VERIFY | S | P0-K |
| 47 | Secret Service Quest | LIKELY OK | none known (static scan only) | VERIFY | M | P1-F1 |
| 48 | Shaman Outfits Quest (top-40 #40) | LIKELY OK | storage ns (Chondur, Hairycles) | VERIFY+FIX(QL) | S | P1-E |
| 49 | Soil Guardian Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-E |
| 50 | Spike Tasks Quest | LIKELY OK | 7 Lua positions on no tile (verify) | VERIFY | S | P1-F1 |
| 51 | Summoner Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 52 | The Ancient Tombs Quest | LIKELY OK | Thalas summon creates "Slime Summon", a monster type that does not exist (scripts/spells/monster/thalas_summon.lua) | FIX+VERIFY | M | P0-E |
| 53 | The Annihilator Quest (top-40 #39) | LIKELY OK | none known (static scan only) | VERIFY+QL | M | P1-A1 |
| 54 | The Ape City Quest (top-40 #24) | LIKELY OK | none known (static scan only) | VERIFY | M | P1-F3 |
| 55 | The Demon Oak Quest (top-40 #39) | LIKELY OK | none known (static scan only) | VERIFY+QL | M | P1-A1 |
| 56 | The First Dragon Quest | LIKELY OK | large gems aid 24891-24893 + plants aid 24894-24896 have no script (Zorvorax secrets? verify) | VERIFY | M | P1-F4 |
| 57 | The Hidden City of Beregar Quest | PARTIAL | gap aid 50111 dead (function unconfirmed) + 6 unhandled mine objects (aids 50109-50199); Q3-015 part 2 | FIX+VERIFY | M | P1-F4 |
| 58 | The Hunt for the Sea Serpent Quest | LIKELY OK | Captain Haba quest-gated bait sale missing (LP N1(4)) | FIX+VERIFY | S | P1-C |
| 59 | The Ice Islands Quest (top-40 #22) | LIKELY OK | Hjaern's quest-gated shard sale missing (LP N1(4)) | FIX+VERIFY | M | P1-C |
| 60 | The Inquisition Quest (top-40 #6) | LIKELY OK | none known (static scan only) | VERIFY | L | P1-A2 |
| 61 | The New Frontier Quest (top-40 #20) | LIKELY OK | Quest Log 17; Q3-006, NPC-022 fixed; Hall of Fame classic | FIX+VERIFY | M | P1-B1 |
| 62 | The Paradox Tower Quest | LIKELY OK | 4 strange carvings aid 13004 unhandled; last-floor tiles 50308-50311 not judged; F-balance s9(2): four separate reward storages (real: up to two) | VERIFY | M | P1-F4 |
| 63 | The Pits of Inferno Quest (top-40 #7) | LIKELY OK | 7 unhandled map ids nearby; A Dead Bureaucrat x4 placed by Lua (verify) | VERIFY+QL | M | P1-A2 |
| 64 | The Queen of the Banshees Quest | LIKELY OK | none known (static scan only) | VERIFY | M | P1-F3 |
| 65 | The Spirit Will Get You Quest | MISSING | A Sleeping Dragon's CipSoft spot (33242,31213,10) has no tile on our map; Wayfarer addons depend on it | BUILD | M | P1-B2 |
| 66 | The Sweaty Cyclops Quest | LIKELY OK | none known (static scan only) | VERIFY | S | P0-C1 |
| 67 | The Thieves Guild Quest | LIKELY OK | none known (static scan only) | VERIFY | M | P1-F1 |
| 68 | The White Raven Monastery Quest | LIKELY OK | Quest Log 2 (value 2 shows nil) | VERIFY+FIX(QL) | S | P1-F1 |
| 69 | Threatened Dreams Quest (top-40 #17) | PARTIAL | Sweet Dreams (13.40) part: Candia NPCs (Sugar Plum Fairy, Candis, Jelly...) and Dream Labyrinth NPCs have no files | BUILD+VERIFY | L | P0-M |
| 70 | Tomes of Knowledge Quest (top-40 #20) | LIKELY OK | none known (static scan only) | VERIFY | M | P1-B1 |
| 71 | Twenty Miles Beneath the Sea Quest (top-40 #38) | MISSING | Yeo (no file); Seacrest Grounds presence to check | BUILD | L | P1-G2 |
| 72 | Unnatural Selection Quest | LIKELY OK | none known (static scan only) | VERIFY | M | P1-B1 |
| 73 | Vampire Hunter Quest | LIKELY OK | none known (static scan only) | VERIFY+QL | S | P1-A2 |
| 74 | Venore Daily Tasks Quest | MISSING | PARALLEL CHAT: designed, D-VD1..16; 4th build in the game content chat. shares files with Goblin Merchant | BUILD (parallel chat) | M | PAR |
| 75 | Warmaster Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-B1 |
| 76 | Warrior Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 77 | Wayfarer Outfits Quest (top-40 #40) | PARTIAL | The Spirit Will Get You | BUILD (with Spirit Will Get You) | S | P1-B2 |
| 78 | What a Foolish Quest | LIKELY OK | none known (static scan only) | VERIFY | M | P1-F2 |
| 79 | Wizard Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-D |
| 80 | Wrath of the Emperor Quest (top-40 #21) | LIKELY OK | Chizzoron summon creates "Lizard Dragon Priest2" (no such type); mission 1 lights not judged by the audit | FIX+VERIFY | L | P1-B2 |
| 81 | Yalaharian Outfits Quest (top-40 #40) | LIKELY OK | none known (static scan only) | VERIFY | S | P1-H |

P2 (157) and P3 (73) rows are in the JSON/CSV (filter `tier`).

## 7. Batch plan

One batch = one chat (5-15 h; XL quests need 2-3 chats and say so). Ordered by tier, then by the order below. Quests that share NPC files, storage blocks, catalogs or monster files are kept together. Hours are guesses.

**Rules for every batch** (from H4 s8 and our records): TibiaWiki spoiler + transcripts first (15.11 revision where a quest changed later); port Crystal code only after checking item ids, positions, aids/uids and Lua APIs against OUR map and Canary v3.6.1; in-game text in our style; `tools/storage-check.php` = 0; a PATCHES row per change; anything not fixed goes into LAUNCH-PLAN.md; a Bot Tester 1 run per quest (whole-quest where possible, so rows can become VERIFIED). Map gaps are fixed from Lua at startup unless the owner allows RME (the D65 bar applies to C++).

### P0 batches (~184 h)

| Batch | Title | Quests | Hours | Map / RME | Scope and order notes |
|---|---|---|---:|---|---|
| P0-A1 | Rookgaard start | Bear Room, Captain Iglues Treasure, Citizen Outfits Quest on Rook, Combat Knife, Doublet, Dragon Corpse, Druid Outfits Quest on Rook, Goblin Temple, Katana, Minotaur Hell, Pick, Present, Rapier, Short Sword, Small Health Potion, Studded Legs, Studded Shield, The Rookie Guard (18) | 13.3 | no RME (Lua map fixes) | Bot runs of every Rookgaard quest and chest; fix Bear Room lever uid 1056 and Goblin Temple uids 14049/14050 (Lua map fixes, or confirm another handler); Rookie Guard gaps (Asralius scene, Seymour placeholder line, mission 1 empty state). Run after or together with the parallel Isle of Destiny build (Rookgaard NPC lines and the Rookie Guard log point to it). Shared files: Rookgaard NPC files, chest.lua Rookgaard groups, scripts/actions/rookgaard, catalog 042. |
| P0-A2 | Dawnport start | Dawnport, Tutorial (2) | 8 | Menesto: needs a map tile (z13) or an owner decision to skip | Whole-island bot run of the Dawnport Quest (8 missions, vocation trial, Inigo path already fixed), Inigo level-10+ line; decide on the Menesto offline tutorial (spot 32076,31846,13 has no tile). Shared files: dawnport/*, movements/others/dawnport_*, catalog 041. |
| P0-B | Monk path: The Way of the Monk + Blue Valley | The Way of the Monk (1) | 4 | mapaudit first; RME or a map import if Blue Valley pieces a monk needs are missing | Walk all 10 shrines on OUR map (Canary #4057: 3 unreachable), use the 15.11 shrine 6 place; diff Crystal 4.1.7 the_way_of_the_monk (blue valley teleports, dawnport shrines); check the 33% of Blue Valley that is missing and the floor-6 part. Shared files: the_way_of_the_monk/shrines.lua, scripts/blue_valley, Blue Valley NPCs. |
| P0-C1 | Djinn factions + Friends and Traders | The Blessed Stake, The Djinn War - Efreet Faction, The Djinn War - Marid Faction, The Mermaid Marina, The Sweaty Cyclops (5) | 11 | no | End-to-end bot runs of both Djinn factions (trade unlock, Factions log empty states) and the three Friends and Traders missions (Sweaty Cyclops forging trade, Mermaid Marina, Blessed Stake). Carried lower-tier rows: The Blessed Stake Quest (P2), The Mermaid Marina Quest (P2), The Sweaty Cyclops Quest (P1). Shared files: Djinn NPCs, catalogs 007/008/019/020. |
| P0-C2 | Rashid, Postman, Paw and Fur | Killing in the Name of..., The Postman Missions, The Travelling Trader (3) | 12 | no | End-to-end bot runs: The Travelling Trader (Rashid weekday placement), The Postman Missions (Hall of Fame classic, cheaper boats), KitN boss rooms (3 flame positions on no tile; Canary #2730 Snapper count). Shared files: Rashid, Postman NPCs, Grizzly Adams, catalogs 011/024/027. |
| P0-D | Travel and access gates II (Explorer Society, Shattered Isles, Barbarian Test) | Barbarian Test, The Explorer Society, The Shattered Isles (3) | 9 | Nargor floor-6 piece missing (check what players need) | End-to-end bot runs of The Explorer Society (teleports, Calassa), The Shattered Isles (17 missions, reputation nil values; Nargor floor-6 gap), Barbarian Test. Shared files: catalogs 022/025/028; Liberty Bay/Svargrond NPCs. |
| P0-E | Known-bug sweep | In Service of Yalahar, The Ancient Tombs (2) | 10 | ISoY 4th chest position needs real coordinates (TibiaMaps) - Lua map fix | Missing monster types (Spark of Destruction2 - HoD, Slime Summon - Ancient Tombs, Lizard Dragon Priest2 - WotE, Death Reaper - Dark Trails); Quest Log lint over all 54 catalogs (the 22 nil values: Bigfoot, Explorer Society, Shattered Isles, Postman, Factions, Dream Courts, White Raven, Spirithunters, OAQ, Lion's Rock, To Appease the Mighty, Grave Danger...); In Service of Yalahar 4th chest uid 30091 + demon teleports 4244/4245; Elemental Spheres aid 9029; Koshei bag aid 40532; Cults placeholders (Q1-024). Static checks first, then targeted bot checks. Carried lower-tier rows: The Ancient Tombs Quest (P1). (row sum 8 h; batch estimate includes the Quest Log lint and the 4 monster types done for other rows) Shared files: monster/*, scripts/spells/monster/*, lib/core/quests/catalog/*. |
| P0-F | Kilmaresh repair + Grave Danger | Citizen of Issavi Outfits, Grave Danger, Hand of the Inquisition Outfits, Kilmaresh (4) | 16 | dead hooks need map positions (Lua map fixes; RME only if tiles are missing) | Saideh's part (The Revenge of the Ogres), the 16 dead aids/uids (find real positions), Crowned Tree gift, Empress audience, Aspiring Oracle/Wanted/A Shark in Need check, Quest Log, Citizen of Issavi outfit; then Grave Danger verify (King Zelos team check, dead aids 36568/36569/14561, QL states). Crystal 4.1.7 kilmaresh as a lead. Carried lower-tier rows: Hand of the Inquisition Outfits Quest (P1). Shared files: kilmaresh_quest/*, grave_danger_quest/*, Storage.Quest.U12_20.*, Issavi NPCs. |
| P0-G | Roshamuul repair (MAP-003) | Dream Warden Outfits, Roshamuul (2) | 5 | yes: destinations + possibly the floor-6 piece (RME/map import or Lua teleports) | 36 ruined stairs destinations (TibiaMaps coordinates), resonance chamber positions, Upper Roshamuul floor-6 gap; then Roshamuul Quest + Dream Warden outfit verify. Carried lower-tier rows: Dream Warden Outfits Quest (P1). Shared files: roshamuul_quest/*, movements/roshamuul, actions/roshamuul. |
| P0-H1 | Gnome chain verify (Bigfoot's Burden + Dangerous Depths) | Bigfoot's Burden, Dangerous Depths, Makeshift Warrior Outfits (3) | 9 | no | GM-boosted bot runs: Bigfoot's Burden recruitment + warzones 1-3 (nil QL states, crystal ids 35443), Dangerous Depths warzones 4-6, Makeshift Warrior outfit. Carried lower-tier rows: Makeshift Warrior Outfits Quest (P1). Shared files: bigfoot_burden/*, dangerous_depth/*, gnome NPCs, Storage U9_60/U11_50. |
| P0-H2 | Forgotten Knowledge + Heart of Destruction verify | Forgotten Knowledge, Heart of Destruction (2) | 14 | no | Fix HoD (Spark of Destruction2, from P0-E) then GM-boosted runs of both chains; FK Q1-016 bosstiary credit. Note: imbuements are not quest-gated on our server. Shared files: forgotten_knowledge/*, heart_of_destruction/*. |
| P0-J1 | Soul War | Revenant Outfits, Soul War (2) | 11 | no | GM-boosted run of the Goshnar chain (taints, Ebb and Flow, megalomania), Quest Log, entrance gate decision (today level 250 only), Revenant outfit; compare Crystal #612/#875/#265/#131/#497 per mechanic. Carried lower-tier rows: Revenant Outfits Quest (P1). Shared files: soul_war/*, lib/quests/soul_war.lua. |
| P0-J2 | Feaster of Souls | Feaster of Souls, Poltergeist Outfits (2) | 11 | no | GM-boosted run of the 4 bosses, Brain Head spawn (Crystal #389, Canary #3479), Quest Log, entrance gate decision, Poltergeist outfit. Carried lower-tier rows: Poltergeist Outfits Quest (P1). Shared files: feaster_of_souls/*. |
| P0-K | Ferumbras' Ascension | Ferumbras' Ascension, Rift Warrior Outfits (2) | 11 | dead aids: confirm obsolete or place by Lua | Check 7 boss teleport aids 24830-24836 + Shulgrax lever 34301 (dead on the map), Quest Log, GM run; Rift Warrior outfit. Carried lower-tier rows: Rift Warrior Outfits Quest (P1). Shared files: ferumbras_ascension/*. |
| P0-L1 | The Secret Library | The Secret Library (1) | 10 | no | Forcefield to the Furious Scorpion (Canary #3259 / Crystal #318), Lokathmor/Ghulosh decision (Q3-021), ~30 unscripted objects (uids 1073-1100, portal aids 64020-64027), dead aids 4951/4901, Quest Log questlines (#3478), Oberon phases. Shared files: the_secret_library_quest/*. |
| P0-L2 | Cults of Tibia | Cults of Tibia (1) | 10 | no | Misguided amulet pre-charge + client crash + kill counter + boss wall (Canary #3605, critical), Barkless/Leiden (#2066), Zarcorix rule (Q1-030), Quest Log placeholders (Q1-024), Fleshslicer spawn; read Crystal #787. Shared files: cults_of_tibia/*, catalog 038. |
| P0-M | Feyrist: Threatened Dreams + The Dream Courts | Dream Warrior Outfits, The Dream Courts, Threatened Dreams (3) | 15 | no | Dream Courts verify (+Crystal #749, Canary PR #4127 teleport test); Threatened Dreams side missions (Tooth Fairy, Grumpy Stone; Crystal #744/#595); Dream Warrior outfit. Sweet Dreams/Candia (13.40) stays P2 (no NPC files). Carried lower-tier rows: Dream Warrior Outfits Quest (P1), Threatened Dreams Quest (P1). Shared files: threatened_dreams/*, the_dream_courts_quest/*, Feyrist NPCs. |
| P0-N | Primal Ordeal + Rotten Blood levers verify | Fire-Fighter Outfits, Primal Ordeal (2) | 5 | no | Primal Ordeal levers, hazard, Gnominer, QL; Rotten Blood boss levers (4 unscripted levers aid 54502-54505); Fire-Fighter outfit. Building the full Rotten Blood quest is P2-E. Carried lower-tier rows: Fire-Fighter Outfits Quest (P1). Shared files: primal_ordeal_quest/*, the_primal_ordeal/*, rotten_blood_quest/*. |

### P1 batches (~209 h)

| Batch | Title | Quests | Hours | Map / RME | Scope and order notes |
|---|---|---|---:|---|---|
| P1-A1 | Demon chain (Hall of Fame classics I) | Demon Helmet, Demon Outfits, The Annihilator, The Demon Oak (4) | 10 | no | Bot runs: The Annihilator, Demon Helmet, The Demon Oak, Demon Outfits (Avar Tar); Hall of Fame last-step triggers; The Ultimate Challenges log entries for Annihilator/Demon Oak. Shared files: the_annihilator, demon_oak, demon_helmet; Avar Tar, Oldrak. |
| P1-A2 | Pits of Inferno + Inquisition (Hall of Fame classics II) | The Inquisition, The Pits of Inferno, Vampire Hunter (3) | 15 | no | Bot runs: The Pits of Inferno (Bazir maze PR #4109), The Inquisition (no monk prize: Canary #4091 - real Tibia gives Monks a reward; needs a 10th chest), Vampire Hunter (+ its Inquisition log mission); Hall of Fame triggers. Shared files: the_pits_of_inferno_quest, the_inquisition_quest; Henricus, Storkus, the guards. |
| P1-B1 | Zao opener (Hall of Fame classics III) | An Uneasy Alliance, Children of the Revolution, The New Frontier, Tomes of Knowledge, Unnatural Selection, Warmaster Outfits (6) | 18 | no | The New Frontier (Wyrdin fix: Canary #3447 / Crystal #645), Tomes of Knowledge, Unnatural Selection, An Uneasy Alliance (+QL), Children of the Revolution, Warmaster outfit. Shared files: the_new_frontier, children_of_the_revolution, unnatural_selection, an_uneasy_alliance; Farmine/Zao NPCs. |
| P1-B2 | Wrath of the Emperor + The Spirit Will Get You | The Spirit Will Get You, Wayfarer Outfits, Wrath of the Emperor (3) | 15 | A Sleeping Dragon spot (33242,31213,10) has no tile - check | WotE fix (Chizzoron summon type, mission 1 lights; Crystal #952) and run; BUILD The Spirit Will Get You; Wayfarer addons. Shared files: wrath_of_the_emperor/*, Zao NPCs. |
| P1-C | Svargrond (Ice Islands, arena, minis) | Barbarian Arena, Berserk Potion, Fishing Box, Formorgar Mines Hoist, Formorgar Mines, Frost Dragon, Inukaya, Lion Trophy, Mastermind Potion, Norseman Outfits, Sinatuki, Skeleton Decoration, The Hunt for the Sea Serpent, The Ice Islands, Waterskin of Mead (15) | 14.7 | no | Barbarian Arena (3 modes, Hall of Fame Warlord), The Ice Islands (Hjaern shard sale, jug Canary #3770), Norseman, Hunt for the Sea Serpent (bait sale), Formorgar Mines Hoist, Svargrond-area chest minis (Berserk/Mastermind/Waterskin/Lion Trophy/Frost Dragon/Formorgar/Skeleton/Inukaya/Sinatuki/Fishing Box). Carried lower-tier rows: Berserk Potion Quest (P2), Fishing Box Quest (P2), Formorgar Mines Quest (P2), Frost Dragon Quest (P2), Inukaya Quest (P2), Lion Trophy Quest (P2), Mastermind Potion Quest (P2), Sinatuki Quest (P2), Skeleton Decoration Quest (P2), Waterskin of Mead Quest (P2). Shared files: svargrond_arena, the_ice_islands_quest, formogar_mine_hoist; Hjaern, Captain Haba, Halvar. |
| P1-D | Classic NPC addon quests I (Thais/Carlin/Venore NPCs) | Barbarian Outfits, Beggar Outfits, Citizen Outfits, Hunter Outfits, Knight Outfits, Mage Outfits, Nobleman Outfits, Summoner Outfits, Warrior Outfits, Wizard Outfits (10) | 10 | no | Bot flows for Citizen, Hunter, Knight, Mage, Summoner, Warrior, Barbarian, Beggar, Nobleman, Wizard addons; OAQ log values (headgear value 11). Shared files: Outfit and Addon Quests catalog 012; NPCs Hanna, Lubo, Elane, Gregor, Morgan, Sam, Lynda, Myra, Zoltan, Trisha, Cornelia, Ajax, Bron, Hugo, Simon, Irmana, Lugri. |
| P1-E | Classic and later NPC outfits II | Afflicted Outfits, Assassin Outfits, Battle Mage Outfits, Brotherhood Outfits, Cave Explorer Outfits, Crystal Warlord Outfits, Druid Outfits, Elementalist Outfits, Falconer Outfits, Festive Outfits, Golden Outfits, Nightmare Outfits, Oriental Outfits, Pirate Outfits, Royal Costume Outfits, Shaman Outfits, Soil Guardian Outfits (17) | 17 | no | Druid, Oriental, Pirate, Shaman (QL value 2), Assassin, Afflicted, Elementalist (FIX: no grant found), Brotherhood, Nightmare, Crystal Warlord, Soil Guardian, Cave Explorer, Festive, Battle Mage, Falconer, Golden, Royal Costume. Carried lower-tier rows: Battle Mage Outfits Quest (P2), Falconer Outfits Quest (P2), Festive Outfits Quest (P2), Golden Outfits Quest (P2), Royal Costume Outfits Quest (P2). Shared files: catalog 012, storages U7_8.* / U9_1 / U11_x; NPCs Ceiron, Chondur, Hairycles, Duncan, Habdel, Gnomally, Gnommander, Dedoras, Walter Jaeger, Percybald. |
| P1-F1 | Classic guild quests | Secret Service, Spike Tasks, The Thieves Guild, The White Raven Monastery (4) | 10 | no | The Thieves Guild (Crystal #617, beware #954), Secret Service, The White Raven Monastery (Isle of the Kings), Spike Tasks. Shared files: the_thieves_guild_quest, thieves_guild, secret_service, spike_tasks. |
| P1-F2 | Edron/Thais classics | Dreamer's Challenge, Elemental Spheres, What a Foolish (3) | 12 | no | Dreamer's Challenge (+ which log: "Factions"), Elemental Spheres (+QL), What a Foolish Quest. Shared files: dreamers_challenge_quest, elemental_spheres, what_a_foolish_quest. |
| P1-F3 | Tiquanda/Darama classics | Liquid Black, The Ape City, The Queen of the Banshees (3) | 12 | no | The Ape City (Crystal #602), Liquid Black (+QL), The Queen of the Banshees. Shared files: the_ape_city, liquid_black, the_queen_of_the_banshees. |
| P1-F4 | Kazordoon-area classics | The Desert Dungeon, The First Dragon, The Hidden City of Beregar, The Paradox Tower (4) | 16 | no | The Hidden City of Beregar (cracks Canary #3534, mine objects), The Paradox Tower (reward exclusivity), The First Dragon (gems/plants aids), BUILD Desert Dungeon (Adrenius' questions). Carried lower-tier rows: The Desert Dungeon Quest (P2). Shared files: the_hidden_city_of_beregar, the_paradox_tower, the_first_dragon, desert_dungeon_quest. |
| P1-G1 | Oramond + Rathleton | Glooth Engineer Outfits, Oramond, Rathleton (3) | 15 | Oramond dead ids: real positions needed | Oramond Quest (Dr Merlay letters, Emily, Henry; 35 aids + 7 uids registered but not on the map), Rathleton ranks/magistrate, Glooth Engineer outfit. Shared files: oramond/*, movements/oramond/*; Oramond NPCs. |
| P1-G2 | Dark Trails, Hero of Rathleton, Twenty Miles | Dark Trails, Hero of Rathleton, Twenty Miles Beneath the Sea (3) | 18 | Seacrest Grounds presence to check | Dark Trails (Death Reaper type, Jondrin necrometer sale, QL), Hero of Rathleton (QL, Glooth Glider blueprint), BUILD Twenty Miles Beneath the Sea (Mr Brandon's ring, Guardian "assist", Seacrest access). Shared files: dark_trails/*, hero_of_rathleton/*. |
| P1-H | Vengoth: Blood Brothers port | Blood Brothers, Yalaharian Outfits (2) | 11 | Vengoth castle map check (Crystal #642 needed a map update) | Port Crystal #642/#652 (all missions, Arthei, Armenius), check Vengoth castle objects on OUR map first, spawn A Fading Memory/Garzon/A Wandering Soul; Yalaharian outfits. Shared files: new blood_brothers folder, catalog 046, Yalahar/Vengoth NPCs. |
| P1-I | A Pirate's Tail bosses port | A Pirate's Tail, Rascoohan Outfits (2) | 11 | no | Port Tentugly/Ratmiral mechanics from Crystal 4.1.7 a_pirates_tail_quest + Canary PR #4135 (fix its phase-1 reward bug first); Krakoloss mount + familiar rewards; Rascoohan outfit. Rascacoon village NPCs stay P2. Shared files: a_pirates_tail/*. |
| P1-J | Pilgrimage of Ashes | Pilgrimage of Ashes (1) | 4 | no | BUILD the blessing-discount Tibia Tales mission (early-game utility). Shared files: catalog 031 (Tibia Tales numbering), blessing NPCs. |

### P2 batches (~307 h)

| Batch | Title | Quests | Hours | Map / RME | Scope and order notes |
|---|---|---|---:|---|---|
| P2-A | Yalahar missing quests | Shadows of Yalahar, The Isle of Evil, Top of the City (3) | 18 | Isle of Evil area presence to check | PORT Shadows of Yalahar (Crystal main #906) and The Isle of Evil (Crystal #919; Lua timer instead of C++ #915), BUILD Top of the City (Jimmy). Shared files: new folders; Milos/Boveas/Dreadeye/Scutty/Telas/Rapanaio/Jimmy NPCs. |
| P2-B1 | Mid-size mainland quests verify | A Father's Burden, Hot Cuisine, Sea of Light, The Gravedigger of Drefia (4) | 13 | no | A Father's Burden, Hot Cuisine, Sea of Light, The Gravedigger of Drefia (+QL). Shared files: fathers_burden, hot_cuisine, sea_of_light, the_gravedigger_of_drefia. |
| P2-B2 | Small mainland quests | Krailos, Rottin Wood and the Married Men, Sam's Old Backpack, The Great Dragon Hunt, The Lost Brother, The Outlaw Camp, The Tainted Souls (7) | 10 | no | Verify Rottin Wood (+QL), Sam's Old Backpack, The Great Dragon Hunt, The Outlaw Camp, The Tainted Souls; FIX The Lost Brother (asura mirror aid 12441); BUILD Krailos missions (Grubokk's revolt) + QL. Carried lower-tier rows: The Tainted Souls Quest (P3). Shared files: separate small folders; Adventurers Guild catalog 040. |
| P2-B3 | Missing classic NPC quests | Kissing a Pig, Loose Ends, The Repenters, The Scatterbrained Sorcerer (4) | 16 | Scatterbrained: Eclesius' CipSoft spot has no tile | BUILD Kissing a Pig, Loose Ends (15.11 version, not the 15.24 Oblivis change), The Repenters (Ashari), The Scatterbrained Sorcerer (A Frog, Grodrik). Shared files: new folders; NPC files exist. |
| P2-C1 | Tibia Tales sweep: verify + log | Against the Spider Cult, An Interest In Botany, Arito's Task, Hidden Threats, Into The Bone Pit, Jack to the Future, Koshei the Deathless, Lion's Rock, Rest in Hallowed Ground, Spirithunters, The Cursed Crystal, The Exterminator, The Ultimate Booze, Tibia Tales, To Appease the Mighty, To Blind the Enemy, To Outfox a Fox, Tower Defence, Troll Sabotage (19) | 22 | no | Verify every Tibia Tales member we have; add Koshei, To Blind the Enemy, Tower Defence, Troll Sabotage to the log without gaps; fix nil values. Shared files: catalog 031 (also edited by the Ravenous Madness build - run after it lands). |
| P2-C2 | Tibia Tales sweep: missing missions | Machinery of War, Nomads Land, Research and Development, Steal From Thieves, Treasure Hunt (5) | 14 | Steal From Thieves chest position | BUILD Machinery of War, Nomads Land, Research and Development, Treasure Hunt; FIX Steal From Thieves (chest aid 19910 not on the map). Shared files: catalog 031, new small scripts. |
| P2-E | Rotten Blood full quest | Decaying Defender Outfits, Rotten Blood (2) | 21 | no | PORT from Crystal 4.1.7 rotten_blood_quest (main uses 15.2x ids), Pale Worm (Canary #3875), A Bloodshade/Altar NPCs, Quest Log, Decaying Defender; Bakragore's Final Taint stays out (D38/D55). Shared files: rotten_blood_quest/*. |
| P2-F | 20 Years a Cook | 20 Years a Cook, Draccoon Herald Outfits (2) | 21 | entry room 33259,31421,15 unreachable; Boss Lairs z15 | BUILD with NPCs The Draccoon, Cheaty, Secretive Rascoohan (no source anywhere), Nimmersatt's Breeding Ground entry, Draccoon Herald outfit; reopen the Moon Hunt. 2-3 chats. Shared files: new folder; Venore/Kazordoon NPCs. |
| P2-G1 | Bounac pack I: The Order of the Lion | The Order of the Lion (1) | 10 | Bounac village presence on our map to check (mapaudit BOX) | Import the Bounac village NPCs (Crystal 4.1.7 has 13 of them; Lesh the Seer only in main; John the Carpenter nowhere) and PORT the_order_of_lion_quest (12 files) + Quest Log. Shared files: the_order_of_lion, new Bounac NPC files. |
| P2-G2 | Bounac pack II: Adventures of Galthen | Adventures of Galthen, Ancient Aucar Outfits, Royal Bounacean Advisor Outfits (3) | 25 | Iksupan east strip exists; Boss Lairs z15 partial | BUILD Galthen and the Lost Queen + City of Gold, Ancient Aucar and Royal Bounacean Advisor outfits; Yselda, Ahau's Dead Chamberlain, Captive Forest Fury have no source. XL, 2 chats. Shared files: adventures_of_galthen/*. |
| P2-H1 | No Rest for the Wicked | Fiend Slayer Outfits, No Rest for the Wicked (2) | 11 | city-underground NPC spots (Alberto, Emilio, Fabiana, Agostina, Lorenzo) have no tiles | PORT Crystal 4.1.7 no_rest_for_the_wicked (8 files), Azzilon NPCs (Ortelio, The Forgemaster from Crystal), gate decision, Fiend Slayer outfit. Shared files: no_rest_for_the_wicked/*. |
| P2-H2 | Between the Lines | Between the Lines, Illuminator Outfits (2) | 21 | yes: Book World spot missing tile | Book World map/teleports, NPCs, quest, Illuminator outfit. XL. Shared files: new folder. |
| P2-I1 | Too Hot to Handle | Too Hot to Handle (1) | 20 | yes: Grotto of the Lost / Dwelling of the Forgotten z15 | Kazordoon crypts z15 (missing on our map), GNOPS NPCs, quest, Eldritch Caskets. XL. Shared files: too_hot_to_handle_quest/*. |
| P2-I2 | War Against the Hive + Insectoid outfits | Insectoid Outfits, War Against the Hive (2) | 14 | no | BUILD Orockle's Hive tasks and the Insectoid outfit; Hive Born world change is P3. Shared files: new folder; Orockle. |
| P2-J1 | The Cradle of Monsters (rest) | The Cradle of Monsters (1) | 20 | Deeper Ingol presence to check | Missions 2+, apparatus puzzle, Ingol NPCs (no source anywhere), Lower Ingol access, Mutated Abomination mount. XL. Shared files: cradle_of_monsters/*. |
| P2-J2 | Podzilla | Podzilla, Rootwalker Outfits (2) | 21 | Podzilla area presence to check | NPCs (no source), quest, Rootwalker outfit. XL. Shared files: new folder. |
| P2-J3 | Within the Tides (Marapur) | Within the Tides (1) | 20 | Marapur underground (Temple of the Moon Goddess) probably missing | All 11 Marapur NPCs (no source), quest, gate decision, Giant Beaver mount. XL. Shared files: marapur/*. |
| P2-K | Classic chest sweep | Adorned UH Rune, Alawar's Vault, Barbarian Axe, Battle Axe, Behemoth, Berserker Treasure, Black Knight, Blood Herb, Braindeath, Circle Room, Crusader Helmet, Crystal Wand, Darashia Dragon, Dark Armor, Dead Archer, Deeper Fibula, Demona Ring, Devil Helmet, Double Hero, Draconia, Dragon Tower, Edron Goblin, Elephant Tusk, Elvenbane, Emperor's Cookies, Explorer Brooch, Fanfare, Fire Axe, Geomancer... (86) | 10 | no | One automated audit of startup/tables/chest.lua (item at itemPos, uid/aid set at startup, reward once) plus bot visits of the map chests the table does not cover; ~80 classic chest quests. Carried lower-tier rows: Braindeath Quest (P3), Kingdom of Kormarak Quest (P3), Nightmare Teddy Quest (P3), Small Ruby Quest (P3), Small Sapphire Quest (P3), Tinder Box Quest (P3), Voodoo Doll Quest (P3). (row sum 25.8 h; batch estimate assumes one automated chest.lua audit plus visits) Shared files: startup/tables/chest.lua, quest_system1/2. |

### P3 batches (~98 h)

| Batch | Title | Quests | Hours | Map / RME | Scope and order notes |
|---|---|---|---:|---|---|
| P3-A | World changes and mini world changes | Awash World Change, Bank Robbery Mini World Change, Bored Mini World Change, Chakoya Iceberg Mini World Change, Chyllfroest Mini World Change, Deeplings World Change, Demon Wars World Change, Devovorga's Essence Mini World Change, Down the Drain Mini World Change, Fire from the Earth Mini World Change, Fury Gates Mini World Change, Hive Born World Change, Hive Outpost Mini World Change, Horse S... (38) | 20 | Dark Void (Devovorga) missing | Decide which to run; verify the four that run (Fury Gates, Nightmare Isles, Oriental Trader, Their Master's Voice) and Mage's Tower/Horse Station/Mummy's Curse; fix Deeplings (Q1-020). Shared files: scripts/world_changes/*. |
| P3-B | Obscure minis | Asura Palace, Cartography 101, Hunting for Tokens, Treasure Island (4) | 7 | no | Asura Palace, Cartography 101, Hunting for Tokens, Treasure Island. Shared files: -. |
| P3-C1 | 25 Years of Tibia | 25 Years of Tibia, Formal Dress Outfits (2) | 21 | yes | Temporal Tides map, MUD, Lord Retro, Formal Dress. XL. Shared files: -. |
| P3-C2 | Bloody Tusks | Bloody Tusks (1) | 20 | yes | Norcferatu Fortress + Dungeons map import, NPCs, Gloom Maw mount. XL. Shared files: -. |
| P3-C3 | Mystery of the Valley | Mystery of the Valley (1) | 10 | no | Three pieces, Lai NPC. L. Shared files: -. |
| P3-C4 | Opticording Sphere / The Cube | Opticording Sphere (1) | 20 | yes | The Cube z14 map, walls of testimony. XL. Shared files: -. |

### Order and dependencies

- **Parallel chat first:** the game content chat builds Ravenous Madness (now), then the Isle of Destiny route, Goblin Merchant, Venore Daily Tasks and The Curse Spreads. Do not touch `lib/core/quests/catalog/031_tibia_tales.lua`, `startup/tables/door_quest.lua`, `Storage.Quest.U9_80.*`, the Venore/Thais N3 files or Grimvale files until those land. That moves **P2-C1/C2 (Tibia Tales)** after Ravenous Madness, and **P0-A1 (Rookgaard)** together with or after the Isle of Destiny build (the Rookie Guard log and Rookgaard NPCs point to it).
- **P0-E (bug sweep) before P0-H2 and P1-B2/P1-G2/P1-F3**: it fixes the monster types those batches need (Spark of Destruction2, Lizard Dragon Priest2, Death Reaper, Slime Summon) and the Quest Log nil values every verify would trip on.
- **P0-F (Kilmaresh) before Grave Danger verify** (same batch) - Grave Danger uses Kilmaresh floors and Storage U12_20.
- **P0-M (Feyrist):** Threatened Dreams before Dream Courts (Feyrist access).
- **P1-A1 / P1-A2:** Demon Outfits needs Annihilator + Demon Helmet + Demon Oak (all in P1-A1); The Pits of Inferno is a prerequisite of The Inquisition (both in P1-A2). The two batches are independent of each other.
- **P1-B1 before P1-B2:** New Frontier and Children of the Revolution gate Wrath of the Emperor.
- **P2-G1 before P2-G2:** Galthen needs The Order of the Lion and the Bounac NPCs.
- **P0-H1 before P2-I1:** Too Hot to Handle needs Bigfoot's Burden.
- **P2-J3 (Marapur) before any Primal Ordeal part that needs Within the Tides.**
- **Map work (RME or a map import, owner exception) is needed for:** P0-B (if Blue Valley parts a monk needs are missing), P0-G (Roshamuul floor-6 piece / stairs), P2-H2 (Book World), P2-I1 (Kazordoon crypts z15), P2-F (Nimmersatt entry), P3-C1 (Temporal Tides), P3-C2 (Norcferatu), P3-C4 (The Cube). Lua map fixes (items, aids, teleports at startup) are enough for P0-A1, P0-E, P0-F, P0-K, P1-G1, P2-C2.

## 8. Quests that need missing map areas or NPC villages

| Area (G-mapspace / map.dat) | What is missing | Quests blocked |
|---|---|---|
| Blue Valley (Quirefang, area 507) | 67% of floor-7 land present, floor-6 part missing | The Way of the Monk (P0) - check whether shrines/teleports a monk needs are in the missing part |
| Upper Roshamuul floor 6 (33568-33655,32264-32327) | floor-6 piece missing; 36 ruined stairs without destinations (MAP-003) | Roshamuul Quest (P0), Dream Warden outfit |
| Nargor floor 6 (31896-31935,32800-32903) | floor-6 piece missing | The Shattered Isles (P0) - check impact |
| Norcferatu Fortress + Dungeons (Zao, area 511) | 7% present; dungeons z10-15 missing; Anaztassja Moroia | Bloody Tusks (P3) |
| Temple of Light (Thais region, area 293) | 0% present; NPC Lucius | unclear (The Lightbearer world quest names Lucius) - needs a human check |
| Temporal Tides (33328,30986,15) | underground spot missing; NPC MUD | 25 Years of Tibia + Formal Dress (P3) |
| Grotto of the Lost / Dwelling of the Forgotten (z15) | underground missing; GNOPS NPCs | Too Hot to Handle (P2) |
| The Cube (33824-33938,32496-32525,z14) | underground missing | Opticording Sphere / Mysterious Ornate Chest (P3) |
| Book World (32541,32519,8) | NPC spot without tile; Book World NPCs | Between the Lines + Illuminator (P2) |
| The Dark Void (32888,31534,10) | missing tile; Dread Guardian | Devovorga's Essence (P3), Rise of Devovorga (out of scope) |
| Boss Lairs (z15, 64% present) | Yselda, Cheaty, Rascalio, wounded Atui, Gnomish Operatives | Adventures of Galthen, 20 Years a Cook, Podzilla, Primal Ordeal |
| Nimmersatt's Breeding Ground entry (33259,31421,15) | unreachable; trashcan 44563 unscripted (LP L315(2)) | 20 Years a Cook (P2), Moon Hunt closed |
| Zao A Sleeping Dragon (33242,31213,10) | CipSoft NPC spot without tile (our NPC may stand elsewhere) | Wrath of the Emperor / The Spirit Will Get You (P1) - check |
| Thais underground: Eclesius (32291,32294,10), Lorenzo, Ghost Captain | NPC spots without tiles | The Scatterbrained Sorcerer (P2); Lorenzo/Ghost Captain unknown |
| City undergrounds: Alberto (Kazordoon z12), Emilio (Edron Castle z9), Fabiana (Rathleton z9), Agostina (Ankrahmun z10) | NPC spots without tiles | probably No Rest for the Wicked / Azzilon events (P2) - unconfirmed |
| Dawnport: Menesto (32076,31846,13) | spot without tile; NPC not placed | Tutorial (P0, owner decision) |
| Oskayaat (Tiquanda) | crack "too narrow" (MAP-015, map edit); 5 NPCs without files | Grimvale Quest - Paradise Lost part (not covered by any batch; see section 11) |

| NPC village / pack (no NPC files) | Count | Source available | Quests blocked |
|---|---:|---|---|
| Bounac (Vandura) | 21-24 | Crystal 4.1.7 has 13 (Innkeeper Alphonse, Bounac Guard, Dal, Evrard(+the Miller), Fitzmaurice, Fral, Jehan, Kesar the Younger, Kesar's Valet, Onfroi, Wes); Lesh the Seer in main; John the Carpenter nowhere | The Order of the Lion, Adventures of Galthen, Royal Bounacean Advisor |
| Marapur (Silvertides, Moonfall) | 11 | none | Within the Tides (+ part of Primal Ordeal) |
| Rascacoon + Kilmaresh coast | 10 | none | A Pirate's Tail (village part), Rascoohan, Kilmaresh (Taya) |
| Candia + Chocolate Mines + Dessert Dungeons (Feyrist) | 14 | none | Threatened Dreams - Sweet Dreams (13.40) |
| Dream Labyrinth (Feyrist) | 13 | none | unclear - probably Threatened Dreams/Dream Courts extensions (needs a human check) |
| Book World (Edron) | 8 | Quill (4.1.7), Omniphant (main) | Between the Lines |
| Azzilon events (Edron) | 7-8 | Ortelio, The Forgemaster (4.1.7) | No Rest for the Wicked, Fiend Slayer |
| Ingol / Deeper Ingol (Roshamuul) | 9 | none | The Cradle of Monsters |
| Podzilla Maw / Stalk (Oramond) | 4-5 | none | Podzilla, Rootwalker |
| Kazordoon crypts (Antrum, Grotto, Dwelling, THtH) | 8 | none | Too Hot to Handle |
| Vengoth Mountain Caves + Norcferatu | 6 | Anaztassja Moroia, an orchish ancestor spirit (4.1.7) | Bloody Tusks |
| Oskayaat | 5 | none | Grimvale Quest - Paradise Lost |
| 20 Years a Cook cast | 3 | none (The Draccoon, Cheaty, Secretive Rascoohan) | 20 Years a Cook, Draccoon Herald |

Unspawned NPC files with a quest role (cheap to place): A Fading Memory (Blood Brothers), A Frog + Grodrik (Scatterbrained Sorcerer), Jimmy (Top of the City), Gnominer (Primal Ordeal), Salbra/The Destiny Seer/Willow (Isle of Destiny, parallel chat), Menesto (Tutorial).

## 9. Seasonal events and world changes

Our event calendar (`deploy/EVENT-CALENDAR.md`, `data/json/eventscheduler/events.json`) runs only rate weekends, Holiday Double XP, the Full Moon and Feroxa. No seasonal world quest runs. `scripts/world_changes/` runs Fury Gates, Nightmare Isles, Oriental Trader, Their Master's Voice, the Grimvale respawn event and NPCs by day time.

| Quest | Category | Status | Runs on our server | Note |
|---|---|---|---|---|
| A Piece of Cake | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal/world quest not running on LunarisOT (owner calendar D20 has rate events only) |
| A Pirate's Death to Me | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal/world quest not running |
| Annual Autumn Vintage | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| Awash World Change | world change | MISSING | no | world change not running on our server |
| Bank Robbery Mini World Change | mini world change | MISSING | no | not running |
| Bewitched | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| Bored Mini World Change | mini world change | MISSING | no | storage empty; AR MON-021 open: Giant Spider Wyda never spawned, "Someone's Bored" has no source |
| Chakoya Iceberg Mini World Change | mini world change | MISSING | no | storage empty |
| Chyllfroest Mini World Change | mini world change | MISSING | no | storage empty |
| Deeplings World Change | world change | BROKEN | no | world change; access to more Quirefang areas |
| Demon Wars World Change | world change | MISSING | no | storage empty |
| Demon's Lullaby | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| Devovorga's Essence Mini World Change | mini world change | MISSING | no | storage empty; Dread Guardian no file |
| Down the Drain Mini World Change | mini world change | MISSING | no | storage empty |
| Fire from the Earth Mini World Change | mini world change | MISSING | no | Dragonling taming |
| Fury Gates Mini World Change | mini world change | LIKELY OK | yes (script present) | runs on our server |
| Grimvale Mini World Change | mini world change | LIKELY OK | yes (script present) | runs on our server |
| Hive Born World Change | world change | MISSING | no | storage empty |
| Hive Outpost Mini World Change | mini world change | MISSING | no | storage empty; Hive Outpost monsters exist |
| Horse Station World Change | world change | LIKELY OK | yes (script present) | horse rental appears always available (not a world change trigger) - verify intent |
| Insectoid Invasion World Change | world change | MISSING | no | storage empty |
| Jungle Camp Mini World Change | mini world change | MISSING | no | H4: the version Crystal has is 15.2x content |
| Kingsday Mini World Change | mini world change | MISSING | no | storage empty |
| Last Creep Standing | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| Lumberjack Mini World Change | mini world change | MISSING | no | storage empty; Chip no file |
| Nightmare Isles Mini World Change | mini world change | LIKELY OK | yes (script present) | runs on our server |
| Nimmersatt's Lair | seasonal | OUT-OF-SCOPE | no (not in events.json) | source of the Bottled Dragon Breath for Dragon Slayer |
| Nomads Mini World Change | mini world change | MISSING | no | storage empty |
| Noodles is Gone Mini World Change | mini world change | MISSING | no | storage empty |
| Orcsoberfest | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running; island not on our maps |
| Oriental Trader Mini World Change | mini world change | LIKELY OK | yes (script present) | runs on our server |
| Overhunting World Change | world change | MISSING | no | storage empty |
| Poacher Caves Mini World Change | mini world change | MISSING | no | storage empty |
| Rise of Devovorga | seasonal | OUT-OF-SCOPE | no (not in events.json) | one-time world quest |
| River Runs Deep Mini World Change | mini world change | MISSING | no | storage empty |
| Spider Nest Mini World Change | mini world change | MISSING | no | storage empty; Mamma Longlegs spell exists |
| Spirit Grounds Mini World Change | mini world change | MISSING | no | storage empty |
| Spring into Life | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| Stampede Mini World Change | mini world change | MISSING | no | storage empty |
| Steamship World Change | world change | MISSING | no | storage empty; Junkar not spawned |
| Swamp Fever World Change | world change | MISSING | no | storage empty |
| Thawing Mini World Change | mini world change | MISSING | no | storage empty |
| The Colours of Magic | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| The Fire-Feathered Serpent World Change | world change | MISSING | no | storage empty |
| The Lightbearer | seasonal | OUT-OF-SCOPE | no (not in events.json) | world quest not running |
| The Mage's Tower World Change | world change | LIKELY OK | yes (script present) | runs? (verify trigger) |
| The Mummy's Curse World Change | world change | PARTIAL | partly (scripts present, verify) | storage empty; actions/worldchanges/horestis_jars.lua + bosses_reward.lua exist |
| Their Master's Voice World Change | world change | LIKELY OK | yes (script present) | runs on our server; feeds Elementalist outfit items |
| Thornfire World Change | world change | MISSING | no | Crystal Wolf mount |
| Tibia Anniversary | seasonal | OUT-OF-SCOPE | no (not in events.json) | seasonal not running |
| Twisted Waters World Change | world change | MISSING | no | storage empty |
| Warpath Mini World Change | mini world change | MISSING | no | storage empty; Bibby Bloodbath monster exists |
| Winterlight Solstice | seasonal | OUT-OF-SCOPE | no (not in events.json) | real event runs mid-December, the launch month: owner decision whether to run it (sleigh mounts, Percht Raider outfit) |

Opportunity: **Winterlight Solstice** - the island map (`world/annual_events/winterlight_solstice/island.otbm`) and the Percht monsters are in the datapack, but nothing loads them. Real Tibia runs it from mid-December (our launch month); it would give the six Percht sleigh mounts and the Percht Raider outfit, which have no source today. Owner decision.

## 10. Crystal Server comparison (lead, not proof)

Where Crystal is clearly larger (likely more complete), by quest:

| Quest | Crystal | Ours | Use |
|---|---|---|---|
| A Pirate's Tail | 4.1.7 a_pirates_tail_quest 23 files / 1,934 lines (tentacles, Tentugly phases, Ratmiral, rum barrel) | 7 / 160 | P1-I port (+ Canary PR #4135 after fixing its reward bug) |
| Blood Brothers | 4.1.7 blood_brothers_quest 10 / 602 (PR #642/#652) | none (NPCs + log only) | P1-H port; check Vengoth castle objects first |
| The Order of the Lion | 4.1.7 the_order_of_lion_quest 12 / 469 + Bounac NPCs | 5 / 231, no NPCs | P2-G1 |
| No Rest for the Wicked | 4.1.7 no_rest_for_the_wicked 8 / 260 (Doomforge teleport, minibosses, rewards) | 1 / 27 (lever) | P2-H1 |
| Rotten Blood | 4.1.7 12 / 802; main 26 / 2,159 (main may use 15.2x ids) | 9 / 358 (levers) | P2-E: prefer 4.1.7 |
| Shadows of Yalahar | main shadows_of_yalahar_quest 9 / 667 (PR #906) | none | P2-A |
| The Isle of Evil | main the_isle_of_evil_quest 6 / 242 (PR #919; mission 4 needs C++ #915) | none | P2-A, Lua timer instead of #915 |
| Threatened Dreams | 4.1.7 16 / 749 (+ swan feather cloak) vs main 17 / 773 | 12 / 658 | P0-M diff (Crystal #744/#595) |
| The Way of the Monk | 4.1.7 4 / 177 (blue valley teleports, dawnport shrines) | 3 / 150 | P0-B diff |
| Forgotten Knowledge | 4.1.7 44 / 2,303 | 43 / 1,937 | P0-H2 diff |

Not better or basics only: 25 Years of Tibia (Lord Retro basics), Between the Lines (Book World teleporter only), A Piece of Cake (needs map work), candia_bosses (Sugar Daddy lever only). **Ours is larger** than Crystal for Grave Danger (25/1,735 vs 19/856), Grimvale (14/885 vs 10/519, our An Ancient Feud), Feaster of Souls (14/621 vs 11/534) and, slightly, Hero of Rathleton, Cradle of Monsters (Vasko), Primal Ordeal and the Spike tasks. Most other folders are near-identical copies (same Canary/OTServBR origin), so Crystal's value there lies in individual PRs (H4 s7), not folder size. Crystal has no folder at all for 20 Years a Cook, Too Hot to Handle, Within the Tides (beyond marapur basics), Podzilla, Cradle (beyond mission 1), Bloody Tusks (log/storages only in 4.1.7), Kissing a Pig, Loose Ends, Repenters, Scatterbrained, the missing Tibia Tales, world changes and seasonal quests (except A Piece of Cake in main).

## 11. Things the register could not decide (need a human or a deep audit)

- Whether every LIKELY OK row really works: 230 rows rest on static scans; 80+ classic chests are assumed to be map chests. Needs the P2-K chest audit and per-quest bot runs.
- Imbuement gating: real Tibia gates powerful imbuements behind FK/HoD/DD/Dream Courts; ours has `toggleImbuementShrineStorage = false` (all imbuements open). Keep (easier) or switch on (real)? If switched on, note a Canary bug: `imbuements.cpp:407` passes `getStorage() == -1` into `getStorageValue(...)` instead of comparing the result, so the check would not work as written.
- Real-Tibia entrance gates for areas that are open today (Feaster of Souls and Soul War check only level 250; Azzilon, Marapur, Falcon Bastion have no gate; LP L315(5) "decide in N4/N5").
- Dragon Slayer outfit: a real 13.21 quest reward, but STORE-AUDIT reserved it as a tournament/founder exclusive. Owner decision.
- Measuring Tibia (Discoverer outfit, 22 achievements) needs a map-exploration tracking system we lack - build one or leave it out.
- Menesto offline tutorial (Dawnport): build (needs a z13 tile) or keep Dawnport without it.
- Which seasonal world quests to run (Winterlight in December is ready on the map side; the others need NPCs and event code).
- Which world changes to run beyond the five that do (most are missing; Deeplings is broken).
- Our "Factions" quest log holds the Djinn greeting missions, while TibiaWiki lists "Factions" as the Dreamer's Challenge log. Check which is right for 15.11 before touching catalog 007.
- Paradox Tower reward exclusivity: chest.lua uses four separate reward storages (F-balance s9(2)); real Tibia allows two of four (H1). Verify on the map/teleports.
- Dead ids that may be obsolete rather than broken: Ferumbras boss teleports 24830-24836 + Shulgrax lever 34301, Koshei bag 40532, Oramond 35 aids + 7 uids, Beregar mine objects 50109-50199, First Dragon gems/plants 24891-24896, Kazordoon ore wagons 50245-50254. Needs a map look per id.
- Area/NPC attribution not confirmed: Temple of Light (0% on our map; which quest?), Dream Labyrinth NPCs, the city-underground NPCs Alberto/Emilio/Fabiana/Agostina/Lorenzo (probably Azzilon/NRftW), Oskayaat NPCs, Mystic Jaguar / Pegasus / Shellodon / Blazebringer / Phant mounts (which quest grants each in 15.11).
- Grimvale Quest - Paradise Lost (13.20: Oskayaat doors, training statues) is not designed by any chat and is not in a batch (it needs the Oskayaat map piece first, MAP-015). Add a batch once the map question is settled.
- Horse Station world change: horse rental seems always available (no trigger) - intended or not?
- Bakragore's Final Taint / promotion scrolls stay out by owner decision D38/D55 (not a canonical row; part of Rotten Blood).
- Krailos Quest scope: we only have the depot access movement; the real quest's missions (Grubokk's revolt and others) need a wiki pass before estimating.
- Rathleton Quest: the magistrate/voting flow was not traced (storage table empty) - may be partly in NPC dialogue.
- Treasure Island Quest and Hunting for Tokens: the wiki gives no clear reward/flow; check before building.

## 12. Side findings (for LAUNCH-PLAN.md, owner rule "track unfixed findings")

- Canary imbuement storage check bug (`src/creatures/players/imbuements/imbuements.cpp:407`, inactive while the toggle is off).
- Rookgaard: Bear Room lever uid 1056 and Goblin Temple uids 14049/14050 are registered but on no map item (H2 dead_uid) - first-days content.
- Missing monster types used by quest finales/summons: Spark of Destruction2 (HoD), Slime Summon (Thalas), Lizard Dragon Priest2 (Chizzoron), Death Reaper (Shargon).
- Outfits with no grant whose quest code exists in part: Elementalist (storages + Broken Servant Sentry), Citizen of Issavi (Kilmaresh).
- Steal From Thieves chest aid 19910 is on no map item.
- The player changelog claims "every quest works" (H2) - contradicted by this register; adjust the wording before the launch.
- AUDIT-REPORT open quest items (MAP-003, Q2-027, Q1-030, Q1-020) are still not in LAUNCH-PLAN (H2) - this register lists them in P0-G, P0-E, P0-L2 and P3-A.

## 13. H2 units not matched to a canonical quest

The Beginning, edron_rope, Moon Hunts, extension_mota, soulpit, Storage.Quest.U8_0.ShardsofAncientWinters, Storage.Quest.U8_2.TheMutatedPumpkin. (The Beginning = deprecated 8.2 tutorial; Moon Hunts = ours; soulpit = The Soul Pit system, not an H1 quest; edron_rope/extension_mota = helper scripts; Shards of Ancient Winters = a chest group without a TibiaWiki quest page in H1; The Mutated Pumpkin = Halloween creature.)

## 14. Column guide (JSON/CSV)

`n, id, title, category, type, version, level_required, level_recommended, region, real_quest_log, impact_rank, impact_note, our_units, h2_guess, match_confidence, our_quest_log, status, evidence, blockers, key_npc_check, crystal, crystal_larger, external_refs, rewards_at_stake, reward_tags, tier, next_action, effort, effort_hours_guess, batch, parallel_chat, runs_on_our_server, notes, wiki_url` (JSON also: `our_units_matched_h2`, `access_grants`, `implemented_date`, `effort_hours_if_built_later`). Next actions: VERIFY (bot run), FIX, PORT (from Crystal/Canary), BUILD, MAP, NPC, QL (Quest Log), DEFER.
