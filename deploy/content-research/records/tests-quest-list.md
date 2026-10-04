# Quest coverage in deploy/tests (LunarisOT)

Research snapshot, 2026-10-04. Read-only pass over `C:\Users\svega\TibiaOT\deploy\tests\` (353 files: 281 .lua, 36 .php,
29 .ps1, 7 .sh, including `discord-mock\` and `payments-mock\`). No file was run or changed.

Format of each entry: `file | quest(s) covered | what it checks (last recorded result, bots needed)`.
"Last recorded result" comes from `deploy/LAUNCH-PLAN.md` or `deploy/AUDIT-REPORT.md`. Where neither records a count, the
entry says "no count recorded". The audit report says every q/map/mon/npc test passed when it was committed (2026-09-28).

---

## 1. Runners, suites and indexes

**There is no README or index in `deploy/tests/`.** These files do the job of one:

- **`run.ps1`** runs one or more tests through the god-only `/test <name>` command. That command exists only when Canary
  is started with `TIBIAOT_TEST_DIR`. Options: `-Restart`, `-Seconds N`, `-Bots N` (logs in "Bot Tester 1..N"), and
  client actions between tests (`"@say <text>"`, `"@use x,y,z,id,stack"`, `"@rotate ..."`). It has **no suites**: you
  name each test. Bot tests share "Bot Tester 1", so they run one per call.
- **`npc-regression.ps1`** is **the only suite runner**. Its parts, by summary label (`-Only` takes a comma list):
  - `npc0xx`: every `npc0*.lua` in one run (npc001-npc025, so it includes the quest-related npc001, npc017, npc022 and
    npc025)
  - `n1_shops_live` (plus `tools/npc-shops.php --received`)
  - `n2_spawns`, `p3_hector_flow`, `p4_grizzly_data`, `p4_grizzly_flow`, `p4_walter_flow`, `pp1_royal_guards`
  - `a2`: `a2_guards`, `a2_officers`, `a2_remarks`
  - `n3`: every `n3_*.lua` except `n3_lib`

  Last whole-set result (LAUNCH-PLAN L414, 2026-10-02): **51 tests, 3,052 checks, 0 failed** (plus 9,298 live shop
  offers, 0 differences). Chat 5 numbers (L356): npc0xx 24 tests, n2 134/134, Hector 85/85, Grizzly 17/17, Walter
  10/10, royal guards 23/23, a2 29/29 + 36/36 + 14/14, every city 0 failed.
- **Shared test libraries** (quest chains):
  - `af_lib.lua`: An Ancient Feud helpers. Includes `AFT.KEYS` = AncientFeud.STORAGE.Questline, PoolOfBlood, Stonepile,
    Pagoda, Skull, RhargusDemand, Kills, BossDoor, Stump, plus AF.DOOR and AF.SHORTCUT; one-tick `visit`; NPC moving;
    `forgetTracker` (the quest-tracker KV `known-quests`).
  - `rm_lib.lua`: Ravenous Madness helpers, built on af_lib. Includes `RMT.KEYS` = RavenousMadness.STORAGE.Questline,
    WolfKills, TrollwutDoor, DenGate, Reward, ChestUpper, ChestLower; the Tibia Tales start key; race ids 2417-2419.
  - `n3_lib.lua`: NPC transcript checker. Used by the n3_* tests and also by d2_vasko, a3_npc_fixes, rm1, rm5 and rm7
    for dialogue that changes quest state.
  - `bot_snapshot.php`: a DB snapshot and compare of a test character (storages, items, KV, bestiary, task hunting...).
    The quest bot tests use it (e.g. npc025).
- **Multi-part tests** (setup, then a real client action, then a check): `af4_phrase_setup` + `@say` + `af4_phrase_check`;
  `af13_stump_setup` + `@use` + `af13_stump_check`; `pg_setup` + `@say ...` + `pg_check`; `pg2_setup` + `pg2_check`;
  `map006_ingame_setup` + `@use` + `map006_ingame_check`; `map005_rotate_*` (furniture, not a quest).
- **Tests that must run right after a Canary restart:** `af9_spawn_events`, `rm6_spawns`.
- **External indexes that map tests to findings:**
  - `deploy/AUDIT-REPORT.md` "Fix progress" table: audit id -> commit -> test. Q1-xxx, Q2-xxx and Q3-xxx are the quest
    findings; MAP, MON and NPC are the others.
  - `deploy/PATCHES.md`: one row per change, naming its test.
  - `deploy/LAUNCH-PLAN.md`: last pass counts.
  - `deploy/quests/*.md`: test plans for quests not yet built (see section 4).
- **Other runners, not about quests:** `deploy/ltc/feasibility/{forge,helper,wheel}-run.ps1` drive `p4_forge_suite`,
  `p4_helper_suite` and `p4_wheel_suite` with the Lunaris Client. `d3_livestream.ps1`, `p2_*.ps1` and `p3_*.ps1` wrap
  single tests.

**Notes on failing, skipped or known-broken quest checks:** searching every file for skip, TODO, known, broken, FIXME,
xfail, "not implemented" and "still open" found **no skipped or xfail quest checks and no TODO/FIXME in any quest test**.
The only hits in quest tests are prose ("broken bridge" in d1, "skipped Uzgod" in q3007). Known gaps are recorded
outside the tests:
- AUDIT-REPORT "Open after the fix session". None of these has a test:
  - MAP-003: Roshamuul ruined-stairs destinations unknown.
  - Q2-027: 4th In Service of Yalahar chest, uid 30091, map position unknown.
  - Q1-030: Zarcorix vanish rule unknown.
  - Q1-020: Deeplings world-change crystal chain missing.
- Partly fixed. Their tests cover only the fixed part:
  - **Q2-006 / q2006**: Kilmaresh Saideh's part (The Revenge of the Ogres) is not implemented, and Aspiring Oracle,
    Wanted and A Shark in Need were not checked.
  - **Q1-016 / q1016**: Time Guardian forms drop the loot, but bosstiary credit for a form kill is open.
  - **Q1-024 / q1024**: Cults of Tibia soul counters are fixed, but the quest-log texts are still placeholders ("ASD").
  - **Q3-021 / q3021**: only the global onUse was fixed; Lokathmor and Ghulosh stay plain fights.
  - **MAP-015 / map015**: the Oskayaat crack only answers with a message; the area below needs a map edit.
- `npc025_inigo_rookgaard` (LAUNCH-PLAN L359): fixed, but a minor gap is not tested. Inigo says nothing to "rookgaard" for
  level 10+, while CipSoft's transcript has a line for it.
- `af2_investigation` once failed on stamina zone notices (LAUNCH-PLAN L412). It was made to ignore them and is green.
- `af12_skull_clock` depends on the real clock. It must be run twice (real xx:55-xx:05 for night, xx:25-xx:35 for day).
  The engine's Tibian clock drifts about 5 minutes late (LAUNCH-PLAN L417 (9)).

---

## 2. Quest coverage by quest (real Tibia names, A-Z)

### A Pirate's Tail
- q1019_tentugly_death.lua | A Pirate's Tail | only one TentuglysHeadDeath handler is defined (the duplicate file is empty); the kill grants "Release the Kraken" and `Storage.Quest.U12_60.APiratesTail.TentuglyKilled`.

### An Ancient Feud (Grimvale Quest, the Lion Sanctum; LunarisOT build of the 12.x quest)
Storages: `Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.*` (45154-45161) and `...GrimvaleQuest.AncientFeudDoors`.
Design: `deploy/LION-SANCTUM-DESIGN.md`. Every af test needs 1 bot except af9.
- af_lib.lua | An Ancient Feud | shared helpers (keys, items, one-tick visits, NPC moves, quest-tracker clean-up); not a test.
- af1_start.lua | An Ancient Feud step 1 | Daniel Steelsoul's "lion" starts the quest (CipSoft line, word for word); Domizian is silent before, then gives the investigation speech and repeats it; later-step keywords do not answer early; the Quest Log shows the step; Domizian's outfit is Sun Priest 1023, addon 1 (last: 23/23).
- af2_investigation.lua | An Ancient Feud step 2 | the blood-stained pagoda (34227) is at 33204,32431,10; the 3 places count only during the investigation, once each, with their message; the talking skulls are silent by day and one answers at night ("undead" counts); Domizian reports with all four (last: 23/23).
- af3_rhargu.lua | An Ancient Feud step 3 (Rhargu's Demand) | Rhargu's food quest: empty cask, "lost cask", the net on cave rats, salt, the cask's 5 steps, the hydra egg on the campfire or an oven; "yes" gives the torch and the goblin zombie cask (stage 4); "lost torch" (last: 21/21).
- af4_ritual.lua | An Ancient Feud step 4 | the torch fails at the bone shrine (stage 5); Domizian's ritual (stage 6); the three doors' keys and the sanctum door opened for real (quest_door.lua); the lion's mane flower cut by every tool, and the petals on the mosaic; the sparkling torch burns the shrine (stage 7); "shrine destroyed" (stage 8) (last: 41/41).
- af4_phrase_setup.lua + af4_phrase_check.lua | An Ancient Feud step 4 | GOD's real client says "The sun guides our hearts. The moon guards our dreams" next to the door, and the talkaction listener gives the sanctum door's key (last: 4/4).
- af5_kills.lua | An Ancient Feud step 5 | werehyaena and werehyaena shaman kills count from Daniel's "yes" (stages 1-8) under the Moon Hunts rule (a summon's kill counts for its master, its own death never); a hyaena never counts; the count caps at 300, and the Quest Log says "Killed: 300 of 300"; Domizian gives the Lion Ring at 300 (stage 9); "lost lion ring" (last: 21/21).
- af6_column.lua | An Ancient Feud step 6 | the Lion Ring is wearable; the lion column goes down only with the ring at stage 9 or after the quest, and always back up; the top statue works only after the quest, the ante-room statue always (last: 14/14).
- af6_heliodor.lua | An Ancient Feud step 7 | the lower-sanctum statue (34110 at 33116,32307,12) gives "prove yourself" and the boss room key; the four beasts' items, accepted only together; the boss door; `AncientFeud.addBossItem` in reward_chest.lua for participants on the step; the mosaic to Heliodor (stage 11); Heliodor's "curse" gives stage 12 and the achievement Drama in Darama (last: 17/17).
- af7_end.lua | An Ancient Feud step 8 | the goblin zombie cask comes alive and decays back; the Hyaena Lairs door stays sealed until the end, then opens with the shortcut key; Domizian's reward (both lion mosaics, shortcuts, stage 13, Quest Log), trade and thanks; a new Lion Ring after the quest (last: 16/16).
- af8_full.lua | An Ancient Feud (whole) | the bot goes from never started to the end in one run, with real NPCs and handlers; the Quest Log shows An Ancient Feud and Rhargu's Demand completed; everything gained is taken back (last: 65/65).
- af9_spawn_events.lua | An Ancient Feud | right after a restart, every startup-spawned werehyaena and shaman in the Hyaena Lairs carries the kill-counter death event (last: 2/2; no bot; needs -Restart).
- af10_boss_timer.lua | An Ancient Feud (4 beasts) | each of the four boss slabs takes the bot into the room (level 250 faked); the cooldown is about 72,000 s (20 h); a second step is refused with "You have to wait 20 hours..."; cooldowns are restored (last: 14/14).
- af11_boss_kill.lua | An Ancient Feud (boss Yirkas Blue Scales) | one real boss kill end to end: the slab, the boss dies by the bot's hit, the bosstiary kill counts (storage 61305000 + race), the slab cooldown, Yirkas' egg comes from the reward chest, and the statue takes the four items; boss points and the Hall of Fame stay unchanged; everything restored (last: 12/12).
- af12_skull_clock.lua | An Ancient Feud (talking skulls) | `AncientFeud.isNight` against the engine's Tibian clock and the real minute window (night = real xx:45-xx:15); a skull answers at night and is silent by day; run twice (last: 9/9 at night, 9/9 by day).
- af13_stump.lua | An Ancient Feud (Lion's Rock stump, D-AF15) | stump 7958 at 33136,32353,5; the way up to the statue is open; it gives 5 lion's manes (9691) once per character, only while Rhargu's demand is open, otherwise "The stump is empty."; the capacity refusal (last: 12/12).
- af13_stump_setup.lua + af13_stump_check.lua | An Ancient Feud | the same stump used by GOD's real client (`@use 33136,32353,5,7958,1`): 5 lion's manes and the stump storage (last: 5/5).
- n3_ancient_feud.lua | An Ancient Feud (dialogue) | Domizian and Daniel Steelsoul transcript lines word for word, including the Grimvale/Maeryn topics (last: 55/55; suite `n3`).
- pg_setup.lua + pg_check.lua | An Ancient Feud (GM playtest guide) | GM shortcuts from LION-SANCTUM-PLAYTEST.md said by GOD's client: `/setstorage ...AncientFeud.Questline 8`, `...Kills 300`, `...AncientFeudDoors 1`, `/getstorage`, `/i 9691, 5`, `/i 34017`, `/goto Domizian`, `/c Bot Tester 1` (last: 10/10).
- pg2_setup.lua + pg2_check.lua | An Ancient Feud (GM playtest guide) | `/pos` onto the Lion's Rock; `/clearcooldown Yirkas Blue Scales` (boss.cooldown.1982); `/removeachievement 510` (Drama in Darama) (last: 7/7).
- p3_moon_hunts.lua (also listed under Moon Hunts) | An Ancient Feud | checks that the Werelions and Werehyaenas hunt's Lion Sanctum opens through the quest (its three door keys and the lion column).

### Bigfoot's Burden
- q1011_gnomedix.lua | Bigfoot's Burden | talking near Doctor Gnomedix during Gnomerik's test (QuestLine 5) no longer passes it.
- q1025_warzone_access_log.lua | Bigfoot's Burden | after the boss item is delivered (Warzone1Access = 1), the quest-log mission shows completed and says "You may enter the first warzone without using a mission crystal."
- q1026_mouthpiece.lua | Bigfoot's Burden | the mouthpiece chest gives one mouthpiece, then nothing until the cooldown ends (`...BigfootsBurden.Mouthpiece`).
- n3_roshamuul_gnomegate_percht.lua | Bigfoot's Burden NPCs (also Roshamuul, Percht) | hi/bye only for Doctor Gnomedix, Gnomenursey and Bigfoot Soldier (also Dream Butterfly and Morax) (last: 16/16).

### Chayenne's Realm
- q1029_chayenne_lever.lua | Chayenne's Realm | Chayenne's lever flips to 2773 and the wall is removed (it used to transform the removed wall); `Storage.ChayenneKeyTime`.

### Child of Destiny / Isle of Destiny
- n3_isle_of_destiny.lua | Isle of Destiny (festival, vocation masters) | transcript lines word for word for Captain Kurt, Druid Yandur, Knight Hykrion, **Paladin Narai**, Sorcerer Estrella, Neill, Tylius, Shanoya, Willem and Ula. Includes the vocation masters' quiz sequences, short and detailed lectures, Neill's festival tour start and Willem's apple trick (the test adds an apple). The bot's vocation is reset temporarily for the no-vocation dialogue. No quest storages are checked (last: 439/439; suite `n3`).
- (Planned, not present: `iod_lib.lua`, `iod1`-`iod9`, from deploy/quests/isle-of-destiny.md.)

### Cults of Tibia
- q1024_cults_souls.lua | Cults of Tibia (Zathroth Remnants / Humans) | the mission shows the recorded soul counts (7 Decaying / 4 Withering) from `Storage.Quest.U11_40.CultsOfTibia.Humans`. Fixed in part: the quest-log texts are still placeholders.

### Dangerous Depths
- q1003_barrel_lever.lua | Dangerous Depths (Explosive Growth / Scouts) | a stale fuse timestamp no longer locks barrel lever aid 57234, while a running fuse still does.
- q1009_warzone_crystals.lua | Dangerous Depths | a big crystal can be harvested once per 5 minutes; small crystals (27507) give something (`...DangerousDepths.Crystals`).
- q1012_depths_counters.lua | Dangerous Depths (Dwarves / Lost Exiles tasks) | worm and lost exile kill counters count from the first kill; no Lua error when no player is the top damage dealer.
- q1027_captured_dwarf.lua | Dangerous Depths (Dwarves) | an escorted Captured Dwarf is removed after 5 minutes (the removal now gets the right creature id).

### Dark Trails
- q1002_dark_trails_rooms.lua | Dark Trails (The Ravager, Death Priest Shargon) | a wiped team's leftover monsters no longer block the lever; a 20-minute kick to the exit; the next team's lever cancels the old kick (4 bots).
- q1017_ravager_heal.lua | Dark Trails (The Ravager) | The Ravager heals on stepping onto a rune tile, at most every 10 s and not while standing still.

### Dawnport (tutorial island; Inigo, the way to Rookgaard)
- npc025_inigo_rookgaard.lua | Dawnport -> Rookgaard (HIGH bug fix) | Inigo sends a player to Rookgaard only after his two questions, answered right away. The engine calls on that path (setTown, changeVocation, the teleport, item removal, money) are wrapped and never run. The level check (<= 9) and `Storage.Dawnport.Mainland` are faked for the bot. Town, vocation, items, money and position must be unchanged at the end (last: 67/67; suite `npc0xx`; 1 bot).
- npc017_npc_say.lua | Dawnport / Rookgaard NPC dialogue | Inigo's hints come one at a time; Seymour's destiny line is heard (`Storage.RookgaardDestiny`) (suite `npc0xx`).
- q1005_lizard_god.lua | Dawnport (Sanctuary of the Lizard God) | after the snake egg offering (one egg taken) the teleport lets the player in, and sends them back before it.
- map006_bounac_chests.lua (also under chests) | includes the **Dawnport key chest** (uid 5027) still giving its key.
- a2_remarks.lua | Dawnport / Rookgaard NPCs | Cipfried and Inigo answer swearing with "We have rules here!" (Edowir too). NPC behaviour, not quest state (suite `a2`).

### Demon Oak
- q1006_demon_oak_oldrak.lua | The Demon Oak | Oldrak gives the hallowed-axe step (Progress 2) only to players who have been in the infested area (Progress 1) (`Storage.Quest.U8_2.TheDemonOak`).

### Elemental Spheres
- q1010_elemental_machines.lua | The Elemental Spheres | the Lord of the Elements lever needs the four machines charged with the vocations' soils; the lever itself no longer charges them (`Storage.Quest.U8_2.ElementalSpheres`).

### Explorer Society
- q3007_explorer_findings.lua | The Explorer Society | the finding chests and Angus' pickaxe hand-in act only on their own step: an advanced explorer keeps QuestLine 40, and the parchment chest works on its step (`Storage.Quest.U7_6.ExplorerSociety`).
- npc001_angus.lua | The Explorer Society (spectral stone) | Angus' topic 32 hands out the spectral stone and sets TheSpectralStone = 53, QuestLine = 53 and SpectralStoneDoor = 1 (suite `npc0xx`).

### Ferumbras' Ascension
- q1001_ferumbras_elements.lua | Ferumbras' Ascension (element levers) | a wrong lever (blue 9110 at 33671,32638,13) and the hourly gem timeout reset the Elements storages without a Lua error.
- q1007_fa_stair.lua | Ferumbras' Ascension | the tower stair leads to floor 9 only with all seven Godbreaker parts.
- q1014_ferumbras_cooldowns.lua | Ferumbras' Ascension (boss levers) | the archdemon levers wait 44 h and the Ascending Ferumbras lever 13 d 20 h (BossLever config).
- q1015_rift_runner.lua | Ferumbras' Ascension (Rift Runner mount) | Ferumbras Mortal Shell drops the mysterious scroll, which gives the Rift Runner only after Ferumbras' Ascension, not after Hero of Rathleton (1 bot).
- q1018_death_dragon_revive.lua | Ferumbras' Ascension (Ragiaz) | a Death Dragon killed next to Ragiaz is revived, unless a Bone Capsule is present.
- q1028_blood_well.lua | Ferumbras' Ascension | the blood well sacrifice needs the well as its target; picked grave flowers grow back (22874 -> 22873).
- mon013_ferumbras_bosstiary.lua | Ferumbras' Ascension (boss data) | the Nemesis bosstiary entry belongs to Ferumbras Mortal Shell (race 1206); Ascending Ferumbras has none.

### Forgotten Knowledge
- q1004_birch_soil.lua | Forgotten Knowledge | birches grown on fertile soil (23814) revert after 10 minutes (`...ForgottenKnowledge.PlantCounter`).
- q1008_frozen_horror.lua | Forgotten Knowledge | entering the Frozen Horror room via the lever no longer sets HorrorKilled.
- q1016_time_guardian_loot.lua | Forgotten Knowledge (The Time Guardian) | the Blazing and Freezing forms carry The Time Guardian's loot. Fixed in part: bosstiary credit for a form kill is open.
- q1023_forgotten_knowledge_log.lua | Forgotten Knowledge (quest log) | a killed boss shows as its mission ("You defeated the rogue Lady Tenebris.", "You defeated the Last Lore Keeper.").

### Grave Danger (with the Cobra Bastion)
- q2014_grave_danger_bosses.lua | Grave Danger | a lich-knight boss killed before the quest started still counts for its grave after the start (Thais grave progress 1), never twice (`Storage.Quest.U12_20.GraveDanger`).
- q2024_king_zelos.lua | Grave Danger (King Zelos) | the lever sends the team to 33436,31572,13; the zone covers the knight rooms; Zelos is created with the ritual start time and four lich knights; the last knight's death stores the seconds taken.
- d1_cobra_bastion.lua | Grave Danger / Cobra Bastion access | boat aid 30255 refuses level 249 and carries level 250 to the island (a protection-zone landing); hawser aid 30256 brings anyone back; the Cobra Bastion Moon Hunt is offered again (last: 9/9; 1 bot).
- map015_oskayaat_crack.lua | Cobra Bastion rope spot (and the Oskayaat crack) | the crack answers with a message instead of failing (its area is missing: workaround only); the Cobra Bastion rope spot in the same script still works.

### Grimvale (Grimvale minis, the Feroxa full moon; base for The Curse Spreads)
- gv1_minis_timer.lua | Grimvale minis (Bloodback, Darkfang, Sharpclaw, Shadowpelt, Black Vixen) | each of the 5 slabs takes the bot into the boss room; the cooldown is about 72,000 s (20 h); a second step is refused; cooldowns are restored (last: 17/17; 1 bot).
- mon001_feroxa_once.lua | Grimvale full moon (Feroxa) | the final phase spawns one Feroxa and schedules nothing that adds more (`Storage.Feroxa.Active`).
- mon002_feroxa_last_form.lua | Grimvale (Feroxa) | killing Feroxa3/Feroxa4 brings Feroxa5, which counts for bosstiary race 1149.
- p3_full_moon.lua | Grimvale Mini World Change | the full moon lasts from the 12th to the 15th server save, with were-creatures on the surface; Feroxa starts only on the 13th (`Storage.Feroxa.Active`, `Storage.Feroxa.Chance`).
- mon017_werelord_loot.lua | Grimvale werelords (boss loot) | werelord loot follows TibiaWiki rates; nothing above 100% (e.g. Black Vixen stealth ring 9.92%).
- npc016_maeryn.lua | Grimvale NPC | Maeryn is spawned near 33331,31686,7. Spawn only (suite `npc0xx`).
- n2_spawns.lua (generic, see section 3) | adds the spawn of Milos (a The Curse Spreads NPC).
- (Planned, not present: `cs1_start` ... and `n3_curse_spreads.lua`, from deploy/quests/the-curse-spreads.md.)

### Heart of Destruction
- q2003_cracklers.lua | Heart of Destruction (Rupture access) | 4 players on the vortex tiles polarize the room; Cracklers become Depolarized; the 10th death gives everyone access storage 14322 (3 bots).
- q2004_devourer_lever.lua | Heart of Destruction (World Devourer, lever aid 14332) | a stale fight storage does not block the lever; the 30-minute timeout resets the team and stops the polarity shifts; login clears a stale storage (3 bots).
- q2005_hod_exits.lua | Heart of Destruction (boss levers) | every boss lever's exit position is walkable (Eradicator's was inside rock).
- mon012_eradicator_race.lua | Heart of Destruction (boss data) | both Eradicator forms credit race 1226; Rupture keeps 1225.
- n3_darashia_and_ankrahmun.lua (dialogue) | the Messenger of Heaven's "heart of destruction" topic.

### Hero of Rathleton
- map001_maxxen.lua | Hero of Rathleton (Professor Maxxen) | 8 machines (21743, aid 24867) power the teleport to the boss room and switch off after their timer; the reward chest (2472, uid 9299 at 33707,32096,15) gives the reward, the Fast Way codes and storage 24850 (`Storage.HeroRathleton.*`).
- q2019_lava_room.lua | Hero of Rathleton (lava room) | one run per team; a failed run stops all its events, frees the room and sends the player out; the kill counter starts at 0.
- hor_wings.lua | Hero of Rathleton (all wings) | machines keep their action id when switched off; each wing's teleport starts one fight per team and resets the wave counter.
- q2001_glooth_horror.lua | Hero of Rathleton (Glooth Horror) | each Glooth Horror stage splits into two of the next stage, up to Empowered.

### In Service of Yalahar (and the Yalahar gate)
- q2008_quara_leaders.lua | In Service of Yalahar mission 7 | a quara leader kill advances Questline 40 -> 41 only for players on mission 7; others keep 30 or 50.
- a3_npc_fixes.lua | Yalahar gate (Peter; also guild-hall greetings and the Blind Orc) | Peter opens his gate only after "pass"/"gate" and a destination ("factory" or "trade quarter"); NPC fix, no quest storage (last: 25/25; 1 bot).
- n3_yalahar.lua | Yalahar creature-NPCs | "hi" only for Golem Guardian, Menacing Mummy, Orc Berserker, A Grumpy Cyclops, Pyromental and Zirkon (last: 15/15).

### Killing in the Name of... (Paw and Fur Society)
- p4_grizzly_data.lua | Killing in the Name of... | all 42 Grizzly Adams tasks match TibiaWiki (kills, levels, exp, points, creatures, boss, achievement); every creature and achievement exists (last: 3/3; suite part).
- p4_grizzly_flow.lua | Killing in the Name of... | join; the Crocodiles task; a real kill counts; the report gives 800 exp, 1 point and the Snapper's teleport; rank rewards (Huntsman ... Elite Hunter) (`Storage.Quest.U8_5.KillingInTheNameOf`) (last: 17/17; 1 bot).
- lib_party_participants.lua (generic) | task and quest kill credit | party credit only with shared experience.

### Kilmaresh Quest
- q2006_kilmaresh.lua | Kilmaresh (Midnight Rituals, Alyxo's missions) | the ritual tools from map objects (scissors, bark peeler, golden symbol, ivory lyre: lyre bag uid 57529); the ingredient NPCs count items; Kallimae's report opens Alyxo (Twelve.Boss 1 -> 2 -> 4, Lyre 4). Fixed in part: Saideh's part is not implemented.
- q2007_fafnar_counter.lua | Kilmaresh (Alyxo's cultist task) | kills count only during the task and stop at 300; the last mission needs all three jobs and gives the Sunray Emblem.
- n3_farmine_issavi_krailos.lua (dialogue) | Guide Meruka's "quest" line points to Eshaya, Kallimae and Alyxo.

### Koshei the Deathless
- q2009_koshei_amulet.lua | Koshei the Deathless | the finished amulet (kept in the KV store) used on Koshei's remains opens the reward door and is returned (`...KosheiTheDeathless.RewardDoor`).
- q2026_koshei_amulet.lua | Koshei the Deathless | the Sweaty Cyclops takes no gold without all four amulet pieces, and the piece is kept.

### Moon Hunts (LunarisOT custom task system, D27)
- p3_moon_hunts.lua | Moon Hunts | the catalog (63 hunts open); take/drop rules; kill credit; the cap; done (Quest Log storage 2); the claim formula; ranks; Hall of Fame (Moonhunter); `!hunt`; Lion Sanctum and Cobra Bastion openings (last: 45/45; 2 bots).
- p3_moon_hunts_gm.lua | Moon Hunts | the `/moonhunts finish` and `/moonhunts marks` GM commands, both syntaxes, wrong use changes nothing (1 bot).
- p3_moon_hunts_npc.lua | Moon Hunts (Orion) | Orion's dialogue; the pick-list window Take and Drop; claim; the shop window; buttons refused away from Orion (1 bot).
- p3_moon_hunts_shop.lua | Moon Hunts (Orion's shop) | rank locks; Marks; addons only after the outfit; outfits, addons and mounts once; Moon Backpack; prey wildcards (1 bot).
- p3_moon_hunts_page.php | Moon Hunts (website) | the website page (last: 35/35).

### Nightmare Knights / The Dreamer's Challenge
- q1013_nightmare_levers.lua | The Dreamer's Challenge (Nightmare Knights) | a rank-3 Nightmare Knight can sacrifice a small diamond at the second lever, which uses its own storage (LeverNightmare2); the diamond becomes the reward.
- n3_venore.lua (dialogue) | A Ghostly Guardian's topics: Nightmare Knights, Brotherhood of Bones.

### Paradox Tower
- q3016_paradox_skulls.lua | The Paradox Tower | the skull sacrifice records `...TheParadoxTower.FirstParadoxAcess` = 1 and teleports the player.

### Primal Ordeal
- q2022_primal_menace_cooldown.lua | The Primal Ordeal (The Primal Menace) | the lever uses the normal boss cooldown.

### Queen of the Banshees
- q3005_banshee_first_seal.lua | The Queen of the Banshees (first seal) | lever 27260 (uid 30012) opens and closes the magic wall and stays a lever.
- map013_banshee_seal.lua | The Queen of the Banshees (third seal) | the lever hint effects are on existing floor-15 tiles.

### Ravenous Madness (Tibia Tales; Hector the Mentor; LunarisOT build, game content chat 2026-10-04)
Storages: `RavenousMadness.STORAGE.*` = `U13_32.RavenousMadness` 47971-47977 (Questline, WolfKills, TrollwutDoor, DenGate,
Reward, ChestUpper, ChestLower), plus Tibia Tales mission 58001. Design: deploy/quests/ravenous-madness.md. No pass counts
are recorded in LAUNCH-PLAN; PATCHES L459 names the tests.
- rm_lib.lua | Ravenous Madness | shared helpers (keys, items, races, vocation and level fakes); not a test.
- rm1_hector.lua | Ravenous Madness (Hector) | TibiaWiki greeting and "started"; level 7 refused; the offer and "no"; "quest" = "mission"; "yes" (step 1, kills 0, Tibia Tales started, Quest Log message); his line at every step (step 2 gives the door key and step 3; step 5 needs the mushroom); the bank still works (1 bot).
- rm2_kills.lua | Ravenous Madness (kills) | rabid wolves count only at step 1 and cap at 20 (the 20th gives step 2 and "Your questlog has been updated."); ragged wolves never count; a summon's kill counts for its master; Trollwut (a stand-in) counts at step 3 only inside his room or den (step 4 and the den gate key) (1 bot).
- rm3_doors.lua | Ravenous Madness (doors and gates) | Canary's quest_door.lua on Trollwut's door (aid 47973) and the den gate (aid 47974); the lair doors (key_door.lua); the four vocation gates (own gate in and out from step 4, others sealed, monks use the blue gate) (1 bot).
- rm4_rewards.lua | Ravenous Madness (rewards) | the remains give the maddening mushroom (44180) and step 5, and another one if it is lost; the four vocation piles of bones give exact items once per character, with a capacity check; the two brass-shod chests give 2 health potions per 24 h (1 bot).
- rm5_benjamin.lua | Ravenous Madness (Benjamin) | at step 6 with the mushroom, "mushroom"/"hector" leads to his question, "yes" takes it and gives step 7; his Postman Missions lines are unchanged (`Storage.Quest.U7_24.ThePostmanMissions.Mission07`) (1 bot).
- rm6_spawns.lua | Ravenous Madness (den) | right after a restart: 11 rabid wolves, 6 cave rats, 2 ragged rabid wolves and Trollwut; the RavenousMadnessDeath event on each; race ids 2417/2418/2419, Trollwut a Bosstiary Bane; corpses; new items; door keys; lair doors unlocked (needs -Restart).
- rm7_full.lua | Ravenous Madness (whole quest) | start to end with the real NPCs and handlers, ending with the Quest Log (1 bot).
- p3_hector_flow.lua | Hector the Mentor (NPC; greeting and "started" updated for Ravenous Madness) | place, transcript keywords, spells per vocation, trade, healing, bank and transfers (last: 90/90; suite part).

### Roshamuul Quest
- q2025_sandomo_record.lua | Roshamuul (Sandomo) | registering inquisition gold adds to the total record (250 + 105).
- mon010_roshamuul_kills.lua | Roshamuul | frazzlemaw and silencer kills add to the counts Sandomo pays for (`...RoshamuulQuest.Roshamuul_Killed_*`).

### Rookgaard quests (The Rookie Guard, Minotaur Hell, Captain Iglues' treasure)
- q3015_edge_errors.lua, part 3 | The Rookie Guard (mission 12) | the tarantula trap used on an empty tile or an inventory slot raises no Lua error (`...TheRookieGuard.Mission12`).
- map007_duplicate_chests.lua | Rookgaard chests (Captain Iglues' treasure uid 5028, Minotaur Hell chests uid 5029/6121, Combat Knife chest 6117) | the chests have their uids and give their rewards through quest_reward_common (questKV "completed").
- npc011_greet_matcher.lua | Rookgaard NPC (Seymour) | Seymour answers "hint" mid-conversation (also Dixi's greeting) (suite `npc0xx`).
- n3_gray_beach_nostalgia_rookgaard.lua | Rookgaard nostalgia / Gray Beach | Old Rock Boy and Kizar transcripts (last: 33/33).

### Shattered Isles
- map002_laguna_turtle.lua | The Shattered Isles (Laguna Islands access) | Marina's sea turtle (uid 3206) carries players with `...TheShatteredIsles.AccessToLagunaIsland` and sends others back.
- q3011_goroma_sacrifice.lua | The Shattered Isles (Goroma forcefield) | the forcefield opens only with four mushrooms on the four coal basins; the mushrooms are consumed.

### Soul War (and the Soulpit)
- q2020_ebb_and_flow.lua | Soul War (Ebb and Flow) | every map switch updates the zone's players once (callbacks no longer pile up).
- a5_broken_commands.lua (also generic) | Soul War GM tools | `/removetaint` (Soul War taint) and `/changeflowmap ebb` (path exists, usage on unknown word) from soul_war_mechanics.lua (1 bot).
- mon019_experience.lua | Soul War / Issavi hunting creatures | 15.11-era experience values. Monster data only.
- q2029_soulpit_busy.lua | Soulpit (soul core obelisk) | a soul core on the active obelisk answers "Someone is fighting in the soulpit!" and starts nothing.

### Spike Tasks
- q2016_ghost_detector.lua | Spike Tasks | the ghost detector always picks a walkable target (120 targets on floors 8-10).
- q2017_lodestone.lua | Spike Tasks | the lodestone charges monoliths only during Gnombold's charge task.
- q3020_spike_levels.lua | Spike Tasks | division teleports allow Upper 25-49, Middle 50-79 and Lower 80+; the way out is not restricted.
- q3024_spike_quest_log.lua | Spike Tasks (quest log) | with fame points the Spike Task quest shows and mission 1 says "42 fame points".
- npc014_gnomux_shop.lua | Spike Tasks (Gnomux) | all 7 Spike tools are tied to their task storage (suite `npc0xx`).

### Spirit Hunters
- q2031_spirit_meter.lua | Spirit Hunters | the spirit meter works on the gravestone only during mission 1 (`Storage.Quest.U8_7.SpiritHunters`).

### Svargrond Arena (Barbarian Arena)
- q2018_arena_death.lua | Svargrond Arena | SvargrondArenaPlayerDeath is registered at login; dying resets the pit progress (`...BarbarianArena.PitDoor`) and cancels the pending kick.
- n3_svargrond_and_port_hope.lua (dialogue) | the Svargrond guards Eirik, Fynn and Sirik describe the arena (no quest state) (last: 320/320).
- Note: the PvP arena masters Brutus, Shadowpunch, Brom and Roughington in the n3 tests are not the Svargrond Arena quest.

### The Ancient Tombs
- q2012_thalas_levers.lua | The Ancient Tombs (Thalas) | all 8 levers (aid 12121) open his teleport; the levers reset after 20 minutes.
- q2013_mahrdis_room.lua | The Ancient Tombs (Mahrdis) | the room can be entered again after dying or leaving; without the coal basin the player is sent back.
- n3_darashia_and_ankrahmun.lua (dialogue) | The Crone (Vashresamun's tomb and melody) transcript.

### The Cradle of Monsters
- d2_vasko.lua | The Cradle of Monsters mission 1 (Access to the Laboratory) | "mission" asks for 10 bug meat (24382) and a mushroom pie (16103) and starts the log (QuestLine 1); one item short changes nothing; with the food: QuestLine 2, Access.Laboratory 1, and the Laboratory door at 33792,32576,8 opens (deeper doors stay closed) (last: 9/9; 1 bot).

### The Dream Courts
- q2010_seven_keys.lua | The Dream Courts (The Seven Keys) | the first key counts as 1; the old lock opens with six keys, once.
- q2011_painting_portal.lua | The Dream Courts | both halves of the painted portal lead to 32114,32014,13.
- q2023_dream_scar_days.lua | The Dream Courts (Dream Scar) | on each weekday the lever spawns the boss whose arena map is loaded; Alptramun's summon count resets.
- mon020_izcandar_corpse.lua | The Dream Courts (Izcandar) | the champion forms leave a corpse, not a wall piece.
- mon015_loot_ids.lua (generic loot scan) | includes Izcandar Champion of Summer's ring of red plasma.

### The First Dragon
- q3004_first_dragon.lua | The First Dragon | asking Tamoril about the lairs again keeps the kills and access; the sacred-sites counter is 3 when all are visited (Zorvorax opens), and zeroed characters repair themselves.

### The Hidden City of Beregar
- q3015_edge_errors.lua, part 2 | The Hidden City of Beregar (Pythius the Rotten) | no Lua error when Pythius dies with no killer, a monster killer or a summon killer; a summon's owner is teleported to the reward room.

### The Ice Islands
- q3019_husky_kill.lua | The Ice Islands | the first husky killed counts as 1 (`...TheIceIslands.HuskyKill`).
- n3_svargrond_and_port_hope.lua (dialogue) | the guards' "mission" line points to Iskan's dog (Ice Islands start).

### The New Frontier
- q3006_new_frontier_arena.lua | The New Frontier (mission 9 arena) | a stale lock no longer blocks the arena; the 30-minute clear sends the team out and releases the lock; an old clear leaves the next team alone (1 bot).
- npc022_new_frontier_discount.lua | The New Frontier (after mission 2) | Brodrosch's Farmine fare is 160 instead of 210 (suite `npc0xx`).
- n3_farmine_issavi_krailos.lua (dialogue) | Lizard Tunnel Guard ("hi" only).

### The Pits of Inferno
- q3012_timed_bosses.lua | The Pits of Inferno (and the Their Master's Voice Mad Mage) | timed boss spawns add no new boss while theirs is alive.
- q3015_edge_errors.lua, part 5 | The Pits of Inferno | a failed boss spawn raises no Lua error.
- n3_darashia_and_ankrahmun.lua (dialogue) | The Gate Keeper transcript.

### The Secret Library
- q3009_mazzinor.lua | The Secret Library (Mazzinor) | hits on Mazzinor are credited to the attacker; a Wild Knowledge leaves its vortex.
- q3018_asura_portals.lua | The Secret Library (Asuras) | only the writing-desk tiles give the ancient map; the expel timer is 10 minutes.
- q3021_parchment_global.lua | The Secret Library (Lokathmor parchment) | the script no longer defines a global onUse. Fixed in part.
- map008_falcon_chests.lua | The Secret Library (Falcon Bastion chests) | the coast chest (uid 6105) refills after 24 h (`...FalconBastion.ChestsTimer.Coast`).
- mon021_death_events.lua | The Secret Library (The Scourge of Oblivion) and Giant Spider Wyda | the kills grant Library Liberator and Someone's Bored.

### The Thieves Guild Quest
- q3001_fishnapping_door.lua | The Thieves Guild mission 6 | door 7941 at 32359,32787,6 has aid 51394; the key lets the player in; with the fish the door lets them out (`...TheThievesGuildQuest.Mission06`).

### The Way of the Monk
- p4_wheel_shrines.lua | The Way of the Monk (shrines) | the 10 shrines are registered; only Ambassador Manop starts the count, for monks; a non-monk who never started can still walk the shrines to ShrinesCount 11 (engine diff c09); the order and levels are enforced (no bots).
- p4_wheel_suite.lua (Wheel of Destiny suite, step c09) | The Way of the Monk points | sets MONK_SHRINES (49102) = 11 for a knight and checks the wheel bonus.
- p4_wheel_data.lua | The Way of the Monk | reads the wheel config `wheelMonkQuestBonus` / `monkQuestTotalShrines`. Data only.
- npc002_blue_valley.lua | Blue Valley NPCs incl. Ambassador Manop | spawns and Enpa Rudra's Swift Jab answer. No quest steps (suite `npc0xx`).

### Their Master's Voice
- q3022_masters_voice.lua | Their Master's Voice | after a run is reverted, the slime-gobbler waves can summon the Mad Mage again.
- q3012_timed_bosses.lua, q3015_edge_errors.lua part 4 | Their Master's Voice (Mad Mage timed spawn) | one boss at a time; no Lua error on a failed spawn.

### Threatened Dreams
- q3017_raven_herb.lua | Threatened Dreams mission 3 | the next raven herb can be picked after 30 minutes (it was about 20.8 days).
- n3_ab_dendriel.lua, n3_kazordoon.lua (dialogue) | Tooth Fairy, Benevola (Feyrist, Alkestios) and Grumpy Stone ("mission": "Don't bother me!") transcripts.

### To Blind the Enemy
- q3013_mirror.lua | To Blind the Enemy | the mirror on anything else raises no Lua error; on the crystal ball (aid 4001) it does the quest step, and the ball comes back after a minute.

### What a Foolish Quest
- q3002_sam_contract.lua | What a Foolish Quest mission 9 | Sam hands out the contract; the magical inkwell signs it; Sam takes it back (Contract = 1).
- q3014_cat_basket.lua | What a Foolish Quest | the queen's cat basket: a cat jumps out for 10 s (CatBasket = 1), with no Lua error.

### Wrath of the Emperor
- q3015_edge_errors.lua, part 1 | Wrath of the Emperor (mission 2) | the first sacred coal purifies the corrupted pool (10494, aid 8025) and is used up; a second coal is kept; the pool corrupts again after the timer.
- npc023_sleeping_dragon.lua | Wrath of the Emperor NPC | A Sleeping Dragon is spawned and invisible (suite `npc0xx`).

### Other quest-adjacent single items
- map004_rented_horses.lua | Horse Station world change | an expired horse rental is taken back (`...HorseStationWorldChange.Timer`) (2 bots).
- map006_bounac_chests.lua (+ map006_ingame_setup/check) | Bounac chests; Deeper Fibula, Panpipe and Dawnport key chests | Bounac chests (aid 2000, uid 5000-5002) give their own contents via quest_system1 again; the key chests (uid 5025-5027) still give their keys (`Storage.Quest.Key.ID3980`); the in-game part opens a Bounac chest with the real client.
- n3_venore.lua | **Norman the Foreman** (and Scott the Scout, Frank the Plank, the workers, Pyro Peter, Kalvin) | today's transcript only. Norman's "mission" points to AVIN; Pyro Peter's "mission" mentions Shadowthorn; Kalvin covers quest outfits and addons. No quest state (last: 396/396). (Planned, not present: `vdt_lib.lua`, `vdt1`-`vdt5`, from deploy/quests/norman-the-foreman.md.)
- n3_farmine_issavi_krailos.lua | Krailos goblins and ogres (A Goblin Exile, An Imprisoned Goblin, Nibble, Grubokk, Vuzrog) | transcript only (last: 169/169). **Goblin Merchant (Rafzan): no test exists.** (Planned: `gm_lib.lua`, `gm1_rafzan` ... `gm6_daily`; Rafzan's lines will be added to n3_venore.)
- n3_edron.lua | Telas Golem ("mission"), A Dark Priestess | transcript only (last: 97/97).
- n3_darashia_and_ankrahmun.lua | An Ancient Priest (Horestis), Samir, Djema | transcript only (last: 174/174).
- n3_rathleton.lua | Emily ("quest" -> the magistrate) | transcript only (last: 59/59).
- n3_carlin.lua, n3_liberty_bay.lua, n3_thais.lua, n3_elf_farewell.lua | city NPC transcripts with no quest content (Liberty Bay has Explorer Society and Raymond Striker topics as flavour only).

---

## 3. Generic / system tests touching quest machinery

- lib_party_participants.lua | task and quest kill credit | `Participants(player, true)` gives party credit only with shared experience active (1 bot).
- a5_broken_commands.lua | storage and quest GM commands | `/getstorage` and `/setstorage` (manage_storage.lua) with a real quest path (`Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard`) and an unknown path ("Unknown storage"); `/removetaint`; `/changeflowmap`; `/zones`; `/inbox`; and more (1 bot).
- mon003_reward_spawn.lua | reward bosses | bosses that also set monster.name still get their reward chest on spawn.
- mon004_reward_participants.lua | reward bosses (Bakragore and 14 others) | a creature appearing next to a boss no longer wipes its participant list.
- mon005_reward_stacks.lua | reward bag | loot above a stack size (165 crystal coins, 211 ultimate mana potions) arrives in full.
- mon016_false_god_loot.lua | boss loot | boss loot chances are at most 100%.
- mon018_boss_values.lua | boss data | experience, health and loot of The Source of Corruption, Brain Head, The Sandking and Sir Nictros.
- p3_hof_record.lua | Hall of Fame | quest firsts through real storage updates (`HOF.quests[1].storage`), Elite Hunter firsts, boss kills (Grorlam, Robby the Reckless), voids, restart loading (2 bots).
- p3_halloffame_page.php | Hall of Fame website | the "Quests" box, seeded `quest:inquisition`.
- p5_discord_bridge.php | Discord bridge | posts Hall of Fame quest firsts (seeded `quest:annihilator`) and boss kills.
- p3_daily_boosts.lua (+ _after, .ps1) | boosted boss of the day | candidate rules and bosstiary slot reset. Boss system, not quests.
- pp5_creature_pages.php | website creature pages | the boss filter and pages (Feroxa, Goshnar's Malice).
- npc009_parse_message.lua | NPC system | parseMessage leaves shared message tables alone. PATCHES says this affected Vascalir's mission texts; the test uses generic names (suite `npc0xx`).
- npc018_keywords.lua | NPC system | keywords with capitals or "-" match (Kais "kais", Lothar "four-leaf clover") (suite `npc0xx`).
- n2_spawns.lua | NPC spawns | 30+ added and moved NPC spawns, including quest NPCs (e.g. Milos for The Curse Spreads, Guardian of the Deep Seas, the Oramond NPCs), with transcript keywords for the new NPCs (last: 134/134; suite part).
- bot_snapshot.php | test helper | the DB snapshot used to prove a quest bot test left the character unchanged.
- p5_changelog_page.php | website | the "Quests" area filter on the changelog. Website only.

**Matched by the patterns but not about quests (left out):**
- `teleport` in most npc0xx/p*/n1 tests: the bot is moved beside an NPC.
- `request` caught by "quest" in the PHP tests.
- addon/outfit/mount in the store, VIP, founder and website tests.
- The Exaltation Forge tests (p4_forge_*): a system, no quest content.
- map005, map009, map010, map011, map012 (furniture, corpses, raids, gold converter, the Kazordoon lift lever).
- mon006/mon007 (raids); mon008/009/011/014/015/019 (monster data scans).
- npc003-npc008, npc010, npc012, npc013, npc015, npc019-npc021, npc024 (shops, fares, bank, spells, blessings).
- lv1/lv2 (level stats), cmd1-3, p1/p2/p3 economy, antibot and events tests.
- install/backup/health/gamekey scripts.

