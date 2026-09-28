# Quests T-W: verified findings

Verifier pass over `findings.json` (24 findings, Q3-001 to Q3-024). Every cited file and line was re-opened. Map facts come from my own `mapaudit.exe` DUMP/BOX runs (output only in `scratchpad/audit/quests-3/mapaudit_v` and `.../v`). Engine behaviour was checked in `server/src`. The project was not modified.

Result: 20 confirmed (several with corrected severity, evidence or fix), 3 refuted (Q3-003, Q3-008, Q3-010), no finding left uncertain. One new issue (N1) came up while refuting Q3-003 and needs an in-game test. It is listed at the end.

Paths are relative to `server/data-otservbr-global/` unless noted.

---

## Confirmed

### Q3-001 (sev 2): Thieves Guild Mission 6 (Fishnapping) cannot be completed. The fish-room door never gets aid 51394
- **Locations:** `scripts/quests/the_thieves_guild_quest/actions_fish_napping_key.lua:6`, `actions_fish_napping_door.lua:10`, `startup/tables/door_quest.lua:494-498`
- **Evidence:** The key only works when `target.actionid == 51394`, and the exit is registered with `:aid(51394)`. Aid 51394 is not in `map-ids.tsv` or any startup table. A DUMP of 32359,32787,6 shows ground 409 plus item 7941 "closed door" (unpassable). 7941 is in no door table and no script handles it. door_quest.lua stamps this tile with aid 41714 (Mission04), which nothing handles. A BOX of 32350-32368,32780-32796,6 shows the fish room (32357-32359,32788-32791) closed on every side except that door. A DUMP of the room on floors 5, 6 and 7 found no stairs, ladder or hole. The fish (uid 9266, `scripts/actions/other/others/quest_system2.lua:128-136`) sets Mission06 2 → 3, and Dorian needs 3. Upstream Canary main has the same key script.
- **Player impact:** Every player stops at Mission06 = 2. Missions 6-8 and the outfit are blocked.
- **Fix:** Add `[51394] = { itemId = 7941, itemPos = { { x = 32359, y = 32787, z = 6 } } }` to `startup/tables/item.lua` (ItemAction). `map_attributes_loader.lua` loads ItemAction after QuestDoorAction, so this overrides the 41714 on the door item. Removing the stray Mission04 entry (door_quest.lua:494-498) is optional cleanup, because only the ground keeps 41714.
- **Why confirmed:** Code, map and load order all agree. No other entry to the room exists.

### Q3-002 (sev 2): What a Foolish Quest mission 9: `Contract` storage is never set to 0, so the contract can be neither signed nor returned
- **Locations:** `npc/sam.lua:106-110`, `npc/sam.lua:127-130`, `npc/sam.lua:138`, `scripts/quests/what_a_foolish_quest/action_contract.lua:7`, `npc/bozo.lua:448-460` (checkStorage handled at 692-696)
- **Evidence:** Sam's topic 3 only does `addItem(129)`. The inkwell (127) on the contract (129) needs `Contract == 1`. Sam's "contract" keyword needs `Contract == 0`. The only writer is sam.lua:138 (`= 1`), and it runs only after the signed contract is handed back. Nothing in `data/` or `data-otservbr-global/` sets Contract to 0. Upstream `action_contract.lua` is identical.
- **Player impact:** Everyone is stuck at Questline 29, so Jester missions 10-11, the addons and the achievements are unreachable.
- **Fix:** Correct as proposed. In sam.lua topic 3, add `player:setStorageValue(Storage.Quest.U8_1.WhatAFoolishQuest.Contract, 0)`. In action_contract.lua, check `~= 0`. Optionally guard sam.lua:99 so a second contract is not handed out once Contract ≥ 0.

