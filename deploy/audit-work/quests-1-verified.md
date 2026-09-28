# Quests A-F (quests-1): verified findings

Verifier pass over the 30 findings in `findings.json`. I reopened every cited file and line, checked the engine source (`server/src`) where behaviour depended on it, checked map facts with `mapaudit` (FIND/DUMP/BOX, plus a flood fill over DUMP output), and checked real-Tibia values on TibiaWiki where a finding depended on them.

Result: **27 confirmed** (several with corrected impact, severity or fix), **1 uncertain**, **2 refuted** (Q1-021, Q1-022).

Paths are relative to `C:/Users/svega/TibiaOT/server/`.

---

## Confirmed

### Q1-001 - severity 1 - FA element-lever puzzle: global `revertStorages()` indexes undefined global `player`
- **Locations:** `data-otservbr-global/scripts/quests/ferumbras_ascension/movements_blue_gem.lua:35-42,78`; `movements_green_gem.lua:36-43,79`; `movements_red_gem.lua:36-43,79`; `actions_lever_first.lua:17`; `actions_lever_second.lua:17`; `actions_lever_third.lua:17`; `actions_lever_four.lua:16`
- **Evidence:** `function revertStorages()` takes no parameter and calls `player:setStorageValue(...)`. There is no global `player` anywhere in the datapack; every `player = ...` assignment I grepped is a local. It is called as `addEvent(revertStorages, 60*60*1000)` and as `revertStorages()` in each lever's wrong-order branch, after the spectators have been teleported out.
- **Impact:** Every wrong lever and every hourly gem timeout throws "attempt to index a nil value (global 'player')". `Elements.Done` and `Elements.Active` are never reset:
  - A wrong order costs only a teleport, so the puzzle can be brute-forced.
  - `Done >= 4` persists, so the Mazoran seal (`movements_seal.lua:78`) never asks for the puzzle again.
  - `Active` stays 1, so the gem can never be re-stepped (this blocks nothing, because the levers still accept `Active >= 1`).
- **Fix:** As suggested: `revertStorages(player)` with a nil guard, and pass `player` from the four levers. In the gem files use `addEvent(function(pid) local p = Player(pid) if p then revertStorages(p) end end, 3600000, player:getId())`. Define the function once, or make it local in each file.
- **Reason:** The code matches exactly and is reachable. Severity 1 is correct because it is a Lua runtime error on a normal path.

### Q1-002 - severity 2 - Dark Trails boss rooms (The Ravager, Death Priest Shargon): no kick or cleanup, counts leftover monsters, no exit
- **Locations:** `data-otservbr-global/scripts/quests/dark_trails/actions_lever_the_ravager.lua:28,43-53`; `actions_lever_death_priest_shargon.lua:36,57-73`; `creaturescripts_kill_the_ravager.lua:13-22`; `creaturescripts_kill_death_priest_shargon.lua:23-36`; `data/libs/functions/functions.lua:276-282`
- **Evidence:**
  - `roomIsOccupied(center, false, 10, 10)` uses `Game.getSpectators(..., onlyPlayers=false)`, so any creature blocks the lever.
  - Neither lever schedules a kick or a monster cleanup.
  - The only exit is a teleport created on boss death and removed after 5 minutes.
  - BOX of both rooms: fully enclosed (371 and 296 walkable tiles). `spawnbox.php` found no permanent spawns in either room.
  - Both levers are on the map with the table uids (`startup/tables/lever.lua:509-517`; DUMP 33416,32102,10 and 33582,31844,10).
- **Impact:**
  - After a wipe, the boss and minions stay. The lever says "Someone is fighting against the boss!" until the next daily restart (`globalServerSaveShutdown = true`), which blocks Dark Trails missions 11 and 18.
  - A survivor who cannot finish the kill, or who logs back in after the exit teleport has vanished, is sealed in a room with no exit.
- **Fix:** As suggested: `roomIsOccupied(center, true, ...)`, `clearRoom(center, range, range)` before spawning, and a timed `clearBossRoom(nil, center, false, range, range, exitPos)`.
  - Correction: store the event id and `stopEvent` it on the next lever use (or check a run id). Otherwise a kick scheduled by the previous team can fire in the middle of the next team's fight.
  - Porting both fights to `BossLever` avoids that problem entirely.
- **Reason:** Verified the code, the enclosure (BOX) and the absence of spawns and cleanup. Severity 2 holds: a character can be stuck and the missions are blocked for up to a day.