---

## 4. Planned quest tests named in deploy/quests/*.md that do not exist yet

| Design doc | Planned tests (absent from deploy/tests) |
|---|---|
| goblin-merchant.md | `gm_lib.lua`, `gm1_rafzan` ... `gm6_daily`; Rafzan added to `n3_venore` |
| norman-the-foreman.md | `vdt_lib.lua`, `vdt1_norman`, `vdt3_pathfinder` ... `vdt5_daily` |
| isle-of-destiny.md | `iod_lib.lua`, `iod1` ... `iod9`; `n3_isle_of_destiny` regenerated |
| the-curse-spreads.md | `cs1_start` ..., `n3_curse_spreads.lua`; `GrimvaleQuest.Started` to be added to `af_lib` AFT.KEYS |
| ravenous-madness.md | built: rm_lib, rm1-rm7 exist (section 2) |
| peter-yalahar-gate.md | built: `a3_npc_fixes` (25/25) |

---

## 5. Search coverage

- **Folder scanned:** `C:\Users\svega\TibiaOT\deploy\tests\` recursively, with PowerShell `Get-ChildItem` + `Get-Content -Raw` +
  regex (not the Grep tool). **353 files scanned** (281 .lua, 36 .php, 29 .ps1, 7 .sh).
- **Also read for context:**
  - `run.ps1`, `npc-regression.ps1`, `n3_lib.lua`, `af_lib.lua`, `rm_lib.lua`
  - `deploy/AUDIT-REPORT.md` (fix table)
  - `deploy/LAUNCH-PLAN.md` (result rows)
  - `deploy/PATCHES.md` (rows for Ravenous Madness, An Ancient Feud, Inigo)
  - `deploy/quests/*.md` (test references)
  - No README or index exists in `deploy/tests`; `deploy/` has none for tests either (only LION-SANCTUM-PLAYTEST.md for
    the pg tests).
- **Generic patterns** (case-insensitive, file names and contents): `quest`, `(?<!re)quest`, `mission`, `questlog|quest log`,
  `storage`, `lever`, `chest`, `boss`, `teleport`, `actionid|setActionId|getActionId|\baid\b`, `uniqueid|getUniqueId|\buid\b`,
  `\bdoors?\b`, `\baccess\b`, `addon|outfit|\bmounts?\b`, `\btasks?\b`.
- **Quest-name patterns:**
  - `svargrond|arena`, `ancient feud|lion sanctum|rhargu|heliodor`, `ravenous|madness`,
    `killing in the name|grizzly`, `inigo|rookgaard|dawnport|tutorial`, `isle of destiny`, `goblin merchant|goblin`,
    `norman`, `\bpeter\b|yalahar`, `curse spreads`, `grimvale|werelord|feroxa`, `cradle`, `vasko`, `narai`,
    `soul war|soulwar|soulpit`, `moon hunt|moonhunt`, `forge`
  - plus the name checks `Rafzan|Milos|Yoem|Foxtail|Oracle|Destiny Seer|Salbra|Kallimae|Eshaya|Iskan|Halvar|annihilator|inquisition`
  - name prefixes `^q\d`, `^af`, `^rm`, `^n3`, `^npc0`, `^map`, `^mon`, `^gv`, `^hor`, `^d\d`, `^pg`
- **Datapack script paths** captured by each test (`scripts/quests/...`) were listed to map every q test to its quest
  folder.
- **Notes search:** `\bskip|TODO|\bknown\b|broken|FIXME|xfail|not implemented|still open|not fixed`. No quest test is
  marked skipped, xfail or known-broken (section 1).
- **Counts:**
  - 290 of 353 files hit at least one raw pattern. The raw hits are mostly noise (bot `teleportTo`, "request", store
    addons).
  - **Files listed in section 2 (quest coverage): 169 existing test files.** That counts quest-specific tests plus the
    n3 dialogue batches and the data or partial tests cross-listed under a quest:
    - 71 q* (every q test in the folder)
    - 19 af* (af1-af13 with the setup/check parts, and af_lib)
    - 4 pg*
    - 8 rm* (rm1-rm7 and rm_lib)
    - 10 map*: map001, 002, 004, 006_bounac_chests, 006_ingame_setup, 006_ingame_check, 007, 008, 013, 015
    - 10 mon*: mon001, 002, 010, 012, 013, 015, 017, 019, 020, 021
    - 9 npc0*: npc001, 002, 011, 014, 016, 017, 022, 023, 025
    - 17 n3_* city and quest batches (n3_lib is described in section 1)
    - 21 others: d1, d2, gv1, hor_wings, a2_remarks, a3_npc_fixes, a5_broken_commands, lib_party_participants,
      n2_spawns, p3_full_moon, p3_hector_flow, p3_moon_hunts x5, p4_grizzly x2, p4_wheel_shrines, p4_wheel_suite,
      p4_wheel_data
  - **Files listed only in section 3 (generic/system): 14** (mon003, mon004, mon005, mon016, mon018, npc009, npc018,
    p3_hof_record, p3_halloffame_page, p5_discord_bridge, p3_daily_boosts, pp5_creature_pages, bot_snapshot,
    p5_changelog_page). Section 3 also repeats a5, lib_party_participants and n2_spawns from section 2.
  - **Total distinct files matched and listed: 183 of 353.** About 115 of them are quest-specific (q, af, pg, rm, d1,
    d2, gv1, hor_wings, npc001/014/022/025, the quest map files, p4_wheel_shrines, p4_grizzly, p3_moon_hunts); the rest
    are dialogue, NPC, boss-data or system tests that touch quest content.
  - Every listed file was opened at least for its header comment and its main `t.check` messages. For the n3 files,
    every NPC and keyword was listed.
