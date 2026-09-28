# Monsters + raids: verified findings

Verifier pass over `findings.json`. I re-opened every cited file and line, and checked the engine behaviour in `server/src`. I compared values against TibiaWiki (raw infobox pages and loot statistics). Helper scripts I wrote: `v_raidsim.php` (raid scheduler Monte Carlo) and `v_posdmg.php` (positive attack damage scan), both in this directory.

Result: **20 confirmed, 1 uncertain (MON-003), 0 refuted.** Several findings needed corrections (severity, impact, locations or fix); they are marked **Correction**. Paths are relative to `C:/Users/svega/TibiaOT/`.

---

## Confirmed

### MON-001 (severity 2, was 1): Grimvale full moon adds a new Feroxa every 5 minutes until restart
- **Locations:** `server/data-otservbr-global/lib/quests/grimvale.lua:18-27` (`removeFeroxa`) and `:46-47` (`final()`). The trigger is `scripts/quests/grimvale/globalevents_grimvale_feroxa.lua:2,15-21` (the 13th; `Feroxa.Chance` starts at -1, so it fires at startup).
- **Evidence:** `removeFeroxa(feroxa:getId())` receives a number, which is always truthy. It then calls `Game.createMonster("Feroxa", Position(33380,31537,11), true, true)` and schedules itself again, with no exit. `luaGameCreateMonster` (game_functions.cpp:569-608) only returns nil when placement fails. The tile exists on the main map (mapaudit DUMP: ground 104).
- **Impact:** from about 75 min after startup on the 13th, a new 100k-HP Feroxa (with `FeroxaTransform`) appears every 5 min, about 270 before the 06:00 shutdown. The encounter becomes unplayable.
- **Correction:** severity 1 → 2. Idle monsters (no player in view) stop thinking, so this is not server instability, but the fight is blocked.
- **Correction (fix):** the auditor's fix removes form 1 after 5 minutes. That puts an undocumented time limit on the fight, and it does nothing once the boss has transformed (each transform is a new creature id). TibiaWiki only says Feroxa "always spawns on the 13th". Smallest safe fix: delete the `addEvent(removeFeroxa, ...)` in `final()` and the recursion, so exactly one Feroxa spawns per full moon. If a respawn is wanted, only create one when no Feroxa creature exists. There is no upstream fix (the auditor reports the same code in Canary main).

### MON-002 (severity 2): Feroxa's final form never spawns, and her bosstiary entry can never be credited
- **Locations:** `monster/quests/the_curse_spreads/feroxa3.lua:57`, `feroxa4.lua:57` (`"feroxaDeath"`); `scripts/quests/grimvale/creaturescripts_feroxa_transform.lua:28,35` (`CreatureEvent("FeroxaDeath")` creates Feroxa5); `feroxa.lua:28-31` (the only bosstiary table); `feroxa5.lua` (no bosstiary).
- **Evidence:** `CreatureEvents::creatureEvents` is a `std::map<std::string, ...>` (creatureevent.hpp:102) and `getEventByName` uses `find(name)`, so the lookup is case-sensitive. `Monster::Monster` (monster.cpp:54-59) logs "Unknown event name" and does not attach the event. Form 1 is removed by `FeroxaTransform` (`creature:remove()`), never killed.
- **Impact:** killing form 3/4 (130k HP, 0 exp, empty loot) ends the fight with nothing. Feroxa5 (the only form with loot) never appears, and race 1149 is never credited. The same applies to the Feroxa legacy raid (`raids/edron/feroxa.xml`, which spawns form 1). TibiaWiki confirms race_id 1149 and that "only the final form ... will grant you a kill count in the Bosstiary".
- **Fix:** as the auditor suggests: `"FeroxaDeath"` in `feroxa3.lua:57` and `feroxa4.lua:57`, and `monster.bosstiary = { bossRaceId = 1149, bossRace = RARITY_NEMESIS }` in `feroxa5.lua`. Also apply the MON-003 fix, because Feroxa5 sets `monster.name` together with `rewardBoss`.
- **Note:** TibiaWiki also says players get "two sets of loot" in the fight. Canary's killable werewolf forms (feroxa3/4) have `loot = {}` and `rewardBoss = false`. This is a smaller, separate gap.

