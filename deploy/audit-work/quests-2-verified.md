# Quests F-T: verified findings

The verifier re-opened every cited file and line, checked the engine source (`server/src`), `deploy/PATCHES.md`, the map (`logs/mapaudit-baseline-20260927/map-ids.tsv`, and fresh mapaudit DUMP/BOX/FIND runs in the scratch dir), the startup tables, and upstream Canary where it mattered.

**Tally:** 31 findings. 28 confirmed (6 with corrected severity or impact), 3 refuted (Q2-015, Q2-028, Q2-030), 0 uncertain.

---

## Severity 1: Lua errors / stability

### Q2-001: Hero of Rathleton, Glooth Horror split uses an undefined `targetMonster`
- **Severity:** 1
- **Locations:**
  - `data-otservbr-global/scripts/quests/hero_of_rathleton/creaturescripts_glooth_horror.lua:14`
  - `.../creaturescripts_bosses_kill.lua:7-10,54-58`
  - `.../movements_glooth_horror.lua:9`
  - Monster files `feeble/weakened/glooth/strong_glooth_horror.lua:56`
- **Evidence:** Line 14 does `Game.createMonster(config[i].monster, targetMonster:getPosition(), true, true)`. Every `targetMonster` in `data/` and `data-otservbr-global/` is a `local` in another file, so the global is nil.
- **Player impact:**
  - When the Feeble Glooth Horror dies, the script errors and nothing spawns.
  - The Empowered Glooth Horror never exists, so `RathletonBossDeath` never opens the teleport at 33545,31955,15.
  - The rest of Hero of Rathleton is blocked.
- **Fix:** `creature:getPosition()`. Upstream main has the same bug.

### Q2-003: Heart of Destruction, Crackler polarity is dead and the vortex script errors on empty tiles
- **Severity:** 1
- **Locations:**
  - `data-otservbr-global/scripts/quests/heart_of_destruction/creaturescripts_crackler_transform.lua:1,7`
  - `.../movements_vortex_crackler.lua:41-42,52-53,63-64,74-75`
  - `.../creaturescripts_depolarized_death.lua:15-16,28-33`
  - `.../movements_teleport_heart.lua:23-27,34-47`
  - `.../creaturescripts_heart_boss_death.lua:83-89`
- **Evidence:**
  - `local cracklerTransform = CreatureEvent("CracklerTransform")` shadows the global flag, so `if cracklerTransform == true` compares the CreatureEvent object and is never true.
  - `Tile(pos):getTopCreature()` returns nil on an empty tile, and `nil:isPlayer()` errors.
  - 14322 (Rupture access) is written only by `DepolarizedDeath`.
  - Rupture's death writes 14327, which Eradicator and Outburst need.
- **Player impact:**
  - The Cracklers room can never be completed.
  - Rupture, Eradicator, Outburst and World Devourer are then unreachable.
  - A Lua error is logged on most vortex steps.
- **Fix:**
  - Rename the local (for example `cracklerTransformEvent`).
  - Guard with `if playerTile and playerTile:isPlayer()`.

### Q2-019: Hero of Rathleton lava room, leftover and duplicated `checkCounter` events
- **Severity:** 1
- **Locations:**
  - `data-otservbr-global/scripts/quests/hero_of_rathleton/movements_lava.lua:11-61,92-101`
  - `.../actions_raging_corpse.lua:6`
- **Evidence:**
  - On failure, `LavaChange` is set to 0 and `stopEvent(checkCounter)` receives a function, so it stops nothing (`luaStopEvent` looks up id 0).
  - The remaining events run with storage 0, and `changes[0].centerPos` errors.
  - **Added by the verifier:** `LavaRunning` is set only 30 s after the first entry (line 93). Every team member who steps in during those 30 s schedules another 7 `checkCounter` events.
  - With 2 or more entrants, the second event at minute 1 sees `LavaCounter` already reset to 0 (line 59), fails the run and teleports everyone out. The rest then error on `changes[0]`.
- **Player impact:**
  - Lua errors on every failed run.
  - Stale events hit the next group's run.
  - The lava room can in practice only be completed solo.
- **Fix:**
  - Set `LavaRunning = 1` immediately on the first entry.
  - Store the 7 event ids and stop them on success or failure (or guard `if not changes[storage] then return end`).
- **Same "running flag set 3 minutes later" pattern, not verified in game:**
  - `movements_deep_terror.lua:57-61`
  - `movements_glooth_horror.lua:63-67`
  - `movements_professor_maxxen.lua:78-83`
  - These give one duplicate wave chain per entrant.

