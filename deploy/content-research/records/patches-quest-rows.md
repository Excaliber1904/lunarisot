# PATCHES.md: quest-related rows

Source: `C:\Users\svega\TibiaOT\deploy\PATCHES.md`, read 2026-10-04 (672 lines, 636 non-empty). Read only, nothing changed.

## How rows are identified

PATCHES.md is a set of Markdown tables, one row per change. Only one table has its own ids.

- **"Canary (game server)" file table** (L15-L50): no id. Rows are cited as `L<n>`.
- **"Fixes from the datapack audit"** (L58-L187): the "Finding" column (`Q1-001`, `MAP-006`, `MON-010`, `NPC-017`...). Rows are cited as `<Finding> (L<n>)`. Every row there names a test in `deploy/tests/`, so its status is "built + tested".
- **"Our own engine build"** (L228-L321): diff file names (`c09-monk-quest-everyone.diff`), cited with `L<n>`.
- **"Launch changes"** (L334-L459, settings table L334-L346 and file table L350-L459): no id. Rows are cited as `L<n>`.
- **Login server / MyAAC / Lunaris Client / Maintenance tools** (L469-L672): no id. Rows are cited as `L<n>` plus the section.

Status notes:
- **built + tested**: the row names a test or suite.
- **built**: no test is named in the row.
- Words like **to confirm**, **open**, **N4** or **not built** are quoted from the row itself.

---

## Generic / system-level

### Quest reward chests (chest system)
- MAP-006 (L96) | `data-otservbr-global/startup/tables/chest.lua`, `data-otservbr-global/scripts/actions/system/quest_reward_common.lua` | **Chest system.** Three Bounac chests (aid 2000, uid 5000-5002) were taken over by the reward-chest script, whose entries 5000-5002 were the Deeper Fibula, Panpipe and Dawnport key chests. Those chests handed out the keys (players skipped those quests) and never their own contents. The key chests now use uids 5025-5027 (same storages), and 5000-5002 are left to the aid-2000 script. | built + tested (`map006_bounac_chests`, `map006_ingame_setup`/`_check`)
- MAP-007 (L112) | `data-otservbr-global/startup/tables/chest.lua` | **Chest table.** Two chest entries shared their key with the next one: [6117] Captain Iglues' treasure / Combat Knife, and [6121] the two Minotaur Hell chests in Rookgaard. So the first chest of each pair stayed an empty container. They now have their own uids (5028, 5029). | built + tested (`map007_duplicate_chests`)
- MAP-008 (L113) | `data-otservbr-global/scripts/actions/system/quest_reward_common.lua` | **Chest refill.** Falcon Bastion's six treasure chests should refill every 24 hours, but the script only knew "looted" (storage 1). For chests with a refill time, the storage now holds the time they can be opened again. Also fixed: a KV-variant typo (refill time saved under "params.questName"). | built + tested (`map008_falcon_chests`)

### Storage system / quest storages
- L41 (Canary file table, "Storage keys") | `storages.lua` and the scripts below | 112 references to storage keys that do not exist (found by `tools/storage-check.php`). A nil key reads and writes key 0, so unrelated quests overwrote each other. Upstream fixed 25. The rest:
  - Kilmaresh first mission: `First.Access/JamesfrancisTask/Mission`, 43 references, new keys 46927-46929.
  - Faceless Bane spawn reset: `GlobalStorage.TheDreamCourts`, new keys 65100-65102.
  - Hero of Rathleton: a machines flag; teleports checked global keys while the Strange Pipes set player keys; Maxxen's chest Fast Way codes, new key 50411.
  - Bigfoot's Burden beer errand (43904), Wyda's blood herb (30092), Ferumbras' Ascension habitat resets.
  - Dream Courts key typos: `IzcandarOutfit`, `PlagueRootTimer`, `RoseBush`.
  - Ice Islands (Duncan), druid outfit start (Ceiron), Menesto (repeated his intro forever).
  - Postman travel discount (rank 3), golden outfit display.
  | built (Canary startup duplicate check passes)
- L659 (Maintenance tools) | `tools/storage-check.php` | Tool: every `Storage.*` / `GlobalStorage.*` reference in the datapack must exist (a missing key silently uses key 0). Must report 0. | tool
- L430 (Launch changes, "Broken staff commands fixed", A5) | `data/scripts/talkactions/god/manage_storage.lua`, `add_mount.lua`, `add_addon.lua` (+ zones, vip, inbox, attributes, goto_house, spy, `soul_war_mechanics.lua`) | Storage tooling: `/getstorage` and `/setstorage` take a storage's path in the scripts (e.g. `Storage.Quest.U8_2.TheInquisitionQuest.WalterGuard`; v3.6.1 has no storage names). `/addmount all` stopped at id 231; `/addaddon all` used a fixed list missing 10 outfits. Both now read `mounts.xml`/`outfits.xml`. The Soul War part is listed under Soul War. | built + tested (`a5_broken_commands`)

### Quest log / quest tracking (quests.lua catalog)
- L24 (Canary file table, "Ported from Canary main") | Verbatim from upstream:
  - libs: `data/libs/functions/quests.lua`, `data-otservbr-global/lib/core/storages.lua`, `lib/quests/soul_war.lua`
  - quest scripts: `barbarian_test/action_mead.lua`, `others/actions_holy_water.lua`, `the_dream_courts_quest/actions_bookOnTable.lua`, `the_rookie_guard/mission12_into_fortress.lua`, `the_way_of_the_monk/shrines.lua`
  - monsters: `monster/quests/the_secret_library/bosses/grand_master_oberon.lua`
  - all 1,033 changed `npc/*.lua`
  | Upstream fixes:
  - Spike Tasks fame points used a storage path that does not exist.
  - Way of the Monk shrines "Empathy"/"Power" were on the wrong floor (quest blocked at the 5th shrine).
  - Barbarian Test mead.
  - Inquisition holy water hit 147 unrelated marked objects and could permanently reset the questline.
  - Dream Courts storage typo; Rookie Guard barrier nil guard; Soul War bag chance nil guard; Oberon's loot name; the starving wolf trap.
  - Quest NPC fixes: Henricus, Storkus, Sister of Jack, djinns, Brengus, Gerimor, Simon, Augustin, Zoltan, Mortimer.
  - **Not ported:** task board and quest-tracker packet formats (they need the newer engine or the 15.25 client).
  | built (ported)
- L393 (Launch changes, Hall of Fame) | `data/libs/systems/hall_of_fame.lua` (new), `data/scripts/eventcallbacks/player/tibiaot_hall_of_fame_storage.lua` (new), `.../monster/tibiaot_hall_of_fame_boss.lua` (new), `data/scripts/systems/reward_chest.lua` (one call), others | Hall of Fame records quest completion firsts from a storage-update callback:
  - The ten classic quests at their last step: Annihilator reward, Demon Oak defeated, Pits of Inferno reward, Inquisition Mission 7, Yalahar Mission 10, Wrath of the Emperor Mission 12, Children of the Revolution Mission 5, New Frontier Mission 10, Grand Postman, Svargrond Arena won on Warlord. Each one was checked in this datapack's scripts.
  - Grizzly Adams' Elite Hunter rank.
  - Every Bosstiary boss's first 3 kills: reward-chest bosses by participant list; the 28 without a chest (the Inquisition's seven, the pharaohs, Feroxa...) by damage.
  | built + tested (`p3_hof_record` 27 checks)
- L483 (MyAAC) | `plugins/lunaris-rankings/lib/HallOfFame.php`, `pages/halloffame.php`, `hooks/character.php`, `plugins/lunaris-gm/admin-pages/halloffame.php` | Website Hall of Fame: a "Quests and Hunting" box (all ten quests, "Nobody yet") and a Bosses box (Nemesis/Archfoe/Bane, first teams). | built + tested (`p3_halloffame_page.php` 31 checks)
- L106 ("Q1-012 verifier note") | `data/libs/functions/party.lua` | `Participants(player, true)` gives quest and task kill credit (`onDeathForParty`). It tested a misspelt variable, so every party member got credit even without shared experience. It now requires active shared experience. | built + tested (`lib_party_participants`)

