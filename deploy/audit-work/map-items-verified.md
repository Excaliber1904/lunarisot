# Map + items audit: verified findings

Verifier pass over the 16 findings in `findings.json`. I re-opened every cited file and line, re-queried the map with
`tools/mapaudit` (DUMP/FIND/BOX) and the auditor's flood-fill tool (`mapq`, source read first), and read the engine code in
`server/src` that each claim depends on. Result: all 16 confirmed, 0 refuted, 0 uncertain. Severity changed on 4 of them
(MAP-003 2->4, MAP-013 4->5, MAP-014 4->5, MAP-016 4->2).
Paths are relative to `C:/Users/svega/TibiaOT/`.

Engine facts I checked in `server/src` and used below:
- `Actions::getAction` (lua/creature/actions.cpp:222-254) tries the position first, then the unique id, then the action id, then the item id.
- `MoveEvents::getEvent` (movement.cpp:223) tries uid first, then aid, then item id. A position-registered step event gets `item` = a table with `uid = 0` (`Lua::pushThing(nullptr)`, lua_functions_loader.cpp:195), so `item.uid` is safe there.
- `Teleport::addThing` (game/movement/teleport.cpp:75) does nothing when the destination is 0,0,0.
- `Items::parseItemNode` (items.cpp:336) skips items.xml entries whose id is not in the client appearances, so for those ids `transformItem` returns early (game.cpp:3275). `Item::canDecay` (item.cpp:3452) is false when `decayTime == 0`. The appearances carry no decay data (items.cpp:233-259).
- `Game::playerRotateItem` (game.cpp:4855-4907) transforms into `rotateTo`. When the item type changes, `transformItem` calls `item->transform(newId, -1)` (game.cpp:3379). The -1 becomes a uint16 of 65535, so the new item is created by `CreateItem(id, 65535)` and a stackable one gets count `uint8(65535) = 255` (item.cpp:706-708).
- `Raid(name)` goes through `Encounter(name)`, which returns the already registered object and resets its stages (encounters.lua:90-115). `Raid.registry[name]` is overwritten (raids.lua:42). Scripts load in raw `recursive_directory_iterator` order with no sorting (scripts.cpp:105), which is alphabetical on NTFS.

---

## MAP-001 (sev 2, confirmed) Hero of Rathleton: Maxxen's machines and reward chest use ids that no script registers

- **Locations:** `server/data-otservbr-global/scripts/quests/hero_of_rathleton/actions_machines_professor_maxxen.lua:31` (`heroRathletonProfessor:aid(9299)`); `.../hero_of_rathleton/actions_reward.lua:20` (`heroRathletonReward:uid(24850)`); `.../movements_professor_maxxen.lua:70` (`ThirdMachines < 8` check); `.../ferumbras_ascension/actions_mysterious_scroll.lua:3` (extra impact).
- **Evidence:** map-ids.tsv has 8 strange machines (21743) with aid 24867 on floor 15 (33607,32031 ... 33673,32095) and the teleport with aid 24868 at 33662,32060,15. It also has chest 2472 with uid 9299 at 33707,32096,15, which is inside the reward room: the BOX shows it connected to the post-boss arrival tile 33707,32107,15 (`creaturescripts_bosses_kill.lua:14`). No script, startup table or runtime map uses aid 24867, aid 9299 or uid 24850. The other wings follow the same scheme and are registered correctly (aid 24861/24862, 24863/24864, 24865/24866). uid 9299 is outside quest_reward_common's uid ranges.
- **Impact:** Professor Maxxen can never be fought. His chest opens as a plain container, so the reward items, the "The Professors Nut" achievement and the Fast Way codes that PATCHES.md added are never given. The PATCHES.md Hero of Rathleton fix is therefore incomplete. There is also a knock-on effect the auditor did not list: the Ferumbras' Ascension Mysterious Scroll (Rift Runner mount) requires storage 24850 (`actions_mysterious_scroll.lua:3`), and only this chest sets it, so that mount cannot be obtained either.
- **Fix:** `actions_machines_professor_maxxen.lua:31` -> `aid(24867)`; `actions_reward.lua:20` -> `uid(9299)`.
- **Reason:** the ids on the map and the ids in the scripts were checked directly and are mismatched; the engine never dispatches either registration.