### MON-004 (severity 4): 15 bosses reset their reward participation table whenever any creature is placed in view
- **Locations:** the `mType.onAppear` blocks in `monster/bosses/bakragore.lua:142`, `chagorz.lua:135`, `ichgahal.lua:142`, `murcion.lua:128`, `vemiath.lua:139`, `mitmah_vanguard.lua:147`; `monster/quests/no_rest_for_the_wicked/bosses/arbaziloth.lua:185`; `quests/grave_danger/the_red_knight.lua:100`, `rewar_the_bloody.lua:109`, `rewar_the_bloody_inv.lua:108`, `nargol_the_impaler.lua:108`, `magnor_mournbringer.lua:106`; `quests/marapur/timira_the_many-headed.lua:131`; `quests/soul_war/dreadful_disruptor.lua:150`; `quests/twenty_years_a_cook/bosses/dragon_hoard.lua:138`. The reset itself is `server/data/libs/functions/monster.lua:160`. A script scan found exactly these 15 unguarded blocks.
- **Evidence:** `Game::placeCreature` (game.cpp:1389-1401) calls `onCreatureAppear` on every spectator. `Monster::onCreatureAppear` (monster.cpp:294-322) runs the Lua `onAppear` with the appearing creature. `setReward(true)` sets `_G.GlobalBosses[id] = {}`. `BossThink` re-adds only the current target list (`reward_boss.lua:91-114`), and `BossDeath` pays only the entries left in that table (`reward_chest.lua:49-68`).
- **Impact:** after each boss summon (Bakragore 2, Ichgahal and Murcion up to 8, Arbaziloth 2), player summon or familiar, player login in view, or scripted spawn:
  - players who dealt damage but are no longer in the target list (dead, logged out, out of reach) are dropped and get no reward;
  - everyone's `damageIn` and `healing` before the reset are lost.
- **Correction:** walking or teleporting into view does not trigger it; `internalMoveCreature` calls `onCreatureMove`. Only creature placement does.
- **Correction (fix):** use the guarded version: `if creature:getId() == monster:getId() and monster:getType():isRewardBoss() and not _G.GlobalBosses[monster:getId()] then monster:setReward(true) end`. Do not delete the blocks. For Timira (which sets `monster.name`, see MON-003) the self-appear call may be the only thing that enables the reward.

### MON-005 (severity 4): reward chest cuts every stackable boss drop to 100
- **Locations:** `server/data/libs/functions/container.lua:78-79` (`addRewardBossItems`). Examples: `monster/bosses/bakragore.lua:87` (crystal coin maxCount 165), `:88` (ultimate mana potion 198), `vemiath.lua:81` (125), `ichgahal.lua:85` (115), `chagorz.lua:81` (108), `the_abomination.lua:94` (200), `quests/the_dream_courts/bosses/izcandar_the_banished.lua:107` (royal star 199), `quests/kilmaresh/urmahlullu_the_weakened.lua:83` (royal star 168).
- **Evidence:**
  - `luaContainerAddItem` clamps the count: `if (it.stackable) count = std::min<uint16_t>(count, it.stackSize)` (container_functions.cpp:173-175).
  - `generateLootRoll` counts are uniform up to maxCount (`randValue % (max-min+1) + min`, monstertype.lua:59) and are summed across duplicate entries.
  - The corpse path (`addLoot`, container.lua:15-27) splits into stacks; the reward path does not.
- **Impact:** any stackable roll above 100 is silently cut to 100 in the reward container. For example, Bakragore crystal coins roll above 100 in about 39% of drops, losing up to 650k gold.
- **Correction (count):** 72 reward-boss files have at least one entry with maxCount > 100. The auditor's "100 bosses" includes summed duplicates.
- **Fix:** as the auditor suggests: add stackables in `getStackSize()` chunks, as `addLoot` does.

### MON-006 (severity 4): legacy XML raids are not random; 37 of 62, including every world-boss raid, never happen
- **Locations:** `server/src/lua/creature/raids.cpp:120-134`; `server/data-otservbr-global/raids/raids.xml`; `server/config.lua:496` (`disableLegacyRaids = false`), `:528-529` (daily shutdown at 06:00).
- **Evidence:** `required = (uint32)(10,000,000 * interval) / 60` wraps in uint32, and `shouldStart = required >= roll` with roll in 0..10,000,000. I recomputed: interval2 500 → 60,787,609; 1440 → 11,859,558; 360 → 20,860,586; 300 → 65,105,681; 6000 → 13,623,432. All of these give probability 1; Feroxa (430) gets 5,032,704, about 0.50.
  - The first eligible raid in list order starts, non-repeat raids are erased (`raidList.erase`), so raids run in ascending `margin` order.
  - My simulation (`v_raidsim.php`, 200 runs over 24 h) reproduces the auditor's timeline exactly (Gnarlhounds 0:20, WarWolf 0:52, ... Undead Darashia 23:17).
  - 37 raids never happen: Orshabaal, Ghazbaran, Morgaroth, Gaz'haragoth, Omrafir, Horned Fox, Necropharus, Zevelon, Fernfang, Dharalion, both Rotties, Sheng, Chayenne, Feroxa, and others.
  - None of these bosses has a static spawn in `otservbr-monster.xml`, and none has a Lua raid.
