# Quest findings in deploy/AUDIT-REPORT.md

Source: `C:\Users\svega\TibiaOT\deploy\AUDIT-REPORT.md` (1971 lines). It is a read-only datapack audit run on 2026-09-27, with a fix session on 2026-09-28. This file was cross-checked against `deploy\PATCHES.md` (672 lines) and `deploy\LAUNCH-PLAN.md` (578 lines). Nothing in the repo was changed.

## How the report is built

- **Finding ids:** `Q1-nnn` (Quests A-F), `Q2-nnn` (Quests F-T), `Q3-nnn` (Quests T-W), `MAP-nnn` (Map and items), `MON-nnn` (Monsters, bosses and raids), `NPC-nnn` (NPCs). Each finding has its own `### <id>` section with these fields: title, severity, verification state, area, confidence, Locations, Player impact, Evidence, Suggested fix, Verifier, and Verifier corrections.
- **Severity scale:** 1 = Crash / Lua error, 2 = Progression blocker, 3 = Exploit, 4 = Wrong behaviour / values, 5 = Text polish. The severity in each finding heading is final, after any verifier change.
- **Verification state:** confirmed, uncertain (needs an in-game test), or unverified (none in this report). Findings that were checked and found not to be bugs are listed under "Refuted" (8 of them, all about quests).
- **Fix status:** the finding sections carry no fix marks. Fix status comes from three places:
  - the "Fix progress" table (rows #1-#137, lines 49-185, with result, commit and test);
  - the "Open after the fix session" list (lines 231-244, where only NPC-021 is struck through);
  - bold "not fixed" / "part" entries in the Fix progress table.
- **Abbreviations in the status column:**
  - **AR #n** = AUDIT-REPORT "Fix progress" row n.
  - **PATCHES Lnn** = the line of that finding's row in `deploy/PATCHES.md`. The audit fix table is at L56-L187.
  - **LP** = `deploy/LAUNCH-PLAN.md`. LP names only two finding ids: NPC-021 (L54, L180) and MAP-015 (L137, "Blocked: needs an .otbm edit"). Every other finding has "LP: none".
- **Paths:** paths are relative to `server/data-otservbr-global/` unless they start with `data/` (that is `server/data/`) or `src/` (engine C++).
- **What "fixed" means here:** "fixed" is what AUDIT-REPORT and PATCHES record from 2026-09-28. The game code was not re-checked for this inventory. Later chats changed some of the same areas:
  - the loot audit, PATCHES L398;
  - D29, "spells come with the level" (`toggleLearnSpells = false`), PATCHES L397.

## Counts

| | Count |
|---|---|
| Findings in the report (excluding refuted) | 137 |
| Judged quest-related (main list below) | **112** |
| Refuted quest findings (listed under their quest) | 8 |
| Borderline: related systems, not quests (separate list) | 12 |
| Not relevant (excluded, listed at the end) | 13 |

The 112 quest-related findings by severity: sev 1 = 10, sev 2 = 27, sev 3 = 15, sev 4 = 50, sev 5 = 10.

The 112 by status:
- **102** marked fixed.
- **6** fixed in part: MAP-016, Q2-006, Q1-016, Q1-024, Q3-021, NPC-016.
- **4** not fixed: MAP-003, Q2-027, Q1-030, Q1-020.

### Quest items still open (AR "Open after the fix session" plus the PATCHES notes)

- **MAP-003:** the 36 Roshamuul "ruined stairs" teleports have no destinations.
- **Q2-027:** the fourth In Service of Yalahar reward chest (uid 30091, yalahari footwraps) is missing.
- **Q1-030:** needs a real-Tibia reference on whether Zarcorix vanishes.
- **Q1-020:** the Deeplings world-change crystal chain needs new content.
- **Q1-016:** killing a Time Guardian form gives no bosstiary credit.
- **Q1-024:** the Cults of Tibia quest log still has placeholder texts ("ASD", "INTERNAL MESSAGE").
- **Q3-021:** the Lokathmor and Ghulosh mechanics are not implemented (both stay plain fights on purpose).
- **Kilmaresh:** Saideh's part of The Revenge of the Ogres is not implemented (MAP-016 / Q2-006). The other MAP-016 ids were left unchanged. The Aspiring Oracle, Wanted and A Shark in Need missions were never checked.
- **MON-021:** "Someone's Bored" still has no source, because nothing spawns Giant Spider Wyda (PATCHES L136).
- **NPC-016:** apart from Maeryn, the unspawned NPC scripts were left as they are.

**None of these open quest items is in LAUNCH-PLAN.md**, by id or by keyword. I searched for Roshamuul, footwraps, 30091, Zarcorix, Deepling, Saideh, Time Guardian, Cults of Tibia, ASD, Lokathmor, Ghulosh and Wyda. They are recorded only in AUDIT-REPORT, and Kilmaresh and Wyda also in PATCHES. MAP-015, a borderline item, is the only one tracked in LP.

---

## Generic / system-level

### Chest system (quest chests, startup chest tables)

- MAP-006 | Chest system: quest_system1 (aid 2000) vs quest_reward_common (uid 5000-9000), Bounac chests | 3 Exploit, confirmed | Three Bounac chests (aid 2000 + uid 5000/5001/5002) are taken over by quest_reward_common, because the engine checks the uid before the aid. They hand out the Deeper Fibula golden key, the Panpipe silver key and the Dawnport key (skipping those quests) instead of their gold ingots. Files: scripts/actions/system/quest_reward_common.lua:154,264; startup/tables/chest.lua:88,96,104; src/lua/creature/actions.cpp:222 | marked fixed (AR #40, 871ccde, test map006_bounac_chests; PATCHES L96: ChestUnique entries renumbered); LP: none
- MAP-007 | Chest system: duplicate ChestUnique keys (Captain Iglues' treasure; a Rookgaard Minotaur Hell chest) | 4, confirmed | chest.lua defines [6117] and [6121] twice. The later entry wins, so the first chest of each pair never gets its uid and stays an empty container. Files: startup/tables/chest.lua:1182,1190,1224,1233 | marked fixed (AR #57, 353faea, test map007_duplicate_chests; PATCHES L112: new uids 5028, 5029); LP: none
- MAP-008 | Chest system: timed chests (Falcon Bastion, The Secret Library) | 4, confirmed | ChestUnique 6105-6110 set `time = 24`, but quest_reward_common only knows `timerStorage`. So each daily chest can be looted once per character, ever. The KV branch also writes the timer under the literal key "params.questName". Files: startup/tables/chest.lua:1088; scripts/actions/system/quest_reward_common.lua:92,100,183 | marked fixed (AR #58, 986c898, test map008_falcon_chests; PATCHES L113); LP: none

### Boss reward chests (reward-boss system)

- MON-003 | Reward-boss spawn callback (register_monster_type) | 4, uncertain | The `name` parser and the `rewardBoss` parser both set mtype.onSpawn, and pairs() order decides which one is kept. A reward boss that sets monster.name may therefore spawn with no reward chest and drop nothing: Eradicator2 (Heart of Destruction), Feroxa5 (Grimvale), The Rootkraken. Files: data/scripts/lib/register_monster_type.lua:7,17,199; monster/quests/the_curse_spreads/feroxa5.lua:4; monster/quests/heart_of_destruction/eradicator2.lua:4; monster/bosses/the_rootkraken.lua:4 | marked fixed (AR #122, 4b0e249, test mon003_reward_spawn; PATCHES L176); LP: none
- MON-004 | Reward participation wiped by setReward(true) in onAppear (15 bosses) | 4, confirmed | Every creature placed in a boss's view resets the boss's participant list. Players who died or left before the last reset lose their reward. Affected bosses:
  - Bakragore, Chagorz, Ichgahal, Murcion, Vemiath (Rotten Blood)
  - Mitmah Vanguard (Adventures of Galthen)
  - Arbaziloth (No Rest for the Wicked)
  - The Red Knight, Rewar the Bloody (2 files), Nargol the Impaler, Magnor Mournbringer (Grave Danger)
  - Timira (Marapur)
  - Dreadful Disruptor (Soul War)
  - Dragon Hoard

  Files: the 15 monster files cited in AR; data/libs/functions/monster.lua:160 | marked fixed (AR #64, 0b74a52, test mon004_reward_participants; PATCHES L119); LP: none
- MON-005 | Reward chest caps stackable drops at 100 | 4, confirmed | addRewardBossItems adds a stackable in one call, which is capped at 100. Affected drops include Bakragore's crystal coins, the Dream Courts bosses' royal stars and Urmahlullu the Weakened's (Kilmaresh) drops. 72 reward-boss files are affected. Files: data/libs/functions/container.lua:78-79; monster/bosses/bakragore.lua:87-88; monster/quests/the_dream_courts/bosses/izcandar_the_banished.lua:107; monster/quests/kilmaresh/urmahlullu_the_weakened.lua:83 | marked fixed (AR #65, 99e1395, test mon005_reward_stacks; PATCHES L120); LP: none

### Quest monsters and bosses: values that span several quests

- MON-008 | Monster attacks with positive damage (heal the player) | 4, confirmed | 40 attack lines heal the player, including many quest monsters:
  - Oberon's Bile, Hate, Ire and Spite (Secret Library)
  - Black Vixen, Darkfang, Sharpclaw (The Curse Spreads)
  - Animated Rhino, Animated Clomp, Cult Believer, Cult Enforcer, Cult Scholar (Cults of Tibia)
  - Cursed Gladiator (Svargrond Arena)
  - Mozradek (Kilmaresh)
  - Angry Demon (Annihilator)
  - Lava Lurker Attendant (Dangerous Depths)
  - Brother Worm, The Fear Feaster, The Pale Worm, The Unwelcome (Feaster of Souls)

  Files: the 40 monster-file lines listed in AR (L1135) | marked fixed (AR #68, dec813d, test mon008_positive_damage scans every attack; PATCHES L123, 36 files); LP: none
- MON-015 | Wrong or non-pickupable loot ids (several quest bosses) | 4, confirmed | Wrong loot ids for:
  - Sugar Daddy
  - Izcandar Champion of Summer (Dream Courts)
  - Dharalion
  - Megasylvan Yselda (Adventures of Galthen)
  - Ratmiral Blackwhiskers and Tentugly's Head (A Pirate's Tail)
  - The Dread Maiden (Feaster of Souls)
  - Thawing Dragon Lord (Secret Library)

  Files: monster/bosses/sugar_daddy.lua:91-92; izcandar_champion_of_summer.lua:99; dharalion.lua:95; monster/quests/adventures_of_galthen/megasylvan_yselda.lua:79; a_pirates_tail_quest/ratmiral_blackwhiskers.lua:87, tentuglys_head.lua:74; feaster_of_souls/the_dread_maiden.lua:89; the_secret_library/bosses/thawing_dragon_lord.lua:69 | marked fixed (AR #75, 3985d69, test mon015_loot_ids; PATCHES L130); LP: none

### Quest NPC dialogue system (npclib)

- NPC-009 | NpcHandler:parseMessage changes the shared message table | 4, confirmed | The first player's name, price or fare is written permanently into multi-line texts. Affected: Al Dee's greeting, 20 Twist of Fate prompts, **Vascalir's Rookie Guard mission 11/12 completion texts** (vascalir.lua:782,890) and the steamship fare prompts. Files: data/npclib/npc_system/npc_handler.lua:355-382,405-417; data/npclib/npc_system/modules.lua:72-73; npc/al_dee.lua:171; npc/vascalir.lua | marked fixed (AR #86, 6cc6d10, test npc009_parse_message; PATCHES L141); LP: none
- NPC-017 | npcHandler:say called with the wrong arguments, so quest hints are silent | 4, confirmed | Lines that were never shown:
  - Duncan's "firebird" codeword for Morgan (Pirate Outfits, sabre addon step; checked in duncan.lua:134)
  - Seymour's dead-rat count and destiny (Rookgaard)
  - Vascalir's "rats left" (The Rookie Guard)
  - Gnomerik's and Gnomission's refusals (Bigfoot's Burden)
  - Inigo's hints (Rookgaard)
  - Lynda's wedding text

  Files: npc/duncan.lua:134; seymour.lua:80,199-205; vascalir.lua:340; gnomerik.lua:217; gnomission.lua:85,103,125; inigo.lua:529; lynda.lua:227-236 | marked fixed (AR #94, 070a71b, test npc017_npc_say; PATCHES L149); LP: no id, but LP L352 notes the npc017 test was later adjusted (Seymour's destiny is once per character)
- NPC-018 | Keywords that can never match (capital letters, unescaped "-") | 5, confirmed | Topics that never get an answer: Kais, Kendra/Kendra (Thais) "Nostalgia", Oswald, Sinatuki, Lothar, and the Blue Valley monk NPCs ("three-fold path", "enpa-deia", "sempi-enpa", "Blue Valley" pairs). Files: data/npclib/npc_system/keyword_handler.lua:59,180; npc/kais.lua:76; kendra.lua:82; kendra_thais.lua:82-83; oswald.lua:71; sinatuki.lua:54; lothar.lua:73; enpa_rudra.lua:182-254; dajcho_the_monk.lua:39-58; chesa_the_guardian.lua:39-49; saih_the_guardian.lua:44; bodh_the_kan.lua:39; dahr-enpa_rahng.lua:39; ambassador_manop.lua:82 | marked fixed (AR #127, d6aeb04, test npc018_keywords; PATCHES L179); LP: none

### Multi-quest findings (map aid/uid, edge-case errors)

- MAP-016 | Quest action/unique ids that exist on no map object, no startup table and no runtime setter | 2, confirmed (raised from 4), confidence low | 17 dead registrations:
  - Kilmaresh: uids 57518, 57525-57530, 57543-57544 and aids 57531-57542, plus `scissors:uid(uniqueid)` on an undefined global
  - In Service of Yalahar: uid 30091
  - Grave Danger: aids 36568, 36569, 14561
  - Their Master's Voice: aid 47710 (plus the undefined Entrance_onStepIn)
  - Liquid Death: aid 4901
  - The Lost Brother: aid 12441
  - Beregar gap: aid 50111
  - Calassa comb door: aid 50161
  - Elemental Spheres: aid 9029
  - Dangerous Depths: aid 57303
  - Deepling bosses: uids 28574-28576

  Files (under scripts/quests/):
  - kilmaresh_quest/actions_basin.lua:14, actions_scissors.lua:15, movements_tpvoc.lua:45, movements_firetp.lua:103, movements_steptile.lua:29
  - in_service_of_yalahar/actions_reward.lua:44
  - grave_danger_quest/actions_custodian_door.lua:20, movements_cobra_mini_bosses.lua:32, movements_duke_exit_tp.lua:13
  - their_masters_voice/movements_entrance.lua:8
  - the_secret_library_quest/liquid_death/movements_bossWay.lua:40
  - the_lost_brother/actions_asura_mirror.lua:8
  - the_hidden_city_of_beregar/moviments_gap.lua:15
  - others/actions_calassa_comb_door.lua:17
  - elemental_spheres/movements_aoe_teleport_out.lua:18
  - dangerous_depth/actions_crude_lava_pump_achievements.lua:64
  - deeplings_worldchange/movements_deepling_bosses.lua:28

  | **fixed in part.** The Kilmaresh part is fixed (AR #13 with Q2-006, 157c233, test q2006_kilmaresh; PATCHES L71). The other entries were "checked, not changed" (AR notes L197-202: missing restrictions or cosmetics, not blockers; the custodian door simply opens). uid 30091 is Q2-027 (open). uids 28574-28576 are Q1-020 (open). LP: none
- Q3-015 | Missing nil checks and typos in 6 quest scripts | 1, confirmed | Six edge cases (paths under scripts/quests/):
  1. Wrath of the Emperor: sacred coal used on a purified pool raises an error and the coal is lost. wrath_of_the_emperor/actions_mission02_firstcontact_repair_teleport.lua:41-51
  2. Hidden City of Beregar: Pythius killed by a summon or monster gives a nil player. the_hidden_city_of_beregar/creaturescripts_pythius_the_rotten_kill.lua:5-6
  3. The Rookie Guard: the tarantula trap uses a nil target. the_rookie_guard/mission12_into_fortress.lua:327-328
  4. Their Master's Voice: the Mad Mage spawner calls setReward before the nil check and uses an undefined `rand`. their_masters_voice/globalevents_their_master_voice_mad_mage.lua:14-18
  5. Pits of Inferno: uses `rand.bossName`. the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua:17
  6. The New Frontier: Tirecz uses the typo `COsNST_ME_TELEPORT`. the_new_frontier/creaturescripts_tirecz_kill.lua:10

  | marked fixed for parts 1-5; part 6 refuted (AR #10, 3d764c6, test q3015_edge_errors; PATCHES L67); LP: none

---

## Quests (alphabetical by real Tibia quest name)

### A Pirate's Tail
- Q1-019 | A Pirate's Tail (Tentugly's Head, "Release the Kraken" achievement) | 4, confirmed | `CreatureEvent("TentuglysHeadDeath")` is defined in two files. The first one loaded wins, which on Windows is the copy without the achievement, so "Release the Kraken" is never awarded. Files: scripts/quests/a_pirates_tail/creaturescripts_a_pirates_tail_bosses.lua:1, creaturescripts_tentugly_death.lua:1 | marked fixed (AR #103, 7552709, test q1019_tentugly_death; PATCHES L158: the bosses file emptied); LP: none
- See also: MON-015 (Ratmiral Blackwhiskers and Tentugly's Head loot ids).

### Adventures of Galthen
- No finding of its own. See also: MON-004 (Mitmah Vanguard reward participation), MON-015 (Megasylvan Yselda loot), MON-021 (Mitmah Vanguard registers a death event that does not exist).

### Bigfoot's Burden (incl. Warzones)
- Q1-011 | Bigfoot's Burden: Recruitment, A Test in Gnomology | 3 Exploit, confirmed | Saying anything near Doctor Gnomedix while Gnomerik's test runs sets QuestLine 6 (test passed). It also rewrites Gnomedix's greeting for everyone. Files: npc/doctor_gnomedix.lua:43; npc/gnomerik.lua:298 | marked fixed (AR #48, 18db80d, test q1011_gnomedix; PATCHES L104); LP: none
- Q1-026 | Bigfoot's Burden: mouthpiece chest (uid 9307) | 4, confirmed | The cooldown storage is compared with `~= os.time()`, which is always true, so every click gives another mouthpiece (20057). Files: scripts/quests/bigfoot_burden/actions_mouthpiece.lua:3 | marked fixed (AR #104, 36de584, test q1026_mouthpiece; PATCHES L159); LP: none
- Q1-025 | Bigfoot's Burden quest log: Warzone 1-3 access missions | 5, confirmed | The missions keep saying "Deliver ..." after delivery, because value 2 is never set (Gnomission sets 1). Files: lib/core/quests/catalog/005_bigfoot_s_burden.lua:228; npc/gnomission.lua:89 | marked fixed (AR #133, 5d79b78, test q1025_warzone_access_log; PATCHES L184); LP: none
- See also: NPC-017 (Gnomerik and Gnomission refusals silent); Q1-009 and Dangerous Depths (warzone crystals).

### Blue Valley / The Way of the Monk (monk start area)
- NPC-002 | Blue Valley monk NPCs (monk spells, monk gear, Ambassador Manop) | 2, confirmed | None of these NPCs is spawned: Enpa Rudra, Enpa-Deia Pema, Dahr-Enpa Rahng, Bodh the Kan, Dajcho the Monk, Chesa the Guardian, Saih the Guardian, Ambassador Manop. So monks cannot learn monk-only spells or buy starter gear. monk_npcs_step_in.lua looks up NPCs that are always nil. Files: world/otservbr-npc.xml; npc/enpa_rudra.lua:36-128; npc/enpa-deia_pema.lua:36-46; npc/ambassador_manop.lua:145; scripts/blue_valley/monk_npcs_step_in.lua:17-20; config.lua:476 | marked fixed (AR #16, e76e518, test npc002_blue_valley; PATCHES L74: all spawned at TibiaWiki positions, "Dhar-Enpa Rahng" name fixed). Note: the spell part was later made moot by D29 (`toggleLearnSpells = false`, PATCHES L397). LP: none
- See also: NPC-018 (monk NPC keywords with "-" or capitals).

### Chayenne's Realm
- Q1-029 | Chayenne's realm lever | 5, confirmed | A local `item` hides the lever, so the removed wall is transformed instead of the lever. The lever never flips, and the handler returns nil. Files: scripts/quests/chayenne_realm/actions_lever.lua:16,22 | marked fixed (AR #135, e12adbd, test q1029_chayenne_lever; PATCHES L186); LP: none

### Cults of Tibia
- Q1-030 | Cults of Tibia final boss (Zarcorix of Yalahar / The Corruptor of Souls) | 4, uncertain, confidence low | `removeMonster` is an undefined global, so Zarcorix is never removed when The Corruptor of Souls dies. The removal area also points at the lever room. Files: scripts/quests/cults_of_tibia/creaturescripts_bosses_mission_cults.lua:8,30 | **not fixed** (AR #124: needs a real-Tibia reference; also in AR "Open after the fix session"); PATCHES: none; LP: none
- Q1-024 | Cults of Tibia quest log | 5, confirmed | The soul counters read storages 18551/18550 instead of Humans.Decaying/Vaporized (45687/45686). The states also hold the placeholders "ASD" and "INTERNAL MESSAGE". Files: lib/core/quests/catalog/038_cults_of_tibia.lua:60,101,161 | **fixed in part:** the soul counters are fixed; the placeholder texts are still open (AR #132, 254d464, test q1024_cults_souls; PATCHES L183; AR "Open after"); LP: none
- MON-016 | Cults of Tibia: The False God loot | 4, confirmed | Underworld Rod and War Axe have chances 117270 and 127270 (over 100%), so every participant gets both. Files: monster/quests/cults_of_tibia/bosses/the_false_god.lua:87-88 | marked fixed (AR #76, 9625842, test mon016_false_god_loot; PATCHES L131); LP: none
- MON-018 | Bosses with zero experience or empty loot: The Source of Corruption and The Sandking (Cults of Tibia), Brain Head (Feaster of Souls), Sir Nictros (Grave Danger), Fleshslicer | 4, confirmed | The Source of Corruption has exp 0 and no loot (TibiaWiki: 50,000 exp and a loot table). The Sandking has exp 0. Brain Head has exp 0 and 75k HP (TibiaWiki: 230k). Sir Nictros has rewardBoss=false and no loot. The verifier dropped Fleshslicer because it is never spawned. Files: monster/quests/cults_of_tibia/bosses/the_source_of_corruption.lua:5,74; monster/bosses/brain_head.lua:5,10; monster/quests/cults_of_tibia/bosses/the_sandking.lua:5; monster/bosses/fleshslicer.lua:70; monster/quests/grave_danger/bosses/sir_nictros.lua:47,87 | marked fixed (AR #78, c2f215f, test mon018_boss_values; PATCHES L133); LP: none
- See also: MON-008 (cult monsters heal the player).

### Dangerous Depths
- Q1-003 | Dangerous Depths, Scouts: "Explosive Growth" barrel lever | 2, confirmed | BarrelTimer is reset only by an addEvent on the captured player. A logout, death or restart during the 2-minute fuse locks the lever for that character forever, and the repeatable mission with it. Files: scripts/quests/dangerous_depth/actions_lever_barrel.lua:134,138,144 | marked fixed (AR #18, ac016b9, test q1003_barrel_lever; PATCHES L76); LP: none
- Q1-009 | Dangerous Depths: warzone crystals (heavy crystal fragments for the Warzone IV-VI bosses) | 3 Exploit, confirmed | The 5-minute harvest cooldown is never checked (the storage key is compared with os.time()), so a crystal gives unlimited fragments. Small crystal id 27507 is also missing from the chance table. Files: scripts/quests/dangerous_depth/actions_warzone_crystals.lua:57-58; actions_using_crystals.lua:423 | marked fixed (AR #46, 129a3f7, test q1009_warzone_crystals; PATCHES L102); LP: none
- Q1-012 | Dangerous Depths kill tasks (Subterranean Life / Lost Exiles) | 3 Exploit, confirmed | A worm kill copies the killer's Organisms count to every party member. The first kill is lost (-1 becomes 0), and a nil killer raises an error. Side issue: data/libs/functions/party.lua:126 misspells requiredSharedExperience. Files: scripts/quests/dangerous_depth/creaturescripts_lost_exile_task.lua:35,50,55 | marked fixed (AR #49, 9686f51, test q1012_depths_counters; PATCHES L105, plus L106 for the party.lua typo, test lib_party_participants); LP: none
- Q1-027 | Dangerous Depths: dwarf escort (Captured Dwarf) | 4, confirmed | The despawn addEvent passes the undefined `creatureid`, so abandoned prisoners pile up until the restart. Files: scripts/quests/dangerous_depth/actions_wooden_trash.lua:22 | marked fixed (AR #105, 223d7dc, test q1027_captured_dwarf; PATCHES L160); LP: none
- See also: MAP-016 (aid 57303, crude lava pump achievements, unchanged); MON-008 (Lava Lurker Attendant); Q1-025 (warzone access).

### Dark Trails
- Q1-002 | Dark Trails boss rooms (The Ravager, mission 11; Death Priest Shargon, mission 18) | 2, confirmed | The occupancy check counts leftover monsters. There is no time limit, kick or cleanup, so after a wipe the lever says "Someone is fighting" until the restart. The enclosed rooms have no exit except a 5-minute teleport after the kill. Files: scripts/quests/dark_trails/actions_lever_the_ravager.lua:28, actions_lever_death_priest_shargon.lua:36, creaturescripts_kill_the_ravager.lua:22, creaturescripts_kill_death_priest_shargon.lua:36; data/libs/functions/functions.lua:276 | marked fixed (AR #17, fd3cb6c, test q1002_dark_trails_rooms (4 bots); PATCHES L75); LP: none
- Q1-017 | Dark Trails: The Ravager's floor-rune heal | 4, confirmed | `TheRavagerHeal` is defined but never registered. The verifier warned that registering it as written would heal about 8k HP per second. Files: scripts/quests/dark_trails/creaturescripts_think_the_ravager_heal.lua:1; monster/quests/dark_trails/the_ravager.lua | marked fixed (AR #101, 1129e0f, test q1017_ravager_heal; PATCHES L156: registered, with a heal limit); LP: none

### Dawnport (Sanctuary of the Lizard God / legion helmet)
- Q1-005 | Dawnport: Sanctuary of the Lizard God (legion helmet chest uid 6006) | 2, confirmed | The altar writes a KV flag, but the teleport (uid 35010) checks LizardGodTeleport (44768), which nothing sets, so the sanctuary is unreachable. The altar also removes two eggs. Files: scripts/quests/dawnport/actions_legion_helmet.lua:18, movements_legion_helmet.lua:9; startup/tables/teleport.lua:198 | marked fixed (AR #20, 2edf869, test q1005_lizard_god; PATCHES L78); LP: none
- See also: MAP-006 (the Dawnport key chest entry 5002 was handed out by the Bounac chests).

### Deeplings world change (Deepling crystal chain)
- Q1-020 | Deeplings world change crystal chain | 5, confirmed | Storage.DeeplingsWorldChange.Crystal is never started (1), the statue sets 6 again instead of 7, and nothing sets 8 to 9. The boss teleports (uids 28574-28576) are not on the map. Files: scripts/quests/deeplings_worldchange/actions_crystal.lua:4, actions_statue.lua:7, actions_questfirst.lua:4, actions_coral.lua:4, movements_deepling_bosses.lua:2 | **not fixed** (AR #130: needs new quest content; AR "Open after"); PATCHES: none; LP: none
- See also: MAP-016 (uids 28574-28576).

### Demon Oak
- Q1-006 | Demon Oak (holy icon from the 6666-demon task) | 3 Exploit, confirmed | Oldrak sets Progress 1 just before checking it, so any level-120 player gets Progress 2 and the entrance lets them in without the holy icon. Files: npc/oldrak.lua:119; scripts/quests/demon_oak/movements_entrance.lua:23 | marked fixed (AR #43, da9f398, test q1006_demon_oak_oldrak; PATCHES L99); LP: none

### Dreamer's Challenge (Nightmare Knights / Brotherhood of Bones)
- Q1-013 | Dreamer's Challenge: Nightmare Knights' sacrifice levers (uids 3041-3043) | 4, confirmed | The levers check BrotherhoodOutfits instead of NightmareOutfits, and lever 2 reuses LeverNightmare1's storage. Files: scripts/quests/dreamers_challenge_quest/actions_lever_nightmare.lua:21,38,40,56 | marked fixed (AR #97, a76040c, test q1013_nightmare_levers; PATCHES L152); LP: none

### Elemental Spheres
- Q1-010 | Elemental Spheres: Lord of the Elements lever / machines | 3 Exploit, confirmed | The lever sets Machine1-4 to 1 itself, so the machine-charging step is skipped. The soils write unrelated keys 10005-10008. Files: scripts/quests/elemental_spheres/actions_lord_of_elements_lever.lua:135; actions_soils2.lua:8,35 | marked fixed (AR #47, 9c608b8, test q1010_elemental_machines; PATCHES L103); LP: none
- See also: MAP-016 (aid 9029, aoe teleport out, unchanged).

### Feaster of Souls
- No finding of its own. See also: MON-008 (the four bosses heal the player), MON-015 (The Dread Maiden loot), MON-018 (Brain Head exp and HP).

### Ferumbras' Ascension
- Q1-001 | Ferumbras' Ascension: element-lever puzzle (Mazoran access) | 1, confirmed | The global `revertStorages()` indexes an undefined `player`, raising a Lua error on every wrong lever and every hourly reset. Progress never resets, so the puzzle can be brute-forced. Files: scripts/quests/ferumbras_ascension/movements_blue_gem.lua:35,78, movements_green_gem.lua:36, movements_red_gem.lua:36, actions_lever_first.lua:17, actions_lever_second.lua:17, actions_lever_third.lua:17, actions_lever_four.lua:16 | marked fixed (AR #2, 992ef3f, test q1001_ferumbras_elements; PATCHES L59); LP: none
- Q1-007 | Ferumbras' Ascension: tower stairs to floor 9 (all seven Godbreaker parts) | 3 Exploit, confirmed | The loop overwrites `complete`, so Plagirath's part alone is enough. The verifier added that floor 9 also leads to the final area, and that the stair id hijacks another 22157 stair at 33499,31055,12. Files: scripts/quests/ferumbras_ascension/movements_stair.lua:19; movements_entrance.lua:26 | marked fixed (AR #44, 55e3f70, test q1007_fa_stair; PATCHES L100); LP: none
- Q1-014 | Ferumbras' Ascension: boss lever cooldowns | 4, confirmed | The archdemon levers use the 20 h default while players are told 44 h. The Ascending Ferumbras lever uses 20 days (real: 13 d 20 h). Files: scripts/quests/ferumbras_ascension/actions_ferumbras_lever.lua:6, actions_tarbaz/razzagorn/ragiaz/zamulosh/mazoran/shulgrax/plagirath.lua:1, creaturescripts_bosses_kill.lua:11 | marked fixed (AR #98, 20b61be, test q1014_ferumbras_cooldowns; PATCHES L153); LP: none
- Q1-015 | Rift Runner mount (mysterious scroll, Ferumbras' Ascension) | 4, confirmed | The scroll (22865) is in no loot, and its check reads Hero of Rathleton's reward storage 24850. Files: scripts/quests/ferumbras_ascension/actions_mysterious_scroll.lua:3; scripts/quests/hero_of_rathleton/actions_reward.lua:12; monster/quests/ferumbras_ascension/bosses/ferumbras_mortal_shell.lua:81 | marked fixed (AR #99, 5bf0282, test q1015_rift_runner; PATCHES L154: checks FerumbrasAscension.Reward, scroll added to Mortal Shell loot); LP: none
- Q1-018 | Ferumbras' Ascension: Ragiaz's Death Dragon revive | 4, confirmed | The guard tests the undefined global `targetMonster`, so the revive never runs. Files: scripts/quests/ferumbras_ascension/creaturescripts_death_dragon.lua:3 | marked fixed (AR #102, bdabfd2, test q1018_death_dragon_revive; PATCHES L157); LP: none
- Q1-028 | Ferumbras' Ascension: blood well and grave flowers | 5, confirmed | `not target.actionid == 53805` is always false, so the sacrifice items work anywhere. The grave-flower revert looks for a reserved sprite id, so the patches never regrow. Files: scripts/quests/ferumbras_ascension/actions_sacrifice.lua:10, actions_grave_flower.lua:13 | marked fixed (AR #134, 8412364, test q1028_blood_well; PATCHES L185); LP: none
- MON-013 | Ferumbras' Ascension: Ferumbras Mortal Shell bosstiary | 4, confirmed | The Nemesis bosstiary entry sits on Ascending Ferumbras (1204) instead of Ferumbras Mortal Shell (1206), so the final stage never counts. Files: monster/quests/ferumbras_ascension/bosses/ascending_ferumbras.lua:28, ferumbras_mortal_shell.lua:1 | marked fixed (AR #73, 37a7757, test mon013_ferumbras_bosstiary; PATCHES L128); LP: none
- See also: MON-009 (borderline: Plagirath bog effect constant, visual only).

### Forgotten Knowledge
- Q1-004 | Forgotten Knowledge: Thorn Knight access (fertile soils / birches, The Desecrated Glade) | 2, confirmed | revertItem uses item ids that do not exist, so the 33 soils never revert. That allows about 6 characters per server uptime. Files: scripts/quests/forgotten_knowledge/actions_plant.lua:423,431; movements_teleport_tree.lua:9 | marked fixed (AR #19, fe254fc, test q1004_birch_soil; PATCHES L77); LP: none
- Q1-008 | Forgotten Knowledge: Frozen Horror lever | 3 Exploit, confirmed | The lever writes HorrorKilled (which is also the kill flag) for everyone teleported in, so entering is enough for A Dragon Mother's machine access and the Last Lore Keeper access. Files: scripts/quests/forgotten_knowledge/actions_frozen_horror.lua:46; npc/a_dragon_mother.lua:66; scripts/quests/forgotten_knowledge/movements_entrance_teleport.lua:93 | marked fixed (AR #45, 8462089, test q1008_frozen_horror; PATCHES L101); LP: none
- Q1-016 | Forgotten Knowledge: The Time Guardian (Freezing/Blazing forms) | 4, confirmed | TimeGuardianHealth is never registered, and it returns true anyway. Killing a form ends the fight with the form's smaller loot and no bosstiary kill, and the real boss is removed. Files: scripts/quests/forgotten_knowledge/creaturescripts_time_guardian_health.lua:1; monster/quests/forgotten_knowledge/bosses/the_blazing_time_guardian.lua:16, the_freezing_time_guardian.lua:16; scripts/spells/monster/time_guardiann.lua:37 | **fixed in part:** the loot part is fixed (the forms drop the boss loot); bosstiary credit for a form kill is still open (AR #100, 71eccf7, test q1016_time_guardian_loot; PATCHES L155, and L398, where the loot audit keeps the table; AR "Open after"); LP: none
- Q1-023 | Forgotten Knowledge quest log: boss missions | 5, confirmed | The kill storages hold timestamps above the 2018 endValue, so the missions vanish from the log. Mission 7 reads "Description Fault.". Files: lib/core/quests/catalog/036_forgotten_knowledge.lua:11; scripts/quests/forgotten_knowledge/creaturescripts_bosses_kill.lua:29; data/libs/functions/quests.lua:1035 | marked fixed (AR #131, 35dae8b, test q1023_forgotten_knowledge_log; PATCHES L182); LP: none
- Q1-022 | Forgotten Knowledge: ice teleport (aid 26667, AccessMachine) | n/a | The aid exists nowhere and the flame at 32272,31052,14 has no destination, but it is in a sealed pocket, so there is no player impact | **refuted** (AR "Refuted" section, L1914); PATCHES/LP: none

### Grave Danger
- Q2-014 | Grave Danger: lich-knight graves (Graves.Progress >= 12, King Zelos, Hand of the Inquisition outfit) | 2, confirmed | Bosses killed before Jack Springer's start ("late") never count again, so 12 cannot be reached. Files: scripts/quests/grave_danger_quest/creaturescripts_boss_kill.lua:63-77, movements_enter_tps.lua:54-61; npc/jack_springer.lua:107-134,145; startup/tables/teleport.lua:45-80 | marked fixed (AR #31, b915325, test q2014_grave_danger_bosses; PATCHES L87); LP: none
- Q2-024 | Grave Danger: King Zelos finale | 4, confirmed | The lever never spawns the lich knights. zelos_init is registered on Zelos himself, so his ritual-time scaling never starts. The lever zone also excludes the knight rooms. Files: scripts/quests/grave_danger_quest/actions_king_zelos.lua:1-28, creaturescripts_king_zelos.lua:7-28,55-84; monster/quests/grave_danger/bosses/king_zelos.lua:23-24; npc/jack_springer.lua:191 | marked fixed (AR #109, 1d8cef9, test q2024_king_zelos; PATCHES L164); LP: none
- Q2-015 | Grave Danger: soul-cleanse move event (Lord Azaram) | n/a | It uses foreign locals, but it can never run (Azaram's Soul and item 31160 are never created) | **refuted** (AR "Refuted", L1915); PATCHES/LP: none
- See also: MON-004 (Grave Danger knights' reward participation), MON-018 (Sir Nictros), MAP-016 (aids 36568, 36569, 14561 unchanged).

### Grimvale / The Curse Spreads (Feroxa, Werelords, Maeryn)
- MON-001 | Grimvale full moon (13th of the month): Feroxa | 2, confirmed (lowered from 1) | removeFeroxa creates a new 100k-HP Feroxa every 5 minutes until the restart (about 250 a day), flooding the arena. Files: lib/quests/grimvale.lua:18,23,25,46,47 | marked fixed (AR #14 with Q2-021, a539312, test mon001_feroxa_once; PATCHES L72); LP: none
- Q2-021 | Grimvale Feroxa (same bug as MON-001, raised by the quest auditor) | 3 Exploit, confirmed | The repeated Feroxa spawns can be farmed, including the looted final form. Files: lib/quests/grimvale.lua:18-27,46-47 | marked fixed (AR #52, "fixed with #14", a539312; PATCHES L72); LP: none
- MON-002 | The Curse Spreads: Feroxa's last form and bosstiary | 2, confirmed | feroxa3 and feroxa4 register "feroxaDeath", but the event is "FeroxaDeath", so Feroxa5 (the only form with loot) never spawns and bosstiary race 1149 is never credited. Files: monster/quests/the_curse_spreads/feroxa3.lua:57, feroxa4.lua:57, feroxa.lua:28, feroxa5.lua:4; scripts/quests/grimvale/creaturescripts_feroxa_transform.lua:10,28 | marked fixed (AR #15, 6558948, test mon002_feroxa_last_form; PATCHES L73); LP: none
- MON-017 | The Curse Spreads: Werelord bosses' loot (Black Vixen, Bloodback, Darkfang, Shadowpelt, Sharpclaw) | 4, confirmed | 71 loot entries have chance 13600000, so almost the whole table drops every kill. Files: monster/quests/the_curse_spreads/black_vixen.lua:80, bloodback.lua:79, darkfang.lua:79, shadowpelt.lua:78, sharpclaw.lua:79 | marked fixed (AR #77, f058385, test mon017_werelord_loot; PATCHES L132); LP: none
- NPC-016 | Unspawned NPC scripts, incl. Maeryn (Grimvale wolven-helmet enchant dialogue) | 4, confirmed | 65 NPC scripts have no spawn. Maeryn's quest service is unreachable. Others include Nicholas, Coltrayne, Gnomfurry, Gnomincia, Guide Kunibert, Sissek, Cillia, Harkath Bloodblade and more. Files: world/otservbr-npc.xml; npc/maeryn.lua:136-139; npc/nicholas.lua; npc/guide_kunibert.lua; npc/sissek.lua; npc/cillia.lua | **fixed in part:** Maeryn is spawned and the rest were left as they are (AR #93, 772fb94, test npc016_maeryn; PATCHES L148). LP L354 (N2) later spawned 29 more of them (Coltrayne, Nicholas, Guide Kunibert, Gnomincia, Gnomfurry, Sissek, Harkath Bloodblade, ...), without naming NPC-016
- Q2-028 | Grimvale: global `removeItems` defined twice (Grimvale lib vs Rottin Wood trap) | n/a | The collision is real but has no impact (Game.loadMap recreates the tiles) | **refuted** (AR "Refuted", L1916); PATCHES/LP: none
- See also: MON-003 (Feroxa5 reward callback), MON-008 (Werelords heal the player).

### Heart of Destruction
- Q2-003 | Heart of Destruction: Cracklers room (Rupture access, storage 14322) | 1, confirmed | A local CreatureEvent hides the global polarity flag, so Cracklers never depolarize. The vortex script also errors on empty tiles. Rupture and everything after it is blocked. Files: scripts/quests/heart_of_destruction/creaturescripts_crackler_transform.lua:1,7, movements_vortex_crackler.lua:41-42,52-53,63-64,74-76, creaturescripts_depolarized_death.lua:15-16,28-33, movements_teleport_heart.lua:23-27,34-47 | marked fixed (AR #4, 6fb0c84, test q2003_cracklers (3 bots); PATCHES L61); LP: none
- Q2-004 | Heart of Destruction: World Devourer final lever | 2, confirmed | Storages 14334-14336 are never reset on timeout or logout. The polarity loop keeps pulling those players back in, and any stale storage blocks the lever for everyone. clearDevourer is also defined globally twice. Files: scripts/quests/heart_of_destruction/actions_final_lever.lua:49-55,148-178,223-308,451-454, creaturescripts_devourer_player_death.lua:1-8, creaturescripts_heart_boss_death.lua:1-24 | marked fixed (AR #22, e1cfd03, test q2004_devourer_lever (3 bots); PATCHES L79); LP: none
- Q2-005 | Heart of Destruction: Eradicator boss-lever exit | 2, confirmed | The exit is on floor 11 inside solid rock instead of floor 14. Players removed at the timeout, or 60 s after a kill, are stuck until they log out. Files: scripts/quests/heart_of_destruction/actions_eradicator.lua:40, movements_teleport_heart.lua:13; data/libs/functions/boss_lever.lua:261-264,303 | marked fixed (AR #23, 6a94b7c, test q2005_hod_exits checks all five exits; PATCHES L80); LP: none
- MON-012 | Heart of Destruction: Eradicator's second form bosstiary race | 4, confirmed | eradicator2.lua uses Rupture's race 1225 instead of 1226. Files: monster/quests/heart_of_destruction/eradicator2.lua:30, eradicator.lua:17, rupture.lua:17 | marked fixed (AR #72, e66144b, test mon012_eradicator_race; PATCHES L127); LP: none
- See also: MON-003 (Eradicator2 reward callback, the only case affected in game today).

### Hero of Rathleton
- Q2-001 | Hero of Rathleton: Glooth Horror stage | 1, confirmed | The split script uses the undefined `targetMonster`, so the Empowered Glooth Horror never spawns and the rest of the quest is blocked. Files: scripts/quests/hero_of_rathleton/creaturescripts_glooth_horror.lua:14, creaturescripts_bosses_kill.lua:7-10; monster/quests/hero_of_rathleton/feeble_glooth_horror.lua:56 | marked fixed (AR #3, eb5d192, test q2001_glooth_horror; PATCHES L60); LP: none
- Q2-019 | Hero of Rathleton: lava room | 1, confirmed | Leftover checkCounter events index changes[0] (Lua errors) and fire into the next team's run. The run is effectively solo-only, because each entrant in the first 30 s schedules another chain. The same pattern is in deep_terror, glooth_horror and professor_maxxen. Files: scripts/quests/hero_of_rathleton/movements_lava.lua:11-61,92-101 | marked fixed (AR #5, b746f78, with the follow-up for the other three wings in 50f6296; tests q2019_lava_room, hor_wings; PATCHES L62 and L69); LP: none
- MAP-001 | Hero of Rathleton: Professor Maxxen's machines and reward chest | 2, confirmed | The machines are registered on aid 9299 (the map uses 24867), and the chest on uid 24850 (the map chest has uid 9299). Maxxen is unreachable, and the reward, the "The Professors Nut" achievement and the Fast Way storage are never given. Files: scripts/quests/hero_of_rathleton/actions_machines_professor_maxxen.lua:31, actions_reward.lua:20, movements_professor_maxxen.lua:70; logs/mapaudit-baseline-20260927/map-ids.tsv | marked fixed (AR #11, with Q2-002, 75207da, test map001_maxxen; PATCHES L68, plus L69 for the machines losing their aid on transform, all four wings); LP: none
- Q2-002 | Hero of Rathleton: Maxxen aid/uid mismatch (same root cause as MAP-001, raised by the quest auditor; also blocks the Rift Runner scroll check) | 2, confirmed | Files: scripts/quests/hero_of_rathleton/actions_machines_professor_maxxen.lua:31, actions_reward.lua:20, movements_professor_maxxen.lua:70-77; scripts/quests/ferumbras_ascension/actions_mysterious_scroll.lua:3 | marked fixed (AR #21, with MAP-001, 75207da; PATCHES L68); LP: none
- MON-011 | Hero of Rathleton: Professor Maxxen's summons (also Grand Mother Foulscale) | 4, confirmed | The summon name "glooth smasher" does not exist (should be Glooth Masher), and neither does Foulscale's "dragon hatchlings" (should be Dragon Hatchling). Files: monster/quests/hero_of_rathleton/professor_maxxen.lua:74; monster/raids/grand_mother_foulscale.lua:68 | marked fixed (AR #71, a505f23, test mon011_summon_names checks all 237 summons; PATCHES L126); LP: none
- Note found while fixing, not an audit id: the strange machines are teleport-type items, so `transformItem` drops their aid. Each machine worked once per day, and wave counters reset. This was fixed in 50f6296 (AR notes L189-193; PATCHES L69). AR warns the same transform pitfall may exist in other aid/uid items.

### In Service of Yalahar
- Q2-008 | In Service of Yalahar: quara leaders (Inky, Sharptooth, Splasher; mission 7) | 2, confirmed | Any kill sets Questline 41, whatever the player's progress. New players skip missions 1-6, and advanced players are thrown back and get stuck at 45 (the matrix step cannot be redone). Files: scripts/quests/in_service_of_yalahar/quara_leader_kill.lua:15-22, actions_matrix.lua:4-10, actions_mechanism.lua:2-13,24; npc/yalahari.lua:193-201; world/otservbr-monster.xml:164364,164459,164462 | marked fixed (AR #26, 22f4b70, the verifier's 40/41 guard, test q2008_quara_leaders; PATCHES L82); LP: none
- Q2-027 | In Service of Yalahar: fourth reward chest (uid 30091, yalahari footwraps, the monk option) | 4, confirmed | Only chests 3088-3090 exist on the map. Files: scripts/quests/in_service_of_yalahar/actions_reward.lua:30-44; logs/mapaudit-baseline-20260927/map-ids.tsv | **not fixed** (AR #112: the chest's real map position is unknown; AR "Open after"); PATCHES: none; LP: none
- See also: MAP-016 (uid 30091).

### Kilmaresh Quest
- Q2-006 | Kilmaresh Quest from mission 8 on (Midnight Rituals, owl, bleeding tree, basin, Fafnar, lyre, tortoise, remains, cage key) | 2, confirmed | The ritual scissors are registered on a nil uid, and the objects of missions 8-14 (uids 57518-57544, aids 57531-57542) are on no map item and in no startup table. The bark peeler and scissors have no other source. The NPCs use getItemById(id, n), where n means "search containers", so amounts are not checked. Files: scripts/quests/kilmaresh_quest/actions_scissors.lua:15, actions_peeler.lua:15, actions_coruja.lua:13, actions_sangra.lua:13, actions_basin.lua:14, actions_tortoise.lua:15, actions_lyre.lua:15, actions_cagekey.lua:15, actions_tumulo.lua:14, actions_tumuloerro.lua:14, movements_firetp.lua:103, movements_steptile.lua:21-22,29, movements_tpvoc.lua:34,44-46; npc/kallimae.lua:88-95,102-118; npc/tefrit.lua:105; npc/yonan.lua:186 | **fixed in part:** Midnight Rituals and Alyxo's missions can now be completed; Saideh's part (The Revenge of the Ogres) is not implemented (AR #24 with #13, 157c233, test q2006_kilmaresh; PATCHES L71; AR notes L194-196; AR "Open after"). Not checked: Aspiring Oracle, Wanted, A Shark in Need. LP: none
- Q2-007 | Kilmaresh: Alyxo's Fafnar cultist task | 2, confirmed | The kill counter never stops, but Alyxo accepts only exactly 300 for the report and exactly 301 for the next step. It was latent until Q2-006 was fixed. Files: scripts/quests/kilmaresh_quest/creaturescripts_fafnar.lua:15-22; npc/alyxo.lua:121,130-138,192-202 | marked fixed (AR #25, c16fb99, test q2007_fafnar_counter; Alyxo's last mission also needs all three jobs; PATCHES L81); LP: none
- See also: MAP-016 (Kilmaresh part), MON-005 (Urmahlullu the Weakened stacks), MON-008 (Mozradek), MON-009 (borderline: Priestess of the Wild Sun / Sister Hetai fire ring type).

### Koshei the Deathless
- Q2-009 | Koshei the Deathless: reward door | 2, confirmed | Using the amulet checks Storage.SweetyCyclops.AmuletStatus == 2, which nothing sets (the NPC now uses KV), so RewardDoor is never set. Files: scripts/quests/koshei_the_deathless_quest/action_boss.lua:8-13; npc/a_sweaty_cyclops.lua:257-299,318-331; lib/core/storages.lua:149-152; startup/tables/door_quest.lua:61-62 | marked fixed (AR #27, b97f293, test q2009_koshei_amulet; PATCHES L83); LP: none
- Q2-026 | Koshei amulet: the sweaty cyclops takes 5000 gold before checking the four pieces | 4, confirmed | Files: npc/a_sweaty_cyclops.lua:324-338 | marked fixed (AR #111, 5a3bbf5, test q2026_koshei_amulet; PATCHES L166); LP: none

### Marapur (Timira)
- Q2-030 | Marapur: corrupted-water stage check | n/a | The check is always false, but the early-use case cannot be reached | **refuted** (AR "Refuted", L1917); PATCHES/LP: none
- See also: MON-004 (Timira's reward participation).

### MotA extension (scripts/quests/extension_mota)
- Q1-021 | MotA extension fire portals have no aid on the map | n/a | The portals carry map destinations and work; aids 64015/64016 are harmless dead script | **refuted** (AR "Refuted", L1913); PATCHES/LP: none

### Pirate Outfits (sabre addon)
- No finding of its own. See also: NPC-017 (Duncan's "firebird" codeword was silent; duncan.lua uses PirateOutfits.PirateSabreAddon).

### Rookgaard tutorial / The Rookie Guard / Isle of Destiny
- NPC-011 | Rookgaard NPCs ignore "hint", "shield" and "fishing" (rookgaardHints) | 4, confirmed | FocusModule.messageMatcherDefault does not exist, so the "hi" greeting matches any word containing "hi". Affected: Seymour, Dixi (female players), Dallheim and Zerbrus. Files: data/npclib/npc_system/custom_modules.lua:67-76,103,110,117,124; npc/seymour.lua:66,128,169; dixi.lua:66-70,82,117-120; dallheim.lua:66-80,122; zerbrus.lua:66-80,114 | marked fixed (AR #88, 16d6bd6, test npc011_greet_matcher; PATCHES L143); LP: none
- See also:
  - NPC-009 (Vascalir's mission 11/12 texts)
  - NPC-017 (Seymour, Vascalir, Inigo hints)
  - Q3-015 part 3 (Rookie Guard tarantula trap)
  - MAP-007 (Rookgaard Minotaur Hell chest)
- Not in the audit: LP L44 and L359 record a later Inigo Rookgaard bug, fixed in the game content chat on 2026-10-04 (test npc025_inigo_rookgaard). It has no audit id.

### Roshamuul Quest
- MON-010 | Roshamuul Quest: Sandomo's inquisition gold from frazzlemaw and silencer kills | 4, confirmed | The kill script keys on undefined globals (ROSHAMUUL_KILLED_*), so kills never count. Files: scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua:1-3,9; npc/sandomo.lua:58; lib/core/storages.lua:1979 | marked fixed (AR #70, 2e3aca4, test mon010_roshamuul_kills; PATCHES L125); LP: none
- Q2-025 | Roshamuul Quest: same kill-count bug (raised by the quest auditor), plus Sandomo's record | 4, confirmed | Side note: sandomo.lua:131 overwrites Roshamuul_Gold_Record instead of adding to it. Files: scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua:1-4,8-11; lib/core/storages.lua:1979-1980; npc/sandomo.lua:57-59,107-109 | marked fixed (AR #110: same bug as MON-010, plus the Sandomo record fix 2d499a6, test q2025_sandomo_record; PATCHES L165); LP: none
- MAP-003 | Roshamuul Mines / Cistern: 36 "ruined stairs" teleports (20142/20143) | 4, confirmed (lowered from 2) | The stairs have destination 0,0,0 and no script, so the mine pockets (Feversleep and Terrorsleep spawns) cannot be entered. No scripted quest step is inside. Files: data/items/items.xml:40526; scripts/world_changes/nightmare_isles.lua:75; logs/mapaudit-baseline-20260927/issues-teleport.txt | **not fixed** (AR #56: destinations unknown, no consistent rule, none upstream; AR "Open after"); PATCHES: none; LP: none

### Soul War
- Q2-020 | Soul War: Ebb and Flow map switch | 1, confirmed (confidence medium) | Every map switch (every 2 minutes) registers a new EventCallback that is never removed, so zone reloads pile up over uptime (about 720 a day). Files: scripts/quests/soul_war/globalevent-ebb_and_flow_change_maps.lua:41-48,82-93,157-167,182-197; lib/quests/soul_war.lua:485,510-519; src/lua/functions/events/event_callback_functions.cpp:29-33; src/lua/callbacks/event_callback_manager.cpp:16-25 | marked fixed (AR #6, d419362, test q2020_ebb_and_flow; PATCHES L63); LP: none
- See also: MON-004 (Dreadful Disruptor); borderline MON-014 (Monk's Apparition bestiary race) and MON-019 (apparition experience).

### Soulpit (Soul Pit)
- Q2-029 | Soulpit: soul core used on the active obelisk | 1, confirmed (impact small) | It references the undefined `creature`, so a Lua error replaces the "Someone is fighting" message. Files: scripts/quests/soulpit/soulpit_fight.lua:24,29-31 | marked fixed (AR #7, 33cecb3, test q2029_soulpit_busy; PATCHES L64); LP: none

### Spike Tasks (The Spike)
- Q2-017 | Spike Tasks: lodestone and Gnombold report | 3 Exploit, confirmed | The lodestone works without the task, and the report ignores the daily cooldown, giving unlimited fame points and experience. Gnomux's shop restrictions are nil. Files: scripts/quests/spike_tasks/actions_lode_stone.lua:9-12,25-27; npc/gnombold.lua:91-100,147-150; npc/gnomux.lua:28-36; src/server/network/protocol/protocolgame.cpp:9254 | marked fixed (AR #50, 6066b7b, test q2017_lodestone; PATCHES L107); LP: none
- Q2-016 | Spike Tasks: ghost detector (Track Ghosts) | 4, confirmed (lowered from 2) | Random targets include solid rock (about 25-29% per target), so the task is stuck until the restart. Files: scripts/quests/spike_tasks/actions_ghost_detector.lua:74-98; data/libs/functions/position.lua:148-162 | marked fixed (AR #107, 751de71, test q2016_ghost_detector; PATCHES L162); LP: none
- Q3-020 | Spike teleports: division level ranges | 4, confirmed | The `level` fields are never read, so any level can enter any division. Files: scripts/quests/the_spike_tasks/movements_spike_teleport.lua:1-20,24-50 | marked fixed (AR #119, 5baa64c, test q3020_spike_levels; PATCHES L173: Upper 25-49 on floors 8-10, Middle 50-79 on 11-12, Lower 80+ on 13-15); LP: none
- Q3-024 | Spike Task quest log | 5, confirmed | The log reads storages that are never written (QuestLine, Gnomilly, Gnombold/Gnomargery points), so it never appears. Files: lib/core/quests/catalog/003_spike_task.lua:3-33 | marked fixed (AR #137, df74aae, test q3024_spike_quest_log; PATCHES L187: shows fame points, Gnommander outfit and addons); LP: none
- NPC-014 | Spike Tasks: Gnomux's task-tool shop | 4, confirmed | The undefined SPIKE_*_MAIN storage globals drop the per-task restrictions. Files: npc/gnomux.lua:29-35; data/scripts/lib/register_npc_type.lua:204-209 | marked fixed (AR #91, 83ba00f, test npc014_gnomux_shop; PATCHES L146: real keys, value 0); LP: none

### Spirit Hunters
- Q2-031 | Spirit Hunters: magical device (spirit meter) mission check | 4, confirmed | It passes a boolean as the storage key, so the check is always true, and helper variables leak as globals. Files: scripts/quests/spirit_hunters/actions_magical_device.lua:6-15 | marked fixed (AR #113, 5a34ca2, test q2031_spirit_meter; PATCHES L167); LP: none

### Svargrond Arena
- Q2-018 | Svargrond Arena: player death | 3 Exploit, confirmed | SvargrondArenaPlayerDeath is never registered. A player who dies keeps pit progress (a free retry), and the 10-minute kick later teleports them from anywhere. Files: scripts/quests/svargrond_arena/creaturescripts_player_death.lua:1-9, movements_arena_enter.lua:9-14; scripts/creaturescripts/others/login_events.lua:3-13; lib/quests/svargrond_arena.lua:259-274; npc/halvar.lua:78-103 | marked fixed (AR #51, 6d0cbec, test q2018_arena_death; PATCHES L108); LP: none
- See also: MON-008 (Cursed Gladiator heals the player).

### The Ancient Tombs
- Q2-012 | The Ancient Tombs: Thalas' tomb levers | 2, confirmed | The per-player counter starts at -1, so 8 levers only reach 7 and Thalas' teleport (uid 50135) never opens. Files: scripts/quests/the_ancient_tombs/actions_active_teleport_switches.lua:36,52, movements_enter_thalas_teleport_switches_done.lua; startup/tables/lever.lua:73-85 | marked fixed (AR #29, e709ff0, test q2012_thalas_levers; PATCHES L85); LP: none
- Q2-013 | The Ancient Tombs: Mahrdis' room | 2, confirmed | The room can be entered only once: entry sets the "defeated" value, and the gate requires exactly 1. Files: scripts/quests/the_ancient_tombs/movements_enter_mahrdis_room.lua:10-18, movements_all_teleports_tombs_coal_basin.lua:13-20; lib/core/quests/catalog/016_the_ancient_tombs.lua | marked fixed (AR #30, 86b4daf, test q2013_mahrdis_room; PATCHES L86); LP: none

### The Annihilator
- No finding of its own. See also: MON-008 (Angry Demon heals the player).

### The Dream Courts (incl. The Seven Keys, Dream Scar)
- Q2-010 | The Dream Courts, The Seven Keys: key counter | 2, confirmed | The counter starts at -1 for four of the six keys, so the old lock (exactly 6) can become impossible. Files: scripts/quests/the_dream_courts_quest/actions_oldLock.lua:14-18, actions_doorInvisible.lua:13, actions_colourfulMushroom.lua:7, actions_magicalPaint.lua:26, actions_sequenceSkulls.lua:49, actions_rosebushUse.lua:18-21, actions_questDoors.lua:113-114 | marked fixed (AR #28, 43202d5, test q2010_seven_keys; PATCHES L84); LP: none
- Q2-011 | The Dream Courts: painting portal | 4, confirmed (lowered from 1; no Lua error) | `item.getPosition()` is called with a dot, so one half of the portal misroutes. Files: scripts/quests/the_dream_courts_quest/actions_magicalPaint.lua:28-34 | marked fixed (AR #106, a90a09e, test q2011_painting_portal; PATCHES L161); LP: none
- Q2-023 | The Dream Courts: Dream Scar day-to-boss tables | 4, confirmed | Three tables disagree on 6 of 7 weekdays, so the lever spawns a different boss than the arena loaded. The Alptramun summon counter is reset on Maxxenius days. Files: scripts/quests/the_dream_courts_quest/actions_dreamscarLevers.lua:72-94, globalevents_the_dream_courts.lua:1-9,21, movements_acessTeleports.lua:25-61,106-117 | marked fixed (AR #108, 6b503eb, test q2023_dream_scar_days; PATCHES L163); LP: none
- MON-020 | The Dream Courts: Izcandar Champion of Summer/Winter corpse | 4, confirmed | The corpse is item 25151, a sight-blocking wall piece, so every kill leaves a wall in the arena until the restart. Files: monster/bosses/izcandar_champion_of_summer.lua:19, izcandar_champion_of_winter.lua:19 | marked fixed (AR #80, 4813a0a, test mon020_izcandar_corpse; PATCHES L135); LP: none
- See also: MON-005 (royal star stacks), MON-015 (Izcandar summer loot id), MON-009 (borderline: Izcandar effect constant, visual only).

### The Explorer Society
- NPC-001 | The Explorer Society: Angus, Spectral Stone step | 1, confirmed | npcHandler:say gets its two strings as two arguments, a Lua error, so players on Angus's path are stuck at QuestLine 52 (no Astral Portals). Files: npc/angus.lua:151-153,552; npc/mortimer.lua:595-604 | marked fixed (AR #1, e91aa83, test npc001_angus; PATCHES L58); LP: none
- Q3-007 | The Explorer Society: finding chests | 2, confirmed | The chests set the mission storage and QuestLine whenever the value differs from the chest's target, which can roll the questline back to 3. Angus and Mortimer's "pickaxe" also resets the line to 5. The empty-chest message shows "The is empty.". Files: scripts/quests/the_explorer_society/actions_findings.lua:68-81; startup/tables/create_item.lua:2-12 | marked fixed (AR #37, c95a393, also the Angus/Mortimer pickaxe rollback, test q3007_explorer_findings; PATCHES L93); LP: none

### The First Dragon
- Q3-004 | The First Dragon: Tamoril | 2, confirmed | Asking Tamoril about the lairs again zeroes DragonCounter, GelidrazahAccess and SecretsCounter, which locks Zorvorax permanently. ChestCounter can also start at -1 (Treasure Hunter achievement). Files: npc/tamoril.lua:107-109; scripts/quests/the_first_dragon/movements_zorvorax_secrets.lua:29-31, actions_treasure_chest.lua:100-109 | marked fixed (AR #34, 222a736; the sites counter repairs itself for affected characters; test q3004_first_dragon; PATCHES L90); LP: none

### The Hidden City of Beregar
- No finding of its own. See also: Q3-015 part 2 (Pythius kill), MAP-016 (gap aid 50111, unchanged). In coverage, AR says the Beregar gap was not reported as a finding because its function could not be confirmed.

### The Ice Islands
- Q3-019 | The Ice Islands: husky kill counter | 4, confirmed | The first husky killed is never counted (-1 + 1 = 0), so Iskan ignores it and Sven's fine is 1500 gold short. Files: scripts/quests/the_ice_islands_quest/creaturescripts_husky_kill.lua:5-6; npc/iskan.lua:58; npc/sven.lua:130 | marked fixed (AR #118, 8cdd079, test q3019_husky_kill; PATCHES L172); LP: none

### The Inquisition
- Q3-008 | The Inquisition, mission 3: The Count's coffin | n/a | The coffin advances the questline before the kill, but Black Bert sells the ring of the count, so this is not a blocker | **refuted** (AR "Refuted", L1919); PATCHES/LP: none

### The Lost Brother
- No finding of its own. See also: MAP-016 (asura mirror aid 12441, unchanged; per AR coverage, its intended function could not be confirmed).

### The New Frontier
- Q3-006 | The New Frontier, mission 9 (Mortal Combat arena) | 2, confirmed | The arena lock is released only when Tirecz dies, and the stale 30-minute clear event kicks later teams. One failed attempt blocks the mission and the outfit questline until the restart. Files: scripts/quests/the_new_frontier/action_arena.lua:39-51,66-71, creaturescripts_tirecz_kill.lua:33 | marked fixed (AR #36, f09d4bd, test q3006_new_frontier_arena (1 bot); PATCHES L92); LP: none
- NPC-022 | The New Frontier: steamship discount after mission 2 (Brodrosch, Gurbasch) | 4, confirmed | The discount key "new frontier" is not defined, so players pay the full Farmine fare. Files: data/npclib/npc_system/custom_modules.lua:18-20; npc/brodrosch.lua:111; npc/gurbasch.lua:75 | marked fixed (AR #96, fb429db, test npc022_new_frontier_discount; PATCHES L151); LP: none
- See also: Q3-015 part 6 (Tirecz constant typo, refuted).

### The Paradox Tower
- Q3-016 | The Paradox Tower: skull sacrifice | 4, confirmed | It uses the undefined bare global FirstParadoxAcess as the storage key (refused and logged) and shows a Krailos message. Files: scripts/quests/the_paradox_tower/movement_sacrifice_skulls.lua:23-25 | marked fixed (AR #115, 2d09f9d, test q3016_paradox_skulls; PATCHES L169); LP: none
- Coverage note in AR: the last-floor reward tile puzzle (aids 50308-50311) was "seen but not judged".

### The Pits of Inferno
- No finding of its own. See also: Q3-012 (the timed Pits boss spawner, under Their Master's Voice) and Q3-015 part 5 (`rand.bossName`).

### The Primal Ordeal
- Q2-022 | The Primal Ordeal: The Primal Menace lever | 3 Exploit, confirmed | `disableCooldown = true` means there is no boss cooldown, and `lever` leaks as a global. Files: scripts/quests/primal_ordeal_quest/the_primal_menace.lua:18,22; data/libs/functions/boss_lever.lua:124-129,193 | marked fixed (AR #53, b429f3a, test q2022_primal_menace_cooldown; PATCHES L109: 20 h default); LP: none

### The Queen of the Banshees
- Q3-005 | The Queen of the Banshees: first seal lever (uid 30012) | 2, confirmed | A second pull turns the lever into sand item 32400, so the magic wall stays shut for everyone until the restart. Files: scripts/quests/the_queen_of_the_banshees/action-1-first_seal_lever.lua:9-21, movement-1-first_seal_close_mw.lua:48-52; startup/tables/lever.lua:562-565 | marked fixed (AR #35, c866257, test q3005_banshee_first_seal; PATCHES L91); LP: none
- MAP-013 | The Queen of the Banshees: third seal lever hint effects | 5, confirmed (lowered from 4) | The hint effects are sent to floor 14, which does not exist there (should be floor 15). Files: lib/quests/the_queen_of_the_banshees.lua:38; scripts/quests/the_queen_of_the_banshees/action-3-third_seal_lever.lua:28 | marked fixed (AR #125, 117f667, test map013_banshee_seal; PATCHES L178); LP: none

### The Secret Library (incl. Falcon Bastion, The Lament of the Asuras, Liquid Death, Path of Defiance)
- Q3-009 | The Secret Library: Mazzinor | 4, confirmed (lowered from 2) | mazzinorHealth cancels all player damage and re-applies it without an attacker, so there is no exp, bosstiary kill or damage share. The Wild Knowledge vortex never runs. Files: scripts/quests/the_secret_library_quest/library_area/creaturescripts_mazzinor.lua:6-19,26-31; monster/quests/the_secret_library/bosses/mazzinor.lua:16-19 | marked fixed (AR #114, d37345b, test q3009_mazzinor; PATCHES L168); LP: none
- Q3-018 | The Secret Library, Asura elemental portal bosses (Diamond Blossom, Lily of Night, Blazing Rose) | 4, confirmed | The expel timer is 100 minutes although the message says 10. Any exit portal hands out the ancient map, skipping the writing-desk step. Files: scripts/quests/the_secret_library_quest/the_lament_asuras/movements_elemental_portals.lua:126,139 | marked fixed (AR #117, 1a79610, test q3018_asura_portals; PATCHES L171); LP: none
- Q3-021 | The Secret Library: Lokathmor parchment and Ghulosh phases | 4, confirmed | The parchment defines a global onUse (no callback, and it leaks), lokathmorDeath never fires, and the Ghulosh phase stage never starts. Files: scripts/quests/the_secret_library_quest/library_area/actions_parchment.lua:41, creaturescripts_lokathmor.lua:5-9, creaturescripts_ghulosh.lua:10-26 | **fixed in part:** the global onUse is now local; the Lokathmor and Ghulosh mechanics are not implemented and stay plain fights on purpose (AR #120, 3c17f68, test q3021_parchment_global; PATCHES L174; AR "Open after"); LP: none
- Q3-023 | The Secret Library: The Scourge of Oblivion's event "SecretLibraryBossDeath" does not exist | 5, confirmed | It causes a warning on each spawn, and no completion hook runs. Files: monster/quests/the_secret_library/bosses/the_scourge_of_oblivion.lua:16-18 | marked fixed (AR #136: "fixed as #81 (MON-021)", 308d140; no PATCHES row of its own, covered by the MON-021 row L136); LP: none
- MON-021 | Death events registered under names that do not exist (Library Liberator achievement, The Secret Library; Someone's Bored, Giant Spider Wyda; Mitmah Vanguard; Dragon Hoard) | 4, confirmed | "Library Liberator" is granted nowhere, and "Someone's Bored" cannot be obtained. Files: monster/quests/the_secret_library/bosses/the_scourge_of_oblivion.lua:17; monster/raids/giant_spider_wyda.lua:56; data/scripts/creaturescripts/monster/giant_spider_wyda_death.lua:1; monster/bosses/mitmah_vanguard.lua:22; monster/quests/twenty_years_a_cook/bosses/dragon_hoard.lua:17 | marked fixed (AR #81, 308d140, test mon021_death_events; PATCHES L136: Library Liberator now given; Someone's Bored still has no source because nothing spawns Wyda); LP: none
- Q3-003 | Liquid Death: the whirlpool to Brokul's lever room has no aid 4901 | n/a | The ground is a floorchange stair, so the lever room is reachable | **refuted** (AR "Refuted", L1918); PATCHES/LP: none
- Q3-010 | Path of Defiance: desert door 2 needs PuzzleSqm >= 40, but the puzzle tops out at 39 | n/a | The door is redundant (other routes exist) | **refuted** (AR "Refuted", L1920); PATCHES/LP: none
- See also: MAP-008 (Falcon Bastion daily chests), MON-008 (Oberon's minions), MON-015 (Thawing Dragon Lord loot), MAP-016 (Liquid Death aid 4901, unchanged).

### The Shattered Isles (incl. Laguna Islands access, Goroma, Assassin Outfit access)
- MAP-002 | The Shattered Isles: Laguna Islands access (Marina's sea turtle) | 2, confirmed | The turtle on Meriana has no uid, while turtles.lua waits for uid 3206, so the Laguna Islands are unreachable. That includes Erayo (Assassin outfit addons) and the thornback tortoises. Files: scripts/movements/teleport/turtles.lua:2,20,42; world/otservbr-npc.xml:1948 | marked fixed (AR #12, c0e75c4, test map002_laguna_turtle; PATCHES L70: uid 3206 set at startup); LP: none
- Q3-011 | The Shattered Isles (Goroma): sacrifice teleport aid 12585 | 3 Exploit, confirmed | The sacrifice tiles are looked up at load, before the map exists, so the check is never made and everyone passes. Files: scripts/quests/the_shattered_isles_quest/movement_teleport.lua:1-6,16-30 | marked fixed (AR #54, fa5083e, test q3011_goroma_sacrifice; PATCHES L110); LP: none
- NPC-006 | Wrong shop item ids: Siflind sells the quest item Dragha's spellbook (6120) for 150, which skips Chondur's Goroma counterspell step. Also Giri pays 60k for giant sapphires (not quest) | 3 Exploit, confirmed | Files: npc/siflind.lua:259; npc/chondur.lua:284-288; npc/black_bert.lua:56; npc/giri.lua:73,76 | marked fixed (AR #42, 6ddfd1a, test npc006_shop_ids; PATCHES L98); LP: none

### The Thieves Guild Quest
- Q3-001 | The Thieves Guild, mission 6 (Fishnapping) | 2, confirmed | Theodore Loveless' door never gets aid 51394, and it is the only way into the fish room (fish chest uid 9266). The rest of the questline and the outfit are blocked. Files: scripts/quests/the_thieves_guild_quest/actions_fish_napping_key.lua:6, actions_fish_napping_door.lua:10; startup/tables/door_quest.lua:494-497 | marked fixed (AR #32, 0df3ad5, test q3001_fishnapping_door; PATCHES L88: ItemAction startup entry); LP: none

### Their Master's Voice
- Q3-012 | Timed boss spawners: Mad Mage every 4 h (Their Master's Voice) and a Pits of Inferno boss every 13 h | 3 Exploit, confirmed | They spawn without checking whether the last boss is alive, so reward bosses pile up. Files: scripts/quests/their_masters_voice/globalevents_their_master_voice_mad_mage.lua:11-22; scripts/quests/the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua:11-21; raids/raids.xml:29 | marked fixed (AR #55, f810a3a, test q3012_timed_bosses; PATCHES L111); LP: none
- Q3-022 | Their Master's Voice: slime-gobbler waves | 4, confirmed | mageSpawned and valid_participants are never reset and current_mage is never set, so the Mad Mage appears only once per uptime. Files: lib/quests/their_masters_voice.lua:49-54,84-107 | marked fixed (AR #121, c0a2ab7, test q3022_masters_voice; PATCHES L175); LP: none
- See also: Q3-015 part 4 (Mad Mage spawner nil check); MAP-016 (entrance aid 47710 and the undefined Entrance_onStepIn, unchanged).

### Threatened Dreams
- Q3-017 | Threatened Dreams: raven herb cooldown | 4, confirmed | os.time() plus milliseconds gives about 20.8 days instead of 30 minutes. Files: scripts/quests/threatened_dreams/event_raven_herb_bush.lua:53 | marked fixed (AR #116, 1895639, test q3017_raven_herb; PATCHES L170); LP: none

### To Blind the Enemy
- Q3-013 | To Blind the Enemy: mirror (item 3463) | 1, confirmed | Every mirror use calls the undefined global onUseMirror. The quest branch also indexes a nil target. Files: scripts/quests/to_blind_the_enemy_quest/mirror.lua:12,27 | marked fixed (AR #8, fb9b22d; the crystal ball now also respawns; test q3013_mirror; PATCHES L65); LP: none

### What a Foolish Quest (Jester outfit)
- Q3-014 | What a Foolish Quest, mission 7: cat basket | 1, confirmed | It spawns a nonexistent monster "Kitty", then indexes nil. Files: scripts/quests/what_a_foolish_quest/action_cat_basket.lua:34-35 | marked fixed (AR #9, 2d7ec7f, test q3014_cat_basket; PATCHES L66); LP: none
- Q3-002 | What a Foolish Quest, mission 9 (2000 steel shields contract) | 2, confirmed | The Contract storage is never set to 0, so the contract can be neither signed nor handed back. The rest of the questline (addons, achievements) is blocked. Files: npc/sam.lua:106-110,127-130; scripts/quests/what_a_foolish_quest/action_contract.lua:7; npc/bozo.lua:455 | marked fixed (AR #33, 30fa23f, test q3002_sam_contract; PATCHES L89); LP: none

### Wrath of the Emperor
- NPC-023 | Wrath of the Emperor, mission 9: "A Sleeping Dragon" outfit | 4, uncertain, confidence low | The NPC uses lookTypeEx 168, which the 15.11 client does not have. Files: npc/a_sleeping_dragon.lua:13-15 | marked fixed (AR #123, aa0e137, test npc023_sleeping_dragon; PATCHES L177: the NPC is now invisible); LP: none
- See also: Q3-015 part 1 (sacred coal). Coverage note in AR: the mission 1 lights wall-restore stacking (actions_mission01_lights.lua:51-71, `if i == 1 or 4`) was "seen but not judged".

---

## Borderline: related systems that are not quests (12)

Listed so the inventory is complete. None of these is a quest script, quest NPC or quest boss, but each touches bosses, mounts, levers, teleports or quest items.

- MAP-004 | Rented Horse mounts (HorseStationWorldChange timer; Appaloosa and Palomino) | 3 Exploit | check_mount.lua breaks at the first player without an expired rental, so rentals become permanent. Files: scripts/globalevents/others/check_mount.lua:13; npc/appaloosa.lua:99; npc/palomino.lua:100 | marked fixed (AR #38, 6e5ae4e; PATCHES L94); LP: none
- MAP-010 | Draptor mount source: the Undead Cavebear raid reuses the Draptor raid's name and zone | 4 | Files: scripts/raids/monsters/undead_cavebear.lua:1,4, draptor.lua:1,4; data/libs/systems/raids.lua:42 | marked fixed (AR #60, 1c19c64; PATCHES L115); LP: none
- MON-007 | Draptor raid overwritten, so the Draptor mount and the "Scales and Tail" achievement are unobtainable. Also: scheduled raid names that do not exist, duplicate Thais raids | 4 | Files: scripts/raids/monsters/*, scripts/globalevents/others/raids_schedule.lua, scripts/actions/mounts/mounts.lua:12 | marked fixed (AR #67, 873f296; PATCHES L122); LP: none
- MAP-014 | raids_schedule.lua starts raids by names that do not exist | 5 | Files: scripts/globalevents/others/raids_schedule.lua:1,44; raids/raids.xml | marked fixed as #67 MON-007 (AR #126, 873f296; no PATCHES row of its own, covered by L122); LP: none
- MON-006 | Legacy XML raids are not random: 37 of 62 never run, including every world boss (Orshabaal, Ghazbaran, Morgaroth, Gaz'haragoth, Omrafir, Chayenne, Zevelon, ...) | 4 | Files: src/lua/creature/raids.cpp:123-131; raids/raids.xml; config.lua:496 | marked fixed (AR #66, 5ce1c4c; PATCHES L121: moved to scripts/raids/legacy.lua); LP: none
- MON-009 | Undefined constants in monster attacks and spells | 4 | Quest touch points: Plagirath bog (Ferumbras' Ascension) and Izcandar (Dream Courts) are visual only; Priestess of the Wild Sun and Sister Hetai fire ring (Kilmaresh); Ghazbaran and Morgaroth reducers. Files: monster/demons/grimeleech.lua:116-119; 34 scripts/spells/monster/*.lua | marked fixed (AR #69, c711bde; PATCHES L124); LP: none
- MON-014 | Monk's Apparition (Soul War area) reuses Druid's Apparition bestiary race 1946 | 4 | Files: monster/quests/soul_war/normal_monsters/monk's_apparition.lua:16 | marked fixed (AR #74, b781ff9; PATCHES L129); LP: none
- MON-019 | Experience above TibiaWiki for Sphinx, Manticore, Feral Sphinx and the five Soul War apparitions | 4 | Files: monster/magicals/sphinx.lua:5, manticore.lua:5, feral_sphinx.lua:5; monster/quests/soul_war/normal_monsters/*'s_apparition.lua:5 | marked fixed (AR #79, 975c44a; PATCHES L134); LP: none (LP D30 keeps other HP/exp differences for now)
- MAP-012 | Kazordoon's second lift: levers aid 50013/50014 have no script (not a quest lever) | 4 | Files: scripts/actions/kazordoon/elevator_lever.lua:1,25 | marked fixed (AR #62, 60577ce; PATCHES L117); LP: none
- MAP-015 | Oskayaat rope spot teleports to a tile that does not exist | 4, not fixable on v3.6.1 | Files: scripts/actions/object/rope_down.lua:18,21 | workaround only (AR #63, 7946bde, test map015_oskayaat_crack; PATCHES L118); **LP L137: under "Blocked: needs an .otbm edit"**
- NPC-012 | Shop clientIds that are a different item. Quest touch point: "drum" is the swarmer drum quest item (Elvith, Fayla, Julian, Quero). Also Angus and Mortimer's "giant smithhammer" | 4 | Files: 31 NPC lines in AR (npc/elvith.lua:116, fayla.lua:58, julian.lua:58, quero.lua:72, angus.lua:675, mortimer.lua:706, ...) | marked fixed (AR #89, 1a14dac; PATCHES L144); LP: none
- NPC-015 | Real spells no NPC teaches (Wild Growth Rune, Challenge, Conjure Wand of Darkness, Divine Dazzle) | 4 | Files: data/scripts/spells; config.lua:476; src/creatures/combat/spells.cpp:544-550 | fixed in part (AR #92, 97eb864; PATCHES L147: Eremo teaches three, prices to confirm, Divine Dazzle open). Later superseded by D29, `toggleLearnSpells = false` (PATCHES L397). LP: none

## Not relevant (excluded, 13)

MAP-005 (items.xml furniture rotateTo), MAP-009 (corpse decay), MAP-011 (magic gold converter), NPC-003 (bounty talisman in jeweller shops), NPC-004 (Twist of Fate blessing id), NPC-005 (inkwell price), NPC-007 (travel exhaustion), NPC-008 (boat fares), NPC-010 (bank), NPC-013 (Pydar heal), NPC-019 (blessing replies), NPC-020 (spell yes/no decline), NPC-021 (premium; closed by owner decision D5, LP L54 and L180, PATCHES L337).

## Noted in AR coverage but not raised as findings (quest-related)

- **Paradox Tower:** the last-floor reward tile puzzle (aids 50308-50311) was seen but not judged.
- **Wrath of the Emperor:** the mission 1 lights wall-restore stacking (actions_mission01_lights.lua:51-71) was seen but not judged.
- **Beregar gap (aid 50111) and The Lost Brother asura mirror (aid 12441):** not reported, because their intended function could not be confirmed.
- **Map-only teleports with blocked destinations:** 33807,31090,9 -> 33736,31173,7 and 33790,31106,9 -> 33754,31158,7 were noticed but not attributed to a questline.
- **Quest lines with no quest-log entry in the catalog:** Ferumbras' Ascension, Feaster of Souls, Dark Trails, A Pirate's Tail, Adventures of Galthen, and others. This is the upstream state and was not reported.
- **Candidate findings dropped after checking (they work):** Thais exhibition levers, Wolf Tooth Chain chest uid 8000, Dream Courts vortex (aid 23103 set at startup), Roshamuul aid 55000.
- **Q1-007 verifier side note:** `stair:id(22156,22157)` also hijacks a 22157 stair at 33499,31055,12. Not verified.
- **Already fixed before the audit and not re-reported:**
  - Bigfoot beer errand
  - FA habitat storage keys
  - barbarian mead
  - druid start
  - Time Guardian spell position
  - Spike fame points
  - Way of the Monk shrines
  - Inquisition holy water
  - Rookie Guard mission 12 port
  - Oberon
  - Pits of Inferno gravestone
  - Ice Islands Duncan
  - postman discount
- **What the audit did not cover:**
  - full dialogue trees of the questline NPCs (only storage use was grepped);
  - boss stats and loot against TibiaWiki for most bosses;
  - flood-fill reachability of whole quest areas;
  - quest-log texts for most catalogs;
  - reward chest tables in startup/tables/chest.lua for most quests;
  - any in-game testing.
- **Content newer than the audit (2026-09-27) has no findings.** `scripts/quests/ravenous_madness/` (files dated 2026-10-04) is the only one of the 115 current quest folders missing from the audit's coverage lists. Lion Sanctum / An Ancient Feud and the N3/N4 NPC content also came later.

---

## Search coverage

- **Method:**
  - Read the whole of AUDIT-REPORT.md with the Read tool, every line (1-1971): the header, Baseline, Summary, Fix progress #1-#137 with notes, "Open after the fix session", the Fix list #1-#137, all 137 finding sections, Refuted (8), Coverage (6 areas, printed in full or truncated through PowerShell because of their length) and Next steps.
  - Located and counted lines with PowerShell `Select-String -Path ... -Pattern <p> -AllMatches` (case-insensitive). The Grep tool was not used for counting.
  - Searched for every finding id in PATCHES.md and LAUNCH-PLAN.md with Select-String, and read the matching rows (PATCHES L56-L187, L337, L396-L398; LP L44, L54, L131-L146, L152, L180, L352-L359).
  - Spot-checked npc/duncan.lua:63-134 to name the quest behind NPC-017's Duncan line (Pirate Outfits sabre addon).
  - Listed `server/data-otservbr-global/scripts/quests/` (115 folders) against the audit's coverage lists.
- **Patterns used (lines matched):**
  - General terms: quest 430, mission 97, questlog 2, "quest log" 14, storage 182, lever 127, chest 88, boss 252, teleport 129, actionid 12, "action id" 5, uniqueid 5, "unique id" 6, `\baid\b` 56, `\buid\b` 72, addon 2, outfit 20, mount 28, access 33, tutorial 0, arena 25, task 42, door 42, reward 120, achievement 22
  - Starting areas and cities: Inigo 4, Rookgaard 8, Dawnport 12, Yalahar 26, Svargrond 11, "Isle of Destiny" 0, Goblin 1, Norman 0, Peter 0, Ravenous 0, "Curse Spreads" 0, "Ancient Feud" 0, "Lion Sanctum" 0, Grimvale 20, Cradle 2, Vasko 0, Narai 0
  - Quest names, A to M: "Soul War" 9, Inquisition 10, Annihilator 2, Postman 5, "Wrath of the Emperor" 2, Warzone 16, "Heart of Destruction" 9, "Dream Courts" 12, Feaster 6, Primal 12, "Forgotten Knowledge" 8, Ferumbras 47, Oramond 6, Roshamuul 34, Kilmaresh 23, Bigfoot 12, Rookie 4, Explorer 12, Thieves 8, Banshee 16, Spike 40, "Secret Library" 12, Paradox 11, Koshei 15, Tombs 9, "Grave Danger" 11, Rathleton 33, "Dark Trails" 6, "Dangerous Dep" 12, "Demon Oak" 5, "Elemental Spheres" 6, "Shattered Isles" 7, Goroma 5, "First Dragon" 2, "New Frontier" 9, Foolish 10, "Ice Islands" 3, "Threatened Dreams" 2, "Spirit Hunters" 3, Pirate 11, Dreamer 6, Chayenne 8, Deepling 13, "Cults of Tibia" 10, "Master.s Voice" 4
  - Quest names, P to Z, plus bosses and places: "Pits of Inferno" 3, Soulpit 10, Marapur 3, "Rift Runner" 6, Laguna 10, Bounac 4, Falcon 8, "Captain Iglues" 3, "Minotaur Hell" 2, Kazordoon 9, Asura 9, "Hidden City" 0, Beregar 7, Calassa 5, "Lost Brother" 4, "Liquid Death" 4, "Library Liberator" 7, Draptor 18, Feroxa 34, "Time Guardian" 9, "Lizard God" 2, "Blue Valley" 6, "Way of the Monk" 2, "Children of the Revolution" 1, "Mad Mage" 12, Zelos 12, Sandomo 15, Lokathmor 12, Mazzinor 13, Gravedigger 2
- **Distinct matched lines (all patterns):** 952 of 1971. Every matched finding was read in full; all other findings were also read, because the whole file was read.
- **Patterns with zero hits:** tutorial, Isle of Destiny, Norman, Peter, Ravenous, Curse Spreads (the folder name `the_curse_spreads` does appear in paths), Ancient Feud, Lion Sanctum, Vasko, Narai, "Hidden City" (Beregar matches).
- **Findings judged relevant:**
  - 112 quest-related findings in the main list;
  - 8 refuted quest findings (Q1-021, Q1-022, Q2-015, Q2-028, Q2-030, Q3-003, Q3-008, Q3-010);
  - 12 borderline;
  - 13 excluded.

  Total: 137 + 8 refuted = 145 = the report's "Found" total.
- **Finding-id ranges and sections scanned:**
  - Q1-001..Q1-030 (Quests A-F; 021 and 022 refuted)
  - Q2-001..Q2-031 (Quests F-T; 015, 028 and 030 refuted)
  - Q3-001..Q3-024 (Quests T-W; 003, 008 and 010 refuted)
  - MAP-001..MAP-016
  - MON-001..MON-021
  - NPC-001..NPC-023
  - Sections: Fix progress (L40-L230), Open after the fix session (L231-L244), Fix list (L246-L386), Findings (L388-L1909), Refuted (L1911-L1920), Coverage (L1922-L1964), Next steps (L1966-L1971).