### Q2-020: Soul War Ebb and Flow, a new EventCallback on every map switch, never removed
- **Severity:** 1 (confidence medium on how large the stalls are)
- **Locations:**
  - `data-otservbr-global/scripts/quests/soul_war/globalevent-ebb_and_flow_change_maps.lua:41-48,82-93,157-167,196`
  - `data-otservbr-global/lib/quests/soul_war.lua:485,492-494,510-519`
  - `src/lua/functions/events/event_callback_functions.cpp:29-33`
  - `src/lua/callbacks/events_callbacks.cpp:31-61`
  - `src/game/zones/zone.cpp:53-58,301-313`
- **Evidence:**
  - `EventCallback(name, true)` sets `skipDuplicationCheck`, so `addCallback` appends a new callback on every switch.
  - v3.6.1 EventCallback has only `type` and `register`, so `callback.unregister` is nil and the cleanup is a no-op.
  - The map switches every 2 minutes, which gives about 720 callbacks per day.
  - `Game.loadMap` is async (`game_functions.cpp:295-299`), so every registered callback whose path matches runs `updateZonePlayers()`. That is `reloadZone`, an `addArea` over about 30k positions plus `Zone::refresh` over all zone positions, followed by `sendCreatureAppear` for each player.
  - The growth is bounded by the daily shutdown (`config.lua:528 globalServerSaveShutdown = true`).
- **Player impact:** Dispatcher stalls every 2 minutes that grow over the day while anyone is in the Ebb and Flow zone.
- **Test:** Late in the uptime, with a player in the zone, time a map switch.
- **Fix:** Register one `mapOnLoad` callback at startup that dispatches on `mapPath`. Remove the per-switch registration.

### Q2-029: Soulpit, undefined `creature` on the active obelisk
- **Severity:** 1 (small impact)
- **Location:** `data-otservbr-global/scripts/quests/soulpit/soulpit_fight.lua:29-31`
- **Evidence:**
  - `creature:sendTextMessage(...)` inside `soulPitAction.onUse(player, ...)`.
  - No global `creature` exists: the only top-level assignments of that name are locals in fluids.lua, actions_yakchal.lua and globalevents_dreamCourts.lua.
- **Player impact:** A Lua error, and no "Someone is fighting" message.
- **Fix:** `player:sendTextMessage`.

---

## Severity 2: progression blockers

### Q2-002: Hero of Rathleton, Maxxen machines and Maxxen's chest registered on the wrong ids; the PATCHES Fast Way fix is unreachable
- **Severity:** 2
- **Locations:**
  - `.../hero_of_rathleton/actions_machines_professor_maxxen.lua:31`
  - `.../actions_reward.lua:20`
  - `.../movements_professor_maxxen.lua:70-77`
  - `.../ferumbras_ascension/actions_mysterious_scroll.lua:3`
  - map-ids.tsv
- **Evidence:**
  - Map machine and teleport pairs follow a clear pattern: 24861/24862, 24863/24864, 24865/24866, 24867/24868.
  - The 8 Maxxen machines (item 21743) carry aid **24867**. No item has aid 9299.
  - The chest at 33707,32096,15 carries **uid 9299**. No item or startup table has uid 24850.
  - uid 9299 is free: no script uses it, and it is outside quest_reward_common's 5000-9000 and 10000-12000 ranges.
- **Player impact:**
  - `ThirdMachines` never reaches 8, so Professor Maxxen is unreachable.
  - Maxxen's chest cannot be opened.
  - As a result `Storage.HeroRathleton.FastWay` (50411, the PATCHES fix) is never set.
  - The Rift Runner scroll check (player storage 24850) never passes.
- **Fix:**
  - `heroRathletonProfessor:aid(24867)`
  - `heroRathletonReward:uid(9299)`, keeping player storage 24850 as the looted flag.

### Q2-004: Heart of Destruction final lever, storages 14334-14336 never reset on timeout or logout
- **Severity:** 2
- **Locations:**
  - `.../heart_of_destruction/actions_final_lever.lua:49-55,148-178,223-308,310-339,451-454`
  - `.../creaturescripts_devourer_player_death.lua:1-8`
  - `.../creaturescripts_heart_boss_death.lua:1-24,129-136`
  - `.../movements_teleport_heart.lua:98-103`
- **Evidence:**
  - `doCheckArea` returns busy while any online player has 14334-14336 >= 1.
  - `clearHunger`, `clearDestruction` and `clearRage` do not reset the storages or stop `areaDevourer4`.
  - `changeArea` reschedules itself every 30 s while `devourerBossesKilled < 3`, and the bosses were removed rather than killed, so it runs forever.
  - `DevourerStorage` is only a `registerEvent`, so it is lost on relog, and there is no login reset.
