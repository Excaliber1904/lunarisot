# Quest Register: Real Tibia Quests up to 15.11

One row per real Tibia quest that belongs to our version (359 since P0-A2 added the Sanctuary of the Lizard God Quest on 2026-10-06; TibiaWiki, client 15.11 = builds up to
14 Oct 2025). Built by the quest research chat on 2026-10-04 from a static scan of our datapack (no quest was
walked through then, so nothing is VERIFIED yet). Plan and rules: `deploy/QUESTS-AND-CONTENT-PLAN.md` (Track A).
Full evidence per row (our units, Quest Log, Crystal Server leads, rewards, notes, TibiaWiki link):
`deploy/content-research/H3-register.json` / `.csv`; method and batch notes: `H3-register.md`.

**How to update:** the chat that works on a quest changes its row in the same commit as the fix: Status, Test
(the walkthrough test that proves it) and Commit; a batch row gets its chat date and final status. VERIFIED needs
a passing end-to-end bot test (and a human playtest for P0/P1 chains). Anything left unfixed also goes into
`deploy/LAUNCH-PLAN.md`. Effort and tiers are research guesses: correct them when the truth is known.

Statuses: VERIFIED (walkthrough test passes), LIKELY OK (no red flag in a static scan, not walked through),
PARTIAL (parts missing), BROKEN (a step cannot be done), STUB (boss levers or NPCs only), MISSING (no trace),
OUT-OF-SCOPE (seasonal event or world change we do not run, or a system we lack; reason in the row).
Tiers: P0 before the beta (Sat 14 Nov), P1 before the launch (Sat 12 Dec), P2 first months, P3 later.
Next action: VERIFY, FIX, PORT (from Crystal Server, verified), BUILD, MAP (needs map work), NPC, QL (Quest Log).
Effort: S < 2 h, M 2-6 h, L 6-15 h, XL > 15 h (guesses).

## Totals (2026-10-04; the game content chat's five rows updated 2026-10-05; the Q0 chat's example row the same day; P0-E's rows the same day, with In Service of Yalahar and The Ancient Tombs verified; P0-A2's on 2026-10-06: the Dawnport Quest and the Sanctuary of the Lizard God verified, the Sanctuary added, the Tutorial moved to P3 by D-QC24; P0-B's on 2026-10-06: The Way of the Monk verified; P0-C1's on 2026-10-07: both Djinn War factions, The Sweaty Cyclops (P1), The Mermaid Marina and The Blessed Stake (P2) verified; P0-D's on 2026-10-07: The Explorer Society, The Shattered Isles and the Barbarian Test verified)

| Status | P0 | P1 | P2 | P3 | Total |
|---|---:|---:|---:|---:|---:|
| VERIFIED | 10 | 2 | 2 | 0 | **14** |
| LIKELY OK | 24 | 65 | 120 | 14 | **223** |
| PARTIAL | 11 | 10 | 9 | 4 | **34** |
| BROKEN | 2 | 1 | 1 | 1 | **5** |
| STUB | 0 | 0 | 5 | 0 | **5** |
| MISSING | 0 | 3 | 20 | 40 | **63** |
| OUT-OF-SCOPE | 0 | 0 | 0 | 15 | **15** |
| **Total** | **47** | **81** | **157** | **74** | **359** |

## Batches (one chat each)

Order and dependencies: `deploy/content-research/H3-register.md` section 7. The game content chat's five quests
(Ravenous Madness, Child of Destiny / Isle of Destiny route, Goblin Merchant, Venore Daily Tasks, The Curse Spreads)
are in no batch (batch "PAR").