- **Impact:** the same ~25 small raids run every day at fixed times. The world-boss raids, and their loot and bosstiary kills, are unavailable (except via god `/raid`).
- **Fix:** as the auditor suggests: port the raids to the Lua `Raid` system (`scripts/raids/*`), at least the boss raids, and then set `disableLegacyRaids = true`.
- **Note:** that switch also turns off the Sunday "Orc Backpack" entry in `raids_schedule.lua` (see MON-007), which is currently the only working entry there.

### MON-007 (severity 4): the Draptor raid is overwritten by the Undead Cavebear raid; scheduled raid names do not exist
- **Locations:** `scripts/raids/monsters/draptor.lua:1,4` and `undead_cavebear.lua:1,4` (both `Zone("farmine.draptor")` / `Raid("farmine.draptor")`); `scripts/globalevents/others/raids_schedule.lua:3,6,9,12,15,18,22`; `scripts/raids/monsters/rats.lua:4` and `thais/rats.lua:4`; `monsters/wild_horses.lua:5` and `thais/wild_horses.lua:5`; `scripts/actions/mounts/mounts.lua:12`.
- **Evidence:**
  - `Encounter(name, config)` returns the registered object and `resetConfig` wipes its stages (encounters.lua:85-116). `Raid.registry[self.name]` is overwritten.
  - `Zone(name)` reuses the zone, so the areas are merged.
  - On Windows the scripts load alphabetically, so `undead_cavebear.lua` wins: one raid spawning Undead Cavebears in both boxes (Zao included).
  - `luaGameStartRaid` (game_functions.cpp:751-770) only knows `raids.xml` names, so "Midnight Panther", "Draptor", "Undead Cavebear", "Titanica" and "Halloween Hare" silently do nothing.
  - Draptor and Grand Mother Foulscale have no static spawn.
- **Impact:**
  - The Draptor mount (`mounts.lua:12`, tamed from a Draptor; achievement "Scales and Tail") is unobtainable.
  - Undead Cavebears can appear in Zao.
  - All schedule entries except Sunday's are dead.
- **Corrections:**
  - The Sunday 13:00 "Orc Backpack" entry does work (it is in raids.xml and is never consumed by the scheduler, see MON-006).
  - On Linux the directory order is not guaranteed, so either raid may win there.
  - The wild-horse claim is overstated. The `thais/` version (initialChance 30 = 30% per check, maxChecksPerDay 2, minGap 23h, minActivePlayers 0) gives about a 51% chance per day, checked in the first two minutes of each calendar day. It does not fire "within minutes after every restart".
  - The rats/wild_horses duplicates only silently override each other's settings (low impact).
- **Fix:** as the auditor suggests (give the cavebear raid its own zone/raid name; drop the duplicates; make the schedule use `Raid.registry[...]:tryStart(true)` or remove the dead entries).

### MON-008 (severity 4): monster attacks with positive damage heal the target
- **Locations:** all 40 cited lines are correct; `v_posdmg.php` reproduces exactly those 40. **Addition:** `monster/quests/rotten_blood/walking_pillar.lua:100` (`"extended energy chain"`, -800..1200). The named spell reads the monster's min/max via `Monster::getCombatValues` (monster.cpp:2438-2446), so about 40% of its rolls heal.
- **Evidence:**
  - `deserializeSpell` keeps the sign (monsters.cpp:69-70). Melee only overrides it when both `attack` and `skill` are set (:105-108).
  - `getCombatDamage` rolls `normal_random(min, max)` (combat.cpp:79-83).
  - `combatBlockHit` returns early without clamping for `value > 0` (game.cpp:7591-7593).
  - `combatChangeHealth` heals when `value > 0` (game.cpp:8054-8086).
- **Impact:** as described by the auditor. Gryphon, Oberon's Bile/Hate/Ire/Spite, Black Vixen, Sharpclaw, Darkfang, Undead Elite Gladiator, Animated Rhino and Cursed Gladiator always heal with those attacks. The mixed-sign entries sometimes heal and hit weaker. Walking Pillar should be added to the list.
- **Fix:** make both values ≤ 0, using TibiaWiki ranges.

