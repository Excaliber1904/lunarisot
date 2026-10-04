# Goblin Merchant Quest (Rafzan) - the goblin's six daily tasks in the Venore swamp

Design for one game chat (written 2026-10-04 while the owner was asleep, decisions delegated: every choice made for
the owner is marked **(D-GMn, decided for the owner (delegated 2026-10-04), to confirm)** and listed at the end).
Tracker: `deploy/LAUNCH-PLAN.md`, row "N4 Missing NPCs = missing content" (found by the Venore Daily Tasks design,
`deploy/quests/norman-the-foreman.md` finding 2). Same swamp, same habits as that design (20-hour repeat, the Moon
Hunts kill rule, the bot test habits); shape as `deploy/LION-SANCTUM-DESIGN.md`.

Real Tibia name: **Goblin Merchant Quest** (TibiaWiki; 9.80, Quest Log name "Goblin Merchant"). Rafzan, a goblin
trader on the upper floor east of Venore, gives **six tasks** (Advertisement, Perfume, Guards, Busy, Destroy, Kill);
each can be done again **20 hours after it was paid**; all six together pay **5,200 experience and 1,100 gold**;
**500 paid tasks** give the secret achievement **Task Manager**. Level 0 (35 recommended for the two cave tasks),
free accounts too, rope (and a shovel per TibiaWiki) and a mouldy cheese needed.

## Built (game content chat, 2026-10-04)

Built as designed (PATCHES row "Goblin Merchant Quest"; owner: D-GM1 and D-GM5 confirmed, the rest to confirm), with
these differences, all from the review and the tests:
- **Rafzan's quest code stands in front of his N3 block**: `tools/npc-audit/n3-apply.php` rewrites its block just
  above the FocusModule line on every run, so code placed after `-- N3 END` would swap places with it later.
- **The Quest Log never shows "Goblin Merchant" completed** (`endStorageId` = the Questline key, which stays 1), as
  real Tibia; without it the quest read "completed" once all six were paid.
- The item messages (the pond, the perfume's parts) come after the state change, so the engine's "Your questlog has
  been updated." does not replace them on the screen.
- "about 1 hour" in the Quest Log (singular).
- Tests: a summoned marsh stalker is a monster's summon (on our Optional PvP world the bot cannot hit a player's
  summon), and its master is removed only after the check; the last kill's "Your questlog has been updated." is
  checked; the test kills' corpses are removed.

## Sources

- **CipSoft transcript** (github.com/s2ward/tibia `data/npcs/text/Venore/Rafzan.txt`, fetched 2026-10-04): greeting,
  farewell, 20 topics, "task", "get", "report", all six offers and all six "yes" answers. It has no report (payment)
  line and nothing for "no", "not finished yet" or "come back later".
- **TibiaWiki EN** (MediaWiki API, 2026-10-04): "Goblin Merchant Quest" (rewards 5200 exp, 1100 gp, achievement Task
  Manager; level 0, recommended 35; premium no; log yes; 9.80), "Goblin Merchant Quest/Spoiler" (route, keywords, the
  six tasks with places and rewards, "You can repeat tasks every 20 hours", "After 500 tasks you will receive the Task
  Manager achievement", the in-game messages, the report line, transcripts; its six section titles are the mission
  names), "Rafzan" (place 129.31/125.94/6, elevator + winch + ladder, his house "upgraded as players interact"),
  "Rafzan/Transcripts" (older wording), "Task Manager" (achievement id 325, grade 1, 2 points, secret, 500 tasks),
  item pages (Advertisement Sign 17668, Guardcatcher 17669, Perfume Gatherer First/Second/Third/Final/Filled
  17670/17672/17673/17674/17675 with their look texts, Bottle with Rat Urine 17671, Trunkhammer 17676, Cracked Stone,
  Mouldy Cheese, Leech), creature pages (Adventurer: race 922, speed 53, never attacks; Angry Adventurer: 65 hp, 50
  exp, melee 0-25, "Triggered" spawn, sounds), "Venore Corym Cave", "Quest Log" (name "Goblin Merchant", one of the
  quests that never show "completed"), "Repeatable Tasks" (the six missions listed as daily, "Usually daily tasks are
  repeatable after 20 hours"), "Updates/9.80" (6 daily tasks, aimed at low levels), "Updates/9.81" ("From now on,
  you can only do the Venore daily tasks once every 20 hours."), "Updates/10.13", "10.50", "10.60" (only Rafzan's
  elevator fixed and a ladder added; no task changes). A full-text search for "Rafzan", "Goblin Merchant" and "Task
  Manager" found no other change.
