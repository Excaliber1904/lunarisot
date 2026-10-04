# Quest designs in deploy/quests/ - summary for the per-quest inventory

Source folder: `C:\Users\svega\TibiaOT\deploy\quests\` (six files, all read in full, 2026-10-04). Five are design docs
and the sixth (Peter) says the problem is already fixed. All were written on 2026-10-04 by the "overnight chat" while the owner slept.
The owner had delegated the decisions, so every choice is marked "decided for the owner (delegated 2026-10-04), to confirm".
Paths below are relative to `server\` (and its mirror `deploy\server-overrides\`) unless they start with `deploy/` or `tools/`.
Every design says: edit both copies, use LF line endings, add one `deploy/PATCHES.md` row and update `deploy/LAUNCH-PLAN.md`.

| File | Real quest | State of the doc | Build estimate |
|---|---|---|---|
| goblin-merchant.md | Goblin Merchant Quest (Rafzan, Venore swamp) | design only, not built | 5-6 h, one game chat |
| isle-of-destiny.md | Child of Destiny Quest (Isle of Destiny route) | design only (talk + quiz already built by chat 5) | 7-9 h, one game chat |
| norman-the-foreman.md | Venore Daily Tasks Quest (Norman the Foreman) | design only, not built | 4-5 h, one game chat |
| peter-yalahar-gate.md | Peter, a Yalahar gate guard (not a quest) | already fixed on 2026-10-01 (A3), nothing to build | 0 |
| ravenous-madness.md | Ravenous Madness Quest (Hector the Mentor, Thais Wolf Den) | design only, not built | 5-6 h, one game chat |
| the-curse-spreads.md | The Curse Spreads (Grimvale Quest mission 3) | design only, not built | 6-7 h, one game chat |

---

## 1. Goblin Merchant Quest (`goblin-merchant.md`, about 664 lines)

### Name and place
- Real name: **Goblin Merchant Quest** (TibiaWiki, patch 9.80). Its Quest Log name is "Goblin Merchant", and it is one of the quests that never show "completed".
- NPC **Rafzan** is a goblin trader on the upper floor east of Venore, in the swamp. Our spawn is 33052,32095,6 and TibiaWiki's is 33055,32094,6; both are inside his shop (x 33050-33057, y 32092-32100, z6). He is reached by an elevator plus winch (`scripts/actions/other/rafzane_elevator.lua`) and a ladder.
- **Six daily tasks:**
  - Advertisement
  - Perfume
  - Guards
  - Busy
  - Destroy
  - Kill
- Each task can be done again **20 h after it was paid**. All six together pay **5,200 exp and 1,100 gold**. **500 paid tasks** give the secret achievement **Task Manager** (id 325).
- Requirements: level 0 (35 recommended for the two cave tasks), free accounts allowed, a rope (TibiaWiki also lists a shovel) and mouldy cheese.
- Tracker: `deploy/LAUNCH-PLAN.md` row "N4 Missing NPCs = missing content". The quest was found by the Venore Daily Tasks design (norman-the-foreman.md, finding 2).

### What is broken or missing (evidence)
- `npc/rafzan.lua` uses Canary's own talk: 14 `keywordHandler:addKeyword` lines.
  - The keywords: name, goblin, human, profit, swamp, dwarf, help, thais, elves, job, venore, gold, ratmen, task.
  - He has no greeting or farewell of his own, and several lines are TibiaWiki's older single-message wording.
- **"task" leads nowhere.** It answers "Are you here to get a task or to report you finished task?" and nothing follows.
- Rafzan was **never in the N3 batch**: `deploy/n3/venore.json` has no Rafzan entry.
  - CipSoft topics he is missing: business, merchant, rich, troll, trade, get, report, greeting, farewell.
- His shop (N1, CipSoft prices) sells the five tools, but **none of them does anything**: no Lua file refers to item ids 17668-17681.
  - Prices: advertisement sign 17668 (75), guardcatcher 17669 (200), perfume gatherer 17670 (400), bottle with rat urine 17671 (150), trunkhammer 17676 (150).
- `data/items/items.xml`:
  - **17672-17675 share one entry**, so the three part-filled perfume gatherers all read "It is filled with smelly goo".
  - The **placed sign 17680 has no decay**.
  - The smashed trunk 17678 already decays back to junk trunk 17677 after 240 s.
- The achievement **Task Manager (id 325)** is registered in `data/scripts/lib/register_achievements.lua` (grade 1, 2 points, secret), but **nothing awards it**.
- `lib/core/storages.lua` line 1830 holds the empty placeholder `Storage.Quest.U9_80.GoblinMerchant = {}`. It sits in U9_80's reserved range 44001-44100.
- The monsters already exist:
  - `monster/humans/adventurer.lua`: 65 hp, 0 exp, race 922, non-hostile, runHealth 65.
  - `angry_adventurer.lua`: 65 hp, 50 exp, melee 0-25, no voices.
  - Marsh stalker (race 914), slug (race 731; corpse 12526 -> 12533 -> 12534 -> 12535) and rotworm (race 26).
- The map holds every quest object, none with an action or unique id (`logs/mapaudit-20260928-p2/map-ids.tsv`):

| Object | What our map has |
|---|---|
| Cracked stones 17679 | 33 on z7 (x 32911-33113, y 32017-32260); one, 32975,32220,7, is inside a protection zone. No 17680 anywhere |
| Slug cave | hole 17239 at 32967,32142,7; 30 slug spawns on z8-z10 |
| Black swamp gas 17681 | three: 33092,32061,7; 33067,32121,7; 33026,32183,7 |
| Rotworms | 82 spawns |
| Adventurers | 19 spawns on z7 |
| Corym cave entrance | stairs 11707 at 33071,32089,7; the cave spans z8-z11 |
| The pond | 60 water squares 622 at x 33138-33145, y 32090-32098, z10; jetty square 33137,32094,10 |
| Junk trunks 17677 | 50: one on z8, 11 on z10, 38 on z11 |
| Marsh stalkers | 48 spawns in the swamp box |

- Crystal Server's `data-global/npc/rafzan.lua` is the same Canary file, with no task code.

### What the design proposes
- **New library** `data-otservbr-global/lib/quests/goblin_merchant.lua`, global `GoblinMerchant`, loaded by a `dofile` in `lib/quests/quest.lua`.
  - Constants: `COOLDOWN = 72000`, `FART_CHANCE = 26`, `GUARD_CHANCE = 50`, `ANGRY_LIFETIME = 10 min`, plus item ids, the pond box, the task table and all lines.
  - Functions: `canTake`, `accept`, `pay`, `refresh`, `onSign`, `onCatcher`, `onGatherer`, `onUrine`, `onHammer`, `onKill`, `questLog`.
- **Scripts** in `scripts/quests/goblin_merchant/`:
  - `goblin_merchant_items.lua` holds five Actions:
    - 17668 (signs)
    - 17669 with `allowFarUse`
    - 17670/17672/17673/17674 (gatherer)
    - 17671 with `allowFarUse`
    - 17676 (trunkhammer)
  - `goblin_merchant_kills.lua` holds `CreatureEvent("GoblinMerchantMarshStalkerDeath")` and a startup GlobalEvent that registers it on the marsh stalker type.
  - Kill credit uses `MoonHunts.creditedPlayers`. Summons and Soul Pit creatures never count.
- **How the tools work:**
  - Sign: used on a cracked stone 17679, it turns the stone into 17680, which reverts after 240 s.
  - Gatherer, filled in order:
    1. dead slug 12533 (12526 gives our "not ready" line)
    2. gas 17681
    3. a living rotworm (26 % chance per try)
    4. mouldy cheese 3120 (one is used up)
  - The gatherer works with or without the task.
  - Guardcatcher: used on an "Adventurer". Half the time the adventurer vanishes; otherwise an Angry Adventurer is created and removed after 10 min.
  - Bottle: used from a distance on pond water.
  - Trunkhammer: turns a junk trunk 17677 into 17678 (smashed trunk) and vanishes on the third use.
- **Storages 44031-44049** (`Storage.Quest.U9_80.GoblinMerchant`). States: -1 never, 1 running, 2 done (report), 3 paid.

| Key | Number |
|---|---|
| Questline | 44031 |
| Advertising / AdvertisingSigns / AdvertisingDone | 44032 / 44033 / 44034 |
| Perfume / PerfumeDone | 44035 / 44037 |
| Guards / GuardsHit / GuardsDone | 44038 / 44039 / 44040 |
| Busy / BusyDone | 44041 / 44043 |
| Destroy / DestroyTrunks / DestroyDone | 44044 / 44045 / 44046 |
| Kill / KillCount / KillDone | 44047 / 44048 / 44049 |
| Unused | 44036, 44042; 44050 left free |

- **Quest Log**: new `lib/core/quests/catalog/057_goblin_merchant.lua` (plus a line in `init.lua`), quest "Goblin Merchant", mission ids 57001-57006.
  - Missions: "Goblin Advertisement", "Rattraction", "Guardian Angel - Kind Of", "To Piss Off Some Rats", "Business Opportunities", "Hungry Birds".
  - The texts are ours, and the quest never completes.
- **Rafzan's file:**
  - Delete Canary's 14 keyword lines.
  - Add his CipSoft talk as an N3 entry in `deploy/n3/venore.json` (copied from `Rafzan.txt`), then run `tools/npc-audit/n3-apply.php`.
  - Set `MESSAGE_SENDTRADE` by hand.
  - Put the quest `CALLBACK_MESSAGE_DEFAULT` (topics 1-6) after `-- N3 END`.
- **items.xml**: split 17672-17675 into four entries with TibiaWiki's look texts, and give 17680 `duration` 240 and `decayTo` 17679.
- **Rewards** (`addExperience(exp, true)`, so not multiplied by the stage; plus `addMoney`):

| Task | Exp / gold |
|---|---|
| Advertisement | 600 / 100 |
| Perfume | 1,000 / 200 |
| Guards | 600 / 100 |
| Busy | 1,200 / 300 |
| Destroy | 1,200 / 300 |
| Kill | 600 / 100 |

  - Every payment also calls `addAchievementProgress("Task Manager", 500)`.
  - No leech, no Hall of Fame mark.
- **Unchanged:** the map, spawns, monster files, the shop and the elevator. No new item, NPC or monster.

### Open questions, decisions and risks
- **23 delegated decisions, D-GM1 to D-GM23**, all to confirm:
  - D-GM1: the 20 h repeat counts from payment; nothing happens at the 06:00 server save.
  - D-GM2: real Tibia rewards, experience fixed (not times the stage).
  - D-GM3: Task Manager after 500 tasks.
  - D-GM4: marsh stalkers count anywhere.
  - D-GM5: guardcatcher hits 50 %, works from a distance, angry adventurers removed after 10 min.
  - D-GM6: 26 % chance of a rotworm fart.
  - D-GM7: the gatherer works without the task.
  - D-GM8: slime only from corpse 12533.
  - D-GM9: one cheese is used up.
  - D-GM10: a placed sign lasts 240 s.
  - D-GM11: a tool comes with every accept; lost tools are bought, never given free.
  - D-GM12: any pond water square works.
  - D-GM13: any junk trunk works; no message.
  - D-GM14: our lines.
  - D-GM15: CipSoft text wins over TibiaWiki's.
  - D-GM16: N3 replaces Canary's lines.
  - D-GM17: storages 44031-44049.
  - D-GM18: Quest Log texts.
  - D-GM19: a taken task never expires.
  - D-GM20: gatherer look texts.
  - D-GM21: "yes" with no open offer gets no answer.
  - D-GM22: Rafzan's house upgrades are not built.
  - D-GM23: the task keywords.
- **Lines we wrote** (to confirm):
  - Rafzan's "no", "not finished" and "resting" lines.
  - The gatherer's "not ready" line and the fourth perfume message.
  - The Quest Log texts.
  - The effects: arrow, water splash, hit.
- **Findings 5-8:**
  - 5: a loose bottle with rat urine 17671 lies at 33055,32348,10 (Gardens of Night). If it can be picked up, it is a free tool after each server start.
  - 6: TibiaWiki lists a shovel, but the slug hole is already open.
  - 7: Rafzan's spawn is 3 squares from TibiaWiki's.
  - 8: leech as a possible reward is not built.
- **Not verified:**
  - Real lines for no / not finished / come back later.
  - The guardcatcher's hit chance, how long a sign stays, CipSoft's Quest Log texts.
  - Walking paths to the trunks and the pond, the elevator, and whether the loose bottle can be picked up.
  - TibiaWiki BR (blocked).
- **Risk:** the build overlaps the Venore Daily Tasks build. Both change `storages.lua` (same U9_80 block), `quest.lua`, `catalog/init.lua`, `deploy/n3/venore.json` and `deploy/tests/n3_venore.lua`, so they must be built one after the other, never in two chats at once.
- **Risk:** no N3 keyword may also be a quest word, because keywords answer before the callback.

### Status
- Design only, not built. It is for one game chat (about 5-6 h).
- Datapack only: no map edit and no engine change.
- A PATCHES.md row is drafted. Build plan steps 1-13 are in the doc.

### Test plan
- New `deploy/tests/gm_lib.lua`:
  - `KEYS` 44031-44049, reset, snapshot/restore (items, money, exp, bestiary 61305000+914/+26, skills, proficiency kv, Task Manager kv and achievement).
  - `forgetTracker`, `setTimes`, and `restoreMap` (turns 17680 back to 17679 and 17678 back to 17677).
- Tests:
  - `gm1_rafzan`: talk, offers, no/yes, the tool given, states, report rewards, resting, "yes" with no offer.
  - `gm2_tools`: signs on real stones (33055,32091,7 / 33026,32091,7 / 33032,32083,7); trunkhammer on 33075,32074,8, 33018,32095,11, 33020,32076,11; bottle on 33141,32094,10 and on water outside the pond.
  - `gm3_perfume`: every gatherer step, wrong order, with and without the task.
  - `gm4_guards`: forced hit and miss, the angry adventurer and its lifetime.
  - `gm5_kills`: kills at 32312,32122,7, summons, the cap at 5, the spawned stalkers carrying the death event.
  - `gm6_daily`: the 20 h boundary, Task Manager from 498 to 500, Quest Log texts.
- Afterwards: clean startup, `tools/storage-check.php` with 0 missing, `n3_venore`, `n1_shops_live` (Rafzan), a full `tools/mapaudit` run, `up1_item_ranges`.

### Other quests and system issues mentioned
- The Venore Daily Tasks design shares files with this one (see above).
- `HallOfFame.quests` is an explicit list and is left untouched.
- The Moon Hunts kill rule is reused.
- Crystal Server has no code for this quest either.

---

## 2. Child of Destiny / Isle of Destiny route (`isle-of-destiny.md`, about 487 lines)

### Name and place
- Real name: **Child of Destiny Quest** (TibiaWiki; Quest Log "Child of Destiny", which never completes in real Tibia). The place is **Isle of Destiny** (TibiaWiki page "Island of Destiny"); the festival is the "Festival of Initiates" (9.80).
- **The route in 15.11:**
  1. The Oracle in the Rookgaard academy (32104,32190,6) sends level 8-9 players to the Isle temple 32091,32027,7 (town 4).
  2. The Festival of Initiates: Neill, Tylius, Shanoya and Salbra tents; the Destiny Seer; Willow.
  3. One of four vocation masters: Estrella, Yandur, Hykrion or Narai.
  4. The vocation's cellar with equipment chests, plus the Weaponmaster for knights.
  5. Captain Kurt sails the player to a chosen city.
- Tracker rows "N2 follow-ups" item (1) and "N4 Missing NPCs" ("the Isle of Destiny route"); decision D37.
- Already built in chat 5 (N3 batch 14): the talk and the masters' quiz (`deploy/n3/isle_of_destiny.json`, `lib/others/isle_of_destiny.lua`, `deploy/tests/n3_isle_of_destiny.lua`).

### What is broken or missing (evidence)
- **The Oracle** (`npc/the_oracle.lua`) is upstream Canary's old pre-8.2 version.
  - It picks Carlin, Thais or Venore **plus a vocation, Monk included**, at the statue, then teleports the player to that city's temple.
  - Its level-10 line says "LEVEL 9 OR LOWER"; CipSoft's says "8 OR 9".
- **Salbra, Willow and The Destiny Seer are not spawned.** Their files are placeholders: `npc/salbra.lua`, `npc/willow.lua`, `npc/the_destiny_seer.lua`.
- `npc/weaponmaster.lua` is spawned at 32085,31977,8 but silent.
- Kurt, the Weaponmaster and the three placeholders use **look type 140** (the female Noblewoman); TibiaWiki's sprites differ.
- **The masters' last "yes" gets no answer**, so no vocation is ever granted.
- Neill, Tylius, Shanoya, Willem and Ula are spawned with their first talk only: no gifts, no stages.
- **The cellar doors are sealed for everyone.** They are quest doors with **aid 1001**, and `quest_door.lua` opens them only for storage 1001, which nobody has (checked in the DB). Players get "The door seems to be sealed against unwanted intruders."

| Door | Position (z8) | Item |
|---|---|---|
| Knight | 32085,31988 | 1644 |
| Paladin | 32112,31988 | 1644 |
| Sorcerer | 32085,32003 | 1676 |
| Druid | 32111,32003 | 6203 |

- **All 16 cellar chests are empty** (read from the OTBM with container contents), and no script handles their uids.

| Vocation | Unique ids | Note |
|---|---|---|
| Knight | 61900-61903 | also carry aid 2000; `quest_system1.lua` would hand out the empty chest itself (120 oz) |
| Paladin | 61907-61910 | |
| Sorcerer | 61911-61914 | |
| Druid | 61915-61918 | |

- **The sorcerer dungeon cannot be entered.** Its up-stairs exist at 32084,32017,9, but the cellar above has no way down.
- **No chest near Kurt.** The real one gives the Adventurer's Stone and the "New Hero" book; a free deck square for it is 32102,31963,6.
- Kurt only has city talk (N3) and **offers no passage**.
- **Party Skeletons:** the monster exists (`monster/event_creatures/party_skeleton.lua`) but **none is spawned**. Ours drains 7-13 life and hits 0-20; TibiaWiki says melee 0-3 only.
- Yandur's healing rune (item 8091 at 32110,31999,7) has no script.
- Nothing happens at level 10 on the Isle. The real game shows three messages over 10 minutes, then moves the player out.
- There is no Quest Log entry. `storages.lua` line 1829 holds the empty `ChildOfDestiny` table.
- The mean knight sword 17109 has no `weaponType` in items.xml.
- The Isle's surface has no protection zone at all.
- Raffael's bank has no 1000-gold limit.
- What the map does have (checked): the tents, the Gate of Initiates (32107-32108,32012,7, the only passage north), the masters' stairs, the cellars, the dungeons (z9 and below), the ship on z6, and Captain Dreadnought's harbour squares as destinations.

### What the design proposes
- **Route hooks** in `lib/others/isle_of_destiny.lua`. A table `IsleOfDestiny.route[npc]` provides:
  - a greeting that can end the talk
  - states and entries
  - `after[<N3 state>]` hooks that run after an N3 answer
  - answer fields `action`, `need` and text functions
- **New library** `lib/quests/child_of_destiny.lua` (dofile in `quest.lua`).
  - Data: storages, positions, destinations, `DOOR[vocation]`, the chest table.
  - Functions: `becomeVocation` (`setVocation` plus `LevelStats.check`, sets the door key and Questline 3), `skipFestival`, `giveTraining` (cooldowns), `removeFestivalItems`, `sail`.
  - Route tables for Neill, Tylius, Shanoya, Salbra, the four masters, the Weaponmaster and Kurt.
- **The Oracle** is rewritten with CipSoft's 15.11 lines: a teleport to the Isle temple and town 4, with no town or vocation choice and no Monk.
- **NPCs:**
  - `deploy/n3/isle_of_destiny.json` gets new entries for Salbra, Willow, The Destiny Seer and the Weaponmaster, then `n3-apply.php` is run.
  - New spawns in `world/otservbr-npc.xml`: Salbra 32097,32011,7; The Destiny Seer 32115,32015,7; Willow 32079,32019,7.
  - The NPCs' looks are matched to TibiaWiki's sprites. Proposal for the Seer: `lookTypeEx` 19131.
- **World, all without editing the .otbm:**
  - `otservbr-monster.xml` gets Party Skeleton spawns in the four tents (2-3 each, 60 s).
  - `startup/tables/door_quest.lua` gets a `QuestDoorAction` entry per vocation storage, replacing aid 1001.
  - `startup/tables/create_item.lua` creates a large hole 8144 at 32084,32017,8 and chest 2472 at 32102,31963,6.
- **Scripts** in `scripts/quests/child_of_destiny/`:
  - Actions: the 16 cellar chests by uid; the boxes by position (Neill's shield box 32070,32024,7, the food chest 32079,32014,7, the spear box 32085,32009,7, the mana box 32097,32010,7); Kurt's chest; Yandur's rune 8091.
  - A movement script on the gate squares 32107/32108,32012,7.
  - A creaturescript with an advance event for level 10.
- **Quest Log** `055_child_of_destiny.lua`, missions 55001-55002 ("The Festival of Initiates", "Choose Your Vocation"). The texts are ours, and it completes at Kurt.
- **Storages 44001-44016** (`Storage.Quest.U9_80.ChildOfDestiny`):

| Key | Number |
|---|---|
| Questline | 44001 |
| Festival | 44002 |
| Gate | 44003 |
| SwordTime / StaffTime / RuneTime / SpearTime | 44004 / 44005 / 44006 / 44007 |
| Boxes (bits) | 44008 |
| Chests (bits, uid - 61900) | 44009 |
| KnightDoor / PaladinDoor / SorcererDoor / DruidDoor | 44010 / 44011 / 44012 / 44013 |
| Weapon | 44014 |
| StoneChest | 44015 |
| LevelTen | 44016 |

- **Rewards:**
  - Festival: mean knight sword 17109, studded shield 3426, sorcerer and druid staff 17111, 3 meat, 3 mean paladin spears 17110 (every 60 s), 10 lightest magic missile runes 17512, a mana potion 268. The sword, staff, spears and runes are removed at Kurt.
  - Cellars: the vocation's equipment; knights also get a weapon from the Weaponmaster (3327, 7773 or 7774).
  - Kurt: bag 2853 with the adventurer's stone 16277 and a parchment 2835, plus the passage. The passage sets `Storage.Dawnport.Mainland` = 1.
- **Optional:** TibiaWiki's weaker Party Skeleton attacks, and `weaponType="sword"` on 17109 if testing shows it does not hit.

### Open questions, decisions and risks
- **25 delegated decisions, D-IoD1 to D-IoD25**, to confirm. The most important:
  - **D-IoD2 Monk.** The Isle offers only the four classic masters, as in 15.11. Monk stays reachable through Dawnport (trial pedestal, then Ambassador Manop). The alternative is a fifth master with lines we write.
  - **D-IoD3:** skills are kept (`setVocation`), not converted (`Player.changeVocation` would raise a rook player's melee skills enormously).
  - **D-IoD4:** no 1000-gold limit and no "donate", because our bank is one global account.
  - **D-IoD10:** what each chest holds and how many (no source says).
  - **D-IoD12:** Kurt's details.
  - **D-IoD15:** the sorcerer hole. Fallback if the floor change misbehaves: an `onStepIn` teleport to 32084,32018,9.
  - **D-IoD17:** NPC looks.
  - **D-IoD18:** the Quest Log completes at Kurt, unlike real Tibia.
  - **D-IoD21:** Hykrion's and Narai's vocation speeches are ours.
- **Lines we wrote:** Hykrion's and Narai's vocation speeches (4 messages each), "The festival is over for you." at the gate, and the Quest Log texts.
- **Dependency, Finding 11:** Narai's right quiz answers are not written yet (`deploy/NARAI-CHAT-PROMPT.md`). After "arrows" her quiz never reaches the "turn" question, so a perfect score cannot end in the paladin vocation. The build should check whether the Narai chat ran first.
- **Test risk:** never fake the level while `becomeVocation` runs, or `LevelStats.check` rewrites the bot's base health, mana and capacity to level-8 values.
- **Shared file:** `otservbr-monster.xml` has no override copy yet, and Ravenous Madness also adds spawns to it.
- **Could not verify:**
  - Hykrion's and Narai's real speeches.
  - Kurt's refusal over 1000 gold.
  - The chest contents and amounts, and the Party Skeletons' count and places.
  - The exact Gate square, the real Quest Log texts, whether 15.11 had no Monk path for Rookgaard players, whether 17109 hits.
  - Whether the engine's floor change works for a hole created over the "eastalt" stairs.
  - TibiaWiki BR (blocked).

### Status
- Design only, for one later game chat (7-9 h). Build it **before** Venore Daily Tasks, because of the catalog numbering (055 before 056).
- Datapack only. Map items are created at startup through `create_item.lua`: no .otbm edit, no engine change.

### Test plan
- New `deploy/tests/iod_lib.lua`: `KEYS` 44001-44016, `ITEMS`, snapshot/restore, `reset`, `fakeLevel`, `forgetTracker`, `handlers`. The bot's vocation goes back to knight after every test, even on failure (pcall).
- Tests:
  - `iod1_oracle`: the level 7/10 lines, the questions, the arrival square, town 4, Questline 1.
  - `iod2_neill_tylius`: greetings, sword and staff with their cooldowns, skip, shield box, food chest.
  - `iod3_shanoya_salbra`: spear box, Salbra's three chapters, the 85 damage (never lethal), mana box, Questline 2.
  - `iod4_gate_seer`: the gate both ways, the Seer, Willow.
  - `iod5_masters`: the "did not learn" greeting and each master's path to the vocation.
  - `iod6_cellars`: doors, the 16 chests, the Weaponmaster, the sorcerer hole, Yandur's rune.
  - `iod7_kurt`: chest gate, chest contents, passage, the ten destinations, festival items removed, Mainland.
  - `iod8_level_ten`: the three messages and the move out.
  - `iod9_full`: the whole route in one run.
- `n3_isle_of_destiny` is regenerated with JSON test fixes; then `deploy/tests/npc-regression.ps1 -Only n3`.
- Checks: `storage-check.php` with 0 missing, `tools/npc-audit/npc-presence.php` shows the three NPCs, optional `mapaudit`, Bot Tester 1 unchanged (`SELECT` on players id 14).

### Other quests and system issues mentioned
- **Finding 1, HIGH: Inigo in Dawnport sends players to Rookgaard by accident.** `npc/inigo.lua:573` reads `elseif npcHandler:getTopic(playerId) == 2 and MsgContains(message, "yes") or MsgContains(message, "sure") or MsgContains(message, "leave") then`.
  - Without brackets it binds as (topic 2 and yes) or "sure" or "leave".
  - So any sentence with "sure" or "leave" teleports the player to Rookgaard, resets the vocation and deletes equipment and backpack contents (lines 581-629).
  - There is no level, account or confirmation check.
- **Finding 3:** Seymour shows a placeholder to one player in four: `npc/seymour.lua:203` returns "<missing message, destiny for paladin>".
- The Rookie Guard's last Quest Log text (catalog 042, state 15) already sends players to the Isle.
- **System issues:**
  - `quest_door.lua` treats a door's aid as the storage key, so aid 1001 seals the doors for everyone.
  - `quest_system1.lua` with aid 2000 on an empty chest gives away the chest itself.
  - Placeholder NPCs default to look 140.
  - Dawnport and Inigo control who reaches Rookgaard.

---

## 3. Venore Daily Tasks (`norman-the-foreman.md`, about 512 lines)

### Name and place
- Real name: **Venore Daily Tasks Quest** (TibiaWiki; Quest Log "Venore Daily Tasks").
- NPCs, in the swamp east of Venore:
  - **Norman the Foreman** at the central production site, upper floor (33016,32100,6).
  - **Scott the Scout** on the northern shore (33039,32001,7).
  - **Frank the Plank** east of the southern site (33046,32137,7).
- Three jobs (Sabotage, Maintenance, Pathfinder). Each can be done again **20 h after its payment**, and there is a bonus when all three are paid within 20 h.
- Requirements: level 0 (15 recommended), free accounts allowed, a rope.
- Tracker row "N4 Missing NPCs" ("Norman the Foreman's daily jobs..."). The N3 note "Left for N4" is in `deploy/n3/venore.json`.

### What is broken or missing (evidence)
- Norman, Scott and Frank stand in place with their CipSoft talk (N3 Venore batch), but there is no job.
  - **Norman has no "job" answer.**
  - Scott's and Frank's greetings were cut to "Hello, |PLAYERNAME|." and "Hello, friend!".
- The items exist but **no Lua file refers to them**:
  - can of oil 17513 ("Makes your tools go swimmingly", usable + multiuse)
  - pathfinder kit 17514
  - grind stone 17617
- The **nine machines** stand on the map, all on z6:

| Site | Saw | Wooden treadmill | Crane |
|---|---|---|---|
| North | 17405 at 33015,32022 | 16572 at 33016,32026 | 17407 at 33017,32041 |
| Centre | 17406 at 33030,32099 | 16572 at 33016,32098 | 17408 at 33013,32095 |
| South | 17406 at 33016,32142 | 16572 at 33015,32139 | 17407 at 33022,32147 |

  - Each treadmill also has arms 17228/17515 on the four squares around it.
  - The ground-floor treadmills at the northern site are not quest machines.
- **The corym cave cannot be entered.**
  - The way in: hole 17239 at 33029,32140,6 leads down to the rope spot (muddy floor 17238) at 33029,32140,7.
  - The **"hidden mud hole" (rock soil 17667) at 33029,32141,7 has no action id and no script.**
  - The cave (z8, x 33016-33038, y 32140-32155) has no other way in.
  - Its five little corym charlatan spawns are at 33016,32148,8; 33020,32146,8; 33029,32150,8; 33035,32149,8; 33035,32151,8.
  - So their **bestiary entry (race 920) cannot be completed** today.
- `storages.lua` holds the empty placeholder `Storage.Quest.U9_80.VenoreDailyTasks = {}`.
- No action or unique id in the area (`map-ids.tsv`: nothing in x 32990-33060, y 31990-32170).
- The warning sign 2012 at 33028,32139,7: its text was not checked.
- Little corym charlatan: its corpse 17449 is the big corym charlatan's, while items.xml has "dead little corym charlatan" 17690-17693. Its melee is 0-10 against TibiaWiki's 0-14 (creature stats kept for now under D30).
- Crystal Server's Norman file has no dialogue.

### What the design proposes
- **New library** `lib/quests/venore_daily_tasks.lua`, global `VenoreDailyTasks`.
  - Data: `COOLDOWN = 72000`, `KILLS_NEEDED = 5`, `CORYM = "little corym charlatan"`, `MACHINES` (one bit per machine, 1 to 256 = 511, each matched by square "x,y,z" and machine kind), `POS`, `JOBS`, `MSG`, `LINES`.
  - Functions: `canTake`, `take`, `pay`, `refresh`, `bonusReady`, `claimBonus`, `onOil`, `onMudHole`, `onKill`, `firstOpenSite`, `giveMissing`, `questLog`, `bonusLog`, `timeLeftText`.
- **Scripts** in `scripts/quests/venore_daily_tasks/`:
  - An oil Action on 17513.
  - A step-in MoveEvent at 33029,32141,7 that teleports to 33029,32141,8 only while Sabotage == 1 and kills < 5.
  - `CreatureEvent("VenoreDailyTasksCorymDeath")` plus a startup GlobalEvent that registers it on the little corym charlatan type.
  - Kill credit uses `MoonHunts.creditedPlayers`; summons and Soul Pit creatures are excluded.
- **Storages 44051-44061** (`Storage.Quest.U9_80.VenoreDailyTasks`). States: -1 / 1 / 2 / 3, as Goblin Merchant.

| Key | Number |
|---|---|
| Questline | 44051 |
| Sabotage / SabotageKills / SabotageDone | 44052 / 44053 / 44054 |
| Maintenance / MaintenanceMachines (bits) / MaintenanceDone | 44055 / 44056 / 44057 |
| Pathfinder / PathfinderDelivered (bit 1 Scott, bit 2 Frank) / PathfinderDone | 44058 / 44059 / 44060 |
| BonusClaimed | 44061 |

- **Quest Log** `056_venore_daily_tasks.lua`, missions 56001-56004 (Sabotage, Maintenance, Pathfinder, Bonus). The texts are ours.
- **NPCs:** callbacks added after `-- N3 END` in `npc/norman_the_foreman.lua`, `scott_the_scout.lua` and `frank_the_plank.lua`.
  - Norman: topics 1-5 for job, sabotage, maintenance, pathfinder, bonus, yes, no.
  - Scott and Frank: a CALLBACK_GREET that sets `MESSAGE_GREET` per player, plus their own "asked" table, because a topic set in the greet callback is reset by `setInteraction`.
  - Lines with the player's name use `npcHandler:parseMessage`.
- **Rewards:** 250 exp + 250 gold per job (`addExperience(250, true)`; `addMoney(250)` = 2 platinum + 50 gold), and a 250 / 250 bonus. At most 1,000 / 1,000 a day.
- **Unchanged:** items.xml, the map, spawns, monster files. `deploy/n3/venore.json` only gets a note change; re-run n3-apply.

### Open questions, decisions and risks
- **16 delegated decisions, D-VD1 to D-VD16**, to confirm:
  - **D-VD1:** the jobs repeat 20 h after payment, not at the server save as the brief assumed. A server-day key would contradict Norman's "in less than twenty hours" and allow a job at 05:50 and again at 06:10.
  - D-VD2: rewards fixed.
  - D-VD3: the Moon Hunts kill rule.
  - D-VD4: the mud hole works only during the job.
  - D-VD5: the long greetings only while a delivery is open.
  - D-VD6: the can is given only if the player carries none and is never taken back; lost items come back by asking Norman.
  - D-VD7: Norman names the first unfinished site ("northern"/"southern" swapped into CipSoft's line).
  - D-VD8: "successfully" spelled correctly.
  - D-VD9: two reused CipSoft lines.
  - D-VD10: only the nine upper-floor machines count.
  - D-VD11: Quest Log texts.
  - D-VD12: a plain "yes" is the bonus check.
  - D-VD13: storages.
  - D-VD14: the "already maintained" line.
  - D-VD15: a taken job never expires.
  - D-VD16: CipSoft text over TibiaWiki's.
- **Lines we wrote:** "You already maintained this machine.", the northern/southern variants and the Quest Log texts.
- **Not verified:**
  - TibiaWiki BR; CipSoft's Quest Log texts; the message type of the machine messages.
  - The warning sign's text; real lines for oil used twice or without the job.
  - Whether Scott and Frank always ask in their greeting, whether Norman takes the can back, his line for a lost item.
  - Whether every machine is reachable on foot.
- **Risk:** shared files with Goblin Merchant; build sequentially.

### Status
- Design only, for one game chat (4-5 h).
- Datapack only: no map, item or engine change.
- Its storages were renumbered by the overnight chat from 44001-44011 so they cannot collide with Child of Destiny.

### Test plan
- New `deploy/tests/vdt_lib.lua`: `KEYS` 44051-44061, reset, snapshot/restore (items, money, exp, bestiary 61305000+920, shielding, proficiency kv), `forgetTracker`, `setTimes`.
- Tests:
  - `vdt1_norman`: job, offers, no/yes, items, still busy (by site), lost items given again, paid, resting, bonus.
  - `vdt2_maintenance`: the oil Action on all nine real machines and a treadmill arm; twice gives the "already" line; the ground-floor treadmill and other items are refused.
  - `vdt3_pathfinder`: Scott's and Frank's greetings and yes/no paths, and Frank's "job".
  - `vdt4_sabotage`: the mud hole (one-tick visits with `bot:move`), the rope out, kills, summons, the cap at 5, the cave coryms carrying the death event.
  - `vdt5_daily`: the 20 h boundaries and the bonus timing cases.
- Afterwards: clean startup, `storage-check.php` with 0 missing, `n3_venore`, a full `mapaudit` run.

### Other quests and system issues mentioned
- **Finding 2:** the Goblin Merchant Quest is missing (this finding led to goblin-merchant.md).
- **Finding 3:** the little corym charlatan's corpse id and melee damage.
- **Finding 5:** leech as a possible reward (unconfirmed).
- The Moon Hunts daily-rest pattern is reused (`restSeconds = 20 * 60 * 60`, `data/libs/systems/moon_hunts.lua`).
- NPC engine notes:
  - Keywords answer before CALLBACK_MESSAGE_DEFAULT.
  - `MsgContains` matches whole words.
  - A topic set in the greet callback is reset by `setInteraction`.
  - Always set `MESSAGE_GREET` in the greet callback, or one player's greeting leaks to the next.

---

## 4. Peter, the Yalahar gate guard (`peter-yalahar-gate.md`, 59 lines)

### Name and place
- **Peter** is an NPC, not a quest. He stands between Yalahar's Factory Quarter and the Trade Quarter (32857,31302,7) and is one of the seven "Yalahar Guard NPCs" (Barry, Bruce, Hal, Oliver, Peter, Reed, Tony).
- He also takes the In Service of Yalahar "report" (mission 2, Watching the Watchmen).
- Origin: the tracker's "Findings to address later (Phase 3 chat 1)" item (3) and the #4 row's note "Peter (Yalahar gate) teleports on 'factory'/'trade' without 'pass'".

### What was broken (before 2026-10-01)
- OTServBR's Peter had travel-style shortcuts: "factory" or "trade" alone teleported the player through the gate, with a ship's "Set the sails!".
- "trade quarter" after "pass" got the quarter's small talk instead of the gate.

### What was done
- **Already fixed by chat 5 on 2026-10-01**: A3, commit eb5e7c33, file `data-otservbr-global/npc/peter.lua` (both copies), PATCHES.md row A3, test `deploy/tests/a3_npc_fixes.lua` (25/25).
- **Behaviour now:**
  - "pass" or "gate" asks "...{factory} or the former {trade quarter}?".
  - "factory" (after pass) goes through to 32859,31302,7.
  - "trade" or "trade quarter" (after pass) goes through to 32854,31302,7.
  - The destinations are child keywords of pass/gate, so they win over the small-talk keywords.
  - "report" (the mission step) is unchanged.
- **The other six guards** were checked read-only on 2026-10-04. They already need "pass" first, and none has a "... quarter" keyword that could swallow a destination. Nothing to change.

| Guard | Gate words (after pass) |
|---|---|
| Barry | magician, sunken |
| Bruce | alchemist, cemetery |
| Hal | arena, alchemist |
| Oliver | factory, sunken |
| Reed | cemetery, magician |
| Tony | arena, foreigner |

### Status and open items
- Nothing to build. The tracker's two stale notes are marked done (overnight chat, 2026-10-04).
- Not verified: there is no CipSoft transcript for Peter (the s2ward raw file returns 404 on both branches, and TibiaWiki has no Peter/Transcripts page). The lines used are TibiaWiki's and OTServBR's.
- Optional follow-up: verify the six other guards word for word against CipSoft transcripts, which may exist in s2ward's `Yalahar` folder (use a blobless clone, not the GitHub API).

### Test plan
- Existing `deploy/tests/a3_npc_fixes.lua` (25/25). No new tests.

---

## 5. Ravenous Madness (`ravenous-madness.md`, about 645 lines)

### Name and place
- Real name: **Ravenous Madness Quest** (TibiaWiki page "Ravenous Madness Quest").
  - Its infobox misspells it "Ravnous Madness Quest" and gives the aliases "Rabid Wolf Quest" and "Trollwut Quest".
  - Patch **13.32.14520** (16 Jan 2024).
- NPC **Hector the Mentor** has a camp south-east of Thais (32476,32286,7). The **Thais Wolf Den** lies to the east.
- Requirements: level 8 (10 recommended), free accounts, about 30 min.
- The Quest Log lists it as a **Tibia Tales** mission. The client's Cyclopedia list has no "Ravenous Madness".
- **The quest in short:**
  1. Kill 20 rabid wolves and report to Hector.
  2. Go back down and kill the mini boss **Trollwut** behind a quest door.
  3. Take a **maddening mushroom** (item 44180) from a dead scholar's remains.
  4. Take your vocation's reward behind a barred gate.
  5. Report to Hector, then bring the mushroom to **Benjamin** (Thais post office), who sends it to the Edron academy.
- Tracker rows "Owner playtest: Hector the Mentor missing" and "N4 Missing NPCs".

### What is broken or missing (evidence)
- **The three creatures do not exist**: no monster files and no spawns. Only their soul cores (49040, 49041) are in items.xml.

| Creature | Race id | Look type |
|---|---|---|
| Rabid Wolf | 2417 | 27 |
| Ragged Rabid Wolf | 2418 | 1684 |
| Trollwut (in the client's boss list) | 2419 | 15 |

  - Race ids and look types come from CipSoft's static data in the 15.11 client.
  - As a result the two Bestiary entries and the Bosstiary entry cannot be completed.
- **Nothing spawns in the den.**
- **The doors and gates do not work:**
  - The **quest door 6260 at 32531,32176,9** and the **den gate 36547 at 32529,32161,9** are in `QuestDoorTable` with **no action id**, so they are sealed for everyone.
  - The **vertical bar gates 42313** (knight 32523,32156,9; druid 32534,32157,9) are in **no door table** and do nothing.
  - The horizontal gates 36547 (paladin 32527,32154,9; sorcerer 32533,32154,9) are quest doors with no aid.
  - The **lair doors 5732** at 32559,32195,9 and 32536,32214,9 are in `KeyDoorTable` {5732, 5733, 5734}: "It is locked.", and no key exists.
- **The containers are empty:**
  - The remains of Scholar Thimos (44350 at 32529,32158,9) and the four piles of bones (4285) open as empty containers.
  - The brass-shod chests (28828 at 32542,32236,8 and 28827 at 32567,32157,9) are empty and have no name.
- **The maddening mushroom 44180 is missing from items.xml**: the engine takes its name from appearances.dat, and its weight is 0.
- **`npc/hector_the_mentor.lua`:**
  - His greeting and "started" were cut so they do not mention the mission, and there is no mission.
  - **His bank swallows answers.** His `CALLBACK_ON_SAY` passes every message to the bank while any topic is set (the bank uses topics 1-22 and 122-128), then returns false.
- **`npc/benjamin.lua`** has no mushroom line and no N3 block; its default callback only handles "measurements" (Postman Missions).
- **Storages:** Canary has no 13.32 block. `U13_20` reserves 47952-47970 (only 47952, Rotten Blood's door, is used); the next block is `U14_15` at 49101-49150.
- **Quest Log:** in `lib/core/quests/catalog/031_tibia_tales.lua`, missions are counted with `#quest.missions` (`data/libs/functions/quests.lua`), so the indexes must stay contiguous; a commented "Nomads Land" placeholder sits at [17].
- **What the map does have: the whole den**, with nothing carrying an action or unique id (only decoration with aid 100).
  - The way in and down: cave entrance 7181 at 32505,32281,7; trapdoor 411 at 32522,32281,8; ladder at 32540,32272,9; ramp 6128 at 32561,32207,8; rope spot at 32561,32246,9.
  - Our flood fill reaches 1,802 squares on floors -1 and -2.
  - CipSoft's notes are on the map: the entrance note at 32506,32282,7 and Scholar Thimos' last wish at 32530,32156,9.