### MON-009 (severity 4): undefined constants in monster attacks and spell scripts
- **Locations:**
  - `monster/demons/grimeleech.lua:116,117,119`
  - `scripts/spells/monster/souleater_wave.lua:2`, `plaguesmith_wave.lua:2`, `priestess_firering.lua:4`, `plant_abomination_wave.lua:4`, `large_holy_ring.lua:21`, `plagirath_bog.lua:3`
  - `monster/reptiles/harpy.lua:100`, `monster/bosses/izcandar_champion_of_summer.lua:118`
  - 26 `*_skill_reducer*`/buff files using `CONDITION_PARAM_SKILL_DEFENSEPERCENT` (lisa and walker twice each), plus `big_skill_reducer.lua:7` (`CONDITION_PARAM_SKILL_DEFENSE`)
- **Evidence:**
  - None of `COMBAT_LIFEDRAINDAMAGE`, `COMBAT_MANADRAINDAMAGE`, `COMBAT_PARAM_SHOOT_EFFECT`, `COMBAT_PARAM_SHOOT`, `CONDITION_PARAM_SKILL_DEFENSE(PERCENT)`, `CONST_ME_CONST_ME_HOLYAREA`, `CONST_ME_POISON` or `CONST_ME_REDSPARK` exists in `server/src`, and none is defined in Lua.
  - `Lua::getNumber` turns nil into 0 (lua_functions_loader.hpp:215-236).
  - So key 0 is `COMBAT_PARAM_TYPE`, and `CONST_ANI_FIRE` = 4 = `COMBAT_UNDEFINEDDAMAGE` (priestess ring). The value 0 is `COMBAT_PHYSICALDAMAGE` (souleater/plaguesmith waves). The monster attack `type = nil` keeps the default `COMBAT_UNDEFINEDDAMAGE` (monsters.hpp:236).
  - `ConditionParam_t` starts at 1, so key 0 is ignored.
- **Impact:** as described by the auditor. Users: Souleater, Lovely Souleater, Corrupted Soul (souleater wave); Plaguesmith; Priestess of the Wild Sun and Sister Hetai (targetfirering); Dark Torturer, Eclipse Knight, Morgaroth, Deaththrower (dark torturer reducer); Warlock, Zarabustor, Hellflayer (warlock reducer); and so on.
  - Visual only: harpy, Izcandar heal, Plagirath bog, `largeholyring` (used by Converter and Wandering Pillar).
  - `plant abomination wave` is unused.
- **Fix:** as the auditor suggests (`COMBAT_LIFEDRAIN`/`COMBAT_MANADRAIN`, `COMBAT_PARAM_DISTANCEEFFECT`, `CONDITION_PARAM_SKILL_SHIELDPERCENT`/`CONDITION_PARAM_SKILL_SHIELD`, `CONST_ME_HOLYAREA`, existing effects instead of POISON/REDSPARK). All the replacement constants exist in `server/src`.

### MON-010 (severity 4): Roshamuul frazzlemaw/silencer kills are never counted for Sandomo
- **Locations:** `scripts/quests/roshamuul_quest/creaturescripts_lower_roshamuul.lua:1-3,8-10`; `npc/sandomo.lua:55-61,108-109`; `lib/core/storages.lua:1979-1980`.
- **Evidence:** `ROSHAMUUL_KILLED_FRAZZLEMAWS` and `ROSHAMUUL_KILLED_SILENCERS` appear nowhere else in `data/` or `data-otservbr-global/`, so both are nil. `setting[...]` is therefore nil and the handler returns early. Frazzlemaw and Silencer register `RoshamuulKillsDeath` (`frazzlemaw.lua:17`, `silencer.lua:17`).
- **Impact:** Sandomo always reports 0 kills; only the mortar counts toward inquisition gold.
- **Fix:** use `Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Killed_Frazzlemaws` / `..._Silencers`.