## MAP-002 (sev 2, confirmed) Laguna Islands unreachable: the Meriana sea turtle has no uid 3206

- **Locations:** `server/data-otservbr-global/scripts/movements/teleport/turtles.lua:2,20,28,42`; turtle at 32340,32537,7 (next to Marina, `world/otservbr-npc.xml:1947-1948`).
- **Evidence:** a DUMP of 32340,32537,7 shows only item 5756 (items.xml:15522, type teleport). It has no aid or uid in map-ids.tsv. uid 3206 appears on no map item, in no startup table and in no runtime map. The return turtle 3207 sends players to 32340,32538 and the access-denied spot is 32340,32540, so this is the 3206 turtle. The Laguna turtles 3207-3213 are on the map. The only Lua teleport into the islands is Erayo's house guard, which is itself on the islands. Teleport destination 0,0,0 makes the engine do nothing.
- **Impact:** the Laguna Islands cannot be reached even with `AccessToLagunaIsland`. This also blocks Erayo (NPC at 32518,32911,8, Assassin outfit addons) and the Laguna thornback tortoise hunt (Grizzly Adams task).
- **Fix:** in turtles.lua add `turtles:position(Position(32340, 32537, 7))` and resolve the key as `local uid = item.uid; if position == Position(32340, 32537, 7) then uid = 3206 end`. `item` is a `{uid=0}` table for position events, so this is safe. Then use `uid` in lines 20 and 28. Alternative: an `ItemUnique` startup entry `[3206] = { itemId = 5756, itemPos = { x = 32340, y = 32537, z = 7 } }`, which `loadLuaMapUnique` can set.

## MAP-003 (sev 4, corrected from 2, confirmed) Roshamuul Mines unreachable: 36 ruined stairs have no destination and no handler

- **Locations:** `server/data/items/items.xml:40526-40528` (20142-20143 type teleport); `world/otservbr.otbm` (36 stairs at 33659-33724,32257-32295,8-11 and 33684-33720,32397-32417,6-8); `scripts/world_changes/nightmare_isles.lua:75-91` (handles only the Nightmare Isle set).
- **Evidence:** FIND lists 54 ruined stairs. The 17 Nightmare Isle ones with aids 64103-64128 are handled; the 36 Roshamuul ones have no aid, no uid and destination 0,0,0. Flood fills of the mine pockets on floors 8, 9, 10 and 11 find no exits other than these stairs. The only other ways out are "strange stairs" going up (20254) and a floor-10 teleport to 33554,32439,15, and neither leads in. The floor-7 area above the strange stairs has no down-exit, and the surface region with the entry stairs at 33687,32404,7 only has ramps. No script position falls inside the pockets. 65 spawns (37 Feversleep, 28 Terrorsleep) are inside.
- **Why the severity is lowered:** no scripted quest step is inside the pockets. The Roshamuul quest scripts' positions and items are elsewhere. Feversleep and Terrorsleep also spawn in the southern cave (33660-33730,32340-32390, floors 8-10), and my flood fill shows that cave is reachable (floor-7 region with ramps and a rope ladder). TibiaWiki says part of the Roshamuul quest happens in the mines, but nothing in this datapack implements it there. What remains is an unreachable hunting area, i.e. behaviour that differs from real Tibia.
- **Fix:** add a position-registered stepin MoveEvent for the 36 stairs with a destination table (each stair to its counterpart on the adjacent floor). Pair them with the BOX/flood output and check in game. No map edit is needed.

## MAP-004 (sev 3, confirmed) Rented horses never expire because the check loop uses `break`

