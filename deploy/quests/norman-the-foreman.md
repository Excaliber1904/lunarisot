# Venore Daily Tasks (Norman the Foreman) - the production site jobs in the Venore swamp

Design for one game chat (written 2026-10-04 while the owner was asleep, decisions delegated: every choice made for
the owner is marked **(D-VDn, decided for the owner (delegated 2026-10-04), to confirm)** and listed at the end).
Tracker: `deploy/LAUNCH-PLAN.md`, row "N4 Missing NPCs = missing content" ("Norman the Foreman's daily jobs...").
N3 context: `deploy/n3/venore.json` (note "Left for N4"), `deploy/tests/n3_venore.lua`. Shape and habits follow
`deploy/LION-SANCTUM-DESIGN.md` (An Ancient Feud).

Real Tibia name: **Venore Daily Tasks Quest** (TibiaWiki; Quest Log name "Venore Daily Tasks"). Three jobs from
Norman the Foreman (Sabotage, Maintenance, Pathfinder), each repeatable **20 hours after you were paid for it**, and
a bonus when all three were paid within 20 hours. Level 0 (15 recommended), free accounts too, rope needed.

## Built (game content chat, 2026-10-04)

Built as designed (PATCHES row "Venore Daily Tasks"; owner: D-VD1 confirmed, the rest to confirm), with these
differences, all from the review and the tests:
- **The quest code stands in front of the NPCs' N3 blocks** (`tools/npc-audit/n3-apply.php` rewrites its block just
  above the FocusModule line on every run), and Scott and Frank read their N3 greeting at the first greeting: placed
  after the block, a later n3-apply run would have made them greet with the engine's default "Greetings, ...".
- **The Quest Log never shows the quest completed** (`endStorageId` = the Questline key, which stays 1).
- The machine messages come after the state change (the engine's "Your questlog has been updated." would replace
  them on the screen); "about 1 hour" (singular).
- **The design's test example was off by ten seconds**: payments 72,001 / 36,000 / 10 s ago are 71,991 s apart,
  under 20 hours, so by the design's own rule the bonus is ready; vdt5 uses 72,011 s for the "too far apart" case.
- Tests: a summoned corym is a monster's summon (on our Optional PvP world the bot cannot hit a player's summon) and
  its master is removed only after the check; a rat killed with the job counts nothing; a lost kit is given again.
- **Looks** (owner rule 2026-10-04: every look researched to the most accurate version): Norman and Scott matched
  pixel by pixel to TibiaWiki's sprites (`tools/npc-audit/look-match.js`): Norman Citizen 128 116/98/115/114 (Canary
  had head 59, legs 96), Scott Citizen 128 with both addons 0/81/112/0 (Canary had head 79, legs 93); Frank was right.

## Sources

- **CipSoft transcripts** (github.com/s2ward/tibia `data/npcs/text/Venore/`): `Norman_The_Foreman.txt` (every job
  state: offer, no, yes, incomplete, complete, after complete, the bonus "yes"), `Scott_The_Scout.txt` (greeting with
  the question, no, yes without the stone), `Frank_The_Plank.txt` (greeting with the question, no, "(any)",
  "job / mission" after the delivery). Newer than TibiaWiki's (it says "all" machines, "east" of the southern site).