### MON-011 (severity 4): Professor Maxxen and Grand Mother Foulscale summon names that do not exist
- **Locations:** `monster/quests/hero_of_rathleton/professor_maxxen.lua:74` ("glooth smasher"); `monster/raids/grand_mother_foulscale.lua:68` ("dragon hatchlings").
- **Evidence:** the only monster types are "Glooth Masher" and "Dragon Hatchling". `Monster::onThinkDefense` → `Monster::createMonster` → `Monsters::getMonsterType` logs "Monster with name ... not exist" (monsters.cpp:346-356). TibiaWiki (Grand Mother Foulscale): "Summons 4 Dragon Hatchlings at once".
- **Impact:** no hatchlings; Maxxen is missing one summon type; an error is logged on each attempt that passes its chance.
- **Correction:** the log rate is about every 10-20 s, not every 2-4 s. Foulscale currently never spawns, because her only source is the Draptor raid broken by MON-007. That part matters once MON-007 is fixed.
- **Fix:** "glooth masher" and "dragon hatchling".

### MON-012 (severity 4): Eradicator's second form uses Rupture's bosstiary race id
- **Locations:** `monster/quests/heart_of_destruction/eradicator2.lua:30` (1225); `eradicator.lua:17` (1226); `rupture.lua:17` (1225).
- **Evidence:** `luaMonsterTypeBossRaceId` sets `info.raceid` and calls `addBosstiaryMonster` (monster_type_functions.cpp:1805-1807). The kill credit uses `info.raceid`.
- **Impact:** an Eradicator kill in the Eradicator2 form counts for Rupture.
- **Correction (added impact):** `addBosstiaryMonster` keeps the first registration (io_bosstiary.cpp:126-135), and on Windows `eradicator2.lua` loads before `rupture.lua`. So race 1225 maps to the type "Eradicator2", and `getMonsterTypeByBossRaceId(1225)` returns Eradicator2 for Rupture's bosstiary data and for boosted-boss selection (the name "Eradicator2" and Eradicator's outfit).
- **Fix:** `bossRaceId = 1226` in `eradicator2.lua`.

### MON-013 (severity 4): Ferumbras Mortal Shell has no bosstiary entry; the entry sits on Ascending Ferumbras
- **Locations:** `monster/quests/ferumbras_ascension/bosses/ascending_ferumbras.lua:28-31`; `ferumbras_mortal_shell.lua` (no `bosstiary`, no `raceId`).
- **Evidence:** TibiaWiki raw pages. Ascending Ferumbras has race_id 1204, no bosstiary class, and "will transform into a Destabilized Ferumbras when killed". Ferumbras Mortal Shell has race_id 1206, `bosstiaryclass = Nemesis`, and is "the last stage of Ferumbras".
- **Fix:** move the table to `ferumbras_mortal_shell.lua` with `bossRaceId = 1206`, `RARITY_NEMESIS`.

### MON-014 (severity 4): Monk's Apparition reuses Druid's Apparition race id 1946
- **Locations:** `monster/quests/soul_war/normal_monsters/monk's_apparition.lua:16`; `druid's_apparition.lua:16`.
- **Evidence:** TibiaWiki gives Monk's Apparition race_id 2636 (implemented 15.00, so it exists in 15.11) and Druid's Apparition 1946.
- **Correction (impact):** `Game::addBestiaryList` keeps the first registration (game.cpp:9202-9209), and on Windows `druid's_apparition.lua` loads first. So Druid's Apparition does not disappear. Instead, Monk's Apparition has no bestiary entry of its own and its kills count toward Druid's Apparition. On Linux either could win.
- **Fix:** `monster.raceId = 2636`.

### MON-015 (severity 4): wrong loot ids; non-pickupable ids can never drop
- **Locations and evidence (items.xml plus 15.11 client appearance flags; field 18 = take):**

| Location | Current id | Problem |
|---|---|---|
| `monster/bosses/sugar_daddy.lua:91` | 48252 | this is brigadeiro; beijinho is 48253 |
| `monster/bosses/sugar_daddy.lua:92` | 45642 | ring of temptation (already listed at :88) |
| `monster/bosses/izcandar_champion_of_summer.lua:99` | 26189 | incandescent crown; the winter form uses 23533, ring of red plasma |
| `monster/bosses/dharalion.lua:95` | 3257 | flags usable/unpass/unmove, no take; 3103 is the pickupable cornucopia |
| `monster/quests/adventures_of_galthen/megasylvan_yselda.lua:79`, `a_pirates_tail_quest/ratmiral_blackwhiskers.lua:87`, `a_pirates_tail_quest/tentuglys_head.lua:74`, `feaster_of_souls/the_dread_maiden.lua:89` | 51302 | unnamed bottom/unpass/unmove/unsight object; the 15 other bosses use 49271 |
| `monster/quests/the_secret_library/bosses/thawing_dragon_lord.lua:69` | 7741 | usable/unpass/unmove/light/height, no take; TibiaWiki lists "Ice Cube" as its loot, and 7441/7442 are pickupable |

  - `Container::queryAdd` returns `RETURNVALUE_CANNOTPICKUP` for these (container.cpp:552-554). No items.xml `pickupable` override exists.