| Batch | Title | Quests | Hours (guess) | Map work | Status | Chat / commit |
|---|---|---:|---:|---|---|---|
| P0-A1 | Rookgaard start | 18 | 13.3 | no RME (Lua map fixes) | todo | |
| P0-A2 | Dawnport start | 3 | 8 | Menesto: skipped for the launch (D-QC24) | done 2026-10-06: the Dawnport Quest and the Sanctuary of the Lizard God (added) VERIFIED; the island fixed and tested (the vocation trial, Oressa, the doors and chests, Captain Dreadnought, the bankers, level 20, the twelve NPCs' CipSoft lines); the Tutorial left for P3 (D-QC24); a "Start on Dawnport" choice for a website chat (D-DP1, LAUNCH-PLAN finding (49)) | quest lane 1: 8be46d71, be57e3bc |
| P0-B | Monk path: The Way of the Monk + Blue Valley | 1 | 4 | mapaudit first; RME or a map import if Blue Valley pieces a monk needs are missing (none needed: Lua map fixes at startup) | done 2026-10-06: The Way of the Monk VERIFIED: every shrine reachable on our map (Respect's and Eternity's ways repaired and Serenity's door made the Barkless quest door at startup); the Blue Valley's missing floor 6 and 5 parts hold nothing a pilgrim needs (LAUNCH-PLAN finding (53)) | quest lane 2: e406f387 |
| P0-C1 | Djinn factions + Friends and Traders | 5 | 11 | no | done 2026-10-07: both Djinn War factions, The Sweaty Cyclops, The Mermaid Marina and The Blessed Stake VERIFIED; the batch's adversarial review fixed or recorded (LAUNCH-PLAN findings (67)-(76)) | quest lane 1: 8e3e4af1, 77459408, 44d442dd, 10e4a5e6 |
| P0-C2 | Rashid, Postman, Paw and Fur | 3 | 12 | no | done 2026-10-07: The Travelling Trader, The Postman Missions and Killing in the Name of... (the batch's scope: the boss rooms, Grizzly Adams' bosses, the Quest Log) VERIFIED; the adversarial reviews fixed or recorded (LAUNCH-PLAN findings (90)-(98)) | quest lane 2: 1a085d0f, 2603f126, b126ff40, 3d99c387 |
| P0-D | Travel and access gates II (Explorer Society, Shattered Isles, Barbarian Test) | 3 | 9 | Nargor floor-6 piece missing: nothing of the quest is there (LAUNCH-PLAN finding (84), a map chat) | done 2026-10-07: The Explorer Society, The Shattered Isles and the Barbarian Test VERIFIED; the adversarial reviews fixed or recorded (LAUNCH-PLAN findings (77)-(89)); the quest audit's harness fixed on the way (lesson L46) | quest lane 1: 32d115f9, dd566bd7, 74a1c81e; 1d63195f |
| P0-E | Known-bug sweep | 2 | 10 | ISoY 4th chest position needs real coordinates (TibiaMaps) - Lua map fix (done: a startup map fix) | done 2026-10-05: both quests VERIFIED, every scope item done (LAUNCH-PLAN Quests findings (26)-(34): done by P0-E2) | P0-E chat: ee3272b6, 6cd4915b, 4e702ec2, 46a02ac7, ad843c0e, b7ca6477, 18714b85 |
| P0-E2 | What P0-E left open | 2 + 7 routed | 14-22 | Lua map fixes only (startup map fixes; Omruc's way out) | done 2026-10-05: LAUNCH-PLAN Quests findings (26)-(34) and (31) fixed (The Ancient Tombs and In Service of Yalahar still VERIFIED; the Postman, Lion's Rock, Mage Outfits, Dark Trails rows fixed in part, their batches verify the rest), the engine bugs (i01-i07) | P0-E2 chat: b52acbd5, 9dd31f1d, ec3f1a32, a04bb8f3, 67e3f870, 406fc96c; engine 7f8f8127 ... 3af44b84 |
| P0-F | Kilmaresh repair + Grave Danger | 4 | 16 | dead hooks need map positions (Lua map fixes; RME only if tiles are missing): startup map fixes only (the crypt's doors, tests and grave, the crates and cases by unique id, the Nykri River shortcuts' bridges and the Salt Caves' boat, the Cobra Bastion's flames); a map chat for the boats' protection zones and the Cobra Bastion's gates (LAUNCH-PLAN findings (135), (143)) | done 2026-10-14: the Kilmaresh Quest (its seven missions, the Regalia of Suon with the Gryphon, the Nykri River shortcuts), the Citizen of Issavi Outfits, Grave Danger and the Hand of the Inquisition Outfits VERIFIED; every part's adversarial review fixed or recorded (LAUNCH-PLAN findings (110)-(120), (135)-(145)); the owner's D102 | quest lane 2: 9c58a260, 1e0a9866, 52ba5247, cf09f8af, 5cb55518, a6283db6, 76f98b73, 6509c364, caf1ef38, 24b64b03, b7d14d11, cf22a874, 65d00ffc, 02fb029d, 9df31582, cd198650, fe1e0f40, aebd3933, 9dd24fd9, 864c153b, 3a556d72 |
| P0-G | Roshamuul repair (MAP-003) | 2 | 5 | yes: destinations + possibly the floor-6 piece (RME/map import or Lua teleports): startup map fixes (the cistern's stairs, four stairs added); the floor-6 gap holds nothing of P0-G | done 2026-10-08: the Roshamuul Cistern's ruined stairs (MAP-003: 30 lead where TibiaWiki says, four added; the Shiversleep stair shut until P0-G2), the Lower Roshamuul tasks (the Giant Traverse, the Walls of Roshamuul, Sandomo's rewards, the camp's NPCs) and Eruaran (the Umbral creation; the Dream Warden addons kept for the base outfit) VERIFIED; the Upper Roshamuul missions, the base Dream Warden outfit, the Quest Log and The First Mate moved to P0-G2 (owner D-RS1); three adversarial reviews fixed or recorded (LAUNCH-PLAN findings (99)-(109)) | quest lane 1: 515d6d02, 2099dc6d, 0e538d23, 9f6e33f6, f99c0fc4, 6fda0bfe and the records commit (`docs(records): P0-G Roshamuul repair`) |
| P0-G2 | Upper Roshamuul (the eight missions, the base Dream Warden outfit, the Quest Log, The First Mate, the Shiversleep chamber) | 2 | 16 | yes: Waters of Life's levers 2 and 3 (and possibly the north-east z8 room's rows: finding (99)) by startup map fixes or separate map files (D-QC3); the chamber's ways out; the tar-yard reward rooms; check the floor-6 gap for the missions | done 2026-10-14: Morax's four tasks (Ancient Dreams, A Cup of Tea and his dream (D-RS3), Not Afraid of the Dark, Waters of Life with levers 2 and 3, the Shiversleep chamber, its vortex and reward room), the Dream Butterfly's four (A Retched Beginning, Face Your Fears, Mend What's Broken with its pond room, Soothing Bad Dreams with the two tar-yard rooms), the base Dream Warden outfit, The First Mate (the eleven bottles, the cave, D-RS4), the Quest Log's two entries; the floor-6 gap holds no mission (a finding for a map chat) | dbd1dec0, cf34d093, 9f5b457e, cdc6aade, 58b2a175, 5ec993b1, 8241143c, 2d37ca16 (and 24b64b03, the quest audit's L64 check) |
| P0-H1 | Gnome chain verify (Bigfoot's Burden + Dangerous Depths) | 3 | 9 | no | done 2026-10-14: Bigfoot's Burden and the Makeshift Warrior outfits VERIFIED, Dangerous Depths PARTIAL (its tasks, access and boss rooms verified; its boss fights and the Ancient Spawn of Morgathla to batch P0-H3, the owner's decision); the adversarial reviews fixed or recorded (LAUNCH-PLAN findings (159)-(163), (164)-(169)); lessons L72, L74 (L06 seen again) | quest lane 1: 50e13910, 0172bbb7, 15766a28 |
| P0-H2 | Forgotten Knowledge + Heart of Destruction verify | 2 | 14 | no | todo | |
| P0-H3 | Dangerous Depths' boss fights and the Ancient Spawn of Morgathla (written by quest lane 1 at the end of P0-H1) | 1 | 10 | check: Morgathla's four rooms, the gong and the huge red crystal are on the map (P0-H1's review); anything missing to a map chat | todo | |
| P0-J1 | Soul War | 2 | 11 | no | todo | |
| P0-J2 | Feaster of Souls | 2 | 11 | no | todo | |
| P0-K | Ferumbras' Ascension | 2 | 11 | dead aids: confirm obsolete or place by Lua | todo | |
| P0-L1 | The Secret Library | 1 | 10 | no | todo | |
| P0-L2 | Cults of Tibia | 1 | 10 | no | todo | |
| P0-M | Feyrist: Threatened Dreams + The Dream Courts | 3 | 15 | no | todo | |
| P0-N | Primal Ordeal + Rotten Blood levers verify | 2 | 5 | no | todo | |
| P1-A1 | Demon chain (Hall of Fame classics I) | 4 | 10 | no | todo | |
| P1-A2 | Pits of Inferno + Inquisition (Hall of Fame classics II) | 3 | 15 | no | todo | |
| P1-B1 | Zao opener (Hall of Fame classics III) | 6 | 18 | no | todo | |
| P1-B2 | Wrath of the Emperor + The Spirit Will Get You | 3 | 15 | A Sleeping Dragon spot (33242,31213,10) has no tile - check | todo | |
| P1-C | Svargrond (Ice Islands, arena, minis) | 15 | 14.7 | no | todo | |
| P1-D | Classic NPC addon quests I (Thais/Carlin/Venore NPCs) | 10 | 10 | no | todo | |
| P1-E | Classic and later NPC outfits II | 17 | 17 | no | todo | |
| P1-F1 | Classic guild quests | 4 | 10 | no | todo | |
| P1-F2 | Edron/Thais classics | 3 | 12 | no | todo | |
| P1-F3 | Tiquanda/Darama classics | 3 | 12 | no | todo | |
| P1-F4 | Kazordoon-area classics | 4 | 16 | no | todo | |
| P1-G1 | Oramond + Rathleton | 3 | 15 | Oramond dead ids: real positions needed | todo | |
| P1-G2 | Dark Trails, Hero of Rathleton, Twenty Miles | 3 | 18 | Seacrest Grounds presence to check | todo | |
| P1-H | Vengoth: Blood Brothers port | 2 | 11 | Vengoth castle map check (Crystal #642 needed a map update) | todo | |
| P1-I | A Pirate's Tail bosses port | 2 | 11 | no | todo | |
| P1-J | Pilgrimage of Ashes | 1 | 4 | no | todo | |
| P2-A | Yalahar missing quests | 3 | 18 | Isle of Evil area presence to check | todo | |
| P2-B1 | Mid-size mainland quests verify | 4 | 13 | no | todo | |
| P2-B2 | Small mainland quests | 7 | 10 | no | todo | |
| P2-B3 | Missing classic NPC quests | 4 | 16 | Scatterbrained: Eclesius' CipSoft spot has no tile | todo | |
| P2-C1 | Tibia Tales sweep: verify + log | 19 | 22 | no | todo | |
| P2-C2 | Tibia Tales sweep: missing missions | 5 | 14 | Steal From Thieves chest position | todo | |
| P2-E | Rotten Blood full quest | 2 | 21 | no | todo | |
| P2-F | 20 Years a Cook | 2 | 21 | entry room 33259,31421,15 unreachable; Boss Lairs z15 | todo | |
| P2-G1 | Bounac pack I: The Order of the Lion | 1 | 10 | Bounac village presence on our map to check (mapaudit BOX) | todo | |
| P2-G2 | Bounac pack II: Adventures of Galthen | 3 | 25 | Iksupan east strip exists; Boss Lairs z15 partial | todo | |
| P2-H1 | No Rest for the Wicked | 2 | 11 | city-underground NPC spots (Alberto, Emilio, Fabiana, Agostina, Lorenzo) have no tiles | todo | |
| P2-H2 | Between the Lines | 2 | 21 | yes: Book World spot missing tile | todo | |
| P2-I1 | Too Hot to Handle | 1 | 20 | yes: Grotto of the Lost / Dwelling of the Forgotten z15 | todo | |
| P2-I2 | War Against the Hive + Insectoid outfits | 2 | 14 | no | todo | |
| P2-J1 | The Cradle of Monsters (rest) | 1 | 20 | Deeper Ingol presence to check | todo | |
| P2-J2 | Podzilla | 2 | 21 | Podzilla area presence to check | todo | |
| P2-J3 | Within the Tides (Marapur) | 1 | 20 | Marapur underground (Temple of the Moon Goddess) probably missing | todo | |
| P2-K | Classic chest sweep | 86 | 10 | no | todo | |
| P3-A | World changes and mini world changes | 38 | 20 | Dark Void (Devovorga) missing | todo | |
| P3-B | Obscure minis | 4 | 7 | no | todo | |
| P3-C1 | 25 Years of Tibia | 2 | 21 | yes | todo | |
| P3-C2 | Bloody Tusks | 1 | 20 | yes | todo | |
| P3-C3 | Mystery of the Valley | 1 | 10 | no | todo | |
| P3-C4 | Opticording Sphere / The Cube | 1 | 20 | yes | todo | |

## P0: Before the Beta (Sat 14 Nov) (47)

| Quest | Type | Ver | Level | Status | Our log | Next | Effort | Batch | Gap / blocker | Test | Commit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Bear Room Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/6 | PARTIAL | n/a (real Tibia has none) | VERIFY+FIX | S | P0-A1 | map lever uid (Lua map fix or verify a different lever exists) | | |
| Captain Iglues Treasure Quest | Rookgaard/Dawnport (newbie island) | ? | -/5 | VERIFIED | n/a (real Tibia has none) | none | S | P0-A1 (done by Q0) | none: walked through 2026-10-05 (Q0); the quest chest gave 1 salmon (2 now) and Amber said "favorite" (CipSoft: "favourite"); truth sheet `deploy/quests/truth/captain-iglues-treasure.md` | `ciq_full` | ee7e53cf |
| Citizen Outfits Quest on Rook | Rookgaard/Dawnport (newbie island) | 7.8 | -/6 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Combat Knife Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/1 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Doublet Quest | Rookgaard/Dawnport (newbie island) | ? | -/1 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Dragon Corpse Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/5 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Druid Outfits Quest on Rook | Rookgaard/Dawnport (newbie island) | 7.8 | -/5 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Goblin Temple Quest | Rookgaard/Dawnport (newbie island) | ? | -/6 | PARTIAL | n/a (real Tibia has none) | VERIFY+FIX | S | P0-A1 | - | | |
| Katana Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/6 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Minotaur Hell Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/6 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Pick Quest | Rookgaard/Dawnport (newbie island) | ? | -/4 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Present Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/6 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Rapier Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/1 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Short Sword Quest | Rookgaard/Dawnport (newbie island) | 5.2 | -/2 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Small Health Potion Quest | Rookgaard/Dawnport (newbie island) | 8.20 | -/6 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Studded Legs Quest | Rookgaard/Dawnport (newbie island) | 7.11 | -/5 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| Studded Shield Quest | Rookgaard/Dawnport (newbie island) | 6.0 | -/3 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-A1 | none known (static scan only) | | |
| The Rookie Guard Quest | Rookgaard/Dawnport (newbie island) | 9.10 | 0 - 5/2 | PARTIAL | yes: The Rookie Guard (12 missions) | FIX+VERIFY | M | P0-A1 | Isle of Destiny route (parallel chat); Seymour placeholder line (npc/seymour.lua:203) | | |
| Dawnport Quest | Rookgaard/Dawnport (newbie island) | 10.55 | 2 - 20/2 | VERIFIED | yes: Dawnport (8 missions) | - | M | P0-A2 | none for the quest (2026-10-06; truth sheet `deploy/quests/truth/dawnport-quest.md`): Mr Morris' seven errands, Woblin, the kill tasks from the first kill; the island too (the trial, Oressa, Captain Dreadnought, the bankers, level 20, Inigo's line at 10+); the Quest Log texts are OTServBR's (CipSoft's unknown); ours to confirm: Mr Morris' troll and minotaur offers, Oressa's sorcerer and druid door lines; no player reaches Dawnport before the planned "Start on Dawnport" choice (D-DP1) | dp1_quest, dp2_leave, n3_dawnport | 8be46d71, be57e3bc |
| Sanctuary of the Lizard God Quest | mini/side quest | 10.55 | 2 - 20/4 | VERIFIED | n/a (real Tibia has none) | - | S | P0-A2 | none (2026-10-06): added by P0-A2 (the research had left it out as "deprecated"; Dawnport was removed only in 15.12): a pick on Some Cracks (32099,31930,7), the sacred snakes' eggs on the altar, the teleport, the dead human's legion helmet once; Mr Morris' legion answer before and after | dp3_sanctuary, q1005_lizard_god | 8be46d71, be57e3bc |
| The Way of the Monk Quest (top-40 #37) | main quest | 15.00 | 275/- | VERIFIED | yes: The Way of the Monk (1 missions) | none | M | P0-B (done) | none: walked through 2026-10-06 (P0-B, quest lane 2): every shrine reachable on our map (Respect's and Eternity's ways repaired at startup, Serenity's door the Barkless quest door, D-WM2), Guidance at its 15.11 place on the Thais peninsula, the 10 Wheel of Destiny points at Enpa-Deia Pema's report (D-WM3), a monk's attack bonus by his own shrines (D-WM1); left: the Blue Valley's floor 6 and 5 gaps (nothing a pilgrim needs; LAUNCH-PLAN finding (53)), 257 nameless valley objects (finding (54)), our lines to confirm (Owner to-do); truth sheet `deploy/quests/truth/the-way-of-the-monk.md` | `wotm_full`, `wotm_map`, `wotm_lines`, `n3_blue_valley`, `p4_wheel_shrines` (group `wotm`) | e406f387 |
| The Djinn War - Efreet Faction (top-40 #2) | access quest | 7.4 | 40/50+ | VERIFIED | yes: Factions (3 missions); The Djinn War - Efreet Faction (3 missions); The Djinn War - Marid Faction (4 missions) | - | M | P0-C1 | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-djinn-war-efreet-faction.md`): the word of greeting until joined, a refused greeting starts no talk, Baa'leal's Thais and soulfire, Shauna no longer ends Mission 1 (the 600 gold), Malor's, Yaman's and Alesar's lines, the djinns' CipSoft topics; Factions log fixed by P0-E (`p0e2_quest_log`); the Quest Log texts are OTServBR's; left: Malor's task lines (P0-C2), the level 40 door (finding (71)) | dj_efreet_full, dj_efreet_lines, dj_talk_gates, n3_djinn_war_efreet | 8e3e4af1 |
| The Djinn War - Marid Faction (top-40 #2) | access quest | 7.4 | 40/50+ | VERIFIED | yes: Factions (3 missions); The Djinn War - Efreet Faction (3 missions); The Djinn War - Marid Faction (4 missions) | - | M | P0-C1 | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-djinn-war-marid-faction.md`): the word of greeting until joined, a refused greeting starts no talk, Umar's gate words, Bo'ques' and Fa'hradin's words, Rata'mari only for the password's holder, CipSoft's names in the NPCs and the Quest Log, the cheese side mission leaves the log; Factions log fixed by P0-E (`p0e2_quest_log`); left: Gabel's task lines (P0-C2) | dj_marid_full, dj_marid_lines, dj_talk_gates | 77459408 |
| Killing in the Name of... Quest (top-40 #19) | access quest | 8.50 | various/various | VERIFIED | yes: Killing in the Name of... (87 missions) | - | M | P0-C2 | the batch's scope done (2026-10-07; truth sheet `deploy/quests/truth/killing-in-the-name-of.md`): every boss room's box covers its room and a visit owns its room; Grizzly Adams' boss points (Canary #2730), the free lower boss, the capped boss point, the special tasks, CipSoft's lines; Malor's task lines; task gold to the bank; the Quest Log's counts (finding (19) was wrong); the "flame positions" are data no script reads. Left: party kill credit, the logout/reload edges, the reopen rule, Budrik's Horned Fox retry, Grizzly's plain topics (findings (90), (92)) | kn_quest_log, kn_boss_rooms, kn_grizzly_boss, kn_djinn_reward, p4_grizzly_data, p4_grizzly_flow | b126ff40, 3d99c387 |
| The Postman Missions Quest | access quest | 7.24 | -/25 | VERIFIED | yes: The Postman Missions (11 missions) | - | M | P0-C2 | Mission 07's count was broken (LAUNCH-PLAN Quests finding (28), P0-E 2026-10-05): fixed by P0-E2 (2026-10-05): the six measurements in any order (TibiaWiki), Lokur only refers to Kroox, Ninos is not one of them, Olrik's dice only after his offer; the rest verified by P0-C2 (2026-10-07; truth sheet `deploy/quests/truth/the-postman-missions.md`): Kevin in the quest's order (no item twice, no step back, old characters put right), the passages on arrival, the chests and doors, A Strange Fellow, Noodles, Markwin, the post horn, the member prices, Karith. Left: Elgar's and Murim's shops, a few plain topics, the Hall of Fame's name (findings (94)-(96)) | `p0e2_postman`, `pm_full` | ec3f1a32, 2603f126 |
| The Travelling Trader Quest (top-40 #31) | access quest | 8.10 | -/50+ | VERIFIED | yes: The Travelling Trader Quest (7 missions; real Tibia: under Friends and Traders, kept its own: owner 2026-10-07) | - | M | P0-C2 | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-travelling-trader.md`): Rashid's day at the server save and his seven taverns, each mission on its day, the Outlaw Camp door, the steps in order, the fine vase, the scarab cheese (the owner's "Captains refuse"), CipSoft's lines. Left: small edges (finding (93)) | tt_places, tt_door_setup ... tt_door_check, tt_full | 1a085d0f |
| Barbarian Test Quest (top-40 #22) | main quest | 8.00 | -/25 | VERIFIED | yes (inside The Ice Islands Quest, as in real Tibia) | - | S | P0-D | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/barbarian-test.md`): the mead horn fills only at the bucket and knocks out only the bear, Halvar's arena only for honorary barbarians, The Ice Islands' progress kept when the test is taken again, Sven's CipSoft topics; left: the mammoth after one drink (finding (86)), a lost horn (finding (88)) | n3_barbarian_test, bt_gates, bt_full | 74a1c81e |
| The Explorer Society Quest (top-40 #23) | access quest | 7.6 | -/110+ | VERIFIED | yes: The Explorer Society (17 missions) | - | M | P0-D | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-explorer-society.md`): the ranks' missions in any order, Lurik's three missions (The Frozen Trench built, The Island of Dragons offered), Uzgod's brooch and pickaxe, the buy-backs paid in full (the rest to the bank), Berenice and Calassa, the society's NPCs; Quest Log fixed by P0-E (`p0e2_quest_log`); left: lost spectral stone or resonance crystal (finding (80)), shop entries hidden only (finding (79)) | n3_explorer_society, npc001_angus, q3007_explorer_findings, es_gates, es_full | 32d115f9 |
| The Shattered Isles Quest (top-40 #4) | access quest | 7.8 | 20/65+ | VERIFIED | yes: The Shattered Isles (17 missions) | - | M | P0-D | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-shattered-isles.md`): Sabrehaven's town missions in any order, Nargor only with Ray's first mission, Chondur's counterspell and dolls, the Teleportation Hub, Ferumbras' Citadel's barrier and Zoltan, Jack Fate to Goroma, the reputation in the Quest Log, the NPCs' CipSoft topics; left: Nargor's floor-6 rim (finding (84), nothing of the quest there), Zoltan's silent answers (finding (82)) | n3_the_shattered_isles, q3011_goroma_sacrifice, map002_laguna_turtle, si_gates, si_full | dd566bd7 |
| In Service of Yalahar Quest (top-40 #5) | access quest | 8.40 | 80/120+ | VERIFIED | yes: In Service of Yalahar (10 missions) | playtest (both sides) | M | P0-E | verified end to end on both sides by P0-E (2026-10-05, truth sheet `deploy/quests/truth/in-service-of-yalahar.md`): the 4th chest and the room as 15.00 lengthened it (a startup map fix), the notes chests, the guards in any order, the side achievements, the crest and addon achievements, the weapon crystal, Tamerin's "warbeasts", CipSoft's lines, the NPCs' plain topics (N3); P0-E2 (2026-10-05, finding (33) done): Mr. West decided by a kill of one of his men (not the door), his greeting and topics, the reward from Palimuth on both sides, Tirak after the end; ours: the Trade Quarter's box | `isoy_palimuth`, `isoy_azerus`, `p0e3_yalahar_room`, `p0e3_yalahar_use`, `p0e2_isoy` (`isoy`), `n3_in_service_of_yalahar` | 4e702ec2, 46a02ac7 + the N3 commit + 9dd31f1d (P0-E2) |
| Citizen of Issavi Outfits Quest | outfit/addon quest | 12.70 | 250/350 | VERIFIED | n/a (real Tibia has none) | FIX (with Kilmaresh) | S | P0-F | VERIFIED (quest lane 2, 2026-10-08; truth sheet `deploy/quests/truth/kilmaresh-quest.md`): the outfits from the Kilmaresh Quest's Wanted (Eshaya), the Eye-Embroidered Veil and the Tagralt-Inlaid Scabbard (the three outlaws' loot) give the addons with the spoiler's messages, both the achievement Citizen of Issavi (they did nothing before) | `km7_wanted` (group `km`) | 02fb029d |
| Grave Danger Quest (top-40 #15) | main quest | 12.20 | 250/300 | VERIFIED | yes: Grave Danger (14 missions) | VERIFY+FIX | M | P0-F | VERIFIED (quest lane 2, 2026-10-14; truth sheet `deploy/quests/truth/grave-danger-quest.md`): the bosses' damage handlers (L32), Jack Springer in CipSoft's lines with the report at any time, the Quest Log's graves and count (it showed -12 to 0), Lord Azaram's and Sir Baeloc's kill event (their graves never counted, so twelve was out of reach), the twelve graves through their own handlers (the holy water on seven, the lich knights' deaths), the Order of the Cobra in the Quest Log, the Cobra Bastion's flames (an action id no map item carried; once per Custodian kill, as TibiaWiki says). Left: King Zelos's fight with a real team (the owner's playtest, `deploy/QUESTS-PLAYTEST.md` section 19); Gaffir's gate to the basement (where real Tibia has it: to research), the plain door around the flames (a map chat) and Duke Krule's elemental transformation (a boss chat), all in the tracker's findings; our choices to confirm in the truth sheet. Kilmaresh floors (uses Kilmaresh puzzle floors); Quest Log: the Lich Knights' step 2 written by P0-E (2026-10-05, ours) | `gd1_damage_sign`, `gd2_jack`, `gd3_cobra_ids`, `gd4_graves` (group `gd`) | aebd3933, 9dd24fd9, 864c153b |
| Kilmaresh Quest (top-40 #16) | main quest | 12.20 | -/250 | VERIFIED | yes: Kilmaresh (7 missions) | FIX+BUILD+QL | L | P0-F | VERIFIED (quest lane 2, 2026-10-08 to 2026-10-14; truth sheet `deploy/quests/truth/kilmaresh-quest.md`): The Revenge of the Ogres (Saideh's mission on its own with CipSoft's lines, the crypt's doors, its six tests and the Scorpion Grave), Fafnar's Wrath with Gifts for Moe (CipSoft's lines, the house's clues, Urmahlullu's ring for every participant on the step, Moe, Faloriel, the Ambassador's Mind, the Empress's audience and kick-out, the masks, the statues, the Sun Medal), Midnight Rituals (Kallimae and the four members with CipSoft's lines, the tools and the gathering, the ink, the omens, the Sun-Marked Goanna's spawn, the Blue and Golden Cordon) and The Boards that Mean the World (Alyxo with CipSoft's lines and topics, the demons, the cultists, the lyre and its door, the tortoise, the Sunray Emblem once, the animals and Sculptor Apprentice, the Net (Fishing)) A Shark in Need (Ninev with CipSoft's lines and topics, the recipe, the balm, the wool, the Golden Sea Horse Figurine), Aspiring Oracle (Taya, new, and Narsai with CipSoft's lines, the Eye of Suon's two parts, the sacrifices near the seven statues, Enusat the Onyx Wing, new, the Sun Mosaic), Wanted (Eshaya's and Kallimae's CipSoft lines, the ornate case, the mirror, the fires, the ritual, the outlaws, the Citizen of Issavi outfit), the Regalia of Suon (Yonan's join, the gryphon tamed with the mask, a gryphon rider's greetings, Sun and Sea) and the Nykri River shortcuts (the four boats both ways after all seven missions; the bridges and the Salt Caves' boat placed at startup as CipSoft's map has them); our choices to confirm are in the truth sheet. Left, outside the quest's flow: the NPCs' plain topics (an NPC chat, N3); Urmahlullu's fight (a boss chat, LAUNCH-PLAN finding (137)); the shortcut boats' protection zones (a map chat, finding (135)); Rascacoon's citizens belong to A Pirate's Tail (P1-I), not this quest | `km1_ogres`, `km2_fafnar`, `km3_rituals`, `km3b_carried_setup`, `km4_boards`, `km5_shark`, `km6_oracle`, `km6b_wine_setup`, `km6c_demon_gems`, `km7_wanted`, `km8_regalia`, `km9_shortcuts`, `km9b_boats_setup` (group `km`) | 9c58a260, 1e0a9866, cf09f8af, a6283db6, 76f98b73, 6509c364, b7d14d11, 65d00ffc, 02fb029d, 9df31582, cd198650, fe1e0f40, 3a556d72 |
| Roshamuul Quest (top-40 #25) | access quest | 10.30 | -/200 | PARTIAL | yes: Roshamuul (8 missions) | P0-G2 | M | P0-G (done), P0-G2 | VERIFIED in P0-G (2026-10-08; truth sheet `deploy/quests/truth/roshamuul-quest.md`): the cistern's ruined stairs (MAP-003), the Giant Traverse (gravel, chalk, mortar, troughs, ramps), the Walls of Roshamuul (horns, shrines, excretions, the plateau's chambers and raid, the Sights), Sandomo (tallies, book, clusters), the camp's NPCs, Eruaran's Umbral creation; left for P0-G2 (owner D-RS1): the eight Upper Roshamuul missions, the Quest Log, The First Mate, Morax's dream room, the Shiversleep chamber, the tar-yard reward rooms; ours to confirm: the owner to-do "P0-G"; findings (99)-(109); P0-G2 so far (2026-10-08): Morax's Not Afraid of the Dark and Ancient Dreams VERIFIED (the mines' box, fog lanterns and nebuliser; the kills counted for each player who hit), his and the Dream Butterfly's plain topics, the Quest Log's "Roshamuul" begun; A Cup of Tea VERIFIED (the pottery, the brew, Morax's bed, his dream as its own map file: D-RS3); Waters of Life VERIFIED (the levers, the pendulum and the spines, the Shiversleep chamber, its reward room); the Dream Butterfly's A Retched Beginning and Face Your Fears VERIFIED (the kills counted, the hand-ins, the waits); Mend What's Broken VERIFIED (the glimmering plants, the faces, the pond room, Dream Wright, the curse); Soothing Bad Dreams VERIFIED (the pan and the river, the humming blossoms and their books, the bad dreams soothed, the bookcase and pile of bones rooms); The First Mate VERIFIED (the eleven bottles, the dig spot, the first mate's cave, Han, Nevermending Story); the Quest Log's "Roshamuul (Lower Roshamuul)" | `rs1_cistern_stairs`, `rs2_giant_traverse`, `rs4_walls`, `mon010_roshamuul_kills`, `rs3_sandomo`, `q2025_sandomo_record`, `n3_roshamuul_camp`, `rs5_eruaran`, `n3_roshamuul_eruaran`, `rs6_morax`, `rs7_mines`, `n3_roshamuul_upper`, `rs8_tea`, `rs9_dream`, `rs10_waters`, `rs11_butterfly_kills`, `rs12_mend`, `rs13_soothe`, `rs14_dream_warden`, `rs15_first_mate` (`quest-regression.ps1 -Only rs`) | 515d6d02, 2099dc6d, 0e538d23, 9f6e33f6, f99c0fc4, 6fda0bfe |
| Bigfoot's Burden Quest (top-40 #8) | access quest | 9.60 | 80/120 | VERIFIED | yes: Bigfoot's Burden (22 missions) | - | M | P0-H1 | none for the quest (2026-10-14; truth sheet `deploy/quests/truth/bigfoots-burden.md`): the recruitment finishable again, every gnome in CipSoft's lines, the tasks, ranks and Gnomally as in real Tibia, warzones 2 and 3 in order, the boss rooms' 20 hours from the entry, the wall, Versperoth's fight, five of nine chest items, Gnomission's war hero trades; left (Low, tracker findings (159)-(163)): warzone 1's raid restarts after 30 minutes (TibiaWiki 10), the bosses are fought by no test, the lines that are ours for the owner to confirm | n3_bigfoots_burden, bb1_recruitment, bb2_tasks, bb3_warzones | 0172bbb7 |
| Dangerous Depths Quest (top-40 #9) | access quest | 11.50 | 100/200 | PARTIAL | yes: Dangerous Depths (7 missions) | FIX | M | P0-H1, P0-H3 | (2026-10-14; truth sheet `deploy/quests/truth/dangerous-depths.md`) verified by test: the three task leaders in CipSoft's lines, every task again 20 hours after its report, the bonuses, the tools, the pesticide, the suspicious devices, the status, the access (the portals, the fragile lava funnels for the points, the 8 hours), the boss rooms' 4 hours and time-out, the lava pumps behind the bosses; left for batch P0-H3 (tracker findings (164)-(167)): the three bosses' fights against TibiaWiki, the Ancient Spawn of Morgathla (not built), the escorts, prisoners and explosive barrels | n3_dangerous_depths, dd1_tasks, dd2_access, dd3_bosses | 15766a28 |
| Forgotten Knowledge Quest (top-40 #1) | access quest | 11.02 | -/200 | LIKELY OK | yes: Forgotten Knowledge (7 missions) | VERIFY+FIX (Q1-016) | L | P0-H2 | aid 26667 dead (refuted: sealed pocket); Quest Log: the seven missions start at 1 (P0-E, 2026-10-05; 0 had no text) | | |
| Heart of Destruction Quest (top-40 #3) | main quest | 10.94 | 150/250+ | LIKELY OK | no | VERIFY (+QL) | M | P0-H2 | the World Devourer's sparks fixed by P0-E (2026-10-05: "Spark of Destruction2" did not exist; real sparks now, counted and brought back, `p0e1_creatures`); TibiaWiki: sparks spawn only while the World Devourer is attacked (ours: from the start): check in the verify | | |
| Soul War Quest (top-40 #10) | main quest | 12.40 | 250/600? | PARTIAL | no | VERIFY+QL (+gates: owner decision) | L | P0-J1 | - | | |
| Feaster of Souls Quest (top-40 #14) | main quest | 12.30 | 250/300 | PARTIAL | no | VERIFY+FIX | L | P0-J2 | NPCs Para Norbert, The Thaian (no file); 2 Lua positions on no tile | | |
| Ferumbras' Ascension Quest (top-40 #18) | main quest | 10.90 | 150/250+ | PARTIAL | no | VERIFY+FIX (+QL) | L | P0-K | - | | |
| The Secret Library Quest (top-40 #13) | access quest | 11.80 | 250/500+ for the Secret Library bosses | PARTIAL | yes: The Secret Library (6 missions) | FIX+VERIFY | L | P0-L1 | none known (static scan only) | | |
| Cults of Tibia Quest | access quest | 11.40 | 8/150 | PARTIAL | yes: Cults of Tibia (8 missions) | FIX+VERIFY | L | P0-L2 | Quest Log placeholders ("ASD", "INTERNAL MESSAGE", Q1-024) written by P0-E (2026-10-05, ours, `p0e2_quest_log`); "You Killed the boss" (Sandy Cave 8) still plain | | |
| The Dream Courts Quest (top-40 #17) | access quest | 12.00 | 250/250 | LIKELY OK | yes: The Dream Courts (4 missions) | VERIFY+FIX(QL) | M | P0-M | none known (static scan only) | | |
| Primal Ordeal Quest (top-40 #12) | main quest | 12.90 | 250/400 | PARTIAL | no | VERIFY+QL | M | P0-N | Gnomcruiter, Nagging Naga (no file); part needs Within the Tides | | |
| Child of Destiny Quest | Rookgaard/Dawnport (newbie island) | 9.80 | -/- | LIKELY OK | yes: Child of Destiny (2 missions) | VERIFY: the owner's playtest (`deploy/QUESTS-PLAYTEST.md`); the bot walkthrough passes | L | PAR | built 2026-10-04 (game content chat): the Oracle, the festival, the vocation, the cellars, Kurt's passage; minor open: the Party Skeletons' attacks, the mean knight sword's weaponType (LAUNCH-PLAN, quest-design finding (2)) | iod9_full (+ iod1-iod8, n3_isle_of_destiny) | a0bd87b3, fb06fbda |
| Ravenous Madness Quest | mini/side quest | ? | 8/10 | LIKELY OK | yes: Tibia Tales (mission Ravenous Madness) | VERIFY: the owner's playtest (`deploy/QUESTS-PLAYTEST.md`); the bot walkthrough passes | M | PAR | built 2026-10-04 (game content chat); minor open: the brass-shod chests and the scholar's remains have no item name (finding (6)) | rm7_full (+ rm1-rm6) | dee6100b |

## P1: Before the Launch (Sat 12 Dec) (81)

| Quest | Type | Ver | Level | Status | Our log | Next | Effort | Batch | Gap / blocker | Test | Commit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| The Sweaty Cyclops Quest | mini/side quest | 7.8 | -/20+ | VERIFIED | yes (Friends and Traders) | - | S | P0-C1 | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-sweaty-cyclops.md`): 3 infernal bolts per soul orb (100 or 200 before) with room for them, the favour after every metal, "bast skirt", a spare forged before a worn piece, his CipSoft topics; left: the gear wheel trade (Beregar, finding (68)) | ft_cyclops, ft_cyclops_trades, n3_friends_and_traders | 44d442dd |
| The Ancient Tombs Quest | main quest | 7.4 | 75/120+ | VERIFIED | yes: The Ancient Tombs (7 missions) | playtest | M | P0-E | verified end to end by P0-E (2026-10-05, truth sheet `deploy/quests/truth/the-ancient-tombs.md`): the pass items led to the wrong treasure rooms and five sarcophagi held the wrong pieces, the helmet table took the pass items, Thalas' levers were per player, a team's second player was locked out of Dipthrah's and Ashmunrah's for 20 minutes, the Quest Log's "received" came before the fight; "Slime Summon" fixed earlier; P0-E2 (2026-10-05): the mechanics as the sources describe them (Dipthrah's eleven levers, the riddle walked with a word on every sign, Ashmunrah's shared levers, the cobra's mark, Rahemos' door, the mazes' walls, the helmet's enchanting and Hidden Powers, Poet Laureate ready for P2-B3, Omruc's exit = finding (34) fixed, four Quest Log texts, the Deathslicer's attacks; ours, owner to confirm: the sixteen sign words, the timers) | `tombs_full` (`tombs`), `p0e2_tombs`, `p0e1_creatures` | ee3272b6 + the Ancient Tombs commit + b52acbd5 (P0-E2) |
| Hand of the Inquisition Outfits Quest | outfit/addon quest | 12.20 | 250/300+ | VERIFIED | n/a (real Tibia has none) | VERIFY | S | P0-F | VERIFIED (quest lane 2, 2026-10-14; truth sheet `deploy/quests/truth/grave-danger-quest.md`, "Rewards"): the base outfits from Grave Danger's Jack Springer (`gd2_jack`); the Final Judgement and the Shadow Cowl give the two addons (Canary's code, unchanged), only with the outfits and once each, Inquisition's Arm with both | `hi1_addons` (group `gd`) | 864c153b |
| Dream Warden Outfits Quest | outfit/addon quest | 10.30 | -/250 | VERIFIED | n/a (real Tibia has none) | P0-G2 | S | P0-G (done), P0-G2 | P0-G (2026-10-08; truth sheet `deploy/quests/truth/dream-warden-outfits.md`): Eruaran takes the mask, then the claw, and keeps the addons (44411, 44412; at once for a player who has the base outfit), since Canary cannot hold an addon without its outfit (kept so by the owner, 2026-10-08); P0-G2 (2026-10-14): "base" gives the outfit after A Cup of Tea, Ancient Dreams, Waters of Life and Mend What's Broken, with the kept addons, and both addons the achievement Dream Warden | `rs5_eruaran`, `rs14_dream_warden` | 6fda0bfe |
| Makeshift Warrior Outfits Quest | outfit/addon quest | 11.50 | -/- | VERIFIED | n/a in real Tibia (ours has: Dangerous Depths (7 missions)) | - | S | P0-H1 | none (2026-10-14; truth sheet `deploy/quests/truth/makeshift-warrior-outfits.md`): the plan, the planks and the pot from the warzone bosses, their lines word for word, Cobbled and Patched; left: a Baron killed while hungry drops nothing, and the Ancient Spawn of Morgathla's drop waits for its fight (both batch P0-H3) | mw1_makeshift | 15766a28 (the test; the code was right) |
| Revenant Outfits Quest | outfit/addon quest | 12.40 | 250/700+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-J1 | Soul War | | |
| Poltergeist Outfits Quest | outfit/addon quest | 12.30 | 250/300 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-J2 | Feaster of Souls | | |
| Rift Warrior Outfits Quest | outfit/addon quest | 10.90 | -/250 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-K | Ferumbras' Ascension | | |
| Dream Warrior Outfits Quest | outfit/addon quest | 12.00 | 250/300+ | LIKELY OK | n/a in real Tibia (ours has: The Dream Courts (4 missions)) | VERIFY | S | P0-M | none known (static scan only) | | |
| Threatened Dreams Quest (top-40 #17) | access quest | 11.40 | 30/100 | PARTIAL | yes: Threatened Dreams (3 missions) | BUILD+VERIFY | L | P0-M | Sweet Dreams (13.40) part: Candia NPCs (Sugar Plum Fairy, Candis, Jelly...) and Dream Labyrinth NPCs have no files | | |
| Fire-Fighter Outfits Quest | outfit/addon quest | 12.90 | 250/- | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P0-N | Primal Ordeal | | |
| Demon Helmet Quest (top-40 #39) | mini/side quest | 6.4 | 100/120+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-A1 | none known (static scan only) | | |
| Demon Outfits Quest (top-40 #39) | outfit/addon quest | 9.80 | 100/150+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-A1 | none known (static scan only) | | |
| The Annihilator Quest (top-40 #39) | main quest | 7.24 | 100/130 | LIKELY OK | no (real: The Ultimate Challenges) | VERIFY+QL | M | P1-A1 | none known (static scan only) | | |
| The Demon Oak Quest (top-40 #39) | main quest | 8.20 | 120/130+ | LIKELY OK | no (real: The Ultimate Challenges) | VERIFY+QL | M | P1-A1 | none known (static scan only) | | |
| The Inquisition Quest (top-40 #6) | access quest | 8.20 | 100/150+ | LIKELY OK | yes: The Inquisition (7 missions) | VERIFY | L | P1-A2 | none known (static scan only) | | |
| The Pits of Inferno Quest (top-40 #7) | access quest | 7.9 | 80/130+ | LIKELY OK | no | VERIFY+QL | M | P1-A2 | 7 unhandled map ids nearby; A Dead Bureaucrat x4 placed by Lua (verify) | | |
| Vampire Hunter Quest | main quest | 8.20 | -/100+ | LIKELY OK | no (real: inside The Inquisition log) | VERIFY+QL | S | P1-A2 | none known (static scan only) | | |
| An Uneasy Alliance Quest | main quest | 8.54 | 0?/70+ | LIKELY OK | no | VERIFY+QL | S | P1-B1 | Quest Log entry missing (real has one) | | |
| Children of the Revolution Quest (top-40 #21) | main quest | 8.54 | -/70+ | LIKELY OK | yes: Children of the Revolution (6 missions) | VERIFY | M | P1-B1 | none known (static scan only) | | |
| The New Frontier Quest (top-40 #20) | access quest | 8.54 | 77*(for the last mission only)/110+ | LIKELY OK | yes: The New Frontier (17 missions) | FIX+VERIFY | M | P1-B1 | none known (static scan only) | | |
| Tomes of Knowledge Quest (top-40 #20) | access quest | 8.54 | -/100+ | LIKELY OK | yes (inside The New Frontier) | VERIFY | M | P1-B1 | none known (static scan only) | | |
| Unnatural Selection Quest | main quest | 8.54 | -/40 | LIKELY OK | yes: Unnatural Selection (6 missions) | VERIFY | M | P1-B1 | none known (static scan only) | | |
| Warmaster Outfits Quest (top-40 #40) | outfit/addon quest | 8.54 | 80/130+ | LIKELY OK | n/a in real Tibia (ours has: The New Frontier (17 missions); Children of the Revolution (6 missions); Wrath of the Emperor (12 missions)) | VERIFY | S | P1-B1 | none known (static scan only) | | |
| The Spirit Will Get You Quest | mini/side quest | 8.60 | -/130+ | MISSING | no | BUILD | M | P1-B2 | A Sleeping Dragon's CipSoft spot (33242,31213,10) has no tile on our map; Wayfarer addons depend on it | | |
| Wayfarer Outfits Quest (top-40 #40) | outfit/addon quest | 8.60 | 80/130+ | PARTIAL | n/a in real Tibia (ours has: Wrath of the Emperor (12 missions)) | BUILD (with Spirit Will Get You) | S | P1-B2 | The Spirit Will Get You | | |
| Wrath of the Emperor Quest (top-40 #21) | access quest | 8.60 | 80 (Expertise door during mission 8)/130+ | LIKELY OK | yes: Wrath of the Emperor (12 missions) | VERIFY | L | P1-B2 | mission 1 lights not judged by the audit (the "Lizard Dragon Priest2" spell was unused and is fixed: P0-E, 2026-10-05; Chizzoron summons his two priests through his own summon list) | | |
| Barbarian Arena Quest | main quest | 8.00 | -/30+ | LIKELY OK | yes: The Ultimate Challenges (3 missions) | VERIFY (bot run per mode) | M | P1-C | none known (static scan only) | | |
| Formorgar Mines Hoist Quest | access quest | 8.00 | -/120 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Norseman Outfits Quest (top-40 #40) | outfit/addon quest | 8.00 | -/100+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-C | none known (static scan only) | | |
| The Hunt for the Sea Serpent Quest | access quest | 8.20 | 61/61 | LIKELY OK | yes (Tibia Tales; the empty state written by P0-E, ours) | VERIFY | S | P1-C | Captain Haba quest-gated bait sale missing (LP N1(4)) | | |
| The Ice Islands Quest (top-40 #22) | access quest | 8.00 | -/130+ | LIKELY OK | yes: The Ice Islands Quest (16 missions) | FIX+VERIFY | M | P1-C | Hjaern's quest-gated shard sale missing (LP N1(4)) | | |
| Barbarian Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/70+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Beggar Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/70+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Citizen Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/10+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Hunter Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/50+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Knight Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/60+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Mage Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/60-200 | LIKELY OK | yes (OAQ; value 11 is never set, checked P0-E) | VERIFY+FIX | S | P1-D | Zoltan reset the headgear mission to 0 (LAUNCH-PLAN Quests finding (30)): fixed by P0-E2 (2026-10-05): it ends at 11 ("You got the Headgear Addon!"), and his award is the tiara (138 and 133) without the Ferumbras hats he gave with it; Zoltan's Ferumbras' hat branch is male only (a female's summoner hat: to research in P1-D) | `p0e2_zoltan` | ec3f1a32 |
| Nobleman Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-D | none known (static scan only) | | |
| Summoner Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/60-200 | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Warrior Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/100+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Wizard Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/100+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-D | none known (static scan only) | | |
| Afflicted Outfits Quest (top-40 #40) | outfit/addon quest | 9.10 | -/25+ | LIKELY OK | n/a in real Tibia (ours has: Outfit and Addon Quests (19 missions)) | VERIFY | S | P1-E | none known (static scan only) | | |
| Assassin Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/100+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-E | none known (static scan only) | | |
| Brotherhood Outfits Quest (top-40 #40) | outfit/addon quest | 8.10 | -/40-70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| Cave Explorer Outfits Quest | outfit/addon quest | 10.20 | 80/- | LIKELY OK | n/a in real Tibia (ours has: Spike Task (1 missions)) | VERIFY | S | P1-E | none known (static scan only) | | |
| Crystal Warlord Outfits Quest (top-40 #40) | outfit/addon quest | 9.60 | -/120 | LIKELY OK | n/a in real Tibia (ours has: Bigfoot's Burden (22 missions)) | VERIFY | S | P1-E | none known (static scan only) | | |
| Druid Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/100+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-E | none known (static scan only) | | |
| Elementalist Outfits Quest (top-40 #40) | outfit/addon quest | 9.10 | 8/70+ | BROKEN | n/a (real Tibia has none) | FIX | S | P1-E | no addOutfit grant found; outfit items come from the Their Master's Voice world change (runs) | | |
| Nightmare Outfits Quest (top-40 #40) | outfit/addon quest | 8.10 | -/40-70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| Oriental Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/70+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-E | none known (static scan only) | | |
| Pirate Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/70+ | LIKELY OK | yes (Outfit and Addon Quests) | VERIFY | S | P1-E | none known (static scan only) | | |
| Shaman Outfits Quest (top-40 #40) | outfit/addon quest | 7.8 | -/80+ | LIKELY OK | yes (OAQ; value 2 of the staff and mask missions written by P0-E, ours) | VERIFY | S | P1-E | none known (static scan only) | | |
| Soil Guardian Outfits Quest (top-40 #40) | outfit/addon quest | 9.60 | -/120 | LIKELY OK | n/a in real Tibia (ours has: Bigfoot's Burden (22 missions)) | VERIFY | S | P1-E | none known (static scan only) | | |
| Secret Service Quest | main quest | 8.10 | 50/60+ | LIKELY OK | yes: Secret Service (19 missions) | VERIFY | M | P1-F1 | none known (static scan only) | | |
| Spike Tasks Quest | main quest | 10.20 | Varies/25+ | LIKELY OK | yes: Spike Task (1 missions) | VERIFY | S | P1-F1 | 7 Lua positions on no tile (verify) | | |
| The Thieves Guild Quest | access quest | 8.20 | -/70+ | LIKELY OK | yes: The Thieves Guild (8 missions) | VERIFY | M | P1-F1 | none known (static scan only) | | |
| The White Raven Monastery Quest | access quest | 7.24 | -/45+ | LIKELY OK | yes: The White Raven Monastery (2 missions) | VERIFY | S | P1-F1 | Quest Log fixed by P0-E (2026-10-05): the first mission ends at 1, the value Dalbrect sets | | |
| Dreamer's Challenge Quest | main quest | 7.9 | -/40 | LIKELY OK | no (our "Factions" log holds Djinn missions; real "Factions" log = Dreamer's Challenge per TibiaWiki) | VERIFY+QL | M | P1-F2 | none known (static scan only) | | |
| Elemental Spheres Quest | main quest | 8.20 | 80/100+ | LIKELY OK | no | VERIFY+QL | M | P1-F2 | aid 9029 resolved by P0-E (2026-10-05): a dead hook (no map item carries it); the way out is the map's own eight forcefields to 33265,31838,10 (`p0e4_elemental_exit`), the stub emptied; 6 Lua positions on no tile (verify) | `p0e4_elemental_exit` | P0-E |
| What a Foolish Quest | main quest | 8.10 | 40*/60+ | LIKELY OK | yes: What a foolish Quest (12 missions) | VERIFY | M | P1-F2 | none known (static scan only) | | |
| Liquid Black Quest (top-40 #38) | access quest | 9.40 | -/130+ | LIKELY OK | no | VERIFY+QL | M | P1-F3 | none known (static scan only) | | |
| The Ape City Quest (top-40 #24) | access quest | 7.6 | -/130+ | LIKELY OK | yes: The Ape City (1 missions) | VERIFY | M | P1-F3 | none known (static scan only) | | |
| The Queen of the Banshees Quest | main quest | 7.2 | 60/80+ | LIKELY OK | yes: The Queen of the Banshees (8 missions) | VERIFY | M | P1-F3 | none known (static scan only) | | |
| The First Dragon Quest | main quest | 11.02 | 40/200 | LIKELY OK | yes: The First Dragon (4 missions) | VERIFY | M | P1-F4 | large gems aid 24891-24893 + plants aid 24894-24896 have no script (Zorvorax secrets? verify) | | |
| The Hidden City of Beregar Quest | access quest | 8.40 | 0 (100 For The Firewalker Boots Part)/60+ | PARTIAL | yes: The Hidden City of Beregar (5 missions) | FIX+VERIFY | M | P1-F4 | none known (static scan only) | | |
| The Paradox Tower Quest | main quest | 6.61 | 30/50+ | LIKELY OK | yes: The Paradox Tower (3 missions) | VERIFY | M | P1-F4 | 4 strange carvings aid 13004 unhandled; last-floor tiles 50308-50311 not judged; F-balance s9(2): four separate reward storages (real: up to two) | | |
| Glooth Engineer Outfits Quest | outfit/addon quest | 10.50 | -/200 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-G1 | Dark Trails (partial) | | |
| Oramond Quest (top-40 #26) | main quest | 10.50 | -/200 | PARTIAL | yes: Oramond (1 missions) | FIX+VERIFY | L | P1-G1 | Georgia Rainbird, Yeo (no file) | | |
| Rathleton Quest (top-40 #26) | access quest | 10.50 | -/150 | PARTIAL | yes: Oramond (1 missions) | VERIFY+BUILD | M | P1-G1 | Oramond Quest votes | | |
| Dark Trails Quest (top-40 #26) | access quest | 10.50 | ?/150+ | PARTIAL | no | FIX+QL+VERIFY | M | P1-G2 | Death Priest Shargon's mechanics (LAUNCH-PLAN Quests finding (26a)): built by P0-E2 (2026-10-05): fields/walls/bombs/Magic Wall/Wild Growth on his floor or a Sudden Death rune -> he vanishes, 20-30 Death Reapers (new creature; numbers ours from the Grim Reaper, 0 experience); his Lesser minions grow Greater, Superior, then heal him 60,000; the fight starts with him alone; ours: 30 s a stage; the quest's Quest Log and the rest still to do (P1-G2) | `p0e2_shargon` | 67e3f870 |
| Hero of Rathleton Quest (top-40 #26) | access quest | 10.70 | ?/200 | LIKELY OK | no | VERIFY+QL | M | P1-G2 | Glooth Glider mount has no grant (F-balance; the blueprint reward path unverified) | | |
| Twenty Miles Beneath the Sea Quest (top-40 #38) | access quest | 10.70 | -/100 | MISSING | no | BUILD | L | P1-G2 | Yeo (no file); Seacrest Grounds presence to check | | |
| Blood Brothers Quest (top-40 #34) | access quest | 8.40 | 40/70+ | PARTIAL | yes: Blood Brothers (4 missions) | PORT | L | P1-H | Vengoth castle objects on our map (Crystal #642 warned a map update); NPCs Garzon, A Wandering Soul (Crystal has file) unspawned; Quest Log: three empty states written by P0-E (2026-10-05, ours) | | |
| Yalaharian Outfits Quest (top-40 #40) | outfit/addon quest | 8.40 | 80/120+ | LIKELY OK | n/a in real Tibia (ours has: In Service of Yalahar (10 missions)) | VERIFY | S | P1-H | none known (static scan only) | | |
| A Pirate's Tail Quest (top-40 #32) | access quest | 12.60 | -/250 | PARTIAL | no | PORT (boss mechanics) then NPC+BUILD (P2) | L | P1-I | Rascacoon NPCs missing (Captain Coohan, Tik'hi Tak'he, Om'Wake Naha, Eustacio's Spy Rat, Taya; none in Crystal); Krakoloss mount/familiar rewards unverified | | |
| Rascoohan Outfits Quest | outfit/addon quest | 12.60 | ?/250 | PARTIAL | n/a (real Tibia has none) | VERIFY (with the port) | S | P1-I | A Pirate's Tail (Rascacoon NPCs) | | |
| Pilgrimage of Ashes Quest | mini/side quest | 8.50 | -/15+ | MISSING | no | BUILD | M | P1-J | its NPCs exist (Norf, Humphrey, Edala, Pydar, Eremo, Kawill - check) | | |
| Goblin Merchant Quest | main quest | 9.80 | -/35 | LIKELY OK | yes: Goblin Merchant (6 missions) | VERIFY: the owner's playtest (`deploy/QUESTS-PLAYTEST.md`); the bot tests pass | M | PAR | built 2026-10-04 (game content chat); to check in game: a loose bottle with rat urine at 33055,32348,10 (finding (10)) | gm1-gm6 (each task end to end; no single walkthrough) | c46feeba |
| Grimvale Quest (top-40 #28) | access quest | 10.80 | -/100 | PARTIAL | yes: Grimvale Quest (3 missions) | BUILD Paradise Lost (Oskayaat); VERIFY: the owner's playtest of An Ancient Feud and The Curse Spreads | L | PAR | An Ancient Feud and The Curse Spreads built and bot-tested (The Curse Spreads 2026-10-04, game content chat); open: Paradise Lost (13.20: the Oskayaat doors and training statues; the crack says "too narrow" until the tile exists, MAP-015; Oskayaat NPCs Gerib, Yerga, Kiru, Tamru, Niral have no file); The Curse of the Full Moon has no storage (finding (3)) | af8_full, cs1-cs7 (+ n3_curse_spreads) | fa4a17f9 |
| Venore Daily Tasks Quest | main quest | 9.80 | -/15 | LIKELY OK | yes: Venore Daily Tasks (4 missions) | VERIFY: the owner's playtest (`deploy/QUESTS-PLAYTEST.md`); the bot tests pass | M | PAR | built 2026-10-04 (game content chat); minor open: the little corym charlatan's corpse and melee (finding (4), D30) | vdt1-vdt5 (each job end to end, the bonus) | ba8712a8 |

## P2: First Months After the Launch (157)

| Quest | Type | Ver | Level | Status | Our log | Next | Effort | Batch | Gap / blocker | Test | Commit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| The Blessed Stake Quest | mini/side quest | 7.8 | -/15+ | VERIFIED | yes (Friends and Traders) | - | S | P0-C1 | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-blessed-stake.md`): the ten lines in TibiaWiki's order, Brewster's line, Chondur asks before he blesses and rests a week, Ninev and Iptar-Sin (Issavi) no longer start it | ft_stake | 10e4a5e6 |
| The Mermaid Marina Quest | mini/side quest | 7.8 | -/10+ | VERIFIED | yes (Friends and Traders) | - | S | P0-C1 | none for the quest (2026-10-07; truth sheet `deploy/quests/truth/the-mermaid-marina.md`): "yarn" starts the quest or the deal, her CipSoft lines for silk, honeycombs and missing silk, her topics | ft_marina, ft_marina_answers, n3_friends_and_traders | 44d442dd |
| Berserk Potion Quest | mini/side quest | 8.00 | -/50+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Fishing Box Quest | mini/side quest | 8.00 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Formorgar Mines Quest | mini/side quest | 8.00 | -/120 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Frost Dragon Quest | mini/side quest | 8.00 | -/50 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Inukaya Quest | mini/side quest | 8.00 | -/35+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Lion Trophy Quest | mini/side quest | 8.00 | -/45+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Mastermind Potion Quest | mini/side quest | 8.00 | -/90 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Sinatuki Quest | mini/side quest | 8.00 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Skeleton Decoration Quest | mini/side quest | 8.00 | -/30+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Waterskin of Mead Quest | mini/side quest | 8.00 | -/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-C | none known (static scan only) | | |
| Battle Mage Outfits Quest | outfit/addon quest | 11.80 | -/300+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| Falconer Outfits Quest | outfit/addon quest | 12.30 | -/- | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| Festive Outfits Quest | outfit/addon quest | 11.02 | 40/200 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| Golden Outfits Quest | outfit/addon quest | 12.15 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| Royal Costume Outfits Quest | outfit/addon quest | 12.80 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P1-E | none known (static scan only) | | |
| The Desert Dungeon Quest | main quest | 6.1 | 20/20+ | PARTIAL | no | BUILD+QL | M | P1-F4 | none known (static scan only) | | |
| Shadows of Yalahar Quest | access quest | 8.50 | 75/100+ | MISSING | no | PORT | L | P2-A | none known (static scan only) | | |
| The Isle of Evil Quest | access quest | 8.50 | 35/50 | MISSING | no | PORT | M | P2-A | Mission 4 needs a C++ change in Crystal (#915: map items decay on load) - Lua timer workaround (D65) | | |
| Top of the City Quest | mini/side quest | 8.40 | -/40 | MISSING | no | BUILD | M | P2-A | none known (static scan only) | | |
| A Father's Burden Quest | main quest | 8.60 | 25/50+ | LIKELY OK | yes: A Father's Burden (9 missions) | VERIFY | S | P2-B1 | - | | |
| Hot Cuisine Quest | main quest | 8.50 | 35/- | LIKELY OK | yes: Hot Cuisine (1 missions) | VERIFY | M | P2-B1 | Santa Claus not spawned (seasonal key NPC) | | |
| Sea of Light Quest | main quest | 8.54 | -/25 | LIKELY OK | yes: Sea of Light (3 missions) | VERIFY | M | P2-B1 | none known (static scan only) | | |
| The Gravedigger of Drefia Quest | main quest | 10.10 | 50/60+ | LIKELY OK | no | VERIFY+QL | M | P2-B1 | none known (static scan only) | | |
| Krailos Quest | access quest | 10.90 | -/100 | PARTIAL | no | BUILD+QL | M | P2-B2 | none known (static scan only) | | |
| Rottin Wood and the Married Men Quest | main quest | 8.70 | -/20 | LIKELY OK | no | VERIFY+QL | S | P2-B2 | none known (static scan only) | | |
| Sam's Old Backpack Quest | mini/side quest | 7.5 | 35/40+ | LIKELY OK | n/a in real Tibia (ours has: Sam's Old Backpack (1 missions)) | VERIFY | S | P2-B2 | none known (static scan only) | | |
| The Great Dragon Hunt Quest | mini/side quest | 10.80 | -/40+ | LIKELY OK | yes (Adventurers Guild) | VERIFY | S | P2-B2 | none known (static scan only) | | |
| The Lost Brother Quest | mini/side quest | 10.80 | -/200+ | PARTIAL | yes (Adventurers Guild) | FIX+VERIFY | S | P2-B2 | none known (static scan only) | | |
| The Outlaw Camp Quest | main quest | 6.4 | 45/50+ | LIKELY OK | yes: The Outlaw Camp (1 missions) | VERIFY | S | P2-B2 | none known (static scan only) | | |
| Kissing a Pig Quest | main quest | 8.10 | 60/70 | MISSING | no | BUILD | M | P2-B3 | none known (static scan only) | | |
| Loose Ends Quest | main quest | 9.10 | 8/10 | MISSING | no | BUILD | M | P2-B3 | its NPCs exist (Captain Kurt, Ahmet, Spectulus, Rottin Wood, Eclesius, Boozer) | | |
| The Repenters Quest | main quest | 10.10 | 0?/40 | MISSING | no | BUILD | M | P2-B3 | none known (static scan only) | | |
| The Scatterbrained Sorcerer Quest | main quest | 8.50 | -/8 | MISSING | no | MAP+BUILD | M | P2-B3 | Eclesius' CipSoft spot (32291,32294,10) has no tile on our map (G-mapspace) | | |
| Against the Spider Cult Quest | mini/side quest | 8.10 | 42?/45 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| An Interest In Botany Quest | mini/side quest | 8.60 | -/50+ | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Arito's Task Quest | mini/side quest | 8.10 | -/20 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Hidden Threats Quest | mini/side quest | 11.50 | -/50 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Into The Bone Pit Quest | mini/side quest | 8.10 | -/8 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Jack to the Future Quest | mini/side quest | 8.70 | -/10 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Koshei the Deathless Quest | mini/side quest | 8.10 | 40/70+ | LIKELY OK | no (real: Tibia Tales mission) | VERIFY+QL | S | P2-C1 | the library bookcase's pages fixed by P0-E (2026-10-05): action id 40532 set at startup on the bookcase at 33219,32401,5 (TibiaWiki), the bag holds Pages 1-3 once per character (`p0e6_koshei_pages`); the rest unverified | `p0e6_koshei_pages` | P0-E |
| Lion's Rock Quest | access quest | 10.70 | -/70 | LIKELY OK | yes (Tibia Tales mission; value 10 is never set, checked P0-E) | VERIFY+FIX | S | P2-C1 | gems.lua put the questline back to 6 from 10 or 11 for any gem used anywhere (LAUNCH-PLAN Quests finding (29)): fixed by P0-E2 (2026-10-05): only at a Lion's Rock socket, the flames' counter starts over, the delayed events find the player by id; the rest still to verify (P2-C1) | `p0e2_lionsrock` | ec3f1a32 |
| Rest in Hallowed Ground Quest | mini/side quest | 8.10 | -/25+ | LIKELY OK | yes (Tibia Tales missions) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Spirithunters Quest | mini/side quest | 8.70 | -/70+ | LIKELY OK | yes (own log; the second and third missions start at 3 and 5, P0-E 2026-10-05) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| The Cursed Crystal Quest | mini/side quest | 10.70 | -/90 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| The Exterminator Quest | mini/side quest | 8.10 | -/20+ | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| The Ultimate Booze Quest | mini/side quest | 8.10 | -/10 | LIKELY OK | yes (Tibia Tales mission) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Tibia Tales | mini/side quest | 8.10 | 0 - 61/10 - 80+ | PARTIAL | yes: Tibia Tales (17 missions) | QL | M | P2-C1 | none known (static scan only) | | |
| To Appease the Mighty Quest | mini/side quest | 8.10 | 30/30 | LIKELY OK | yes (Tibia Tales; starts at 1, P0-E 2026-10-05) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| To Blind the Enemy Quest | mini/side quest | 8.10 | -/30+ | LIKELY OK | no (real: Tibia Tales) | VERIFY+QL | S | P2-C1 | none known (static scan only) | | |
| To Outfox a Fox Quest | mini/side quest | 8.10 | -/35 | LIKELY OK | yes (Tibia Tales; the storage key fixed by P0-E 2026-10-05) | VERIFY | S | P2-C1 | none known (static scan only) | | |
| Tower Defence Quest | mini/side quest | 8.10 | -/10+ | LIKELY OK | no (real: Tibia Tales) | VERIFY+QL | S | P2-C1 | none known (static scan only) | | |
| Troll Sabotage Quest | mini/side quest | 8.20 | -/10 | LIKELY OK | no (real: Tibia Tales) | VERIFY+QL | S | P2-C1 | teleport destination 33231,31761,2 on no tile (movements_teleport.lua:17,23; verify) | | |
| Machinery of War Quest | mini/side quest | 8.20 | 50/50+ | MISSING | no | BUILD | M | P2-C2 | NPC Baxter (check) | | |
| Nomads Land Quest | mini/side quest | 8.10 | -/15 | MISSING | no | BUILD | M | P2-C2 | none known (static scan only) | | |
| Research and Development Quest | mini/side quest | 8.70 | -/35+ | MISSING | no | BUILD | S | P2-C2 | none known (static scan only) | | |
| Steal From Thieves Quest | mini/side quest | 8.10 | -/20 | BROKEN | no | FIX+QL | S | P2-C2 | none known (static scan only) | | |
| Treasure Hunt Quest | mini/side quest | 8.50 | 35 (The Shattered Isles Quest)/60+ | MISSING | no | BUILD | M | P2-C2 | none known (static scan only) | | |
| Decaying Defender Outfits Quest | outfit/addon quest | 13.20 | 250/700+ | PARTIAL | n/a (real Tibia has none) | BUILD (with Rotten Blood) | S | P2-E | Rotten Blood Quest | | |
| Rotten Blood Quest (top-40 #11) | main quest | 13.20 | 250/800+ | STUB | no | PORT+BUILD | XL | P2-E | A Bloodshade + Altar NPCs (no file); Pale Worm mechanics (Canary #3875) | | |
| 20 Years a Cook Quest (top-40 #30) | main quest | 13.30 | -/350+ | MISSING | no | BUILD+NPC | XL | P2-F | NPCs missing with no file (also none in Crystal): The Draccoon, Cheaty, Secretive Rascoohan; Boss Lairs z15 (Cheaty) and Venore Southern Swamp spots; Draccoon Herald outfit locked (F-balance s7) | | |
| Draccoon Herald Outfits Quest | outfit/addon quest | 13.30 | -/- | MISSING | n/a (real Tibia has none) | BUILD (with 20 Years a Cook) | S | P2-F | 20 Years a Cook | | |
| The Order of the Lion Quest (top-40 #36) | access quest | 12.40 | 250/250 | PARTIAL | no | PORT+NPC | L | P2-G1 | Bounac NPCs (Crystal 4.1.7 has Kesar the Younger, Onfroi, Evrard, Wes, Jehan, Dal, Fral, Fitzmaurice...; Lesh the Seer only in main; John the Carpenter none) | | |
| Adventures of Galthen Quest (top-40 #36) | main quest | 12.70 | -/250 | STUB | no | NPC+BUILD | XL | P2-G2 | Bounac village NPCs missing (Kesar the Younger, Lesh the Seer, Innkeeper Alphonse... Crystal has most Bounac files); Yselda, Ahau's Dead Chamberlain, Captive Forest Fury (no file anywhere); depends on (more in H3-register.json) | | |
| Ancient Aucar Outfits Quest | outfit/addon quest | 13.10 | -/250+ | PARTIAL | n/a (real Tibia has none) | BUILD (with Galthen) | M | P2-G2 | Adventures of Galthen (City of Gold); Ahau's Dead Chamberlain (no file) | | |
| Royal Bounacean Advisor Outfits Quest | outfit/addon quest | 12.70 | 250/350 | MISSING | n/a (real Tibia has none) | BUILD (with Galthen) | S | P2-G2 | Adventures of Galthen (Bounac NPCs Kesar the Younger, John) | | |
| Fiend Slayer Outfits Quest | outfit/addon quest | 14.10 | 250/500+ | PARTIAL | n/a (real Tibia has none) | BUILD (with NRftW) | S | P2-H1 | No Rest for the Wicked | | |
| No Rest for the Wicked Quest (top-40 #35) | access quest | 14.10 | 250/500+ | STUB | no | PORT+NPC | L | P2-H1 | Azzilon NPCs: Ortelio + The Forgemaster (Crystal has), Lai, A Vision of the Past, Fernlor (no file); city-underground NPCs Alberto/Emilio/Fabiana/Agostina/Lorenzo have no tiles on our map (likely this (more in H3-register.json) | | |
| Between the Lines Quest (top-40 #33) | access quest | 15.10 | 200/- | MISSING | no | MAP+NPC+BUILD | XL | P2-H2 | Book World (G-mapspace: NPC spot 32541,32519,8 missing tile; verify area); NPCs Quill (Crystal has), Death, Skullfrost, Thundergiant, Grovebeast, Omniphant (Crystal main) | | |
| Illuminator Outfits Quest | outfit/addon quest | 15.10 | 200/300+ | MISSING | n/a (real Tibia has none) | BUILD (with Between the Lines) | S | P2-H2 | Between the Lines | | |
| Too Hot to Handle Quest (top-40 #29) | main quest | 12.70 | 80/300 | STUB | no | MAP+NPC+BUILD | XL | P2-I1 | Grotto of the Lost / Dwelling of the Forgotten z15 underground missing on our map (G-mapspace); NPCs Gnomevisor, Gnomystery, Brodraem Orcbeard, Gnomoney, Gnomonster, Gnomnerdia, GNOPS Members (no file (more in H3-register.json) | | |
| Insectoid Outfits Quest (top-40 #40) | outfit/addon quest | 9.40 | -/120+ | MISSING | n/a (real Tibia has none) | BUILD | M | P2-I2 | War Against the Hive; Hive Born world change | | |
| War Against the Hive Quest | main quest | 9.40 | -/150+ | MISSING | no | BUILD | L | P2-I2 | Hive Born world change | | |
| The Cradle of Monsters Quest (top-40 #35) | main quest | 13.10 | 250/250 | PARTIAL | yes: The Cradle of Monsters (1 missions) | NPC+BUILD | XL | P2-J1 | Ingol/Deeper Ingol NPCs Avan, Mutated Assistant, Aletta, Ivora, Geoffray, Escaped Rascoohan, Absentminded Assistant (no file anywhere) | | |
| Podzilla Quest (top-40 #35) | main quest | 13.40 | 300/600+ | MISSING | no | NPC+BUILD | XL | P2-J2 | Podzilla Maw NPCs Atui, Two Lips, Petaloid, Sprout Sentinel, Gunther (no file anywhere); area presence to check | | |
| Rootwalker Outfits Quest | outfit/addon quest | 13.40 | 300/- | MISSING | n/a (real Tibia has none) | BUILD (with Podzilla) | S | P2-J2 | Podzilla | | |
| Within the Tides Quest (top-40 #27) | access quest | 12.90 | -/150 | STUB | no | NPC+BUILD | XL | P2-J3 | all 11 Marapur NPCs missing (Candra, Nihaka, Tarisu, Vrisaki, Saraki, Nilavarna, Udu, Dhira, Nagging Naga, Kaumudi, Jata; none in Crystal) | | |
| Adorned UH Rune Quest | mini/side quest | 6.4 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Alawar's Vault Quest | mini/side quest | 6.5 | -/25 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Barbarian Axe Quest | mini/side quest | 6.4 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Battle Axe Quest | mini/side quest | ? | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Behemoth Quest | mini/side quest | 7.2 | 80/80 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Berserker Treasure Quest | mini/side quest | 6.4 | -/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Black Knight Quest | mini/side quest | 7.1 | 50/50+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Blood Herb Quest | mini/side quest | 6.1 | -/20+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Circle Room Quest | mini/side quest | ? | 32/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Crusader Helmet Quest | mini/side quest | ? | 35/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Crystal Wand Quest | mini/side quest | ? | 60/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Darashia Dragon Quest | mini/side quest | 8.50 | 40/60+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Dark Armor Quest | mini/side quest | 6.4 | -/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Dead Archer Quest | mini/side quest | ? | -/15+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Deeper Fibula Quest | mini/side quest | 5.0 | 50/60+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Demona Ring Quest | mini/side quest | ? | 60/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Devil Helmet Quest | mini/side quest | 5.01 | 30/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Double Hero Quest | mini/side quest | 6.4 | -/70 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Draconia Quest | mini/side quest | 6.2 | 25/25+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Dragon Tower Quest | mini/side quest | 7.1 | -/25+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Edron Goblin Quest | mini/side quest | 6.4 | -/15+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Elephant Tusk Quest | mini/side quest | 7.5 | -/28 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Elvenbane Quest | mini/side quest | ? | -/35+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Emperor's Cookies Quest | mini/side quest | 6.1 | -/20+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Explorer Brooch Quest | mini/side quest | 6.1 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Fanfare Quest | mini/side quest | ? | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Fire Axe Quest | mini/side quest | 6.4 | 60/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Geomancer Quest | mini/side quest | ? | -/45+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Ghoul Room Quest | mini/side quest | 5.01 | -/20 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Giant Smithhammer Quest | mini/side quest | 7.24 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Griffin Shield Quest | mini/side quest | ? | 30/50 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Heaven Blossom Quest | mini/side quest | ? | -/15 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Hydra Egg Quest | mini/side quest | 7.6 | -/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Iron Hammer Quest | mini/side quest | 6.61 | -/30+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Iron Helmet Quest | mini/side quest | ? | -/25 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Iron Ore Quest | mini/side quest | ? | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Isle of the Mists Quest | mini/side quest | ? | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Life Ring Quest | mini/side quest | ? | -/35+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Lone Medusa Quest | mini/side quest | 8.50 | -/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Longsword Quest | mini/side quest | ? | -/30 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Mad Mage Room Quest | mini/side quest | 7.24 | 40/50+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Marlin Trophy Quest | mini/side quest | 7.8 | -/8+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Medusa Shield Quest | mini/side quest | 7.3 | 60/70 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Minotaur Leather Quest | mini/side quest | ? | -/10+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Mintwallin Cyclops Quest | mini/side quest | ? | -/25+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Naginata Quest | mini/side quest | ? | 40/50+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Noble Armor Quest | mini/side quest | ? | 35/35+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Obsidian Knife Quest | mini/side quest | 7.8 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Orc Fortress Quest | mini/side quest | 6.1 | 40/50+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Orc Shaman Quest | mini/side quest | ? | -/20 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Ornamented Shield Quest | mini/side quest | 5.1 | -/70 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Panpipe Quest | mini/side quest | 6.1 | -/35+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Parchment Room Quest | mini/side quest | 7.2 | -/120 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Plate Armor Quest | mini/side quest | 6.61 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Poison Daggers Quest | mini/side quest | 6.4 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Power Bolts Quest | mini/side quest | ? | -/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Power Ring Quest | mini/side quest | ? | -/15 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Purple Tome Quest | mini/side quest | ? | 60/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Realm of Dreams Quest | mini/side quest | 9.44 | 40/60 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Ring Quest | mini/side quest | 7.1 | -/60 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Scale Armor Quest | mini/side quest | ? | -/10 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Serpentine Tower Quest | mini/side quest | 7.3 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Shaman Treasure Quest | mini/side quest | 6.4 | -/30 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Silver Amulet Quest | mini/side quest | 5.2 | -/10 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Silver Brooch Quest | mini/side quest | ? | -/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Six Rubies Quest | mini/side quest | ? | -/50 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Skull of Ratha Quest | mini/side quest | 7.24 | -/25+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Spike Sword Quest | mini/side quest | ? | -/40+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Stealth Ring Quest | mini/side quest | 6.61 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Steel Helmet Quest | mini/side quest | 6.61 | -/35 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Strong Potions Quest | mini/side quest | 8.10 | -/60 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Thais Lighthouse Quest | mini/side quest | 3.0 | -/25 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Throwing Star Quest | mini/side quest | ? | -/30+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Time Ring Quest | mini/side quest | 7.1 | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Triangle Tower Quest | mini/side quest | ? | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Troll Cave Quest | mini/side quest | 6.4 | -/12 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Vampire Shield Quest | mini/side quest | 6.4 | 70/80 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Waterfall Quest | mini/side quest | 8.10 | -/35+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Wedding Ring Quest | mini/side quest | 6.4 | -/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |

## P3: Later (74)

| Quest | Type | Ver | Level | Status | Our log | Next | Effort | Batch | Gap / blocker | Test | Commit |
|---|---|---|---|---|---|---|---|---|---|---|---|
| A Piece of Cake | world quest / seasonal event | 8.70 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | L | - | event system entry + NPCs (bakers have no files) | | |
| A Pirate's Death to Me | world quest / seasonal event | 8.70 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | L | - | event system | | |
| Annual Autumn Vintage | world quest / seasonal event | 8.70 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| Bewitched | world quest / seasonal event | 8.70 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| Demon's Lullaby | world quest / seasonal event | 8.70 | -/30 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| Dragon Slayer Outfits Quest | outfit/addon quest | 13.21 | -/100+ | MISSING | n/a (real Tibia has none) | DEFER (owner) | M | - | owner decision (Dragon Slayer reserved for events/founder packs) + Nimmersatt's Lair event | | |
| Exchange Quests | mini/side quest | ? | 0-35/8-20 | LIKELY OK | n/a (real Tibia has none) | - | S | - | none known (static scan only) | | |
| Grimvale Mini World Change | mini world change | 10.80 | -/100 | LIKELY OK | n/a in real Tibia (ours has: Grimvale Quest (3 missions)) | - | S | - | none known (static scan only) | | |
| Last Creep Standing | world quest / seasonal event | 8.70 | -/20+ | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| Measuring Tibia Quest | main quest | 11.80 | -/- | OUT-OF-SCOPE | no | DEFER | XL | - | needs a Cyclopedia map-exploration (area discovery) system we lack (engine or large Lua system) | | |
| Nimmersatt's Lair | world quest / seasonal event | 13.21 | -/- | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | L | - | none known (static scan only) | | |
| Orcsoberfest | world quest / seasonal event | 12.20 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | XL | - | none known (static scan only) | | |
| Rise of Devovorga | world quest / seasonal event | 8.61 | 20/20 | OUT-OF-SCOPE | no | DEFER | XL | - | The Dark Void area (missing tile) | | |
| Spring into Life | world quest / seasonal event | 9.50 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| The Colours of Magic | world quest / seasonal event | 8.70 | -/8 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| The Lightbearer | world quest / seasonal event | 8.50 | -/20 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | L | - | Temple of Light area 0% on our map (Lucius) - unclear link | | |
| Tibia Anniversary | world quest / seasonal event | 12.02 | -/- | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER | M | - | none known (static scan only) | | |
| Winterlight Solstice | world quest / seasonal event | 12.02 | -/100 | OUT-OF-SCOPE | n/a (real Tibia has none) | DEFER (owner) | L | - | none known (static scan only) | | |
| The Tainted Souls Quest | mini/side quest | 10.80 | -/30+ | LIKELY OK | no | VERIFY+QL | S | P2-B2 | none known (static scan only) | | |
| Braindeath Quest | mini/side quest | 8.50 | -/70+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Kingdom of Kormarak Quest | mini/side quest | ? | -/15 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Nightmare Teddy Quest | mini/side quest | 10.80 | -/250+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | Nightmare Isles world change (runs) | | |
| Small Ruby Quest | mini/side quest | ? | -/40 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Small Sapphire Quest | mini/side quest | 10.10 | -/50 | MISSING | n/a (real Tibia has none) | VERIFY then BUILD | S | P2-K | none known (static scan only) | | |
| Tinder Box Quest | mini/side quest | 10.37 | -/25 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P2-K | none known (static scan only) | | |
| Voodoo Doll Quest | mini/side quest | 7.24 | -/35+ | MISSING | n/a (real Tibia has none) | VERIFY then BUILD | S | P2-K | none known (static scan only) | | |
| Awash World Change | world change | 9.10 | None/25 | MISSING | n/a (real Tibia has none) | DEFER | L | P3-A | world-change system; Deepling Scout mines; Groam boss | | |
| Bank Robbery Mini World Change | mini world change | 9.40 | -/25 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Bored Mini World Change | mini world change | 9.40 | -/8 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Chakoya Iceberg Mini World Change | mini world change | 10.80 | -/15 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Chyllfroest Mini World Change | mini world change | 10.37 | -/25 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Deeplings World Change | world change | 9.40 | -/130 | BROKEN | n/a (real Tibia has none) | FIX | L | P3-A | new content + map ids | | |
| Demon Wars World Change | world change | 9.10 | -/100 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Devovorga's Essence Mini World Change | mini world change | 9.60 | -/- | MISSING | n/a (real Tibia has none) | DEFER | L | P3-A | The Dark Void (G-mapspace 32888,31534,10 missing tile) | | |
| Down the Drain Mini World Change | mini world change | 9.40 | -/40 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Fire from the Earth Mini World Change | mini world change | 9.40 | -/80 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Fury Gates Mini World Change | mini world change | 10.10 | 60/140 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P3-A | none known (static scan only) | | |
| Hive Born World Change | world change | 9.40 | -/150 | MISSING | n/a (real Tibia has none) | DEFER | L | P3-A | gates the inner Hive and Insectoid outfit/Ladybug | | |
| Hive Outpost Mini World Change | mini world change | 10.80 | -/140 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Horse Station World Change | world change | 9.10 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P3-A | none known (static scan only) | | |
| Insectoid Invasion World Change | world change | 9.10 | -/20 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Jungle Camp Mini World Change | mini world change | 10.80 | -/25 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Kingsday Mini World Change | mini world change | 9.40 | -/8 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Lumberjack Mini World Change | mini world change | 9.40 | -/15 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Nightmare Isles Mini World Change | mini world change | 10.80 | -/250 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P3-A | none known (static scan only) | | |
| Nomads Mini World Change | mini world change | 9.40 | -/15 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Noodles is Gone Mini World Change | mini world change | 9.40 | -/8 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Oriental Trader Mini World Change | mini world change | 9.40 | -/8 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P3-A | none known (static scan only) | | |
| Overhunting World Change | world change | 9.10 | -/20 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Poacher Caves Mini World Change | mini world change | 10.80 | -/20 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| River Runs Deep Mini World Change | mini world change | 9.40 | -/20 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Spider Nest Mini World Change | mini world change | 9.60 | -/75 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Spirit Grounds Mini World Change | mini world change | 10.20 | -/- | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Stampede Mini World Change | mini world change | 9.40 | -/30 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Steamship World Change | world change | 9.10 | -/60 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Swamp Fever World Change | world change | 9.10 | -/8 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Thawing Mini World Change | mini world change | 9.40 | -/8 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| The Fire-Feathered Serpent World Change | world change | 10.70 | -/100 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | Twenty Miles Beneath the Sea | | |
| The Mage's Tower World Change | world change | 9.10 | -/100 | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P3-A | none known (static scan only) | | |
| The Mummy's Curse World Change | world change | 9.10 | None/100 | PARTIAL | n/a (real Tibia has none) | VERIFY | M | P3-A | none known (static scan only) | | |
| Their Master's Voice World Change | world change | 9.10 | 8+/80+ | LIKELY OK | n/a (real Tibia has none) | VERIFY | S | P3-A | entrance aid 47710 dead (AR "not changed") | | |
| Thornfire World Change | world change | 9.10 | None/30 | MISSING | n/a (real Tibia has none) | DEFER | M | P3-A | none known (static scan only) | | |
| Twisted Waters World Change | world change | 9.10 | -/20 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Warpath Mini World Change | mini world change | 9.60 | -/60 | MISSING | n/a (real Tibia has none) | DEFER | S | P3-A | none known (static scan only) | | |
| Asura Palace Quest | mini/side quest | 10.80 | -/200+ | MISSING | n/a (real Tibia has none) | BUILD | S | P3-B | Flaming Orchid boss path inside Asura Palace (monster exists) | | |
| Cartography 101 Quest | achievement-only | 10.80 | -/100 | MISSING | no | BUILD | M | P3-B | Hive Outpost mini world change (part of it) | | |
| Hunting for Tokens Quest | mini/side quest | 10.10 | -/50+ | PARTIAL | no | VERIFY+QL | S | P3-B | none known (static scan only) | | |
| Treasure Island Quest | mini/side quest | 7.8 | -/40 | MISSING | n/a (real Tibia has none) | VERIFY | S | P3-B | none known (static scan only) | | |
| 25 Years of Tibia Quest | main quest | 12.85 | 20/100 | MISSING | no | MAP+BUILD | XL | P3-C1 | Temporal Tides underground missing on our map (G-mapspace: 33328,30986,15); MUD NPC; Lord Retro boss absent | | |
| Formal Dress Outfits Quest | outfit/addon quest | 12.85 | 20/100 | MISSING | n/a (real Tibia has none) | BUILD (with 25 Years) | S | P3-C1 | 25 Years of Tibia | | |
| Bloody Tusks Quest (top-40 #34) | main quest | 15.10 | 250/- | MISSING | no | MAP+NPC+BUILD | XL | P3-C2 | Norcferatu Fortress 7% on our map + Norcferatu Dungeons missing (G-mapspace); NPCs Kito, Makao, Namasa, Tatak (no file), Anaztassja Moroia + orchish ancestor spirit (Crystal has) | | |
| Mystery of the Valley Quest | main quest | 14.12 | -/250 | MISSING | no | BUILD | L | P3-C3 | NPC Lai (no file); three pieces in Nibelor/Inukaya, Zao/Muggy Plains, Kilmaresh/Kha'zeel | | |
| Opticording Sphere Quest | mini/side quest | 10.10 | 100/150 | PARTIAL | n/a (real Tibia has none) | MAP+BUILD | XL | P3-C4 | The Cube underground missing on our map (G-mapspace: 33824-33938,32496-32525,z14); NPCs Opticorder Forge, Planestrider, deepling idol (no file) | | |
| Tutorial | Rookgaard/Dawnport (newbie island) | 10.32 | -/- | PARTIAL | n/a in real Tibia (ours has: Dawnport (8 missions)) | MAP+NPC (skipped for the launch: D-QC24) | M | - | Menesto's offline tutorial below Dawnport: his spot 32076,31846,13 has no tile on our map (his NPC file exists, never placed); the owner chose to skip it for the launch (D-QC24, moved from P0 by P0-A2, 2026-10-06) | | |