- **Corrections to the auditor:**
  - "Pulled in until they die" is overstated. Each boss room has an exit vortex with aid 14353 that resets the storages: 32254,31372,14 (Hunger), 32281,31316,14 (Destruction) and 32289,31372,14 (Rage). BOX confirms they are walkable.
  - The lasting damage comes from storages that survive a logout or server restart. That player then blocks the lever for everyone while online, and cannot clear it himself.
  - The winner of the duplicate global `clearDevourer` depends on load order (`recursive_directory_iterator`).
    - On Windows (alphabetical order) the heart_boss_death version wins. It removes monsters only, so World Devourer's 30-minute timeout kicks nobody.
    - On a Linux host the order is undefined. If the final_lever version wins, World Devourer's death (`heart_boss_death.lua:136`) teleports everyone out before they can use the reward vortex 14354, and re-entry is blocked by the 7-day cooldown.
- **Fix:**
  - Reset 14334-14336 and unregister `DevourerStorage` on timeout and when the lever starts. Also `stopEvent(areaDevourer4)`.
  - Drop the `Game.getPlayers()` storage loop from `doCheckArea`, or clear stale storages on login.
  - Give the two `clearDevourer` functions distinct local names.

### Q2-005: Heart of Destruction, Eradicator lever exit on floor 11 inside rock
- **Severity:** 2
- **Locations:**
  - `.../heart_of_destruction/actions_eradicator.lua:40`
  - `.../movements_teleport_heart.lua:13`
  - `data/libs/functions/boss_lever.lua:261-264,303`
  - `data/scripts/creaturescripts/monster/boss_lever_death.lua:26-31`
- **Evidence:**
  - `exit = Position(32218, 31375, 11)`. That tile holds only item 23362 (a ground with unpass and unmove flags), and BOX shows all 8 neighbours blocked.
  - `internalTeleport` uses `FLAG_NOLIMIT`, so the teleport succeeds.
  - The Eradicator exit vortex goes to 32218,31375,**14** instead.
- **Corrections:**
  - This also triggers 60 s after a successful kill (`timeAfterKill`), not only on timeout.
  - Relog does help. `Map::placeCreature` fails on that tile, and `protocolgame.cpp:706` falls back to the temple.
  - So the player is stuck in rock until they can log out, then ends up in their temple.
- **Fix:** `exit = Position(32218, 31375, 14)`

### Q2-006: Kilmaresh Quest blocked from mission 8 on
- **Severity:** 2
- **Locations:**
  - `.../kilmaresh_quest/actions_scissors.lua:15`
  - `actions_peeler.lua:15`
  - `actions_coruja.lua:13`
  - `actions_sangra.lua:13`
  - `actions_basin.lua:14`
  - `actions_tortoise.lua:15`
  - `actions_lyre.lua:15`
  - `actions_cagekey.lua:15`
  - `actions_tumulo.lua:14`
  - `actions_tumuloerro.lua:14`
  - `movements_firetp.lua:103`
  - `movements_steptile.lua:29`
  - `movements_tpvoc.lua:34,44-46`
  - `npc/kallimae.lua:88-95,102-118`
  - `npc/tefrit.lua:105`
  - `npc/yonan.lua:186`
- **Evidence:**
  - `scissors:uid(uniqueid)` passes nil, which `luaActionUniqueId` reads as uid 0, so it never matches.
  - Ritual scissors (31327) and bark peeler (31328) have no other source: no NPC sells them and no monster drops them.
  - All veldt flower, snake maw, rose and cloud shred items come only from using the scissors.
  - uids 57518, 57525-57530, 57543 and 57544, and aids 57531-57542, are on neither the map nor any startup table. Only 57505-57507 exist.
- **Corrections:**
  - `movements_steptile.lua:21` does not raise an error. The number/userdata comparison is simply false, and `tile.positionTo` sits in a branch that never runs.
  - `movements_tpvoc.lua:34` (`vocacoes`) would error if it were reachable.
  - Side note: the NPCs call `player:getItemById(id, n)`, where `n` is `deepSearch` and not a count (yonan.lua:186, tefrit.lua:105, shimun.lua:105, narsai.lua:105), so required amounts are not checked.
- **Player impact:** Missions 8-14 cannot be completed.
- **Fix:**
  - NPCs hand out scissors and peeler at mission 8.
  - Stamp the missing uids and aids by Lua on the real objects. Positions have to come from the real map or TibiaWiki.
  - Fix the `uid(uniqueid)` call and the `vocacoes` typo.

### Q2-007: Kilmaresh Fafnar kill counter never stops; Alyxo needs exactly 300 / 301
- **Severity:** 2 (latent)
- **Locations:**
  - `.../kilmaresh_quest/creaturescripts_fafnar.lua:15-22`
  - `npc/alyxo.lua:117-123,130-138,192-202`