- **TibiaWiki EN** (MediaWiki API, 2026-10-04): "Venore Daily Tasks Quest" (rewards: daily 1,000 exp, 1,000 gp;
  log = yes; dangers), "Venore Daily Tasks Quest/Spoiler" (route, the nine machines with minimap marks that match our
  map square for square, the three machine messages, the cave entrance square, the 20-hour rule, rewards per job,
  older transcripts incl. Scott's and Frank's "yes" with the item and Norman's "bonus"), "Updates/9.81" (**"From now on,
  you can only do the Venore daily tasks once every 20 hours."**, "The bonus reward from Norman The Foreman now triggers
  correctly."), "Repeatable Tasks" ("Usually daily tasks are repeatable after 20 hours"), NPC pages (places, sounds),
  item pages Can of Oil 17513, Pathfinder Kit 17514, Grind Stone 17617 ("If you lost this item you can ask Norman The
  Foreman for another."), Wooden Treadmill (16572, 17515, 17228), Little Corym Charlatan (90 hp, 40 exp, race 920, "They
  can only be reached during the Sabotage task"), Leech, Quest Log.
- **Not reachable:** TibiaWiki BR (`tibiawiki.com.br/api.php` answers 403 with a Cloudflare "Just a moment..." page;
  not bypassed). Crystal Server's `data-global/npc/norman_the_foreman.lua` has no dialogue at all (nothing to compare).
- **Our data:** `server/data/items/items.xml` + `appearances.dat` (flags read with a small protobuf script),
  `world/otservbr-npc.xml`, `world/otservbr-monster.xml`, `lib/core/storages.lua`, the map through `tools/mapaudit`
  (FIND, DUMP, DUMPBOX, BOX, NEAR; full run for `map-ids.tsv`), the database (read-only SELECT).

## What the map holds (checked)

Every square below was checked on our map (`mapaudit` NEAR: all `main:ok`, none in a protection zone, no house).
No item in the area carries an action or unique id (full run, `map-ids.tsv`: nothing in x 32990-33060, y 31990-32170).

| Place | Our map |
|---|---|
| Norman the Foreman | 33016,32100,6 (spawn = TibiaWiki infobox 128.248/125.100), central production site, upper floor; walk radius 2; no monster spawn within 10 squares |
| Scott the Scout | 33039,32001,7 (spawn = infobox), northern shore, end of a one-square path (33039,32001-32003); an "Adventurer" spawn at 33030,32010,7 |
| Frank the Plank | 33046,32137,7 (spawn = infobox), east of the southern production site; a Marsh Stalker spawn at 33043,32136,7 |
| Central site machines (z6) | crane 17408 at **33013,32095,6**; wooden treadmill 16572 at **33016,32098,6** (its four arms: 17228 at 33015,32098 and 33017,32098, 17515 at 33016,32097 and 33016,32099); saw 17406 at **33030,32099,6** |
| Northern site machines (z6) | saw 17405 at **33015,32022,6**; wooden treadmill 16572 at **33016,32026,6** (arms 17228 at 33015,32026 and 33017,32026, 17515 at 33016,32025 and 33016,32027); crane 17407 at **33017,32041,6** |
| Southern site machines (z6) | wooden treadmill 16572 at **33015,32139,6** (arms 17228 at 33014,32139 and 33016,32139, 17515 at 33015,32138 and 33015,32140); saw 17406 at **33016,32142,6**; crane 17407 at **33022,32147,6** |
| Other treadmills (not quest machines) | ground floor of the northern site: 16572 at 33016,32026,7 (+17228 at 33017,32026,7) and 16572 at 33020,32023,7 (+17515 at 33020,32024,7) |
| The hole to the rat hideout | hole 17239 ("floorchange down") at **33029,32140,6**, in the north-eastern building of the southern site (TibiaWiki 129.5/125.140/6) |
| Below it (the "ropespot") | muddy floor 17238 "There is a hole in the ceiling." at **33029,32140,7** (17238 is in `ropeSpots`, data/global.lua): a rope takes you back up to 33029,32141,6 |
| The "hidden mud hole" | rock soil 17667 at **33029,32141,7**, one step south of the rope spot (TibiaWiki: "Walk south on a specific tile (129.5,125.141,7) to be teleported below"). **Nothing happens there today** (no action id, no script) |
| The warning sign | sign 2012 at 33028,32139,7, next to the mud hole (Norman: "I put up a warning sign"); its text was not checked |
| The corym cave (z8) | closed cave of about 150 squares, x 33016-33038, y 32140-32155 (BOX walk map), no other way in or out. Arrival square **33029,32141,8** = muddy floor 17238 (a rope spot: the rope leads up to 33029,32142,7, walkable, so it does not land on the mud hole) |
| Little corym charlatans | exactly five spawns, 90 s each: 33016,32148,8; 33020,32146,8; 33029,32150,8; 33035,32149,8; 33035,32151,8 (all walkable, inside the cave) |
| Test kill spot | 32312,32122,7 (the An Ancient Feud tests' kill spot: `main:ok`, no protection zone; two wolf spawns at 32312,32121,7 and 32314,32124,7, harmless for a level 48 knight; create each corym on a free square next to the bot and kill it in the same tick) |

The three sites lie on the upper floor (z6) of the swamp east of Venore. TibiaWiki's way there: leave Venore by the
eastern exit (go down at 33004,32095,6), leave the building, a ladder or ramp a few steps east leads up to Norman.

## What real Tibia does (step by step) and what we have today

**Real Tibia** (TibiaWiki spoiler + CipSoft's transcripts):

1. "job" at Norman: the three jobs and the bonus. Each job is offered by its name; "yes" accepts. Several can run at
   once.
2. **Maintenance**: Norman gives a **can of oil** (17513). Use it on the saw, the wooden treadmill and the crane of
   each of the three production sites (nine machines, any order). Each gives a message ("You sucessfully maintained
   the saw. It's humming smoothly again." etc.). Back to Norman: paid.
3. **Pathfinder**: Norman gives a **pathfinder kit** (17514) and a **grind stone** (17617). Scott the Scout (north)
   asks for the grind stone in his greeting, Frank the Plank (south) for the kit; "yes" hands it over. Back to
   Norman: paid.
4. **Sabotage**: kill **five little corym charlatans** in their cave below the southern site: down the hole in the
   north-eastern building, then one step south onto the "hidden mud hole", which takes you into the cave (only during
   the job, and only until you killed five). Rope out. Back to Norman: paid.
5. Pay per job: **250 experience, 2 platinum coins and 50 gold coins**. A job can be done again **20 hours after it
   was paid** (patch 9.81). After each payment Norman asks whether to check the bonus; "yes": **250 experience and
   250 gold** if all three jobs were done within twenty hours, otherwise he explains the rule. The Quest Log shows the
   running and finished jobs.

**What we have today:** Norman, Scott and Frank stand in place with their CipSoft talk (N3 batch Venore), but no job:
Norman has no "job" answer, Scott's and Frank's greetings were cut to "Hello, |PLAYERNAME|." / "Hello, friend!". The
three quest items exist in `items.xml` (can of oil 17513 "Makes your tools go swimmingly", 19 oz, appearance flags
usable + multiuse; pathfinder kit 17514, 18 oz; grind stone 17617, 4 oz), the nine machines stand on the map, the
five coryms spawn in a cave **nobody can enter** (no script on the mud hole). `storages.lua` already has an empty
`Storage.Quest.U9_80.VenoreDailyTasks = {}` (Canary's placeholder) inside U9_80's reserved range 44001-44100. No
Lua file refers to any of this.

## The jobs, step by step

Storages: `Storage.Quest.U9_80.VenoreDailyTasks` (below: `VDT.*`). Each job has a **state** (`-1` never, `1` running,
`2` all done: report to Norman, `3` paid: resting), a counter and the **time it was last paid** (`os.time()`).
"Now" = `os.time()`. `COOLDOWN = 20 * 60 * 60` (72,000 s). Lines in quotes are CipSoft's (C), TibiaWiki's (W) or ours.

### When can a job be taken

`canTake(job)`: state `<= 0`, or state `3` and `now - done >= COOLDOWN`. A running job (state 1 or 2) never expires
(no source says it does, **D-VD15**). Nothing happens at the 06:00 server save (**D-VD1**, see below).

### Sabotage (state `Sabotage` 44052, kills `SabotageKills` 44053, paid `SabotageDone` 44054)

| Step | Trigger | Answer | Changes |
|---|---|---|---|
| Offer | "sabotage", `canTake` | (C) "You're a man for subtle work? I need some little corym rats... disposed of. Still interested?" | topic 1 |
| No | topic 1, "no" | (C) "Don't waste my time, then. Come back when you want to make yourself useful." | topic 0 |
| Accept | topic 1, "yes" | (C) { "Good. The charlatan outpost is at the southern production site; I put up a warning sign. Enter their cave through the hidden mud hole, next to the ropespot. ...", "Inside, kill five little charlatans so they get the message to STAY OFF our property. Come back when you've succeeded." } | `Questline` = 1 (if not yet), `SabotageKills` = 0, `Sabotage` = 1 ("Your questlog has been updated.") |
| Cave | step on 33029,32141,7 | - | `Sabotage == 1` and kills < 5: teleport to 33029,32141,8; otherwise nothing (**D-VD4**) |
| Kills | a little corym charlatan dies | - | for each player credited by `MoonHunts.creditedPlayers(monster)` with `Sabotage == 1` and kills < 5: kills + 1 and the tracker refreshes (set `Sabotage` = 1 again); the 5th sets `Sabotage` = 2 (the engine's "Your questlog has been updated." is the cue: no message of ours) |
| Still busy | "sabotage", state 1 | (C) "I remember you're already busy with that. Didn't find the corym hideout entrance, did ya? It's just west of the production site, in the mud. A ropespot is one step away from it. Come back when the job's finished." | - |
| Paid | "sabotage", state 2 | (C) "Well, look who's back. And I see some li'l corym scalps there, too. Good work. Here's a little something for your trouble. ... Let's see if you've earned that extra gold and experience, shall we?" (one message, as CipSoft's line) | reward, `SabotageDone` = now, `Sabotage` = 3, `Questline` = 1 again (refresh), topic 4 (bonus question) |
| Resting | "sabotage", state 3, cooldown running | (C) "The corym have had their fill for the day I think. Come back tomorrow, there's bound to be things to do for you again then." | - |

Kill rule: the Moon Hunts rule (`data/libs/systems/moon_hunts.lua`, `MoonHunts.creditedPlayers`): everyone in the
damage map, a summon's damage for its master, a party that really shares experience, staff never; a summoned or
Soul Pit corym never counts (the `AncientFeud.onKill` guard). Only "little corym charlatan" (five exist, all in this
cave), so counting by name is the same as counting in the cave. Rope out from 33029,32141,8 (the engine's rope).

### Maintenance (state `Maintenance` 44055, machines `MaintenanceMachines` 44056, paid `MaintenanceDone` 44057)

| Step | Trigger | Answer | Changes |
|---|---|---|---|
| Offer | "maintenance", `canTake` | (C) { "Well, we do have three main production sites in the north, the center and the south. The heavy tools there like the wooden treadmill, the saws and cranes always need lubrication. ...", "You want to help us maintaining our equipment?" } | topic 2 |
| No | topic 2, "no" | (C) "Don't waste my time!" | topic 0 |
| Accept | topic 2, "yes" | (C) "Very good. Here, take this can of oil and lubricate all the wooden treadmills, the saws and the cranes in each of the three production sites. Return to me when you finished your job." | a can of oil 17513 if the player carries none (**D-VD6**), `MaintenanceMachines` = 0, `Questline` = 1, `Maintenance` = 1 |
| Oil | can of oil used on one of the nine machines (any of a treadmill's five squares), state 1 | saw: "You successfully maintained the saw. It's humming smoothly again."; treadmill: "You successfully maintained the treadmill. It smoothly rotates on and on."; crane: "You successfully maintained the crane. It's working without a hitch." (W, spelling **D-VD8**) | its bit set; tracker refresh; the ninth sets `Maintenance` = 2 |
| Again | the same machine again, state 1 | *ours*: "You already maintained this machine." (**D-VD14**) | - |
| Elsewhere | the can on anything else, or without the job (state not 1) | the engine's "You cannot use this object." (onUse returns false) | - |
| Still busy | "maintenance", state 1 | (C) "Well, well, well. There is still room for more lubrication in the central production site. I need things to run smoothly. Return when you finished your work." naming the first unfinished site: "central", else "northern", else "southern" (**D-VD7**) | a new can if the player carries none (lost can, **D-VD6**) |
| Paid | "maintenance", state 2 | (C) "Good workmanship, everything's running smoothly. Take this for your effort and let's check if you've earned that extra reward, shall we?" | reward, `MaintenanceDone` = now, `Maintenance` = 3, `Questline` refresh, topic 4. The can stays with the player (**D-VD6**) |
| Resting | "maintenance", state 3, cooldown running | (C) "Thanks, friend. You already played your part for today and maintained our construction equipment. Come back tomorrow!" | - |

Machine bits (`VDT.MACHINES`, keyed by every square "x,y,z"; the item must also be of the machine's kind: saw 17405/
17406, treadmill 16572/17228/17515, crane 17407/17408):

| Bit | Site | Machine | Squares |
|---|---|---|---|
| 1 | north | saw | 33015,32022,6 |
| 2 | north | treadmill | 33016,32026,6; 33015,32026,6; 33017,32026,6; 33016,32025,6; 33016,32027,6 |
| 4 | north | crane | 33017,32041,6 |
| 8 | centre | saw | 33030,32099,6 |
| 16 | centre | treadmill | 33016,32098,6; 33015,32098,6; 33017,32098,6; 33016,32097,6; 33016,32099,6 |
| 32 | centre | crane | 33013,32095,6 |
| 64 | south | saw | 33016,32142,6 |
| 128 | south | treadmill | 33015,32139,6; 33014,32139,6; 33016,32139,6; 33015,32138,6; 33015,32140,6 |
| 256 | south | crane | 33022,32147,6 |

Bits without the `bit` library: test `math.floor(mask / b) % 2 == 1`, set `mask + b`. All nine = 511. The can is
"use with" (multiuse) and not distance-usable, so the client walks the player next to the machine first.

### Pathfinder (state `Pathfinder` 44058, deliveries `PathfinderDelivered` 44059, paid `PathfinderDone` 44060)

| Step | Trigger | Answer | Changes |
|---|---|---|---|
| Offer | "pathfinder", `canTake` | (C) { "C'mon, c'mon, we don't have all day! You want to support our pathfinder crew? They're scouting for new swamp weed areas and maintain our paths through the swamp in order to keep everything going. ...", "Now, I want you to bring this grind stone to Scott the Scout and that pathfinder kit to Frank the Plank. You in?" } | topic 3 |
| No | topic 3, "no" | (C) "Don't waste my time!" | topic 0 |
| Accept | topic 3, "yes" | (C) { "As you wish. Here. Take this pathfinder kit and bring it to Frank the Plank - you'll find him east of the southern production site. Scott the Scout is eagerly waiting for this grinding stone as his blades are becoming blunt. ...", "You'll find Scott the Scout in the northern part of the swamp between the production site and the orc camp. Return to me when you finished your task." } | a pathfinder kit 17514 and a grind stone 17617 (each only if the player carries none), `PathfinderDelivered` = 0, `Questline` = 1, `Pathfinder` = 1 |
| Scott | greeting while `Pathfinder == 1` and bit 1 not set | (C) "Hello, \|PLAYERNAME\|. Norman told me a young adventurer would visit. Do you have that grind stone with you?" (**D-VD5**) | "asked" (own table per player id: the greeting resets topics) |
| Scott yes | asked, has a grind stone | (W) { "Aaah, finally a new grind stone. Those blades were getting awfully blunt, it's about time we sharpened them! Thanks a lot and see you around! ...", "Come on boys, back to work!" } | stone taken, bit 1; both bits: `Pathfinder` = 2, else tracker refresh |
| Scott yes, no stone | asked, no grind stone | (C) "Hmm. It seems you lost your grind stone. Return to Norman, he may be able to help you." | asked cleared |
| Scott no | asked, "no" | (C) "Are you kidding me? Come back with the stone or get lost!" | asked cleared |
| Frank | greeting while `Pathfinder == 1` and bit 2 not set | (C) "Hello, friend! Norman told me someone would bring us supplies. Do you have a pathfinder kit with you?" (**D-VD5**) | "asked" |
| Frank yes | asked, has a kit | (W) "Ah, finally some food! I could really murder a sandwich. Thanks a lot and see you around." | kit taken, bit 2; both bits: `Pathfinder` = 2 |
| Frank yes, no kit | asked, no kit | (C, reused) "You cannot be serious. Out of my eyes and don't return without supplies!" (**D-VD9**) | asked cleared |
| Frank no | asked, "no" | (C) "You cannot be serious. Out of my eyes and don't return without supplies!" | asked cleared |
| Frank (any) | asked, any other word no keyword answers | (C) "Er, I beg your pardon, what did you say? Do you have that pathfinder kit, yes or no?" | stays asked |
| Frank job | "job" / "mission", bit 2 set (until the job is taken again) | (C) "Hello again, \|PLAYERNAME\|. Your job is done here for today. Thanks again and go back to Norman." | - |
| Still busy | "pathfinder", state 1 | (C) "Shouldn't you be looking for Scott the Scout and Frank the Plank?" | gives again what is lost: a grind stone if bit 1 is not set and the player has none, a kit if bit 2 is not set and the player has none (**D-VD6**) |
| Paid | "pathfinder", state 2 | (C) "Good work, \|PLAYERNAME\|. Take your reward and let's just see if you've earned that extra bonus, shall we?" | reward, `PathfinderDone` = now, `Pathfinder` = 3, `Questline` refresh, topic 4 |
| Resting | "pathfinder", state 3, cooldown running | (C) "Sorry, \|PLAYERNAME\|, right now I don't have a job for you. Please come back later." | - |

Without an open delivery Scott and Frank greet with the short greeting (as today, so `n3_venore` keeps passing) and
"yes"/"no" get no answer.

### The 20-hour rule (the "daily reset")

Real Tibia has **no server-save reset** for these jobs: TibiaWiki's spoiler ("You can repeat each of these tasks every
20 hours, the timer starting when you turn in the task"), patch 9.81 ("once every 20 hours") and Norman's own line
("in less than twenty hours' time") agree. So the design stores the payment time per job (`os.time()`, an int32
storage: fine until 2038) and compares with now; no GlobalEvent, nothing at 06:00, a restart changes nothing. This
is also what our Moon Hunts do (`restSeconds = 20 * 60 * 60`). (**D-VD1**; the server-day alternative and why it
was not chosen: see the decisions.)

### The bonus (`BonusClaimed` 44061)

`bonusReady`: all three paid times are set, all are later than `BonusClaimed`, and the latest minus the earliest is
**below 72,000 s**. One bonus per set of three payments (claiming sets `BonusClaimed` = now).

| Trigger | Answer | Changes |
|---|---|---|
| "yes" (topic 0 or 4 or 5), `bonusReady` | (C) "Lemme see... yep, lookin' good. You went and did all three tasks in less than twenty hours. Nice job. Here's your bonus, as promised." | 250 experience, 250 gold, `BonusClaimed` = now, `Questline` refresh |
| "yes" (topic 0 or 4 or 5), not ready | (C) { "Here's how it works: if you do all three jobs - sabotage, maintenance and pathfinder - in less than twenty hours' time, you'll get a bonus. ...", "If you exceeded that time in a task, I'll tell you. You can always check your questlog to see which tasks you've got still running and which are done. ...", "You got any questions, you come see me. Got that? Good." } | - |
| "no", topic 4 or 5 | (C, reused) "Don't waste my time!" (**D-VD9**) | topic 0 |
| "bonus" | (W) "Well, if you help us in all three tasks in twenty hours' time, you'll get extra gold and experience. Check your questlog to see if you completed all tasks. Shall we check for your bonus? Yes or no." | topic 5 |

CipSoft lists "yes" without a job question as the bonus check (its "yes (after having completed one or two tasks)",
"yes (after having completed three tasks)" and a plain "yes"): a plain "yes" does the same (**D-VD12**).

### "job"

"job" (any state): (C) { "We need people for some action in the fields of sabotage, maintenance or pathfinder
assistance. You'll get paid in cash and a solid experience reward. ...", "Plus, do all three tasks in a day and
there's even a bonus in it for you. Which one you're interested in for a start?" }, topic 0.

## NPCs

No new NPC, no spawn change, no look change. The quest code goes **after** each file's `-- N3 END` line, before
`npcHandler:addModule(FocusModule...)` (the N3 block is generated: never edit inside it). `NpcHandler:say` does not
replace `|PLAYERNAME|`: use `npcHandler:parseMessage(text, { [TAG_PLAYERNAME] = player:getName() })` for the three
lines with the name (Norman's pathfinder "Paid"/"Resting", Frank's "job"); the greetings go through `MESSAGE_GREET`,
which the engine parses.

| NPC | File | Place | Talk added |
|---|---|---|---|
| Norman The Foreman | `npc/norman_the_foreman.lua` | 33016,32100,6 | CALLBACK_MESSAGE_DEFAULT: job, sabotage, maintenance, pathfinder, bonus, yes, no (topics 1-5 as above). Greeting and farewell stay the N3 ones (CipSoft's) |
| Scott The Scout | `npc/scott_the_scout.lua` | 33039,32001,7 | CALLBACK_GREET sets `MESSAGE_GREET` per player (long while his delivery is open, else the N3 short one) and the "asked" flag; CALLBACK_MESSAGE_DEFAULT: yes, no |
| Frank The Plank | `npc/frank_the_plank.lua` | 33046,32137,7 | the same as Scott, plus "(any)" while asked and "job"/"mission" after his delivery |

Engine notes: keywords answer before CALLBACK_MESSAGE_DEFAULT (the N3 keywords keep working; none of them is a quest
word); `MsgContains` matches whole words; a topic set in a greet callback is reset by `setInteraction` (hence the own
"asked" table, cleared when answered or on the next greeting); always set `MESSAGE_GREET` (long or short) in the greet
callback, so one player's greeting never leaks to the next. Every line of the three NPCs, by source:

| NPC | Line | Source |
|---|---|---|
| Norman | greeting, farewell, mission, venore, dograces, thais, king, trolls, creatures, elves, orcs, ratpeople, swamp | C (N3, unchanged) |
| Norman | job; sabotage offer / no / yes / still busy / paid / resting; maintenance offer / no / yes / still busy / paid / resting; pathfinder offer / no / yes / still busy / paid / resting; the bonus explanation; the bonus | C (texts in the tables above) |
| Norman | "bonus" | W |
| Norman | maintenance still busy with "northern"/"southern" | C with one word changed (D-VD7) |
| Norman | "no" after the bonus question | C reused (D-VD9) |
| Scott | short greeting "Hello, \|PLAYERNAME\|.", farewell, venore, dograces, swamp | N3 (the greeting cut from C's) |
| Scott | long greeting, no, yes without the stone | C |
| Scott | yes with the stone (two messages) | W |
| Frank | short greeting "Hello, friend!", farewell, venore, dograces, swamp, creatures, orc, troll, elves, ratpeople | N3 (the greeting cut from C's) |
| Frank | long greeting, no, (any), job / mission | C |
| Frank | yes with the kit | W |
| Frank | yes without the kit | C reused (D-VD9) |

## Storages (free range 44001-44100, proven free; this quest takes 44051-44061)

```lua
VenoreDailyTasks = { -- LunarisOT (2026-10-04): Norman the Foreman's jobs (data-otservbr-global/lib/quests/venore_daily_tasks.lua)
	Questline = 44051, -- 1 from the first job taken: the quest shows in the Quest Log (stays 1; set again = refresh)
	Sabotage = 44052, -- 1 running, 2 five killed (report), 3 paid (rests 20 hours)
	SabotageKills = 44053, -- 0-5
	SabotageDone = 44054, -- os.time() of the last payment
	Maintenance = 44055,
	MaintenanceMachines = 44056, -- bits 1 north saw .. 256 south crane (511 = all nine)
	MaintenanceDone = 44057,
	Pathfinder = 44058,
	PathfinderDelivered = 44059, -- bits: 1 Scott (grind stone), 2 Frank (pathfinder kit)
	PathfinderDone = 44060,
	BonusClaimed = 44061, -- os.time() of the last bonus
},
```

It replaces the empty `VenoreDailyTasks = {}` under `U9_80` (`Storage.Quest.U9_80.VenoreDailyTasks`, "update 9.80 -
Reserved Storages 44001 - 44100"). 44001-44030 are for the Child of Destiny (`deploy/quests/isle-of-destiny.md` takes 44001-44016), 44031-44050 for the Goblin Merchant, 44062-44100 stay free (renumbered by the overnight chat so the two designs never share a key; both 9.80 and empty
placeholders there, can use them later).

**Proof that 44001-44100 is free (2026-10-04):**
- `tools/storage-check.php` with `DUMP_PATHS=1`: 2,626 defined paths, none with a value in 44001-44100 (the
  AdventurersGuild keys under U9_80 use 52130-52148).
- `Select-String` (not ripgrep) over every `*.lua` under `server\`, `deploy\server-overrides\` and `deploy\tests\`
  for 44001-44100 as a whole number: 171 matches, every one an item id (exercise shields 44064-44067, spiritual
  horseshoe 44048, boss corpses 44012/44015/44018/44021/44024) or the U9_80 range comment; no computed key (`44000 +`, `4400 +`, `440 +`)
  in the scripts, libraries, modules, startup files, overrides or tests; no match in any XML/JSON other than
  `items.xml`.
- Database: `SELECT key, COUNT(*) FROM player_storage WHERE key BETWEEN 44001 AND 44100` = 0 rows.

## Items and creatures (ids in our data)

| Thing | Id | Notes |
|---|---|---|
| can of oil | 17513 | items.xml "Makes your tools go swimmingly", weight 1900; appearance: usable, multiuse, take. No script uses it today |
| pathfinder kit | 17514 | quest item, weight 1800 |
| grind stone | 17617 | quest item, weight 400 |
| wooden treadmill | 16572 (centre, unpassable), 17228 (east/west arms), 17515 (north/south arms) | all unmovable; 17520 exists but is not in the swamp |
| saw (machine) | 17405, 17406 | unmovable, unpassable (items.xml calls them "saw", primarytype tools, but they cannot be picked up) |
| crane | 17407, 17408 | unmovable, unpassable |
| hole | 17239 | floorchange down, 33029,32140,6 |
| muddy floor (rope spot) | 17238 | "There is a hole in the ceiling.", in `ropeSpots` |
| rock soil (mud hole) | 17667 | 33029,32141,7 |
| sign | 2012 | 33028,32139,7 |
| gold / platinum coin | 3031 / 3035 | `player:addMoney(250)` gives 2 platinum + 50 gold (Game::addMoney splits by value) |
| Little Corym Charlatan | `monster/humanoids/little_corym_charlatan.lua` | 90 hp, 40 exp, race 920, bestiary Easy (500 kills, 15 charm points), no loot (TibiaWiki: none); five spawns in the cave only |

## Quest Log (`lib/core/quests/catalog/056_venore_daily_tasks.lua`, new)

Real Tibia has one (TibiaWiki: log = yes, Quest Log name "Venore Daily Tasks"; Norman: "Check your questlog to see if
you completed all tasks"). Its texts are not known anywhere: ours (**D-VD11**), short paragraphs like An Ancient
Feud's (`\n\n` between paragraphs; the 30-letter rule is for our pop-up windows, the Quest Log wraps).

```lua
local VDT = Storage.Quest.U9_80.VenoreDailyTasks
local quest = {
	name = "Venore Daily Tasks",
	startStorageId = VDT.Questline,
	startStorageValue = 1,
	missions = {
		[1] = { name = "Sabotage", storageId = VDT.Sabotage, missionId = 56001, startValue = 1, endValue = 3, description = function(p) return VenoreDailyTasks.questLog(p, "sabotage") end },
		[2] = { name = "Maintenance", storageId = VDT.Maintenance, missionId = 56002, startValue = 1, endValue = 3, description = ... "maintenance" },
		[3] = { name = "Pathfinder", storageId = VDT.Pathfinder, missionId = 56003, startValue = 1, endValue = 3, description = ... "pathfinder" },
		[4] = { name = "Bonus", storageId = VDT.Questline, missionId = 56004, startValue = 1, endValue = 2, description = function(p) return VenoreDailyTasks.bonusLog(p) end }, -- stays 1: never "completed"
	},
}
```

A mission shows while its state is 1-3 and reads "(completed)" at 3 (paid). Mission ids 56001-56004 (the Isle of Destiny design takes catalog 055 and 55001-55002; renumbered by the overnight chat) and the name are
unused (checked). The engine sends "Your questlog has been updated." on each state change (accept, all done, paid);
counters refresh the tracker by setting the state again with the same value (no message), as `AncientFeud.refresh`.

| Mission, state | Text (ours) |
|---|---|
| Sabotage 1 | Norman the Foreman wants five little corym charlatans killed. Their cave is below the southern production site: go down the hole in the north-eastern building and step on the mud south of the rope spot. / Killed: n of 5. |
| Sabotage 2 | You killed five little corym charlatans. / Tell Norman the Foreman at the central production site. |
| Maintenance 1 | Use Norman's can of oil on the saw, the wooden treadmill and the crane of each production site in the swamp east of Venore. / Northern site: saw done, treadmill not yet, crane not yet / Central site: ... / Southern site: ... (each "done" or "not yet") / Lost the can? Ask Norman. |
| Maintenance 2 | You maintained all nine machines. / Tell Norman the Foreman at the central production site. |
| Pathfinder 1 | Bring the grind stone to Scott the Scout on the northern shore of the swamp, between the northern production site and the orc camp, and the pathfinder kit to Frank the Plank, east of the southern production site. / Grind stone: delivered / not yet / Pathfinder kit: delivered / not yet / Lost one? Ask Norman. |
| Pathfinder 2 | You delivered the grind stone and the pathfinder kit. / Tell Norman the Foreman at the central production site. |
| any job, 3 | Norman paid you for this job. / You can do it again in about N hours. (rounded up; "in less than an hour"; when the 20 hours are over: "You can do it again. Ask Norman the Foreman.") |
| Bonus | Do all three jobs within twenty hours and ask Norman the Foreman for a bonus. / Sabotage: paid N hours ago / not paid yet (same for Maintenance, Pathfinder) / then one of: "Your bonus is ready. Ask Norman." / "You got the bonus for these jobs." / nothing |

## Rewards

| What | Experience | Gold | Notes |
|---|---|---|---|
| Each job, when paid | 250 | 250 (2 platinum + 50 gold) | `player:addExperience(250, true)` (no monster source: not multiplied by the stage, `Player:onGainExperience` returns it unchanged); `player:addMoney(250)` as other NPCs do (Daniel Steelsoul) |
| The bonus | 250 | 250 | the same calls |
| A day at most | 1,000 | 1,000 | TibiaWiki's "Daily: 1,000 Exp, 1,000 gp" |

Real Tibia values (**D-VD2**). No item, no achievement (none exists for this quest), no leech (TibiaWiki only says it
"may be a possible reward": not confirmed), no Hall of Fame mark (`HallOfFame.quests` is an explicit list; untouched).

## Code (every file in both `server\` and `deploy\server-overrides\`, same relative path)

New:
- `data-otservbr-global/lib/quests/venore_daily_tasks.lua`: global `VenoreDailyTasks` (`VDT`): `STORAGE`, `ITEM`
  (CAN 17513, KIT 17514, STONE 17617, the machine ids), `POS` (norman, scott, frank, hole 33029,32140,6, mudHole
  33029,32141,7, caveArrival 33029,32141,8, caveFrom 33015,32139,8 / caveTo 33039,32156,8), `MACHINES` (the table
  above; `machineAt[ "x,y,z" ]` built at load), `JOBS` (sabotage, maintenance, pathfinder: state/done keys, reward),
  `COOLDOWN = 72000`, `KILLS_NEEDED = 5`, `CORYM = "little corym charlatan"`, `MSG` (the three machine messages, the
  "already" line), `LINES` (every NPC line above, so NPC files and tests share one copy), and the functions
  `state`, `canTake`, `take`, `pay`, `refresh`, `bonusReady`, `claimBonus`, `onOil(player, target, toPosition)`,
  `onMudHole(player)`, `onKill(monster)` (AF guard + `MoonHunts.creditedPlayers`), `firstOpenSite`, `giveMissing`,
  `questLog(player, job)`, `bonusLog(player)`, `timeLeftText(seconds)`.
- `data-otservbr-global/scripts/quests/venore_daily_tasks/venore_daily_tasks_oil.lua`: `Action():id(17513)`, onUse
  returns `VDT.onOil(...)` (false = the engine's refusal).
- `.../venore_daily_tasks_cave.lua`: `MoveEvent` stepin with `:position(Position(33029, 32141, 7))`, players only.
- `.../venore_daily_tasks_kills.lua`: `CreatureEvent("VenoreDailyTasksCorymDeath")` onDeath -> `VDT.onKill`, plus a
  startup `GlobalEvent` that registers it on the "little corym charlatan" type (`Game.getMonsterTypes()`; registration
  also reaches the five already spawned, as `ancient_feud_events.lua`); warns if the type is missing. Names unique
  (the first registered CreatureEvent name wins).
- `data-otservbr-global/lib/core/quests/catalog/056_venore_daily_tasks.lua` (above).

Changed:
- `data-otservbr-global/lib/quests/quest.lua`: `dofile(DATA_DIRECTORY .. "/lib/quests/venore_daily_tasks.lua")`.
- `data-otservbr-global/lib/core/storages.lua`: the `VenoreDailyTasks` block.
- `data-otservbr-global/lib/core/quests/catalog/init.lua`: `"056_venore_daily_tasks", -- LunarisOT: Norman the Foreman's jobs`.
- `data-otservbr-global/npc/norman_the_foreman.lua`, `scott_the_scout.lua`, `frank_the_plank.lua`: callbacks after
  `-- N3 END`.
- `deploy/n3/venore.json`: the note and Scott's/Frank's "source" say the jobs are built (this file); re-run
  `tools/npc-audit/n3-apply.php` (only the two comment lines and nothing else should change: check `git diff --stat`).

Unchanged: items.xml, the map, spawns, monster files, Moon Hunts (only called).

**PATCHES.md row** (`deploy/PATCHES.md`, next to the An Ancient Feud rows):
`data-otservbr-global/lib/quests/venore_daily_tasks.lua` (new), `scripts/quests/venore_daily_tasks/*.lua` (new: the
can of oil, the cave's mud hole, the corym kill counter), `lib/core/quests/catalog/056_venore_daily_tasks.lua` (new),
`catalog/init.lua`, `lib/quests/quest.lua`, `lib/core/storages.lua` (`U9_80.VenoreDailyTasks` 44051-44061),
`npc/norman_the_foreman.lua`, `npc/scott_the_scout.lua`, `npc/frank_the_plank.lua`; `deploy/n3/venore.json`,
`deploy/tests/vdt*.lua` | **Venore Daily Tasks** (Norman the Foreman's three jobs; design and sources
`deploy/quests/norman-the-foreman.md`). Canary's datapack had the NPCs, items, machines and the corym cave but no
quest (the cave could not even be entered). Sabotage (five little corym charlatans, the Moon Hunts kill rule; the mud
hole at 33029,32141,7 opens the cave during the job), Maintenance (the can of oil on the nine machines), Pathfinder
(grind stone to Scott, kit to Frank); 250 exp + 250 gold each, repeatable 20 hours after payment (real Tibia, patch
9.81), a bonus of 250/250 when all three were paid within 20 hours; CipSoft's and TibiaWiki's lines; Quest Log
"Venore Daily Tasks". Tests vdt1-vdt5.

## Tests (Bot Tester 1; one per `run.ps1` call: `run.ps1 -Bots 1 -Seconds <n> vdtX`)

Habits from `deploy/tests/af_lib.lua` / `af5_kills.lua` and the memory notes: the bot (level 48 knight with exactly
1,626,200 exp, the first point of level 48: take back exactly what a test gave, never more, or it drops to 47; level
49 starts at 1,734,400, so the Norman rewards plus a dozen corym kills stay far below) never stays in a hunting area; places are visited within one
server tick (`AFT.visit`: teleport, act, check, back); a step-in that teleports is walked onto with `bot:move(dir)` from
the square beside it (a `teleportTo` onto it is a "recursive teleport"); kills are made from Lua next to the bot at
32312,32122,7 with `doTargetCombatHealth(bot:getId(), monster, ...)` on a creature created there, the death is
processed a moment later (each step checks the step before); the daily rule is tested with **made-up times relative
to the real `os.time()`** (never prune or write anything relative to a made-up time). `n3_lib` calls `t.done()` at
its end: put other steps before it or inside line checks.

`deploy/tests/vdt_lib.lua` (new): `KEYS` = 44051-44061; `reset(bot)` (all to -1); `snapshot(bot)` / `restore(bot,
snap)`: the items 17513, 17514, 17617, the money (`getMoney`, give back with `removeMoney` / `addMoney`), the
experience (`removeExperience(gained, false)`), the bestiary storage 61305000 + 920, the shielding skill and tries,
the weapon proficiency kv of the bot's weapon (`weapon-proficiency.<itemid>`); `forgetTracker(bot)` (the AFT one with
"Venore Daily Tasks"); `setTimes(bot, {sabotage = s, ...})` (seconds ago, relative to `os.time()`); loads `af_lib.lua`
for `visit`, `captureMessages`, `handlers`, `npcsNear`, `moveNpcs`.

| Test | Covers |
|---|---|
| `vdt1_norman` | Norman (n3_lib, in place: no monsters near him): "job"; each offer, "no" (the two "no" lines); each offer, "yes": items given (one can, kit + stone), states 1, `Questline` 1, the questlog message; "still busy" for each, the maintenance line naming central / northern / southern by setting the bits; a lost can / stone / kit given again (and not given when still carried); states set to 2 in a check: the three "paid" lines (the pathfinder one with "Bot Tester 1"), +250 exp and +250 gold each, states 3, paid times = now; the three "resting" lines; after the third: "no" -> "Don't waste my time!", "yes" -> the bonus line +250/+250; "yes" again -> the explanation (three messages); "bonus" -> W line -> "yes" -> the explanation. Everything restored |
| `vdt2_maintenance` | The can's Action (captured with `AFT.handlers`), called with the real map items as targets (`Tile(pos):getItemById(id)`) at all nine machines and at a treadmill arm: the right message per kind, the bit, the ninth sets state 2 (questlog message); the same machine twice -> the "already" line; the ground-floor treadmill 33016,32026,7 and a stone -> false; without the job / state 2 -> false; the Quest Log lines ("done" / "not yet") |
| `vdt3_pathfinder` | Scott and Frank (n3_lib in place; it heals before every line): short greetings without the job (the n3 lines); long greetings with it; Scott "no", "yes" without the stone, "yes" with it (two messages, stone taken, bit 1); Frank "(any)" ("hello there"), "no", "yes" without the kit, "yes" with it (kit taken, bit 2, state 2), "job" afterwards; short greetings again once delivered |
| `vdt4_sabotage` | The mud hole (one-tick visits: to 33029,32142,7, `bot:move(DIRECTION_NORTH)`, check, home): without the job the bot stays on 33029,32141,7; with the job and 0 kills it lands on 33029,32141,8; with 5 kills it stays; the rope out (`onUseRope` at 33029,32141,8 -> 33029,32142,7). Kills at 32312,32122,7: nothing without the job; counted with it; a summon's kill counts for its master, the summon's own death never; a corym not; the fifth sets state 2 (questlog message); never above 5; nothing at state 2/3. The five cave coryms carry the death event (`Game.getSpectators` over the cave box, `getEvents(CREATURE_EVENT_DEATH)`, as `af9_spawn_events`). Experience, bestiary, skill, proficiency restored |
| `vdt5_daily` | The 20-hour rule, each job: paid `now - 72000 + 60` -> the "resting" line; paid `now - 72001` -> the offer. The bonus: paid 71,990 s / 36,000 s / 10 s ago, none claimed -> the bonus; claimed -> the explanation; paid 72,001 / 36,000 / 10 s ago -> the explanation; one job never paid -> the explanation; the Quest Log "again in about N hours" and the Bonus mission text. All relative to the real `os.time()` |

Party credit is the Moon Hunts function itself (tested by `p3_moon_hunts`); not repeated here.

Then: a clean startup (0 warnings/errors), `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data` = 0 missing, `n3_venore` (greetings and answers unchanged for a bot without the jobs), a full `tools\mapaudit` run (the new Position literals: the machine squares show as `main:blocked`, expected; everything else `main:ok`).

## Decisions made for the owner (delegated 2026-10-04, to confirm)

- **D-VD1** The jobs repeat **20 hours after payment**, per job, and the bonus needs all three payments within 20
  hours (real Tibia: TibiaWiki spoiler, patch 9.81, Norman's line); nothing happens at the 06:00 server save. The
  brief assumed a server-save reset; the alternative (a job once per server day, `AntiBot.dayOf`-style day key from
  `globalServerSaveTime`, bonus = all three in the same server day) would contradict Norman's "in less than twenty
  hours" and lets a player do a job at 05:50 and again at 06:10. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD2** Rewards as in real Tibia: 250 experience (fixed, not times the stage) and 250 gold per job, 250/250 bonus;
  no leech, no achievement. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD3** Kills count by the Moon Hunts rule (as the brief asked; real Tibia's rule for this quest is not documented).
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD4** The mud hole takes a player into the cave only while the sabotage job runs and fewer than five are killed
  (TibiaWiki); otherwise nothing happens and nothing is said. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD5** Scott's and Frank's CipSoft greeting (with the question) only while that delivery is open; otherwise the
  short greeting kept from N3 (CipSoft's transcripts do not show whether they always ask). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD6** The can of oil is given only when the player carries none and is never taken back (one can for every
  later day); kit and stone are given if not carried and taken by Scott/Frank; lost items come back by asking Norman
  about the running job (TibiaWiki: "you can ask Norman The Foreman for another"; no line is known for it, so his
  "still busy" line goes with it). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD7** Norman's "still busy" maintenance line names the first unfinished site: CipSoft recorded only "central";
  "northern" / "southern" are swapped in. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD8** The machine messages are spelled "successfully" (TibiaWiki writes "sucessfully"), as D-AF8 fixed "und".
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD9** Two reused CipSoft lines where none is recorded: Frank's "no" line also answers "yes" without a kit;
  Norman's "Don't waste my time!" answers "no" to the bonus question. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD10** Only the nine machines TibiaWiki marks count (one saw, treadmill and crane per site, upper floor); a
  treadmill counts from any of its five squares; the ground-floor treadmills at the northern site do not.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD11** Quest Log "Venore Daily Tasks" with Sabotage, Maintenance, Pathfinder and Bonus, our own texts; a state
  "all done, report to Norman" so the engine's "Your questlog has been updated." tells the player (no invented
  message per kill/machine). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD12** A plain "yes" (no job question open) is the bonus check, as CipSoft lists it. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD13** Storages 44051-44061 in Canary's U9_80 reservation (44001-44100), where the empty `VenoreDailyTasks`
  placeholder already sits. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD14** One message of ours for oiling a machine twice (below). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD15** A taken job never expires. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-VD16** Where CipSoft's and TibiaWiki's texts differ, CipSoft's newer ones are used (sabotage yes/paid,
  maintenance yes, pathfinder yes/paid); TibiaWiki's only where CipSoft has none (Scott's and Frank's "yes" with the
  item, Norman's "bonus"). *(decided for the owner (delegated 2026-10-04), to confirm)*

## Lines written by us (to confirm)

| Where | Line |
|---|---|
| The can of oil on a machine already oiled in this job | "You already maintained this machine." |
| Norman, maintenance still busy, other sites | CipSoft's line with "northern" / "southern" instead of "central" (D-VD7) |
| Quest Log | every text in the Quest Log table above (D-VD11) |

## Findings (for the tracker)

1. **The daily rule is 20 hours, not the server save** (the brief's assumption): D-VD1.
2. **Goblin Merchant Quest missing** (TibiaWiki: Rafzan's 6 daily tasks, 5,200 exp, 1,100 gp, achievement "Task
   Manager"; recommended alongside these jobs): our Rafzan (`npc/rafzan.lua`) answers "task" with "Are you here to get
   a task or to report you finished task?" and nothing follows; his shop sells the task tools (advertisement sign
   17668, guardcatcher 17669, perfume gatherer 17670, bottle with rat urine 17671) that do nothing. Not in the N4 row
   yet: add it.
3. **Little Corym Charlatan**: corpse 17449 is the (big) corym charlatan's ("dead corym charlatan"); items.xml has
   "dead little corym charlatan" 17690-17693. Melee 0-10, TibiaWiki 0-14 (creature stats kept for now, D30). Check
   later.
4. Today the five little coryms cannot be reached at all (no script on the mud hole), so their bestiary entry (race
   920) is impossible; this build opens the cave during the job only (real Tibia).
5. TibiaWiki's Leech page: "may be a possible reward" of these jobs (unconfirmed, not built).

## Not verified

- TibiaWiki BR (Cloudflare 403): no BR places, screenshots or extra lines checked.
- CipSoft's Quest Log texts (unknown anywhere), the message type of the machine messages (white centre text assumed,
  `MESSAGE_EVENT_ADVANCE` as An Ancient Feud), the warning sign's text, what real Tibia says for oil used twice or
  without the job, whether Scott/Frank always ask in their greeting, whether Norman takes the can back, his line for
  other unfinished sites, and his line for a lost item.
- Reachability of each machine by walking (the squares next to them are walkable on the BOX maps, and it is the real
  map; no path search was run).

## Build plan (one game chat)

Before: read this file and `deploy/LION-SANCTUM-DESIGN.md`; `ListAgents` (other chats use the one local Canary);
the owner's side-project canary.exe stays apart. All edits in `server\` and copied to `deploy\server-overrides\`
(same path; `tools/copy-to-overrides.ps1` or by hand); LF line endings (check `git diff --stat`).

1. `lib/core/storages.lua`: replace `VenoreDailyTasks = {},` under `U9_80` with the block above (both copies).
2. `lib/quests/venore_daily_tasks.lua` (new) with the tables and functions under Code; every NPC line as a constant
   copied from this file (or straight from the transcripts) - no retyping. `lib/quests/quest.lua`: the `dofile` line.
3. `scripts/quests/venore_daily_tasks/`: the three scripts (oil Action, mud hole MoveEvent, kill counter + startup
   registration).
4. `lib/core/quests/catalog/056_venore_daily_tasks.lua` (new) + the line in `catalog/init.lua`.
5. NPC files: Norman's CALLBACK_MESSAGE_DEFAULT (topics 1 sabotage, 2 maintenance, 3 pathfinder, 4 after a payment,
   5 "bonus"); Scott's and Frank's CALLBACK_GREET + CALLBACK_MESSAGE_DEFAULT (+ Frank's "job"/"mission" and "(any)").
   All after `-- N3 END`.
6. `deploy/n3/venore.json`: note + the two "source" texts; `tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\venore.json`
   (expect only comment changes).
7. Checks without the server: `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
   (0 missing); optional syntax pass `tools\luacheck\luacheck.exe` on the new files; a full `tools\mapaudit` run.
8. Restart Canary with tests (`run.ps1 -Restart` once, coordinated with the other chats): startup 0 warnings/errors
   (the corym registration logs nothing).
9. `deploy/tests/vdt_lib.lua`, then `vdt1_norman` ... `vdt5_daily`, each `run.ps1 -Bots 1 -Seconds 60-90 vdtX` (one
   per call; avoid 06:00-06:10, the server save restart). Fix and repeat.
10. `n3_venore` (`run.ps1 -Bots 1 -Seconds 400 n3_venore`); compare the bot with the DB snapshot from before (players
    row, storages 44051-44061 gone back to none, items, money, bestiary).
11. Re-read the finished dialogue once with fresh eyes (the Lion Sanctum lesson: a keyword swallowed by a later step).
12. `deploy/PATCHES.md` row; `deploy/LAUNCH-PLAN.md`: N4 row (Norman done, findings 2-5), the D-VD decisions as "decided
    for the owner (delegated 2026-10-04), to confirm"; one commit with only these files (`git diff --cached --name-only`
    first).

Rough time: **4-5 hours** (code about 2 hours, five bot tests with fixes 2-3 hours).