- **Correction (reachability):**
  - Sugar Daddy and Thawing Dragon Lord have static spawns.
  - Izcandar and the four lever bosses are reachable.
  - Dharalion only comes from a legacy raid that never runs (MON-006).
- **Fix:** as the auditor suggests.

### MON-016 (severity 4): The False God always drops Underworld Rod and War Axe
- **Locations:** `monster/quests/cults_of_tibia/bosses/the_false_god.lua:87-88` (chance 117270 and 127270, `rewardBoss = true`).
- **Evidence:** `generateLootRoll` compares `getLootRandom()` with `chance * factor` (monstertype.lua:39-50), so any chance above 100000 always drops. The neighbouring entries use 5-digit values.
- **Fix:** 11727 / 12727.

### MON-017 (severity 4): Werelord bosses drop most of their loot table on every kill (chance 13600000)
- **Locations:** `monster/quests/the_curse_spreads/black_vixen.lua:80`ff (14 of 24 entries), `bloodback.lua:79`ff (13/19), `darkfang.lua:79`ff (15/21), `shadowpelt.lua:78`ff (15/22), `sharpclaw.lua:79`ff (14/18). 71 entries in total; all five are `rewardBoss = true`.
- **Evidence:** TibiaWiki Loot_Statistics for Black Vixen (766 kills): stealth ring 9.9%, moonlight rod 7.7%, black pearl 27%, ultimate mana potion 13.6%.
- **Correction:** fox paw, platinum coin and werefox tail are "always" on TibiaWiki (not only gold), and gold is about 82%. Raised to high confidence.
- **Fix:** use the loot-statistics rates; keep 100000 only for the always-drop items.

### MON-018 (severity 4): bosses with zero experience or empty loot versus TibiaWiki
- **Locations and evidence (TibiaWiki raw pages):**
  - `monster/quests/cults_of_tibia/bosses/the_source_of_corruption.lua:5,74`: exp 0 and `loot = {}` (rewardBoss). TibiaWiki: exp 50000, "final boss of the Cults of Tibia Quest", 47 loot entries (gold 1-200 always, ...). It is killable and spawned by `creaturescripts_bosses_mission_cults.lua:8`.
  - `monster/bosses/brain_head.lua:5,10`: exp 0, hp 75000. TibiaWiki: hp 230,000, exp 50,000.
  - `monster/quests/cults_of_tibia/bosses/the_sandking.lua:5`: exp 0. TibiaWiki: exp 200000. The real Sandking is created and killed via `creaturescripts_sandking.lua:123`.
  - `monster/quests/grave_danger/bosses/sir_nictros.lua:47,87`: `rewardBoss = false`, empty loot. TibiaWiki loot is only "Death Oyoroi (rare)"; the shared loot sits on Sir Baeloc, so this part is minor.
- **Correction:**
  - `monster/bosses/fleshslicer.lua:70` is not spawned anywhere (no world spawn, no script), so it has no player impact; I dropped it from the finding.
  - The Sandking already has a loot table; only its exp is wrong.

### MON-019 (severity 4): experience above real Tibia for the Issavi monsters and the Soul War apparitions
- **Locations:**
  - `monster/magicals/sphinx.lua:5` (7500), `manticore.lua:5` (5100), `feral_sphinx.lua:5` (8800)
  - `monster/quests/soul_war/normal_monsters/{druid's,knight's,monk's,paladin's,sorcerer's}_apparition.lua:5` (28600 each)
- **Evidence (TibiaWiki history):**
  - Sphinx 6980, Manticore 4750, Feral Sphinx 8450: all from the 14 Nov 2023 reduction (-7%, -7%, -4%), before client 15.11.
  - Apparitions: 28,600 → 21,450 (Apr 2021) → 18,870 (Jun 2021), which was the value during the 15.11 era. Raised to 21,130 on 5 Aug 2026.