- **Locations:** `server/data-otservbr-global/scripts/globalevents/others/check_mount.lua:13-15`; `npc/appaloosa.lua:97-99`; `npc/palomino.lua:100`.
- **Evidence:** `if timer < 1 or timer >= os.time() then break end` leaves the loop for every player as soon as one player has no expired rental. This globalevent is the only code that removes mounts 22, 25 and 26.
- **Impact:** with other players online, a 500 gp 24-hour rental becomes a permanent mount. Renting again after the timer passes can add the other Rented Horse mounts.
- **Fix:** skip instead of break: `if timer >= 1 and timer < os.time() then ... end`.

## MAP-005 (sev 3, confirmed) items.xml `rotateTo` typos turn store furniture into other items

- **Locations (attribute lines):** `server/data/items/items.xml:51150, 51160, 51170, 51180` (verdant bed 26096-26099), `:65582` (pair of bellows 35181), `:62636` (heart chair 33039), `:62610` (heart cabinet 33033), `:65175` (cupboard 34276), `:70749` (Zaoan cabinet 37782), `:35233` (drawer 17358). Store offers: `data/modules/scripts/gamestore/catalog/beds.lua:120`, `house_decorations.lua:1380`, `house_furniture.lua:111, 300, 309, 1056`.
- **Evidence:** the client flags confirm that all of these sources are rotatable in 15.11 (out/apps.tsv from the client appearances). The targets are 23398 decoration kit, 23399 mailbox, 23396 "your store inbox", 23397 (not in the client, so the rotation does nothing), 3182 holy missile rune, 33040 bat, 33034 heart table, 34277 and 37883 (not in the client) and 17356 wardrobe. The partner orientations close the cycle on the ids in the fix below, and every other store bed uses the same south<->east, north<->west scheme.
- **Corrections to the impact (worse than reported):** the bellows are type NONE and the rune is type RUNE, so the rotation goes through `item->transform(3182, -1)`. That creates `Item(3182, 65535)`, and the stackable rune gets count 255: one Pair of Bellows (250 coins) becomes a stack of 255 holy missile runes. The heart cabinet (a container) becomes a non-container heart table through `Item::transform`, which drops the cabinet's contents. Verdant bed halves become a wrapped kit without an unwrap id, a working mailbox, or a store-inbox container. I derived this from code reading; a quick test on a staff character would confirm it.
- **Fix:** 26096->26098, 26097->26099, 26098->26096, 26099->26097, 35181->35182, 33039->33036, 33033->33032, 34276->34278, 37782->37783, 17358->17357.

## MAP-006 (sev 3, confirmed) Three Bounac chests (aid 2000 with uid 5000/5001/5002) hand out three quest keys

- **Locations:** `server/data-otservbr-global/scripts/actions/system/quest_reward_common.lua:154, 264-266`; `startup/tables/chest.lua:88-110` (ChestUnique[5000]-[5002]); `src/lua/creature/actions.cpp:236-248`.
- **Evidence:** map-ids.tsv has chests with aid 2000 plus uid 5000, 5001 and 5002 at 32411,32460,6, 32475,32493,7 and 32436,32483,6. The uid is dispatched before the aid, and quest_reward_common owns uids 5000-9000, so it runs `ChestUnique[5000..5002]`: the Deeper Fibula key (storage Key.ID3980), the Panpipe key (ID4055) and the Dawnport key (ID0010). No startup table re-assigns these three chests.
- **Impact:** the Bounac chests give unrelated quest keys, which skips those quests and marks the real key chests as looted. The chests' own contents are never given.
- **Fix:** renumber ChestUnique [5000]-[5002] to free uids in 5000-9000 (not in map-ids.tsv, not elsewhere in ChestUnique). The storages stay the same, so players who already looted keep their state. The map chests then fall through to quest_system1 through aid 2000.

## MAP-007 (sev 4, confirmed) ChestUnique duplicate keys [6117] and [6121]: two Rookgaard chests are never set up