- **Sources:** no Hector transcript exists on s2ward. TibiaWiki's transcript stops at the greeting. Crystal Server's Hector says "Pending to add quest here".

### What the design proposes
- **Three new monster files** (TibiaWiki stats, loot chances from TibiaWiki's 14.00 loot statistics):

| File | HP / exp | Notes |
|---|---|---|
| `monster/mammals/rabid_wolf.lua` | 75 / 90 | corpse 5968 |
| `monster/mammals/ragged_rabid_wolf.lua` | 120 / 126 | corpse 44187 |
| `monster/quests/ravenous_madness/trollwut.lua` | 280 / 250 | Bosstiary Bane (bossRaceId 2419), corpse 5960 |

  - The rabid wolf and Trollwut carry the death event `RavenousMadnessDeath` in `monster.events`.
- **items.xml:** add 44180 "maddening mushroom" (weight 10) and a corpse chain 44184-44187 "dead ragged rabid wolf" (chosen by look; fallback corpse 5968).
- **Spawns** in `world/otservbr-monster.xml` (new override copy), 90 s each:
  - 11 rabid wolves
  - 6 cave rats
  - 2 ragged rabid wolves, one in each lair
  - Trollwut at 32525,32167,9, every 120 s
- **New library** `lib/quests/ravenous_madness.lua`, global `RavenousMadness`.
  - Data: `TOPIC_OFFER = 200`, `CHEST_REST = 24 h`, `GATES`, `BONES`, the boss area (x 32513-32536, y 32150-32175, z9).
  - Functions: `onDeath`, `onHector`, `onBenjamin`, `onRemains`, `onGate`, `onBones`, `onChest`, `questLog`, `startup`.
- **Scripts** in `scripts/quests/ravenous_madness/`:
  - `ravenous_madness_kills.lua`: the CreatureEvent.
  - `ravenous_madness_places.lua`: position Actions for the remains, the four gates, the four piles of bones and the two chests (a position action wins over `quest_door.lua`'s id action).
  - A startup GlobalEvent turns the two lair doors 5732 into 5733, so anyone can open them.
- **Doors**, in `startup/tables/door_quest.lua`: `TrollwutDoor` (47973) for 6260 at 32531,32176,9 and `DenGate` (47974) for 36547 at 32529,32161,9.
- **Storages** in a new block **U13_32** (47971-47990), using 47971-47977. The quest also sets the existing `Storage.Quest.U8_1.TibiaTales.DefaultStart` (41472) to 1.

| Key | Number |
|---|---|
| Questline (steps 1-7) | 47971 |
| WolfKills | 47972 |
| TrollwutDoor | 47973 |
| DenGate | 47974 |
| Reward | 47975 |
| ChestUpper | 47976 |
| ChestLower | 47977 |

- **NPCs:**
  - Hector gets TibiaWiki's full greeting and "started", the voice "Be careful out there!", and a bank guard: messages go to the bank only when the topic is 1-199 or contain "transfer".
  - His whole mission dialogue is ours.
  - Benjamin gets four mushroom lines of ours.
  - The Quest Log gets Tibia Tales mission **[17] "Ravenous Madness", id 58001**, with our texts.
  - `deploy/tests/p3_hector_flow.lua` lines 112 and 116 are updated for the new greeting and "started".
- **Rewards:**
  - Scholar Thimos' equipment, once per character, by vocation:
    - knight: protection amulet 3084
    - paladin: 25 poison arrows 3448 + 25 burst arrows 3449
    - sorcerer: 10 runes each of 3188, 3164, 3172
    - druid: 10 runes each of 3152, 3153, 3148
    - monk: power ring 3050, through the blue (knight's) gate
  - Each brass-shod chest gives 2 health potions 266 every 24 h per character.
  - Trollwut gives loot, a Bosstiary kill and a Hall of Fame entry.
  - No experience, gold or achievement from Hector or Benjamin.

### Open questions, decisions and risks
- **20 delegated decisions, D-RM1 to D-RM20**, to confirm. The most important:
  - **D-RM1:** all of Hector's mission lines and Benjamin's mushroom lines are ours (no source exists).
  - **D-RM2:** the 20 wolves are required, although TibiaWiki marks the step "optional".
  - **D-RM3:** a Tibia Tales mission instead of its own catalog 058.
  - **D-RM4:** the new U13_32 storage block.
  - **D-RM5:** Trollwut is credited only to players standing inside his room or den.
  - **D-RM6:** Trollwut's stats and 120 s respawn.
  - **D-RM7:** ragged rabid wolf gold up to 25.
  - **D-RM9:** the lair doors open at startup.
  - **D-RM10:** monks use the knight's gate.
  - **D-RM12:** 2 health potions, not 2 small ones.
  - **D-RM16:** corpse ids.
  - **D-RM18:** the door and gate stay open after the quest.
- **Not verified:**
  - The real dialogue and the real Quest Log texts.
  - What skipping the 20 wolves does.
  - Trollwut's respawn, speed, armor and elements.
  - The monk's gate, the ragged rabid wolf's corpse id, the 13.32 news article (403).
- **Findings 5-8:**
  - 5: the brass-shod chests 28827/28828 (37 on the map, also at Falcon Bastion) and the remains 44350 have no names.
  - 6: TibiaWiki contradicts itself (gold, potions, blank stats).
  - 7: the monk's gate is not on the map.
  - 8: the website needs pictures of the three new creatures (`tools/fetch-creature-images.php`).
- **Risk:** `otservbr-monster.xml` has no override copy (the full file is 9.6 MB), and Child of Destiny also adds spawns. The second chat to build adds its blocks to the file the first one wrote.

### Status
- Design only, for one game chat (5-6 h).
- Datapack only: monsters, items.xml, spawns, scripts, door table, NPC files. **No map edit**; the lair doors are transformed at startup.

### Test plan
- New `deploy/tests/rm_lib.lua`: `KEYS`, reset, snapshot/restore, `fakeVocation`, `fakeLevel`, `kill`. Restored afterwards: exp, storages 47971-47977 and 41472, Bestiary 61305000 + 2417/2418/56, Bosstiary + 2419, skills, proficiency, items, tracker.
- Tests:
  - `rm1_hector`: greeting, "started", level refusal, offer, every step's line; the bank still works and never swallows quest answers.
  - `rm2_kills`: wolf counting, ragged wolves never, summons, the cap at 20; Trollwut credited only in his area (outside, in the doorway, in the room).
  - `rm3_doors`: action ids after startup, the lair doors now 5733, the quest door behaviour, the vocation gates per vocation.
  - `rm4_rewards`: remains, piles of bones per vocation, the capacity refusal, the chests and their 24 h rest.
  - `rm5_benjamin`: the mushroom dialogue; his other topics unchanged.
  - `rm6_spawns`: the spawn counts, death events, race ids, corpses and items after a restart.
  - `rm7_full`: the whole quest in one run.
- Afterwards: `p3_hector_flow`, `npc-regression.ps1`, `p3_moon_hunts`, clean startup (no "Wrong item id" or duplicate names), `storage-check.php` with 0 missing, a full `mapaudit` run.

### Other quests and system issues mentioned
- **Tibia Tales missions must stay contiguous** (`#quest.missions`); a mission added as [18] after the commented [17] would never show.
- Benjamin's default callback serves the Postman Missions.
- The storage map: U13_20 is Rotten Blood (47952), and U14_15 follows.
- **System:**
  - Doors: `QuestDoorTable` doors without an action id are sealed for everyone; the 42313 gate is in no door table; `KeyDoorTable` doors exist without keys.
  - Position Actions are looked up before id Actions (`Actions::getAction`).
  - `ondroploot_soul_core.lua` finds soul cores by name.
  - The website's creature list needs new entries.

---

## 6. The Curse Spreads, Grimvale Quest (`the-curse-spreads.md`, about 421 lines)

### Name and place
- Real name: mission **"The Curse Spreads"** of the **Grimvale Quest** (TibiaWiki "Grimvale Quest" and "Grimvale Quest/Spoiler").
- **Places:**
  - Edron: Daniel Steelsoul in the castle (33192,31796,7); Milos in the academy's north-west tower (33259,31826,3); Sinclair's lab (z2).
  - Cormaya: Yoem in the village (33304,31965,7).
  - The Moonshadow Temple riddle in the Grimvale dungeon (z11); the Last Sanctum; ley-line totems at Krailos, Banuta and Vengoth; five alpha leaders.
- **Rewards:** the **Foxtail Amulet** (27565) and the achievement **Over the Moon** (id 437).
- Tracker: "Findings (Lion Sanctum chat)" item (1) and "N4 Missing NPCs".
- **Scope (D-CS1):** in CipSoft's transcript, Daniel asks for the five alpha leaders only after Cormaya is helped, so the whole mission is designed, not just the leaders.

### What is broken or missing (evidence)
- **NPCs:**
  - Daniel has no "curse", "moon", "were" or "potion" answer. The N3 header comment in `deploy/n3/ancient_feud.json` says "curse/moon/were stay N4".
  - Milos has only his N2 topics. His CipSoft topics dust/powder, gold/silver, brew, crimson, ley, enhanced/potion, yalahar, yalahari and zathroth are missing.
  - Yoem has only his shop. His CipSoft transcript (`Cormaya/Yoem.txt`) returns 404.
- **Notes:** the items exist (27370, 27371, 27372, 27443) and Black Bert sells them, but there is no script.
  - There is **no box near Puffels** (33267,31848,8); free square 33270,31849,8.
- **Grinding and brewing:**
  - **No wooden grinder** two floors below Milos (z5 room 33256-33262,31824-31827). Grinder 21573 exists only at 33689,32189,7 and 32012,32908,7.
  - The alchemy device (weird machine 8993 at 33268,31830,2) has no script.
- **Ingredients:**
  - Three shadow bite plants (27459) stand in the Edron lycanthrope cave: 33070,31924,9; 33069,31986,9; 33122,31955,9. TibiaWiki's fourth (Earth Elemental cave, 33156,31715,9) is missing. None has a script.
  - The gold nuggets 27488 (33051,32084-32085,12) and silver nuggets 27489 (33039-33040,32036,13) have no scripts.
- **The Moonshadow Temple riddle is complete on the map** but has no script: levers 9125 at 33446-33450,31573,11 and a grid of tiles 463/429.
- **Gates that are open for everyone today:**
  - The **Last Sanctum's mystic flame** 1959 at 33399,32025,9 is a map teleport to 33407,32020,9.
  - The **death portals** 25047 (33064,31977,9 -> 33429,32082,9) and 25048 (33429,32083,9 -> 33065,31977,9) are map teleports too.
- The basin (z10, 33340-33358 x 32068-32080) has no script.
- **All three ley-line totems (27323/27324) are missing:** Krailos 33680,31630,7 (the "Ley Line" page says 33674,31626); Banuta 32809,32583,7 (water square); Vengoth 32949,31489,6.
- **The five leaders and their slabs already work** (`scripts/quests/grimvale/actions_portal_minis_grimvale.lua`, 20 h cooldown, owner 2026-10-02), but kills give **no quest credit**. The leaders: Bloodback, Darkfang, Sharpclaw, Shadowpelt, Black Vixen.
- **The Foxtail Amulet has no source in the game, and Over the Moon is never given.**
- **Quest Log:** `catalog/054_grimvale_quest.lua` starts on An Ancient Feud's stage, so a player doing only The Curse Spreads would see nothing.
- **The Curse of the Full Moon is not tracked** (no storage; Maeryn's "nightshade" is talk only).
- Crystal Server has no Curse Spreads code (its Daniel, Milos and Yoem files were checked).

### What the design proposes
- **New library** `lib/quests/curse_spreads.lua`, global `CurseSpreads`.
  - Data: `STAGE` 1-12 (MILOS, NOTES, BREW, YOEM, SANCTUM, TAINTED, ASK_MILOS, TOTEMS, CLEANSED, REPORT, ALPHAS, DONE), `ITEM`, `POS`, `MSG`, `LINES`.
  - Functions: `onBookcase`, `onNoteBox`, `readNote`, `onMine`, `onGrind`, `onPluck`, `onAlchemy`, `onLever`, `onFlame`, `onPortal`, `onBasin`, `onTotem`, `onAlphaKill`, `questLog`. Bits are read with arithmetic, without a bit library.
  - It is loaded by a `dofile` in `quest.lua` after `ancient_feud.lua`.
- **Storages** (inside `GrimvaleQuest`); 45169-45179 stay free, 10 of them for Paradise Lost.

| Key | Number |
|---|---|
| Storage.Quest.U10_80.GrimvaleQuest.Started | 45163 |
| CurseSpreads.Questline | 45164 |
| CurseSpreads.Distillate | 45165 |
| CurseSpreads.Ritual | 45166 |
| CurseSpreads.Totems (bits 1 Krailos / 2 Banuta / 4 Vengoth) | 45167 |
| CurseSpreads.Alphas (bits 1/2/4/8/16 for the five leaders) | 45168 |

- **Quest Log:** in `054_grimvale_quest.lua` the start key becomes `Started`, and a new mission [3] "The Curse Spreads" (id 54003, endValue 12) is added. `AF.setStage` in `lib/quests/ancient_feud.lua` also sets `Started`.
- **NPCs:**
  - Daniel: new branches before "mission" (topic 40), with lines DQ / DY / DP / DA / DR / DT from CipSoft and TibiaWiki.
  - Milos: a CALLBACK_MESSAGE_DEFAULT (lines M1 / M2 / M3), plus his plain topics through a new `deploy/n3/curse_spreads.json` and n3-apply. "curse" and "notes" must not be N3 keywords.
  - Yoem: a callback (lines Y1 / Y2 / Y3).
- **Scripts:**
  - `scripts/quests/grimvale/curse_spreads_items.lua` (Actions): 53 bookcase positions (z3 gold, z4 silver then shadow bite), the box, reading note 27370, grinding 27444/27445 on 21573, the plant, the device with ingredients in strict order (27465, 27447, 27446, 27460) giving the distillate 27461, the symbol 27499 on the totems, the five levers.
  - `curse_spreads_places.lua`:
    - a basin Zone (`afterEnter`)
    - MoveEvents on the flame and both portals
    - a startup GlobalEvent that creates the grinder (33259,31826,5), the box (2469 at 33270,31849,8 with unique id 45170) and the three totems
    - it also sets the three teleports' destination to 0,0,0, so the MoveEvent decides (the engine runs a teleport before onStepIn)
- **Hooks:**
  - `scripts/lib/register_actions.lua`: `onUsePick` calls `CurseSpreads.onMine` first.
  - `data/scripts/systems/reward_chest.lua`: calls `pcall(CurseSpreads.onAlphaKill, monsterType, player)`.
  - Leaders are credited to the reward participants (the boss's target list), not by the Moon Hunts rule, because a party member waiting outside would share experience without fighting.
- **Rewards and access:**
  - Foxtail Amulet 27565 and Over the Moon.
  - The death portals work from stage 12.
  - The Last Sanctum is reachable only through the riddle, at any stage.
  - Milos' items are tools, not rewards. No experience.

### Open questions, decisions and risks
- **18 delegated decisions, D-CS1 to D-CS18**, to confirm. The most important:
  - **D-CS2:** a leader counts for every reward participant on stage 11.
  - **D-CS3:** Over the Moon is given without The Curse of the Full Moon, which is not tracked.
  - **D-CS4:** the new `Started` key.
  - **D-CS5, a behaviour change:** the Last Sanctum flame becomes closed to everyone who has not solved the riddle. Shadowpelt, Black Vixen and the basin are open to all today.
  - **D-CS6:** the death portals work only after the quest, refused with the datapack's Forgotten Knowledge line.
  - **D-CS7:** missing map objects are created at startup, with no .otbm edit.
  - **D-CS8 / D-CS9:** no farming of notes, nuggets or berries.
  - **D-CS10:** bought distillates are accepted.
  - **D-CS11:** the riddle mechanics.
  - **D-CS16:** Milos' topics added through N3.
  - **D-CS17:** Quest Log texts are ours.
  - **D-CS18:** requirements (Blood Brothers, Hidden Threats) are enforced by the map, not checked by script.
- **Lines we wrote:**
  - "You have found a hastily scribbled note."
  - The two mining lines and the two grinding lines.
  - "That is not the next ingredient."
  - "The flame does not let you pass."
  - The Quest Log texts for stages 1-12.
- **Unknown in every source:** what the stone tablet with ley lines does when used, and what the decoy nuggets in front of the Corym Ratter say.
- **Findings 5-6:**
  - 5: Daniel's TibiaWiki-only topics are not in N3 (optional follow-up).
  - 6: Milos lacks "research notes" (TibiaWiki; Shadows of Yalahar), unchecked.

### Status
- Design only, for one game chat (about 6-7 h).
- Datapack only. Map gaps are filled from Lua at startup (no .otbm edit).
- Engine facts the design relies on, with no engine change:
  - The engine runs the teleport before onStepIn (`tile.cpp`).
  - Canary refuses to move an item with a unique id (`game.cpp` line 2124).

### Test plan
- New `cs_lib.lua`: `KEYS` 45163-45168, `ITEMS`, reset/snapshot/restore, capture helpers. `AFT.KEYS` in `af_lib.lua` gets `Started`.
- Tests:
  - `cs1_start`: Daniel's start and synonyms, Milos and Yoem silent on stage 0, "lion" unchanged, plus `n3_curse_spreads`.
  - `cs2_notes`: Milos M1, the bookcase handlers, the box, the note text, M2 and the items.
  - `cs3_brew`: picking nuggets, grinding (academy grinder and 33689,32189,7), the plant, the device order, Daniel's "potion".
  - `cs4_cormaya`: Yoem, the riddle, the flame both ways, the basin, the totems.
  - `cs5_alphas`: Daniel's request, `onAlphaKill` (including an offline player), the amulet, the achievement, DT, the portals.
  - `cs6_alpha_kill`: one real Sharpclaw kill end to end through its slab (33128,31972).
  - `cs7_startup`: the created objects exist, the teleport destinations are 0,0,0, the leaders' MonsterTypes exist.
  - `cs8_full`: optional, the whole quest in one run.
- Also re-run: `af1_start`, `af7_end`, `af8_full`, `af11_boss_kill`, `gv1_minis_timer`, `n3_ancient_feud`, `npc-regression.ps1 -Only n3`. Then `tools/npc-shops.php` with 0 (Yoem's shop untouched) and mapaudit Lua refs.

### Other quests and system issues mentioned
- **An Ancient Feud** (already built): `AF.setStage` and its Quest Log start key change; the "lion" topic stays independent.
- **The Curse of the Full Moon is not tracked**: Maeryn's nightshade delivery, the 50 were-creature kills and Feroxa's lair access have no storage. A new N4 row is proposed.
- Blood Brothers (mission 3 gives Vengoth access) and Hidden Threats (Corym mines access) are prerequisites enforced by the map.
- The Forgotten Knowledge portal refusal line is reused.
- Storages 45169-45179 are kept free, 10 of them for Paradise Lost.
- Shadows of Yalahar: Milos' "research notes" topic, unchecked.
- **System:**
  - Map teleports cannot be gated by quest state unless the destination is zeroed.
  - The reward chest's participant list is used for boss credit.
  - The Quest Log start key problem: one key for two missions.

---

## Cross-cutting notes

### 1. Same pattern every time: content is on the map, the quest logic is not
- In all five quest designs, the Canary/OTServBR datapack already ships some of the NPCs, items and map objects, but **no quest logic at all**:
  - Rafzan: no task code.
  - Norman, Scott, Frank: no jobs.
  - Isle of Destiny: no vocation grant, no passage.
  - Hector: no mission, no creatures.
  - Daniel, Milos, Yoem: no mission.
- Typical gaps:
  - NPCs answer up to the hook word and then stop ("task", "job", the masters' last "yes").
  - Quest tools are sold or exist but have no Action.
  - Doors are sealed (aid 1001, quest doors without an aid, `KeyDoorTable` doors without keys).
  - Chests and containers are empty.
  - Storage placeholders are empty (`U9_80.GoblinMerchant`, `.VenoreDailyTasks`, `.ChildOfDestiny` = {}).
- Crystal Server was checked as a reference each time and has no code for any of these either.

### 2. Missing pieces by type

| Type | Quest | Missing |
|---|---|---|
| Monsters | Ravenous Madness | Rabid Wolf, Ragged Rabid Wolf, Trollwut (files and spawns) |
| Monster spawns | Child of Destiny | Party Skeletons (the monster exists, none spawned) |
| NPC spawns | Child of Destiny | Salbra, Willow, The Destiny Seer (placeholder files only) |
| Silent NPC | Child of Destiny | the Weaponmaster |
| Map objects | Child of Destiny | sorcerer dungeon hole, Kurt's chest |
| Map objects | The Curse Spreads | academy grinder, the box near Puffels, three ley-line totems |
| items.xml | Goblin Merchant | perfume gatherer range 17672-17675 shares one entry; 17680 does not decay |
| items.xml | Ravenous Madness | 44180 missing; ragged rabid wolf corpse 44184-44187 |
| items.xml | Child of Destiny | 17109 has no weaponType (to check) |
| items.xml | Venore Daily Tasks | little corym corpse id (finding only) |
| Achievements | Goblin Merchant | Task Manager (325) registered, never awarded |
| Achievements | The Curse Spreads | Over the Moon (437) never given |
| Reward item | The Curse Spreads | Foxtail Amulet has no source in the game |
| Unreachable Bestiary entries | Venore Daily Tasks | little corym charlatan (race 920) |
| Unreachable Bestiary entries | Ravenous Madness | 2417, 2418 and Bosstiary 2419 |

### 3. No map editing anywhere
No design edits the .otbm. Missing things are created or changed at startup instead:
- `startup/tables/create_item.lua` (Child of Destiny).
- Startup GlobalEvents that create items or transform them (Curse Spreads grinder, box and totems; Ravenous Madness lair doors 5732 -> 5733).
- `door_quest.lua` `QuestDoorAction` entries that give existing doors an action id at load (Child of Destiny four cellar doors; Ravenous Madness quest door and den gate).
- Zeroing map teleport destinations to 0,0,0 so a MoveEvent decides (Curse Spreads).

Map facts were checked with `tools/mapaudit` (FIND / DUMPBOX / BOX / NEAR, full run -> `logs/mapaudit-20260928-p2/map-ids.tsv`), scratch OTBM readers (container contents, item texts, teleports) and flood fills or BFS for reachability.

### 4. Storage allocation, coordinated across designs

| Range | Owner |
|---|---|
| U9_80 44001-44030 | Child of Destiny (uses 44001-44016) |
| U9_80 44031-44050 | Goblin Merchant (uses 44031-44049; 44036, 44042, 44050 unused) |
| U9_80 44051-44061 | Venore Daily Tasks (renumbered from 44001-44011) |
| U9_80 44062-44100 | free |
| GrimvaleQuest 45163-45168 | The Curse Spreads (45169-45179 free, 10 kept for Paradise Lost) |
| New block U13_32, 47971-47990 | Ravenous Madness (uses 47971-47977) |
| Existing 41472 | `TibiaTales.DefaultStart`, set by Ravenous Madness |

- How each range was proven free:
  - `tools/storage-check.php` with `DUMP_PATHS=1` (2,626 defined paths).
  - A **PowerShell `Select-String`** sweep, because Grep/ripgrep misses files under `server\`.
  - `map-ids.tsv` (no map action or unique id in the range).
  - A read-only `SELECT` on `player_storage` (0 rows; 27 characters in the DB).
- Number collisions found were only item ids:
  - corpses 44012-44026 and 44036-44039
  - spiritual horseshoe 44048
  - exercise shields 44064-44067
  - soul cores in the 47973-47990 range
- No computed keys were found.

### 5. Quest Log ids

| Catalog | Quest | Mission ids |
|---|---|---|
| 054 (existing, Grimvale) | The Curse Spreads, mission 3; start key changes | 54003 |
| 055 | Child of Destiny | 55001-55002 |
| 056 | Venore Daily Tasks | 56001-56004 |
| 057 | Goblin Merchant | 57001-57006 |
| 031 Tibia Tales, mission [17] | Ravenous Madness (058 unused) | 58001 |

- Each catalog file needs a line in `catalog/init.lua`.
- **Pitfall:** Tibia Tales missions are counted with `#quest.missions`, so they must stay contiguous.
- **Pitfall:** the Grimvale start key used to be An Ancient Feud's stage.
- All Quest Log texts are written by us; CipSoft's are unknown everywhere.

### 6. Shared files and build order (conflict risk)
- **Goblin Merchant and Venore Daily Tasks** both change `lib/core/storages.lua` (the same U9_80 block), `lib/quests/quest.lua`, `lib/core/quests/catalog/init.lua`, `deploy/n3/venore.json` and `deploy/tests/n3_venore.lua`. Build them sequentially.
- **Child of Destiny and Ravenous Madness** both add spawns to `world/otservbr-monster.xml`, which has no override copy yet (9.6 MB). The first chat creates the override; the second adds to it. Both also change `startup/tables/door_quest.lua`.
- **Goblin Merchant and Ravenous Madness** (and Child of Destiny, optionally) change `data/items/items.xml`.
- **Every build** touches `storages.lua`, `quest.lua` and `catalog/init.lua`, plus `deploy/PATCHES.md` and `deploy/LAUNCH-PLAN.md`.
- **Order hints:** Child of Destiny before Venore Daily Tasks (catalog 055/056). Child of Destiny depends on the Narai quiz chat (`deploy/NARAI-CHAT-PROMPT.md`).
- All builds share one local Canary: check `ListAgents` before a restart, keep the owner's side-project canary.exe separate, avoid the 06:00-06:10 server-save restart.

### 7. Shared mechanics
- **Kill credit:** `MoonHunts.creditedPlayers` (`data/libs/systems/moon_hunts.lua`), with the `AncientFeud.onKill` guard (no summons, no Soul Pit). Used by Goblin Merchant (marsh stalker), Venore Daily Tasks (little corym charlatan) and Ravenous Madness (rabid wolf; Trollwut also needs the player inside his area).
  - The Curse Spreads uses the reward-chest participant list instead (`data/scripts/systems/reward_chest.lua`).
- **Death events:** registered by a startup GlobalEvent on the MonsterType (Goblin Merchant, Venore Daily Tasks) or through `monster.events` in new monster files (Ravenous Madness).
- **Repeatable tasks:** 20 h after payment, stored as `os.time()` per task (Goblin Merchant, Venore Daily Tasks); no server-save reset, matching Moon Hunts `restSeconds`. Venore Daily Tasks D-VD1 explicitly overrides the brief's server-save assumption.
- **Rewards:** `addExperience(x, true)` (not stage-multiplied) and `addMoney`. Achievements through `addAchievementProgress` (kv) or a direct award. Quest rewards never go into `HallOfFame.quests` (explicit list); bosses enter the Hall of Fame automatically.
- **Tracker refresh:** set the state storage again with the same value (as `AncientFeud.refresh`), so the tracker updates without "Your questlog has been updated.".

### 8. NPC system: shared rules and issues found
- **N3 pipeline:** `deploy/n3/<city>.json` -> `tools/npc-audit/n3-apply.php` writes a generated `-- N3 BEGIN/END` block and a generated test. Quest code goes after `-- N3 END` in CALLBACK_MESSAGE_DEFAULT.
- **Engine rules every design relies on:**
  - Keywords answer before the callback, so a quest word must never be an N3 keyword.
  - A topic set in a greet callback is reset by `setInteraction`; use a per-player table instead.
  - Always set `MESSAGE_GREET` in the greet callback, or one player's greeting leaks to the next.
  - `NpcHandler:say` does not replace `|PLAYERNAME|`; use `parseMessage`.
  - A table passed to say is cancelled on walk-away.
- **Bugs found:**
  - **Inigo, HIGH:** `npc/inigo.lua:573` operator precedence sends any "sure"/"leave" sentence to Rookgaard and wipes the player's items.
  - **Hector:** his bank's `CALLBACK_ON_SAY` swallows every answer while a topic is set.
  - **Seymour:** `npc/seymour.lua:203` shows a placeholder message.
  - Placeholder NPCs use look type 140.
  - Rafzan was never in N3.
- **Already fixed:** Peter (A3).

### 9. Door, chest and lever systems
- `quest_door.lua` uses a door's action id as the storage key, so aid 1001 seals doors for everyone. `door_quest.lua` `QuestDoorAction` is the standard way to give a door its key.
- The vertical bar gate 42313 is in no door table.
- `KeyDoorTable` doors exist without keys (5732).
- `quest_system1.lua` with aid 2000 on an empty chest hands out the chest itself.
- Messages come from `quest_reward_common.lua` / `checkWeightAndBackpackRoom`.
- **Position Actions win over id Actions**, which lets a quest override specific gates.
- **Nameless map objects:** brass-shod chests 28827/28828 (37 on the map) and remains 44350.
- **Riddle and levers:** the Moonshadow lever grid is on the map without a script (Curse Spreads).

### 10. Shared verification gaps and source limits
- TibiaWiki BR is blocked (Cloudflare 403) in every doc; firecrawl was not used (credits low).
- CipSoft transcripts are missing for Hector, Yoem, Peter and parts of others; TibiaWiki transcripts are incomplete.
- Many lines had to be written by us: Hector's whole mission, Benjamin, Hykrion and Narai's vocation speeches, and filler NPC lines and Quest Logs everywhere.
- Walking reachability was mostly checked by map tools, not in game.
- **102 delegated decisions** wait for the owner's confirmation:
  - D-GM1-23 (23)
  - D-IoD1-25 (25)
  - D-VD1-16 (16)
  - D-RM1-20 (20)
  - D-CS1-18 (18)

### 11. Shared test conventions
- Bot Tester 1: DB id 14, level 48 knight with exactly 1,626,200 exp. Give back exactly the experience a test added.
- One test per `run.ps1 -Bots 1` call.
- `af_lib.lua` helpers: `AFT.visit` (one-tick visits), `handlers` / `t.capture`, `forgetTracker`, `captureMessages`, `moveNpcs`.
- Kills are made at 32312,32122,7 on creatures created next to the bot.
- Daily rules are tested with made-up times relative to the real `os.time()`.
- After every build:
  - `tools/storage-check.php` with 0 missing
  - clean startup with 0 warnings
  - a full `tools/mapaudit` run
  - the relevant `n3_*` test and `npc-regression.ps1`
  - Bot Tester 1 compared with a DB snapshot

### 12. Build effort
- About **27-33 h** of game-chat work for the five designs: 5-6 + 7-9 + 4-5 + 5-6 + 6-7.
- Peter needs nothing.