### Q1-003 - severity 2 - Dangerous Depths "Explosive Growth" barrel lever locks permanently after logout, death or restart during the fuse
- **Locations:** `data-otservbr-global/scripts/quests/dangerous_depth/actions_lever_barrel.lua:131,134,138-144`
- **Evidence:**
  - The lever requires `barrelTimer <= 0`. Line 144 sets `os.time()+120`.
  - Only the `addEvent` closure resets it to 0, and it does so through the captured `player` userdata.
  - Grep: `BarrelTimer` is written nowhere else. `lardoc_bashsmite.lua:158-159` resets `Growth` and `BarrelCount` but not `BarrelTimer`.
  - After logout, the write goes to a stale or invalid Player object (`player_functions.cpp:2295-2319`), so it is never saved.
- **Impact:** A player who logs out, dies or is caught by a restart within those 2 minutes keeps a past timestamp greater than 0 forever. The lever silently does nothing for that character, and the repeatable mission is blocked for good (reporting needs `BarrelCount >= 3`, `lardoc_bashsmite.lua:140`).
- **Fix:** Line 134: `... and barrelTimer < os.time() then`. This is correct because -1, 0 and past timestamps all pass.
- **Reason:** Confirmed exactly as reported.

### Q1-004 - severity 2 - Forgotten Knowledge planted soils never revert (non-existent item ids in `revertItem`)
- **Locations:** `data-otservbr-global/scripts/quests/forgotten_knowledge/actions_plant.lua:368-373,420,423,428,431,441`; `movements_teleport_tree.lua:9`
- **Evidence:**
  - Seeds turn the soil into 23816 and watering turns it into 23815, but the revert events look for 26484 and 26483.
  - items.xml line 51504: `fromid="26195" toid="26946" name="RESERVED SPRITE"`.
  - 23815 and 23816 have no decay.
  - FIND: 33 fertile soils (23814) on the map, all on z 8-10, so outside `revertTree`'s z=11 area.
- **Impact:**
  - Each soil can be used once per server uptime, which is about 6 characters per day at 5 soils each.
  - After that, nobody can raise `PlantCounter` until the daily restart. Both the Thorn Knight access (`movements_teleport_tree.lua:9`) and the phial ritual (line 441) need it.
  - This is a temporary blocker that depends on player count.
- **Fix:** `addEvent(revertItem, 600000, pos, 23816, 23814)` at line 423 and `addEvent(revertItem, 600000, pos, 23815, 23814)` at line 431.
- **Reason:** Confirmed. Severity 2 is kept, noting that the block only occurs after the per-uptime pool is used up.

### Q1-005 - severity 2 - Dawnport Sanctuary of the Lizard God unreachable (altar writes KV, teleport reads an unset storage)
- **Locations:** `data-otservbr-global/scripts/quests/dawnport/actions_legion_helmet.lua:18-23`; `movements_legion_helmet.lua:9`; `startup/tables/teleport.lua:198-201`; `startup/tables/chest.lua:324-330`
- **Evidence:**
  - The altar sets `kv("lizard-god-teleport").discovered`.
  - The teleport (uid 35010, item 1949 at 32112,31936,8, with no map destination) checks `LizardGodTeleport == 1`. Storage 44768 is never written.
  - A flood fill from the teleport target 32124,31938,8, treating cuttable jungle grass 3702 as passable, reaches 134 enclosed tiles. They contain only the exit teleport (32123,31939 to 32110,31937) and the legion-helmet chest (uid 6006, dead human at 32143,31910,8).
- **Impact:** The sanctuary and its legion helmet cannot be reached. The altar also removes two eggs (`removeItem(21469,1)` plus `item:remove(1)`).
  - In practice nobody is affected today: new characters start in Thais, Carlin or Venore (PATCHES.md), and Dawnport cannot be revisited.
- **Fix:** As suggested: accept the KV flag in `movements_legion_helmet.lua:9`, and drop `player:removeItem(21469, 1)` at line 19.
- **Reason:** Confirmed, including the enclosure. Priority is low in practice.

### Q1-006 - severity 3 - Demon Oak: Oldrak gives Progress 2 to anyone, so the entrance skips the Holy Icon
- **Locations:** `data-otservbr-global/npc/oldrak.lua:104-127`; `scripts/quests/demon_oak/movements_entrance.lua:22-39`
- **Evidence:**
  - Line 119 sets `Progress = 1` just before testing `== 1`, so the "How rude to lie" branch is dead. Every level-120 player can get Progress 2.
  - The entrance lets anyone with `Progress >= 1` in without item 9388.
  - TibiaWiki (The Demon Oak Quest, Holy Icon): since the 8.5 update the Holy Icon is required to enter and is consumed on use. It is the reward for the 6666-demon task.
- **Impact:** The 6666-demon requirement can be skipped.
- **Fix:** Delete `oldrak.lua:119`. The re-entry path (Progress 1 set on first entry, line 39) keeps working.
- **Reason:** Confirmed against both the code and TibiaWiki.