- **TibiaWiki screenshots** (downloaded through the API, looked at): rat urine (white centre text "The keen noses of
  the ratmen will smell the mark of their rivals!"), rotworm ("You gather the third part of the rat perfume!", white
  centre text), adventurer hit ("Arrrgh! Not my knee!", orange monster speech), angry adventurer ("You fiend! I will
  get you, servant of evil!", orange). The sign, trunk, swamp gas and slug cave shots show no text.
- **Crystal Server** (`data-global/npc/rafzan.lua`, reference only): the same Canary file, no task code at all.
- **Not reachable / not used:** TibiaWiki BR (403 Cloudflare page tonight, see the Norman design; not retried),
  firecrawl (credits low).
- **Our data:** `server/data/items/items.xml` + the client `appearances.dat` (flags read with a small protobuf script
  in the scratch folder), `world/otservbr-npc.xml`, `world/otservbr-monster.xml`, `npc/rafzan.lua`,
  `scripts/actions/other/rafzane_elevator.lua`, `data/scripts/lib/register_achievements.lua`,
  `lib/core/storages.lua`, the map through `tools/mapaudit` (FIND, DUMPBOX, NEAR), the database (read-only SELECT).

## What the map holds (checked)

Every square below was checked on our map (`mapaudit` FIND / DUMPBOX / NEAR). No item in these places carries an
action or unique id (`logs/mapaudit-20260928-p2/map-ids.tsv`: none on the quest item ids, none around Rafzan or the
pond).

| Place | Our map |
|---|---|
| Rafzan | **33052,32095,6** (spawn radius 1, walk radius 2; TibiaWiki infobox 33055,32094,6: both inside his shop, 33050-33057 x 32092-32100, z6). `main:ok`, no protection zone, no house; no monster spawn within 12 squares on z6. Free squares next to him: 33052,32096,6; 33053,32095,6; 33052,32094,6 |
| The way up | elevator 17938/17943 at 33051,32099,7 (17942 at 33051,32099,6), winches 17940 at 33052,32099,6 and 17944 at 33052,32099,7 (`rafzane_elevator.lua`, ids 17940/17944), ladder rung 20474 at 33050,32099,7 (a `type=ladder` item: `ladder_up.lua` takes it). TibiaWiki: elevator at 129.27/125.99/7 = 33051,32099,7 (match) |
| Cracked stones (Advertisement) | **33** stones 17679 on the swamp surface (z7), x 32911-33113, y 32017-32260, e.g. 33055,32091,7; 33026,32091,7; 33032,32083,7; 33042,32055,7 (TibiaWiki's 129.18/125.55 = 33042,32055: exact); all blocked, each with a walkable square next to it; one (32975,32220,7) inside a protection zone. No 17680 (sign on a stone) anywhere on the map |
| Slug cave (Perfume 1) | open hole 17239 at **32967,32142,7** (TibiaWiki's mark 32967,32144,7); 30 slug spawns (90 s) on z8-z10, x 32910-32966, y 32100-32159 (TibiaWiki: 27-28) |
| Black swamp gas (Perfume 2) | **three** 17681: 33092,32061,7 (TibiaWiki 33096,32064); 33067,32121,7 (TibiaWiki 33065,32120); 33026,32183,7. Each stands on blocked swamp; walkable next to it: 33092,32060,7; 33066,32120,7; 33026,32184,7 |
| Rotworms (Perfume 3) | 82 rotworm spawns in the swamp box (x 32850-33200, y 31950-32300); TibiaWiki's cave 33028,32088,7 |
| Mouldy cheese (Perfume 4) | an ordinary loot/respawn item (TibiaWiki: swamp trolls, goblins, corym caves); not checked on the map |
| Adventurers (Guards) | **19** "Adventurer" spawns (90 s), all z7: 33018,32009; 33030,32010; 33079,32042; 33076,32043; 33059,32057; 33025,32062; 33048,32066; 33036,32076; 33069,32083; 32992,32133; 33025,32165; 32899,32176; 32935,32199; 32890,32205; 32855,32208; 32886,32209; 32919,32235; 32908,32242; 32924,32246 |
| Corym cave entrance (Busy, Destroy) | the house north-east of Rafzan: hand made stairs 11707 at **33071,32089,7** (TibiaWiki 129.48/125.89/7 = 33072,32089,7), trapdoor 5544 at 33072,32086,7 and rope-ladder 5542 at 33073,32086,7 (both in a protection zone). The Venore corym cave spreads over z8-z11, x 32928-33146, y 32005-32234 (116 corym charlatan, 110 skirmisher, 57 vanguard spawns) |
| The pond (Busy) | z10: **60 squares of water 622**, x 33138-33145, y 32090-32098, a jetty of grimy wooden planks at x 33136-33138, y 32092-32097 (walkable: 33137,32093,10; **33137,32094,10** = TibiaWiki 129.113/125.94/10; 33136,32094,10). The centre 33141,32094,10 is water, four squares from the jetty: the bottle must be usable from a distance |
| Junk trunks (Destroy) | **50** junk trunks 17677: 1 on z8 (33075,32074,8), 11 on z10, 38 on z11, all inside the corym caves (x 32928-33146, y 32005-32234); every one has a walkable square next to it, none in a protection zone |
| Marsh stalkers (Kill) | 72 spawns in all; **48** in the swamp box (19 on the surface z7, 9 on z9, 20 on z10), 90 s each |
| Test kill spot | 32312,32122,7 (the An Ancient Feud and Norman tests' spot: `main:ok`, no protection zone) |

Reachability by walking (the cave paths to the trunks and the pond) was not path-searched: it is the real map and
every target has a free square beside it.

## What real Tibia does (step by step) and what we have today

**Real Tibia** (CipSoft's transcript + TibiaWiki):

1. "help" or "task(s)": Rafzan asks whether you want to **get** a task or **report**. "get" lists the six, "report"
   asks which one you report. The task keyword alone works too (TibiaWiki: "you don't need to say help, tasks, get or
   report, just the mission's keyword"). Each offer ends with "Are you helping poor me?"; "yes" accepts and hands over
   the tool. All six can run at once.
2. **Advertisement** ("advertising"): three advertisement signs. Use each on a different **cracked stone** in the
   swamp ("You can only do this once per stone in a given time"). Report: 600 exp, 1 platinum coin.
3. **Perfume**: an empty **perfume gatherer**, filled in order: (1) slime of a **slain slug** (wait about 10 seconds
   after the kill), (2) **black swamp gas**, (3) a **living rotworm's fart** (about 3.85 tries on average: "Darn! It
   didn't fart!"), (4) **mouldy cheese**. Each step changes the gatherer and its look text. Bring the full one back:
   1,000 exp, 2 platinum coins. Gatherers can be bought and filled ahead (TibiaWiki's tip: one circuit of the slug
   cave for "the whole month"; a new empty one comes with each accepted task).
4. **Guards** ("guard"/"guards"): a **guardcatcher** (looks like a bow). Use it on **adventurers**: either the
   adventurer vanishes ("Arrrgh! Not my knee!") or turns into an **angry adventurer** that attacks ("You fiend! I
   will get you, servant of evil!"). After three hits the bow breaks: "Luckily the makeshift bow breaks as you hit the
   last adventurer you needed and not earlier!". Report: 600 exp, 1 platinum coin.
5. **Busy**: a **bottle with rat urine**; in the corym cave go east, down the hole and far east to a **pond** and use
   the bottle on its middle from a distance ("like you would a fishing rod"): "The keen noses of the ratmen will
   smell the mark of their rivals!". Report: 1,200 exp, 3 platinum coins.
6. **Destroy** ("destroy"/"destroyed"): a **trunkhammer**; smash three **junk trunks** in the corym caves (they become
   smashed trunks); the hammer vanishes after the third. Report: 1,200 exp, 3 platinum coins.
7. **Kill** ("kill"/"killing"): kill five **marsh stalkers**. Report: 600 exp, 1 platinum coin.
8. Every report gets the same line ("You did not too bad me guess. ..."). A task can be done again **20 hours after
   it was paid**. Lost tools are bought from Rafzan's shop. **Task Manager** after 500 tasks.

**What we have today:**
- Rafzan stands in place (33052,32095,6) with **Canary's own talk**: 14 keywords (name, goblin, human, profit, swamp,
  dwarf, help, thais, elves, job, venore, gold, ratmen, task), no greeting or farewell of his own; several lines are
  TibiaWiki's older single-message versions (e.g. "help": "easy to strong smart human" instead of CipSoft's "easy for
  strong smart human" in two messages). **He was never part of the N3 batch** (`deploy/n3/venore.json` has no Rafzan;
  he was not silent). Missing CipSoft topics: business, merchant, rich, troll, trade, get, report, the greeting and
  farewell. "task" answers "Are you here to get a task or to report you finished task?" and **nothing follows**.
- His shop (N1, CipSoft's prices) sells the five tools: advertisement sign 75, guardcatcher 200, perfume gatherer
  400, bottle with rat urine 150, trunkhammer 150. **None of them does anything**: no Lua refers to 17668-17681.
- `items.xml`: all tool items exist with TibiaWiki's weights (sign 0.15, guardcatcher 8.00, gatherer 3.50, bottle
  1.00, trunkhammer 68.00 oz); **17672-17675 share one entry**, so the three part-filled gatherers all read "It is
  filled with smelly goo" (TibiaWiki: each names the next odour); the placed sign 17680 ("advertisement sign",
  appearance: bottom, unpassable, unmovable = a sign on the stone) has **no decay**; the smashed trunk 17678 already
  decays to the junk trunk 17677 after 240 s. Appearances: sign, guardcatcher, gatherers, bottle, trunkhammer are
  usable + multiuse ("use with"); signs stack.
- Monsters: `monster/humans/adventurer.lua` (65 hp, 0 exp, non-hostile, race 922, speed 53, runHealth 65: always
  keeps away) and `angry_adventurer.lua` (65 hp, 50 exp, hostile, melee 0-25; no voices) exist; marsh stalker
  (race 914, 100 hp, 50 exp), slug (race 731, corpse 12526: 10 s, then 12533 "dead slug" with slime 300 s, 12534,
  12535), rotworm (race 26).
- Achievement **Task Manager** is registered as id **325** (`register_achievements.lua`, grade 1, 2 points, secret)
  and nothing awards it.
- `storages.lua` has the empty `Storage.Quest.U9_80.GoblinMerchant = {}` (Canary's placeholder inside U9_80's
  reserved 44001-44100).

## The tasks, step by step

Storages: `Storage.Quest.U9_80.GoblinMerchant` (below `GM.*`). Each task has a **state** (`-1` never, `1` running,
`2` all done: report to Rafzan, `3` paid: resting), a counter where it needs one and the **time it was last paid**
(`os.time()`). `COOLDOWN = 20 * 60 * 60` (72,000 s). `canTake(task)`: state `<= 0`, or state `3` and
`now - done >= COOLDOWN`. A running task never expires (**D-GM19**). Nothing happens at the 06:00 server save
(**D-GM1**). Lines: (C) CipSoft, (W) TibiaWiki, *ours* = see "Lines written by us".

### Rafzan's answers for every task (the same shape six times)

| Step | Trigger | Answer | Changes |
|---|---|---|---|
| Offer | the task's keyword, `canTake` | (C) the task's offer (below), ending "Are you helping poor me?" | topic = task number (1-6) |
| No | topic 1-6, "no" | *ours*: "No? Poor me. Maybe another time, then." | topic 0 |
| Accept | topic 1-6, "yes", still `canTake` | (C) the task's "yes" line (below) | the task's tool given (always, `player:addItem`, falls at the feet when it does not fit: engine default), counter = 0, `Questline` = 1 (if not yet), state = 1 ("Your questlog has been updated."), topic 0 |
| Not finished | the keyword, state 1 (Perfume: and no full gatherer 17675 carried) | *ours*: "Me think you not finished yet. Come back when job is done." | - |
| Paid | the keyword, state 2 (Perfume: state 1 or 2 and a full gatherer 17675 carried, which Rafzan takes) | (W) "You did not too bad me guess. Though me children will starve, I give you biggest reward, don't tell others. Only you get good reward. You are me best." | reward (below), done = now, state = 3, `Questline` refresh, `player:addAchievementProgress("Task Manager", 500)` |
| Resting | the keyword, state 3, cooldown running | *ours*: "You already helped poor me with this today. Come back tomorrow, me sure there is more to do." | - |

Keywords (whole words, `MsgContains`; checked in this order, first match wins): advertising / advertisement,
perfume, guard / guards, busy, destroy / destroyed, kill / killing (CipSoft's word, TibiaWiki's keyword and the word of
CipSoft's "report" list, **D-GM23**). "yes" with no open offer gets no answer (**D-GM21**).

### 1. Advertisement - "Goblin Advertisement" (state `Advertising` 44032, signs `AdvertisingSigns` 44033, paid `AdvertisingDone` 44034)

- Offer (C): "Me need to get well known all over the swamp. Cheapest prices, best service in whole swamp. Me need you
  to place some advertisement signs in the swamp. Are you helping poor me?"
- Yes (C): "Oh, so thankful me be! So take these three signs and place them on cracked stones you find all over the
  swamp. There they stay at least for a while before getting stolen or blown away." Gives **3 advertisement signs
  17668**.
- Use: an advertisement sign "with" a **cracked stone 17679**, state 1, signs < 3: the stone turns into **17680** (the
  sign on the stone) and starts its decay back to 17679 after **240 s** (items.xml, **D-GM10**); one sign is used up;
  signs + 1 (tracker refresh); the third sets state 2. No message (none known; the sign is seen on the stone).
- Anything else (another target, a stone that already carries a sign = 17680, no task, state 2/3): `onUse` returns
  false (the engine's "You cannot use this object.").
- Reward: **600 experience, 100 gold** (1 platinum coin).

### 2. Perfume - "Rattraction" (state `Perfume` 44035, paid `PerfumeDone` 44037; 44036 unused)

- Offer (C): { "Me mostly deal with ratmen for old stuff they collected. Nothing to make any profit, nonono. But me
  need stuff to keep alive. Ratmen are fond of perfume I invented. ...", "I need you to create more of it. Are you
  helping poor me?" }
- Yes (C): { "Oh, so thankful me be! Use this container in the correct order on the following: ...", "First, FRESH
  snail slime from a slain snail. Any snail you find will do. You will have to wait a little before its corpse will
  allow you to gather the slime. ...", "Second, add a sample black swamp gas that can be found in some remote areas of
  the swamp. ...", "Third, the fart of a rotworm. Rotworms eat the strangest things and their farts have a special
  ... odour. Use the container on a living rotworm. With some luck you catch a fart. ...", "Last, you need to use the
  container on mouldy cheese, this is what ratmen love most! You might find some in possession of goblins. If you are
  done, return the container to me." } Gives **one empty perfume gatherer 17670** (every time, TibiaWiki).
- The gatherer works **with or without the task** (the item carries the progress; TibiaWiki's tip to fill them ahead,
  **D-GM7**). Messages are white centre text (`MESSAGE_EVENT_ADVANCE`, as the screenshots):

| Gatherer | Used with | Result |
|---|---|---|
| 17670 (empty) | **dead slug 12533** (the corpse after its first 10 s) | becomes 17672; (W) "You gather the first part of the rat perfume!" |
| 17670 | dead slug 12526 (the first 10 s) | *ours*: "The slime is not ready yet. Wait a moment." (**D-GM8**) |
| 17672 | **black swamp gas 17681** | becomes 17673; (W) "You gather the second part of the rat perfume!" |
| 17673 | a living **rotworm** (monster named "rotworm", not a summon) | 26 % (one in 3.85, TibiaWiki's average, **D-GM6**): becomes 17674, (W) "You gather the third part of the rat perfume!"; otherwise (W) "Darn! It didn't fart!" (the rotworm stays) |
| 17674 | **mouldy cheese 3120** (anywhere the player can "use with": ground or backpack) | one cheese used up (**D-GM9**), becomes 17675; *ours*: "You gather the final part of the rat perfume!" |
| any | anything else, or the wrong step | false (the engine's refusal) |

  Filling the gatherer to 17675 while `Perfume == 1` sets state 2 (the questlog message tells the player to report).
- Report: Rafzan takes **one** full gatherer 17675 (state 1 or 2). Without one: "not finished".
- Reward: **1,000 experience, 200 gold** (2 platinum coins).

### 3. Guards - "Guardian Angel - Kind Of" (state `Guards` 44038, hits `GuardsHit` 44039, paid `GuardsDone` 44040)

- Offer (C): { "Me little, me weak. Me need strong guys to protect me. Sadly humans love more be adventurers than
  protecting poor goblin. Me think they think adventuring is more fun and safe. ...", "Me think when something bad
  would happen to them, that would teach them. Are you helping poor me?" }
- Yes (C): "Oh, so thankful me be! Take this bow and secretly shoot them with it. It's only little bow, won't do much
  harm. Some of them might reconsider becoming me guard." Gives **a guardcatcher 17669**.
- Use (allowed from a distance, like a bow: `allowFarUse(true)`, **D-GM5**): the guardcatcher on a monster named
  **"Adventurer"** (not a summon), state 1, hits < 3. An arrow from the player to the target (`CONST_ANI_ARROW`,
  ours). Then **one in two** (**D-GM5**):
  - success: the adventurer says (W) "Arrrgh! Not my knee!" (`TALKTYPE_MONSTER_SAY`) and is removed (its spawn brings
    it back after 90 s); hits + 1. The third hit: the guardcatcher is removed, (W) "Luckily the makeshift bow breaks
    as you hit the last adventurer you needed and not earlier!" (`MESSAGE_EVENT_ADVANCE`), state 2;
  - failure: the adventurer is removed and an **Angry Adventurer** created on its square (`Game.createMonster(...,
    false, true)`), which says (W) "You fiend! I will get you, servant of evil!" and attacks (hostile). It is removed
    after 10 minutes if still alive (`addEvent` by creature id; **D-GM5**: angry adventurers have no spawn and would
    pile up). It does not count.
- Anything else (an angry adventurer, a player, no task): false.
- Reward: **600 experience, 100 gold**.

### 4. Busy - "To Piss Off Some Rats" (state `Busy` 44041, paid `BusyDone` 44043; 44042 unused)

- Offer (C): { "Ratmen always bickering and fighting each other. Keeps them occupied from stealing me stuff and makes
  them want to buy better stuff from me than the other ratmen have. ...", "Me need you to ... place some stuff of
  hostile rat clan in rat cave to make them angry. ...", "But ratmen are STRONG and DANGEROUS!!! (Not recommended for
  levels below 35) Better not go alone when you are inexperienced. Are you helping poor me?" }
- Yes (C): "Oh, so thankful me be! Take bottle of urine, me got it from rival clan, no ask how! Sneak into their pond
  cave and use this urine on the pond." Gives **a bottle with rat urine 17671**.
- Use (from a distance: `allowFarUse(true)`; the engine checks the line of sight): the bottle "with" any **water 622**
  inside x 33138-33145, y 32090-32098, z 10 (the pond, **D-GM12**), state 1: the bottle is used up, a water splash
  on the target (`CONST_ME_WATERSPLASH`, ours), (W) "The keen noses of the ratmen will smell the mark of their
  rivals!" (`MESSAGE_EVENT_ADVANCE`, white centre text in the screenshot), state 2.
- Anything else: false.
- Reward: **1,200 experience, 300 gold** (3 platinum coins).

### 5. Destroy - "Business Opportunities" (state `Destroy` 44044, trunks `DestroyTrunks` 44045, paid `DestroyDone` 44046)

- Offer (C): { "Ratmen often make deal with poor me. Sad story short, they always make profit, me never. If stuff they
  buy is destroyed, they have to buy new stuff. I need you to destroy stuff they bought from me. ...", "But ratmen
  are STRONG and DANGEROUS!!! (Not recommended for levels below 35) Better not go alone when you are inexperienced.
  Are you helping poor me?" }
- Yes (C): "Oh, so thankful me be! Take this hammer and use it on the crates they got from me. Me sure they not yet
  unpacked it, you find it in some storage area." Gives **a trunkhammer 17676**.
- Use: the trunkhammer "with" a **junk trunk 17677**, state 1, trunks < 3: the trunk becomes a **smashed trunk 17678**
  (`item:transform` + `item:decay()`; items.xml already turns it back after 240 s), a hit effect
  (`CONST_ME_BLOCKHIT`, ours); trunks + 1 (tracker refresh); the third removes the trunkhammer (W: "After completion,
  your Trunkhammer will disappear.") and sets state 2. No message (none known, **D-GM13**).
- Anything else (a smashed trunk, no task): false.
- Reward: **1,200 experience, 300 gold**.

### 6. Kill - "Hungry Birds" (state `Kill` 44047, kills `KillCount` 44048, paid `KillDone` 44049)

- Offer (C): "Mean marsh stalkers are threatening me little shop. They are the woodpeckers of swamp! Constantly
  hacking at me precious little building. Soon me be ruined. Are you helping poor me?"
- Yes (C): "Oh, so thankful me be! You must kill five of this horrible goblin hut gnawers to teach them a lesson! CAN
  YOU HEAR ME MARSH STALKERS?! SWEET GOBLIN REVENGE IS ON ITS WAY!" No item.
- Kills: a **marsh stalker** dies (anywhere, **D-GM4**): for each player credited by
  `MoonHunts.creditedPlayers(monster)` with `Kill == 1` and kills < 5: kills + 1 (tracker refresh); the fifth sets
  state 2. A summoned or Soul Pit marsh stalker never counts (`monster:getMaster() or monster:soulPit()`, as
  `AncientFeud.onKill`). Never above 5.
- Reward: **600 experience, 100 gold**.

### The 20-hour rule

TibiaWiki's spoiler ("You can repeat tasks every 20 hours"), its Repeatable Tasks page and patch 9.81 for the swamp's
daily tasks agree, and the Venore Daily Tasks design uses the same rule (D-VD1): the payment time per task
(`os.time()`, int32 storage: fine until 2038) is compared with now. No GlobalEvent, nothing at 06:00, a restart
changes nothing (**D-GM1**).

### Task Manager

`player:addAchievementProgress("Task Manager", 500)` on every payment (`data/scripts/lib/register_achievements.lua`:
counts in the kv `achievements` / `Task Manager-progress`, awards id 325 at the 500th, then stops counting). As
TibiaWiki: "After 500 tasks" (**D-GM3**). Secret and 2 points as in our data.

## NPCs

No new NPC, no spawn change, no look change. Rafzan's file gets two things:

1. **His CipSoft talk (N3)**: Rafzan joins `deploy/n3/venore.json` (generated block `-- N3 BEGIN/END`), and
   **Canary's 14 hand-written `keywordHandler:addKeyword` lines are deleted** (n3-apply does not remove keywords
   outside its block; leaving them would answer before the N3 ones with the older texts). The "trade" line goes into
   `npcHandler:setMessage(MESSAGE_SENDTRADE, ...)` by hand (n3-apply has no trade field; other traders do it this
   way), before the N3 block. **D-GM16**.
2. **The quest** after `-- N3 END`, before `npcHandler:addModule(FocusModule...)`: a `CALLBACK_MESSAGE_DEFAULT` with the
   six task keywords, "yes" and "no" (topics 1-6). Keywords answer before `CALLBACK_MESSAGE_DEFAULT`
   (`NpcHandler:onSay`), so no N3 keyword may be a quest word: the N3 list below contains none (task, tasks, get,
   report are plain CipSoft answers and stay in N3). No line has `|PLAYERNAME|` (no `parseMessage` needed).

N3 spec entry (`"name": "Rafzan"`, texts copied from `Rafzan.txt` by script, not retyped; a line break = a new
message):

| Words | Text (C unless marked) |
|---|---|
| greet | "Hello, hello. Me peaceful, poor and honest goblin. Are you lookin' for trade or want to help me?" |
| farewell | "Bye bye. Come back with much money to trade soon." |
| business | "Me humble little trader. Making a coin now and then, just enough not to starve to death. If you hear strange noise it's not dragon but empty stomach of poor goblin trader." |
| dwarf, dwarfs (W word) | "Beardmen are nasty. Always want to kill little goblin. No trade at all. Not good, not good." |
| elves | "They are mean and cruel. Humble goblin rarely trades with them. They would rather kill poor me if not too greedy for stuff only me can get them. ..." / "Still, they rob me of it for a few spare coins and there is noooo profit for poor goblin." |
| goblin | "Most goblins so afraid of everything, that they fight everything. Me different. Me just want trade." |
| gold | "Me have seen a gold coin once or twice. ... three or four coins at once! ..." / "Perhaps you want to exchange them for some things me offer? ... tell if it's too cheap." (two messages, full text from the transcript) |
| help | "So much to do, so little help. Me poor goblin desperately needs help. Me have a few tasks me need to be done. ..." / "I can offer you all money I made if you only help me a little with stuff which is easy for strong smart human but impossible for poor, little me." |
| human, humans (W word) | "You humans are so big, strong, clever and beautiful. Me really feel little and green beside you. Must be sooo fun to be human. You surely always make profit!" |
| job | "Me job merchant is. Me trade with all kinds of things. Me not good trader though, so you get everything incredibly cheap! ..." / "You might think me mad, but please don't rip off poor goblin too much. Me has four or five wives and dozens of kids to feed!" |
| merchant | "Ah, yes, yes, merchant me be. Me is looking for help to start me business." |
| name | "Me humble name is Rafzan. Good old goblin name meaning honest, generous and nice person, I swear!" |
| profit | "To be honest to me human friend, me only heard about it, never seen one. I imagine it's something cute and cuddly." |
| ratmen | "Furry guys are strange fellows. ... for little, poor me to be made. ..." / "They build underground dens that can stretch quite far. Rumour has it the corym have strange tunnels that connect their different networks all over the world." |
| rich | "Me not rich, me only borrowed some stuff, only found some old used stuff here and there. You humans too clever for poor and honest goblin to make any profit at all. Hardly get enough to eat." |
| swamp | "Swamp is horrible. Slowly eating away at health of poor little goblin. No profit here at all. Me will die poor and desperate, probably eaten by giant mosquitoes." |
| thais | "Me heard Thais is big city with king! ... king of all humans. ..." / "Surely he makes lot of profit in his pretty city." |
| troll, trolls (plural ours) | "Trolls are stupid and mean. Sometimes they trade, sometimes not. It is all about superstitions. If they think day is with bad omen they don't trade at all. ..." / "Sometimes me lucky, but trolls offer only crap and demand so much. There is nooo profit for poor me starving goblin." |
| venore | "Humans so clever. ... Me so impressed by you strong and smart humans. ..." / "So much to learn from you. Poor goblin only sees pretty city from afar. Poor goblin too afraid to go there." |
| task, tasks (W word) | "Are you here to get a task or to report you finished task?" |
| get | "So much to be done! Me desperately need advertising. Me have to create new ratmen perfume. Me in need of guards to keep me safe when trading. ..." / "Me looking for someone to keep ratmen busy, me need hero to destroy some ratmen stuff, and me need someone to kill evil marsh stalker." |
| report | "What are you reporting about? Me advertising campaign, the perfume, recruitment of guards, keeping the ratmen busy, that you destroyed certain provisions or killing the marsh stalkers?" |
| (trade, by hand) | `MESSAGE_SENDTRADE`: "Ah, you too clever for me to make any meagre profit. Just please, please don't rob poor stupid goblin too much, you master of shrewd trading." |

(Texts shortened with "..." in this table only where the full line is above or in `Rafzan.txt`; the spec gets the
whole line.) No voices (TibiaWiki's sound list is empty). The note of `venore.json` gets: "Rafzan: CipSoft's talk;
his six tasks are the Goblin Merchant quest (deploy/quests/goblin-merchant.md)".

Every line of Rafzan, by source:

| Line | Source |
|---|---|
| greeting, farewell, business, dwarf, elves, goblin, gold, help, human, job, merchant, name, profit, ratmen, rich, swamp, thais, trade, troll, venore, task, get, report | C (N3) |
| the six offers and the six "yes" lines | C (where TibiaWiki differs, CipSoft's newer text: "than"/"safe" not "then"/"save", "thankful" not "thanky", "Sad story short", "slain snail", "ITS WAY", "getting stolen or blown away"; **D-GM15**) |
| the report line (all six) | W (the only source) |
| "no", "not finished", "resting" | ours (D-GM14) |

## Storages (44031-44050, proven free; this quest takes 44031-44049)

```lua
GoblinMerchant = { -- LunarisOT (2026-10-04): Rafzan's six tasks (data-otservbr-global/lib/quests/goblin_merchant.lua)
	Questline = 44031, -- 1 from the first task taken: the quest shows in the Quest Log (stays 1; set again = refresh)
	Advertising = 44032, -- 1 running, 2 three signs placed (report), 3 paid (rests 20 hours)
	AdvertisingSigns = 44033, -- 0-3
	AdvertisingDone = 44034, -- os.time() of the last payment
	Perfume = 44035, -- 1 running, 2 a gatherer filled while running, 3 paid
	PerfumeDone = 44037,
	Guards = 44038,
	GuardsHit = 44039, -- 0-3
	GuardsDone = 44040,
	Busy = 44041, -- 1 running, 2 the pond marked, 3 paid
	BusyDone = 44043,
	Destroy = 44044,
	DestroyTrunks = 44045, -- 0-3
	DestroyDone = 44046,
	Kill = 44047,
	KillCount = 44048, -- 0-5
	KillDone = 44049,
	-- 44036 and 44042 unused (each task owns three keys: state, counter, paid time); 44050 free
},
```

It replaces the empty `GoblinMerchant = {},` under `U9_80` (`storages.lua` line 1830; "update 9.80 - Reserved
Storages 44001 - 44100"). The range was shared out by the overnight chat: 44001-44030 Child of Destiny
(`deploy/quests/isle-of-destiny.md`), **44031-44050 Goblin Merchant**, 44051-44061 Venore Daily Tasks
(`deploy/quests/norman-the-foreman.md`), 44062-44100 free. **D-GM17**.

**Proof that 44031-44050 is free (2026-10-04):**
- `tools/storage-check.php` with `DUMP_PATHS=1`: 2,626 defined paths, **none** with a value in 44031-44050;
  `Storage.Quest.U9_80.GoblinMerchant` is an empty table. `storages.lua` in `server\` and `deploy\server-overrides\`
  are identical (`fc /b`).
- `Select-String` (not ripgrep) over all 7,983 `*.lua` under `server\`, `deploy\server-overrides\` and `deploy\tests\`
  for 44031-44050 as a whole number: 9 matches, every one the item id 44048 (spiritual horseshoe: its action's table
  and four boss loot lines, twice); no computed key (`44000 +`, `4403x +`, `440 +`).
- No map action/unique id in the range (`logs/mapaudit-20260928-p2/map-ids.tsv`, 2,626 items).
- Database: `SELECT key, COUNT(*) FROM player_storage WHERE key BETWEEN 44031 AND 44050` = **0 rows** (also 0 rows for
  the whole 44001-44100; 27 players); no kv row for "Task Manager".

## Items and creatures (ids in our data)

| Thing | Id | Notes |
|---|---|---|
| advertisement sign | 17668 | stackable, usable + multiuse, 0.15 oz; Rafzan sells it (75) |
| advertisement sign (on the stone) | 17680 | bottom, unpassable, unmovable; **items.xml: add `duration` 240 and `decayTo` 17679** (D-GM10) |
| cracked stone | 17679 | 33 on the swamp surface |
| guardcatcher | 17669 | usable + multiuse, 8.00 oz; sold (200) |
| perfume gatherer | 17670 (empty), 17672, 17673, 17674, 17675 (full) | usable + multiuse, 3.50 oz; 17670 sold (400). **items.xml: split the range 17672-17675** into four entries with TibiaWiki's look texts (**D-GM20**): 17672 "It is partly filled. The second odour you need is black swamp gas", 17673 "It is partly filled. The third odour you need is a rotworm fart", 17674 "It is partly filled. The final odour you need is that of mouldy cheese", 17675 "It is filled with smelly goo" (no full stop, as the file's other descriptions) |
| bottle with rat urine | 17671 | usable + multiuse, 1.00 oz; sold (150). One loose bottle lies on the map at 33055,32348,10 (Gardens of Night decoration, TibiaWiki mentions it) |
| trunkhammer | 17676 | usable + multiuse, 68.00 oz; sold (150) |
| junk trunk / smashed trunk | 17677 / 17678 | 17678 decays to 17677 after 240 s (already in items.xml) |
| black swamp gas | 17681 | unmovable; three on the map |
| dead slug | 12526 (10 s) -> **12533** (slime, 300 s) -> 12534 -> 12535 | the gatherer takes 12533 only (D-GM8) |
| mouldy cheese | 3120 | stackable; one used up |
| water (the pond) | 622 | 60 squares at x 33138-33145, y 32090-32098, z 10 |
| Adventurer | `monster/humans/adventurer.lua` | 65 hp, 0 exp, race 922, non-hostile, keeps away (runHealth 65), corpse 18034 |
| Angry Adventurer | `monster/humans/angry_adventurer.lua` | 65 hp, 50 exp, hostile, melee 0-25; created by a failed guardcatcher hit only |
| Marsh Stalker | `monster/birds/marsh_stalker.lua` | 100 hp, 50 exp, race 914 |
| Rotworm | `monster/vermins/rotworm.lua` | race 26; only the living creature is a target |
| Slug | `monster/vermins/slug.lua` | 255 hp, 70 exp, race 731, corpse 12526 |
| gold / platinum coin | 3031 / 3035 | `player:addMoney(n)` pays 100 as 1 platinum, 300 as 3 (Game::addMoney splits by value) |
| Task Manager | achievement 325 | grade 1, 2 points, secret (TibiaWiki achievementid 325: match) |

No new item, no new monster, no map change.

## Quest Log (`lib/core/quests/catalog/057_goblin_merchant.lua`, new)

Real Tibia shows it as **"Goblin Merchant"** (TibiaWiki's Quest Log list; one of the quests never "completed"). The
mission names are TibiaWiki's six section titles (its Repeatable Tasks page lists them as the missions). CipSoft's
texts are not known: ours (**D-GM18**), short paragraphs (`\n\n`; the 30-letter rule is for our pop-up windows, the
Quest Log wraps).

```lua
local GMS = Storage.Quest.U9_80.GoblinMerchant
local function mission(n, name, key, id)
	return { name = name, storageId = GMS[key], missionId = id, startValue = 1, endValue = 3,
		description = function(player) return GoblinMerchant.questLog(player, n) end }
end
local quest = {
	name = "Goblin Merchant",
	startStorageId = GMS.Questline,
	startStorageValue = 1,
	missions = {
		[1] = mission(1, "Goblin Advertisement", "Advertising", 57001),
		[2] = mission(2, "Rattraction", "Perfume", 57002),
		[3] = mission(3, "Guardian Angel - Kind Of", "Guards", 57003),
		[4] = mission(4, "To Piss Off Some Rats", "Busy", 57004),
		[5] = mission(5, "Business Opportunities", "Destroy", 57005),
		[6] = mission(6, "Hungry Birds", "Kill", 57006),
	},
}
return quest
```

A mission shows while its state is 1-3 and reads "(completed)" at 3 (paid); the quest itself never completes (as
real Tibia). Catalog 057 and mission ids 57001-57006 are unused (055 and 056 belong to the Child of Destiny and Venore
Daily Tasks designs; no Lua under `server\`, `deploy\server-overrides\` or `deploy\tests\` uses 570xx as an id). The
engine sends "Your questlog has been updated." on each state change; counters refresh the tracker by setting the
state again with the same value (no message), as `AncientFeud.refresh`.

| Mission, state | Text (ours) |
|---|---|
| Goblin Advertisement 1 | Rafzan wants his advertisement signs on cracked stones in the swamp around Venore. Use a sign on a cracked stone. / Signs placed: n of 3. / Lost the signs? Rafzan sells more. |
| Rattraction 1 | Fill Rafzan's perfume gatherer in this order: slime from a slain slug (wait a moment after the kill), black swamp gas from the swamp, the fart of a living rotworm (it may take a few tries) and mouldy cheese. Then bring the full gatherer to Rafzan. / one of: "Next: slug slime." / "Next: black swamp gas." / "Next: a rotworm's fart." / "Next: mouldy cheese." / "Your gatherer is full. Bring it to Rafzan." (by the furthest gatherer the player carries) / Lost the gatherer? Rafzan sells another. |
| Guardian Angel - Kind Of 1 | Use Rafzan's guardcatcher on adventurers in the swamp. Some of them get angry and attack you. / Hits: n of 3. / Lost the guardcatcher? Rafzan sells another. |
| To Piss Off Some Rats 1 | Use the bottle of rat urine on the pond deep in the corym cave north-east of Rafzan's shop: go east, down the hole and far east. You can use it from the shore. / Lost the bottle? Rafzan sells another. |
| Business Opportunities 1 | Smash three junk trunks in the corym cave north-east of Rafzan's shop with the trunkhammer. / Smashed: n of 3. / Lost the hammer? Rafzan sells another. |
| Hungry Birds 1 | Kill five marsh stalkers. / Killed: n of 5. |
| any task, 2 | Done. Tell Rafzan in his shop east of Venore. |
| any task, 3 | Rafzan paid you. / You can do it again in about N hours. (rounded up; "in less than an hour"; when the 20 hours are over: "You can do it again. Ask Rafzan.") |

## Rewards

| Task | Experience | Gold | Coins |
|---|---|---|---|
| Advertisement | 600 | 100 | 1 platinum |
| Perfume | 1,000 | 200 | 2 platinum |
| Guards | 600 | 100 | 1 platinum |
| Busy | 1,200 | 300 | 3 platinum |
| Destroy | 1,200 | 300 | 3 platinum |
| Kill | 600 | 100 | 1 platinum |
| **A day (all six)** | **5,200** | **1,100** | TibiaWiki's total |

`player:addExperience(exp, true)` (no monster source: not multiplied by the stage, as D-VD2) and
`player:addMoney(gold)` (as Norman's design and Daniel Steelsoul). Plus one step of Task Manager per payment. No item,
no leech (TibiaWiki only says it "may be a possible reward" of these tasks: not built), no Hall of Fame mark
(`HallOfFame.quests` is an explicit list; untouched). **D-GM2**.

## Code (every file in both `server\` and `deploy\server-overrides\`, same relative path)

New:
- `data-otservbr-global/lib/quests/goblin_merchant.lua`: global `GoblinMerchant` (`GM`): `STORAGE`, `COOLDOWN =
  72000`, `ITEM` (SIGN 17668, SIGN_PLACED 17680, STONE 17679, CATCHER 17669, GATHERER 17670/17672/17673/17674/17675,
  URINE 17671, HAMMER 17676, TRUNK 17677, TRUNK_SMASHED 17678, GAS 17681, SLUG_FRESH 12526, SLUG 12533, CHEESE 3120,
  WATER 622), `POND` (x 33138-33145, y 32090-32098, z 10), `TASKS` (in order: id, words, state/counter/done keys,
  need, tool to give + count, exp, gold, offer and yes lines), `FART_CHANCE = 26`, `GUARD_CHANCE = 50`,
  `ANGRY_LIFETIME = 10 * 60 * 1000`, `LINES` (every Rafzan quest line above, so NPC file and tests share one copy;
  copied from the transcripts by script), `MSG` (the item messages) and the functions `state`, `canTake`,
  `taskForMessage`, `offer`, `accept`, `pay`, `refresh`, `onSign`, `onCatcher`, `onGatherer`, `onUrine`, `onHammer`,
  `onKill` (summon/Soul Pit guard + `MoonHunts.creditedPlayers`), `questLog(player, n)`, `timeLeftText(seconds)` (if
  the Venore Daily Tasks lib is built first, the same wording; each lib keeps its own copy).
- `data-otservbr-global/scripts/quests/goblin_merchant/goblin_merchant_items.lua`: five `Action()`s, each `onUse`
  returning the lib's result (false = the engine's refusal): signs `:id(17668)`; guardcatcher `:id(17669)`
  `:allowFarUse(true)`; gatherer `:id(17670, 17672, 17673, 17674)`; bottle `:id(17671)` `:allowFarUse(true)`;
  trunkhammer `:id(17676)`. No Action registers these ids today (checked).
- `.../goblin_merchant_kills.lua`: `CreatureEvent("GoblinMerchantMarshStalkerDeath")` onDeath -> `GM.onKill`, plus a
  startup `GlobalEvent("GoblinMerchantKillsStartup")` registering it on the "marsh stalker" type
  (`Game.getMonsterTypes()`; also reaches the ones already spawned, as `ancient_feud_events.lua`); warns if the type
  is missing. Names unique.
- `data-otservbr-global/lib/core/quests/catalog/057_goblin_merchant.lua` (above).

Changed:
- `data-otservbr-global/lib/quests/quest.lua`: `dofile(DATA_DIRECTORY .. "/lib/quests/goblin_merchant.lua")`.
- `data-otservbr-global/lib/core/storages.lua`: the `GoblinMerchant` block.
- `data-otservbr-global/lib/core/quests/catalog/init.lua`: `"057_goblin_merchant", -- LunarisOT: Rafzan's six tasks`.
- `data-otservbr-global/npc/rafzan.lua`: Canary's 14 keyword lines removed, `MESSAGE_SENDTRADE`, the N3 block
  (generated), the quest callbacks after `-- N3 END`.
- `data/items/items.xml`: 17672-17675 split with their look texts; 17680 `duration` 240 + `decayTo` 17679 (re-run
  `tools/item-articles.php` check afterwards: no article change expected).
- `deploy/n3/venore.json`: the Rafzan entry and the note; `tools/npc-audit/n3-apply.php` regenerates `rafzan.lua`'s
  block and `deploy/tests/n3_venore.lua` (only Rafzan's lines should be new: check `git diff --stat`).

Unchanged: the map, spawns, monster files, the shop, Moon Hunts (only called), the elevator.

**Overlap with the Venore Daily Tasks build:** both touch `storages.lua` (the same U9_80 block), `quest.lua`,
`catalog/init.lua`, `deploy/n3/venore.json` and `deploy/tests/n3_venore.lua`: build them one after the other, not in
two chats at once.

**PATCHES.md row** (`deploy/PATCHES.md`, next to the An Ancient Feud / Venore Daily Tasks rows):
`data-otservbr-global/lib/quests/goblin_merchant.lua` (new), `scripts/quests/goblin_merchant/*.lua` (new: the five
tools, the marsh stalker kill counter), `lib/core/quests/catalog/057_goblin_merchant.lua` (new), `catalog/init.lua`,
`lib/quests/quest.lua`, `lib/core/storages.lua` (`U9_80.GoblinMerchant` 44031-44049), `npc/rafzan.lua`,
`data/items/items.xml` (perfume gatherer look texts, the placed sign's decay); `deploy/n3/venore.json`,
`deploy/tests/gm*.lua` | **Goblin Merchant Quest** (Rafzan's six daily tasks; design and sources
`deploy/quests/goblin-merchant.md`). Canary had Rafzan, his shop with the five task tools, the stones, trunks, gas and
pond on the map, but no quest: "task" led nowhere and the tools did nothing. Advertisement (three signs on cracked
stones), Perfume (gatherer: slug slime, black swamp gas, a rotworm's fart, mouldy cheese), Guards (guardcatcher on
adventurers; misses make angry adventurers), Busy (rat urine on the corym cave pond), Destroy (trunkhammer on three
junk trunks), Kill (five marsh stalkers, the Moon Hunts kill rule); 5,200 exp and 1,100 gold for all six, each again
20 hours after payment (real Tibia); achievement Task Manager after 500 tasks; Rafzan's CipSoft talk (N3) replaces
Canary's lines; CipSoft's and TibiaWiki's lines and messages; Quest Log "Goblin Merchant". Tests gm1-gm6.

## Tests (Bot Tester 1; one per `run.ps1` call: `run.ps1 -Bots 1 -Seconds <n> gmX`)

Habits from `deploy/tests/af_lib.lua` / `af5_kills.lua`, the Norman design's vdt tests and the memory notes: the bot
(level 48 knight with exactly 1,626,200 exp, the first point of level 48: take back exactly what a test gave, never
more; level 49 starts at 1,734,400, so a few rounds of 5,200 stay far below) never stays in a hunting area; places
are visited within one server tick (`AFT.visit`); item handlers are called directly (`AFT.handlers` / `t.capture` on
`goblin_merchant_items.lua`) with **real map items** as targets (`Tile(pos):getItemById(id)`), so distance and walking
are not needed; creatures for kills and targets are created next to the bot at 32312,32122,7 and removed or killed in
the same tick; chances are forced by wrapping `math.random` for the call (restore the raw value right after); the
daily rule is tested with **made-up times relative to the real `os.time()`**. `n3_lib` calls `t.done()` at its end.
Rafzan needs no moving: no monster within 12 squares (bot to 33052,32096,6 for the talk tests).

`deploy/tests/gm_lib.lua` (new): `KEYS` = 44031-44049; `reset(bot)` (all to -1); `snapshot(bot)` / `restore(bot,
snap)`: the items 17668-17676, 3120, the money (`getMoney`, back with `removeMoney`/`addMoney`), the experience
(`removeExperience(gained, false)`), the bestiary storages 61305000 + 914 (marsh stalker) and + 26 (rotworm), the
shielding skill and tries, the weapon proficiency kv of the bot's weapon, the kv `achievements` / `Task Manager-progress`
and `hasAchievement(325)`; `forgetTracker(bot)` (the AFT one with "Goblin Merchant"); `setTimes(bot, {advertising =
s, ...})` (seconds ago); `restoreMap()` (every 17680 / 17678 the test made turned back: 17679 / 17677); loads
`af_lib.lua`.

| Test | Covers |
|---|---|
| `gm1_rafzan` | Rafzan's talk (n3_lib, in place): "task", "tasks", "get" (two messages), "report"; each of the six keywords (and the variants advertisement, guards, destroyed, killing) -> the offer; "no" -> ours; the offer again, "yes" -> the "yes" line, the tool given (3 signs, gatherer, guardcatcher, bottle, hammer, nothing for kill), state 1, `Questline` 1, the questlog message; the keyword while running -> "not finished"; states set to 2 in a check (perfume: a 17675 given) -> the report line, +exp/+gold exactly per the table, state 3, paid time = now, the full gatherer taken, Task Manager progress +1 each; the keyword again -> "resting"; "yes" with no offer -> no answer. Everything restored |
| `gm2_tools` | Signs: on the real stone at 33055,32091,7 -> 17680 there, one sign gone, count 1; the same square again (17680) -> false; a second and third stone (33026,32091,7; 33032,32083,7) -> state 2 (questlog message); no task / state 2 -> false; 17680 is decaying (its duration attribute set). Trunkhammer on the real trunks 33075,32074,8, 33018,32095,11, 33020,32076,11 -> 17678, count, the third removes the hammer and sets state 2; a smashed trunk -> false. Bottle on water 622 at 33141,32094,10 -> the message, bottle gone, state 2; water outside the pond box (any 622 elsewhere, e.g. a Venore harbour square found with `mapaudit` before the test) -> false; no task -> false. `restoreMap()` at the end |
| `gm3_perfume` | 17670 on a dead slug 12526 created on a free square -> ours, unchanged; on 12533 -> 17672 + message; 17672 on the real gas at 33092,32061,7 -> 17673 + message; 17673 on a created rotworm with `math.random` forced to fail -> "Darn! It didn't fart!", forced to succeed -> 17674 + message; 17674 on a mouldy cheese in the backpack -> one cheese gone, 17675 + ours; wrong orders (17670 on gas, 17672 on cheese) -> false; all of it **without** the task (works) and with the task (the last step sets state 2); report takes the 17675. Corpses and the rotworm removed |
| `gm4_guards` | A created Adventurer with `math.random` forced to succeed -> removed, hits 1 (its speech captured with `AFT.captureSay` if it reaches monsters, else checked by the creature being gone); forced to fail -> an Angry Adventurer stands on the square (removed by the test), hits unchanged; the third success -> guardcatcher gone, the white message, state 2; on an angry adventurer / without the task -> false. The lifetime cleanup: an angry adventurer created by the handler is gone after `ANGRY_LIFETIME` (test it with a short value set in the test, restored after) |
| `gm5_kills` | Marsh stalkers created and killed at 32312,32122,7: nothing without the task; counted with it; a summon's kill counts for its master, the summon's own death never; the fifth sets state 2 (questlog message); never above 5; nothing at state 2/3. The spawned marsh stalkers carry the death event (`Game.getSpectators` around a swamp spawn, e.g. 33030,32010,7 area, `getEvents(CREATURE_EVENT_DEATH)`, as `af9_spawn_events`). Experience, bestiary, skill, proficiency restored |
| `gm6_daily` | The 20-hour rule per task: paid `now - 72000 + 60` -> "resting"; paid `now - 72001` -> the offer. Task Manager: kv progress set to 498, two payments -> `hasAchievement(325)` true after the second, a third payment does not count further; then `removeAchievement(325)` and the kv put back as it was. The Quest Log texts ("Signs placed: 2 of 3", the perfume "Next:" lines by the gatherer carried, "again in about N hours") |

Party credit is the Moon Hunts function itself (tested by `p3_moon_hunts`); not repeated.

Then: a clean startup (0 warnings/errors), `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
= 0 missing, `n3_venore` (now with Rafzan's lines; every other NPC unchanged), `n1_shops_live` for Rafzan (the trade
window still opens; the trade text is new), a full `tools\mapaudit` run (the new Position literals: the pond box
corners `main:blocked` = water, expected), `up1_item_ranges` (items.xml still loads every range).

## Decisions made for the owner (delegated 2026-10-04, to confirm)

- **D-GM1** Each task repeats **20 hours after its payment** (TibiaWiki's spoiler and Repeatable Tasks page; the
  Venore Daily Tasks rule D-VD1); nothing at the 06:00 server save. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM2** Rewards as in real Tibia (600-1,200 exp and 100-300 gold per task, 5,200 / 1,100 a day); experience fixed,
  not times the stage; no leech, no Hall of Fame mark. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM3** Task Manager after **500 paid tasks** (any of the six), with Canary's `addAchievementProgress` (kv);
  secret, as in our data. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM4** Marsh stalker kills count **anywhere** (not only the swamp) by the Moon Hunts rule; summons and Soul Pit
  creatures never. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM5** The guardcatcher hits **one time in two** (no source gives the chance), only on "Adventurer", usable from a
  distance like a bow; a miss makes an angry adventurer that is removed after 10 minutes if still alive.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM6** A rotworm farts **26 %** of the time (TibiaWiki: 3.85 tries on average). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM7** The perfume gatherer fills **with or without the task** (TibiaWiki's tip to fill them ahead); Rafzan pays
  for one full gatherer. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM8** Slug slime only from the dead slug's second stage 12533 (after its first 10 s, Rafzan's "FRESH" and "wait
  a little"); the first 10 s give our "not ready" message; later stages are refused. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM9** The cheese step uses up one mouldy cheese. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM10** A placed sign stays **240 s** on its stone, then the stone is free again (the smashed trunk's own 240 s
  in items.xml; TibiaWiki: "only once per stone in a given time"); signs only count with the task.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM11** Rafzan gives the tool on **every** accept (TibiaWiki: "another empty one each time you accept"); lost
  tools are bought from his shop (TibiaWiki), never given free; a tool that does not fit falls at the player's feet
  (engine default). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM12** The rat urine works on **any water square of the pond** (x 33138-33145, y 32090-32098, z 10), from a
  distance; the bottle is used up. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM13** The trunkhammer works on **any junk trunk** (all 50 are in the corym caves); signs, trunks and the guard
  hits give no message of ours (none known): the tracker shows the count. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM14** Three Rafzan lines and two item messages of ours where no source has one (listed below).
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM15** Where CipSoft's and TibiaWiki's texts differ, CipSoft's (newer) are used; the report line is TibiaWiki's
  (no other source). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM16** Rafzan's talk is brought to CipSoft's (N3 entry in `venore.json`): Canary's 14 older keyword lines are
  deleted; greeting, farewell, business, merchant, rich, troll, trade, get, report added; plural variants dwarfs,
  humans, tasks (TibiaWiki's words) and trolls (ours). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM17** Storages 44031-44049 (three keys per task, two unused), 44050 left free. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM18** Quest Log "Goblin Merchant" with six missions named after TibiaWiki's sections, our texts; a state "done,
  report to Rafzan" so the engine's questlog message tells the player. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM19** A taken task never expires. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM20** The perfume gatherer look texts fixed in items.xml (TibiaWiki's flavour texts). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM21** "yes" without an open offer gets no answer. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM22** Rafzan's house upgrades (TibiaWiki: a shack upgraded "as players interact", rules unknown) are not built.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-GM23** Task keywords: advertising/advertisement, perfume, guard/guards, busy, destroy/destroyed, kill/killing.
  *(decided for the owner (delegated 2026-10-04), to confirm)*

## Lines written by us (to confirm)

| Where | Line |
|---|---|
| Rafzan, "no" to an offer | "No? Poor me. Maybe another time, then." |
| Rafzan, a running task not finished | "Me think you not finished yet. Come back when job is done." |
| Rafzan, a paid task within 20 hours | "You already helped poor me with this today. Come back tomorrow, me sure there is more to do." |
| Gatherer on a slug dead for less than 10 s | "The slime is not ready yet. Wait a moment." |
| Gatherer on mouldy cheese (the fourth part) | "You gather the final part of the rat perfume!" (shaped like the three known ones) |
| Quest Log | every text in the Quest Log table above (D-GM18) |
| Effects | arrow on a guardcatcher shot, water splash on the pond, hit effect on a trunk (no source shows them) |

## Findings (for the tracker)

1. **Rafzan was never in N3**: Canary's 14 lines (some TibiaWiki's older wording, single messages), no greeting or
   farewell, and nine CipSoft topics missing (business, merchant, rich, troll, trade, get, report, greeting,
   farewell). Fixed by this build (D-GM16).
2. **items.xml: the three part-filled perfume gatherers (17672-17674) read "It is filled with smelly goo"** (one range
   entry for four items); fixed by this build (D-GM20).
3. **items.xml: the placed advertisement sign 17680 never decays**; fixed by this build (D-GM10).
4. **Task Manager (achievement 325) cannot be earned today**; this build awards it.
5. A loose **bottle with rat urine 17671** lies at 33055,32348,10 (Gardens of Night; TibiaWiki says it is seen there,
   so probably real Tibia's decoration). If players can pick it up, it is one free Busy tool per server start (150
   gold). Check in game; not changed here.
6. TibiaWiki lists a **shovel** as required; on our map the slug cave hole (32967,32142,7) is already open and no step
   needs a shovel (BR not checked).
7. Rafzan's spawn is 3 squares from TibiaWiki's spot (33052,32095,6 vs 33055,32094,6), both inside his shop: fine.
8. TibiaWiki's Leech page: "may be a possible reward" of these tasks (unconfirmed, not built).

## Not verified

- TibiaWiki BR (Cloudflare, not retried): no BR places, screenshots or extra lines.
- Real Tibia's lines for "no", "not finished", "come back later"; the fourth perfume message; any message for a
  placed sign or a smashed trunk; the guardcatcher's hit chance; whether signs, hammer and bow work without the task;
  whether the bottle is used up; how long a sign stays on its stone; CipSoft's Quest Log texts and whether the
  in-game mission names are exactly TibiaWiki's section titles; whether patch 9.81's "Venore daily tasks" also meant
  Rafzan's (TibiaWiki's spoiler says 20 hours for them anyway).
- Walking paths to every junk trunk and to the pond (no path search; every target has a free square beside it); the
  corym cave hole "east" of the entrance was not traced on the map.
- The elevator and ladder to Rafzan (scripts and items exist; not tried in game).
- The bottle at 33055,32348,10: whether it can be picked up.

## Build plan (one game chat)

Before: read this file, `deploy/quests/norman-the-foreman.md` (same swamp; build it first or after, never at the same
time: shared files) and `deploy/LION-SANCTUM-DESIGN.md`; `ListAgents` (other chats use the one local Canary); the
owner's side-project canary.exe stays apart. All edits in `server\` and copied to `deploy\server-overrides\` (same path;
`tools/copy-to-overrides.ps1` or by hand); LF line endings (check `git diff --stat`; Edit flattens mixed endings).

1. `lib/core/storages.lua`: replace `GoblinMerchant = {},` under `U9_80` with the block above (both copies).
2. `data/items/items.xml`: split 17672-17675 into four entries (names, weight 350, the four look texts); 17680 gets
   `duration` 240 and `decayTo` 17679. Both copies.
3. `lib/quests/goblin_merchant.lua` (new) with the tables and functions under Code; every Rafzan line copied from
   `Rafzan.txt` / the TibiaWiki spoiler by a small script (no retyping). `lib/quests/quest.lua`: the `dofile` line.
4. `scripts/quests/goblin_merchant/`: `goblin_merchant_items.lua` (five Actions), `goblin_merchant_kills.lua` (death
   event + startup registration).
5. `lib/core/quests/catalog/057_goblin_merchant.lua` (new) + the line in `catalog/init.lua`.
6. `deploy/n3/venore.json`: the Rafzan entry (table under NPCs) and the note; delete Canary's 14 keyword lines in
   `npc/rafzan.lua` (both copies, identical first); add `MESSAGE_SENDTRADE`; run
   `tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\venore.json --dry-run`, then without `--dry-run`
   (expect Rafzan's block and new lines in `deploy/tests/n3_venore.lua`, nothing else).
7. `npc/rafzan.lua`: the quest `CALLBACK_MESSAGE_DEFAULT` after `-- N3 END` (topics 1-6), both copies.
8. Checks without the server: `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
   (0 missing); `tools\luacheck\luacheck.exe` on the new files (optional); a full `tools\mapaudit` run.
9. Restart Canary with tests (`run.ps1 -Restart` once, coordinated with the other chats): startup 0 warnings/errors
   (the marsh stalker registration logs nothing; items.xml loads).
10. `deploy/tests/gm_lib.lua`, then `gm1_rafzan` ... `gm6_daily`, each `run.ps1 -Bots 1 -Seconds 60-90 gmX` (one per
    call; avoid 06:00-06:10, the server save restart). Fix and repeat.
11. `n3_venore` (`run.ps1 -Bots 1 -Seconds 400 n3_venore`), `n1_shops_live` (Rafzan), `up1_item_ranges`; compare the
    bot with the DB snapshot from before (players row, storages 44031-44049 back to none, items, money, bestiary, kv).
12. Re-read the finished dialogue once with fresh eyes (the Lion Sanctum lesson: a keyword swallowed by a later step;
    here: no N3 word may be a quest word).
13. `deploy/PATCHES.md` row; `deploy/LAUNCH-PLAN.md`: N4 row (Goblin Merchant done, findings 5-8), the D-GM decisions
    as "decided for the owner (delegated 2026-10-04), to confirm"; one commit with only these files
    (`git diff --cached --name-only` first).

Rough time: **5-6 hours** (N3 entry and items.xml 45 min, code about 2 hours, six bot tests with fixes 2-3 hours).