- **Evidence:** `kills == 300 and getStorageValue(storage) == 1` can never be true, so the counter counts forever.
- **Correction (reachability):** This is currently unreachable.
  - `Thirteen.Fafnar = 1` is set only when `Twelve.Boss == 3` (alyxo.lua:121).
  - `Twelve.Boss = 1` is set only after `Eleven.Basin == 1` (kallimae.lua:135).
  - `Eleven.Basin` is set only by `actions_basin.lua`, whose uid 57527 is not on the map. So this is blocked by Q2-006.
  - The only visible effect today: every player killing burning gladiators or priestesses of the wild sun gets "You have slayed … N times!".
- **Player impact once Q2-006 is fixed:**
  - At exactly 301 the mission branch skips the report and the lyre/tortoise tasks.
  - At 302 or more, everything after it is blocked.
- **Fix:** Count only while `1 <= kills < 300`. Fix this together with Q2-006.

### Q2-008: In Service of Yalahar, killing a quara leader resets Questline to 41 at any progress
- **Severity:** 2
- **Locations:**
  - `.../in_service_of_yalahar/quara_leader_kill.lua:15-22`
  - `actions_matrix.lua:4-10`
  - `actions_mechanism.lua:2-13,24`
  - `npc/yalahari.lua:184-204`
  - `npc/palimuth.lua:196-205`
  - `world/otservbr-monster.xml:164364,164459,164462` (leaders respawn every 90 s at 32968,31147,14 / 32965,31199,14 / 32902,31205,14)
- **Evidence:** There is no progress check.
  - A peaceful-route player who later kills a leader for the first time falls back to 41.
  - Recovery goes 43 → 44 → 45, and then `actions_matrix` refuses because `MatrixState` is already set, so the player is stuck at 45.
- **Fix correction:** Allow Questline **40 and 41**, not "== 41" alone.
  - Yalahari sets 40 when giving the kill mission (yalahari.lua:190). Killers at 40 must still advance.
  - Do **not** record the leader storage outside that window. It would never count later, and a player with QuaraState 1 would be stuck.
  - Use: `local q = player:getStorageValue(Questline); if q ~= 40 and q ~= 41 then return end` before any write.

### Q2-009: Koshei the Deathless, amulet check reads a storage nothing sets
- **Severity:** 2
- **Locations:**
  - `.../koshei_the_deathless_quest/action_boss.lua:8-13`
  - `npc/a_sweaty_cyclops.lua:255-341`
  - `lib/core/storages.lua:149-152`
  - `startup/tables/door_quest.lua:61-62`
- **Evidence:**
  - `AmuletStatus` (50521) is written nowhere. The NPC uses KV `koshei-amulet-done`.
  - Stock v3.6.1 and upstream main are identical (both fetched), so this is not a port regression.
- **Player impact:** `RewardDoor` is never set, and the reward room stays sealed.
- **Fix:** Accept `player:kv():get("koshei-amulet-done")` as well.

### Q2-010: Dream Courts Seven Keys, key counter starts at -1 on four of six keys
- **Severity:** 2
- **Locations:**
  - `.../the_dream_courts_quest/actions_oldLock.lua:14-18`
  - `actions_doorInvisible.lua:13`
  - `actions_colourfulMushroom.lua:7`
  - `actions_magicalPaint.lua:26`
  - `actions_sequenceSkulls.lua:49`
  - `actions_rosebushUse.lua:18-21`
  - `actions_questDoors.lua:113-114`
- **Evidence:**
  - Only the rosebush and the Medusa door normalise -1.
  - Nothing initialises Count (Undal and Vanys only set Questline 1).
  - The key order is not enforced: the green portal requires `RoseBush >= -1`.
- **Player impact:** If the first key comes from any of the other four, the six keys total 5, and the old lock (`== 6`) never works.
- **Fix:**
  - Use `math.max(v, 0) + 1` in the four scripts.
  - If the lock is changed to `>= 6`, also require `Questline < 2`.

### Q2-012: The Ancient Tombs, Thalas' 8 levers only reach 7
- **Severity:** 2
- **Locations:**
  - `.../the_ancient_tombs/actions_active_teleport_switches.lua:36,52`
  - `movements_enter_thalas_teleport_switches_done.lua:9`
  - `startup/tables/lever.lua:73-85`
  - `lib/core/storages.lua:3097-3100`
  - Quest log `016_the_ancient_tombs.lua:24` ("pulled all 8 levers")