### Q1-007 - severity 3 - FA tower stairs check only the last Godbreaker part
- **Locations:** `data-otservbr-global/scripts/quests/ferumbras_ascension/movements_stair.lua:18-32,42`
- **Evidence:** The loop overwrites `complete` on every iteration, so only `config[7]` (Plagirath) decides. Stair 22157 is at 33271,32395,7.
- **Impact:** This is worse than reported. Floor 9 holds two map teleports with fixed destinations:
  - 33275,32388,9 goes to 33318,32317,13, bypassing the `Access` check of aid 24838 (`movements_entrance.lua:45-51`).
  - 33279,32392,9 goes to 33293,31453,12, the final area.

  So a player with only Plagirath's part reaches the Ferumbras area without the other six parts or Mazarius' access. There is also a second, unrelated 22157 stair at 33499,31055,12, and `stair:id(22156, 22157)` hijacks it (stepping on it teleports to the FA tower). I did not verify whether that pocket is reachable.
- **Fix:** Use the entrance's loop logic (`complete = true`, then `complete = false` and `break` on the first missing part). Optionally register by position (`stair:position(Position(33271,32395,7))` and `Position(33271,32395,9)`) instead of by item id.
- **Reason:** Confirmed, with extra impact found.

### Q1-008 - severity 3 - Forgotten Knowledge: the Frozen Horror lever marks `HorrorKilled` before the fight
- **Locations:** `data-otservbr-global/scripts/quests/forgotten_knowledge/actions_frozen_horror.lua:40-48`; `npc/a_dragon_mother.lua:66-68`; `movements_entrance_teleport.lua:88-97`
- **Evidence:**
  - Line 46 writes `HorrorKilled = os.time()+20h` for every player teleported in. Both readers only test `>= 1`.
  - The kill script `creaturescripts_bosses_kill.lua:7,29` writes the same key only on a real kill.
- **Impact:** Entering the room is enough to count the Frozen Horror for the Last Lore Keeper access (`AccessLast`) and to get `AccessMachine`.
  - Note that `AccessMachine` currently gates nothing reachable; see Q1-022.
- **Fix:** Delete line 46. That is the minimal fix. The per-player cooldown suggestion is optional; the challenger teleport, uid 1070, already checks `canFightBoss`.
- **Reason:** Confirmed.

### Q1-009 - severity 3 - Dangerous Depths warzone crystals: harvest cooldown compares the storage key with `os.time()`
- **Locations:** `data-otservbr-global/scripts/quests/dangerous_depth/actions_warzone_crystals.lua:57-58,65`; `actions_using_crystals.lua:422-450`
- **Evidence:**
  - `crystalTimer` is a storage key (e.g. 45907), and `45907 > os.time()` is always false. The value written at line 65 is never read.
  - Map: 18 crystals carry aids 57350-57367.
  - Big crystals (27503) give heavy fragments (27509) about 90% of the time. 30 fragments open a Warzone IV/V/VI boss.
- **Impact:** Unlimited heavy crystal fragments from a single crystal.
- **Fix:** Line 58: `if not crystalTimer or player:getStorageValue(crystalTimer) > os.time() then`.
  - Extra, not in the original finding: small crystals on the map are item 27507, but `crystalsChance` lists 28705. So small crystals never give anything (`createCrystal` returns false). Add `[27507] = 7`.
- **Reason:** Confirmed.

### Q1-010 - severity 3 - Elemental Spheres: the Lord of the Elements lever charges the machines itself
- **Locations:** `data-otservbr-global/scripts/quests/elemental_spheres/actions_lord_of_elements_lever.lua:135-141`; `actions_soils2.lua:8-13,35`; `movements_aoe_teleport_out.lua:11-13`
- **Evidence:** The lever sets Machine1-4 to 1 and then checks them. The soils write global keys 10005-10008, which nothing reads; `aoe_teleport_out` resets player (not global) 10005-10008.
- **Impact:** The soil and machine charging step is pointless, and the boss can be fought without it.
- **Fix:** As suggested: remove lines 135-137, and map the vocations in `soils2` to `ElementalSpheres.Machine1..4`. `resetRoom` already resets them to -1.
- **Reason:** Confirmed.

### Q1-011 - severity 3 - Bigfoot's Burden: speaking near Doctor Gnomedix during Gnomerik's test passes the test
- **Locations:** `data-otservbr-global/npc/doctor_gnomedix.lua:39-48`; `npc/gnomerik.lua:297-298,304`
- **Evidence:** `npcType.onSay` fires for any speech in range. At `QuestLine == 5` it sets 6, the "test passed" value that `gnomespector.lua:68` accepts next. Gnomedix's real step is the X-ray check at QuestLine 8 (`movements_task_x_ray.lua:36`).
- **Impact:** The test in gnomology can be skipped. Gnomedix's greeting is also rewritten globally.
- **Fix:** Delete lines 43-46.
- **Reason:** Confirmed.