- **Locations:** `server/data-otservbr-global/startup/tables/chest.lua:1182` vs `:1190` ([6117] Captain Iglues vs Combat Knife), `:1224` vs `:1233` ([6121] minohell2 vs minohell3).
- **Evidence:** the later key wins in the Lua table constructor. DUMP shows chest 2472 at 32039,32121,13 and box 2473 at 32127,32065,12, both without aid or uid.
- **Impact:** Captain Iglues' treasure and the second Minotaur Hell chest cannot be looted.
- **Fix:** give the first entry of each pair a free uid in quest_reward_common's range.

## MAP-008 (sev 4, confirmed) Falcon Bastion treasure chests can be looted only once per character

- **Locations:** `server/data-otservbr-global/startup/tables/chest.lua:1083-1130` (6105-6110: `storage = ...ChestsTimer.*`, `time = 24`, no `timerStorage`); `scripts/actions/system/quest_reward_common.lua:183` (empty once storage >= 1), `:100` (sets storage to 1), `:217` (`timer = setting.timerStorage` is nil); latent KV bug at `:92/:135` (writes key "params.questName") vs `:178` (reads "timer").
- **Evidence:** no ChestUnique entry defines `timerStorage` anywhere, so `time` is ignored. TibiaWiki (Falcon Bastion) says the brass-shod chests can be used "once every 20? hours".
- **Fix:** for entries with `time`, store `os.time() + time*3600` in `setting.storage` and treat the chest as empty only while that value is greater than `os.time()`, instead of the `>= 1` test. Also fix the KV key to `"timer"` on lines 92 and 135.

## MAP-009 (sev 4, confirmed) Monster corpses that never decay

- **Locations:** `monster/demons/hellhunter_inferniarch.lua:32` (49994), `spellreaper_inferniarch.lua:32` (49990), `monster/humanoids/pirat_bombardier.lua:32` (35384), `pirat_mate.lua:32` (35388), `monster/constructs/goggle_cake.lua:32` (48271), `monster/magicals/nibblemaw.lua:34` (48259), `elementals/honey_elemental.lua:32`, `slimes/chocolate_blob.lua:32`, `fey/*` (cream_blob, fruit_drop, truffle, truffle_cook, angry_sugar_fairy), `bosses/sugar_daddy.lua:24`, `raids/glooth_bomb.lua:19`; `data/items/items.xml:80550` (48267 decays to 48296, which is not in the client), 48266->48295 and 48268->48297 (same), and the weretiger/elder bloodjaw chain ending at 43666 (no items.xml entry).
- **Evidence:** all the corpse ids above exist in the 15.11 appearances (container, corpse) but have no items.xml entry. `Creature` calls `corpse->startDecaying()` (creature.cpp:705), but `canDecay()` is false with `decayTime` 0. Spawn counts: Hellhunter 285, Spellreaper 361, Pirat Bombardier 63, Pirat Mate 69, Candy Horror 31, Goggle Cake 30, Nibblemaw 27. Weretiger and Elder Bloodjaw have no map spawns.
- **Impact:** corpses (with their loot) stay until the daily restart (toggleSaveIntervalCleanMap=false), so they pile up on popular spawns and show nameless corpses.
- **Fix:** add items.xml entries (name, containerSize, decayTo/duration chain as on TibiaWiki or current Canary) for the ids that exist in the 15.11 client, and point 48266/48267/48268 at an existing stage.

## MAP-010 (sev 4, confirmed) Undead Cavebear raid reuses the Draptor raid's name and zone