- **Correction:** the apparitions are 52% above the 15.11-era value (35% above today's). All five apparition files are affected, not only druid and monk. Confidence raised from low to high.
- **Fix:** 6980 / 4750 / 8450; apparitions 21130 (current) or 18870 (15.11-era).

### MON-020 (severity 4): Izcandar Champion of Summer/Winter leave a permanent blocking object as corpse
- **Locations:** `monster/bosses/izcandar_champion_of_summer.lua:19`, `izcandar_champion_of_winter.lua:19` (`corpse = 25151`).
- **Evidence:** client flags for 25151 are bottom, unpass, unmove and unsight. Its items.xml entry is the range `fromid="25146" toid="25155" name="dragon"` (a multi-tile dragon decoration) with no decay.
- **Reachability:** `creaturescripts_Izcandar.lua` keeps the boss in champion form for much of the fight, so kills in that form are common.
- **Correction:** the auditor said 25151 has no items.xml entry; it does, but as a decoration piece. The conclusion is unchanged.
- **Impact:** an undecaying, sight-blocking tile at the death spot until the daily restart. Loot still works through the `BossDeath` bag fallback.
- **Fix:** use a container corpse (6068 like Izcandar the Banished, or the TibiaWiki corpse).
- **Unverified side note:** the champion forms have exp 6900 and no bosstiary, while the Banished form has 55000 and race 1699. A kill in champion form therefore gives less exp and no bosstiary credit. Not checked against TibiaWiki.

### MON-021 (severity 4): death events registered under names that do not exist; Library Liberator unobtainable
- **Locations:** `monster/quests/the_secret_library/bosses/the_scourge_of_oblivion.lua:17`; `monster/raids/giant_spider_wyda.lua:56` and `server/data/scripts/creaturescripts/monster/giant_spider_wyda_death.lua:1`; `monster/bosses/mitmah_vanguard.lua:22`; `monster/quests/twenty_years_a_cook/bosses/dragon_hoard.lua:17`.
- **Evidence:** no `CreatureEvent` named `SecretLibraryBossDeath`, `Wyda`, `iksupanBossesDeath` or `TwentyYearsACookBossDeath` exists. "Library Liberator" is only defined (`register_achievements.lua:466`) and granted nowhere. The Scourge of Oblivion is reachable by lever (`actions_the_scourge_of_oblivion.lua`).
- **Corrections:**
  - Giant Spider Wyda and Dragon Hoard are never spawned, so their wrong names have no current effect. "Someone's Bored" also needs a spawn source.
  - Mitmah Vanguard only logs "Unknown event name" on each spawn; no quest depends on it.
- **Fix:** as the auditor suggests; the main item is a death event for the Scourge of Oblivion that grants "Library Liberator".

---

## Uncertain

### MON-003 (severity 4): reward bosses that set `monster.name` may get no reward chest (order of two onSpawn assignments)
- **Locations:** `server/data/scripts/lib/register_monster_type.lua:7` (`for _, parse in pairs(self)`), `:17-25` (name → `onSpawn = HazardMonster.onSpawn`), `:199-204` (rewardBoss → `onSpawn = setReward(true)`).
- **Affected (script scan):**
  - Reachable today: `quests/heart_of_destruction/eradicator2.lua`, re-created by `EradicatorTransform` via `Game.createMonster`, which calls `onSpawn`.
  - Reachable only after MON-002 is fixed: `quests/the_curse_spreads/feroxa5.lua`.
  - Never spawned: `bosses/the_rootkraken.lua`.
  - Not affected: Timira (onAppear enables the reward), Megalomania Blue/Green (reached via `setType`), Megalomania Purple (own onSpawn after register, per PATCHES.md).
- **Evidence:**
  - Both parsers assign `mtype.onSpawn`, and the later one wins.
  - If the name parser runs last, no `BossDeath` is registered, and `Monster::dropLoot` skips corpse loot for reward bosses (monster.cpp:2523). The kill then yields nothing.
  - `canary.exe` embeds "LuaJIT 2.1.1781602682", a 2026 rolling build. As far as I know that build seeds string hashing per state, so the `pairs()` order, and with it the winner, can change between server starts. The LuaJIT source is not in the repo, so I could not confirm the seeding from source.
- **Why uncertain:** the code is order-dependent (Lua does not specify `pairs` order), but whether rewards are lost on the running server needs a test.
- **In-game test:** after a restart, as god, `/m Eradicator2`, then `/hit kill` it. Check for "The following items dropped by Eradicator are available in your reward chest" and a reward container. Repeat after 2-3 more restarts. A missing reward on any start confirms the finding.
- **Fix:** harmless either way. Build one order-independent callback, as the auditor suggests, or have the name parser keep the reward: `if mask.flags and mask.flags.rewardBoss then monster:setReward(true) end` inside its onSpawn.

---

## Refuted
None.

---

## Auditor's coverage (from findings.json)

**Fully checked**
- All 1657 monster files parsed by a scripted Lua-table parser (lualib.php, checks.php). Checks covered:
  - duplicate names, fields assigned twice, health/maxHealth, experience
  - corpse ids vs client appearances, outfit ids
  - raceId/bossRaceId duplicates, bosstiary completeness
  - loot by name and by id: existence, id-vs-comment mismatch, pickupable flag, chance range, min/max counts, maxCount > 100 stackables
  - summon names, attack/defense spell names and damage signs
  - elements/immunities contradictions, runHealth, callback order vs `register()`
- `monster.events` names vs every CreatureEvent in data/ and data-otservbr-global/ (case-sensitive), and the reverse.
- The reward chest system (reward_chest.lua, container.lua, monster.lua setReward, register_monster_type.lua onSpawn) and every reward boss with a custom onSpawn/onAppear.
- All Lua raids in scripts/raids (zones and spawns checked with mapaudit BOX/DUMP, names, duplicate Raid/Zone names, chances) and the Lua raid scheduler.
- All 62 legacy XML raids (monster names, singlespawn tiles, areaspawn boxes, reversed boxes) and the C++ scheduling formula (24 h simulation).
- raids_schedule.lua.
- otservbr-monster.xml monster names; clustering of the baseline spawn issues.
- Undefined uppercase constants and method names in monster files, monster spells, creaturescripts, raids and quest scripts (scripted).
- These scripts: the Feroxa chain, Eradicator, Ferumbras Ascension final stages, Sir Baeloc/Nictros and Lord Azaram, the Roshamuul kill counter, the Secret Library kill script.
- TibiaWiki hp/exp comparison of 55 hunting staples and ~40 bosses.

**Scanned by script only**
- 592 monster spell scripts (undefined constants and methods, unguarded chained calls).
- Boss fight scripts under scripts/quests/* (Soul War, Rotten Blood, Dream Courts, Secret Library, Grave Danger, Cults of Tibia) for undefined globals and event wiring. Only those named in the findings were read in full.
- Bosses without bosstiary data: TibiaWiki class checked for about 30.
- issues-spawn-monster.txt, clustered by script.
- Loot patterns "maxCount on non-stackable" and "same item listed twice" (judged harmless).

**Not covered by the auditor**
- Loot tables and chances vs TibiaWiki for most monsters.
- Spell damage values and areas (only sign errors were checked).
- Bestiary data, hazard and forge settings.
- Morshabaal (custom, tested per PATCHES.md).
- Runtime behaviour (nothing was run in game; the `pairs()` order for MON-003 was not observed).
- Player spells beyond the constants used by monsters.

## What this verifier checked
- **Re-read by hand:** every cited file and line, and the engine paths in `server/src`:
  - creature events: creatureevent.cpp/.hpp, monster.cpp
  - raids: raids.cpp, game_functions.cpp
  - monster spells and combat: monsters.cpp, combat.cpp, game.cpp
  - containers and Lua numbers: container.cpp, container_functions.cpp, lua_functions_loader.hpp
  - bosstiary and bestiary: io_bosstiary.cpp, `Game::addBestiaryList`
  - script loading order: scripts.cpp
- **Re-read in Lua:** reward_chest.lua, reward_boss.lua, monster.lua, container.lua, monstertype.lua, encounters.lua, raids.lua, register_monster_type.lua, revscriptsys.lua.
- **Independent scripts (this directory):**
  - `v_raidsim.php`: raid scheduler simulation.
  - `v_posdmg.php`: positive-damage scan over all monster attack blocks; found one extra case.
  - PowerShell scans: onAppear setReward blocks, undefined constants, reward bosses with `monster.name`, maxCount > 100 counts, boss spawn sources.
- **Reused data:** the auditor's `appearances.tsv`. I reviewed its generator (`appdump/main.go`, a plain protobuf field walker) and did not regenerate it.
- **TibiaWiki checked:** Ferumbras Mortal Shell, Ascending Ferumbras, Feroxa, Monk's/Druid's Apparition, Sphinx, Feral Sphinx, Manticore, Black Vixen (plus loot statistics), The Source of Corruption, Brain Head, The Sandking, Sir Nictros, Thawing Dragon Lord, Grand Mother Foulscale, Professor Maxxen.
- **Not verified:** runtime behaviour (no in-game tests, server untouched); the LuaJIT hash seeding for MON-003; the TibiaWiki loot of Dharalion, Sugar Daddy and The False God (those rest on internal evidence only).