### Q1-012 - severity 3 - Dangerous Depths kill counters: killer's count copied to the party, first kill lost, nil killer errors
- **Locations:** `data-otservbr-global/scripts/quests/dangerous_depth/creaturescripts_lost_exile_task.lua:33-38,50-60`; `data/libs/functions/party.lua:121-131`
- **Evidence:**
  - `wormKill` reads `mostDamageKiller`'s Organisms once and writes `storage+1` to every participant.
  - The `< 0` branch sets 1 and then immediately sets `storage+1 = 0`.
  - `mostDamageKiller:getStorageValue` errors when the killer is nil, and also when it is a Monster (only Player has `getStorageValue`, `player_functions.cpp:273`).
- **Extra:** `Participants(player, requireSharedExperience)` tests the misspelled global `requiredSharedExperience` (party.lua:126), which is always nil. So every party member gets credit (for every `onDeathForParty` user) regardless of shared XP or distance.
- **Impact:** Counter inflation, for example 0 to 50 in one kill. The first kill is lost. Occasional Lua errors.
- **Fix:** As suggested: per-participant read with `math.max(...,0)+1`, for both worm kills and lost exiles. Separately, fix the typo in party.lua:126 (`requireSharedExperience`); the extra/library issue should be tracked on its own.
- **Reason:** Confirmed.

### Q1-013 - severity 4 - Dreamer's Challenge: Nightmare sacrifice levers check the Brotherhood rank; lever 2 reuses lever 1's storage
- **Locations:** `data-otservbr-global/scripts/quests/dreamers_challenge_quest/actions_lever_nightmare.lua:21,38,40,42,47,56`
- **Evidence:**
  - All three levers test `BrotherhoodOutfits.Outfits`.
  - The orders are exclusive: joining requires both storages below 1 (`the_dream_master.lua:64`, `the_bone_master.lua:64`).
  - The Nightmare room needs `NightmareOutfits >= 2` (`movement_sacrifice_teleport.lua:8`).
  - Lever 2 uses `LeverNightmare1` although `LeverNightmare2 = 41002` exists (`storages.lua:745`).
- **Impact:** Nightmare Knights can never use their rank levers.
- **Fix:** As suggested.
- **Reason:** Confirmed.

### Q1-014 - severity 4 - Ferumbras' Ascension cooldowns (corrected scope)
- **Locations:** `data-otservbr-global/scripts/quests/ferumbras_ascension/actions_ferumbras_lever.lua:6`; the archdemon BossLever configs (e.g. `actions_tarbaz.lua:1-20`); `creaturescripts_bosses_kill.lua:5-54,118-123`; `movements_seal.lua:65-75`; `data/libs/functions/boss_lever.lua:68,193,250`
- **Evidence:**
  - Ascending Ferumbras' lever sets `timeToFightAgain = 60*60*20*24` (20 days). TibiaWiki (Ferumbras Mortal Shell): "reduced its cooldown from 14 days to 13 days and 20 hours" (Winter Update 2022).
  - The archdemon levers fall back to `bossDefaultTimeToFightAgain` = 20 h. TibiaWiki (Tarbaz): 1 day 20 hours.
- **Correction:**
  - The archdemon part is overstated. The seals that lead to every boss area (`movements_seal.lua:65-75`) block entry until the `*Timer` storage (kill time + 44 h), which is set for every damage dealer. So the effective re-entry cooldown is already 44 h for anyone who dealt damage.
  - What remains wrong for the archdemons: the bosstiary cooldown shown to players is 20 h, and a participant who dealt no damage can come back after 20 h.
  - The Ascending Ferumbras part is fully valid: the seal's 332 h is overridden by the lever's 20-day bosstiary cooldown.
- **Impact:** Ferumbras is locked about 6 days longer than in real Tibia. The archdemon cooldown is cosmetic or edge-case only.
- **Fix:** `actions_ferumbras_lever.lua:6`: `timeToFightAgain = (13 * 24 + 20) * 60 * 60`. Optionally add `timeToFightAgain = 44 * 60 * 60` to the seven archdemon configs to align the bosstiary cooldown.
- **Reason:** Confirmed, with the impact reduced.

### Q1-015 - severity 4 - Rift Runner unobtainable
- **Locations:** `data-otservbr-global/scripts/quests/ferumbras_ascension/actions_mysterious_scroll.lua:3`; `hero_of_rathleton/actions_reward.lua:5,12`; `monster/quests/ferumbras_ascension/bosses/ferumbras_mortal_shell.lua` (loot)
- **Evidence:**
  - The scroll requires storage 24850, which only Hero of Rathleton's chest writes.
  - Grep: 22865 and "mysterious scroll" appear in no loot, chest or NPC, in either datapack.
  - TibiaWiki (Mysterious Scroll): dropped by Ferumbras Mortal Shell; only characters who finished Ferumbras' Ascension can use it.
  - Mount 87 (Rift Runner) exists in `data/XML/mounts.xml:89`.