- **Evidence:**
  - The per-player counter starts at -1, and exactly 8 levers carry aid 12121.
  - `startupGlobalStorages` resets the *global* storage of the same key to 0, which has no effect on the player storage.
  - Ashmunrah (6 levers vs `< 5`) and Diprath (11 levers vs `< 7`) are fine.
- **Player impact:** The Thalas teleport never works. The only way around it is to log out before the lever resets, which skips the decrement.
- **Fix:** Normalise the counter (`math.max(v, 0) + 1` and `math.max(v - 1, 0)`), or lower the threshold to 7.

### Q2-013: The Ancient Tombs, Mahrdis' room can be entered only once
- **Severity:** 2
- **Locations:**
  - `.../the_ancient_tombs/movements_enter_mahrdis_room.lua:10-18`
  - `movements_all_teleports_tombs_coal_basin.lua:13-20`
  - `movements_tomb_teleport.lua:14-19`
  - `movements_craft_helmet.lua:1`
  - `startup/tables/item.lua:3324-3327`
- **Evidence:**
  - The gate is `~= 1`, entry sets 2, and the coal basin sets 1 only when the value is <= 0.
  - BOX 33160-33225,32925-32962,15 shows the room (33185-33197, 32946-32959) is enclosed. The only entry is uid 40084.
  - Mahrdis drops the burning heart (3240) at 100%. It is consumed by tomb teleport 3952 and also needed to craft the helmet.
- **Player impact:**
  - Death or leaving before the kill means no retry.
  - A second heart can never be obtained.
- **Fix:** Gate on `< 1` instead of `~= 1`, and set 2 on the kill or reward.

### Q2-014: Grave Danger, lich-knight kills made before starting never count
- **Severity:** 2 (confidence medium)
- **Locations:**
  - `.../grave_danger_quest/creaturescripts_boss_kill.lua:63-77`
  - `npc/jack_springer.lua:107-135,145`
  - `movements_enter_tps.lua:43-63`
  - `actions_grave_sanctify.lua:58-62`
  - `startup/tables/teleport.lua:45-80`
- **Evidence:**
  - Jack's "late" resets `Graves.*` and `Progress` but not `Bosses.*.Killed`.
  - The portals check only the timer, and the levers check only level 250.
  - Reaching 12 requires 7 graves plus 5 boss kills.
- **Fix:** Handle the grave or progress part independently of `Killed` (increment when `extra.stor < extra.value`), or reset `Bosses.*.Killed` in "late".

---

## Severity 3: exploits

### Q2-017: Spike Tasks, lodestone works without the task and the report ignores the daily
- **Severity:** 3
- **Locations:**
  - `.../spike_tasks/actions_lode_stone.lua:9-12,25-27`
  - `npc/gnombold.lua:91-100,147-150`
  - `npc/gnomux.lua:32`
  - `data/scripts/lib/register_npc_type.lua:204-209`
  - `src/.../protocolgame.cpp:9254`
- **Evidence:**
  - Every other Spike tool rejects -1. The lodestone rejects only 3.
  - `SPIKE_MIDDLE_CHARGE_MAIN` and the other shop keys are undefined, so the shop has no restriction.
  - The report checks only `== 3`.
- **Player impact:** Unlimited fame points and experience.
- **Fix:**
  - `if table.contains({ -1, 3 }, currentProgress) then return false end`
  - Optionally also check the daily on report.

### Q2-018: Svargrond Arena, player death event never registered
- **Severity:** 3
- **Locations:**
  - `.../svargrond_arena/creaturescripts_player_death.lua:1-9`
  - `scripts/creaturescripts/others/login_events.lua:3-13`
  - `movements_arena_enter.lua:9-14`
  - `lib/quests/svargrond_arena.lua:9-10,259-274`
- **Evidence:**
  - No registration of the event exists anywhere.
  - Player ids are stable (`Player::setID` = firstID + guid), so the 600 s kick event still finds the player after death and relog.
- **Player impact:**
  - A dead player can come back and continue from the same pit without paying again.
  - 10 minutes after entering, the player is teleported to the arena from wherever they are.
- **Fix:**
  - Register `SvargrondArenaPlayerDeath` at login.
  - Call `SvargrondArena.cancelEvents(player:getId())` in the handler.

### Q2-021: Grimvale, `removeFeroxa` spawns a new Feroxa every 5 minutes forever
- **Severity:** 3
- **Locations:**
  - `data-otservbr-global/lib/quests/grimvale.lua:18-27,46-47`
  - `.../grimvale/creaturescripts_feroxa_transform.lua:28-37`
- **Evidence:** Each Feroxa leads through the transforms to Feroxa5 (`rewardBoss = true`). The chain runs until the next restart.
- **Fix:** In `removeFeroxa`, remove the creature by id and do not respawn.