- **Locations:** `server/data-otservbr-global/scripts/raids/monsters/undead_cavebear.lua:1,4`; `draptor.lua:1,4`; `data/libs/systems/raids.lua:22-43`; `data/libs/systems/encounters.lua:90-115`.
- **Evidence:** both files use `Zone("farmine.draptor")` and `Raid("farmine.draptor")`. The second `Raid()` call gets the same Encounter object back, which clears the first file's stages. The zone gets both areas. On NTFS, undead_cavebear.lua loads after draptor.lua.
- **Impact:** on this Windows setup the Draptor raid (Draptors and Grand Mother Foulscale, the only way to tame the Draptor mount) never runs, and Undead Cavebears can spawn in either area. On Linux the loser depends on directory order.
- **Fix:** give undead_cavebear.lua its own names, e.g. `Zone("<area>.undead-cavebear")` and `Raid("<area>.undead-cavebear", ...)`.
- **Related, not reported:** `scripts/raids/thais/{rats,wild_horses}.lua` and `scripts/raids/monsters/{rats,wild_horses}.lua` also share names but have different configs, so one silently overrides the other.

## MAP-011 (sev 4, confirmed) Magic gold converter only searches the store inbox

- **Locations:** `server/data/scripts/actions/items/magic_gold_converter.lua:42-43`.
- **Evidence:** it checks `getItemCount` over the inventory but converts only inside `player:getStoreInbox()`, where coins cannot be placed. It is a store offer (`extras_usefull_things.lua:70-72`). It re-arms itself every 300 ms while active and never uses up charges.
- **Fix:** convert in the backpack: `local bp = player:getSlotItem(CONST_SLOT_BACKPACK); if bp and bp:isContainer() then findAndConvertCoins(player, bp, converter) end`.

## MAP-012 (sev 4, confirmed) Kazordoon's second lift: levers with aid 50013/50014 have no script

- **Locations:** `server/data-otservbr-global/scripts/actions/kazordoon/elevator_lever.lua:1-4, 16, 32`.
- **Evidence:** map-ids.tsv has lever 2772 with aid 50014 at 32634,31939,2 and lever 2772 with aid 50013 at 32632,31939,8. BOX: the lift cell 32633,31939 is walkable on both floors. On floor 8 the lever is west of the cell, so the script's `toPosition.x - 1` would miss the player there. Nothing else handles these aids or positions; the generic `decay_to.lua` only flips the lever.
- **Fix:** add per-lever entries with a fixed cabin position and destination (`[50014]` cabin 32633,31939,2 -> 32633,31939,8; `[50013]` cabin 32633,31939,8 -> 32633,31939,2), look up the player on the configured cabin tile, and register both aids. Note that the current logic teleports only when the lever ends as 2772, i.e. on every second pull.

## MAP-013 (sev 5, corrected from 4, confirmed) Queen of the Banshees third seal: hint effects are sent to floor 14

- **Locations:** `server/data-otservbr-global/lib/quests/the_queen_of_the_banshees.lua:39-79` (all `effectPosition` entries use z = 14); `scripts/quests/the_queen_of_the_banshees/action-3-third_seal_lever.lua:27-28`.
- **Evidence:** BOX 32210-32224,31838-31852: the floor-14 tiles at x 32211-32221 do not exist. The same x/y on floor 15 is the seal room (switches at x=32220, coal basins at 32214-32216,31850,15).
- **Why the severity is lowered:** the effects are still sent to players on floor 15 (within 2 floors), and with nothing above them the client probably draws them one floor up, shifted one tile diagonally, rather than hiding them. Wrong order just shows an energy hit, so the puzzle stays solvable. This is polish. An in-game test would show whether the patterns appear misplaced or not at all.
- **Fix:** change z = 14 to z = 15 in the five lists.

## MAP-014 (sev 5, corrected from 4, confirmed) raids_schedule.lua starts raids by names that do not exist

- **Locations:** `server/data-otservbr-global/scripts/globalevents/others/raids_schedule.lua:1-24, 44`; `raids/raids.xml`; `src/lua/functions/core/game/game_functions.cpp:751-758`.
- **Evidence:** of the scheduled names, only "Orc Backpack" is in raids.xml. The others (Midnight Panther, Draptor, Undead Cavebear, Titanica, Halloween Hare) return NOSUCHRAIDEXISTS silently. The Friday 06:00 slot also coincides with `globalServerSaveTime = "06:00:00"` and shutdown (config.lua:528-529).
- **Why the severity is lowered:** fixed weekly raid times are an OTServBR addition, not real-Tibia behaviour. The mount raids already run randomly through the Lua raid system, as in Tibia. Nothing players would expect is lost, apart from a possible seasonal Halloween Hare.
- **Fix:** delete the dead entries. Do not force the Lua raids at fixed times, which would not match real Tibia.