- **Impact:** The mount cannot be obtained.
- **Fix:**
  - Line 3: use `Storage.Quest.U10_90.FerumbrasAscension.Reward` (set by the FA chest, uid 1035, on the map at 33388,31409,14).
  - Add 22865 to Ferumbras Mortal Shell's loot, with the rate taken from TibiaWiki's loot statistics.
  - Optionally use the real failure text "The ascension of great evil must be stopped before the secret of this scroll may be revealed."
- **Reason:** Confirmed.

### Q1-016 - severity 4 - The Time Guardian: `TimeGuardianHealth` never registered (corrected impact and fix)
- **Locations:** `data-otservbr-global/scripts/quests/forgotten_knowledge/creaturescripts_time_guardian_health.lua:1-10`; `monster/quests/forgotten_knowledge/bosses/the_blazing_time_guardian.lua`, `the_freezing_time_guardian.lua`, `the_time_guardian.lua`; `scripts/spells/monster/time_guardiann.lua:36-39,83-91`
- **Evidence:** Grep shows the event is defined only, never registered. The condition at line 3 is also wrong.
- **Correction to impact:** TibiaWiki (The Time Guardian): the Freezing and Blazing forms share one health pool with The Time Guardian. The fight cycles through the three forms. So killing whichever form is active legitimately ends the fight; that part is not a skip.
  - The real deviation is that the dying monster is the form. The forms have no `bossRaceId` (only `the_time_guardian.lua:33` has 1290) and smaller loot lists (21 and 28 entries versus 44).
  - So a kill landing in a form phase gives the form's reward container, and no bosstiary kill for The Time Guardian.
  - The real boss is then removed by `functionBack` (`time_guardiann.lua:36-39`). This spell file is a PATCHES.md fix, and that fix is otherwise working.
- **Correction to fix:** Registering the event as written would not keep a form alive. `game.cpp:8427-8431` only cancels death when `onPrepareDeath` returns false, and this handler returns true after `addHealth(1)`.
  - A working version must `return false` (and fix the name test).
  - Even then the design needs an in-game test: with a form held at 1 HP, `functionBack` sets the guardian to the form's health, and the guardian then dies.
  - Alternative: give the forms The Time Guardian's loot list.
- **Reason:** Confirmed that the event is dead. The impact and fix are corrected.

### Q1-017 - severity 4 - Dark Trails: The Ravager's floor-rune heal is never registered (fix needs tuning)
- **Locations:** `data-otservbr-global/scripts/quests/dark_trails/creaturescripts_think_the_ravager_heal.lua:1-17`; `monster/quests/dark_trails/the_ravager.lua:16-18,64-66`
- **Evidence:**
  - "TheRavagerHeal" appears nowhere else. The monster registers only "TheRavagerDeath" (listed twice).
  - TibiaWiki (The Ravager): "He is healed whenever he steps on a Stone Tile with a lizard symbol." So the mechanic is real.
- **Correction to fix:** Do not just add the event. Item 519 ("carved stone tile") covers 229 of the room's 371 walkable tiles (FIND), and creature `onThink` runs about once a second. Registered as-is, it would heal 7,500-9,000 HP per second on 62% of the floor of a 53,500-HP boss, which makes it nearly unkillable.
  - Add a cooldown (e.g. a heal at most every N seconds, or only when moving onto a new tile) and test in game before enabling.
- **Reason:** Confirmed. The fix is corrected.

### Q1-018 - severity 4 - Ragiaz's Death Dragon revive never runs (undefined global `targetMonster`)
- **Locations:** `data-otservbr-global/scripts/quests/ferumbras_ascension/creaturescripts_death_dragon.lua:3`
- **Evidence:**
  - `targetMonster` is never defined in this file; other files only have locals of that name. So the handler always returns early.
  - The event is registered in `monster/quests/ferumbras_ascension/bosses/death_dragon.lua:56`.
  - TibiaWiki (Ragiaz): a Death Dragon killed "before reaching the Bone Capsule stage ... will immediately respawn with the message Ragiaz power revives his minion!"
- **Impact:** The Ragiaz fight is easier than in real Tibia.
- **Fix:** As suggested: drop `targetMonster` from the guard, and revive only when a spectator named "ragiaz" exists (the Bone Capsule stage then naturally stops revivals).
- **Reason:** Confirmed.

### Q1-019 - severity 4 - A Pirate's Tail: duplicate CreatureEvent "TentuglysHeadDeath"
- **Locations:** `data-otservbr-global/scripts/quests/a_pirates_tail/creaturescripts_a_pirates_tail_bosses.lua:1`; `creaturescripts_tentugly_death.lua:1`
- **Evidence:**
  - `creatureevent.cpp:33-41` keeps the first event of a name and returns false for later ones.
  - `scripts.cpp:105` loads files with an unsorted `recursive_directory_iterator`. On NTFS that means alphabetical order, so `..._a_pirates_tail_bosses.lua` wins and the handler with `addAchievement("Release the Kraken")` never runs.
  - The achievement exists (`data/scripts/lib/register_achievements.lua:520`).