### Q2-022: The Primal Menace lever has `disableCooldown = true`
- **Severity:** 3
- **Locations:**
  - `.../primal_ordeal_quest/the_primal_menace.lua:18,22`
  - `data/libs/functions/boss_lever.lua:124-129,193`
- **Evidence:** TibiaWiki (Primal Ordeal Quest) says the boss "has a cooldown of 20 hours". It is a reward boss (`rewardBoss = true`).
- **Fix:** Remove `disableCooldown`, and make `lever` local.

---

## Severity 4: wrong behaviour

### Q2-011: Dream Courts, painting portal `item.getPosition()` with a dot
- **Severity:** 4 (corrected from 1)
- **Location:** `.../the_dream_courts_quest/actions_magicalPaint.lua:28-34`
- **Correction:** There is **no Lua error**.
  - `luaItemGetPosition` without `self` pushes nil (`item_functions.cpp:402-410`), so `nil == Position(...)` is false.
  - aid 23109 is only on 32104,31921,13 and 32103,31921,13 (`startup/tables/item.lua:1320-1325`).
- **Player impact:**
  - The 32103 half of the painting works.
  - Using the 32104 half moves the player to 32103,31922,13 (in front of the painting) instead of through it.
- **Fix:** `item:getPosition()`

### Q2-016: Spike Tasks, ghost detector picks unreachable targets
- **Severity:** 4 (corrected from 2)
- **Locations:**
  - `.../spike_tasks/actions_ghost_detector.lua:74-98`
  - `data/libs/functions/position.lua:148-162`