### Q3-004 (sev 2): The First Dragon: Tamoril resets the dragon, Gelidrazah and secrets counters every time, and sacred sites visited before Tamoril are lost, which locks Zorvorax
- **Locations:** `npc/tamoril.lua:94-109`, `scripts/quests/the_first_dragon/movements_zorvorax_secrets.lua:29-31`, `movements_entrance_teleport.lua:20-28,68`, `actions_treasure_chest.lua:100-109`
- **Evidence:** "find" → yes → yes can be repeated during the event window (tamoril.lua:41-56, Jan 14-Feb 12). It always sets DragonCounter, GelidrazahAccess and SecretsCounter to 0. Each sacred tile adds +1 only once (its own storage < 1). The Zorvorax portal needs SecretsCounter ≥ 3.
- **Correction:** The lock is wider than reported. The three sacred sites (oasis, stone circle, Ab'dendriel suntower) have no gate. A player who steps on any of them before talking to Tamoril gets the tile flag, and the count (starting at -1) is then zeroed by Tamoril. That player can never reach 3. The ChestCounter case needs 5 chests, not 6, for Kalyassa (first chest -1 → 0). Treasure Hunter then never triggers with 20 chests. Gelidrazah access can be re-earned from the NPC, and dragon kills can be re-hunted. The Zorvorax lock is permanent.
- **Player impact:** Zorvorax, and so the full First Dragon questline, can be locked permanently. Up to 200 counted dragon kills can be erased.
- **Fix:** In tamoril.lua, initialise the three counters only when `< 0` (as ChestCounter already is). In movements_zorvorax_secrets.lua, use `math.max(0, counter) + 1`, or only record the tile when `TheFirstDragon.Questline >= 1`. Otherwise sites visited before Tamoril still leave the counter short. In actions_treasure_chest.lua, use `math.max(0, counter) + 1`. Existing affected characters need a one-time repair (SecretsCounter = number of tile storages ≥ 1).

### Q3-005 (sev 2): Queen of the Banshees first seal: a second pull of lever uid 30012 turns it into item 32400 ("sand"), and the wall stays shut until restart
- **Locations:** `scripts/quests/the_queen_of_the_banshees/action-1-first_seal_lever.lua:9-21`, `movement-1-first_seal_close_mw.lua:48-52`, `startup/tables/lever.lua:562-565`, `data/libs/functions/position.lua:280-297`
- **Evidence:** A DUMP shows lever 27260 at 32266,31861,11 and magic wall 2129 at 32266,31860,11. The 1st use removes the wall, creates trapdoor 369 and turns the lever into 2773. A 2nd use (before anyone steps down) recreates the wall and does `transform(32400)`. In items.xml, 32382-32410 are "sand". No branch handles 32400. `Position.revertItem` only transforms a lever that is 2773. Upstream is identical.
- **Player impact:** One extra pull by anyone blocks the first seal, and so the quest, for everyone until restart.
- **Fix:** `item:transform(27260)` in the `itemid == 2773` branch.

### Q3-006 (sev 2): The New Frontier Mission 9 arena flag is only cleared when Tirecz dies, and the 30-minute clear event is never cancelled
- **Locations:** `scripts/quests/the_new_frontier/action_arena.lua:39-51,66-71`, `creaturescripts_tirecz_kill.lua:33`, `data/libs/functions/game.lua:113-135`
- **Evidence:** The lever sets `Game.setStorageValue(Mission09[1], 1)` and schedules `clearArena` in 30 min. clearArena never resets the flag, and the only reset is in TireczDeath. Global storage is an in-memory Lua table (`globalStorageTable`) and is not in `startupGlobalStorages`. The event id is not kept, so an earlier team's timer can empty a later team's fight.
- **Player impact:** One failed team (death or logout before Tirecz) blocks Mission 9 (and the New Frontier outfit) for everyone until restart. Winning teams can be thrown out mid-fight.
- **Fix:** As proposed: keep the event id, call `stopEvent` on it in TireczDeath and before rescheduling, and reset the flag in `clearArena`.

### Q3-007 (sev 2, narrower than reported): Explorer Society finding chests set mission and QuestLine storages without checking the current step, and the brooch chest can roll QuestLine back
- **Locations:** `scripts/quests/the_explorer_society/actions_findings.lua:68-81`, `startup/tables/create_item.lua:2-12`, `startup/tables/door_quest.lua:73-76`, `npc/uzgod.lua:109-111`, `npc/angus.lua:172-176,337-343`, `npc/mortimer.lua:166-169,351-353`
- **Evidence:** Line 72 only checks `~= storageMissionValue`, then sets the mission value and QuestLine.
- **Corrections:**
  - The brooch chest (uid 14029, 32598,31934,15) **is** behind a quest door. The DwacatraDoor at 32598,31933,15 is the only access (BOX checked), and its storage is set only by Uzgod when he asks for the brooch (JoiningTheExplorers 1 → 2). The real path is: accept Uzgod's errand, then hand a mine pickaxe (one of the six from create_item.lua) to Angus or Mortimer, who accept any 4845 while JoiningTheExplorers < 5 (→ 5/5). Continue the questline and later open the still-unopened brooch chest: JoiningTheExplorers = 3 and QuestLine = 3. Finding chests that were already opened then say "empty", so later missions cannot be redone and the player is stuck.
  - The claim that the urn, parchment, logbook and other chests "happen with traded items" is **wrong**. Each NPC delivery step needs exactly the value that only its chest sets (e.g. angus.lua:249 `TheLizardUrn == 28`, :263, :273, :288, :303, `npc/berenice.lua:64/78`). The chest therefore has to be opened before delivery and is already "empty" afterwards. Each chest is also behind a door that is opened only when its mission starts, so no forward skip is possible either.
  - Related, same root cause: Angus/Mortimer "pickaxe" (angus.lua:173) is true for almost any player (`... or QuestLine > 1`). Saying "pickaxe" then "yes" while carrying a dwarven pickaxe resets JoiningTheExplorers and QuestLine to 5 at any stage (angus.lua:338-340, mortimer.lua:352-353).
  - The "The  is empty." message (getItemName(nil)) is cosmetic.
- **Player impact:** This is rare, but a character that hits it has its Explorer Society line rolled back and cannot recover (Astral Portals and follow-ups blocked).
- **Fix:** In actions_findings.lua, only advance when `getStorageValue(storageMission) == storageMissionValue - 1` (brooch: `== 2`), and never lower QuestLine. Always give the item on first open. Use `uniqueItem.rewardItemId` in the empty message. In angus.lua and mortimer.lua, restrict "pickaxe" to `JoiningTheExplorers >= 1 and < 5`.

### Q3-009 (sev 4, was 2): Mazzinor's health handler cancels all player damage and re-applies it without an attacker, so no experience, no bosstiary credit and a reduced loot group
- **Locations:** `scripts/quests/the_secret_library_quest/library_area/creaturescripts_mazzinor.lua:6-19,24-31`, `monster/quests/the_secret_library/bosses/mazzinor.lua:16-19`, `monster/quests/the_secret_library/wild_knowledge.lua` (no events), `scripts/quests/the_secret_library_quest/library_area/actions_mazzinor.lua:14-19`
- **Evidence:** In `src/game/game.cpp:8171-8179` the HEALTHCHANGE event runs before `std::abs` (line 8185), so primaryDamage is negative. `creature:addHealth(neg)` calls `combatChangeHealth(nullptr, …)` (creature_functions.cpp:583-600), so the damageMap never gets an entry (creature.cpp:535-572 builds exp and killers only from it). Secondary damage is dropped entirely. "wild knowledge" (spawned 4× by the lever) has no `monster.events`, so mazzinorDeath never runs for it and no aid-4951 vortex is created. "Supercharged Mazzinor" is never used.
- **Correction:** Reward-chest loot is **not** lost for everyone. `data/scripts/systems/reward_chest.lua:52-78` scores damageIn and healing too, so players hit by the boss and healers still get loot. Damage dealers who were never hit get nothing. Mazzinor sets no quest storage (not in `creaturescripts_kill.lua`), so this does not block progression. Severity is 4.
- **Player impact:** No 100,000 exp, no bosstiary progress (race 1605) and incomplete loot participation. The fight is plain, without its mechanic.
- **Fix:** Remove "mazzinorHealth" from mazzinor.lua events. Adding "mazzinorDeath" to wild_knowledge.lua is optional: the vortex only gives a 30 s outfit (movements_mazzinor.lua) that nothing checks.

### Q3-011 (sev 3): Shattered Isles sacrifice teleport (aid 12585) never checks the sacrifice
- **Locations:** `scripts/quests/the_shattered_isles_quest/movement_teleport.lua:1-6,16-30,41-44`
- **Evidence:** `src/canary_server.cpp:123-125` loads modules and scripts before the map. `Tile()` at file load therefore returns nil and `sacrifices` is an empty table. `completedSacrifice` is never used, and `if not sacrifices` is always false. The teleport item 1949 at 31919,32600,10 has destination 0,0,0 (issues-teleport.txt:520), so only the script moves the player, always to the success position. `.itemId` is also the wrong field (`itemid`).
- **Player impact:** The four-mushroom sacrifice is skipped.
- **Fix:** As proposed: keep Positions in the table, build `Tile(pos)` inside onStepIn, compare `thing.itemid` (nil-safe), send to failDestination when incomplete, and consume the items on success.

### Q3-012 (sev 3): Timed global events stack Mad Mage (every 4 h) and Pits of Inferno bosses (every 13 h) without checking for a live one
- **Locations:** `scripts/quests/their_masters_voice/globalevents_their_master_voice_mad_mage.lua:11-25`, `scripts/quests/the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua:11-24`, `raids/raids.xml:29`
- **Evidence:** Both onThink handlers always call `Game.createMonster(..., true, true)` with no existence check or cleanup. Mad Mage also has a raid (edron/mad_mage.xml) and the wave spawn. The Pits bosses have no other spawn in `world/`.
- **Player impact:** Unkilled bosses pile up (duplicates allowed), so reward loot and bosstiary kills can be farmed far above real-Tibia rates.
- **Fix:** As proposed: skip the spawn if one is alive (keep the creature id, or check `Game.getSpectators` around the spawn), and consider dropping the Mad Mage global event.

### Q3-013 (sev 1): Using any mirror (3463) calls the undefined global `onUseMirror`
- **Locations:** `scripts/quests/to_blind_the_enemy_quest/mirror.lua:12,27`
- **Evidence:** `onUseMirror` is defined nowhere in `data/` or `data-otservbr-global/`, and no other script registers 3463. At Questline 1 a plain use passes a placeholder table as target (`src/lua/functions/lua_functions_loader.cpp:195-201`), so `target:getActionId()` errors too. A creature target errors the same way.
- **Player impact:** A Lua error on every normal mirror use (mirrors are sold and dropped).
- **Fix:** As proposed: `return false` at the end, and guard with `target.isItem and target:isItem()`.

### Q3-014 (sev 1): The cat basket spawns the non-existent monster "Kitty", then indexes nil
- **Locations:** `scripts/quests/what_a_foolish_quest/action_cat_basket.lua:34-35`
- **Evidence:** Only "Cat" exists (`monster/mammals/cat.lua`). `luaGameCreateMonster` pushes nil for unknown names (game_functions.cpp:571-575), so `monster.uid` throws. Storage and item are already set by then.
- **Fix:** As proposed: use "Cat" and nil-check before `addEvent`.

### Q3-015 (sev 1): Missing nil checks and typos cause edge-case Lua errors (parts 1-5 confirmed, part 6 refuted)
- **Locations:** `scripts/quests/wrath_of_the_emperor/actions_mission02_firstcontact_repair_teleport.lua:41-52`, `scripts/quests/the_hidden_city_of_beregar/creaturescripts_pythius_the_rotten_kill.lua:5-6`, `scripts/quests/the_rookie_guard/mission12_into_fortress.lua:327-328`, `scripts/quests/their_masters_voice/globalevents_their_master_voice_mad_mage.lua:14-18`, `scripts/quests/the_pits_of_inferno_quest/globalevents_pits_of_inferno_bosses.lua:17`
- **Evidence:**
  1. WotE: all six pool tiles are 10494 on the map. A second coal within 60 s finds 10113 → `nil:transform`. The questline storage (lines 42-45) is already set, so only the coal and the error log are lost.
  2. Pythius: `Player(mostDamageKiller)` is nil when a summon or monster did the most damage.
  3. Rookie Guard (ported from upstream, still unguarded): global `target`, and `target:getName()` on an empty tile at Mission12 ≥ 8. `Tile(topos)` is also nil for a use on an inventory item, at any mission state.
  4. and 5. `setReward` before the nil check, and `rand.bossName` (undefined global). Both are reached only when createMonster fails (rare).
- **Refuted part (6):** Tirecz `COsNST_ME_TELEPORT` is not an error. `Lua::getNumber` on nil returns 0 (lua_functions_loader.hpp:215-219). The branch is also unreachable, because onDeath has already moved every player out of that range on the same floor. It is a harmless typo.
- **Fix:** As proposed for parts 1-5. Fixing the constant is cosmetic.

### Q3-016 (sev 4): Paradox Tower skull sacrifice uses the undefined global `FirstParadoxAcess` and shows a Krailos message
- **Locations:** `scripts/quests/the_paradox_tower/movement_sacrifice_skulls.lua:23-26`
- **Correction to evidence:** Nothing is written to key 0. `luaPlayerSetStorageValue` rejects key 0 with `reportErrorFunc("Storage key is nil")` (player_functions.cpp:2308-2311), and the read of key 0 always gives -1. The result: every completion shows the Krailos water text and logs a "Storage key is nil" error. `FirstParadoxAcess` (10105) is used nowhere else.
- **Fix:** Use `Storage.Quest.U7_24.TheParadoxTower.FirstParadoxAcess`, and drop or replace the Krailos text.

### Q3-017 (sev 4): Threatened Dreams raven herb cooldown is about 20.8 days
- **Locations:** `scripts/quests/threatened_dreams/event_raven_herb_bush.lua:47,53`
- **Evidence:** `os.time() + 60 * 30 * 1000` (seconds + 1,800,000).
- **Fix:** `os.time() + 30 * 60`.

### Q3-018 (sev 4): Asura portal bosses: expel timer is 100 min (the message says 10), and any aid-4914 exit gives the ancient map at Questline 5
- **Locations:** `scripts/quests/the_secret_library_quest/the_lament_asuras/movements_elemental_portals.lua:41,126,139`
- **Evidence:** `addEvent(expelPlayerFromRoom, 6000000, ...)`. `if position == hiddenMap1 or hiddenMap2` is always true.
- **Fix:** As proposed: `10 * 60 * 1000` and `position == hiddenMap2`.

### Q3-019 (sev 4): Ice Islands: the first husky killed is not counted
- **Locations:** `scripts/quests/the_ice_islands_quest/creaturescripts_husky_kill.lua:5-6`, `npc/iskan.lua:58,105,132`, `npc/sven.lua:57,130`
- **Evidence:** getStorageValue returns -1, so the first kill stores 0. After an Iskan or Sven reset to 0, counting works.
- **Fix:** `math.max(0, player:getStorageValue(...)) + 1`.

### Q3-020 (sev 4): Spike teleports ignore level, so the division level ranges are not enforced
- **Locations:** `scripts/quests/the_spike_tasks/movements_spike_teleport.lua:1-20,24-50`, `startup/tables/item.lua:212-283`
- **Evidence:** `level` is never read. There are no level doors or tiles near the 32234,32604,z teleports. TibiaWiki (The Spike): "Players cannot enter divisions unless they are in their respective level ranges" (25-49 / 50-79 / 80+).
- **Correction:** The existing `level = 80` values are not a usable mapping (every floor 8-15 has 80). The fix needs a per-floor min/max, with the floor-to-division mapping (Upper/Middle/Lower over floors 8-15) confirmed from TibiaWiki or the task NPCs' monsters before coding.
- **Fix:** Check `player:getLevel()` against the division range in onStepIn, and teleport back with a message on failure.

### Q3-021 (sev 4): Lokathmor and Ghulosh mechanics are dead code. The proposed fix is incomplete, and harmful for Ghulosh
- **Locations:** `scripts/quests/the_secret_library_quest/library_area/actions_parchment.lua:39-54`, `creaturescripts_lokathmor.lua:5-9`, `creaturescripts_ghulosh.lua:10-41`, `actions_lokathmor.lua`, `actions_ghulosh.lua`, `monster/quests/the_secret_library/ghulosh'_deathgaze.lua` (rewardBoss=false, loot={}, experience 0)
- **Evidence (confirmed):** `function onUse` is a global. The Action has no callback, and `luaActionRegister` returns false when `!isLoadedScriptId()` (action_functions.cpp:67-69). Item 28488 has no action. "dark knowledge" is never spawned (the lever spawns knowledge raiders), so the parchment never drops. Lokathmor never has speed 0, and "Lokathmor Stuck" is named differently, so `isStuck` is always false. Ghulosh's stage starts at 0 because the storage is -1. Upstream `actions_parchment.lua` is identical.
- **Correction to fix:** Renaming `onUse` and registering lokathmorDeath on dark_knowledge would still do nothing, because no dark knowledge spawns and Lokathmor never gets stuck. Initialising `Library.Ghulosh = 1` would make things worse. At 75 % Ghulosh would be **removed** (`creature:remove()`, so no death and no reward-chest event) and replaced by a Deathgaze with no loot, no exp, no reward flag and no way back. Today both are plain, killable fights.
- **Fix:** Leave them as plain fights until the full mechanic is implemented: spawn dark knowledge, put Lokathmor into a stuck state, and turn the Deathgaze back into Ghulosh with health carried over. Only the global-`onUse` leak is worth fixing now (make it `local function` or a method), so it cannot clash with other scripts.

### Q3-022 (sev 4): Their Master's Voice: after the first run the waves never summon the Mad Mage again
- **Locations:** `lib/quests/their_masters_voice.lua:54-67,86-109`
- **Evidence:** `mageSpawned` is never reset. `current_mage` is never assigned, so revertQuest cannot remove the mage. `valid_participants` is never cleared. From the 2nd run on, waves run past 25 until the 60-minute revert.
- **Fix:** As proposed: in revertQuest set `mageSpawned = false` and `valid_participants = {}`, and store `current_mage = mage:getId()`.

### Q3-023 (sev 5, was 4): The Scourge of Oblivion lists the unregistered event "SecretLibraryBossDeath"
- **Locations:** `monster/quests/the_secret_library/bosses/the_scourge_of_oblivion.lua:16-18`
- **Evidence:** No `CreatureEvent("SecretLibraryBossDeath")` exists in `data/` or `data-otservbr-global/`. `Monster::Monster` logs "Unknown event name" for each spawn (monster.cpp:54-57).
- **Correction:** Only the warning per spawn is proven. No quest step in this datapack depends on the Scourge's death, so "no completion hook runs" is unproven. Severity lowered.
- **Fix:** Remove the entry, or register it in the existing `killingLibrary` handler if a real-Tibia effect is confirmed.

### Q3-024 (sev 5): The Spike Task quest-log entry reads storages that are never written
- **Locations:** `lib/core/quests/catalog/003_spike_task.lua:3-33`
- **Evidence:** QuestLine, Gnomilly, Gnombold.Points and Gnomargery.Points (storages.lua:1931-1946) have no setter anywhere. Progress lives in Spike_Fame_Points.
- **Fix:** Point the entry at Spike_Fame_Points, or remove it if real Tibia shows no such quest-log entry.

---

## Refuted (for reference)
- **Q3-003:** The whirlpool tile's ground is item 469 "stairs" with `floorchange="down"` (items.xml:912-914). Stepping on 33525,31464,14 drops anyone to 33525,31464,15, inside the lever pocket (Tile::queryDestination, tile.cpp:903-947). The lever room and Brokul are reachable. The missing aid only removes the gate (see N1).
- **Q3-008:** Black Bert (Thais, 32340,32206,6) sells "the ring of the count" (7924) for 10,000 gp with no storage requirement (`npc/black_bert.lua:146`; `data/scripts/lib/register_npc_type.lua:160-170` parses his lowercase keys). Storkus accepts the ring at Questline 9, so a player who lost the Count can recover.
- **Q3-010:** Door 2's value 40 is indeed unreachable, but the door is redundant. With only freely openable doors, a flood fill from the Path of Defiance entry (reach.php over DUMPs of floors 8-10) reaches both the corridor south of door 2 and the room north of it. The routes are the free key door 8355 at 32967,32304,9 (no aid), the door at 32974,32296,9, and the ramps from floor 8 at 32953,32293-32297,9. No player impact.

---

## New issue found during verification (not in the auditor's list)

### N1 (sev 2, UNCERTAIN, needs an in-game test): Liquid Death stairs to Brokul's lever pocket have no gate, and the pocket has no way back up
- **Locations:** `scripts/quests/the_secret_library_quest/liquid_death/movements_bossWay.lua:3,40`, `actions_brokulLever.lua:7-27`, map 33525,31464,14 (ground 469 "stairs", floorchange down)
- **Evidence:** Aid 4901 is on no item, so the Questline ≥ 6 and 20-hour checks in movements_bossWay.lua never run. Anyone who steps on the stairs lands at 33525,31464,15. DUMP and BOX of 33514-33530,31457-31473,15 show a closed pocket with no stairs, ramp, ladder, rope spot or teleport, and no Lua position teleport targets it. The only exit is the BossLever (`minPlayers = 5`, every player Questline ≥ 6).
- **Player impact:** A player without a full qualified team (or below Questline 6) who walks onto the stairs may be trapped until death.
- **Test:** With a test character, step onto 33525,31464,14 and check for any exit from the pocket.
- **Fix (if confirmed):** In `startup/tables/item.lua` ItemAction, add `[4901] = { itemId = 469, itemPos = { { x = 33525, y = 31464, z = 14 } } }`. Use itemId 469 so only the ground gets the aid (`itemId = false` would also stamp the bubbles 13692 and fire the script twice). The step-in fires on the stairs tile before the floor change (game.cpp:1841-1844), so the gate works.

---

## Auditor's coverage (copied from findings.json)

**Fully checked:**
- scripts/quests/: the_explorer_society (11), the_first_dragon (17), the_gravedigger_of_drefia (29), the_great_dragon_hunt_quest (3), the_hidden_city_of_beregar (12), the_hunt_for_the_sea_serpent (2), the_ice_islands_quest (8), the_inquisition_quest (9), the_lost_brother (2), the_new_frontier (15), the_order_of_lion (5), the_outlaw_camp (5), the_paradox_tower (11), the_pits_of_inferno_quest (26), the_postman_missions_quest (3), the_primal_ordeal (2), the_queen_of_the_banshees (16), the_rookie_guard (11), the_secret_library_quest/** (46), the_shattered_isles_quest (4), the_spike_tasks (2), the_tainted_soul (1), the_thieves_guild_quest (5), the_travelling_trader (1), the_way_of_the_monk (3), their_masters_voice (5), thieves_guild (1), threatened_dreams (12), tibia_tales (1), tinder_box_quest_chyllfroest (4), to_blind_the_enemy_quest (1), too_hot_to_handle_quest (1), tower_defence_quest (1), triangle_tower_quest (1), troll_sabotage (1), unnatural_selection (3), waterfall (1), what_a_foolish_quest (8), white_pearl (1), wrath_of_the_emperor (22)
- lib/quests/their_masters_voice.lua, the_primal_ordeal.lua, the_queen_of_the_banshees.lua
- NPC branches: angus, tamoril (quest part), gelidrazahs_thirst, sam, bozo (mission table and handlers), ulala, berenice (Calassa), chantalle (key), kevin (missions 8-10), storkus (ring step)
- Quest-log catalogs 023, 026, 028, 032, 049, 003, 002
- Monster files: mad_mage, mazzinor (events), lokathmor and lokathmor_stuck, the_scourge_of_oblivion (header), the_count and the_weakened_count loot, the WotE emperor bosses (corpse ids)

**Scanned by script only:**
- Missing methods and undefined globals in all those files
- Every aid/uid registration against map-ids.tsv, startup tables and runtime setActionId
- Item ids and names, achievement names, createMonster names
- Storage cross-reference (storage_xref.txt) with a set/compare reachability pass
- Quest-log mission storages without a setter
- Event names on the monsters these scripts spawn

**Not covered:**
- Full NPC dialogues (Dorian, Henricus, Zalamon, Chrak, Kevin's other missions, Riddler, the Queen of the Banshees NPC, Lazaran, Tereban/Taegen, Dedoras, the Spike gnomes, Vascalir)
- Most quest-log state texts
- Boss stats and loot against TibiaWiki
- Runtime testing
- Beregar aid 50111 and Lost Brother aid 12441 (intent unknown)
- Paradox Tower reward-tile puzzle (aids 50308-50311), and WotE `if i == 1 or 4` wall restore (actions_mission01_lights.lua:51-71): seen but not judged

## Verifier's own coverage
- **Checked by hand:** Every cited file and line for all 24 findings. Engine paths: canary_server.cpp load order, Game::combatChangeHealth, internalMoveCreature, Tile::queryDestination, Creature::onDeath, luaCreatureAddHealth, luaPlayerSet/GetStorageValue, getNumber, pushThing, luaActionRegister, luaGameCreateMonster, and the Monster constructor event registration. Also data/libs boss_lever.lua, reward_chest.lua, reward_boss.lua, game.lua global storage, doors.lua and the door scripts. Upstream Canary main was compared for actions_parchment.lua, action_contract.lua, action-1-first_seal_lever.lua and actions_fish_napping_key.lua (all identical). TibiaWiki was used for The Spike.
- **Checked by script:** Path of Defiance reachability over floors 8-10 (reach.php on full-tile DUMPs, with floor-change and door handling). The Liquid Death pocket item scan.
- **Not done:** No in-game test (N1 needs one). The Spike floor-to-division mapping was not confirmed. I did not look for new bugs outside what the findings cite, apart from N1 and the Explorer Society "pickaxe" rollback noted under Q3-007.
