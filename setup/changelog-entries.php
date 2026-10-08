<?php
// LunarisOT's player changelog (website chat 2, Part 3): what players notice, in plain words, one short line each.
// Only what the tracker (deploy/LAUNCH-PLAN.md), the audit (deploy/AUDIT-REPORT.md "Fix progress") and
// deploy/PATCHES.md show as done AND tested; each entry keeps its commit(s) and test(s) here, for us, never on the page.
// setup/myaac-bootstrap.php adds each entry ONCE, by its key (myaac_lunaris_seed), into MyAAC's changelog as
// "[Area] text": rows the owner adds, edits, hides or deletes in Admin > Changelog are never touched. The page
// (templates/tibiacom/changelog.html.twig, plugins/lunaris-site/lib/Changelog.php) files a row under its area by that
// tag (chips to filter, an icon each), newest first, 30 a page. Checked by deploy/tests/p5_changelog_page.php.
// Fields: area (one of Changelog::AREAS), type (added/changed/fixed/removed), where (server/website), date (the commit
// date, the latest when an entry has several), text (at most 160 letters), commit (short hashes), test.
// First draft: a read-only pass over the sources (2026-10-03), then checked by hand (the numbers against
// deploy/SERVER-INFO.md, the scripts and the tracker).
return [

	// ===================================================================== Quests

	// sources: AUDIT-REPORT "Fix progress" status line (126 fixed, 7 in part, of fix list #1-#137); fix commits e91aa83b (first) .. df74aae2 (last), progress doc 24dfb244
	'game-check-126-fixes' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'A full check of quests, NPCs, monsters and the map: 126 problems fixed and 7 more fixed in part.', 'commit' => 'e91aa83b, df74aae2', 'test' => 'one test per fix, npc001_angus to q3024_spike_quest_log (AUDIT-REPORT Fix progress); baseline re-run 2026-09-28'],

	// sources: AUDIT-REPORT Q2-001 (#3), MAP-001/Q2-002 (#11, #21), Q2-019 (#5) + its follow-up for the other wings; PATCHES audit rows
	'hero-of-rathleton' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Hero of Rathleton can be finished: the Glooth Horror splits, and Professor Maxxen\'s machines and chest work.', 'commit' => 'eb5d1926, 75207daa, b746f787, 50f62960', 'test' => 'q2001_glooth_horror, map001_maxxen, q2019_lava_room, hor_wings'],

	// sources: AUDIT-REPORT Q2-003 (#4), Q2-004 (#22), Q2-005 (#23)
	'heart-of-destruction' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Heart of Destruction: the cracklers work, the final lever no longer jams, and nobody lands inside solid rock.', 'commit' => '6fb0c84a, e1cfd038, 6a94b7cc', 'test' => 'q2003_cracklers, q2004_devourer_lever, q2005_hod_exits'],

	// sources: AUDIT-REPORT Q1-001 (#2), Q1-018 (#102), Q1-014 (#98)
	'ferumbras-ascension' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Ferumbras\' Ascension: the element puzzle resets, Ragiaz revives his dragons, and the lever cooldowns are right.', 'commit' => '992ef3fa, bdabfd28, 20b61be4', 'test' => 'q1001_ferumbras_elements, q1018_death_dragon_revive, q1014_ferumbras_cooldowns'],

	// sources: AUDIT-REPORT MAP-016/Q2-006 (#13, #24: "Kilmaresh part fixed"), Q2-007 (#25)
	'kilmaresh' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Kilmaresh: the Midnight Rituals and Alyxo\'s missions can be done, and his 300 cultist kills count right.', 'commit' => '157c2335, c16fb993', 'test' => 'q2006_kilmaresh, q2007_fafnar_counter'],

	// sources: AUDIT-REPORT Q2-010 (#28), Q2-011 (#106), Q2-012 (#29), Q2-013 (#30)
	'dream-courts-and-ancient-tombs' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'The Dream Courts\' six keys and painting portal work, and Thalas\' and Mahrdis\' tombs open as they should.', 'commit' => '43202d5e, a90a09ea, e709ff0d, 86b4dafd', 'test' => 'q2010_seven_keys, q2011_painting_portal, q2012_thalas_levers, q2013_mahrdis_room'],

	// sources: AUDIT-REPORT Q2-014 (#31), Q2-024 (#109)
	'grave-danger' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Grave Danger: bosses killed before the quest now count, and King Zelos fights with his four lich knights.', 'commit' => 'b915325c, 1d8cef98', 'test' => 'q2014_grave_danger_bosses, q2024_king_zelos'],

	// sources: AUDIT-REPORT Q3-001 (#32), Q3-002 (#33), Q3-004 (#34), Q2-009 (#27), Q3-006 (#36)
	'quests-finishable-again' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Finishable again: the Thieves Guild\'s Fishnapping, What a Foolish Quest, The First Dragon, Koshei, The New Frontier.', 'commit' => '0df3ad51, 30fa23f4, 222a7360, b97f2935, f09d4bdd', 'test' => 'q3001_fishnapping_door, q3002_sam_contract, q3004_first_dragon, q2009_koshei_amulet, q3006_new_frontier_arena'],

	// sources: AUDIT-REPORT NPC-001 (#1), Q3-007 (#37), Q2-008 (#26)
	'explorer-society-and-yalahar' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Explorer Society and In Service of Yalahar no longer set your missions back; Angus\' spectral stone step works.', 'commit' => 'e91aa83b, c95a3935, 22f4b702', 'test' => 'npc001_angus, q3007_explorer_findings, q2008_quara_leaders'],

	// sources: AUDIT-REPORT Q1-002 (#17), Q1-003 (#18), Q1-012 (#49)
	'dark-trails-and-dangerous-depths' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Dark Trails and Dangerous Depths: boss rooms free up after a wipe, the barrel lever never jams, kills count per player.', 'commit' => 'fd3cb6c1, ac016b93, 9686f510', 'test' => 'q1002_dark_trails_rooms, q1003_barrel_lever, q1012_depths_counters'],

	// sources: AUDIT-REPORT Q1-004 (#19), Q1-008 (#45), Q1-023 (#131)
	'forgotten-knowledge' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Forgotten Knowledge: the planted soil comes back, the Frozen Horror must really die, and boss missions show in the log.', 'commit' => 'fe254fc3, 8462089c, 35dae8bc', 'test' => 'q1004_birch_soil, q1008_frozen_horror, q1023_forgotten_knowledge_log'],

	// sources: AUDIT-REPORT Q2-016 (#107), Q3-020 (#119), Q3-024 (#137)
	'spike-tasks' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Spike Tasks: the ghost detector picks squares you can reach, level ranges hold, and the Quest Log shows your points.', 'commit' => '751de711, 5baa64cf, df74aae2', 'test' => 'q2016_ghost_detector, q3020_spike_levels, q3024_spike_quest_log'],

	// sources: AUDIT-REPORT exploits Q1-006 (#43), Q3-011 (#54), Q1-010 (#47), Q1-007 (#44)
	'quest-shortcuts-closed' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Shortcuts closed: the Demon Oak\'s holy icon, Goroma\'s sacrifice, the Elemental Spheres\' machines, the Ferumbras tower.', 'commit' => 'da9f398a, fa5083ed, 9c608b83, 55e3f707', 'test' => 'q1006_demon_oak_oldrak, q3011_goroma_sacrifice, q1010_elemental_machines, q1007_fa_stair'],

	// sources: AUDIT-REPORT Q3-017 (#116), Q3-019 (#118), Q1-015 (#99)
	'raven-herb-husky-rift-runner' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'The raven herb regrows in 30 minutes, the first husky killed counts, and the Rift Runner mount can be earned.', 'commit' => '18956394, 8cdd0798, 5bf02826', 'test' => 'q3017_raven_herb, q3019_husky_kill, q1015_rift_runner'],

	// sources: AUDIT-REPORT MAP-008 (#58), MAP-006 (#40), MAP-007 (#57)
	'quest-chests' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Quest chests: Falcon Bastion\'s daily chests refill, Bounac\'s give their own rewards, and two lost chests are back.', 'commit' => '986c898b, 871ccdeb, 353faea9', 'test' => 'map008_falcon_chests, map006_bounac_chests, map007_duplicate_chests'],

	// sources: LAUNCH-PLAN "Lion Sanctum chat" rows Step 1-8, "The whole quest in one bot run", "Review of the finished quest"; D40; PATCHES "An Ancient Feud, step 1-8"
	'an-ancient-feud' => ['area' => 'Quests', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'New quest An Ancient Feud: from Daniel Steelsoul\'s question to Domizian\'s reward, it opens the Lion Sanctum.', 'commit' => '70e4b4de, 3ae6aef6, 369dddc7, 8fe7d177, 7fcd311b, c9d77842, 4cd65b4e, bfe6e8f4, 29dab086, 4a61b019', 'test' => 'af1_start, af2_investigation, af3_rhargu, af4_ritual, af5_kills, af6_column, af6_heliodor, af7_end, af8_full, af9_spawn_events'],

	// sources: LAUNCH-PLAN Lion Sanctum findings (2) and follow-up finding (7); PATCHES "four beasts every 20 hours", "Grimvale's five minis every 20 hours"
	'grimvale-bosses-20-hours' => ['area' => 'Quests', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'The Lion Sanctum\'s four beasts and Grimvale\'s five werelords can be fought every 20 hours, as in the real game.', 'commit' => '2a96e75f, dad16899', 'test' => 'af10_boss_timer, gv1_minis_timer'],

	// sources: LAUNCH-PLAN chat 5 row "Part D: open the closed hunts" (Cobra Bastion, Vasko); PATCHES "The way onto the Cobra Bastion island", "Vasko in Ingol"
	'cobra-bastion-and-vasko' => ['area' => 'Quests', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'New ways in: the boat to the Cobra Bastion (level 250 and up) and Vasko\'s Laboratory door in Ingol.', 'commit' => '8028f9e0, bfdaf1fe', 'test' => 'd1_cobra_bastion, d2_vasko'],

	// sources: LAUNCH-PLAN Phase 3 row "#5 Moon Hunts in the game (D27)" (62 offered) + Part D Cobra Bastion (63); D27; Phase 3 chat 4 finding (10) (Darklight Evoker swap)
	'moon-hunts' => ['area' => 'Quests', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Moon Hunts: Orion gives 63 hunts by level for experience and Moon Marks, spent on earned-only outfits and mounts.', 'commit' => '287f82dd, 4dd6ba1a, 8028f9e0, 32f4545e', 'test' => 'p3_moon_hunts, p3_moon_hunts_npc, p3_moon_hunts_shop'],

	// sources: LAUNCH-PLAN Phase 3 row "#4 Grizzly Adams (Paw and Fur) + Walter Jaeger"; PATCHES "Grizzly Adams (Paw and Fur Society) like real Tibia"
	'grizzly-adams' => ['area' => 'Quests', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Grizzly Adams\' hunting tasks give their real rank rewards, and seven tasks were corrected.', 'commit' => '8cdbc1ac', 'test' => 'p4_grizzly_data, p4_grizzly_flow'],

	// ===================================================================== NPCs

	// sources: LAUNCH-PLAN NPC completeness row "N1 Trades from the client's data"; PATCHES "NPC shops = real Tibia's"
	'npc-shops' => ['area' => 'NPCs', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'NPC shops trade as in the real game: 494 prices fixed, 1,119 offers added, 13 NPCs with a new shop.', 'commit' => '7ba7a0a2', 'test' => 'n1_shops_live (9,879 offers, 0 differences), n1_shop_fixes'],

	// sources: LAUNCH-PLAN row "N2 Spawn / place what exists"; PATCHES "NPCs where the 15.11 client has them"
	'npc-places' => ['area' => 'NPCs', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-30', 'text' => '29 NPCs that were missing now stand in the world, and 11 moved to their proper places.', 'commit' => 'aba22e02', 'test' => 'n2_spawns'],

	// sources: LAUNCH-PLAN row "N3 NPCs that only say hi/bye" (190 -> 63 silent; batch 14 Isle of Destiny, D37); PATCHES N3 batch 1-15 rows
	'npc-talk' => ['area' => 'NPCs', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Silent NPCs talk: of 190 that only said hi or bye, 63 remain, and the Isle of Destiny\'s masters quiz you.', 'commit' => '42dbf3c8, d18a85ad, 93d0db59, 14c7929d, 02ca2092, 637c5d2c, a457cced, 3c81ccbb, 36410fc6, 7665dfe8, 3170f638, cb32beb7, 61d98da2, e766db83, 4f8c985e, f52ab2ca', 'test' => 'n3_thais, n3_venore, n3_carlin, n3_liberty_bay, n3_ab_dendriel, n3_kazordoon, n3_edron, n3_darashia_and_ankrahmun, n3_svargrond_and_port_hope, n3_yalahar, n3_rathleton, n3_farmine_issavi_krailos, n3_gray_beach_nostalgia_rookgaard, n3_isle_of_destiny, n3_roshamuul_gnomegate_percht, npc-regression.ps1'],

	// sources: LAUNCH-PLAN pre-phase row "King Tibianus' guards punish swearing"; chat 5 row "A2 NPCs answer swearing as CipSoft's do"
	'guards-punish-swearing' => ['area' => 'NPCs', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Guards punish swearing and officers answer it, King Tibianus\' and Queen Eloise\'s guards included.', 'commit' => '13d239b2, 88ec6e8a, aff2b2d0, 20737936, 8790c96a', 'test' => 'pp1_royal_guards, a2_guards, a2_officers, a2_remarks'],

	// sources: LAUNCH-PLAN row N2 ("king/queen greetings", RoyalGreeting); PATCHES "Greeting the king and the queen as in Tibia"
	'royal-greetings' => ['area' => 'NPCs', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'Greet King Tibianus and Queen Eloise by their title; a plain hi earns a scolding from their guards.', 'commit' => 'aba22e02', 'test' => 'n2_spawns'],

	// sources: LAUNCH-PLAN Phase 3 row "Owner playtest: Hector the Mentor missing"; PATCHES "Hector the Mentor"
	'hector-the-mentor' => ['area' => 'NPCs', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'Hector the Mentor is on the Thais Peninsula, with his trades for each vocation, his bank and his healing.', 'commit' => '8e680922', 'test' => 'p3_hector_flow'],

	// sources: AUDIT-REPORT NPC-008 (#85), NPC-007 (#84), NPC-022 (#96)
	'travel-fares' => ['area' => 'NPCs', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Boat and carpet fares are right, the New Frontier discount works, and no fare is taken if you can\'t travel yet.', 'commit' => 'fdfa74ea, 62301d8c, fb429db0', 'test' => 'npc008_fares, npc007_travel_exhaustion, npc022_new_frontier_discount'],

	// sources: LAUNCH-PLAN Phase 3 row "#4 ... Walter Jaeger"; AUDIT-REPORT NPC-013 (#90), NPC-002 (#16), NPC-016 (#93: Maeryn)
	'walter-pydar-monks-maeryn' => ['area' => 'NPCs', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Walter Jaeger sells the Falconer outfit again, Pydar heals burns, and the Blue Valley monks and Maeryn are back.', 'commit' => '016f288b, e07efee0, e76e5184, 772fb941', 'test' => 'p4_walter_flow, npc013_pydar_heal, npc002_blue_valley, npc016_maeryn'],

	// ===================================================================== Monsters and Loot

	// sources: LAUNCH-PLAN pre-phase row "Loot of every creature against TibiaWiki"; PATCHES "Loot checked against TibiaWiki for every creature"
	'loot-checked' => ['area' => 'Monsters and Loot', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Every creature\'s loot checked: 2,402 missing items added, 396 never-seen ones removed, 1,586 amounts fixed.', 'commit' => 'a668a601', 'test' => 'pp4_loot_audit, mon015_loot_ids, mon016_false_god_loot, mon017_werelord_loot, mon018_boss_values'],

	// sources: LAUNCH-PLAN chat 5 row "Part D: missing loot items"; PATCHES "Missing loot items"
	'missing-loot-items' => ['area' => 'Monsters and Loot', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-01', 'text' => '40 missing loot items added, among them the dragon trophy, which Grizzly Adams buys from Trophy Hunters.', 'commit' => '349c64fc', 'test' => 'pp4_loot_audit'],

	// sources: AUDIT-REPORT MON-005 (#65), MON-004 (#64), MON-017 (#77), MON-016 (#76)
	'boss-loot' => ['area' => 'Monsters and Loot', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Boss loot: reward chests keep stacks over 100 and everyone who fought; Werelords and The False God drop at real chances.', 'commit' => '99e13954, 0b74a522, f0583852, 96258421', 'test' => 'mon005_reward_stacks, mon004_reward_participants, mon017_werelord_loot, mon016_false_god_loot'],

	// sources: AUDIT-REPORT MON-006 (#66: "37 of 62 (all world-boss raids) never happen"), MON-007 (#67), MAP-010 (#60)
	'raids-random' => ['area' => 'Monsters and Loot', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Raids come at random again, so the 37 that never came, every world-boss raid among them, can now happen.', 'commit' => '5ce1c4c2, 873f2965, 1c19c64c', 'test' => 'mon006_legacy_raids, mon007_raid_schedule, map010_raid_names'],

	// sources: AUDIT-REPORT MON-008 (#68: 40 attacks), MON-009 (#69: 27 skill-reducer spells)
	'monster-attacks' => ['area' => 'Monsters and Loot', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => '40 monster attacks that healed players now hurt, and 27 skill-lowering monster spells take effect.', 'commit' => 'dec813d6, c711bdee', 'test' => 'mon008_positive_damage, mon009_constants'],

	// sources: AUDIT-REPORT MON-001/Q2-021 (#14, #52), MON-002 (#15), Q3-012 (#55)
	'feroxa-and-timed-bosses' => ['area' => 'Monsters and Loot', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Feroxa appears once and reaches her last form; the Mad Mage and Pits of Inferno bosses no longer pile up.', 'commit' => 'a5393121, 65589484, f810a3a7', 'test' => 'mon001_feroxa_once, mon002_feroxa_last_form, q3012_timed_bosses'],

	// ===================================================================== Spells

	// sources: LAUNCH-PLAN pre-phase row "Spells come with the level (D29)", findings (5) teachers' lists; D29; PATCHES "Spells come with the level, no teacher", "Spell teachers' lists by level without prices"
	'spells-with-level' => ['area' => 'Spells', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Spells come with your level: no teacher, no gold, and a level-up names your new spells.', 'commit' => '74d215a5, e2d6d9ab', 'test' => 'pp2_spells_setup, pp2_spells_restore, npc024_teacher_level_lists, p3_hector_flow'],

	// sources: LAUNCH-PLAN chat 5 row "A1 Spells refused 'Sorry, not possible.'"; PATCHES "Every spell refused ... for 2 s after making a rune"
	'rune-making-no-block' => ['area' => 'Spells', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Making a rune or using a house spell no longer blocks every other spell for 2 seconds.', 'commit' => 'ba69ddb4', 'test' => 'a1_spell_stack.ps1'],

	// ===================================================================== Houses

	// sources: LAUNCH-PLAN Phase 1 row "Houses: buy level, weekly rent, inactivity 7 (VIP 10), auction length"; PATCHES settings row houseRent* and tibiaot_house_upkeep row
	'house-rent-weekly' => ['area' => 'Houses', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Houses: rent is taken from your bank every 7 days, a quarter of the usual monthly rent.', 'commit' => 'ce8ed5b2', 'test' => 'p1_houses.ps1'],

	// sources: same Phase 1 row; D12 (VIP 10 days house absence); PATCHES VIP row
	'house-inactivity-auctions' => ['area' => 'Houses', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Houses are lost after 7 days without logging in (10 with VIP), and house auctions last 3 days.', 'commit' => 'ce8ed5b2, c6b69bfd', 'test' => 'p1_houses.ps1, p2_vip.ps1'],

	// ===================================================================== Events

	// sources: LAUNCH-PLAN Phase 3 row "#1 Event calendar (D20)"; D20; PATCHES "LunarisOT event calendar"
	'weekend-events' => ['area' => 'Events', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'An event every weekend from January (Rapid Respawn, Double Bestiary, Forge Time and more), Double XP about every two months.', 'commit' => '7d57c99b', 'test' => 'p3_event_calendar.ps1'],

	// sources: LAUNCH-PLAN Phase 3 row "#1 Full Moon 12th-15th with werebears"; PATCHES "Full moon like real Tibia"
	'full-moon' => ['area' => 'Events', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Grimvale\'s full moon lasts from the 12th to the 15th of every month, with werebears on the surface.', 'commit' => '7cfb26c7', 'test' => 'p3_full_moon, mon001_feroxa_once'],

	// sources: LAUNCH-PLAN Phase 3 row "#1 Double XP additive, no double fishing"; PATCHES "Double XP and Double Skill like real Tibia"
	'double-xp' => ['area' => 'Events', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Double XP now adds to your XP boost instead of multiplying it, and Double Skill leaves fishing out.', 'commit' => '6c11940d', 'test' => 'p3_double_xp, p1_stages, p3_events_active.ps1'],

	// sources: LAUNCH-PLAN Phase 3 row "#2 What's on today: !events, login lines ..."; PATCHES "!events and event login messages"
	'events-command' => ['area' => 'Events', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-29', 'text' => 'Say !events to see what is on now and next; every event running is named when you log in.', 'commit' => '139884d4', 'test' => 'p3_events_cmd, p1_commands'],

	// sources: LAUNCH-PLAN Phase 3 row "#2 additions" (launch entry 3e992a8); Phase 5 row "Launch hour in the game"; PATCHES "The launch is at 00:00 in the game too"
	'launch-in-calendar' => ['area' => 'Events', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'The launch, Saturday 12 December at 00:00 US Eastern, is marked in the game\'s event calendar.', 'commit' => '3e992a85, 00f41e0c', 'test' => 'p3_event_calendar.ps1, p3_events_cmd, p3_client_hints.php'],

	// ===================================================================== Client

	// sources: LAUNCH-PLAN Phase 4 rows "Branding (Lua modules, config and assets only)", "Packaging"; D31, D32; PATCHES "Lunaris Client" init.lua, game_bot rows
	'lunaris-client-windows' => ['area' => 'Client', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'The Lunaris Client, our official client for Windows, with a Helper built in and no third-party bot.', 'commit' => 'd36ccac5', 'test' => 'Lunaris Client feasibility run (deploy/ltc/feasibility/run.ps1 -Ltc, 33 of 34)'],


	// sources: LAUNCH-PLAN Phase 4 row "Helper 2 (D43, D46, D47, D48)" (before 2026-10-02 part); D43, D46, D47; PATCHES Helper rows, "Reconnecting never undoes the server's idle logout", "The Lunaris Client's Helper hears PvP zones"
	'helper' => ['area' => 'Client', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'The Helper heals, trains, targets and casts while you play, pauses in arenas, and stops attacking when you go idle.', 'commit' => 'e12083ff, d51e81a6, cbca3ba2', 'test' => 'Helper suite (helper-run.ps1 + p4_helper_suite) client 29/29, server 20/20; p4_helper_data'],

	// sources: LAUNCH-PLAN Phase 4 row "Helper 2" D48 part; D48 (signed off 2026-10-03)
	'helper-more' => ['area' => 'Client', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-03', 'text' => 'Helper: Ctrl+J opens it, drag items onto its boxes, plus cures, magic shield, an amulet and saved setups.', 'commit' => 'c27311f4, 6c2b2517, 8d0d19cf, c569cefd', 'test' => 'Helper suite client 64/64, server 34/34; p4_helper_data, p4_helper_syntax'],

	// sources: LAUNCH-PLAN Phase 4 row "Client improvements" (login screen, news, hints, boosted, calendar); PATCHES login-screen rows
	'login-screen' => ['area' => 'Client', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'A new Lunaris Client login screen with our news, hints, the event calendar and today\'s boosted creature.', 'commit' => '725f5237, db9426b4, eefda05f, c7dcfd43', 'test' => 'feasibility run 42/42 (login_layout, login_hints, login_boosted), p4_client_calendar'],

	// sources: LAUNCH-PLAN Phase 4 row "Finding: NPC keywords on the game screen"; PATCHES "What NPCs say, on the game screen"
	'npc-keywords-on-screen' => ['area' => 'Client', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'In the Lunaris Client, NPC lines over their heads show their keywords properly, and none are lost.', 'commit' => '3d117b92', 'test' => 'p4_npc_screen_text'],

	// sources: LAUNCH-PLAN Phase 4 row "Client improvements" (eleven OTClient fixes); PATCHES "Fixes OTClient made after its 4.1 release"
	'otclient-fixes' => ['area' => 'Client', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'Eleven Lunaris Client fixes from newer OTClient code, among them market offer amounts and the inventory at login.', 'commit' => '9e839265', 'test' => 'feasibility run 42/42 (a real market offer of 19 pieces)'],

	// sources: the wheel chat's feat(wheel)/fix(wheel) commits of 2026-10-03 (D52-D56; eec1ee84 to 7494a1e8, then the quality pass to 1dfa6b53), the downloads rebuilt in 393597cb (Android version code 4); wheel chat's message 2026-10-03
	'wheel-of-destiny' => ['area' => 'Client', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-03', 'text' => 'The Lunaris Client has its own Wheel of Destiny, Gem Atelier and Fragment Workshop.', 'commit' => '7494a1e8, 1dfa6b53, 393597cb', 'test' => 'wheel suite client 52/52, server 29/29; feasibility run 42/42; p4_downloads_page 30/30; p4_android_apk.ps1 31/31 (both files)'],

	// sources: D58 (five heroes, one of each vocation, the moon, a werewolf, the castle; logo C, the epic gold; warm embers); 24a4abd2 (also the window and Android moon icons)
	'login-painting' => ['area' => 'Client', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-03', 'text' => 'A new Lunaris Client login painting: a hero of each vocation facing a werewolf, our gold logo and new moon icons.', 'commit' => '24a4abd2, 393597cb', 'test' => 'feasibility run 42/42; p4_android_apk.ps1 31/31 (both files)'],

	// sources: LAUNCH-PLAN Phase 3 rows "#1 Login server: calendar dates", "Client zip shipped this PC's client data", "#2 additions" (Hint panel, players online + Compendium); PATCHES login server rows, "The client's Hint panel"
	'standard-client-login' => ['area' => 'Client', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Standard Client login screen: players online, our news, our tips, and our events on their right days.', 'commit' => '2e3539cc, 6c39a91a, 2692671a, c524082e', 'test' => 'p3_login_screen.php, p3_client_hints.php, p3_event_calendar.ps1'],

	// ===================================================================== Website

	// sources: LAUNCH-PLAN Phase 5 rows "Theme A, CipSoft art out, phone layer", "Website polish" (D49, D51)
	'website-theme' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-02', 'text' => 'A new website look: our own moonlit night scene, gold frames, and pages that work on phones.', 'commit' => 'bc89aa9d, 5065104e, 1d788585, 01b34f0e', 'test' => 'page-check.ps1 at 1280/375 px, web-crawl-test.ps1 (150 pages, 0 problems)'],

	// sources: LAUNCH-PLAN Phase 5 row "Website polish" (character page); D50; PATCHES "The character page"
	'character-page' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-02', 'text' => 'Character pages show the outfit on its mount, the equipment, and the outfits and mounts earned.', 'commit' => '05d79be4, 191124a6', 'test' => 'p5_character_page.php'],

	// sources: LAUNCH-PLAN Phase 2 row "VIP and Loyalty v2" (D78, step 3); PATCHES "The VIP & Loyalty page"
	'vip-loyalty-page' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-05', 'text' => 'The VIP & Loyalty page in the Shop and the Library: every VIP perk, the 11 loyalty titles and your own points; character pages show the loyalty title.', 'commit' => 'd205ea77', 'test' => 'p5_vip_loyalty_page.php (39 checks)'],

	// sources: D50 (three switches, 2026-10-03); session log 2026-10-03 website polish follow-up
	'character-privacy' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-03', 'text' => 'Hide your character\'s equipment, outfits or mounts from others, each with its own switch.', 'commit' => '05d79be4, 75e30229', 'test' => 'p5_character_page.php (40 checks)'],

	// sources: LAUNCH-PLAN pre-phase row "Creature pages"; Phase 5 rows "Every creature pictured (Brain Head)", "Creature list a page at a time; every creature animated"
	'creature-pages' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-02', 'text' => 'Creature pages for all 1,329 creatures: animated, with loot, elements and where to find them.', 'commit' => 'e6b3f272, d82682dd, 3f35474b', 'test' => 'pp5_creature_pages.php'],

	// sources: LAUNCH-PLAN Phase 5 row "Outfit and mount pictures hosted by us, animated" (D-W13)
	'animated-outfits' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-02', 'text' => 'Outfit and mount pictures are animated and drawn by our own site, with no requests to other sites.', 'commit' => '99c2dec0', 'test' => 'p5_security.php, p3_highscores_page.php, page-check.ps1 (0 outside requests)'],

	// sources: LAUNCH-PLAN Phase 3 row "#2 What's on today" (Event Schedule page); PATCHES "The Event Schedule on the website"
	'event-schedule-page' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-09-29', 'text' => 'Event Schedule page: the month\'s events, what is coming up, today\'s boosts and the weekly raids.', 'commit' => 'd21c79b4', 'test' => 'p3_events_page.php'],

	// sources: LAUNCH-PLAN Phase 4 row "Website Downloads page"; PATCHES Downloads rows
	'downloads-page' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-01', 'text' => 'Downloads page: both PC clients, with their sizes and checksums.', 'commit' => 'cede8d3b, 570917f4', 'test' => 'p4_downloads_page.php'],

	// sources: website chat 2 Part 2 (D-W16); PATCHES "Support, the FAQ and Our Team"
	'support-page' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-03', 'text' => 'Support page: who helps with what, how to reach us, and answers to common questions with a search box.', 'commit' => '75ecd8f3', 'test' => 'p5_support_page.php, p5_contact_info.php'],

	// sources: website chat 2 Part 2 (D-W16); PATCHES "Support, the FAQ and Our Team"
	'our-team' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-03', 'text' => 'Our Team shows what each staff role does, the languages they speak, and which helpers are online now.', 'commit' => '75ecd8f3', 'test' => 'p5_support_page.php'],

	// sources: website chat 2 Part 5 (D-W17); PATCHES "Server Info on a phone"
	'server-info-phone' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-03', 'text' => 'Server Info on a phone: every section folds to its title, and a list jumps straight to any of them.', 'commit' => '7b5c7859', 'test' => 'p5_server_info_page.php'],

	// sources: website chat 2 Part 4 (D-W19); PATCHES "Terms v2, Refunds v2, Privacy v3, Where Your Money Goes v2"
	'trust-pages-plain' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-03', 'text' => 'Terms, Refunds and Privacy in plain words, every promise checked against how the game really works.', 'commit' => '471987c9', 'test' => 'p5_trust_pages.php'],

	// sources: LAUNCH-PLAN Phase 5 row "Landing page and Server Info (Part 5)"
	'server-info-and-landing' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-02', 'text' => 'Server Info shows every rate and rule in one place, and the home page counts down to the launch.', 'commit' => 'b20a4a4d, 4f7f4d69', 'test' => 'p5_server_info_page.php, p5_landing_page.php'],

	// sources: LAUNCH-PLAN Phase 5 row "Website wording review" (deploy/WEBSITE-WORDING-REVIEW.md, every Recommended item)
	'website-wording' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-04', 'text' => 'Clearer words on every page and e-mail: messages that say what to do, one date style with US Eastern, and buttons that say what they do.', 'commit' => 'a205009d, 3da5568a, d620d097, 9a8d2095, a65b7cad, 18ca25b4, 27a43bbf, 3008346f, 9ab5004e, 446237f8, f32faf72, 077e6992, df03e720', 'test' => 'the website test set (p3_*, p4_*, p5_*), page-check.ps1 at 1280/375 px, web-crawl-test.ps1'],

	// sources: LAUNCH-PLAN Phase 5 row "Names: Suggest a Name, staff and vulgar names, taken names" (owner, 2026-10-04)
	'suggest-a-name' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-04', 'text' => 'Suggest a Name: one click gives a Tibia-style name idea when you make a character, already checked and free to take.', 'commit' => 'ad9065ff', 'test' => 'p5_name_ideas.php'],

	// sources: the same row
	'name-rules' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-04', 'text' => 'Names that look like staff (GM, God, Admin ...) or are vulgar can\'t be picked, and a taken name or e-mail is now said plainly.', 'commit' => 'ad9065ff', 'test' => 'p5_name_rules.php'],

	// sources: LAUNCH-PLAN Phase 5 row "Names: the thorough check and true to Tibia" (D76, owner 2026-10-04)
	'name-rules-tibia' => ['area' => 'Website', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-04', 'text' => 'Character names follow Tibia\'s rules: up to 29 characters and 3 words, and the Server Rules list every kind of name that isn\'t allowed.', 'commit' => 'b8a5a82a', 'test' => 'p5_name_rules.php, p5_name_corpus.php, p5_rules_page.php'],

	// ===================================================================== Store and VIP

	// sources: LAUNCH-PLAN Phase 5 row "In-game name rules" (D77, owner 2026-10-04)
	'name-rules-game' => ['area' => 'Store and VIP', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-04', 'text' => 'The Store\'s Name Change and hireling names follow the website\'s name rules, and a changed name stays reserved for 90 days.', 'commit' => 'e3d9f6d3', 'test' => 'p2_name_rules_store.ps1, p5_name_rules_game.php'],

	// sources: LAUNCH-PLAN Phase 2 row "VIP and Loyalty v2" (D78, step 4); PATCHES "Our own engine build" g01-g05, "VIP and Loyalty v2 step 4, the Lua half"
	'vip-perks-engine' => ['area' => 'Store and VIP', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-05', 'text' => 'VIP also gives +8% weapon proficiency, 20% shorter Gift of Life and Avatar cooldowns, imbuements paused in protection zones, and first place in the login queue.', 'commit' => 'f3f5a16b, 660009e6', 'test' => 'p2_vip_engine.ps1, p2_vip_engine_queue.ps1, p5_vip_loyalty_page.php'],

	// sources: LAUNCH-PLAN Phase 2 row "VIP and Loyalty v2" (D78, step 2); PATCHES "The VIP perks built in Lua"
	'vip-perks-lua' => ['area' => 'Store and VIP', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-05', 'text' => 'VIP also gives +2.5% critical hit chance, 25% more damage from your familiar, and Full Protection at Henricus: all seven blessings, without the surcharge.', 'commit' => '04039044', 'test' => 'p2_vip_perks.ps1'],

	// sources: LAUNCH-PLAN Phase 2 rows "VIP config + Lua perks", "VIP reaches online characters"; D12; PATCHES "LunarisOT VIP", tibiaot_vip_sync row
	'vip' => ['area' => 'Store and VIP', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'VIP gives +10% experience, faster exercise, regeneration, an outfit and 3 Pegasus mounts, and starts within 2 minutes.', 'commit' => 'c6b69bfd, 966de8c2', 'test' => 'p2_vip.ps1, p2_payments.ps1'],

	// sources: LAUNCH-PLAN Phase 2 row "Coins pipeline plugin"; D14, D15
	'buy-lunari' => ['area' => 'Store and VIP', 'type' => 'added', 'where' => 'website', 'date' => '2026-09-28', 'text' => 'Buy Lunari, our store coins, on the website by card or PayPal, with a receipt on the site.', 'commit' => '2d049496', 'test' => 'p2_payments.ps1'],

	// sources: LAUNCH-PLAN Phase 2 row "Owner playtest: website Lunari not spendable in the in-game store"; PATCHES "Store offers take any Tibia Coins", tibiaot_store_balance row
	'lunari-in-store' => ['area' => 'Store and VIP', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Website Lunari work in the in-game store and show up there within 20 seconds, even with the store open.', 'commit' => '6990e635, 71db604b', 'test' => 'p2_store_balance.php, p2_store_coins, p2_store.ps1'],

	// sources: LAUNCH-PLAN Phase 2 row "Launch supporter packs + first-login delivery"; D17
	'founder-packs' => ['area' => 'Store and VIP', 'type' => 'added', 'where' => 'website', 'date' => '2026-09-28', 'text' => 'Founder Packs: three moon packs sold only until the launch, delivered at your first login after it.', 'commit' => 'eee93881', 'test' => 'p2_payments.ps1 (Founder delivery 11/11), p2_founder'],

	// sources: LAUNCH-PLAN Phase 2 row "Store audit ... + buy-every-offer test"; PATCHES store rows (mounts, Trophy Hunter, Blood/Heart, Ultimate Health Keg, Exercise Wraps)
	'store-fixes' => ['area' => 'Store and VIP', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Store: six mounts, the Trophy Hunter outfit, two blessings, a keg and the exercise wraps now give what they say.', 'commit' => '740447df, f748db3c, 05c78223, 7788d0df, c5586a68', 'test' => 'p2_store.ps1, store-catalog-check.ps1'],

	// sources: LAUNCH-PLAN Phase 3 row "D28 store cosmetics"; D28
	'store-new-cosmetics' => ['area' => 'Store and VIP', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'New in the store: the Blade Dancer, Beekeeper and Martial Artist outfits, and the Gorgon Hydra and Bumblebee mounts.', 'commit' => '4cf0dd7e', 'test' => 'p2_store (39/39), store-catalog-check.ps1'],

	// sources: D11, D13; PATCHES store rows (Tournament category, Death Redemption removed, Twist of Fate greyed out)
	'store-removed' => ['area' => 'Store and VIP', 'type' => 'removed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Gone from the store: the Tournament category and Death Redemption, which did nothing; Twist of Fate is grayed out.', 'commit' => '46724eba, 05c78223, 501261bb', 'test' => 'p2_store.ps1, store-catalog-check.ps1'],

	// ===================================================================== Rankings

	// sources: LAUNCH-PLAN Phase 3 rows "#11 Highscores ...", "#5 Moon Hunts on the website" (19th list); D26
	'highscores-lists' => ['area' => 'Rankings', 'type' => 'added', 'where' => 'website', 'date' => '2026-09-30', 'text' => 'Highscores with 19 lists, from Achievement Points to Moon Marks: 50 a page, up to the top 1,000.', 'commit' => '62794a59, bd7dadb5', 'test' => 'p3_highscores_page.php (38 checks, 19 lists)'],

	// sources: same #11 row (owner: no ties; staff Samples hidden); D26
	'highscores-own-places' => ['area' => 'Rankings', 'type' => 'changed', 'where' => 'website', 'date' => '2026-09-30', 'text' => 'Every character has its own place: with equal points the older character ranks higher, and staff are never listed.', 'commit' => '62794a59', 'test' => 'p3_highscores_page.php, p3_client_highscores.php'],

	// sources: LAUNCH-PLAN Phase 3 row "#6 Hall of Fame: recording in the game"; D25
	'hall-of-fame' => ['area' => 'Rankings', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'Hall of Fame: the first to reach a level, a skill mark or a boss kill is announced to everyone.', 'commit' => '05c86e24', 'test' => 'p3_hof_record'],

	// sources: LAUNCH-PLAN Phase 3 row "#6 Hall of Fame: website, character page"
	'hall-of-fame-page' => ['area' => 'Rankings', 'type' => 'added', 'where' => 'website', 'date' => '2026-09-30', 'text' => 'Hall of Fame page: every first, the first teams to beat each boss, and the ten classic quests.', 'commit' => 'b02e80fc', 'test' => 'p3_halloffame_page.php'],

	// sources: LAUNCH-PLAN Phase 3 row "#5 Moon Hunts on the website" (owner feedback rebuild); D27 ranks
	'moon-hunts-ranks' => ['area' => 'Rankings', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-01', 'text' => 'Moon Hunts page: hunter ranks from Wanderer to Lunar Legend, Orion\'s shop and every hunt pictured.', 'commit' => 'bd7dadb5, 4c432985', 'test' => 'p3_moon_hunts_page.php'],

	// ===================================================================== Fair Play

	// sources: LAUNCH-PLAN Phase 3 row "#9 !report <name>, <reason>"; Phase 4 row "Client improvements" (Report Player); PATCHES "Report Player"
	'report-a-player' => ['area' => 'Fair Play', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-02', 'text' => 'Report a player in the game with !report name, reason, or right-click Report Player in the Lunaris Client.', 'commit' => 'ad7ea48e, db9426b4', 'test' => 'p3_antibot_report, feasibility check report_player'],

	// sources: LAUNCH-PLAN Phase 3 row "#9 /botcheck + !here (GM presence check)"; D22
	'team-checks' => ['area' => 'Fair Play', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'Team checks: if asked on screen, say !here within 5 minutes. No pop-up window interrupts your hunt.', 'commit' => 'f5e0422a', 'test' => 'p3_antibot_botcheck'],

	// sources: LAUNCH-PLAN Phase 3 rows "#9 Hunting tracker + flags", "D23 IP watch"; D22, D23
	'bot-flags-no-kicks' => ['area' => 'Fair Play', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-30', 'text' => 'Very long hunts and many characters on one connection only alert our team to look; nobody is kicked by a machine.', 'commit' => '2de7d888, 373ac253', 'test' => 'p3_antibot_hunting, p3_antibot_multiclient'],

	// sources: LAUNCH-PLAN Phase 2 row "Trust pages" (D18); session log 2026-10-03 "Server Rules v2"
	'server-rules' => ['area' => 'Fair Play', 'type' => 'changed', 'where' => 'website', 'date' => '2026-10-03', 'text' => 'Server Rules in plain words: at most 2 characters online, what the Helper may do, and how to report.', 'commit' => '2c5e5626, 4447aec1', 'test' => 'p5_rules_page.php (24 checks)'],

	// ===================================================================== World

	// sources: PATCHES "Our own engine build" g06 (tracker findings (31), (32); decided for the owner while delegated, to confirm)
	'loyalty-texts' => ['area' => 'World', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-05', 'text' => 'The Tibia Loyalist badges come in their right order, and looking at yourself says "an" before a title like Eclipse Sage.', 'commit' => 'f3f5a16b', 'test' => 'p2_vip_engine_badges.ps1, p2_vip_engine.ps1'],

	// sources: LAUNCH-PLAN Phase 1 row "World type"; D2; PATCHES worldType row
	'optional-pvp' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'LunarisOT is an Optional PvP world: no player killing outside the arenas, and no skulls.', 'commit' => '6a5bcfbf', 'test' => 'p1_world_type'],

	// sources: LAUNCH-PLAN Phase 1 row "stages.lua exp/skill/magic"; D3; PATCHES data/stages.lua row
	'rate-stages' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Experience in stages: x50 up to level 8, x80 to level 50, then slower by level, down to x1 from level 1,401.', 'commit' => '92c1207f', 'test' => 'p1_stages'],

	// sources: LAUNCH-PLAN Phase 1 row "Premium (freePremium)"; D5, D10; PATCHES freePremium row, login server row
	'everyone-premium' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Every account is premium for free: boats, carpets, spells, promotion and the bigger depot.', 'commit' => 'bc76efe3, f68d91a4', 'test' => 'p1_premium.ps1, login-premium-check.ps1'],

	// sources: LAUNCH-PLAN Phase 2 row "VIP and Loyalty v2" (D78, step 1); PATCHES loyalty rows. It replaced 'loyalty' (7 points
	// a day, 2026-09-28, 06cdf8c3), whose row the bootstrap hides
	'loyalty-v2' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-04', 'text' => 'Loyalty: 1 point for every 30 days of account age and 1 more for every 30 days of VIP bought, with 11 titles of our own up to +50% on all skills.', 'commit' => 'fe13b680, c8a2d4fb', 'test' => 'p2_loyalty_v2.ps1'],

	// sources: LAUNCH-PLAN Phase 1 row "Stamina regen keys"; PATCHES staminaPz row
	'stamina' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Stamina refills online in protection zones too, 1.5 times as fast as in the real game\'s resting areas.', 'commit' => '0230de59', 'test' => 'p1_stamina.ps1'],

	// sources: LAUNCH-PLAN Phase 1 rows "Starting experience ...", "Free blessings to level 50"; PATCHES tibiaot_welcome row, adventurersBlessingLevel row
	'new-characters' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'New characters start at level 8 with gear, free blessings up to level 50 and a welcome window.', 'commit' => '2e0832d9, 1bfbafe1, cfbf29b4', 'test' => 'p1_welcome, p1_blessings.ps1'],

	// sources: LAUNCH-PLAN Phase 1 row "Party bonus"; PATCHES party.lua row
	'party-bonus' => ['area' => 'World', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Party shared experience bonus fixed: +20% up to +100%, by how many vocations hunt together.', 'commit' => '00dc1d3f', 'test' => 'p1_party_bonus'],

	// sources: LAUNCH-PLAN Phase 1 rows "Player commands", "QoL: autoloot ..."; PATCHES server_info/commands row, autoLoot row
	'player-commands' => ['area' => 'World', 'type' => 'added', 'where' => 'server', 'date' => '2026-09-28', 'text' => '!serverinfo lists every rate, !commands every command, and !autoloot on loots your kills for you.', 'commit' => '8b91f1eb, 5cd1275e, 99bd2f29', 'test' => 'p1_commands, p1_qol'],

	// sources: LAUNCH-PLAN Phase 2 row "Owner playtest: website Lunari ..." (D19 part, 0a70df5); D19; PATCHES "The Store inbox weighs nothing"
	'store-inbox-weight' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Your Store inbox weighs nothing; items weigh as usual once you take them out.', 'commit' => '0a70df53', 'test' => 'p2_store_inbox_weight, p2_store.ps1'],

	// sources: LAUNCH-PLAN chat 5 row "A1" (hint d52728ec); D35; PATCHES "A player who can't cast because it shares a square is told why"
	'shared-square-hint' => ['area' => 'World', 'type' => 'added', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'If you share a square with someone, you are told that spells won\'t work there and to step aside.', 'commit' => 'd52728ec', 'test' => 'a1_stack_hint'],

	// sources: LAUNCH-PLAN Phase 3 row "#3 Tuning built-in systems" (A, B, C); PATCHES preyRerollPricePerLevel row, "Daily boosted creature and boss picked like real Tibia"
	'prey-and-boosts' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Prey rerolls cost 150 gold per level; the boosted creature and boss never repeat within 30 days.', 'commit' => '870609a4, 140f801d', 'test' => 'p3_daily_boosts.ps1 (with p3_prey_price)'],

	// sources: LAUNCH-PLAN Phase 2 row "Owner playtest fixes: skills per vocation, daily reward"; PATCHES vocations.xml row
	'vocation-skills' => ['area' => 'World', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Elite Knights no longer train distance like paladins, and monks\' skill rates and regeneration are fixed.', 'commit' => '47f881d8', 'test' => 'p2_skills'],

	// sources: AUDIT-REPORT MAP-002 (#12), MAP-012 (#62), MAP-011 (#61)
	'map-fixes' => ['area' => 'World', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-09-28', 'text' => 'Marina\'s turtle swims to the Laguna Islands, Kazordoon\'s second lift works, and gold converters work in backpacks.', 'commit' => 'c0e75c4a, 60577cec, 3c521a89', 'test' => 'map002_laguna_turtle, map012_kazordoon_lift, map011_gold_converter'],

	// sources: LAUNCH-PLAN Phase 2 row "Bank commands: negative/fractional amounts"; Phase 6 row "Findings: command bugs" (1)-(2)
	'bank-and-bless' => ['area' => 'World', 'type' => 'fixed', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Bank commands refuse wrong amounts and say what really happened; !bless gives every blessing it charges for.', 'commit' => '82da4e26, 46709959, 922ca983', 'test' => 'p2_bank, cmd2_bank_answers, cmd1_bless'],

	// sources: LAUNCH-PLAN chat 5 row "Part D: livestream"; Phase 7 row "Livestream feature"; D38; PATCHES livestreamExperienceMultiplier row, "Livestreams work with the 15.11 client and the Lunaris Client"
	'livestreams' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-01', 'text' => 'Livestreams from level 200: viewers watch with the streamer\'s client, and streaming without a password gives +5% experience.', 'commit' => 'fdbdd3a0', 'test' => 'd3_livestream.ps1, p1_commands'],

	// sources: D96 (owner, 2026-10-07; the website and boosts chat, part B)
	'hide-skills' => ['area' => 'Website', 'type' => 'added', 'where' => 'website', 'date' => '2026-10-07', 'text' => 'Account Management: Hide Skills keeps your characters\' skills and magic level off their pages. The highscores still list them.', 'commit' => '175d80e1', 'test' => 'p5_character_page.php'],

	// sources: D97 (owner, 2026-10-07; the website and boosts chat, part C)
	'boosted-attacks' => ['area' => 'World', 'type' => 'changed', 'where' => 'server', 'date' => '2026-10-07', 'text' => 'The daily boosted creature always fights back: never a horse, a sheep or a deer. It changes only at the server save.', 'commit' => '1b795f58', 'test' => 'p3_daily_boosts.ps1'],

];

/*
 * Left out, and why (2026-10-03):
 *
 * Not done yet (tracker row todo / in progress / owner to-do):
 * - Our own Canary build with the wheel's engine fixes (wheel chat, D54/D55): a line when it runs on the live server
 *   (Phase 6). (The Wheel of Destiny in the Lunaris Client and the new login painting are listed since 2026-10-03, when
 *   the downloads were rebuilt.)
 * - The Changelog's own entries (this draft), Duelling Arenas, Narai's quiz lines, the Isle of Destiny route and
 *   vocation (N4), Nimmersatt's Breeding Ground (its Moon Hunt stays closed), Lower Ingol's deeper floors, Kilmaresh
 *   Saideh's part, The Curse Spreads, health/mana regeneration only in resting areas (D45, engine), house bid rules
 *   (engine), mail (domain + SMTP), crypto payments and Apple Pay (off at launch), card network marks, the Discord
 *   server (the bridge is built and mock-tested, p5_discord_bridge.php, but players see nothing until the owner builds
 *   the server), Phase 6-8.
 * - Audit items not fixed: MAP-003 (Roshamuul stairs), Q2-027 (fourth Yalahar chest), Q1-030 (Zarcorix), Q1-020
 *   (Deeplings chain); partial ones only as far as fixed (MAP-015 Oskayaat is a workaround, Q1-016 bosstiary credit,
 *   Q1-024 placeholder texts, Q3-021 Lokathmor/Ghulosh mechanics, NPC-015 Divine Dazzle).
 * - D30 creature health/experience vs TibiaWiki: kept as is (decision, nothing changed).
 *
 * No named test or no commit:
 * - Pre-audit changes in the baseline commit 2b3cd7b6 (Morshabaal's Revenge, item articles, Christmas tokens removed,
 *   the Canary main port, boss room centres, raid zones, ...): PATCHES says "verified by scripted tests", but no test
 *   file exists in that commit and the history starts there.
 * - Spyrat and Cults of Tibia pillar looks in the game (679c74dc): the tracker's test (pp5_creature_pages) checks the
 *   website pictures; the game side is "in the game from Canary's next start", not tested in game.
 *
 * Staff only (players see nothing):
 * - Admin > Anti-Bot, Admin > Economy, Admin > Payments, Admin > Hall of Fame (void/restore), the economy snapshot,
 *   alerts and transfer log, /economy, /moonhunts, the GM login line, /botcheck's GM side, the staff command fixes
 *   (A5), the GM handbook, the payment webhook hardening (S3-S5, S11-S13), nginx/CSP/headers, test tooling.
 * - Inflict Wound's typo (f46f8b38): no change in play (PATCHES).
 *
 * Done and tested, left out only to keep the list short (most are inside the 126 count or minor):
 * - Other audit fixes: Soul War Ebb and Flow, Soulpit and mirror errors, Primal Menace cooldown, Svargrond Arena deaths,
 *   Dawnport's Lizard God, Mazzinor, Queen of the Banshees' seals, Asura portals, Their Master's Voice, the warzone
 *   crystals, Cults of Tibia and Bigfoot's Burden quest logs, MON-012/013/014/021 bestiary/bosstiary/achievements,
 *   MON-018/019 boss and creature values, corpses (MAP-009, MON-020), rented horses (MAP-004), store furniture
 *   rotation (MAP-005), NPC keywords and "no" answers (NPC-018/020), temple blessing replies (NPC-019), the Librarian
 *   and Giri/Siflind loopholes (NPC-005/006), bank NPC numbers (NPC-010), the bounty talisman (NPC-003).
 * - Daniel Steelsoul's 42 topics, Domizian's look, the Lion's Rock stump, Peter's gate, the guild-hall greetings, the
 *   Blind Orc, the elves' farewell, the teachers' level lists (inside spells-with-level), Illuminator for men, the level
 *   8/9 stat guard, the daily reward rollover, upstream #4034/#4133, XP Boost price and hireling windows, name change
 *   rule, removed VIP/Founder outfits coming back, character signatures off, website security pass and robot check,
 *   the Bans list's privacy, the Livestreams, Spells, Houses and Moon Hunts page details, the Highscores podium,
 *   Cyclopedia > Character and developer tools in the Lunaris Client, wider choice windows.
 */