- **Evidence (re-measured with the verifier's own BOX):** Share of targets with no walkable tile within the 9×9 success window:
  - 29.2% on z8
  - 25.9% on z9
  - 24.5% on z10
  - Connectivity is ignored, so the real rate is higher. About 60% of 3-target runs hit at least one.
- **Why the lower severity:**
  - The target is only cleared on success or restart.
  - The server shuts down daily (`globalServerSaveShutdown = true`), so the task is blocked until the next server save, not forever.
- **Fix:** Choose a walkable target (grey sand on the needed z).

### Q2-023: Dream Courts, three different day → boss tables
- **Severity:** 4
- **Locations:**
  - `.../the_dream_courts_quest/actions_dreamscarLevers.lua:72-94`
  - `globalevents_the_dream_courts.lua:1-9,21`
  - `movements_acessTeleports.lua:25-61,106-117`
  - `creaturescripts_dreamCourtsDeath.lua:104-119`
- **Evidence:**
  - 6 of 7 weekdays spawn a boss different from the arena map loaded that day.
  - The entry teleport checks the timer of the map's boss, which is set when that boss dies.
  - `AlptramunSummonsKilled` is reset on Maxxenius days.
- **Note:** Real Tibia rotates the boss at every server save rather than by weekday. The defect is that the three tables disagree.
- **Fix:** Use the globalevent table for all three scripts, and move the Alptramun reset.

### Q2-024: Grave Danger, King Zelos fight without lich knights
- **Severity:** 4
- **Locations:**
  - `.../grave_danger_quest/actions_king_zelos.lua:1-28`
  - `creaturescripts_king_zelos.lua:1-33,37-84`
  - `movements_zelos_tp.lua:1-20`
  - `monster/quests/grave_danger/bosses/king_zelos.lua:22-26`
  - `startup/tables/teleport.lua:82-86`
- **Evidence:**
  - The knights are never spawned: not by the lever, not in the spawn XML.
  - Zelos' storage 1 stays -1, so he takes full damage.
- **Fix correction:** The lever teleports players straight into Zelos' chamber (33443,31554,13), and its zone (33433-33453, 31535-31555) excludes the knight rooms and the 14579 teleport (33443,31532). A working fix needs all of:
  - teleport to 33436,31572,13
  - widen `specPos` to 33414,31520 – 33474,31574
  - spawn the four knights
  - set `zelos:setStorageValue(1, os.time())` in a `createFunction`
  - register `zelos_init` on the knights

### Q2-025: Roshamuul, frazzlemaw and silencer kills never counted
- **Severity:** 4
- **Locations:**
  - `.../roshamuul_quest/creaturescripts_lower_roshamuul.lua:1-4,8-11`
  - `lib/core/storages.lua:1979-1980`
  - `npc/sandomo.lua:55-61,107-109`
- **Evidence:**
  - `ROSHAMUUL_KILLED_*` are undefined, so the table entries are nil.
  - The event is registered on frazzlemaw and silencer.
- **Side note:** `sandomo.lua:131` overwrites `Roshamuul_Gold_Record` with the current amount instead of adding to it.
- **Fix:** Use `Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_*`.

### Q2-026: A Sweaty Cyclops takes 5000 gold before checking the amulet pieces
- **Severity:** 4
- **Location:** `npc/a_sweaty_cyclops.lua:324-338`
- **Evidence:** `removeMoneyBank(5000)` runs before the four `getItemCount` checks.
- **Fix:** Check the pieces first.

### Q2-027: In Service of Yalahar, fourth reward chest (uid 30091, yalahari footwraps) missing
- **Severity:** 4 (confidence medium)
- **Locations:**
  - `.../in_service_of_yalahar/actions_reward.lua:30-44`
  - map-ids.tsv (uids 3088-3090 at 32776,31204/31206/31208,7; 30091 on no map and no startup table)
- **Evidence:** TibiaWiki: the footwraps are "Obtained through the In Service of Yalahar Quest".
- **Fix correction:**
  - `CreateMapItem` runs after `loadLuaMapUnique` (`map_attributes_loader.lua:11` vs `:22`). A chest added through `create_item.lua` would not get its uid (and would log an error).
  - Create the chest and set `ITEM_ATTRIBUTE_UNIQUEID` in one startup snippet, or use `Action:position(pos, 2472)`.
  - The real position has to come from the real map.

### Q2-031: Spirit Hunters, boolean passed as the storage key
- **Severity:** 4 (low impact)
- **Location:** `.../spirit_hunters/actions_magical_device.lua:6-15`
- **Evidence:** `getStorageValue(Mission01 == 1)` becomes `getStorageValue(false)`, which reads key 0 and returns a number, so the check is always true.
- **Reach:** The spirit meter (4049) is only handed out when Mission01 becomes 1 (`spectulus.lua:274-276`). A bypass needs a meter from another player. `TombUse` is capped at 3.
- **Fix:** `getStorageValue(Mission01) == 1`, and make the helpers local.

---

## Refuted
- **Q2-015 (Azaram soul-cleanse Lua error):** Unreachable.
  - Azaram's Soul is never created: not in the lever, not a summon, not in the spawn XML.
  - Item 31160 exists nowhere (FIND finds none; nothing creates it).
  - The underlying defect is different: the Lord Azaram soul/splinter mechanic is entirely absent, which could be logged separately as a severity-4 item.
- **Q2-028 (Grimvale `removeItems` collision):** The collision is real, but has no player impact.
  - `Game.loadMap` recreates every tile defined in the loaded .otbm and drops the old items (`mapcache.cpp:290-359`).
  - `middle.otbm` and `final.otbm` both define every tile of 33415-33445,31522-31554,11 (checked with BOX on both runtime maps).
- **Q2-030 (Timira corrupted water):** The guard is broken, but the case is unreachable.
  - The only corrupted water (39267 at 33797,32712,9; unpass and unmove, not pickupable) is inside the stage-2 room.
  - That room can be reached only through a teleport that is inactive until stage 1 ends.
  - The lever refuses to start while anyone is in the zone.
  - `restart()` zeroes the points.

---

## Auditor's coverage (as reported)

**Fully checked**
- formogar_mine_hoist/movements_hoist.lua
- giant_smithhammer/lever.lua
- grave_danger_quest/* (all 24 files incl. cobra_bastion/*)
- grimvale/* (all 9 files) + lib/quests/grimvale.lua
- heart_of_destruction: actions_anomaly, actions_cracklers_lever, actions_devourer_access, actions_eradicator, actions_final_lever, actions_foreshock, actions_outburst, actions_reward, actions_rupture, all 21 creaturescripts_*, all 6 movements_*
- hero_of_rathleton/* (all 15 files)
- hidden_threats/* (4 files)
- hot_cuisine/* (2), hunter_outfits_quest/* (2), krailos/* (1), mintwallin_quest/* (1), mysterious_ornate/* (1), no_rest_for_the_wicked/* (1), parchment_room/* (1), sea_of_light/* (1), spirit_hunters/* (1), the_djinn_war_quest/* (1), thais_quest/* (1), thais_lighthouse/* (2), the_annihilator/* (2), the_ape_city/* (4)
- in_service_of_yalahar/* (all 18 files) + yalahari.lua, palimuth.lua, maritima.lua (mission 6-8 sections)
- killing_in_the_name_of/* (3) + lib/quests/killing_in_the_name_of.lua lines 880-1052 + boss storage flow in budrik, lugri, gabel, raymond_striker, grizzly_adams
- kilmaresh_quest/* (all 29 files incl. 1-fafnars-wrath/*) + alyxo, kallimae, yonan, tefrit, narsai mission sections
- koshei_the_deathless_quest/* (3) + a_sweaty_cyclops.lua amulet section
- lions_rock/* (2), liquid_black/* (7), marapur/* (4), oramond/* (5), roshamuul_quest/* (9), rotten_blood_quest/* (9), rottin_wood_and_married_men/* (3), secret_service/* (8), spike_tasks/* (10) + gnombold.lua/gnomux.lua
- others/* except actions_holy_water.lua (11 files)
- primal_ordeal_quest/* (5) + lib/quests/the_primal_ordeal.lua
- raging_mage_tower/* (5)
- svargrond_arena/* (5) + lib/quests/svargrond_arena.lua + halvar.lua
- the_ancient_tombs: actions_active_teleport_switches, actions_dipthrah_signs_doors, actions_oasis_lever_door, actions_ruins_instruments, action_morguthis_wall, movements_all_teleports_tombs_coal_basin, movements_craft_helmet, movements_enter_ashmunrah_teleport_switche_done, movements_enter_diprath_room, movements_enter_mahrdis_room, movements_enter_omruc_specific, movements_enter_thalas_poison_tile, movements_enter_vashresamun_room, movements_peninsula_tomb_maze, movements_step_morguthis_blue_flames, movements_tomb_teleport
- the_cursed_crystal/* (4) + lib/quests/the_cursed_crystal.lua
- the_dream_courts_quest/* (all 36 files)
- soul_war: action-reward_soul_war, moveevent-soul_war_entrances, moveevent-teleport_entrance_reward, moveevent-claustrophobic-inferno-raid, globalevent-ebb_and_flow_change_maps, soul_war_mechanics.lua lines 1-300
- soulpit: soulpit_fight, exalted_core, soul_prism, ondroploot_soul_core
- jack_springer.lua Grave Danger dialogue

**Scanned only (scripts)**
- All .lua files in the 43 directories + 6 lib/quests files, through these scripted checks:
  - apicheck.php (method/global calls)
  - storxref.php (Storage.* read/write sites)
  - posdump.php (position literals vs the map)
  - idcheck.php (aid/uid registrations vs map and startup tables)
  - eventcheck.php (CreatureEvent attachment)
  - capscheck.php (undefined ALL_CAPS globals)
  - globaldup.php (global functions defined in several files)
- heart_of_destruction/actions_charges_lever.lua and actions_sparks_lever.lua (lines 1-104 via scripts)
- the_ancient_tombs: enter_diprath_teleport_switche_done, enter_morguthis_room, enter_omruc_room, enter_rahemos_levers, enter_rahemos_room, enter_thalas_teleport_switches_done, enter_vashresamun_specific (key lines only)
- soul_war: soul_war_mechanics.lua 300-864, eventcallback_on_combat_taint, spell-* files; lib/quests/soul_war.lua (targeted reads)
- soulpit: creatureevents, intensehex, opressor, powerless
- others/actions_holy_water.lua (ported verbatim per PATCHES)
- kilmaresh actions_scissorsfun.lua config table (head/tail)
- killing_in_the_name_of task table (via grep)
- quest log catalog: only 047, 050, 016 checked

**Not covered**
- Full dialogue audit of the NPCs driving these quests (grizzly_adams task flow, stricken_soul, undal/vanys, torkada/bloodshades, flickering soul, Soul War NPCs)
- Boss monster files (loot, bosstiary, elements) vs TibiaWiki
- Most quest-log catalog entries
- startup/tables/chest.lua entries for these quests (only Thieves Guild and Koshei)
- TibiaWiki value checks beyond Dream Scar, Primal Menace and Ritual Scissors
- Runtime or in-game testing

## Verifier's own additional checks
- **Engine:**
  - Script load order (`scripts.cpp:105`)
  - `internalTeleport` / `Tile::queryAdd` flags
  - `Map::placeCreature` and the login fallback
  - `Zone::addArea` / `Zone::refresh` cost
  - EventCallback register/duplicate logic
  - `Game.loadMap` async and tile replacement (mapcache.cpp)
  - `luaItemGetPosition` / `getUserdataShared` nil handling
  - Player id stability
- **Map:**
  - DUMP: 32218,31375,11 / 33707,32096,15
  - BOX: Eradicator exit, Hunger/Rage rooms, Mahrdis room, King Zelos arena, ghost-detector area z8-z10, Grimvale arena on main/middle/final maps
  - FIND: 31160, 39267, 19207
  - Appearance flags: 39267, 23362
- **Web:**
  - Upstream `koshei action_boss.lua` (main) and `a_sweaty_cyclops.lua` (v3.6.1)
  - TibiaWiki: Ritual Scissors, Primal Ordeal Quest (20 h cooldown), Dream Scar (rotation per server save), Yalahari Footwraps