- **Impact:** The achievement is never awarded on this host. On Linux (the VPS) the winner is filesystem-dependent.
- **Fix:** Delete `creaturescripts_a_pirates_tail_bosses.lua`.
- **Reason:** Confirmed.

### Q1-020 - severity 5 (was 4) - Deeplings world-change crystal chain can never start or complete
- **Locations:** `data-otservbr-global/scripts/quests/deeplings_worldchange/actions_crystal.lua:4`; `actions_crystalvortex.lua:7`; `actions_statue.lua:3,7`; `actions_questfirst.lua:4`; `actions_coral.lua:4`; `movements_deepling_bosses.lua:2-4`
- **Evidence:**
  - `Storage.DeeplingsWorldChange.Crystal` (50004) is used only in this folder. Nothing sets 1, 7 or 9.
  - The vortex sets 5, but the statue requires 6 and sets 6 again.
  - uids 28574-28576 are not on the map. aids 28570 (32 crystals) and 28572 (21 corals) and uids 1105/1106 are on the map.
- **Impact:** The objects only say "Sorry."; the lost content is small (10 platinum coins and some items).
- **Fix:** Remove the folder, or complete the chain.
- **Reason:** Confirmed. Lowered to 5 because nothing reachable is lost and no real-Tibia reference shows this chain exists.

### Q1-023 - severity 5 - Forgotten Knowledge quest log hides the boss missions
- **Locations:** `data-otservbr-global/lib/core/quests/catalog/036_forgotten_knowledge.lua:10-11` (and the same for all 7 missions), `:77`; `forgotten_knowledge/creaturescripts_bosses_kill.lua:27-29`; `data/libs/functions/quests.lua:1035,1117,1149-1153`
- **Evidence:** The storages hold `os.time()+20h` (about 1.79e9), which is above `endValue = 1522018605`, so `missionIsStarted` returns false. Mission 7 reads "Description Fault.".
- **Fix:** Each mission: `endValue = 1, ignoreendvalue = true`, which makes `missionIsCompleted` return true and the description use `states[1]`. Give mission 7 a real text.
- **Reason:** Confirmed.

### Q1-024 - severity 5 - Cults of Tibia quest log: wrong soul-counter storages and placeholder texts
- **Locations:** `data-otservbr-global/lib/core/quests/catalog/038_cults_of_tibia.lua:161` (counters), `:60` (INTERNAL MESSAGE), `:101,120,121,134,135,163` ("ASD")
- **Evidence:** Line 161 reads 18551/18550, which are used nowhere else. The task writes `Humans.Decaying` (45687) and `Humans.Vaporized` (45686) (`movements_task_teleport.lua:3,9`); the second one is labelled "whitering" in its text.
- **Fix:** Decaying = `Humans.Decaying`, Withering = `Humans.Vaporized`. Replace the placeholder texts.
- **Reason:** Confirmed.

### Q1-025 - severity 5 - Bigfoot's Burden quest log: warzone access missions stuck on "Deliver ..."
- **Locations:** `data-otservbr-global/lib/core/quests/catalog/005_bigfoot_s_burden.lua:222-254`; `npc/gnomission.lua:89,108,130`
- **Evidence:**
  - Gnomission only ever sets 1.
  - `movements_warzone_teleport.lua:30` treats `>= 1` as access; its `value` field is unused.
  - `dangerous_depth/movements_energy_entrance.lua:19` requires `== 1`.
  - `freequests.lua`'s value 2 is disabled (`toggleFreeQuest = false`).
- **Fix:** As suggested (`endValue = 1`, and `states[1]` = the "You may enter ..." text).
- **Reason:** Confirmed.

### Q1-026 - severity 4 - Mouthpiece chest (uid 9307) gives unlimited mouthpieces
- **Locations:** `data-otservbr-global/scripts/quests/bigfoot_burden/actions_mouthpiece.lua:3`
- **Evidence:** The check is `~= os.time()` against a stored `os.time()+72000`, so it always passes. uid 9307 is on the map at 33502,32545,7. Item 20057 is used by no other script and bought by no NPC.
- **Fix:** `< os.time()`.
- **Reason:** Confirmed. The item is worthless, so this is not a money exploit.

### Q1-027 - severity 4 - Dangerous Depths escort: rescued "Captured Dwarf" never despawns
- **Locations:** `data-otservbr-global/scripts/quests/dangerous_depth/actions_wooden_trash.lua:13,16-22`
- **Evidence:** `addEvent(..., 5*60*1000, creatureid)` passes an undefined global (nil). The only other handler is `movements_lost_exiles.lua:11`, on arrival.
- **Fix:** Pass `prisoner:getId()` when `prisoner` is non-nil.
- **Reason:** Confirmed.