## MAP-015 (sev 4, confirmed, not fixable on v3.6.1 without a map edit) Oskayaat crack teleports to a tile that does not exist

- **Locations:** `server/data-otservbr-global/scripts/actions/object/rope_down.lua:13-22`.
- **Evidence:** 33014,32983,7 holds the crack 43902. On floor 8, BOX 33000-33030,32965-32995 has no tiles south of y 32979, and issues-lua.txt reports the destination missing on every map. `teleportTo` fails, the handler returns nil, and the player gets "You cannot use this object."
- **Fix:** the area below needs a map edit. As a workaround, remove the registration or send players to an existing Oskayaat spot.

## MAP-016 (sev 2, corrected from 4, confirmed) Quest registrations for action and unique ids that exist nowhere

- **Locations:** as listed by the auditor. All 17 lines were re-read and are current, for example `kilmaresh_quest/actions_basin.lua:14 basin:uid(57527)`, `actions_scissors.lua:15 scissors:uid(uniqueid)` (an undefined global, so it registers uid 0), `movements_tpvoc.lua:45`, `movements_firetp.lua:103`, `movements_steptile.lua:29`, `in_service_of_yalahar/actions_reward.lua:44` (30091), `grave_danger_quest/*` (36568, 36569, 14561), `their_masters_voice/movements_entrance.lua:8` (47710), `liquid_death/movements_bossWay.lua:40` (4901), `the_lost_brother/actions_asura_mirror.lua:8` (12441), `the_hidden_city_of_beregar/moviments_gap.lua:15` (50111), `others/actions_calassa_comb_door.lua:17` (50161), `elemental_spheres/movements_aoe_teleport_out.lua:18` (9029), `dangerous_depth/actions_crude_lava_pump_achievements.lua:64` (57303), `deeplings_worldchange/movements_deepling_bosses.lua:28` (28574-28576). The Kilmaresh uids also include `actions_peeler.lua:15` (57518), `actions_coruja.lua:13` (57525), `actions_sangra.lua:13` (57526), `actions_tortoise.lua:15` (57528), `actions_lyre.lua:15` (57529), `actions_cagekey.lua:15` (57530), `actions_tumulo.lua:14` (57543) and `actions_tumuloerro.lua:14` (57544).
- **Evidence:** none of the ids is in map-ids.tsv, in any runtime-map special tile, in any startup table or `storages.lua` value, or in any `setActionId` call.
- **Why the severity is raised:** at least one entry is a real quest blocker. Kilmaresh (OTServBR's own version): Kallimae (`npc/kallimae.lua:81-136`) sends players to Yonan, Narsai, Shimun and Tefrit. Their ingredients need the ritual scissors (31327) and bark peeler (31328) (`actions_scissorsfun.lua:286`, `actions_peelerfun.lua:16`). Those items come only from the dead `scissors:uid(uniqueid)` and `peeler:uid(57518)`, and appear in no NPC shop and no loot table. The follow-up steps (owl 57525, blood 57526, basin 57527, which lead to Twelve.Boss and Alyxo's boss missions) are also dead. So the Kilmaresh storyline stops after The Empress (Favor 11).
- **Other confirmed impact:** In Service of Yalahar has only chests 3088-3090 on the map (32776,31204-31208,7), so monks never get the Yalahari footwraps choice (sev 4). A `CreateItemOnMap` plus `ItemUnique` startup entry can add the chest without a map edit.
- **Still to check in game:** whether the remaining entries (Grave Danger doors and fire wall, Their Master's Voice entrance, Liquid Death, Lost Brother mirror, Beregar gap, Calassa door, Elemental Spheres exit, Dangerous Depth achievements, deepling boss tiles) lose content, or whether the map works around them.
- **Latent errors to fix together with the ids:** `movements_tpvoc.lua:32` uses the undefined `vocacoes` (should be `vocation`), and `their_masters_voice/movements_entrance.lua:4` calls `Entrance_onStepIn`, which is defined nowhere. Both would raise Lua errors as soon as their aids exist.
- **Fix:** per quest, assign the ids at startup (ItemAction/ItemUnique/CreateItemOnMap) or register by position. Kilmaresh first. Fix the two latent errors in the same change.

---

## Auditor's coverage (from findings.json)

**Fully checked:** all 91 issues-lua.txt lines triaged; all issues-spawn-npc (18), issues-waypoint (2) and issues-teleport-runtime (9) lines; the non-0,0,0 issues-teleport lines (20); the 1503 teleports with destination 0,0,0 classified (542 handled, 36 with ids but no step handler, 925 without ids; the 12 largest clusters flood-filled); every Action/MoveEvent/Weapon registration (1407) cross-referenced with map ids, startup tables, Storage keys and runtime setters; duplicate keys in startup tables; items.xml reference attributes (decayTo, transformEquip/DeEquip, rotateTo, sex transforms, wrapableTo, writeOnceItemId) vs items.xml and 15.11 appearances, rotate chains, corpse decay chains; houses xml vs map; a hand read of the listed globalevents, world_changes, custom scripts, doors, potions, gold items, quest_system1, quest_reward_common, the Kazordoon lifts and wagons, Rookgaard, Oramond, turtles, Fibula, Yalahar, walkback, special tiles, Oskayaat and rope_down.

**Scanned only (script):** issues-spawn-monster.txt (774; 263 no-ground in the duplicate region, 511 blocked grouped, 103 without a walkable neighbour, not reported); floor-change destinations (57 DEST-MISSING, about 100 DOWN-NO-TILE-BELOW, spot-checked only); 544 unhandled aid/uid map items (sampled); Lua method/global existence check; file lists of data/scripts/actions/items and otservbr actions/other, tools, valuables; 5 houses without doors.

**Not covered:** a full read of data/scripts/actions/items/* and otservbr actions/other/*, mounts.lua, arena, soulpit, Roshamuul prison, deeplings world change, the mummy's curse; otservbr creaturescripts (26 files), bestiary_charms.lua, reward_chest.lua, discord_webhook.lua; items.xml weapon and equipment values vs TibiaWiki; the 4570 items.xml-only ids and the 380 client pickupables without an items.xml entry, which were counted but not traced; depots and mailboxes; per-entry quest content for MAP-016.

## Verifier's coverage

- **Re-verified by hand:** every cited file and line for all 16 findings; map facts through mapaudit DUMP/FIND/BOX (Maxxen room, Meriana turtle, ruined stairs, Kazordoon lifts, Banshee seal room, Oskayaat, Rookgaard chests); reachability through flood fills (Roshamuul mines pockets, the floor-7 area above them, the southern Roshamuul cave, Laguna destinations); engine behaviour in server/src (actions.cpp, movement.cpp, teleport.cpp, game.cpp rotate/transform, item.cpp transform/CreateItem/canDecay, items.cpp parse, decay.cpp, scripts.cpp load order, game_functions.cpp startRaid); raids/encounters libraries; TibiaWiki for the Roshamuul Mines and the Falcon Bastion chest timer.
- **Checked only partly:** MAP-016: the Kilmaresh chain and the Yalahar chest were traced; the other entries' in-game impact was not. MAP-005: the 255-rune stack and the cabinet content loss come from code reading, not an in-game test. MAP-013: client rendering of floor-14 effects was not tested.
- **Not re-done:** the auditor's exhaustive scans (registrations cross-reference, items.xml attribute scan, spawn scan). I reused their outputs only as pointers and re-checked each cited item myself.