### Boss / reward system (shared by many quest bosses)
- L21 (Canary file table) | `data/scripts/systems/reward_chest.lua` (one condition) | The boosted-boss loot bonus matched bosses by name, so a boss killed in another form missed it (Unarmored Voidborn, Goshnar's Megalomania colours, Enraged/Furious Morshabaal). It now also matches by bosstiary race id. Also hooks `AncientFeud.addBossItem` after each participant's roll (An Ancient Feud), plus the Hall of Fame call. | built + tested
- L44 (Canary file table, "Boss spawn functions") | `monster/quests/primal_ordeal_quest/the_primal_menace.lua`, `soul_war/goshnar's_megalomania_purple.lua`, `goshnars_cruelty.lua`, `goshnars_greed.lua`, `goshnars_hatred.lua`, `the_dream_courts/bosses/faceless_bane.lua`, `the_secret_library/bosses/grand_master_oberon.lua` | `mType:register()` replaced each boss's own `mType.onSpawn`, so none of these ever ran:
  - The Primal Menace's `initialize()`.
  - Goshnar's Greed starting immune (5 Greedbeast kills = 45 s vulnerable); Hatred/Cruelty/Megalomania state resets.
  - Oberon's insult storages.
  - Faceless Bane's reset (now also resets the tile counter that ends its immunity).
  The functions now come after `register()` and enable the reward chest themselves. | built
- MON-003 (L176) | `data/scripts/lib/register_monster_type.lua` | The `name` parser and the `rewardBoss` parser each installed a spawn callback, and `pairs()` order decided which one was kept. So a reward boss could spawn without a reward chest (Eradicator2, Feroxa5, The Rootkraken). There is now one callback that does both. | built + tested (`mon003_reward_spawn`)
- MON-004 (L119) | `data/libs/functions/monster.lua` | `Monster.setReward(true)` emptied the participant list on every `onAppear`. Affected 15 bosses: Bakragore, Chagorz, Ichgahal, Murcion, Vemiath, Mitmah Vanguard, Arbaziloth, the Grave Danger bosses, Timira, Dreadful Disruptor, Dragon Hoard. Players lost rewards; healing and damage taken were reset. The list is now kept. | built + tested (`mon004_reward_participants`)
- MON-005 (L120) | `data/libs/functions/container.lua` | `Container:addRewardBossItems` cut stackable rewards above 100 (e.g. Bakragore's crystal coins). They are now added in stacks. | built + tested (`mon005_reward_stacks`)
- L372 (Launch changes, daily boosts) | `data/libs/systems/daily_boosts.lua` (new), `data/scripts/globalevents/tibiaot_daily_boosts.lua` (new), `global_server_save.lua` | The daily boosted boss is an archfoe not boosted in the last 30 days. At start-up, everyone's boss cooldown for that boss is reset (`kv_store` `player.*.boss.cooldown.<race>` plus bosstiary slots). This is a boss-cooldown system change. | built + tested (`p3_daily_boosts.ps1`)
- MON-008 (L123) | 36 monster files, incl. quest bosses (Oberon's Bile/Hate/Ire/Spite, Black Vixen, Darkfang, Sharpclaw, Brother Worm, The Fear Feaster, The Pale Worm, The Unwelcome, Ocyakao, Walking Pillar...) | 41 attacks had positive damage values (they healed the target). Now negative. | built + tested (`mon008_positive_damage`)
- MON-009 (L124) | `monster/demons/grimeleech.lua`, `monster/reptiles/harpy.lua`, `monster/bosses/izcandar_champion_of_summer.lua`, 34 files in `scripts/spells/monster/` | Undefined constants (nil = 0) in monster spells, incl. Izcandar, Ghazbaran, Morgaroth, and the Priestess of the Wild Sun / Sister Hetai fire ring. | built + tested (`mon009_constants`)
- MON-015 (L130) | `bosses/sugar_daddy.lua`, `bosses/izcandar_champion_of_summer.lua`, `bosses/dharalion.lua`, `quests/adventures_of_galthen/megasylvan_yselda.lua`, `quests/a_pirates_tail_quest/ratmiral_blackwhiskers.lua`, `tentuglys_head.lua`, `quests/feaster_of_souls/the_dread_maiden.lua`, `quests/the_secret_library/bosses/thawing_dragon_lord.lua`, `quests/ferumbras_ascension/bosses/zamulosh.lua`, `traps/mechanical_fighter.lua` | Wrong loot item ids for these quest bosses: transcendence potion, Izcandar's crown, the Thawing Dragon Lord's ice cube, Zamulosh's "stone wall" removed, etc. | built + tested (`mon015_loot_ids`)
- L398 (Launch changes, loot audit) | `data-otservbr-global/monster/` (823 files) | Loot checked against TibiaWiki for every creature, quest bosses included. The Time Guardian's forms keep its table (Q1-016). | built + tested (`pp4_loot_audit` etc.)
- L434 (Launch changes, missing loot items, Part D) | `data/items/items.xml` (40 items), `monster/` bakragore, chagorz, ichgahal, murcion, vemiath, the_blazing_rose, the_diamond_blossom, the_lily_of_night, spawn_of_the_welter, splasher, tentacle_of_the_deep_terror, fleshslicer...; `npc/grizzly_adams.lua`, `npc/enpa-deia_pema.lua` | Missing loot items for bosses:
  - Rotten Blood bosses: figurines, essences.
  - By hand: the Asura bosses (Secret Library), Splasher (In Service of Yalahar), Tentacle of the Deep Terror (Hero of Rathleton), Fleshslicer.
  - Grizzly Adams buys the dragon trophy (Trophy Hunter rank).
  - **Open:** Bakragore's Final Taint drops (5 promotion scrolls, 4 boss essences) stay out until the taint system exists.
  | built (loot-audit re-run clean)

### Raids / world bosses (boss timers, not quests)
- MON-006 (L121) | `data-otservbr-global/scripts/raids/legacy.lua` (new), `raids/raids.xml`, `scripts/globalevents/others/raids_schedule.lua` | The C++ raid chance overflowed, so the 37 raids at the end of the list (every world boss: Orshabaal, Ghazbaran, Morgaroth, Gaz'haragoth, Omrafir, Horned Fox...) never came. The 62 raids now run in Lua. | built + tested (`mon006_legacy_raids`)
- MON-007 (L122) | `raids_schedule.lua`, `scripts/raids/thais/rats.lua`, `wild_horses.lua` | Weekly raid schedule names fixed. | built + tested (`mon007_raid_schedule`)
- L43 (Canary file table) | `data-otservbr-global/scripts/raids/bosses/the_old_widow.lua`, `furyosa.lua`, `data-otservbr-global/lib/quests/soul_war.lua` (Rotten Wasteland) | Zone areas wrong or reversed: The Old Widow's raid area, Furyosa's raid could never start, and Soul War's Rotten Wasteland area monster never applied. | built
- L16 (Canary file table) | `data-otservbr-global/monster/bosses/morshabaal.lua` (replaces Canary's), `monster/traps/symbol_of_pain.lua`, `scripts/raids/bosses/morshabaal.lua`, `scripts/spells/monster/morshabaal_ice_chain.lua` | **Morshabaal's Revenge**: the world raid boss with an entrance teleport in Edron's stone circle (level 150, 3-minute wait). Three forms via `setType()`, Nexus of Pain room mechanics, all forms count for bosstiary race 2118. Estimated values are marked in `CONFIG`. | built + tested (63 fight checks + 36 form-change checks)

### Teleports / levers / uids on the map that are not quests (listed for completeness)
- MAP-002 (L70) | `data-otservbr-global/startup/tables/teleport.lua` | Laguna Islands (Erayo) unreachable: Marina's sea turtle had no uid; `turtles.lua` waits for uid 3206. The startup table now gives it. | built + tested (`map002_laguna_turtle`)
- MAP-012 (L117) | `data-otservbr-global/scripts/actions/kazordoon/elevator_lever.lua` | Kazordoon's second lift (levers aid 50013/50014) had no script; both lifts now move on every pull. | built + tested (`map012_kazordoon_lift`)
- MAP-015 (L118) | `data-otservbr-global/scripts/actions/object/rope_down.lua` | Workaround: the Oskayaat crack teleported to a tile that is missing from the map; it now says the crack is too narrow. **Open:** needs a map edit. | built + tested (`map015_oskayaat_crack`)
- MAP-010 (L115) | `data-otservbr-global/scripts/raids/monsters/undead_cavebear.lua` | The Undead Cavebear raid shared the Draptor raid's names, so the Draptor raid (the only Draptor source, needed for the Draptor mount) was lost on Windows. Now separate. (Mount source, not a quest.) | built + tested (`map010_raid_names`)

### NPC dialogue tooling (N3)
- L664, L666, L667, L668 (Maintenance tools) | `tools/npc-audit/npc-dialogue-classify.php`, `n3-draft.php`, `n3-apply.php`, `deploy/tests/npc-regression.ps1` | The N3 workflow: classify silent NPCs, draft from transcripts, apply `deploy/n3/<city>.json` as a marked block, and generate `deploy/tests/n3_<city>.lua`. The regression suite runs `p3_hector_flow`, `p4_grizzly_*`, `p4_walter_flow` and every `n3_*` test. | tool
- L660 (Maintenance tools) | `tools/mapaudit/` | Position audit (script positions, teleport destinations). `DUMPBOX=` found An Ancient Feud's places and its missing pagoda (2026-10-02). | tool

### Shop rows that touch quest items
- NPC-006 (L98) | `data-otservbr-global/npc/giri.lua`, `siflind.lua` | Siflind sold Dragha's spellbook (a Shattered Isles quest item, normally from a quest chest or 16,000 gold) for 150. Wrong id fixed. | built + tested (`npc006_shop_ids`)
- NPC-012 (L144) | 29 NPC files (furniture shops, ..., grizzly_adams, angus, mortimer) | Wrong clientIds; among them a "drum" that was a quest swarmer drum (2952). | built + tested (`npc012_shop_ids`)
- L387 (Launch changes, N1 shops) | `data-otservbr-global/npc/*.lua` (159 files) | NPC shops set to CipSoft's data; Inigo got a shop. **Left open (N1 follow-ups):** quest-gated sales (Hjaern's shards, Jondrin's necrometer, Captain Haba's bait), 20 quest/seasonal items no NPC trades. | built + tested (`n1_shops_live` etc.)

---

## A Pirate's Tail
- Q1-019 (L158) | `data-otservbr-global/scripts/quests/a_pirates_tail/creaturescripts_a_pirates_tail_bosses.lua` (emptied) | `TentuglysHeadDeath` was defined twice; the copy that won on Windows had no "Release the Kraken" achievement. It is now emptied: `creaturescripts_tentugly_death.lua` sets TentuglyKilled, the mount and the achievement. | built + tested (`q1019_tentugly_death`)
- MON-015 (L130) | `quests/a_pirates_tail_quest/ratmiral_blackwhiskers.lua`, `tentuglys_head.lua` | Wrong loot ids (see Generic). | built + tested
- L400 (Launch changes) | `data-otservbr-global/monster/raids/spyrat_facing_{east,north,south,west}.lua` | Spyrats (A Pirate's Tail raids) used objects the 15.11 client lacks; now 35210-35213. | built

## Adventures of Galthen
- MON-015 (L130) | `quests/adventures_of_galthen/megasylvan_yselda.lua` | Wrong loot id (transcendence potion). | built + tested

## An Ancient Feud (Grimvale Quest, Lion Sanctum)
- L438 (Launch changes) | `data-otservbr-global/lib/quests/ancient_feud.lua` (new), `lib/quests/quest.lua`, `lib/core/storages.lua` (`GrimvaleQuest.AncientFeud` 45154-45161), `lib/core/quests/catalog/054_grimvale_quest.lua` (new), `catalog/init.lua`, `npc/domizian.lua` (new), `npc/daniel_steelsoul.lua`, `world/otservbr-npc.xml` (Domizian 33262,32463,6); `deploy/n3/ancient_feud.json`, `deploy/tests/af1_start.lua`, `n3_ancient_feud.lua` | Step 1: Canary never had the quest or Domizian. Daniel's "lion"/"yes" starts it, and Domizian gives the investigation speech. The `AncientFeud` library holds steps, items, places and messages. Quest Log "Grimvale Quest" with "An Ancient Feud" and "Rhargu's Demand" (our own words; CipSoft's are not known). | built + tested (`af1_start` 22, `n3_ancient_feud` 11)
- L439 | `data-otservbr-global/npc/a_skull.lua` (new), `scripts/quests/grimvale/ancient_feud_places.lua` (new), `world/otservbr-npc.xml` (two a Skull); `deploy/tests/af_lib.lua`, `af2_investigation.lua` | Step 2: investigating the Hyaena Lairs. Three place zones (Pool of Blood, Skulls on a Stonepile, Blood-stained Pagoda). The pagoda 34227 is created at startup (missing from the map, D-AF1). Talking skulls answer only at night. Messages are ours (D-AF2). | built + tested (`af2_investigation` 23)
- L440 | `data-otservbr-global/npc/rhargu.lua` (new), `scripts/quests/grimvale/ancient_feud_items.lua` (new), `world/otservbr-npc.xml` (Rhargu 33171,32536,12); `deploy/tests/af3_rhargu.lua`, `af_lib.lua` | Step 3: Rhargu's food. Empty cask, net/cave rat, salt, the cask in five steps, hard-boiled hydra egg, lit torch and goblin zombie cask. Some lines are ours (D-AF3). | built + tested (`af3_rhargu` 21)
- L441 | `scripts/quests/grimvale/ancient_feud_items.lua`, `ancient_feud_events.lua` (new), `startup/tables/door_quest.lua`, `scripts/lib/register_actions.lua` (`onUseKitchenKnife`), `scripts/actions/tools/skinning.lua`; `deploy/tests/run.ps1` (`@say`), `af4_ritual.lua`, `af4_phrase_setup.lua`, `af4_phrase_check.lua` | Step 4: the bone shrine, the phrase door and the blessed torch.
  - **Quest doors:** one key each (D-AF12): sanctum door `AncientFeudDoors`, boss room `AncientFeud.BossDoor`, Lairs shortcut `AncientFeudShortcut`.
  - The spoken phrase opens the sanctum door for good (a talkaction on "the", D-AF10).
  - Lion's mane flower petals and the sparkling torch.
  | built + tested (`af4_ritual` 40, phrase setup/check)
- L442 | `scripts/quests/grimvale/ancient_feud_events.lua`; `deploy/tests/af5_kills.lua` | Step 5: 300 werehyaenas, credited by the Moon Hunts kill rule (D-AF11), then the Lion Ring. Quest Log counter and tracker refresh. "lost lion ring" gives a new one. | built + tested (`af5_kills` 21)
- L443 | `scripts/quests/grimvale/actions_ancient_feud_entrances.lua` (rewritten); `deploy/tests/af6_column.lua` | Step 6: the lion column takes down a player wearing the Lion Ring (or one who finished). The Lion's Rock statue shortcut opens only after the quest. Before, every way (and the ways back) needed a storage nobody could get, and refusals had wrong parameters. | built + tested (`af6_column` 14)
- L444 | `scripts/quests/grimvale/ancient_feud_sanctum.lua` (new), `ancient_feud_places.lua`, `npc/heliodor.lua` (new), `world/otservbr-npc.xml` (Heliodor 33135,32326,12), `data/scripts/systems/reward_chest.lua`; `deploy/tests/af6_heliodor.lua` | Step 7: the statue opens the boss-room door. The four beasts' items always drop for a participant on that step (`AncientFeud.addBossItem`, D-AF5). Mosaic teleports into Heliodor's room; "curse" gives the achievement Drama in Darama (510). | built + tested (`af6_heliodor` 17)
- L445 | `data/items/items.xml` (34078 duration/decayTo), `scripts/quests/grimvale/ancient_feud_items.lua`; `deploy/tests/af7_end.lua` | Step 8: the end. Lion mosaics 34217/34218, the shortcuts (`AncientFeudShortcut`), stage 13, Domizian's trade (18 items), the goblin zombie cask animation (D-AF16). | built + tested (`af7_end` 16)
- L446 | `npc/domizian.lua`, `lib/quests/ancient_feud.lua` (Quest Log ring step), `actions_ancient_feud_entrances.lua` (comment); `deploy/tests/af4_ritual.lua` | Review fixes: Domizian's "mission" at the ritual step; "shrine" only at the ritual steps; the Quest Log ring-step text names the right column and the statue. | built + tested (`af4_ritual` 41)
- L448 | `scripts/quests/grimvale/actions_portal_minis_ancient_feud.lua`; `deploy/tests/af10_boss_timer.lua` | **Boss cooldown:** Katex Blood Tongue, Srezz Yellow Eyes, Utua Stone Sting and Yirkas Blue Scales went from 10 h to 20 h (`timeToFightAgain = 20`). The cooldown is set at slab entry. (The row also notes the Grimvale minis were still 10 h; fixed in L449.) | built + tested (`af10_boss_timer` 14)
- L450 | `npc/domizian.lua` (outfit); `deploy/tests/af1_start.lua` | Domizian's look = Sun Priest (1023) with addon 1, colours 95/94/0/40 (owner's pick). | built + tested
- L451 | `scripts/quests/grimvale/ancient_feud_stump.lua` (new), `lib/quests/ancient_feud.lua` (`AncientFeud.onStump`), `lib/core/storages.lua` (`GrimvaleQuest.AncientFeud.Stump` 45162); `deploy/tests/af_lib.lua`, `af13_stump*.lua` | The stump on the Lion's Rock (created at startup, 7958 at 33136,32353,5) gives 5 lion's manes once while Rhargu's demand is open. Built our way; messages ours (D-AF15). | built + tested (`af13_stump` 12 + real-client use)
- L452 | `npc/daniel_steelsoul.lua` (N3 block, greeting); `deploy/n3/ancient_feud.json`, `deploy/tests/n3_ancient_feud.lua`, `a2_officers.lua` | Daniel Steelsoul's 42 plain topics from CipSoft's transcript, and his correct greeting. **Open (N4):** "curse"/"moon"/"were" and the alpha leaders (The Curse Spreads). | built + tested (`n3_ancient_feud` 55)
- L21 | `data/scripts/systems/reward_chest.lua` | Hook `AncientFeud.addBossItem` after each participant's roll (see Generic). | built + tested
- L424 (tangential) | `npc/daniel_steelsoul.lua` (+ bunny_bonecrusher, shauna, wyat, harkath_bloodblade); `deploy/tests/a2_officers.lua` | Daniel Steelsoul (the quest giver) burns 10 x 9 for any swear word and has the bribe question. Not quest logic. | built + tested (`a2_officers` 36)
- L447 (tangential, a Lion Sanctum follow-up) | `data/scripts/creaturescripts/player/tibiaot_level_stats.lua` (new); `deploy/tests/lv1_level_stats.lua`, `lv2_death_*.lua`, `p3_moon_hunts.lua` | A guard for the engine's level 8/9 base-stat quirk. Not quest logic. | built + tested

## Barbarian Test Quest
- L24 | `barbarian_test/action_mead.lua` (ported) | Barbarian Test mead fix from upstream. | built (ported)

## Bigfoot's Burden (incl. Warzone access)
- L41 | `storages.lua` | Beer errand storage (43904) added. | built
- Q1-011 (L104) | `data-otservbr-global/npc/doctor_gnomedix.lua` | Saying anything near Doctor Gnomedix during Gnomerik's recruitment test marked the test passed (and changed his greeting for everyone). Removed. | built + tested (`q1011_gnomedix`)
- Q1-026 (L159) | `data-otservbr-global/scripts/quests/bigfoot_burden/actions_mouthpiece.lua` | The mouthpiece chest (uid 9307) compared its cooldown with `~= os.time()`, so every click gave a mouthpiece. Now checks the cooldown. | built + tested (`q1026_mouthpiece`)
- Q1-025 (L184) | `data-otservbr-global/lib/core/quests/catalog/005_bigfoot_s_burden.lua` | **Quest log:** the three Warzone access missions expected value 2, but Gnomission sets 1 (the value the warzone teleport and the Dangerous Depths entrance check). They now end at 1 with "You may enter the Nth warzone without using a mission crystal.". | built + tested (`q1025_warzone_access_log`)
- NPC-017 (L149) | `data-otservbr-global/npc/gnomerik.lua`, `gnomission.lua` (+ others) | `npcHandler:say` was called without the NPC, so Gnomerik's and Gnomission's refusals were never shown. | built + tested (`npc017_npc_say`)
- L417 (N3 batch 15) | `data-otservbr-global/npc/doctor_gnomedix.lua`, `gnomenursey.lua`, `bigfoot_soldier.lua` (+ dream_butterfly, morax, percht sleighs) | Gnomegate NPCs keep their greeting and get TibiaWiki sound lines (no transcript). | built + tested (`n3_roshamuul_gnomegate_percht`)

## Chayenne's Realm
- Q1-029 (L186) | `data-otservbr-global/scripts/quests/chayenne_realm/actions_lever.lua` | A local `item` held the magic wall and hid the lever, so the lever never flipped; the handler also returned nil. Both fixed. | built + tested (`q1029_chayenne_lever`)

## Children of the Revolution
- L393 | `hall_of_fame.lua` | Mission 5 counts as a Hall of Fame quest first. | built + tested

## Cults of Tibia
- MON-016 (L131) | `data-otservbr-global/monster/quests/cults_of_tibia/bosses/the_false_god.lua` | Underworld Rod and War Axe had chances of 117270/127270 (over 100%); now 11727/12727. | built + tested (`mon016_false_god_loot`)
- MON-018 (L133) | `monster/quests/cults_of_tibia/bosses/the_source_of_corruption.lua`, `bosses/brain_head.lua`, `quests/cults_of_tibia/bosses/the_sandking.lua` (+ `grave_danger/bosses/sir_nictros.lua`) | The Source of Corruption (final boss) gave 0 exp and no loot: now 50,000 exp and a 46-item table. Brain Head now 50,000 exp and 230,000 HP. The Sandking now 200,000 exp. Fleshslicer is left as it is: nothing spawns it. | built + tested (`mon018_boss_values`)
- Q1-024 part (L183) | `data-otservbr-global/lib/core/quests/catalog/038_cults_of_tibia.lua` | **Quest log:** the Zathroth Remnants mission read storages 18551/18550 that nothing writes (always 0). It now reads `Humans.Decaying` / `Humans.Vaporized`. **Open:** the placeholder texts ("ASD", "INTERNAL MESSAGE") still need the real quest log texts. | built + tested (`q1024_cults_souls`); placeholders open
- L400 | `monster/quests/cults_of_tibia/bosses/pillars/pillar_of_*.lua` (5) | Pillars used a still crystal statue; now the animated large black crystal 10797. | built

## Dangerous Depths
- Q1-003 (L76) | `data-otservbr-global/scripts/quests/dangerous_depth/actions_lever_barrel.lua` | Explosive Growth: the barrel lever's fuse flag was cleared only by a timer on the player, so a logout, death or restart locked the lever (and the repeatable mission) forever. Now compares the stored time with the clock. | built + tested (`q1003_barrel_lever`)
- Q1-009 (L102) | `.../dangerous_depth/actions_warzone_crystals.lua` | Warzone crystals: the 5-minute harvest cooldown was never read, so one crystal could be spammed for the 30 heavy fragments that open a warzone boss. The cooldown now applies; small crystals (27507) give something. | built + tested (`q1009_warzone_crystals`)
- Q1-012 (L105) | `.../dangerous_depth/creaturescripts_lost_exile_task.lua` | Kill tasks: a worm kill wrote the top damage dealer's count + 1 to every party member, the first kill was lost, and a Lua error fired without a player top damage dealer. Each player's own count now goes up by one. | built + tested (`q1012_depths_counters`)
- Q1-027 (L160) | `.../dangerous_depth/actions_wooden_trash.lua` | An escorted "Captured Dwarf" was never removed after 5 minutes (undefined variable), so they piled up. Fixed. | built + tested (`q1027_captured_dwarf`)
- Q1-025 (L184) | quest log Bigfoot's Burden | The Warzone access value (1) is also what the Dangerous Depths entrance checks (see Bigfoot's Burden). | built + tested

## Dark Trails
- Q1-002 (L75) | `data-otservbr-global/scripts/quests/dark_trails/actions_lever_the_ravager.lua`, `actions_lever_death_priest_shargon.lua` | **Boss levers / rooms:** after a wipe the boss stayed and the lever said "Someone is fighting" until the restart (missions 11 and 18 blocked), and the rooms had no way out. The lever now counts only players, removes leftovers, and sends the team out after 20 minutes. | built + tested (`q1002_dark_trails_rooms`, 4 bots)
- Q1-017 (L156) | `.../dark_trails/creaturescripts_think_the_ravager_heal.lua`, `monster/quests/dark_trails/the_ravager.lua` | The Ravager's floor-rune heal was never registered. It is now registered and heals only on stepping onto a rune tile, at most every 10 s. The 10 s is a choice: TibiaWiki gives no interval. | built + tested (`q1017_ravager_heal`)

## Dawnport (tutorial island, Inigo)
- Q1-005 (L78) | `data-otservbr-global/scripts/quests/dawnport/movements_legion_helmet.lua`, `actions_legion_helmet.lua` | Sanctuary of the Lizard God (legion helmet): the altar records the snake egg in the KV store, but the teleport checked a storage nothing sets, so the sanctuary was unreachable. The teleport now accepts the offering; the altar took two eggs instead of one. | built + tested (`q1005_lizard_god`)
- MAP-006 (L96) | `startup/tables/chest.lua`, `quest_reward_common.lua` | The Dawnport key chest (with the Deeper Fibula and Panpipe chests) moved to uid 5025-5027 (see Generic). | built + tested
- L458 (Launch changes, HIGH) | `data-otservbr-global/npc/inigo.lua`; `deploy/tests/npc025_inigo_rookgaard.lua`, `deploy/tests/bot_snapshot.php`; `deploy/upstream/report-inigo-rookgaard.md` | **Inigo's Rookgaard send-off.** A missing bracket meant any message with "sure" or "leave" (any level, no question asked) set the town to Rookgaard, took the vocation, teleported the player and deleted their equipment. Fixed:
  - (a) the brackets;
  - (b) a negative answer never counts as yes;
  - (c) both questions must be answered right away (a `CALLBACK_ON_SAY` drops them);
  - (d) the typo "loso".
  **Open:** the upstream report is in `deploy/upstream/report-inigo-rookgaard.md`, for the owner to post. | built + tested (`npc025_inigo_rookgaard` 67 checks)
- NPC-017 (L149) | `data-otservbr-global/npc/inigo.lua` (+ duncan, seymour, vascalir, gnomerik, gnomission, lynda; npclib keyword_handler/npc_handler/modules) | Inigo's "hints" looped over all 36 hints without an NPC; it now gives the next hint each time. | built + tested (`npc017_npc_say`)
- L425 | `data-otservbr-global/npc/cipfried.lua`, `inigo.lua`, `edowir.lua`; `deploy/tests/a2_remarks.lua` | Inigo (and Cipfried) answer swearing with CipSoft's rules remark. | built + tested (`a2_remarks`)
- L387 | `npc/*.lua` | Inigo got a shop (CipSoft's data). | built + tested
- NPC-002 (L74) | `data-otservbr-global/world/otservbr-npc.xml`, `npc/dahr-enpa_rahng.lua` | Ambassador Manop (Dawnport, sends monks to Blue Valley) was missing; now spawned. See The Way of the Monk. | built + tested (`npc002_blue_valley`)
- L389 | `world/otservbr-npc.xml` | Coltrayne (Dawnport's weapons and armour) spawned. | built + tested (`n2_spawns`)
- L572 (MyAAC database setup) | `setup/myaac-bootstrap.php` | New characters start in Thais/Carlin/Venore, **not the Dawnport tutorial** (setting). | built

## Demon Oak
- Q1-006 (L99) | `data-otservbr-global/npc/oldrak.lua`, `data-otservbr-global/scripts/quests/demon_oak/movements_entrance.lua` | Oldrak set "has been in the infested area" himself just before checking it, so any level-120 player skipped the holy icon (the 6666-demon task reward). He now checks the value the entrance sets when it takes the icon; the entrance sets it only on first entry. | built + tested (`q1006_demon_oak_oldrak`)
- L393 | `hall_of_fame.lua` | "Demon Oak defeated" counts as a Hall of Fame quest first. | built + tested

## Dreamer's Challenge (Nightmare Knights)
- Q1-013 (L152) | `data-otservbr-global/scripts/quests/dreamers_challenge_quest/actions_lever_nightmare.lua` | The three Nightmare Knight sacrifice levers checked the Brotherhood rank (never true), and lever 2 used lever 1's storage. They now check `NightmareOutfits.Outfits`, and lever 2 uses `LeverNightmare2`. | built + tested (`q1013_nightmare_levers`)

## Duelling Arena (Brom, Shadowpunch, Brutus, Roughington)
- L408 (N3 batch 6, Kazordoon) | `data-otservbr-global/npc/brom.lua` (+ grumpy_stone, tulf, jimbin, hemor_the_guard, humnog_the_guard; custom_modules) | Brom has every line except starting a fight (**left for N4**, "a task of its own"). | built + tested (`n3_kazordoon`)
- L409 (N3 batch 7, Edron) | `data-otservbr-global/npc/shadowpunch.lua` (+ albert, falk, telas_golem, a_dark_priestess, edron_guardsman) | Shadowpunch has every line except starting a fight and selling first aid potions (not built). | built + tested (`n3_edron` 97)
- L410 (N3 batch 8) | `data-otservbr-global/npc/brutus.lua` (+ dabui, morun, bozarn, djema, samir, the_gate_keeper, an_ancient_priest, messenger_of_heaven, the_crone, arkhothep) | Brutus has every line except starting a fight. | built + tested (`n3_darashia_and_ankrahmun` 174)
- L413 (N3 batch 11, Rathleton) | `data-otservbr-global/npc/roughington.lua` (+ emily, fillias, kromrek) | Roughington has every line except starting a fight. | built + tested (`n3_rathleton` 59)
- L435 | `data-otservbr-global/npc/brutus.lua` | Brutus' farewell lost its wiki markup ("}}"). | built + tested

## Elemental Spheres
- Q1-010 (L103) | `data-otservbr-global/scripts/quests/elemental_spheres/actions_lord_of_elements_lever.lua`, `actions_soils2.lua` | Lord of the Elements: the lever marked the four machines as charged itself, so the soil-charging step was skipped. The soils now charge the machines the lever checks. | built + tested (`q1010_elemental_machines`)

## Explorer Society
- NPC-001 (L58) | `data-otservbr-global/npc/angus.lua` | Spectral stone step: a Lua error in `npcHandler:say` meant players never got the spectral stone (stuck at QuestLine 52). | built + tested (`npc001_angus`)
- Q3-007 (L93) | `data-otservbr-global/scripts/quests/the_explorer_society/actions_findings.lua`, `npc/angus.lua`, `npc/mortimer.lua` | The finding chests (brooch, parchment, orc powder, poetry book, memory stone, spectral dress, logbook, urn) and the pickaxe hand-in reset the mission step and questline at the wrong stages. Now they act only on their own step, and a chest never lowers the questline. | built + tested (`q3007_explorer_findings`)

## Feaster of Souls
- MON-015 (L130) | `quests/feaster_of_souls/the_dread_maiden.lua` | Wrong loot id (transcendence potion). | built + tested
- MON-008 (L123) | The Fear Feaster, The Pale Worm, The Unwelcome, Brother Worm (monster files) | Positive damage values fixed (see Generic). | built + tested

## Ferumbras' Ascension
- Q1-001 (L59) | `data-otservbr-global/scripts/quests/ferumbras_ascension/movements_{blue,green,red}_gem.lua`, `actions_lever_{first,second,third,four}.lua` | Element-lever puzzle (Mazoran access): `revertStorages()` used an undefined `player`, so a wrong order cost nothing and the solved state never expired. It now takes the player. | built + tested (`q1001_ferumbras_elements`)
- Q1-007 (L100) | `.../ferumbras_ascension/movements_stair.lua` | The tower stair to floor 9 looked only at the last Godbreaker part; it now needs all seven. | built + tested (`q1007_fa_stair`)
- Q1-014 (L153) | `.../ferumbras_ascension/actions_ferumbras_lever.lua` + the seven archdemon lever files (`actions_tarbaz/razzagorn/ragiaz/zamulosh/mazoran/shulgrax/plagirath.lua`) | **Boss lever cooldowns:** Ascending Ferumbras 20 days changed to 13 d 20 h; the archdemons 20 h changed to 44 h. | built + tested (`q1014_ferumbras_cooldowns`)
- Q1-015 (L154) | `.../ferumbras_ascension/actions_mysterious_scroll.lua`, `monster/quests/ferumbras_ascension/bosses/ferumbras_mortal_shell.lua` | The Rift Runner was unobtainable: the scroll (22865) was in no loot and checked storage 24850 (Hero of Rathleton's reward). It now checks `FerumbrasAscension.Reward`, and the Mortal Shell drops it at 0.3% (a choice). | built + tested (`q1015_rift_runner`)
- Q1-018 (L157) | `.../ferumbras_ascension/creaturescripts_death_dragon.lua` | Ragiaz's Death Dragon revive tested an undefined global, so it never ran. Now revives within 10 tiles, except once the Bone Capsule stage has begun. | built + tested (`q1018_death_dragon_revive`)
- Q1-028 (L185) | `.../ferumbras_ascension/actions_sacrifice.lua`, `actions_grave_flower.lua` | The blood-well ritual's `not target.actionid == 53805` was always false, so sacrifices counted anywhere. Grave flowers now grow back after 2 minutes. | built + tested (`q1028_blood_well`)
- MON-013 (L128) | `monster/quests/ferumbras_ascension/bosses/ascending_ferumbras.lua`, `ferumbras_mortal_shell.lua` | The Nemesis bosstiary entry moved to the Mortal Shell (race 1206). | built + tested (`mon013_ferumbras_bosstiary`)
- MON-015 (L130) | `quests/ferumbras_ascension/bosses/zamulosh.lua` | "stone wall" loot entry removed. | built + tested
- L41 | `storages.lua` | Habitat resets storage keys. | built

## Forgotten Knowledge
- L45 (Canary file table) | `data-otservbr-global/scripts/spells/monster/time_guardiann.lua` | The Time Guardian's swap spell looked in the wrong room, so the boss never changed form. | built
- Q1-004 (L77) | `data-otservbr-global/scripts/quests/forgotten_knowledge/actions_plant.lua` | Thorn Knight access: the birches on the 33 fertile soils never turned back, so each soil worked once per server day. | built + tested (`q1004_birch_soil`)
- Q1-008 (L101) | `.../forgotten_knowledge/actions_frozen_horror.lua` | The Frozen Horror lever marked everyone it teleported as having killed the boss (same storage = kill flag). Only the real kill sets it now. | built + tested (`q1008_frozen_horror`)
- Q1-016 loot part (L155) | `monster/quests/forgotten_knowledge/bosses/the_blazing_time_guardian.lua`, `the_freezing_time_guardian.lua` | Both forms now have The Time Guardian's loot. **Open:** the bosstiary kill for a form kill is still missing (race 1290 problem); the unregistered `TimeGuardianHealth` event is left. | built + tested (`q1016_time_guardian_loot`); bosstiary part open
- Q1-023 (L182) | `data-otservbr-global/lib/core/quests/catalog/036_forgotten_knowledge.lua` | **Quest log:** the seven boss missions disappeared after the kill (a timestamp is above endValue 1522018605). They now use endValue 1 + `ignoreendvalue`. Mission 7's "Description Fault." is replaced. | built + tested (`q1023_forgotten_knowledge_log`)
- L398 | loot audit | The Time Guardian's forms keep its table. | built + tested

## Grave Danger (incl. Cobra Bastion access)
- Q2-014 (L87) | `data-otservbr-global/scripts/quests/grave_danger_quest/creaturescripts_boss_kill.lua` | A lich-knight boss's grave counted only on the first kill ever, and starting the quest resets the graves, so early helpers could never reach the 12 graves (King Zelos, the outfit). It now counts on the first kill after the quest started. | built + tested (`q2014_grave_danger_bosses`)
- Q2-024 (L164) | `.../grave_danger_quest/actions_king_zelos.lua`, `creaturescripts_king_zelos.lua` | **King Zelos finale (boss lever / room).** It had no lich knights. The lever now sends the team to 33436,31572,13, the zone covers 33414,31520-33474,31574, and it creates Zelos plus Rewar the Bloody, The Red Knight, Magnor Mournbringer and Nargol the Impaler. The ritual timer is now held by Zelos. **Open:** "needs a real team to check the full fight". | built + tested (`q2024_king_zelos`); full fight unverified
- MON-004 (L119) | `data/libs/functions/monster.lua` | The Grave Danger bosses lost participants (see Generic). | built + tested
- MON-018 (L133) | `monster/quests/grave_danger/bosses/sir_nictros.lua` | Sir Nictros is now a reward boss with its rare Death Oyoroi. | built + tested
- L436 | `data-otservbr-global/scripts/quests/grave_danger_quest/cobra_bastion/actions_boat.lua` (new), `data/libs/systems/moon_hunts.lua`; `deploy/tests/d1_cobra_bastion.lua`, `p3_moon_hunts.lua`, `p3_moon_hunts_page.php`, `deploy/TASK-SYSTEM.md` | **Cobra Bastion access.** The boat (aid 30255, 33315,32647,6) and hawser (aid 30256) had no script. Level 250+ now sails to the island; the hawser brings anyone back. The Cobra Bastion Moon Hunt reopens (63 hunts). | built + tested (`d1_cobra_bastion`)

## Grimvale / The Curse Spreads (Feroxa, Werelords, full moon)
- MON-001, Q2-021 (L72) | `data-otservbr-global/lib/quests/grimvale.lua` | Full moon: a "removeFeroxa" timer created another 100,000-HP Feroxa every 5 minutes (about 250 a day). Now one per full moon. | built + tested (`mon001_feroxa_once`)
- MON-002 (L73) | `data-otservbr-global/monster/quests/the_curse_spreads/feroxa3.lua`, `feroxa4.lua`, `feroxa5.lua` | The werewolf forms registered "feroxaDeath" (case mismatch), so the last form (the only one with loot) never appeared. That form also counts for bosstiary race 1149. | built + tested (`mon002_feroxa_last_form`)
- MON-003 (L176) | `register_monster_type.lua` | Feroxa5 could spawn without a reward chest (see Generic). | built + tested
- MON-017 (L132) | `monster/quests/the_curse_spreads/` `black_vixen.lua`, `bloodback.lua`, `darkfang.lua`, `shadowpelt.lua`, `sharpclaw.lua` | 67 Werelord loot entries had chance 13600000 (136x 100%). They now use TibiaWiki's drop rates. | built + tested (`mon017_werelord_loot`)
- L449 | `data-otservbr-global/scripts/quests/grimvale/actions_portal_minis_grimvale.lua`; `deploy/tests/gv1_minis_timer.lua` | **Boss cooldown:** Grimvale's five minis (Bloodback, Darkfang, Sharpclaw, Shadowpelt, Black Vixen) went from 10 h to 20 h; the cooldown is set at slab entry. | built + tested (`gv1_minis_timer`)
- L373 | `data-otservbr-global/lib/quests/grimvale.lua` (`GrimvaleMoon`), `scripts/world_changes/grimvale_respawn_event.lua`, `scripts/quests/grimvale/globalevents_grimvale_feroxa.lua` | Full moon as in real Tibia: from the 12th to the 15th (server save to server save), werebears added to the surface, Feroxa still on the 13th. | built + tested (`p3_full_moon` 16)
- NPC-016 (L148) | `data-otservbr-global/world/otservbr-npc.xml` | Maeryn (enchants wolven helmets, Grimvale) had a script but no spawn; now at 33331,31686,7. | built + tested (`npc016_maeryn`)
- L452 | `npc/daniel_steelsoul.lua` | **Open (N4):** The Curse Spreads keywords ("curse"/"moon"/"were", the alpha leaders) were not added. | open
- L378 (tangential) | `data/json/eventscheduler/events.json`, `deploy/EVENT-CALENDAR.md` | The event calendar has the Full Moon every month and a one-day Feroxa entry on the 13th. | built + tested (`p3_event_calendar.ps1`)
- L399 (tangential) | `scripts/globalevents/tibiaot_export_monsters.lua` | The website's Feroxa page now shows the form players fight for loot. | built

## Heart of Destruction
- Q2-003 (L61) | `data-otservbr-global/scripts/quests/heart_of_destruction/creaturescripts_crackler_transform.lua`, `movements_vortex_crackler.lua` | Cracklers room: a name clash meant Cracklers never became Depolarized, so nobody got Rupture access (it blocked the rest of the quest). Vortex tiles also raised Lua errors. | built + tested (`q2003_cracklers`, 3 bots)
- Q2-004 (L79) | `.../heart_of_destruction/actions_final_lever.lua`, `creaturescripts_heart_boss_death.lua`, `creaturescripts_devourer_player_death.lua` | **World Devourer lever:** per-player storages were never reset on timeout or logout, so the lever was blocked for everyone. Now: timeout resets, a check for players in the rooms, a login clear, and the two global `clearDevourer` functions split into locals. | built + tested (`q2004_devourer_lever`, 3 bots)
- Q2-005 (L80) | `.../heart_of_destruction/actions_eradicator.lua` | The Eradicator lever's exit was on floor 11 inside solid rock; now on floor 14. | built + tested (`q2005_hod_exits`, all five boss-lever exits)
- MON-012 (L127) | `monster/quests/heart_of_destruction/eradicator2.lua` | Eradicator's second form used Rupture's race 1225; now 1226. | built + tested (`mon012_eradicator_race`)
- MON-003 (L176) | `register_monster_type.lua` | Eradicator2 could spawn without a reward chest. | built + tested

## Hero of Rathleton
- L41 | `storages.lua` | Machine flag; teleports checked global vs player keys; Maxxen's chest Fast Way codes, new key 50411 (set by `actions_reward.lua`). | built
- Q2-001 (L60) | `data-otservbr-global/scripts/quests/hero_of_rathleton/creaturescripts_glooth_horror.lua` | Glooth Horror stages spawned at an undefined `targetMonster`, so the Empowered Glooth Horror never appeared (the quest was blocked). They now spawn where the dead one was. | built + tested (`q2001_glooth_horror`)
- Q2-019 (L62) | `.../hero_of_rathleton/movements_lava.lua` | Lava room: every entering player scheduled another run, and `stopEvent` was given a function. Now scheduled once, all events are stopped, and the counter starts at 0. | built + tested (`q2019_lava_room`)
- MAP-001, Q2-002 (L68) | `.../hero_of_rathleton/actions_machines_professor_maxxen.lua`, `actions_reward.lua` | **Action/unique ids:** Maxxen's 8 machines have aid 24867 on the map but the script waited for 9299; his reward chest has uid 9299 but the script waited for 24850. So the last boss, the reward, the Fast Way codes and the Rift Runner scroll were unreachable. | built + tested (`map001_maxxen`)
- (found while fixing Q2-019 / MAP-001) (L69) | `.../hero_of_rathleton/actions_machines_{deep_terror,glooth_horror,lava,professor_maxxen}.lua`, `movements_{deep_terror,glooth_horror,professor_maxxen}.lua` | **Wings.**
  - Machines (a teleport-type item) lost their action id on switch, so each worked once a day; the aid is now restored.
  - Boss teleports started several fights, the wave counter was reset too late, and a 20-minute time-out kicked the next team. Now one fight per team.
  | built + tested (`hor_wings`)
- MON-011 (L126) | `data-otservbr-global/monster/quests/hero_of_rathleton/professor_maxxen.lua` (+ `monster/raids/grand_mother_foulscale.lua`) | Summon name "glooth smasher" is now Glooth Masher. | built + tested (`mon011_summon_names`)
- L434 | `monster/.../tentacle_of_the_deep_terror` | Loot added by hand. | built

## Ice Islands (The Ice Islands Quest)
- Q3-019 (L172) | `data-otservbr-global/scripts/quests/the_ice_islands_quest/creaturescripts_husky_kill.lua` | The husky kill counter started at -1, so Iskan did not react and Sven's fine was 1500 short. It now starts at 0. | built + tested (`q3019_husky_kill`)
- L41 | `storages.lua` | Ice Islands (Duncan) storage key added. | built
- NPC-017 (L149) | `data-otservbr-global/npc/duncan.lua` (+ others) | Duncan's "firebird" codeword for Morgan was never shown (`npcHandler:say` without NPC). The row does not name the quest. | built + tested (`npc017_npc_say`)

## In Service of Yalahar
- Q2-008 (L82) | `data-otservbr-global/scripts/quests/in_service_of_yalahar/quara_leader_kill.lua` | Killing a quara leader (Inky, Sharptooth, Splasher) set the questline to mission 7 for anyone: new players skipped missions 1-6, later ones were thrown back and stuck. It now counts only on mission 7. | built + tested (`q2008_quara_leaders`)
- L393 | `hall_of_fame.lua` | Yalahar Mission 10 counts as a Hall of Fame quest first. | built + tested
- L434 | `monster/.../splasher` | Splasher's loot added by hand. | built

## Isle of Destiny (incl. Narai)
- L416 (N3 batch 14) | `data-otservbr-global/lib/others/isle_of_destiny.lua` (new, `IsleOfDestiny.dialogue`), `lib/others/load.lua`; `npc/captain_kurt.lua`, `druid_yandur.lua`, `knight_hykrion.lua`, `paladin_narai.lua`, `sorcerer_estrella.lua`, `neill.lua`, `tylius.lua`, `shanoya.lua`, `willem.lua`, `ula.lua`; `tools/npc-audit/n3-apply.php` (spec key `dialogue`) | The four vocation masters answer their topics and greet by vocation. A no-vocation player gets their questions, the lecture (yes/no steps) and the quiz with CipSoft's answers. Also Neill, Tylius, Shanoya, Willem's apple, Kurt and Ula.
  - **To confirm:** Narai has no line for three right answers, so she goes on with her next question.
  - **Left for N4 (the island route):** the vocation itself (the masters' last "yes" stays unanswered), the festival tour, training weapons, the Weaponmaster's first weapon, Kurt's passage.
  | built + tested (`n3_isle_of_destiny`); Narai to confirm
- L389 (N2) | `world/otservbr-npc.xml` | **Not spawned (N2 follow-ups):** The Destiny Seer, Salbra and Willow (our Oracle sends players straight to a town). | open

## Killing in the Name of... (Paw and Fur Society, tasks)
- L42 (Canary file table) | `data-otservbr-global/scripts/quests/killing_in_the_name_of/movements_boss.lua` | **Task boss rooms** had wrong centres: Tiquanda's Revenge and Demodras swapped; Sulphur Scuttler had Ethershreck's; Stonecracker and The Horned Fox were off by 30-600 squares; the pirate room missed its arrival square. A second team could enter, and the wrong room was cleared. The pirate task boss never spawned. | built
- L375 | `data-otservbr-global/lib/quests/killing_in_the_name_of.lua`, `data-otservbr-global/npc/grizzly_adams.lua` | Grizzly Adams as in real Tibia.
  - Rank rewards: exp, Huntsman / Elite Hunter achievements, demon backpack.
  - Task values per TibiaWiki: Gargoyles, Mutated Tigers, Hellspawns, Mammoths, Terramites, Demons incl. infernal demons.
  - "Breaking the Ice" achievement name fixed.
  - Bad creature names in unused tasks; `canStartTask` comparison fixed.
  | built + tested (`p4_grizzly_data`, `p4_grizzly_flow` 17)
- L376 | `data-otservbr-global/npc/walter_jaeger.lua` | Hunting Task Points shop: the Falconer outfit and Antelope mount could not be bought (keyword answers caught first). Short-points answer added; "spent" is counted (KV `walter-jaeger.htp-spent`). | built + tested (`p4_walter_flow` 10)
- L393 | `hall_of_fame.lua` | Elite Hunter rank counts as a Hall of Fame first. | built + tested
- L434 | `npc/grizzly_adams.lua` | Grizzly Adams buys the dragon trophy for 4,000 from Trophy Hunter rank. | built
- L482 (MyAAC, tangential) | `plugins/lunaris-rankings/...` | Highscores lists include Paw and Fur Points and Hunting Task Points earned. | built
- L343 (settings, tangential) | `deploy/config-settings.lua` | `taskHuntingRerollPricePerLevel` stays 200 (owner decision). | setting
- NPC-003 (L137, tangential) | 18 jeweller NPCs | "bounty talisman" removed from shops; it comes with the task-board update, which is not ported. | built + tested (`npc003_bounty_talisman`)

## Kilmaresh Quest
- L41 | `storages.lua` | First mission keys `First.Access/JamesfrancisTask/Mission` (43 references), new 46927-46929. | built
- MAP-016 (Kilmaresh), Q2-006 (L71) | `data-otservbr-global/scripts/quests/kilmaresh_quest/actions_{scissors,peeler,coruja,sangra,basin}.lua`, `startup/tables/item.lua`, `npc/{alyxo,kallimae,yonan,narsai,shimun,tefrit}.lua` | Stopped at Midnight Rituals: scripts waited for ids on no map item. They are now registered on TibiaWiki's objects (sarcophagus, crates, owl, sequoia, basin); the lyre bag gets a uid at startup.
  - Alyxo's first block reset later steps; she now takes the small tortoise from goanna loot.
  - `getItemById(id, n)` misuse: the ingredient lists now count.
  - **Not done (open):** Saideh's part (The Revenge of the Ogres) is not implemented in OTServBR: no cage-key script, broken puzzle teleports.
  | built + tested (`q2006_kilmaresh`); Saideh open
- Q2-007 (L81) | `.../kilmaresh_quest/creaturescripts_fafnar.lua`, `npc/alyxo.lua` | Alyxo's Fafnar cultist task counted every kill for everyone, forever; she takes exactly 300. Kills now count only during the task, up to 300. Her last mission now also needs the lyre and the tortoise. | built + tested (`q2007_fafnar_counter`)
- L414 (N3 batch 12) | — | **Left for N4:** the Empress (Kilmaresh). | open

## Koshei the Deathless
- Q2-009 (L83) | `data-otservbr-global/scripts/quests/koshei_the_deathless_quest/action_boss.lua` | **Reward door** never opened: the amulet check read a storage nothing sets (the sweaty cyclops records it in KV). It now accepts the KV flag. | built + tested (`q2009_koshei_amulet`)
- Q2-026 (L166) | `data-otservbr-global/npc/a_sweaty_cyclops.lua` | The cyclops took the 5000 gold before checking the four amulet pieces. Pieces are now checked first. | built + tested (`q2026_koshei_amulet`)

## Moon Hunts (LunarisOT's own task system; quest-like)
- L394 | `data/libs/systems/moon_hunts.lua` (new), `data/libs/systems/load.lua`, `data/scripts/creaturescripts/monster/tibiaot_moon_hunts.lua` (new), `.../player/tibiaot_moon_hunts.lua` (new), `data/scripts/globalevents/tibiaot_moon_hunts.lua` (new), `data/scripts/talkactions/player/hunt.lua` (new), `commands.lua`, `on_look.lua`, `hall_of_fame.lua`, `data-otservbr-global/npc/orion.lua` (new), `world/otservbr-npc.xml` (Orion 32203,32300,6), `lib/core/storages.lua` (`Storage.MoonHunts` 66100-66103), `lib/core/quests/catalog/052_moon_hunts.lua` (new), `catalog/init.lua` | Moon Hunts (D27): Orion gives 64 kill hunts in six level lists, 3 at once, through pick-list windows.
  - Credit by the damage map and true shared-experience parties.
  - Claim gives exp and Moon Marks; 20 h rest.
  - Ranks gate an earned-only shop (outfits with addons, mounts, Moon Backpack, prey wildcards); Hall of Fame firsts.
  - **Quest Log entry** with the rank and the three slots.
  - GM `/moonhunts`. Two hunts closed: Cobra Bastion (later opened, L436) and **Nimmersatt's Dragons (20 Years a Cook not built)**.
  | built + tested (`p3_moon_hunts` 42, `_shop` 13, `_npc` 17, `_gm` 10)
- L436 | `.../cobra_bastion/actions_boat.lua`, `moon_hunts.lua` | Cobra Bastion hunt reopened (see Grave Danger). Nimmersatt's Dragons stays closed. | built + tested
- L442, L459 | `ancient_feud_events.lua`, `ravenous_madness_kills.lua` | Both reuse the Moon Hunts kill-credit rule (`MoonHunts.creditedPlayers`). | built + tested
- L484 (MyAAC) | `plugins/lunaris-rankings/lib/MoonHunts.php` (new), `pages/moonhunts.php` (new), ... | Website Moon Hunts page, "Moon Marks" highscore. | built + tested (`p3_moon_hunts_page.php` 35)
- L625 (Lunaris Client) | `modules/game_modaldialog/modaldialog.lua` | Choice windows (Moon Hunts) no longer cut choices after 28 letters. | built
- L580 (MyAAC setup) | `setup/myaac-bootstrap.php` | Menu entry Moon Hunts. | built

## Pits of Inferno (The Pits of Inferno Quest)
- L46 (Canary file table) | `data-otservbr-global/startup/tables/item.lua` | **Entrance action id:** the gravestone that takes the poured fluid (item 1982, teleports to floor 10) is on floor 9, but the table said floor 6, so it never got its action id and the entrance could not be used. | built
- Q3-015 (L67) | `.../the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua` (+ others) | The timed spawn logged an undefined `rand.bossName` when the monster could not be placed. | built + tested (`q3015_edge_errors`)
- Q3-012 (L111) | `.../the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua` (+ Mad Mage) | A boss spawned every 13 h without checking the last one, so reward bosses piled up. It now waits. | built + tested (`q3012_timed_bosses`)
- L393 | `hall_of_fame.lua` | The Pits of Inferno reward counts as a Hall of Fame quest first. | built + tested

## Primal Ordeal
- L44 | `monster/quests/primal_ordeal_quest/the_primal_menace.lua` | `initialize()` never ran (spawn callback order). | built
- Q2-022 (L109) | `data-otservbr-global/scripts/quests/primal_ordeal_quest/the_primal_menace.lua` | **Boss lever cooldown** was disabled; now the default 20 h. The lever object is no longer global. | built + tested (`q2022_primal_menace_cooldown`)

## Queen of the Banshees
- Q3-005 (L91) | `data-otservbr-global/scripts/quests/the_queen_of_the_banshees/action-1-first_seal_lever.lua` | First seal: a second lever pull turned the lever into a sand item, so the wall stayed shut until the restart. The lever now turns back into itself. | built + tested (`q3005_banshee_first_seal`)
- MAP-013 (L178) | `data-otservbr-global/lib/quests/the_queen_of_the_banshees.lua` | Third seal's lever energy hints went to floor 14 (no tiles); the 31 positions are now on floor 15. | built + tested (`map013_banshee_seal`)

## Ravenous Madness (Hector the Mentor, Tibia Tales)
- L384 | `data-otservbr-global/npc/hector_the_mentor.lua` (new), `data-otservbr-global/world/otservbr-npc.xml` | Hector the Mentor added at 32476,32286,7 (dialogue, trades, bank, healing, spells). At the time **"Not built: his quest (Ravenous Madness)"**, so his greeting left out "mission". Superseded by L459. | built + tested (`p3_hector_flow`)
- L459 | `data-otservbr-global/lib/quests/ravenous_madness.lua` (new), `scripts/quests/ravenous_madness/ravenous_madness_kills.lua`, `ravenous_madness_places.lua` (new), `monster/mammals/rabid_wolf.lua`, `ragged_rabid_wolf.lua`, `monster/quests/ravenous_madness/trollwut.lua` (new), `lib/core/storages.lua` (`U13_32.RavenousMadness` 47971-47977), `lib/quests/quest.lua`, `lib/core/quests/catalog/031_tibia_tales.lua` (mission [17], "Nomads Land" renumbered [18]), `startup/tables/door_quest.lua`, `npc/hector_the_mentor.lua`, `npc/benjamin.lua`, `world/otservbr-monster.xml` (20 spawns), `data/items/items.xml` (44180, 44184-44187); tests `rm_lib.lua`, `rm1_hector` ... `rm7_full`, `af_lib.lua`, `p3_hector_flow.lua` | Full quest built. The Wolf Den was on the map but sealed (no wolves, no Trollwut, no quest).
  - New creatures: Rabid Wolf, Ragged Rabid Wolf, Trollwut (a Bane).
  - Spawns; lair doors unlocked at startup.
  - Hector's mission (20 rabid wolves, Moon Hunts kill rule); quest-door key; Trollwut credit only inside his room; den gate key.
  - Scholar Thimos' remains give the mushroom; four vocation gates.
  - Piles of bones give vocation gear once. They get **action id 47978 at startup**, because a position action would have blocked item use there.
  - Benjamin; Tibia Tales quest-log mission; two chests give 2 potions every 24 h.
  - Fixes on the way: Hector's bank answered every message while any topic was set; dropped-question rules.
  - **To confirm:** D-RM3..20, incl. D-RM16 (the ragged wolf corpse, by sight).
  | built + tested (`rm1`-`rm7`, `p3_hector_flow`, `p3_moon_hunts`, npc-regression); D-RM3..20 to confirm

## Rookgaard (incl. The Rookie Guard)
- L24 | `the_rookie_guard/mission12_into_fortress.lua` (ported) | Rookie Guard barrier nil guard. | built (ported)
- Q3-015 (L67) | `the_rookie_guard/mission12_into_fortress.lua` (+ others) | The tarantula trap used on an empty tile or in the inventory raised a Lua error. | built + tested (`q3015_edge_errors`)
- NPC-009 (L141) | `data/npclib/npc_system/npc_handler.lua` | `parseMessage` wrote placeholders into the shared message table: Vascalir's mission texts (and Al Dee's greeting, Twist of Fate prompts, steamship fares) kept the first player's name. | built + tested (`npc009_parse_message`)
- NPC-017 (L149) | `npc/vascalir.lua`, `seymour.lua` (+ others) | Vascalir's rat count and Seymour's dead-rat question and destiny were never shown; Seymour's reset node raised an error. | built + tested (`npc017_npc_say`)
- NPC-011 (L143) | `data/npclib/npc_system/custom_modules.lua`, `npc/dixi.lua` | Greet/farewell matcher undefined, so Rookgaard NPCs (Seymour, Dixi, Dallheim, Zerbrus) swallowed words like "hint"; Dixi's "Sir" check. | built + tested (`npc011_greet_matcher`)
- MAP-007 (L112) | `startup/tables/chest.lua` | The two Minotaur Hell chests in Rookgaard (uid clash) now have their own uid. | built + tested
- L458 | `npc/inigo.lua` | Inigo's Rookgaard send-off fixed (see Dawnport). | built + tested
- L415 (N3 batch 13) | `npc/old_rock_boy.lua`, `kizar.lua` | **Left for N4:** Asralius (the Rookie Guard death scene). | open

## Roshamuul Quest (Sandomo's inquisition gold)
- MON-010 (L125) | `data-otservbr-global/scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua` | Frazzlemaw and Silencer kills never counted (nil globals). They now use `Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws` / `_Silencers`. | built + tested (`mon010_roshamuul_kills`)
- Q2-025 (L165) | `data-otservbr-global/npc/sandomo.lua` | "add to my books" replaced the total record instead of adding to it. | built + tested (`q2025_sandomo_record`)
- L417 | `npc/dream_butterfly.lua`, `morax.lua` | Roshamuul NPCs got sound lines (no transcripts). | built + tested

## Shadows of Yalahar
- L390 (N2 dialogue) | `npc/milos.lua`, `boveas.lua`, `dreadeye.lua`, `scutty.lua` (+ 16 more) | Dialogue from transcripts. **Quest parts not built (follow-ups):** Shadows of Yalahar (Milos, Boveas, Dreadeye, Scutty). | built + tested (`n2_spawns` 134); quest open

## The Shattered Isles (Goroma)
- Q3-011 (L110) | `data-otservbr-global/scripts/quests/the_shattered_isles_quest/movement_teleport.lua` | The magic forcefield that asks for a sacrifice let everyone through: the four coal basins were looked up at script load, before the map exists. It now checks for the white, brown, green and dark mushroom on their basins, consumes them, and otherwise sends the player back. | built + tested (`q3011_goroma_sacrifice`)
- NPC-006 (L98) | `data-otservbr-global/npc/siflind.lua` | Siflind sold Dragha's spellbook (a Shattered Isles quest item) for 150; wrong id fixed (see Generic, shop rows). | built + tested (`npc006_shop_ids`)

## Soul War
- L24 | `lib/quests/soul_war.lua` (ported) | Bag chance nil guard. | built (ported)
- L43 | `data-otservbr-global/lib/quests/soul_war.lua` (Rotten Wasteland) | The area box was reversed, so Rotten Wasteland's area monster never applied. | built
- L44 | `soul_war/goshnar's_megalomania_purple.lua`, `goshnars_cruelty.lua`, `goshnars_greed.lua`, `goshnars_hatred.lua` | Their spawn functions never ran: Greed's immunity, state resets. | built
- Q2-020 (L63) | `data-otservbr-global/scripts/quests/soul_war/globalevent-ebb_and_flow_change_maps.lua` | Ebb and Flow: every map switch registered another map-load callback (about 720 zone re-sends per switch by the end of a day). Now one at startup. | built + tested (`q2020_ebb_and_flow`)
- MON-014 (L129) | `monster/quests/soul_war/normal_monsters/monk's_apparition.lua` | Reused Druid's Apparition's race 1946; now 2636. | built + tested (`mon014_apparition_race`)
- MON-019 (L134) | `monster/quests/soul_war/normal_monsters/*'s_apparition.lua` (5) | Experience 28,600 changed to 18,870. | built + tested (`mon019_experience`)
- L400 | `monster/quests/soul_war/normal_monsters/burning_hatred/symbol_of_hatred.lua` | Look id fixed (animated black crystal). | built
- L430 | `data-otservbr-global/scripts/quests/soul_war/soul_war_mechanics.lua`, `talkactions/god/zones.lua`... | `/removetaint` looked the taint up on the god (now the player). `/changeflowmap ebb` typo fixed. | built + tested (`a5_broken_commands`)

## Soulpit
- Q2-029 (L64) | `data-otservbr-global/scripts/quests/soulpit/soulpit_fight.lua` | A soul core used during another team's fight raised a Lua error instead of "Someone is fighting in the soulpit!". | built + tested (`q2029_soulpit_busy`)

## Spike Tasks
- L24 | ported | Fame points used a storage path that does not exist. | built (ported)
- Q2-017 (L107) | `data-otservbr-global/scripts/quests/spike_tasks/actions_lode_stone.lua` | The lodestone charged monoliths without Gnombold's task (unlimited fame and exp). It now works only during the task. | built + tested (`q2017_lodestone`)
- NPC-014 (L146) | `data-otservbr-global/npc/gnomux.lua` | The seven task tools were tied to nil globals (everyone could buy all). They now use `Storage.Quest.U10_20.SpikeTaskQuest.Spike_*_Main` value 0. | built + tested (`npc014_gnomux_shop`)
- Q2-016 (L162) | `.../spike_tasks/actions_ghost_detector.lua` | Ghost detector targets could be solid rock (half the runs stuck). Now only walkable tiles. | built + tested (`q2016_ghost_detector`)
- Q3-020 (L173) | `.../the_spike_tasks/movements_spike_teleport.lua` | **Teleports** into the divisions ignored `level = 80`. They now enforce Upper 25-49, Middle 50-79, Lower 80+. | built + tested (`q3020_spike_levels`)
- Q3-024 (L187) | `data-otservbr-global/lib/core/quests/catalog/003_spike_task.lua` | **Quest log** read storages nothing writes, so it never appeared. It now starts with the first fame point and shows fame points. Gnommander trades 100 for the Cave Explorer outfit and for each addon. | built + tested (`q3024_spike_quest_log`)

## Spirit Hunters
- Q2-031 (L167) | `data-otservbr-global/scripts/quests/spirit_hunters/actions_magical_device.lua` | `getStorageValue(Mission01 == 1)` read key 0 (always true), so the gravestone step worked without mission 1. Fixed; leaked globals made local; the "used items" message now shows after the third use. | built + tested (`q2031_spirit_meter`)

## Svargrond Arena
- Q2-018 (L108) | `data-otservbr-global/scripts/creaturescripts/others/login_events.lua`, `data-otservbr-global/scripts/quests/svargrond_arena/creaturescripts_player_death.lua` | The arena's player-death event was registered on nobody: a player who died in a pit walked back in for free and was teleported 10 minutes later from anywhere. It is now registered at login and cancels the pending kick. | built + tested (`q2018_arena_death`)
- L393 | `hall_of_fame.lua` | Winning on Warlord counts as a Hall of Fame quest first. | built + tested

## The Ancient Tombs
- Q2-012 (L85) | `data-otservbr-global/scripts/quests/the_ancient_tombs/actions_active_teleport_switches.lua` | Thalas' teleport needs 8 levers, but the counter started at -1 (8 pulls reached 7, nobody could enter). It now counts from 0. | built + tested (`q2012_thalas_levers`)
- Q2-013 (L86) | `.../the_ancient_tombs/movements_enter_mahrdis_room.lua` | Mahrdis' room could be entered only once. It now admits anyone who used the coal basin. | built + tested (`q2013_mahrdis_room`)

## The Cradle of Monsters (Vasko)
- L433 (Part D) | `data-otservbr-global/npc/vasko.lua` (new), `world/otservbr-npc.xml` (spawn 33783,32571,8), `lib/core/storages.lua` (`CradleOfMonsters.Access.Laboratory` 47906), `startup/tables/door_quest.lua`, `lib/core/quests/catalog/053_the_cradle_of_monsters.lua` (new), `catalog/init.lua`; `deploy/tests/d2_vasko.lua` | Mission 1 "Access to the Laboratory": Vasko takes the meat of ten bugs and a mushroom pie, and the Laboratory **quest door** (33792,32576,8) opens for that player. Quest Log entry in our own words. **Open (owner):** the deeper floors' doors (`Access.LowerIngol`) stay closed until the later missions exist. | built + tested (`d2_vasko`)

## The Dream Courts
- L24 | `the_dream_courts_quest/actions_bookOnTable.lua` (ported) | Storage typo. | built (ported)
- L41 | `storages.lua` | Key typos `IzcandarOutfit`, `PlagueRootTimer`, `RoseBush`; Faceless Bane `GlobalStorage.TheDreamCourts` (new 65100-65102). | built
- L44 | `the_dream_courts/bosses/faceless_bane.lua` | Faceless Bane's reset now runs (and resets the immunity tile counter). | built
- Q2-010 (L84) | `data-otservbr-global/scripts/quests/the_dream_courts_quest/actions_{colourfulMushroom,doorInvisible,magicalPaint,sequenceSkulls,oldLock}.lua` | The Seven Keys: the counter started at -1, so six keys reached 5 and the old lock never fitted. The keys now count from 0; the lock takes 6+ once. | built + tested (`q2010_seven_keys`)
- Q2-011 (L161) | `.../the_dream_courts_quest/actions_magicalPaint.lua` | The painted portal half 32104 used `item.getPosition()` (nil). Both halves now lead to 32114,32014,13. | built + tested (`q2011_painting_portal`)
- Q2-023 (L163) | `.../the_dream_courts_quest/actions_dreamscarLevers.lua` | **Dream Scar lever** had its own weekday-to-boss table (wrong on 6 of 7 days), so bosses were fought in the wrong arena and the entry checked the wrong timer. Alptramun's summon counter reset on the wrong day. | built + tested (`q2023_dream_scar_days`)
- MON-020 (L135) | `monster/bosses/izcandar_champion_of_summer.lua`, `izcandar_champion_of_winter.lua` | Corpse 25151 (a never-decaying wall) left walls in the Dream Courts arena; now corpse 6068. | built + tested (`mon020_izcandar_corpse`)
- MON-015 / MON-009 (L130 / L124) | `bosses/izcandar_champion_of_summer.lua` | Izcandar's loot id (incandescent crown) and spell constants. | built + tested

## The First Dragon
- Q3-004 (L90) | `data-otservbr-global/npc/tamoril.lua`, `data-otservbr-global/scripts/quests/the_first_dragon/movements_zorvorax_secrets.lua`, `actions_treasure_chest.lua` | Asking Tamoril again zeroed the dragon kills, Gelidrazah's access and the sites counter (Zorvorax locked for good). He now initialises once, the sites are recounted on every visit (repairing affected characters), and treasure chests opened before him count. | built + tested (`q3004_first_dragon`)

## The Hidden City of Beregar
- Q3-015 (L67) | `the_hidden_city_of_beregar/creaturescripts_pythius_the_rotten_kill.lua` (+ others) | Pythius killed with top damage from a summon raised a Lua error; the summon's owner is now teleported to the reward room. | built + tested (`q3015_edge_errors`)

## The New Frontier
- Q3-006 (L92) | `data-otservbr-global/scripts/quests/the_new_frontier/action_arena.lua` | Mission 9 (Mortal Combat) **arena lock** was released only when Tirecz died, so a failed team blocked the mission (and the outfit questline) for everyone; the 30-minute clear could throw out a later team. Fixed. | built + tested (`q3006_new_frontier_arena`, 1 bot)
- NPC-022 (L151) | `data/npclib/npc_system/custom_modules.lua` | The Farmine steamship discount for The New Frontier (Mission02 = 4) was missing: Brodrosch 160, Gurbasch 60. | built + tested (`npc022_new_frontier_discount`)
- L393 | `hall_of_fame.lua` | Mission 10 counts as a Hall of Fame quest first. | built + tested

## The Paradox Tower
- Q3-016 (L169) | `data-otservbr-global/scripts/quests/the_paradox_tower/movement_sacrifice_skulls.lua` | The skull sacrifice used an undefined storage key and showed a Krailos text. It now uses `Storage.Quest.U7_24.TheParadoxTower.FirstParadoxAcess`. | built + tested (`q3016_paradox_skulls`)

## The Postman Missions
- L41 | `storages.lua` | Postman travel discount (rank 3) storage key. | built
- NPC-022 (L151) | `custom_modules.lua` | The travel discount table knew only "postman" (new frontier added). | built + tested
- L393 | `hall_of_fame.lua` | Grand Postman counts as a Hall of Fame quest first. | built + tested

## The Secret Library
- L24 / L44 | `monster/quests/the_secret_library/bosses/grand_master_oberon.lua` | Oberon's loot name (ported); his insult-mechanic storages initialised by the spawn function. | built
- MON-008 (L123) | Oberon's Bile/Hate/Ire/Spite | Echo attacks healed (positive damage); fixed. | built + tested
- MON-015 (L130) | `quests/the_secret_library/bosses/thawing_dragon_lord.lua` | Ice cube loot id now 7441. | built + tested
- MON-021 (L136) | `monster/quests/the_secret_library/bosses/the_scourge_of_oblivion.lua`, `data-otservbr-global/scripts/quests/the_secret_library_quest/creaturescripts_kill.lua` (+ `monster/raids/giant_spider_wyda.lua`, `monster/bosses/mitmah_vanguard.lua`, `monster/quests/twenty_years_a_cook/bosses/dragon_hoard.lua`) | The Scourge registered a missing death event, so "Library Liberator" was granted nowhere; it now uses the Secret Library kill script. Wyda's event fixed. **Open:** nothing spawns Wyda, so "Someone's Bored" still has no source. Mitmah/Dragon Hoard events removed. | built + tested (`mon021_death_events`)
- Q3-009 (L168) | `monster/quests/the_secret_library/bosses/mazzinor.lua`, `.../wild_knowledge.lua` | Mazzinor's health event cancelled every hit, so there was no exp, bosstiary or reward share; it is no longer registered. The Wild Knowledge vortex handler is now on Wild Knowledge. | built + tested (`q3009_mazzinor`)
- Q3-018 (L171) | `.../the_secret_library_quest/the_lament_asuras/movements_elemental_portals.lua` | Asura portal bosses expelled teams after 100 min instead of 10. The ancient-map check was always true (it skipped the desk step). | built + tested (`q3018_asura_portals`)
- Q3-021 part (L174) | `.../the_secret_library_quest/library_area/actions_parchment.lua` | The Lokathmor parchment leaked a global `onUse`; now local. **Open:** Lokathmor and Ghulosh stay plain fights; their real mechanics are still missing. | built + tested (`q3021_parchment_global`); mechanics open
- L414 (N3 batch 12) | — | **Left for N4:** Oberon's phases. | open
- L434 | `monster/` the_blazing_rose, the_diamond_blossom, the_lily_of_night | Asura bosses' loot added by hand. | built

## The Thieves Guild
- Q3-001 (L88) | `data-otservbr-global/startup/tables/item.lua` | Mission 6 (Fishnapping): the fish-room **door** never had action id 51394, which the key and exit script wait for. The startup table now gives it. | built + tested (`q3001_fishnapping_door`)

## The Way of the Monk (Blue Valley)
- L24 | `the_way_of_the_monk/shrines.lua` (ported) | Shrines "Empathy"/"Power" on the wrong floor (blocked at the 5th shrine). | built (ported)
- NPC-002 (L74) | `data-otservbr-global/world/otservbr-npc.xml`, `npc/dahr-enpa_rahng.lua` | The Blue Valley NPCs were never spawned (Enpa Rudra, Enpa-Deia Pema, Bodh The Kan, Chesa, Saih, Dajcho, Dhar-Enpa Rahng) and neither was Ambassador Manop. Now at their TibiaWiki places; the name spelling is fixed. | built + tested (`npc002_blue_valley`)
- NPC-018 (L179) | 13 NPC files (ambassador_manop, bodh_the_kan, chesa_the_guardian, dahr-enpa_rahng, dajcho_the_monk, enpa_rudra, lothar, saih_the_guardian, kais, kendra, kendra_thais, oswald, sinatuki) | 32 keyword tables could never match ("blue valley", "three-fold path", "enpa-deia"...); now lowercase and escaped. | built + tested (`npc018_keywords`)
- `c09-monk-quest-everyone.diff` (L262, engine build) | `player_wheel.cpp` | The Way of the Monk's 10 wheel points go to every vocation that finishes it (15.00), together with the shrines change. | built + tested (suite `r4_monk_quest_knight`)
- L279 (engine build, datapack half) | `data-otservbr-global/scripts/quests/the_way_of_the_monk/shrines.lua` | C9 quest side: a character who never started stands at the first shrine, so every vocation can walk the Three-Fold Path (only monks started it, via Ambassador Manop). | built + tested (`p4_wheel_shrines` 11/11 per L651)
- L397 (tangential) | `custom_modules.lua` (`SpellTeaching`), `modules.lua`, `tibiaot_spell_levels.lua` | With `toggleLearnSpells` off, spells marked `needLearn` (monk shrine spells, wheel spells) are still earned. | built + tested
- L613 / L651 (Lunaris Client, tangential) | `modules/game_wheel` | The wheel window shows points by source, incl. "the monk quest". | built

## Their Master's Voice
- Q3-015 (L67) | `their_masters_voice/globalevents_their_master_voice_mad_mage.lua` (+ others) | The Mad Mage timed spawn used the monster before checking it (Lua error). | built + tested (`q3015_edge_errors`)
- Q3-012 (L111) | `.../their_masters_voice/globalevents_their_master_voice_mad_mage.lua` | The Mad Mage spawned every 4 h without checking the last one. It now waits. | built + tested (`q3012_timed_bosses`)
- Q3-022 (L175) | `data-otservbr-global/lib/quests/their_masters_voice.lua` | After the first run, the slime-gobbler waves never summoned the Mad Mage again (`mageSpawned` / participants never reset, id never stored). Fixed. | built + tested (`q3022_masters_voice`)

## Threatened Dreams
- Q3-017 (L170) | `data-otservbr-global/scripts/quests/threatened_dreams/event_raven_herb_bush.lua` | Raven herb (for Taegen) cooldown added milliseconds to `os.time()` (about 20.8 days); now 30 minutes. | built + tested (`q3017_raven_herb`)
- L407 (N3 batch 5, Ab'Dendriel) | `npc/tooth_fairy.lua` (+ amarie, benevola, lavirias, llathriel, roderick, ashari, repenter, demon_skeleton, the elves' farewell) | The Tooth Fairy talks (30 topics). **Left for N4:** her presents, map parts and tooth collection (Threatened Dreams); also Benevola's starving-wolf mission, Llathriel's wedding, the Mysterious Ornate Chest's puzzle. | built + tested (`n3_ab_dendriel` 179); quest parts open
- L408 (N3 batch 6) | `npc/grumpy_stone.lua` | **Left for N4:** the Grumpy Stone's back-scratching mission and map part (Threatened Dreams); Jimbin's offers. | open

## Tibia Tales
- L459 | `lib/core/quests/catalog/031_tibia_tales.lua` | Mission [17] "Ravenous Madness" added; the "Nomads Land" placeholder renumbered to [18]. | built + tested

## To Blind the Enemy
- Q3-013 (L65) | `data-otservbr-global/scripts/quests/to_blind_the_enemy_quest/mirror.lua` | Every mirror use outside the step raised a Lua error. The scrying crystal ball never came back, so only the first player per day could do the step; it is now recreated with its action id. | built + tested (`q3013_mirror`)

## Twenty Years a Cook (not built)
- MON-021 (L136) | `monster/quests/twenty_years_a_cook/bosses/dragon_hoard.lua` | Its nonexistent death event registration was removed. | built + tested
- L394 / L436 | `moon_hunts.lua` | **Open:** the Nimmersatt's Dragons hunt stays closed because "20 Years a Cook not built". | open

## Twenty Miles Beneath the Sea / Lower Glooth Factory and other quests whose NPCs exist without the quest (N2)
- L389 | `data-otservbr-global/world/otservbr-npc.xml` | 29 NPCs with a script but no spawn were added (incl. Gnomincia (teleport crystals), the seven Lower Glooth Factory staff, Mr Brandon, Guardian of the Deep Seas, Dr Merlay, Milos, Boveas, Dreadeye, Scutty, Cerebrir). **Not spawned (N2 follow-ups):** Menesto (offline tutorial, not on our map); A Frog, Grodrik, Jimmy, A Fading Memory and Gnominer ("their role is a quest we do not have"). | built + tested (`n2_spawns`); follow-ups open
- L390 | `npc/harkath_bloodblade.lua`, `sylvester.lua`, `eathar.lua` ... `mr_brandon.lua`, `dr_merlay.lua`, `guide_kunibert.lua`, `barney.lua`, `paolo.lua` | Dialogue for the N2 NPCs. Mr Brandon's "assist" shows the way into the maelstrom.
  - **Not implemented:** handing back his ring (Twenty Miles Beneath the Sea); Dr Merlay's letters; the Guardian's "assist"; Shadows of Yalahar.
  - Guide Kunibert: the Eclesius mission and the world-change list were left out on purpose.
  | built + tested (`n2_spawns` 134); quest parts open

## What a Foolish Quest
- Q3-014 (L66) | `data-otservbr-global/scripts/quests/what_a_foolish_quest/action_cat_basket.lua` | The cat basket spawned a nonexistent "Kitty" (Lua error); a Cat now jumps out for 10 s. | built + tested (`q3014_cat_basket`)
- Q3-002 (L89) | `data-otservbr-global/npc/sam.lua`, `.../what_a_foolish_quest/action_contract.lua` | Mission 9: Sam never recorded the contract, so nobody got past mission 9. He now records it, and the inkwell signs it. | built + tested (`q3002_sam_contract`)

## Wrath of the Emperor
- Q3-015 (L67) | `wrath_of_the_emperor/actions_mission02_firstcontact_repair_teleport.lua` (+ others) | Sacred coal used on a purified pool was lost; it now works only on the corrupted pool. | built + tested (`q3015_edge_errors`)
- NPC-023 (L177) | `data-otservbr-global/npc/a_sleeping_dragon.lua` | Mission 9 NPC used lookTypeEx 168 (unknown to the 15.11 client); now invisible (the map draws the dragon). | built + tested (`npc023_sleeping_dragon`)
- L393 | `hall_of_fame.lua` | Mission 12 counts as a Hall of Fame quest first. | built + tested

## Yalahar (Peter's gate)
- L426 (A3) | `data-otservbr-global/npc/peter.lua` (+ jorge, yana, rotem_valos, zethra, blind_orc); `deploy/tests/a3_npc_fixes.lua` | Peter (gate between the Factory and Trade quarters) teleported on "factory"/"trade" without "pass", and "trade quarter" after "pass" only got small talk. Now "pass"/"gate" asks, then a destination opens the gate (TibiaWiki). | built + tested (`a3_npc_fixes`)

## Norman the foreman, Desert Dungeon and other N3 quest leftovers
- L404 (N3 batch 2, Venore) | `custom_modules.lua` (`TownGuard`, `setAnyMessageAnswer`); 27 NPC files incl. `norman_the_foreman.lua`, `scott_the_scout.lua`, `frank_the_plank.lua`, `adrenius.lua`, `a_ghostly_guardian.lua`, `demonguard.lua` | 28 silent Venore NPCs now speak. **Left for N4:** Norman's daily jobs (and Scott's/Frank's delivery questions in their greetings); Adrenius' Netlios questions (Desert Dungeon). | built + tested (`n3_venore` 396); quest parts open
- L409 (N3 batch 7, Edron) | `npc/albert.lua`... | Tereban was an audit false positive (A Father's Burden runs through `tereban_functions.lua`). | built + tested
- L413 (N3 batch 11, Rathleton) | `npc/emily.lua`, `fillias.lua`, `kromrek.lua`, `roughington.lua` | **Left for N4:** Emily's news and letters from Henry (Dr Merlay's letters), Elbert (Glooth Bandits' capsules; not in the 15.11 client), Quandon's Ghost. | built + tested; open
- L414 (N3 batch 12, Farmine/Issavi/Krailos) | `npc/lizard_tunnel_guard.lua`, `tamed_lion.lua`, `guard_inurta.lua`, `guard_senet.lua`, `guide_meruka.lua`, `a_goblin_exile.lua`, `an_imprisoned_goblin.lua`, `grubokk.lua`, `nibble.lua`, `vuzrog.lua` | Talk only. **Left for N4:** Guide Meruka's guide services, Grubokk's revolt task, the Crowned Tree, the Empress (Kilmaresh), Oberon's phases (The Secret Library). | built + tested (`n3_farmine_issavi_krailos` 169); open
- L415 (N3 batch 13, Gray Beach/Nostalgia) | `npc/old_rock_boy.lua`, `kizar.lua` | **Left for N4:** Old Rock Boy's map mark (Blue Grotto) and Deepling news, the Peaceful Pooka's dream game, Asralius (Rookie Guard death scene). | built + tested (`n3_gray_beach_nostalgia_rookgaard` 33); open
- L417 (N3 batch 15) | `npc/dream_butterfly.lua`, `morax.lua`, `doctor_gnomedix.lua`, `gnomenursey.lua`, `bigfoot_soldier.lua`, percht sleighs | Sound lines only. **Left:** Larfion the Shaman, the Peaceful Pooka (dream game, N4). | built + tested

## N3 batches with no quest content (listed for completeness)
- L403 (N3 batch 1, Thais) | `custom_modules.lua` (`addBusyGreetKeyword`), `npc/towncryer.lua`, `lungelen.lua`, `prisoner.lua` | Busy/silent NPCs. No quest part. | built + tested (`n3_thais` 12)
- L405 (N3 batch 3, Carlin) | `npc/busty_bonecrusher.lua`, `blossom_bonecrusher.lua`, `bambi_bonecrusher.lua`, `arkarra.lua` | Guards' topics. Ghostlands illusions left (no lines). | built + tested (`n3_carlin` 138)
- L406 (N3 batch 4, Liberty Bay) | `npc/braden.lua` ... `percy_silverhand.lua`, `custom_modules.lua` (`setDefaultAnswer`) | Harvesters, Admiral Wyrmslicer etc. Treasure Island hunters left (no lines). | built + tested (`n3_liberty_bay` 350)
- L411 (N3 batch 9, Svargrond/Port Hope) | `npc/eirik.lua`, `fynn.lua`, `sirik.lua`, `clark.lua`, `yawno.lua` | Jarl Sven's guards etc. | built + tested (`n3_svargrond_and_port_hope` 320)
- L412 (N3 batch 10, Yalahar) | `npc/golem_guardian.lua`, `menacing_mummy.lua`, `orc_berserker.lua`, `a_grumpy_cyclops.lua`, `pyromental.lua`, `zirkon.lua` | Yalahar quarter NPCs never answer / one line. Frok, Kihil, Drog left. | built + tested (`n3_yalahar` 15)

---

## Bugs still OPEN / left for later / to confirm (quest-related)

1. **Kilmaresh:** Saideh's part (The Revenge of the Ogres) is not implemented: no cage-key script, broken puzzle teleports. (MAP-016/Q2-006, L71)
2. **Grave Danger:** the King Zelos finale "needs a real team to check the full fight". (Q2-024, L164)
3. **Forgotten Knowledge:** the bosstiary kill for a Time Guardian form kill is still missing; `TimeGuardianHealth` is unregistered. (Q1-016, L155)
4. **The Secret Library:** Lokathmor and Ghulosh's real mechanics are still missing (Q3-021, L174). Oberon's phases are N4 (L414).
5. **Cults of Tibia:** the quest log placeholder texts ("ASD", "INTERNAL MESSAGE") need the real texts. (Q1-024, L183)
6. **Achievement without a source:** "Someone's Bored", because nothing spawns Giant Spider Wyda. (MON-021, L136)
7. **Cults of Tibia:** Fleshslicer is left as it is (nothing spawns it). (MON-018, L133)
8. **Rotten Blood:** Bakragore's Final Taint drops stay out until the taint system exists. (L434)
9. **The Cradle of Monsters:** only mission 1 exists; the deeper Ingol doors (`Access.LowerIngol`) stay closed. (L433)
10. **Twenty Years a Cook:** not built; the Nimmersatt's Dragons Moon Hunt stays closed. (L394, L436)
11. **The Curse Spreads:** Daniel Steelsoul's "curse"/"moon"/"were" and the alpha leaders are N4. (L452)
12. **Isle of Destiny:**
    - The island route (getting a vocation, the festival tour, training weapons, the Weaponmaster, Kurt's passage) is N4.
    - Narai's line after three right answers: **to confirm**. (L416)
    - The Destiny Seer, Salbra and Willow are not spawned. (L389)
13. **Ravenous Madness:** D-RM3..20 **to confirm** (D-RM16: the ragged wolf corpse, by sight). (L459)
14. **Inigo:** the upstream bug report is not posted (owner). (L458)
15. **N2 follow-ups:** (L389, L390)
    - Not spawned: Menesto; A Frog, Grodrik, Jimmy, A Fading Memory, Gnominer (quests we do not have).
    - Quest parts not built: Shadows of Yalahar (Milos, Boveas, Dreadeye, Scutty), Dr Merlay's letters, the Guardian of the Deep Seas' "assist", Mr Brandon's ring (Twenty Miles Beneath the Sea), Guide Kunibert's Eclesius mission.
16. **N3 to N4 quest parts:**
    - Norman the foreman's daily jobs; Scott's/Frank's deliveries; Adrenius' Netlios (Desert Dungeon). (L404)
    - Benevola's starving-wolf mission; the Tooth Fairy's presents, map parts and tooth collection (Threatened Dreams); the Mysterious Ornate Chest puzzle; Llathriel's wedding. (L407)
    - The Grumpy Stone's mission and map part (Threatened Dreams); starting Brom's Duelling Arena fight. (L408)
    - Starting Shadowpunch's (L409), Brutus' (L410) and Roughington's (L413) fights.
    - Emily's letters (Dr Merlay), Elbert, Quandon's Ghost. (L413)
    - Guide Meruka's services, Grubokk's revolt task, the Crowned Tree, the Empress. (L414)
    - Old Rock Boy's Blue Grotto map mark, the Peaceful Pooka, Asralius (Rookie Guard). (L415, L417)
17. **N1 follow-ups:** quest-gated sales (Hjaern's shards, Jondrin's necrometer, Captain Haba's bait) and 20 quest/seasonal items no NPC trades. (L387)
18. **Not ported:** the task board and the quest-tracker packet formats (need the newer engine or the 15.25 client); the bounty talisman waits for the task board. (L24, NPC-003 L137)
19. **Choices, not sourced:** the Ravager heal interval of 10 s (Q1-017, L156) and the Rift Runner drop of 0.3% (Q1-015, L154).
20. **Map access:** the Oskayaat crack needs a map edit. Workaround only; not a quest. (MAP-015, L118)

Resolved later in the same file (not open):
- Hector's quest "not built" (L384) was built in L459.
- "Grimvale minis still 10 h" (L448) was fixed in L449.
- The Blind Orc's catch-all left as it was (L391) was fixed in L426.

---

## Search coverage

Method: PowerShell `Select-String` (case-insensitive, literal patterns) on `deploy\PATCHES.md`, giving line numbers. Then every candidate row was read in full with Read (offset/limit) or Get-Content:
- L15-L50, L58-L187 and L334-L459 read completely;
- L262, L267, L279 read;
- forge rows L289-L305 checked (they matched "quest" only through "request");
- L469-L672 checked by context and the candidate rows read: L482-L484, L572, L613, L625, L659, L660, L664-L668.

Lines matched per pattern (a line counts once per pattern):

| Pattern | Lines | Pattern | Lines | Pattern | Lines |
|---|---|---|---|---|---|
| quest | 168 | mission | 34 | questlog | 0 |
| quest log | 9 | storage | 36 | lever | 18 |
| chest | 22 | boss | 68 | teleport | 28 |
| actionid | 1 | action id | 7 | "aid " | 44 |
| uniqueid | 1 | unique id | 2 | "uid " | 9 |
| addon | 10 | outfit | 38 | mount | 34 |
| access | 9 | tutorial | 3 | arena | 13 |
| task | 28 | Inigo | 4 | Rookgaard | 5 |
| Dawnport | 11 | Isle of Destiny | 2 | Goblin | 3 |
| Norman | 1 | Peter | 2 | Yalahar | 5 |
| Ravenous | 2 | Curse Spreads | 1 | Grimvale | 17 |
| Cradle | 1 | Vasko | 1 | Narai | 1 |
| Soul War | 4 | Forge | 32 | achievement | 5 |
| Lion Sanctum | 8 | Ancient Feud | 13 | Moon Hunt | 10 |
| Killing in the Name | 1 | Inquisition | 5 | Pits of Inferno | 4 |
| Annihilator | 1 | Postman | 3 | Wrath of the Emperor | 3 |
| Warzone | 2 | Heart of Destruction | 3 | Dream Court | 4 |
| Feaster | 2 | Threatened Dreams | 2 | Primal | 2 |
| door | 10 | N3 | 24 | | |

Totals:
- **776** line matches summed over the patterns.
- **317** distinct lines matched any pattern (of 636 non-empty lines).
- **"quest" matches include "request"** (forge, payments and website rows): about 20 of the 168 are false positives.

Rows judged relevant: **197 distinct rows**. Each one appears at least once above, checked by script against this file; some appear under more than one quest heading. About 35 of them are tangential or "listed for completeness" and are marked as such above.
- **Datapack audit table (L58-L187), 130 rows:** 116 relevant. The 14 excluded as not quest-related: MAP-004 rented horses (L94), MAP-005 (L95), NPC-005 (L97), MAP-009 (L114), MAP-011 (L116), NPC-004 (L138), NPC-007 (L139), NPC-008 (L140), NPC-010 (L142), NPC-013 (L145), NPC-015 (L147), NPC-021 (L150), NPC-019 (L180), NPC-020 (L181).
- **Canary file table:** 9 rows (L16, L21, L24, L41, L42, L43, L44, L45, L46).
- **Engine build:** 2 rows (c09 L262, L279).
- **Launch changes:** 56 rows:
  - L343, L372, L373, L375, L376, L378, L384, L387, L389, L390, L393, L394, L397, L398, L399, L400;
  - the N3 batches L403-L417;
  - L424, L425, L426, L430, L433, L434, L435, L436;
  - An Ancient Feud L438-L452;
  - L458, L459.
- **Later sections:** 14 rows (L482, L483, L484, L572, L580, L613, L625, L651, L659, L660, L664, L666, L667, L668).

Excluded on purpose although matched:
- store outfit/mount offers (L32-L35, L395);
- forge rows (L49-L50, L285-L308; "request");
- VIP/founder outfit rows (L361-L367);
- PvP-arena Helper rows (L454, L620; "arena" = PvP zones, not quests);
- royal/town guard swearing rows without quest content (L391, L396, L422, L423);
- the Illuminator outfit fix (L431);
- spell-teacher rows (L397/L418/L427/L505/L550), except as a tangential note for the monk shrine spells;
- website/payment rows matching "request", "questions" or "transmission".

**No row found for:** Goblin Merchant (the "Goblin" matches are A Goblin Exile, An Imprisoned Goblin and Rhargu's goblin zombie cask), Inquisition quest scripts beyond the ported holy-water fix and Hall of Fame / storage examples, Annihilator (Hall of Fame only), Postman (storage key, discount and Hall of Fame only), Heart of Destruction beyond the five rows listed, Feaster of Souls beyond loot/damage rows, and the Exaltation Forge (no quest-related forge row).