### Q1-028 - severity 5 - FA blood well target check always false; grave flowers never regrow
- **Locations:** `data-otservbr-global/scripts/quests/ferumbras_ascension/actions_sacrifice.lua:10,60`; `actions_grave_flower.lua:11-13`
- **Evidence:**
  - `not target.actionid == 53805` is always false. The well tiles 2094-2097 carry aid 53805 on the map.
  - The action is registered globally on items 3661, 9685, 22158 and 22170. So using those items on anything, anywhere (while the statue at 33415,32379,12 is 22161, its map state), feeds the ritual and consumes the item.
  - The grave-flower revert looks for 25530, a reserved sprite. There are 4 patches (22873) on the map.
- **Fix:** As suggested.
- **Reason:** Confirmed.

### Q1-029 - severity 5 - Chayenne's lever: local `item` shadows the lever
- **Locations:** `data-otservbr-global/scripts/quests/chayenne_realm/actions_lever.lua:16-22,26`
- **Evidence:**
  - `transform` is applied to the removed magic wall, so the lever never flips.
  - The function also returns nil, so the client gets "You cannot use this object." even when the lever works.
  - The nil-wall error path is practically unreachable: the wall 2129 has no decay and is recreated after 60 s, while the lock lasts 5 minutes.
- **Fix:** Rename the local to `wall`, and `return true` at the end.
- **Reason:** Confirmed (cosmetic).

---

## Uncertain

### Q1-030 - severity 4 - Cults of Tibia: dead code meant to remove Zarcorix of Yalahar when The Corruptor of Souls dies
- **Locations:** `data-otservbr-global/scripts/quests/cults_of_tibia/creaturescripts_bosses_mission_cults.lua:8,30`; `actions_bosses_levers.lua:500-501,545`
- **Evidence:**
  - `if removeMonster then` tests an undefined global, so the removal never runs.
  - Its area (33073-33075,31885-31887,15) is the lever antechamber, not the boss room (33023,31904,14 to 33052,31932,15). Zarcorix is spawned at 33039,31921,15.
- **Why uncertain:** TibiaWiki's Zarcorix of Yalahar and The Source of Corruption pages do not say whether Zarcorix disappears when The Source of Corruption spawns. They only say it cannot be killed and must be kept away because of its damage reflection.
- **What would settle it:** a real-Tibia reference (a Cults of Tibia final-fight spoiler or video) showing Zarcorix present or absent in the Source of Corruption phase. An in-game test here only reproduces the current code.
- **Fix if intended:** `if boss.removeMonster then`, with area1 and area2 set to the boss room.

---

## Refuted

- **Q1-021** (MotA extension fire portals). Refuted: `teleports.tsv` shows the map's fire portals already carry destinations (items.xml 25053-25054 are `type="teleport"`):
  - 33246,32098,8 goes to 33246,32110,8.
  - 33246,32107,8 goes to 33246,32094,8.

  BOX also shows the "sandy room" (33238-33254,32094-32102,8) connects north through a corridor. Stepping on the portals does work, and the room is reachable. The unused aids 64015/64016 are harmless dead script.
- **Q1-022** (FK ice teleport aid 26667). The facts are right (no aid 26667 anywhere; the flame at 32272,31052,14 has destination 0,0,0), but there is no player impact and the suggested fix would do nothing:
  - A flood fill of z14 around it shows that flame sits in a sealed 227-tile snow pocket. No teleport, stair or script position leads into that pocket.
  - The script's destination, 32273,31053,13, is an empty 182-tile snow pocket. It is already freely reachable from z12 (map teleport 32247,31030,12 goes to 32273,31052,13), and its only content is the exit teleport back to z12.
  - Registering the script by position would therefore change nothing. (`AccessMachine` gating nothing is a side note to Q1-008.)

---

## Auditor's coverage (from findings.json)

**Area:** Quests and missions A-F: 31 questline directories under `data-otservbr-global/scripts/quests` (`a_pirates_tail` .. `forgotten_knowledge`), plus their quest-log catalog entries, storages, driving NPCs and boss event registrations.

**Fully checked (read by hand), 334 files:**

| Group | Files |
|---|---|
| a_pirates_tail | 7 |
| adventures_of_galthen | 10 |
| alawars_vault | 1 |
| an_uneasy_alliance | 2 |
| assassin_outfit | 1 |
| barbarian_test | 2 |
| behemoth | 1 |
| bigfoot_burden | 29 |
| chayenne_realm | 3 |
| children_of_the_revolution | 11 |
| cradle_of_monsters | 2 |
| cults_of_tibia | 42 |
| dangerous_depth | 24 |
| dark_trails | 7 |
| dawnport | 7 |
| deeper_fibula | 1 |
| deeplings_worldchange | 8 |
| demon_helmet | 2 |
| demon_oak | 7 |
| desert_dungeon_quest | 1 |
| devil_helmet | 1 |
| draconia | 3 |
| dreamers_challenge_quest | 21 |
| druid_outfits_quest | 2 |
| edron_rope | 1 |
| elemental_spheres | 11 |
| extension_mota | 1 |
| fathers_burden | 1 |
| feaster_of_souls | 14 |
| ferumbras_ascension | 54 |
| forgotten_knowledge | 42 |
| lib | 6 |
| npc | 5 |

The following library files were also read by hand:
- `data/libs/functions/boss_lever.lua`
- `data/libs/functions/spectators.lua`
- `data/libs/functions/functions.lua` (`kickerPlayerRoomAfterMin`, `roomIsOccupied`, `clearBossRoom`, `onDeathFor*`)
- `data/libs/functions/quests.lua`

**Only scanned by script, or partially read:**
- 12 ferumbras_ascension files and 1 forgotten_knowledge file.
- Scripted checks over all 332 .lua files in the 31 directories:
  - calls to functions not defined in v3.6.1
  - undefined constants
  - item ids against items.xml
  - CreatureEvent registration
  - aid/uid presence on the map, in the startup tables and in dynamic setters
  - walkability (via mapaudit DUMP) of 598 teleport and exit destinations
- Catalog 004, 012 (parts), 039 and 041 (mission storage ids only).
- `storages.lua` sections for the questlines.
- Questline NPCs, grepped for the storage keys only:
  - gnomerik, gnomission, commander_stone, gnomaticus, gnomewart, gnomespector, gnominus, xelvar, gnomally, gnomeral
  - curos, tereban_functions, black_bert, the_bone_master, a_dragon_mother, albinius, ivalisse, a_strange_chalice, lardoc_bashsmite, mazarius, avar_tar
- Boss monster files: `monster.events` lists and selected loot only.
- `freequests.lua` (disabled) and `time_guardiann.lua`.

**Not covered by the auditor:**
- Full dialogue trees of the questline NPCs.
- Stats, spells and loot of the questline bosses.
- Flood-fill reachability of whole quest areas.
- Map-only teleports with blocked destinations near these quests that were not attributed to a questline (e.g. 33807,31090,9 to 33736,31173,7 and 33790,31106,9 to 33754,31158,7).
- Runtime or in-game testing.
- Quest-log entries for questlines that have none in the catalog (Ferumbras' Ascension, Feaster of Souls, Dark Trails, A Pirate's Tail, Adventures of Galthen, and others).

## Verifier coverage (this pass)

**Fully checked:**
- Every file and line cited by the 30 findings was reopened and read. Neighbouring code was read where the verdict depended on it:
  - FA: seal, entrance, boss teleport, teleportation rod, boss kill, reward chest.
  - FK: challenger, dragon mother, entrance teleport, time machine, boss kill, catalog.
  - Dangerous Depths: Lardoc's barrel lines, the energy entrance.
  - Bigfoot's Burden: the warzone teleport, Gnomission, and the QuestLine values of all gnome NPCs.
  - Dreamer's Challenge: the Brotherhood lever, the sacrifice teleport, the two masters.
  - Demon Oak: all storage uses.
  - `data/libs/functions/party.lua` (`Participants`).
- Engine source consulted:
  - `creatureevent.cpp:23-47` (duplicate event names)
  - `scripts.cpp:80-160` (load order)
  - `game.cpp:8424-8432` (`onPrepareDeath` semantics)
  - `player_functions.cpp:273,2295-2320` (`getStorageValue`/`setStorageValue`)
  - `item_functions.cpp:748-790` (`transform`)
- Map, from my own mapaudit runs in the scratch dir:
  - BOX of both Dark Trails rooms, the Dawnport sanctuary area, the MotA extension, and the FK ice area on z13/z14.
  - FIND for items 519, 23814-23816, 22873/22874, 25054, 22156/22157, 21469 and 3374.
  - DUMP of the lever, teleport, statue and fount tiles.
  - Flood fills of the Dawnport sanctuary (with jungle grass treated as cuttable) and of the z13/z14 ice pockets.
  - Spawn scan of the boss rooms and the sanctuary area (`v/spawnbox.php`).
- TibiaWiki pages checked:
  - The Ravager, The Demon Oak Quest, Holy Icon
  - Tarbaz, Ferumbras Mortal Shell, Mysterious Scroll
  - The Time Guardian, Ragiaz
  - Zarcorix of Yalahar, The Source of Corruption

**Not covered:**
- No in-game tests. The read-only rule applies, and the server was not touched.
- Reachability of the second 22157 stair at 33499,31055,12 (noted under Q1-007).
- Drop rate for the mysterious scroll.
- Whether Canary upstream has fixed any of these (not checked).
