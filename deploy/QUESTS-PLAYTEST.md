# The new quests: playtest guide

How to play each quest the game content chat built (2026-10-04) with your own character, step by step.
Designs, sources and every decision: `deploy/quests/<name>.md`. The decisions still to confirm and the lines we
wrote are listed in each design and in `deploy/LAUNCH-PLAN.md` (the D-RM, D-IoD, D-GM, D-VD and D-CS rows).

## Before you start

- **Play with a normal character, not GOD.** Staff never get kill credit and walk through quest gates.
- **GOD in a second client** helps with the shortcuts:
  - `/goto <your name>` takes GOD to you; `/c <your name>` pulls you next to GOD.
  - `/pos x, y, z` takes GOD to a square.
  - `/i <item id>[, <count>]` makes an item in GOD's backpack (hand it over or drop it at your feet).
  - `/setstorage <path>, <value>, <your name>` sets a quest step (it saves the character).
- **The Quest Log** always says what to do next.
- Each quest ends with a table of its keys for `/setstorage`: jump to any step instead of playing it all.

## 1. Ravenous Madness (Hector the Mentor, Thais)

Level 8 or more. A Tibia Tale: the Quest Log shows it under "Tibia Tales".

### Steps

1. **Hector the Mentor**, in a small camp east of Thais (32476,32286,7).
   Say `hi`, `mission` (or `quest`), `yes`.
   Below level 8 he says the cave is too dangerous.
2. **Twenty rabid wolves** in the Thais Wolf Den (cave entrance 32505,32281,7, 29 squares east of Hector).
   Ragged rabid wolves do not count. A party counts when it really shares experience.
   The Quest Log counts: "Rabid wolves slain: n of 20".
3. **Hector**: `mission`. He opens the way to the den's heart (the door at 32531,32176,9).
4. **Trollwut**, the troll in the root room behind that door (a Bane: about 2 minutes to respawn).
   You must stand in his room or den when he dies. Then the gate to his den (32529,32161,9) opens for you.
5. **The remains of Scholar Thimos** in the den (32529,32158,9): use them, you get the **maddening mushroom**.
   Lost it? Use the remains again.
   The four coloured gates there let each vocation into its alcove: the pile of bones gives the vocation's
   equipment once (knight: protection amulet; paladin: poison and burst arrows; sorcerer: field runes;
   druid: healing and cure runes; monks: the blue gate, a power ring).
6. **Hector**: `mission` (he sends you on), then **Benjamin** in the Thais post office (32349,32219,7):
   `hi`, `mushroom` (or `hector`), `yes`. He sends the mushroom to Edron: the quest is done.
- The two brass-shod chests in the den (32542,32236,8 and 32567,32157,9) give 2 health potions once every 24 hours.

### GM shortcuts

All paths start with `Storage.Quest.U13_32.RavenousMadness.`
Example: `/setstorage Storage.Quest.U13_32.RavenousMadness.Questline, 3, Yourname`

| Key | Number | What it means |
|---|---|---|
| `Questline` | 47971 | 1 mission taken, 2 twenty wolves slain, 3 Trollwut's door opens, 4 Trollwut killed, 5 mushroom found, 6 bring it to Benjamin, 7 done |
| `WolfKills` | 47972 | rabid wolves slain (0-20) |
| `TrollwutDoor` | 47973 | 1 = the door to Trollwut's room opens |
| `DenGate` | 47974 | 1 = the gate to his den opens |
| `Reward` | 47975 | 1 = the vocation reward taken |
| `ChestUpper` / `ChestLower` | 47976 / 47977 | when each chest was last opened |

## 2. Child of Destiny: the Isle of Destiny (Rookgaard)

A character **without a vocation, level 8 or 9**, in Rookgaard. (Dawnport characters choose there, Monk included.)

### Steps

1. **The Oracle**, Rookgaard academy, first floor (32104,32190,6): `hi`, `yes`, `yes`.
   You arrive on the Isle of Destiny. There is no way back to Rookgaard.
2. **The Festival of Initiates**, in this order:
   - **Neill** (32076,32027,7): the tour; he gives a training sword.
   - **Tylius** (32071,32011,7): the magic lesson and a staff.
   - **Shanoya** (32085,32011,7): her lessons.
   - **Salbra** (32097,32011,7): three chapters with runes.
   - Or say `skip tutorial` to Neill or Tylius.
   Party Skeletons wait in the four tents.
3. **The Gate of Initiates** (32107,32012,7): north once the festival is done.
   The way back south is closed after that.
   **The Destiny Seer** (a statue, 32115,32015,7): `question` helps you choose.
4. **The four masters**: Knight Hykrion (32089,31992,7), Paladin Narai (32111,31991,7),
   Sorcerer Estrella (32090,32003,7), Druid Yandur (32109,32004,7).
   Ask about the vocation, answer the quiz, say `yes`: you get the vocation and the key to your cellar.
   (Narai cheers each right answer: our four lines, as you chose them.)
5. **Your cellar** below the masters: four chests with your equipment, once.
   Knights: the **Weaponmaster** (32085,31977,8): `choice`, then `mace`, `axe` or `sword`, `yes`.
   Yandur's rune heals you to full, any time.
6. **Captain Kurt** on his ship (32097,31964,6): first take the bag from his chest (the adventurer's stone and a
   letter). Then `hi`, `passage`, a city, `yes`: you sail there, it becomes your home town,
   and the festival items vanish.
- Reaching level 10 on the Isle: three messages; still in a dungeon after a while, you are moved to the temple.

### GM shortcuts

All paths start with `Storage.Quest.U9_80.ChildOfDestiny.`

| Key | Number | What it means |
|---|---|---|
| `Questline` | 44001 | 1 on the Isle, 2 festival done, 3 vocation chosen, 4 sailed with Kurt |
| `Festival` | 44002 | 1 Neill, 2 Tylius, 3 Shanoya, 4-6 Salbra's chapters, 7 skipped |
| `Gate` | 44003 | 1 = through the gate after the festival |
| `KnightDoor` / `PaladinDoor` / `SorcererDoor` / `DruidDoor` | 44010-44013 | 1 = that cellar's door opens |
| `Weapon` | 44014 | 1 = the Weaponmaster's weapon taken |
| `StoneChest` | 44015 | 1 = Kurt's chest opened |
| `Chests` | 44009 | which cellar chests were opened (bits) |

## 3. Goblin Merchant (Rafzan, east of Venore)

Any level (35 recommended for the two cave tasks). Six tasks; each can be done again 20 hours after Rafzan paid it.

### Steps

- **Rafzan**, upper floor of his shop east of Venore (33052,32095,6; the elevator or the ladder).
  `hi`, then a task's word, `yes`. `task`, `get` and `report` list them. All six can run at once.
- **Advertising** (3 signs): use a sign on three different **cracked stones** in the swamp
  (e.g. 33055,32091,7). A sign stays on its stone about 4 minutes.
- **Perfume** (a gatherer): use it on a **slain slug** (wait about 10 seconds after the kill),
  then on **black swamp gas** (33092,32061,7), then on a **living rotworm** (it may take a few tries:
  "Darn! It didn't fart!"), then on **mouldy cheese**. Bring the full gatherer.
- **Guards** (the guardcatcher, used from a distance like a bow): hit three **adventurers** in the swamp.
  One time in two the adventurer gives up ("Arrrgh! Not my knee!"); otherwise it turns angry and attacks.
- **Busy** (rat urine): in the corym cave north-east of the shop, go east, down the hole and far east to the pond;
  use the bottle on the water from the shore.
- **Destroy** (the trunkhammer): smash three **junk trunks** in the corym caves.
- **Kill**: five **marsh stalkers**.
- Back at Rafzan, the task's word again: "You did not too bad me guess. ..." and the pay
  (5,200 experience and 1,100 gold for all six). 500 paid tasks: achievement **Task Manager**.
- Lost a tool? Rafzan sells them all.

### GM shortcuts

All paths start with `Storage.Quest.U9_80.GoblinMerchant.`
Each task: `<Task>` = 1 running, 2 done (report), 3 paid; `<Task>Done` = when it was paid (set -1 to take it again now).

| Task | State / counter / paid | Numbers |
|---|---|---|
| (the quest) | `Questline` (1 = shows in the Quest Log) | 44031 |
| Advertisement | `Advertising` / `AdvertisingSigns` (0-3) / `AdvertisingDone` | 44032 / 44033 / 44034 |
| Perfume | `Perfume` / - / `PerfumeDone` | 44035 / - / 44037 |
| Guards | `Guards` / `GuardsHit` (0-3) / `GuardsDone` | 44038 / 44039 / 44040 |
| Busy | `Busy` / - / `BusyDone` | 44041 / - / 44043 |
| Destroy | `Destroy` / `DestroyTrunks` (0-3) / `DestroyDone` | 44044 / 44045 / 44046 |
| Kill | `Kill` / `KillCount` (0-5) / `KillDone` | 44047 / 44048 / 44049 |

## 4. Venore Daily Tasks (Norman the Foreman, the Venore swamp)

Any level (15 recommended), a rope. Three jobs; each can be done again 20 hours after Norman paid it.

### Steps

- **Norman the Foreman**, central production site, upper floor (33016,32100,6; leave Venore by the eastern exit).
  `hi`, `job`, then `sabotage`, `maintenance` or `pathfinder` and `yes`. All three can run at once.
- **Sabotage**: in the southern production site's north-eastern building go down the hole (33029,32140,6), then
  step on the mud one square south of the rope spot (33029,32141,7): it takes you into the corym cave (only during
  the job). Kill five **little corym charlatans**; rope out.
- **Maintenance** (a can of oil): use it on the saw, the wooden treadmill and the crane of each production site
  (north, centre, south; upper floors), nine machines:
  "You successfully maintained the saw. It's humming smoothly again." and so on.
- **Pathfinder**: bring the **grind stone** to **Scott the Scout** on the northern shore (33039,32001,7) and the
  **pathfinder kit** to **Frank the Plank** east of the southern site (33046,32137,7): each asks in his greeting;
  say `yes`.
- Back at Norman, the job's word: 250 experience and 250 gold, then he asks about the bonus.
  `yes`: if all three were paid within 20 hours, 250 experience and 250 gold more.
- Lost the can, the stone or the kit? Ask Norman about the running job.

### GM shortcuts

All paths start with `Storage.Quest.U9_80.VenoreDailyTasks.`
Each job: 1 running, 2 done (report), 3 paid; `<Job>Done` = when it was paid (set -1 to take it again now).

| Key | Number | What it means |
|---|---|---|
| `Questline` | 44051 | 1 = the quest shows in the Quest Log |
| `Sabotage` / `SabotageKills` / `SabotageDone` | 44052 / 44053 / 44054 | state / coryms killed (0-5) / paid time |
| `Maintenance` / `MaintenanceMachines` / `MaintenanceDone` | 44055 / 44056 / 44057 | state / machines (bits, 511 = all nine) / paid time |
| `Pathfinder` / `PathfinderDelivered` / `PathfinderDone` | 44058 / 44059 / 44060 | state / delivered (1 Scott, 2 Frank, 3 both) / paid time |
| `BonusClaimed` | 44061 | when the last bonus was paid |

## 5. The Curse Spreads (Grimvale Quest: Edron and Cormaya)

The mission after An Ancient Feud's start (either can come first). The five leaders are strong: a team helps,
but each leader is fought alone. Played again after your playtest of 2026-10-14 (playtest chat A, A1-A4): the NPCs
answer in parts 2 s apart, the words to say next are blue (CipSoft's where TibiaWiki records them, ours elsewhere,
listed in `curse_spreads.lua` for you to confirm), and "Your questlog has been updated." comes after the NPC's line.
Play it with the Lunaris Client.

### Steps

1. **Daniel Steelsoul**, Edron castle (33192,31796,7): `hi`, `curse` (or `moon`, `were`), `yes`.
2. **Milos**, the academy's north-west tower, four floors up (33259,31826,3): `curse` (or `moon`, `werewolf`). He asks
   for his old notes. **Maeryn** (Edron) answers `spread` as well.
3. **The notes**: a bookcase of the central tower four floors up gives the gold parchment; one three floors up the
   silver one, then the shadow bite one; the box in the south tower's cellar by Puffels (33269,31844,8) the hastily
   scribbled note. **Milos**: `notes` (with all four, `curse` gives the same answer). He gives crimson nightshade blossoms
   and a stone tablet, and he keeps no note: they stay with you (D-CS8).
4. **The ingredients**:
   - gold and silver nuggets: a pick on the veins in the Corym mines under the Venore swamp
     (gold 33051,32084,12; silver 33039,32036,13), then grind them at the wooden grinder two floors below Milos
     (33259,31826,5);
   - shadow bite berries: any of the four plants: three in Edron's lycanthrope cave (for example 33070,31924,9), one in
     the Earth Elemental cave (33156,31715,9).
   The Quest Log's brewing step lists each ingredient as added.
   **Brew** on the north weird machine in Sinclair's lab (33268,31830,2), in this order: the blossoms, silver dust,
   gold dust, the berries ("... The cure is complete!").
5. **Daniel**: `potion`. Then **Yoem** in Cormaya village (33304,31965,7): `curse` (or `lycanthropy`, `were`).
6. **The Moonshadow Temple** (the Grimvale dungeon, five levers at 33446-33450,31573,11): each lever moves its
   column's white tile one row south (from the bottom back to the top). Form a **V**: the two outer white tiles on
   the top row, the next two on the second row, the middle one on the third row. Then pull any lever: "*click*".
7. **The Last Sanctum**: the mystic flame in the tunnels east of Cormaya (33399,32025,9) now lets you in. Down the
   ramp (33352,32093,9) to the **basin room**: "The clean water changes ...". **Yoem**: `curse`;
   **Milos**: `curse`. He gives the golden symbol of Suon.
8. **The three totems**: stand at most two squares from the dark stone totem and use the golden symbol of Suon (from
   the backpack: it needs no target) at Krailos (33675,31627,7), Banuta (the southernmost building, 32809,32583,7) and
   Vengoth (west of the castle gate, 32949,31489,6). The stone tablet, used within four squares of a totem, says
   "This location is the source of a ley line."
9. **The basin room** again: "The water ... stays fresh and clean now". **Yoem**: `curse`; **Daniel**: `curse`.
10. **The five alpha leaders**, each through its slab, alone, once every 20 hours: Bloodback (33167,31977,8),
    Darkfang (33055,31910,9) and Sharpclaw (33128,31971,9) in Edron's cave; Shadowpelt (33402,32097,9) and
    Black Vixen (33442,32051,9) in the Last Sanctum.
11. **Daniel**: `curse`. The **foxtail amulet** and the achievement **Over the Moon**; the death portals now link
    Edron's cave with the Last Sanctum.

### GM shortcuts

All paths start with `Storage.Quest.U10_80.GrimvaleQuest.`

| Key | Number | What it means |
|---|---|---|
| `Started` | 45163 | 1 = the Grimvale Quest shows in the Quest Log |
| `CurseSpreads.Questline` | 45164 | the step: 1 Milos, 2 the notes, 3 the brew, 4 Yoem, 5 the Last Sanctum, 6 tainted water seen, 7 ask Milos, 8 the totems, 9 the water clean, 10 tell Daniel, 11 the leaders, 12 done |
| `CurseSpreads.Distillate` | 45165 | ingredients in the machine (0-3) |
| `CurseSpreads.Ritual` | 45166 | 1 = the Moonshadow riddle solved (the flame lets you pass) |
| `CurseSpreads.Totems` | 45167 | bits: 1 Krailos, 2 Banuta, 4 Vengoth |
| `CurseSpreads.Alphas` | 45168 | bits: 1 Bloodback, 2 Darkfang, 4 Sharpclaw, 8 Shadowpelt, 16 Black Vixen |

## 6. Captain Iglues Treasure Quest (Rookgaard, below the poison spider tower)

A Rookgaard quest checked by the Q0 chat (2026-10-05; truth sheet `deploy/quests/truth/captain-iglues-treasure.md`).
Level 5 or more recommended, a rope, an antidote helps. No Quest Log entry (as in real Tibia).

### Steps

1. **The poison spider tower** in northern Rookgaard (32058,32091,7). Go down one floor, then through holes and
   stairs down to floor 13 (TibiaWiki's spoiler shows the way; poison gas on one floor).
2. **The chest room** (around 32038,32121,13): two Skeletons guard it.
   The left chest holds 12 salmon and the letter "Treasure of Captain Iglue": anyone can take them, and they come
   back after the server save.
   The right chest: "You have found 2 salmons."; open it again: "The chest is empty."
3. **Amber**, Rookgaard Academy (32104,32180,8): `hi`, `orcs`, `prisoner`, `yes` ('mok'), `language`, `no`
   ('burp'), `food`, `salmon`, `yes`: "Thank you. Orcs call arrows 'pixo'." She takes one salmon.
   Without salmon she says "You don't have any salmon!".

### GM shortcuts

- `/pos 32035, 32121, 13` takes GOD to the chest room; `/c <your name>` pulls your character there.
- `/i 3579, 2` makes 2 salmon for Amber.
- The quest chest is once per character (it remembers it in the character's quest data): a second try needs another
  character.

## 7. In Service of Yalahar (Edron, Liberty Bay, Yalahar)

Checked and fixed by the P0-E and P0-E2 chats (2026-10-05; truth sheet
`deploy/quests/truth/in-service-of-yalahar.md`). Premium,
level 80 or more (100+ for the last fight, a team). You need the Explorer Society joined, and for mission 5 the Ice
Islands far enough to reach Nibelor. Try it twice: once Palimuth's way, once Azerus' way.

### Steps

1. **Wyrdin** in the Edron academy: `hi`, `mission`. Sail to Yalahar (Captain Maximilian in Liberty Bay, `passage`).
2. **Timothy** (32787,31226,7): `research notes` gives the notes at once. Back to Wyrdin: `mission`, `yes`, 500 gold.
3. **Palimuth** at the city centre's entrance (32801,31223,7): `hi`, `job`, `mission`, `yes`, `mission`. Use a
   crowbar on the four sewer controls, then `mission`, `yes`.
4. **The seven gate guards**: `report` to each, **in any order** (it used to force one order). Then Palimuth
   `mission`, `yes`.
5. **Missions 3 to 8**: ask Azerus (the "Yalahari" behind Palimuth) and Palimuth for `mission` each time; their notes
   chests now give the two books in a bag. Choose a side per mission: burn the formulas in the oven (Palimuth) or say
   `yes` to Azerus; Mr. West: reach him without killing any of his men (he is relieved you chose to talk: Palimuth's
   way) or kill at least one of them in the Trade Quarter on the way, a smuggler, bandit, gang member or gladiator (he
   greets you "Murderer!": Azerus' way); `cattle` or `warbeasts` to Tamerin; the charged
   ghost charm to Palimuth or Azerus; Maritima's `quara` or the three quara leaders; the food or weapon crystal on the
   factory machine.
6. **Mission 9**: `mission` to the side you choose, `yes`. Check the achievement: every mission one way gives
   "Follower of Palimuth" or "Follower of Azerus", a mix gives "Turncoat".
7. **Mission 10**: the final battle, then Palimuth `mission`, whichever side you took (no source gives Azerus a
   reward): the outfit and one chest of the treasure
   room (four chests, the fourth for monks). Later, with a vampiric crest: Palimuth `addon`, `yes` takes the crest and
   gives your side's addon ("Yalahari of Wisdom" or "Yalahari of Power").
8. **Talk to them**: Palimuth, Azerus, Timothy, Karith, Wyrdin and Maritima now answer CipSoft's other topics too
   (`yalahar`, `yalahari`, the quarters, `azerus`, `vampire`, `name`, ...). After the last fight the Yalahari is
   Tirak: `name`, `farewell`.

### GM shortcuts

All paths start with `Storage.Quest.U8_4.InServiceOfYalahar.`
Example: `/setstorage Storage.Quest.U8_4.InServiceOfYalahar.Questline, 48, Yourname`

| Key | Number | What it means |
|---|---|---|
| `Questline` | 41951 | 5 mission 1, 7 mission 2 (the guards), 16 mission 3, 22/27/34/39/43/48 missions 3-8 done, 50 a side chosen, 51 mission 10, 53 the treasure room, 54 a chest taken |
| `Mission01` ... `Mission10` | 41952 ... 41961 | the Quest Log's missions |
| `GoodSide` / `BadSide` | 41971 / 41970 | missions done Palimuth's / Azerus' way (-1 none) |
| `SideDecision` | 41981 | 1 Palimuth, 2 Azerus |
| `MrWestDoor` | 41972 | 2 = one of Mr. West's men killed on mission 4 (Questline 24): his "Murderer!" greeting |

The guards' reports are kept apart (one per guard): a fresh character is the easiest way to replay mission 2.

## 8. The Ancient Tombs (Ankrahmun)

Checked and fixed by the P0-E and P0-E2 chats (2026-10-05; truth sheet
`deploy/quests/truth/the-ancient-tombs.md`). Premium,
level 75 or more (120+ and a team recommended), scarab coins (one per tomb visit), a shovel. TibiaWiki's spoiler
shows each tomb's way.

### Steps

1. **Each tomb**: dig in, go down to the mystic flame, stand on it and put a scarab coin on the coal basin.
2. **The riddles**: Thalas: all eight levers on at the same time (anyone; about 4 minutes), then the poison stone tile
   and, still poisoned and within 5 minutes, `hi` to the Cobra (another poison, a spider's, no longer counts).
   Dipthrah: all eleven levers facing right (shared, any order; they fall back 20 minutes after the last pull), then
   walk through the doors whose signs show the poem's words, south to north: endless, pale-faced, deceased, unholy,
   doomed, righteous, sharpened, mortal (the other doors' signs have other words; a wrong door starts it over).
   Vashresamun: the instruments in order. Morguthis: every blue flame once (mind the deathslicers). Omruc: the
   invisible maze (a wall square refuses the step, "Sorry, not possible.", and anything thrown on it). Rahemos: the
   carrot under one of three hats (a wrong hat costs 200 hit points); the carrot opens his door for you for good.
3. **Each pharaoh** drops his pass item every time. Step into the forcefield in his room **with it**: you land in his
   own treasure room (it used to be another pharaoh's), and his sarcophagus gives his piece once: "You have found a
   helmet adornment." and so on, then "Your questlog has been updated.". Without the item the forcefield takes you
   out. Omruc's treasure room now lets you out at his own tomb's entrance, as the other six do.
4. **Ashmunrah's tomb**: every player pulls all six switches once (they no longer lock the next player out), the
   teleport to the treasure room, then put **the seven helmet pieces** on the small stone table: the Helmet of the
   Ancients. A small ruby used on it, or the helmet used on a small ruby: enchanted for 30 minutes and the achievement
   Hidden Powers (once).
5. **Check**: the Quest Log shows each pharaoh's mission done only after his piece; a team's second player can pass
   Dipthrah's and Ashmunrah's levers right after the first.

### GM shortcuts

All paths start with `Storage.Quest.U7_4.TheAncientTombs.`

| Key | Number | What it means |
|---|---|---|
| `DefaultStart` | 40401 | 1 = the quest started (any coal basin) |
| `OmrucsTreasure` ... `RahemosTreasure` | 40411 ... 40417 | each pharaoh's mission (done: 2; Dipthrah's and Vashresamun's: 3) |
| `AshmunrahSwitchesGlobalStorage` | 40420 | Ashmunrah's switches this character pulled (63 = all six) |
| the sarcophagi | 50949 ... 50955 | 1 = that piece taken (Vashresamun 50949, Mahrdis 50950, Thalas 50951, Dipthrah 50952, Omruc 50953, Morguthis 50954, Rahemos 50955) |
| `Diprath_sign1` ... `Diprath_sign8` | 40421 ... 40428 | Dipthrah's riddle: the walls passed by their right door (1 each; a wrong door clears them) |
| `RahemosHatsDoor` | 40447 | 1 = Rahemos' door opens for this character (the carrot) |

`/i 3042, 8` makes eight scarab coins; `/i 3228` ... `/i 3222` the pieces, to try the table alone.

## 9. Small fixes to look at (P0-E)

- **Quest chests** say it as CipSoft does: "You have found a bag." / "You have found an amulet of loss." Without
  capacity: "You have found a backpack. Weighing 30999.00 oz it is too heavy."; without room: "..., but you have no
  room to take it."; a looted chest: "The chest is empty." (also without capacity).
- **Koshei the Deathless**: Darashia's library, the bookcase at 33219,32401,5 gives a bag with "Famous Inhabitants of
  Darashia" Pages 1-3, once.
- **Elemental Spheres**: the forcefields at the hallway ends and the middle room's corners take you out below the
  academy (33265,31838,10).
- **Two helmets**: the stoic iks casque and the enchanted werewolf helmet go on the head.

## 10. More fixes to look at (P0-E2)

- **The Quest Log** (every quest): a finished mission stays in the list as "Name (completed)" with its last text, as in
  Tibia (they used to vanish, so many quests showed only the current step). Killing in the Name of..., Tibia Tales,
  Factions and the other questlines Tibia never marks completed stay without the mark. Best seen in the Standard
  Client on a character with finished quests.
- **The Postman Missions, mission 7** (Kevin): the six post officers measure you **in any order**: Chrystal (Edron),
  Liane (Carlin), Lokur (Kazordoon, who sends you to Kroox), Benjamin (Thais), Dove (Venore), Olrik (Ab'Dendriel,
  after his dice). The Quest Log counts them; Kevin takes the report once all six are in. Ninos (Issavi) is not one.
- **Lion's Rock**: a gem used anywhere else no longer sets the quest back; only a gem in the Lion's Rock sockets
  counts.
- **Zoltan's award** (Mage/Summoner headgear): the mission stays in the Quest Log as "You got the Headgear Addon!".
- **The Pale Count** (the raid under Drefia): at yellow health he says "Dare to follow me to my Sanctuary below and you
  shall DIE!" and comes back at full health in front of the mirror below. `/raid drefia.the-pale-count` starts it.
- **Omrafir** (Roshamuul Prison): at half health, once a Flame of Omrafir dies, he bursts into nine Hellfire
  Fighters and reforms when they are dead, at most three times.
- **The Slippery Northern Pike** (Quirefang): now and then (5%) a dying Northern Pike leaves one behind; it drops a
  northern pike 1 in 10.
- **Death Priest Shargon** (Dark Trails, the lever for five players): a field, wall or bomb on his floor (Magic Wall,
  Wild Growth, any field rune) or a Sudden Death rune cast in his room makes him vanish into 20-30 Death Reapers.
  He summons Lesser Death Minions only; left alive they grow Greater, then Superior (30 seconds each), and a
  Superior one heals him 60,000 ("Shargon absorbs necromantic energy to regenerate!"). The fight starts with him
  alone.
- **Depots**: 15,000 items (they stopped at 2,000 before). At the limit a depot takes nothing more and still lets
  you take items out.
- **The clock and levels**: the Tibian time no longer falls behind (night-time things start on time), and dropping
  from level 9 to 8 takes back exactly what the level gave.

## 11. Dawnport: the Dawnport Quest and leaving the island (P0-A2)

Checked by quest lane 1 (2026-10-05; truth sheet `deploy/quests/truth/dawnport-quest.md`). New LunarisOT characters
start in a city, so a test character is brought to Dawnport by GOD (a "Start on Dawnport" choice is planned).

### Getting there

1. Make a character on the website (it starts at level 8 in a city). Log it in, and GOD in a second client.
2. GOD: `/goto <name>`, stand in front of the character and say `/attr vocation, 0` (no vocation) and
   `/attr town, 1` (Dawnport). Then `/pos 32075, 31899, 5` and `/c <name>`: the character stands in the outpost.
3. A step on 32075,31898,5 starts the Quest Log entry "Dawnport" ("Welcome to Dawnport!").

### The quest (Mr Morris, the outpost's top floor, 32071,31897,4)

1. `hi`, `mission`, `fetch`, `kill`. Each errand: its word, then `yes`. 50 gold each, 350 in all.
2. **Amulet:** a shovel on the beach square 32089,31937,7 (south-east of the outpost) a few times: "You have found an
   ancient amulet. ...". Back: `amulet` (two messages). Asked again: "Yes, the engravings ...".
3. **Log book:** the trolls' chest at 32059,31800,10 (the troll cave, north). Back: `log book`. A torn log book from
   anywhere else: "Hm, not readable at all. ...".
4. **Herbs:** use the glowing bush at 32028,31882,7 (west): "You harvested some of the herb's flower buds. Bring them
   to Morris for a reward." Back: `herb`.
5. **Dorm key:** ask the others about the `key` (Inigo names Woblin). Woblin (cave at 31987,31883,8): `key` or
   `precious`, `reward`. Fish in his pond with a worm until Old Nasty bites ("With a giant splash ..."). Woblin:
   `old nasty`, `yes`: the key 0010. It opens the dormitory at 32067,31896,3; its drawers hold a second key. Mr
   Morris: `key`, `yes`: he takes every key you carry (drop one first to keep it).
6. **Kill tasks:** kill 20 mountain trolls, 20 muglex clan footmen, 20 minotaur bruisers: each task starts with the
   first kill (no need to ask him), the Quest Log counts. Report with `trolls`, `goblins`, `minotaur`.
7. **Look at:** his troll and minotaur offers are ours (the owner's list of lines to confirm).

### Leaving Dawnport

1. **The pedestals** (z5: north druid, east knight, south sorcerer, west paladin; z4 west: monk): step on one from
   its floor arrow: the vocation's gear and, once per vocation, its supplies (the monk gets no meat).
2. **Oressa** (temple, 32064,31892,6): below level 8 she heals (up to 65 health) and explains; at level 8: `knight`
   (or another vocation), `yes`: "SO BE IT. ... Go through the second door from the right. ...". `choose` walks you
   through her advice (`distance` / `close`, `bow` / `magic`, `heal` / `death`). `monk` sends you to Ambassador Manop.
3. **The door and the chest** behind her: the vocation's bag with the adventurer's stone and Rotem's parchment, once.
   Then north, left to the harbour.
4. **Captain Dreadnought** (32031,31872,6): `hi`, `yes`, `yes` (she recommends Venore), `yes`: "Cast off! ...". With
   training gear left she takes it first ("Hey! We need that equipment here! ..."); with more than 500 gold in hand
   she refuses ("By tempest! ..."). `no`, `no`: the cities and old Charos' six free trips.
5. **The bankers** (Plunderpurse 32071,31882,5; Wentworth 32062,31881,6): up to level 8 the bank holds 1,000 gold, from
   level 9 2,000.
6. Inigo (32070,31900,5) at level 10 or more: `rookgaard`: "So you heard of it. ...".

### GM shortcuts

- `/setstorage Storage.Quest.U10_55.Dawnport.TheDormKey, 2, <name>` (and `TheLostAmulet`, `TheStolenLogBook`,
  `TheRareHerb`; the kill tasks `MorriskTroll`/`MorrisTrollCount`, `MorrisGoblin`/`MorrisGoblinCount`,
  `MorrisMinos`/`MorrisMinosCount`, e.g. the count to 20) jumps to a step; -1 starts it again.
- `/setstorage Storage.Dawnport.DoorVocation, -1, <name>` lets Oressa offer the choice again.
- `/i 3457` a shovel, `/i 3483` a fishing rod, `/i 3492, 5` worms.

## 12. The Way of the Monk: the Three-Fold Path (P0-B)

Checked by quest lane 2 (2026-10-06; truth sheet `deploy/quests/truth/the-way-of-the-monk.md`). Every vocation can
walk it; a monk starts on Dawnport with Ambassador Manop, everyone else with Enpa-Deia Pema in the Blue Valley. The ten
shrines ask for levels 6 to 275: raise a test character with GOD (`/addskill <name>, level, <amount>`) or jump with the
shortcuts below.

### As a monk (from Dawnport)

1. A Dawnport character on the monk pedestal (z4 west; section 11) becomes a monk. Ambassador Manop (32057,31898,4):
   `hi`, `invitation`, `yes`: the Quest Log entry "The Way of the Monk".
2. **A Dawnport shrine** (one of four, e.g. 32046,31861,5): "You honour the ways of the Merudri at the shrine of
   Darkness." and 50 experience; the same shrine again refuses.
3. At level 8, Manop: `hi` (he now greets you as a seeker), `seeker` (three lines), `yes`: you stand in the Blue Valley,
   your town is Thais, and you carry the monk's first set (harmony amulet, jo staff, plain monk robe, leather legs,
   leather boots; into the backpack when a slot is taken).
4. **Enpa-Deia Pema** (33603,31468,7): `hi`, `pilgrimage`: the shrine you have embraced and the way to the next one.
   `healing` when hurt: up to 65 health and harmful conditions cured. `equipment`: her trade window.
5. **The ten shrines**, in this order and each from its level (use the shrine; it glows for 30 seconds):

   | Shrine | Level | Where |
   |---|---:|---|
   | Guidance | 6 | the Thais peninsula, 32454,32292,7 (the valley's guardian statues take you near Thais) |
   | Tranquility | 20 | south of Thais, 32323,32380,6 |
   | Respect | 30 | Tyrsung, 32410,31272,3: from the snow at 32414,31280,6 a step west and north, levitate up facing north; a step north, levitate up north; a step west, levitate up north; then north to the shrine |
   | Legacy | 40 | Ab'Dendriel, near the castle of Elvenbane, 32610,31634,7 |
   | Empathy | 50 | the Maze of the Lost Souls, 32532,31569,13 |
   | Harmony | 70 | the jungle near Port Hope, behind the waterfall, 32966,32649,8 |
   | Power | 100 | the Pits of Inferno, 32890,32352,15 |
   | Knowledge | 110 | Zao, below the Corruption Hole, 33369,31155,8 |
   | Serenity | 150 | the Barkless trial grounds below Ab'Dendriel, 32778,31525,9 (its door opens only after the Barkless purification, Cults of Tibia) |
   | Eternity | 275 | the Kilmaresh mountains, 33842,31622,3: from 33843,31625,4 two steps north, then levitate up facing west |

   Each says "You honour the ways of the Merudri at the shrine of ..." and gives its experience (847,800 in all); a
   monk also gets an item or a spell, and +1 basic attack at Respect, Legacy, Empathy, Harmony and Power. Out of order
   or below the level: "The Three-Fold Path dictates the order ...".
6. **Eternity**: the achievement Hope of the Merudri and the title Pensive Wanderer; the Quest Log says to go back to
   Pema. Pema: `pilgrimage`: "You are a monk of the Merudri, enlightened and beyond the Three-Fold Path. ...": the
   mission is completed and the Wheel of Destiny has its 10 points.

### As any other vocation

1. Pema: `hi`, `pilgrimage`: "Every warrior monk is taking on the Three-Fold Path at least once. ..." starts the path;
   asked again she adds the way to Guidance.
2. The same ten shrines: the experience, the achievement and the title (no monk items, spells or attack bonus). The
   report to Pema: "You have honoured our legacy and the ways of our ancestors. ..." and the 10 Wheel of Destiny points.

### Getting there and back

- The **enchanted guarded crystal sphere** in Thais' Adventurers' Guild (32203,32303,6) takes you to the Blue Valley; a
  **guarded crystal sphere** in the valley takes you back to where you came from.

### Look at

- Pema's way to shrines 3-10, her healing line and the four Quest Log texts are ours (the owner's list of lines to
  confirm).

### GM shortcuts

All paths start with `Storage.Quest.U14_15.TheWayOfTheMonk.`

| Key | Number | What it means |
|---|---|---|
| `QuestLine` | 49101 | 1 = started |
| `Missions.TreeFoldPath` | 49107 | 1 = invited (Dawnport), 2 = on the path, 3 = all honoured (report to Pema), 4 = done |
| `ShrinesCount` | 49102 | 1 = on the path (a Dawnport shrine or Pema), 2 after Guidance ... 10 after Serenity; Eternity leaves 10 and sets the mission to 3; 11 = reported (the engine's 10 Wheel of Destiny points) |
| `DawnportFirstShrine` ... `DawnportFourthShrine` | 49103 ... 49106 | 1 = that Dawnport shrine honoured |

To try Eternity at once: `QuestLine` 1, `Missions.TreeFoldPath` 2, `ShrinesCount` 10, and level 275. To start over:
all of them -1.

## 13. The Djinn War (both sides) and Friends and Traders (P0-C1)

Checked by quest lane 1 (2026-10-07; truth sheets in `deploy/quests/truth/`: `the-djinn-war-efreet-faction.md`,
`the-djinn-war-marid-faction.md`, `the-sweaty-cyclops.md`, `the-mermaid-marina.md`, `the-blessed-stake.md`). A
character joins one djinn side for good: play the Efreet with one character and the Marid with another. Both need
premium and level 40 (the fortresses' doors are level 30).

### The word of greeting (both sides)

1. **Melchior** (Ankrahmun, 33192,32820,7): `hi`, `word of greeting`: the word is "Djanni'hah" (Quest Log: Factions).
2. A djinn answers only `djanni'hah` until you join its side. A plain `hi` gets sent away, and the djinn does not talk to
   you after that. **Baa'leal burns a human who greets him without the word** (soulfire, 1,500 damage over 12.5
   minutes, as TibiaWiki says). Once joined, `hi` works too.

### The Efreet (Mal'ouquah, in the Kha'zeel mountains)

1. **Ubaid** at the gate (33046,32622,6): `djanni'hah`, `passage`, `no`, `yes`, `yes`: you pledge loyalty to King
   Malor, and the fortress door opens.
2. **Baa'leal** (33048,32620,4): `mission`, `yes`: the supply thief fled to Thais. **Partos** in Thais' prison
   (32323,32280,8): `supplies`. Back to Baa'leal: `mission`, `yes`, `partos`: 600 gold.
3. **Alesar** (33048,32621,5): `mission`, `yes`: steal a Tear of Daraman. The back door of the Marid's fortress opens
   for you. Use the northern fountain in Ashta'daramai (33109,32530,3): the tear appears at your feet ("You have found
   a tear of daraman."). Alesar: `mission`, `yes`: he takes it.
4. **Malor** (33044,32621,1): `mission`, `yes`. **The Orc King** (Ulderek's Rock, 32983,31728,9): the first `hi`
   calls his guards (orc leaders, warlords, slimes); `hi` again, `lamp`, `malor`: Fa'hradin's lamp. Use Gabel's lamp
   on his counter in Ashta'daramai (33094,32524,1) with it: the lamps swap. Malor: `mission`, `yes`: the achievement
   Efreet Ally; Yaman (33045,32620,2) and Alesar trade with you now.

### The Marid (Ashta'daramai, in the Kha'zeel mountains)

1. **Umar** at the gate (33102,32531,6): `djanni'hah`, `passage` (or gate, door, enter), `yes`, `yes`: you pledge
   loyalty to Gabel, and the fortress door opens.
2. **Bo'ques** (33101,32520,5): `mission`, `yes`: a dwarven cookbook. **Maryza** in Kazordoon (32634,31889,9) sells it
   for 150 gold (one per character). Bo'ques: `cookbook`, `yes`: 3 small sapphires.
3. **Fa'hradin** (33106,32541,5): `mission`: the password PIEDPIPER, and the back door of the Efreet's fortress opens.
   **Rata'mari** in Mal'ouquah (33036,32625,7): say `piedpiper` (not `hi`), then `report`. He wants cheese first
   (bring one): `report`, `yes`: the spyreport (the cheese mission leaves the Quest Log). Fa'hradin: `mission`, `yes`.
4. **Gabel** (33102,32520,1): `mission`, `yes`. The Orc King's lamp as above. Use Malor's lamp on his counter in
   Mal'ouquah (33048,32630,1) with it. Gabel: `mission`, `yes`: the achievement Marid Ally; Haroun (33108,32525,4) and
   Nah'bob (33104,32520,2) trade with you now.

### Friends and Traders

1. **The Sweaty Cyclops** (Ab'Dendriel, below the town, 32697,31674,3): `hi`, `uth'lokr`, `yes`, `yes`: he wants three
   bast skirts (dworc venomsnipers drop them). `bast skirt`, `yes` with three. Then he forges: `uth'kean` (a crown
   armor), `uth'lokr` (a dragon shield), `za'ralator` (a devil helmet) or `uth'prta` (a giant sword), and `yes`: a
   piece of steel. `soul orb`, `yes`: 3 infernal bolts per soul orb, if you have the capacity and room. He takes a
   spare from your bags before the one you wear.
2. **Marina** (Meriana, Shattered Isles, 32329,32528,7): `silk yarn`, `yes`, `yes`: she wants 50 honeycombs (wasps and
   bears). `50 honeycombs`, `yes` with them. Then `yarn`, `yes` with 10 pieces of spider silk: a spool of yarn.
3. **The Blessed Stake:** Quentin (Thais temple, 32369,32239,7): `wooden stake`, `yes`. Gamon (32408,32170,7):
   `wooden stake`, `yes`: the stake for 5,000 gold. Quentin: `wooden stake`, `yes`: his line of the prayer. Then the
   same two words with Tibra (Carlin), Maealil (Ab'Dendriel), Yberius (Venore), Isimov (Kazordoon), Amanda (Edron),
   Kasmir (Darashia), Rahkem (Ankrahmun), Brewster (Port Hope) and Tyrias (Liberty Bay, 32317,32823,7), who gives the
   blessed stake. **Chondur** (Meriana, 32360,32549,7): `wooden stake`: the achievement Blessed!; later he blesses
   another wooden stake once a week.

### Look at

- What a djinn says to "permission": the traders' refusal only to a human their leader has not allowed the trade, Gabel's
  welcome only to an ally (CipSoft recorded each once; the other case is silent).
- Our lines and choices to confirm: the owner to-do row "P0-C1" in `deploy/LAUNCH-PLAN.md`.

### GM shortcuts

The Djinn War: all paths start with `Storage.Quest.U7_4.DjinnWar.`

| Key | Number | What it means |
|---|---|---|
| `Faction.Greeting` | 40430 | 1 = Melchior told you the word; 0 = joined a side |
| `Faction.EfreetDoor`, `Faction.MaridDoor` | 40432, 40431 | 1 = joined that side (its fortress door opens) |
| `EfreetFaction.Start`, `MaridFaction.Start` | 40441, 40434 | 1 = that side's first mission taken (its Quest Log) |
| `EfreetFaction.Mission01` ... `Mission03` | 40442 ... 40444 | 1 = given, 2 = done, ready to report, 3 = reported (Mission02: 2 = the tear found) |
| `MaridFaction.Mission01`, `Mission02` | 40435, 40436 | 1 = given, 2 = delivered (the cookbook; the spyreport) |
| `MaridFaction.Mission03` | 40438 | 1 = given, 2 = the lamps swapped, 3 = reported |
| `MaridFaction.RataMari` | 40437 | Rata'mari's cheese: 1 = asked, 2 = given |

To try the last mission at once (Efreet): `Faction.EfreetDoor` 1, `Faction.Greeting` 0, `EfreetFaction.Start` 1,
`EfreetFaction.Mission01` 3, `EfreetFaction.Mission02` 3, `EfreetFaction.Mission03` -1.

Friends and Traders: all paths start with `Storage.Quest.U7_8.FriendsAndTraders.`

| Key | Number | What it means |
|---|---|---|
| `DefaultStart` | 40822 | 1 = the Quest Log entry |
| `TheSweatyCyclops` | 40823 | 1 = the skirts asked for, 2 = friends (he forges) |
| `TheMermaidMarina` | 40824 | 1 = the honeycombs asked for, 2 = she makes yarn |
| `TheBlessedStake` | 40825 | 1 = started, 2 = Quentin's line ... 10 = Brewster's, 11 = the blessed stake, 12 = Chondur (Blessed!) |
| `TheBlessedStakeWaitTime` | 40826 | the time Chondur can bless again |

## 14. Travel and access gates II: The Explorer Society, The Shattered Isles, the Barbarian Test (P0-D)

Checked by quest lane 1 (2026-10-07; truth sheets in `deploy/quests/truth/`: `the-explorer-society.md`,
`the-shattered-isles.md`, `barbarian-test.md`). Premium for all three (everyone is premium here, D5).

### The Explorer Society (Port Hope and Northport)

1. **Joining:** Angus (Port Hope, 32670,32730,7) or Mortimer (Northport, 32500,31627,7): `join`, `yes`, `yes`. He
   wants a dwarven pickaxe. **Uzgod** (Kazordoon, 32664,31894,9): `pickaxe`, `yes`, `yes`: first his family brooch
   from the Dwacatra prison (the box at 32598,31934,15). `brooch`, `yes`, `yes`: the pickaxe. Back to Angus or
   Mortimer: `pickaxe`, `yes`: a novice.
2. **Novice, journeyman, relic hunter:** three missions per rank, **in any order and several at once**. Say the
   mission's name, then `yes`:
   - novice: `ice delivery` (the ice pick on the sharp icicles at Folda, 32133,31688,9; the icicle melts in 10
     minutes), `butterfly hunt` (purple, blue, red, one kit each), `plant collection` (jungle bells, witches
     cauldron, giant jungle rose);
   - journeyman: `lizard urn` (Chor), `bonelord` (the dark pyramid), `orc powder` (Ulderek's Rock);
   - relic hunter: `elven poetry` (Hellgate; Elvith in Ab'Dendriel sells a lost copy for 500 gold), `memory stone`
     (Edron), `rune writings` (the tracing paper on Banuta's obelisk).
   Hand each one in with its name and `yes`. The next rank comes when the three of the rank below are done.
3. **Explorer:** one after another, each with `mission`: the ectoplasm (on a freshly slain ghost), the spectral
   dress (the Queen of the Banshees, 32260,31866,14: `spectral dress`; the achievement Explorer when handed in), the
   spectral stone (both bases' strange carvings), The Astral Portals (6 orichalcum pearls, a crown backpack, 50
   platinum coins; the Port Hope - Northport portal opens).
4. **Buy-backs:** `skull of ratha`, `yes` and `giant smithhammer`, `yes`: 250 gold each, once per character;
   `explorer brooch`, `yes`: 50 gold each.
5. **Berenice** (Liberty Bay, 32359,32812,7), a relic hunter or higher: `mission`, `calassa`, `yes`, `yes`. Captain
   Max (32298,32895,6) sails to Calassa (`calassa`, 200 gold; he rents the helmet of the deep from relic hunter on).
   The damaged logbook is in a shipwreck (31937,32771,13). Back to Berenice: `mission`, `yes`.
6. **Lurik** (Svargrond, 32318,31135,7), a member who reached The Ice Islands Quest's "Formorgar Mines 3": `mission`.
   After Calassa he first sends you to **The Frozen Trench**: Buddel to Tyrsung, the Venorean ship on the south coast,
   dive in with a diving helmet (32365,31372,6), stand in front of the frozen human (32358,31393,12); `mission`: the
   achievement Sea Scout. Then **The Island of Dragons** (the frozen dragon lord on Okolnir, 32321,31455,9; 5,000
   gold with the scale) and **The Ice Music** (the resonance crystal on the icicles north of Krimhorn, 32078,31217,7;
   the Liberty Bay - Svargrond portal).

### The Shattered Isles (Liberty Bay and Meriana)

1. **Eleonore** (Liberty Bay, 32331,32763,5): `ring`. A rake on the parrot's tree east of the town (32421,32770,1):
   the crystal ring. `ring`, `yes`: 150 gold; `yes`, `yes`: 200 gold for **Charlotta** (32268,32841,7): `errand`,
   `yes`. Eleonore: `errand` (5 gold), `peg leg`, `yes`. **Captain Waverider** (32346,32859,7): `peg leg`, `yes`
   (50 gold): Meriana.
2. **Raymond Striker** (Sabrehaven, 32350,32588,7) is under the mermaid's spell. **Ocelus** (the mountain south-west
   of Sabrehaven, 32311,32622,4): `mermaid`, `date`, `yes`. **Marina** (32329,32528,7): `date`. Ocelus: `mermaid`,
   `love poem`, `yes` (a poem scroll from Elvith in Ab'Dendriel, say `love poem` there, 200 gold). Marina: `date`:
   the achievement Matchmaker and her turtles to the Laguna Islands.
3. Raymond: `mission`: ask around. The five town missions **in any order**: **Ariella** (`mission`: 100 breads; then
   a whisper beer from **Karl** in Carlin's whisper bar, 32317,31797,8: `whisper beer`, `yes`, 80 gold), **Morgan**
   (`mission`, `yes`: the letter to **Eremo** on Cormaya, `letter`; back to Morgan: `mission`), **Duncan** (`mission`:
   an atlas), **Chondur** (`mission`: five pirate voodoo dolls, one per `mission`, `yes`). The Quest Log counts them;
   after five: "Friendly".
4. **Chondur**: `spellbook` (Dragha's, from the dead body on Goroma), `counterspell`, `yes`, `yes`; then a fresh dead
   chicken, rat and black sheep, each with `counterspell`, `yes`: Goroma's energy barrier opens.
5. Raymond's missions with `mission`: Fafnar's Fire (**Sandra** in Edron: `fafnar's fire`, `yes`, `your continued
   existence is payment enough`; Sebastian now sails to Nargor), the sabotage (a fire bug from Liberty Bay on the
   catapult's lever in Nargor's harbour), the spy mission (the pirate hat, shirt, knee breeches and boots worn:
   Vulturenose, `enter`; the three plans in the tavern), the proof of death (**Klaus**: `mission`; Raymond's pillow;
   Klaus: `mission`, `yes`): the model ship; `outfit`: the pirate outfit.
6. On the side: **Duncan**'s tortoise egg (after the sabotage is accepted; Animal Activist with The Ice Islands'
   Nibelor 3), **Jack Fate** to Goroma (500 gold after his wreck), the **Teleportation Hub** (each island's way on after
   reaching it the long way), **Ferumbras' Citadel** (step into the barrier south of it, then **Zoltan** in Edron:
   `ferumbras`, `yes`, `permission`, `yes`, 500 gold: one entry).

### The Barbarian Test (Svargrond)

1. **Sven** (32202,31153,7): `barbarian`, `test`, `yes`, `yes`. Bring honeycombs: `mead`, `yes` for 20 sips at the mead
   bucket behind him (32201,31154,7); ten in a row without passing out.
2. Sven: `mead`: the mead horn. Fill it at the same bucket (only there), use it on the sleeping bear north of the town
   (32253,31049,5), then use the bear: the achievement Bearhugger. Sven: `hug`.
3. Three mugs of mead from **Dankwart** (32202,31161,7), drink them, use the mammoth north-west of the town
   (32154,31028,5). Sven: `mammoth`: the achievement Honorary Barbarian. **Halvar**'s arena (32231,31097,7) opens.

### Look at

- The ranks' missions in any order: take all three of a rank at once and hand them in in a different order.
- Sabrehaven's missions in a different order than the list above; a "no" to Chondur's counterspell, then asking again.
- With full bags: the buy-backs, Eleonore's ring and errand rewards and Raymond's pirate task pay the rest into the
  bank ("... gold coins transferred to your bank.").
- Our lines to confirm (no source records them): the owner to-do row "P0-D" in `deploy/LAUNCH-PLAN.md` lists them.

### GM shortcuts

All paths start with `Storage.Quest.U7_6.ExplorerSociety.`

| Key | Number | What it means |
|---|---|---|
| `QuestLine` | 40629 | other quests read it: 5 a member, 26 journeyman, 35 relic hunter, 44 explorer, up to 56 after The Astral Portals |
| `JoiningTheExplorers` | 40631 | 1 asked, 2 Uzgod's brooch story, 3 the brooch found, 4 the pickaxe, 5 a member |
| `TheIceDelivery`, `TheButterflyHunt`, `ThePlantCollection` | 40632-40634 | done at 8, 17, 26 |
| `TheLizardUrn`, `TheBonelordSecret`, `TheOrcPowder` | 40635-40637 | 27/30/33 taken, 28/31/34 found, 29/32/35 done |
| `TheElvenPoetry`, `TheMemoryStone`, `TheRuneWritings` | 40656, 40639, 40640 | 36/39/42 taken, 37/40/43 found, 38/41/44 done |
| `TheEctoplasm`, `TheSpectralDress`, `TheSpectralStone`, `TheAstralPortals` | 40641-40644 | the explorer's steps (45-56) |
| `CalassaQuest` | 40638 | 1 taken, 2 the logbook found, 3 done |
| `TheFrozenTrench` | 40669 | 1 taken, 2 the frozen human found, 3 reported (Sea Scout) |
| `TheIslandofDragons`, `TheIceMusic` | 40645, 40646 | 57 taken, 58 the scale, 59 done; 60 taken, 61 recorded, 62 done |
| `RathaReturned`, `HammerReturned` | 40670, 40671 | 1 = paid for (once per character) |

To try the explorer's missions at once: the nine missions of ranks I-III at their "done" values and `QuestLine` 44.

The Shattered Isles: all paths start with `Storage.Quest.U7_8.TheShatteredIsles.`

| Key | Number | What it means |
|---|---|---|
| `DefaultStart` | 40827 | 1 = the questline in the Quest Log |
| `TheGovernorDaughter`, `TheErrand` | 40828, 40829 | the ring: 1 asked, 2 found, 3 returned; the errand: 1 the gold given, 2 delivered, 3 paid, 4 Ray's story |
| `ADjinnInLove` | 40832 | 1 the date asked, 2 not poetic enough, 3 the poem asked, 4 the poem given, 5 the date (the spell broken) |
| `ReputationInSabrehaven` | 40838 | 1 sent to ask around; 3, 6, 9, 11 one to four town missions; 13 five ("Friendly"); 15 Fafnar's Fire; 16 the catapult; 18 the sabotage reported ("Cordial"); 20 the spy mission; 21 all ("Loyal") |
| `SabrehavenAriella` | 40854 | 1 the bread asked, 2 brought, 3 the beer asked, 4 brought |
| `SabrehavenMorgan`, `MorganLetterTime` | 40855, 40859 | 1 the letter given (and when), 2 delivered, 3 reported |
| `SabrehavenDuncan`, `SabrehavenChondur`, `VoodooDolls` | 40856, 40857, 40858 | 1 asked, 2 done; the dolls handed in so far |
| `TheCounterspell` | 40837 | 1 the chicken, 2 the rat, 3 the sheep due, 4 done |
| `RaysMission1` ... `RaysMission4` | 40839-40842 | Ray's missions (4: 5 = the model ship) |
| `AccessToNargor` | 40843 | 1 = Sebastian sails there |
| `AccessToRamoa`, `AccessToTalahu`, `AccessToMalada` | 40860-40862 | 1 = the hub leads there |
| `FerumbrasCitadel` | 40863 | 1 the barrier touched, 2 attuned (one entry) |

To try Ray's missions at once: `ADjinnInLove` 5, the four town NPCs at their done values, `ReputationInSabrehaven` 13.

The Barbarian Test: all paths start with `Storage.Quest.U8_0.BarbarianTest.`

| Key | Number | What it means |
|---|---|---|
| `Questline` | 41174 | 1 asked, 2 sipping, 3 the mead passed, 4 the horn given, 5 the bear hugged, 6 the mammoth asked, 7 knocked over, 8 an honorary barbarian |
| `Mission01` ... `Mission03` | 41175-41177 | the Quest Log's three tests |
| `MeadTotalSips`, `MeadSuccessSips` | 41178, 41179 | the sips of this honeycomb; in a row |

## 15. The Travelling Trader, The Postman Missions, Killing in the Name of... (P0-C2)

Checked by quest lane 2 (2026-10-07; truth sheets in `deploy/quests/truth/`: `the-travelling-trader.md`,
`the-postman-missions.md`, `killing-in-the-name-of.md`). All three need premium.

### The Travelling Trader (Rashid, a week of missions)

Rashid stands in another tavern every day; his day changes at the server save (06:05), not at midnight:

| Day | Where | Mission |
|---|---|---|
| Monday | Svargrond, Dankwart's tavern (32207,31155,7) | 1: a deer trophy |
| Tuesday | Liberty Bay, Lyonel's tavern (32300,32837,7) | 2: the heavy package |
| Wednesday | Port Hope, Clyde's tavern (32577,32753,7) | 3: the scarab cheese |
| Thursday | Ankrahmun, Arito's tavern (33066,32879,6) | 4: the fine vase |
| Friday | Darashia, Miraia's tavern (33235,32483,7) | 5: a good crimson sword |
| Saturday | Edron, Mirabell's tavern (33166,31810,6) | 6: a goldfish bowl |
| Sunday | Carlin, above the depot (32328,31782,6) | 7: the declaration |

1. Start on a Monday: Rashid `mission`, `yes`, `yes`. Bring the deer trophy (smugglers drop it) the next Monday or any
   day the mission is due: `mission`, `yes`. On a day with nothing to do he says "I'm not in the mood to talk about
   that right now. Come find me on another day."
2. Tuesday: **Willard** (Edron, 33214,31793,6) `package for Rashid`, `yes`; **Snake Eye** (Outlaw Camp, 32657,32189,8)
   `package for Rashid`: the sealed door (32660,32192,8) opens for you, the box behind it holds the heavy package (600
   oz). You can walk back out.
3. Wednesday: **Miraia** (Darashia) `scarab cheese`, `yes` (100 gold). Carry it to Rashid in Port Hope **on foot**
   within 30 minutes (it rots). Every ship, carpet and steamboat refuses you while you carry it ("Phew! What is that
   stench? ..."); a cheese sent by parcel or carried by a temple teleport is refused by Rashid (both lines are ours).
4. Thursday: **Briasol** (Ab'Dendriel, 32636,31667,8) `fine vase`, `yes` (1,000 gold). Do not move it: moved, it breaks
   into broken pottery. Briasol sells another.
5. Friday: **Uzgod** (Kazordoon, 32664,31894,9) `crimson sword`, `forge`, `no`, `no`, `no`, `yes` with 3 iron ores and
   250 gold. (`yes` at his 300-gold offer gives his cheap notchy sword: Rashid wants the good one.)
6. Saturday: a goldfish bowl. Sunday: `mission`: Rashid declares you a recognised trader (achievement) and trades with
   you from then on.

GM shortcuts: `Storage.Quest.U8_1.TheTravellingTrader.Mission01` ... `Mission07` (41480 ... 41486): 1 = given,
2 = done or ready, 3 = delivered (Mission02: 2 Willard, 3 Snake Eye, 4 the package); `OutlawCampDoor` (41497) = 1 opens
the sealed door.

### The Postman Missions (Kevin, 32568,32018,6)

1. `mission`, `yes` five times. Travel Thais-Carlin with **Captain Bluebear**, to Edron with **Uzon**, Edron-Venore with
   **Captain Seahorse**, Kazordoon-Cormaya with **Brodrosch** (each counts only when you arrive).
2. Kevin `mission`, `yes`: fix Folda's mailbox (32013,31562,4) with a crowbar. Kevin `mission`, `yes`: Assistant
   Postman (letters 5 and parcels 10 gold at every post officer).
3. `yes`: the bill. **A Strange Fellow** (Venore, 32909,32076,9): `hat` four times, `bill`, `yes`.
4. Kevin `mission`, `yes`: 20 bones like the one in his room; `mission`, `yes` gives one at a time, `all`, `yes` the
   rest. `advancement`, `yes`: Postman and the post officer's hat.
5. `mission`, `yes`: the present is behind the lower right door; **Dermot** (Fibula, 32165,32437,7) `present`, `yes`.
6. `mission`, `yes`: the uniforms. **Hugo** (Venore) `uniforms`, `dress patterns`; Kevin `dress patterns`; **Talphion**
   (Kazordoon) `dress patterns` five times; Kevin; **Queen Eloise** (Carlin) `uniforms`; Kevin; **Noodles** (Thais
   castle): with a banana skin, a dirty fur and a mouldy cheese, `sniff banana skin`, `Do you like that?` ... in any
   order until he spits; Kevin; Hugo `dress pattern`; Kevin `mission`, `yes`, `advancement`, `yes`: Grand Postman (10
   gold off every passage).
7. The six measurements (any order; section 10).
8. Waldo's body (32514,32248,8): his posthorn. Kevin: Grand Postman for Special Operations and the post horn.
9. The letterbag behind the lower left door, into Santa Claus' mailbox (Vega, 31948,31711,6).
10. The letter to **Markwin** (Mintwallin): the first `hi` calls 4 minotaur archers, 2 guards and 2 mages; then
    `letter`, `yes`. Kevin: `mission`, `advancement`, `yes`: Archpostman, the achievement, the royal mailboxes.

GM shortcuts: `Storage.Quest.U7_24.ThePostmanMissions.Mission01` ... `Mission10`, `Rank` (1 Assistant ... 5
Archpostman), `BonesBrought` (40201), `NoodlesDislikes` (40202: 1 banana skin, 2 fur, 3 cheese).

### Killing in the Name of... (Grizzly Adams, Port Hope, 32693,32767,6)

1. `join`, `task`, a creature (e.g. `crocodiles`), `yes`. Kill them; `task` reports. The Crocodiles task gives the
   Snapper: its teleport (32608,32714,8) takes you into the room once; ten minutes to kill it. `report` after the kill:
   the achievement.
2. `boss` without boss points: "Do tasks for our society to earn the right to kill a boss." With one: `boss`, a name:
   one point spent; a second name in the same talk does nothing.
3. At the most points of your level range (40 below 50, 70 below 80, 100 below 130) a task gives a boss point and no
   points. A level 130 hunter with 100 points gets each lower boss once without spending the point.
4. `special` from the Trophy Hunter rank: Tiquanda's Revenge at level 90, Demodras at 100.
5. **Malor** (Efreet side, after the Djinn War): `task`: CipSoft's lines and the count "so far you've killed N out of
   500".

GM shortcuts: `Storage.Quest.U8_5.KillingInTheNameOf.BossPoints`, `PawAndFurRank` (0 Huntsman, 2 Ranger, 4 Big Game
Hunter, 6 Trophy Hunter, 7 Elite Hunter); points in storage 2500; a boss room's key (34100 the Snapper ... 34127
Zanakeph): 1 = may enter, 2 = entered, 3 = killed and reported.

### Look at

- Our lines to confirm: the owner to-do row "P0-C2" in `deploy/LAUNCH-PLAN.md`.

## 16. Roshamuul: the cistern, the Giant Traverse, the Walls, Sandomo and Eruaran (P0-G)

Checked by quest lane 1 (2026-10-07 and 2026-10-08; truth sheet `deploy/quests/truth/roshamuul-quest.md`). Premium.
The island is open from day one (owner D-RS2): Captain Bluebear in Thais, `roshamuul`, `yes` (210 gold); Captain
Chelop takes you back. The Upper Roshamuul missions, the Quest Log and The First Mate come in a later batch (P0-G2).

### The Roshamuul Cistern

1. The staircase at 33666,32271,7 leads down. Every ruined stair takes you to the stair TibiaWiki's maps give it
   (floors 8-11; the truth sheet lists them A-Z, @, #, %, &). Feversleeps and terrorsleeps live there.
2. The "$" stair (33675,32274,11) stays shut: it leads into the Shiversleep chamber, which needs the Waters of Life
   levers (P0-G2).

### The Giant Traverse (Lower Roshamuul)

1. **Gravel:** a pick on a gravel stone (nine in Lower Roshamuul, e.g. 33538,32551,7): half the time "Crushing the
   stone produces some fine gravel.", else "... rubble." and a frazzlemaw. The stone comes back after a minute.
   With an empty bucket, use fine gravel ten times: a bucket filled with gravel.
2. **Chalk:** the cave ramps lead into the caves below (each ramp's cave changes every 2 minutes). Use chalk spots
   there with a bucket ten times: a bucket filled with chalk (a spot comes back after 2 minutes).
3. **Mortar:** use the bucket of gravel on the bucket of chalk (a bucket of mixture and an empty bucket), the mixture
   on a bucket of water (a bucket of mortar), the mortar on a trough on the bridge near Mortis (33536,32499,5 or
   33538,32499,5: our squares, to confirm by eye): "You fill the trough with the mortar from your bucket.", 100
   inquisition gold. Maun sells buckets.
4. **Kills:** each frazzlemaw and silencer: 1 gold.

### The Walls of Roshamuul

1. **Horn:** the box in the camp (33502,32545,7): a mouthpiece, one a day. A large pile of various bones in Guzzlemaw
   Valley: sometimes a crude horn of bone, else a guzzlemaw. Use the mouthpiece on the horn: a crude horn with
   mouthpiece. Use it on the great wall (the strange walls at 33605-33654,32448-32449,7): the horn is gone, 100 gold.
   Each horn vanishes 24 hours after it is made (counted while you are online; the joined horn starts its own).
2. **Shrines:** silencers leave excretions while they fight (each lasts 60 minutes; the map's own were taken away).
   Use one on a maw shrine's skull (twelve, e.g. 33536,32469,7): 10 gold, a guzzlemaw comes, the skull is "a
   desecrated skull" for 10 minutes.
3. **Chambers:** a silencer resonating chamber (silencer loot) used on the Silencer Plateau (33636-33666,32514-32539,5):
   half break ("PRRRR...*crackle*"); each one that works ("PRRRROOOOOAAAAAHHHH!!!") is 50 gold and lights a lava hole
   at the plateau's west end. The fifth brings four silencer waves, a minute apart, then 3-5 Sights of Surrender. No
   chamber works there for 25 minutes. Five that worked: the achievement Luring Silence.
4. **Sights of Surrender:** each one killed: 10 gold for everyone who hurt it; 100: the achievement Never Surrender.

### Sandomo (33506,32553,7)

1. `gratitude`, then `repairs` or `destroying`: the tally of each part. `books`, `yes`: all of it into his book.
   `record`: what the book holds. `trade` and a number: clusters of solace, 100 gold each (only with room and
   capacity for them).

### Eruaran (Upper Roshamuul, 33618,32372,5, by the Dreamcatcher)

1. `hi` (or `ashari`). His topics (`talk`, `information`, `process`, `dream matter` and the others) are CipSoft's.
2. **Create:** `create`, then `sword`, `axe` or `club` and `one handed` or `two handed`, or `bow`, `crossbow`,
   `spellbook`, `katar`; `yes` with a dream matter and 20 clusters of solace: a crude Umbral piece about 63% of the
   time (a failure takes the clusters; the dream matter stays).
3. **Improve:** `improve`, the piece's name (`blade`, `slayer`, `axe`, `chopper`, `mace`, `hammer`, `bow`, ...), `yes`
   with the crude piece and 75 clusters: the umbral piece about 39% of the time; a failure takes the piece or the
   clusters.
4. **Transform:** `transform`, the name, `yes` with the umbral piece and 150 clusters: the master piece about 8% of the
   time; a failure takes the piece, or makes it crude again and takes 75 clusters.
5. A piece upgraded at the Exaltation Forge is refused; a creation with a full backpack is refused before anything is
   taken.
6. **Outfit:** `outfit`, `yes`, then `mask` (with a dream warden mask), later `claw` (with a claw, after the mask):
   Eruaran keeps them for you; they show with the base outfit (P0-G2). `base`: "you have to prove yourself worthy".
   Try it with a normal character: GOD can wear every outfit, which Eruaran never counts.
7. Materials from GOD: `/i 20063` (a dream matter), `/i 20062, 100` (clusters of solace), `/i 20276` (a dream warden
   mask), `/i 20275` (a claw); hand them over.

### Keys for `/setstorage`

| What | Key | Values |
|---|---|---|
| Mortar delivered, frazzlemaws, silencers killed (Sandomo's "repairs") | `Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Mortar_Thrown`, `.Roshamuul_Killed_Frazzlemaws`, `.Roshamuul_Killed_Silencers` (44401-44403) | counts |
| Horns blown, shrines desecrated, silencers lured, Sights killed (his "destroying") | `.Roshamuul_Horns_Blown`, `.Roshamuul_Shrines_Desecrated`, `.Roshamuul_Silencers_Lured`, `.Roshamuul_Killed_Sights` (44407-44410) | counts |
| Inquisition gold in Sandomo's book | `.Roshamuul_Gold_Record` (44404) | gold |
| Fine gravel and chalk toward the next bucket | `.Roshamuul_Gravel_Count`, `.Roshamuul_Chalk_Count` (44405, 44406) | 0-9 |
| The camp's box: the next mouthpiece | `Storage.Quest.U9_60.BigfootsBurden.Mouthpiece` (43903) | a time (-1: now) |
| The Dream Warden addons kept at Eruaran | `Storage.Quest.U10_30.DreamWardenOutfits.Mask`, `.Claw` (44411, 44412) | 1: kept |

### What to look at

- The troughs' squares on the bridge (ours: TibiaWiki BR's 2013 screenshots only).
- The raid's pace (a wave a minute is ours) and how often silencers leave excretions (ours).

## 17. Upper Roshamuul's missions, the Dream Warden outfit and The First Mate (P0-G2)

Checked by quest lane 1 (2026-10-08 to 2026-10-14; truth sheet `deploy/quests/truth/roshamuul-quest.md`,
`dream-warden-outfits.md`). Premium. The Quest Log shows two entries, "Roshamuul" (the eight Upper tasks) and
"Roshamuul (Lower Roshamuul)" (The Giant Traverse, The Walls of Roshamuul with the Never Surrender count, The First
Mate). The keys are in `lib/core/storages.lua` (`Storage.Quest.U10_30.RoshamuulQuest`, 44413-44443).

### Morax (Upper Roshamuul)

1. **Ancient Dreams:** "dreams", "yes": a dream nebuliser. Use it in the Roshamuul Mines' fog (a fog lantern there):
   now and then an ancient dream, a creature, or the nebuliser blasted; the mines' box (33691,32346,8) gives a new
   nebuliser every 3 hours. "give dreams" with three ancient dreams: an essence of dread; again 3 hours after.
2. **A Cup of Tea** (Quest Log "Private Investeagator"): "tea". Search the pottery for a cup, leaves and a spoon, brew
   the tea, use Morax's bed: his dream (33662,32222,15). Say "parched" to him there: the tea for a cluster of solace;
   from then on he trades essences for clusters in his dream. The strange vortex takes you back.
3. **Not Afraid of the Dark:** "terrors", "yes": 100 terrorsleeps (every kill counts, before the task too): 2
   essences of dread. Again 3 hours after.
4. **Waters of Life:** "waters": a pendulum. Pull the cistern's three levers (33677,32276,8; 33677,32280,8;
   33698,32262,8); the "$" stair (33675,32274,11) opens into the Shiversleep chamber (3 minutes). Use the pendulum on
   the spines and the guardians; the vortex leads to the reward room (pile of bones: the essence). "guardian" to Morax
   ends it (the essence is yours). Sleepwalking with Ancient Dreams and A Cup of Tea.

### The Dream Butterfly (33716,32376,6)

1. **A Retched Beginning / Face Your Fears:** "horrors" or "fears": kill retching horrors / choking fears; asked
   again, "yes" hands them in. Again 3 hours after.
2. **Mend What's Broken:** "mend", "free". Glimmering plants give broken dreams; a broken dream on one of the five
   half-buried faces' mouths frees a shimmying butterfly (or a nightmare, or it crumbles). Three freed: "mend"; the
   pond south of the Dream Butterfly leads to the chest (2 essences of wishful thinking), a minute there. Again 2
   hours after. Killing a shimmying butterfly: cursed at the next greeting. Dream Wright with the 100th butterfly.
3. **Soothing Bad Dreams:** "soothe", "yes": a delicate pan. The pan on the Dream Sand River (e.g. 33731,32288,6):
   dream sand (or pebbles, a broken dream, nothing, the pan lost; "pan" gives a new one after 30 minutes). The three
   humming sneeze blossoms (the coast 33712,32274,7, the aqueduct 33682,32375,6, the waterfall 33633,32386,7) each
   hint at the next; one used again: the song and its book (strange good night songs or an eerie song book). With the
   book in a hand, dream sand on five bad dreams in the junkyard; "soothe": the stairs among the tar
   (33686,32417,7: the bookcase) or up the aqueduct's stairs (33687,32404,7: the pile of bones), 3 essences of dread,
   30 seconds there. Again 3 hours after. "lost" (no book): learn the song again.

### Eruaran: the Dream Warden outfit

1. "outfit", "yes", "base" with A Cup of Tea, Ancient Dreams, Waters of Life and Mend What's Broken done: both looks,
   with the addons he kept ("mask", "claw": the dream warden mask, then the claw). Both addons: Dream Warden.

### The First Mate (Lower Roshamuul)

1. Eleven messages in bottles float off the shores (Lower Roshamuul, Guzzlemaw Valley; squares in
   `lib/quests/roshamuul_firstmate.lua`). A fishing rod on one: a letter now and then (about one in three).
2. All eleven ("Three stones bedded in green will show you where to dig."): a pick on the mossy ground between three
   stones, 33677,32511,7: down into the first mate's cave. Use Han's skeleton: Nevermending Story and his two pages
   (use them to read). The ladder leads back up.

## 18. Kilmaresh: the Kilmaresh Quest, the Citizen of Issavi outfits and the Nykri River shortcuts (P0-F)

Checked by quest lane 2 (2026-10-08 to 2026-10-14; truth sheet `deploy/quests/truth/kilmaresh-quest.md`, with every
line, square and source). Premium; no level needed (250 recommended; Wanted's outlaw rooms need level 250). Play it in
the Lunaris Client (D104). Issavi: the ship (`issavi`) from Captain Fearless in Venore or Petros in Darashia, or a
magic carpet. The Quest Log shows the entry "Kilmaresh". Each mission stands on its own, except where noted.

### The seven missions

1. **Fafnar's Wrath** (Eshaya, north of the market one floor up, 33916,31498,6): `mission`, `yes`. Search the
   Ambassador of Rathleton's house on the city wall (door 33959,31501,4): the scrolls on floors 4 and 3, then the roof.
   Eshaya `mission`: kill Urmahlullu the Immaculate for a Ring of Secret Thoughts; with it, `mission`, and the
   Ambassador (the palace, floor 3) `present`. Eshaya `mission`, `ring of secret thoughts back`, `theft`; Moe (two
   floors up, south-west of the depot) `ring`: ten sphinx feathers, `feathers`, an hour later `ring`. Eshaya `ring`; the
   Librarian (the palace, floor 5) `ring`; Faloriel (the market) `ring`, `yes` (1,000 gold): drink it in the Temple of
   Bastesh with the ring worn. In the Ambassador's Mind the earworms drop three memory shards; use each on the Memory
   Enlightener. Eshaya `mission`; the Empress (the palace, floor 3), greeted with the three shards: her sceptre and the
   five statues of Fafnar in the catacombs (four masks open their doors). Greet her again: the Sun Medal.
2. **Midnight Rituals** (Kallimae, 33935,31484,5; after Fafnar's Wrath): `mission`, `yes`. Yonan, Narsai, Shimun and
   Tefrit: each `mission` (a list of ingredients), then `ritual`, `yes` with them. Kallimae `mission`, `yes`: walk up to
   the owl (33817,31458,7) and the bleeding tree (33862,31616,7), bring the Sun-Marked Goanna's hide; `mission`, `yes`:
   the Blue and Golden Cordon. (The basin's sign of sun and sea is not needed.)
3. **The Boards that Mean the World** (Alyxo at the Seaside Theatre, 33941,31465,7; after Fafnar's Wrath): `mission`,
   `yes`; kill Mozradek, Bragrumol and Xogixath; `mission`, `yes`: three favours, each told at its word: 300 Fafnar
   cultists (`fafnar cultists`), her lyre (Moe `lyre` opens the sealed door; `lyre`), a small tortoise (`small
   tortoise`). `mission`, `yes`: the Sunray Emblem. Five animals from the net (a small tortoise, a calamary, a scared
   frog, a scorpion, a bat): Sculptor Apprentice.
4. **The Revenge of the Ogres** (Saideh, behind the waterfall, 33844,31638,7): `mission`, `yes`. The cage key in the
   ogres' cave, then the crypt's tests 1 to 4 and the Scorpion Grave's left side. `mission`: the Golden Bijou.
5. **A Shark in Need** (Ninev, 33871,31528,7): `shark`, `yes`. The recipe (a book in the cemetery's tomb, 33853,31431,9),
   the box with balm (the ashes north of the boat), greasy wool (the Ritual Scissors on a sheep); the wool on the box.
   `mission`, `yes`: the Golden Sea Horse Figurine.
6. **Aspiring Oracle** (Taya, 33815,31464,7): `oracle`, `yes`; Narsai `oracle`. The frame (the Salt Caves' floating
   barrel) and the red gem (the Krailos Ruins' sarcophagus) joined: the Eye of Suon. Narsai `oracle`: the wine. Wear the
   Eye and use the wine near the seven statues her parchment names. Taya `oracle` with the Eye; kill Enusat the Onyx
   Wing (a tomb under the Central Steppe); Taya `oracle`: the Sun Mosaic.
7. **Wanted** (Eshaya `wanted`, `yes`): Kallimae `wanted`. The golden hand mirror from the ornate case (Ruins of Nuur,
   33862,31713,10), blackened over a fire; on the Nykri Delta's shrine (33811,31463,7), wearing the ivory mask, a
   kitchen knife, obsidian knife or secret agent tool on it: "Petaris is innocent.". Eshaya `wanted`; the three
   outlaws through their portals (level 250); Eshaya `wanted`: the Citizen of Issavi outfit. The veil and the scabbard
   (the outlaws' loot) give the addons and, both, the achievement Citizen of Issavi.

### After the missions

- **The Regalia of Suon:** with the Sun Medal, the Cordon, the Sunray Emblem and the Golden Bijou, Yonan `the regalia
  of suon`, `yes`. Wear the gryphon mask and use the Regalia on a gryphon in the Kilmaresh Mountains: the Gryphon mount
  (not always: "The gryphon flew off.", try another). Eshaya, Narsai, Kallimae and Taya then greet a gryphon rider.
- **Sun and Sea** (achievement): with the first five missions.
- **The Nykri River shortcuts:** with all seven missions, use a part of a boat on the Nykri Delta (33809,31506,7), by the
  Ruins of Nuur (33782,31682,7), south of Issavi (33891,31568,7) or at the Salt Caves (33916,31654,7): you land on the
  bridge beside its partner boat. Before that: "You cannot use this object."; after attacking a player: "You can not
  enter a protection zone after attacking another player."

### Keys for `/setstorage` (`Storage.Quest.U12_20.KilmareshQuest.` ...)

| Mission | Key | Done |
|---|---|---|
| Fafnar's Wrath | `First.Title` (46896) | 2 |
| Midnight Rituals | `Rituals.Mission` (46940) | 3 |
| The Boards that Mean the World | `Boards.Mission` (46943) | 3 |
| The Revenge of the Ogres | `Ogres.Mission` (46930) | 3 |
| A Shark in Need | `Shark.Mission` (46948) | 2 |
| Aspiring Oracle | `Oracle.Mission` (46949) | 7 |
| Wanted | `Wanted.Mission` (46951) | 5 |

All seven at "done": the shortcuts open (they are checked at each use).

### What to look at

- Our choices to confirm (the truth sheet's "Open Questions"): the Quest Log's texts (ours: no source records
  CipSoft's), where the shortcuts land, Sun and Sea after five missions, Kallimae not taking the sign of sun and sea.
- The NPCs speak CipSoft's lines (TibiaWiki BR and CipSoft's transcripts); the few sentences of our own are marked
  "ours" in the truth sheet.

## 19. Grave Danger and the Hand of the Inquisition outfits (P0-F)

Checked by quest lane 2 (2026-10-14; truth sheet `deploy/quests/truth/grave-danger-quest.md`). Level 250, premium. Play
it in the Lunaris Client (D104). The Quest Log shows "Grave Danger".

1. **Jack Springer** (under Thais, 32326,32261,9): `hi`, `discuss`, `mission`, his highlighted words, `late`: the quest
   starts, the twelve graves show in the Quest Log. `trade`: the Vial of Potent Holy Water.
2. **The twelve graves** (the first mission counts "Graves explored: n/12"):
   - kill the five lich knights (a lever room each, up to 5 players, every 20 hours): Count Vlarkorth (Edron), Lord
     Azaram (the Ghostlands), Earl Osam (Cormaya), Sir Baeloc and Sir Nictros (Darashia), Duke Krule (under Thais);
   - use the holy water on the seven other graves: the Dark Cathedral (32644,32394,8), the Cobra Bastion's basement
     (33376,32806,8), Kilmaresh's crypt (33813,31624,9, past The Revenge of the Ogres' tests), and the four defiled ones
     (the Femor Hills 32542,31846,6; Vengoth 32959,31534,7; the Orclands 32776,31817,8; Folda 32012,31558,7).
3. **The Cobra Bastion** (north-east of Ankrahmun): each of the Custodian's deaths lets you through the flames east of
   his room once ("You pass the fire without taking any damage. It's now or never..."); back into his room always; to
   pass east again, kill him again. Quaid's den stays open after a pass.
4. Jack `report` with all twelve, `ultimate`, `threat`: King Zelos on the Isle of the Kings (up to 10 players, 24
   minutes). After his death, Jack `report`: the Hand of the Inquisition outfit and Inquisition's Hand.
5. **The addons:** use a Final Judgement (the first) and a Shadow Cowl (the second); both: Inquisition's Arm.

GM shortcuts (`Storage.Quest.U12_20.GraveDanger.` ...): `Questline` (46851: 1 started, 2 King Zelos next, 3 done),
`Graves.Progress` (46859: the count), each grave `Graves.Edron` ... `Graves.IceIslands` (46860-46871: 0 to find, 1
done), `Bosses.KingZelos.Killed` (46888), `GaffirKilled` (46854), `CustodianKilled` (46855: his death, for Quaid's den),
`CustodianPass` (46953: 1 = one pass through the flames). Items: `/i 31612` (the holy water), `/i 31738` (a Final
Judgement), `/i 31737` (a Shadow Cowl).

### What to look at

- King Zelos's fight with a real team: no bot test plays it.
- The defiled graves: ours take the holy water (TibiaWiki BR: a visit is enough); the other choices to confirm are in
  the truth sheet's "Open Questions".

## 20. Bigfoot's Burden: the recruitment, the tasks and ranks, the warzones 1-3 (P0-H1)

Checked by quest lane 1 (2026-10-14; truth sheet `deploy/quests/truth/bigfoots-burden.md`). Level 80 for the join,
120 recommended; the warzones need rank IV (1440 renown). Play it in the Lunaris Client (D104). The Quest Log shows
"Bigfoot's Burden". Every gnome speaks CipSoft's lines; the highlighted words are the ones to say.

1. **Xelvar** (Kazordoon, 32621,31860,11): `hi`, `adventures`, `recruiting`, `partners`, `gnomes`, `help`, `join`
   (below level 80 he refuses): four teleport crystals. The Kazordoon teleporter (32628,31863,11) takes one crystal
   each way to Gnomegate.
2. **Gnomerik**: `hi` (the Quest Log moves on), `recruitment`, `yes`, then `test` before each of the 16 questions (the
   answers: A C B D D D B D A A C C D A A D), `result`. Below 100 of 112: a fresh mushroom beer from **Gnominus**
   (`beer`, `yes`, 10 gold; drink it), then the test again.
3. **Gnomespector**: `recruit`; walk through the g-ray south of him (a moment as a skeleton).
4. **Doctor Gnomedix**: step on his platform (32767,31771,10) and stand still: eight messages, a Strange Slime.
5. **Gnomaticus**: `shooting`; from a cannon platform hit five target dummies in a row (an innocent one resets);
   "You have hit enough targets. Report back!"; `report`.
6. **Gnomewart**: `endurance`; the hallway pushes you back exactly 20 times ("<gasp>" at the 10th), the last squares
   are slow; the teleporter at its end; `endurance` again.
7. **Gnomelvis**: `looking`, `musical`; play the four crystals (blue N, red E, green S, cyan W) to find your seven
   notes (a red note starts over); `musical`: Becoming a Bigfoot, Commander Stone marked on your map.
8. **The tasks** (Commander Stone in Gnomegate; Gnomeral in Gnomebase Alpha from rank II): `mission`, the task word,
   `report`. Take a task at any time; turn each in once every 20 hours. With full bags a report is refused and nothing
   moves. Keeper and spark at every rank; extermination and digging from rank I (30); matchmaker and repair from rank II
   (120); spore and grindstone from rank III (480). **Gnomally**: `relations` (5 renown a minor token), `equipment`,
   `minor`, `major` and the item's name, `items` (the shop), `statues` (three pieces of a boss's statue make it).
9. **The warzones** (rank IV; Gnomission in Gnomebase Alpha, 33007,31891,9): `mission` grants them; each entry takes a
   red teleport crystal (Gnomally, 10 minor tokens) unless you traded the boss's spoil (`hero`, then `snippet`, `hat`
   or `lash`); warzone 2 only after Deathstrike, 3 only after Gnomevil. Entering a boss room starts your 20 hours.
   Warzone 1: use the statue for the fungus raid, the teleporter opens for about a minute, Deathstrike comes. Warzone 2:
   kill an infected weeper's parasites one square west of the bars three times quickly; the wall regrows a stage at a
   time. Warzone 3: step on Versperoth's mound; up 20 s, down 10 s with his minions; at his death a teleporter to
   Abyssador. Each boss's chest (north of its teleporter) gives five of its nine items; after all three, Dungeon
   Cleaner and the golden fruits (the chest by Gnomegate's bank).

GM shortcuts (`Storage.Quest.U9_60.BigfootsBurden.` ...): `QuestLine` (43851: 1 joined, 3 at Gnomerik, 5 the test,
6 to Gnomespector, 8 the g-ray, 10 the ear, 11 shooting, 13-15 the cannon, 17-19 the hallway, 21-22 the melody, 25 a
recruit, 26-30 the ranks), `QuestLineComplete` (43854: 2 = a recruit), `Rank` (43863: the renown), `WarzoneStatus`
(43889: 1 permitted, 2-4 after each boss, 5 the fruits taken), `Warzone1Access`-`Warzone3Access` (43890-43892: 1 =
free entry), `BossKills` (43896). Items: `/i 16167` (teleport crystals), `/i 16128` (minor tokens), `/i 16242` (a red
teleport crystal), `/i 16136`, `/i 16205`, `/i 16206` (the three spoils).

### What to look at

- The warzone bosses with a real team: the tests call the kill, the wall and Versperoth's handlers with stand-ins and
  never fight them.
- Warzone 1's raid restarts after 30 minutes, not TibiaWiki's 10 (tracker finding: a second raid would send a second
  Deathstrike into a room in use).
- The lines that are ours (the Quest Log's completed texts, a few refusals and the waiting line): the truth sheet lists
  them for you to confirm.

## 21. Dangerous Depths: the tasks, the warzones' access, the boss rooms; the Makeshift Warrior outfits (P0-H1)

Checked by quest lane 1 (2026-10-14; truth sheets `deploy/quests/truth/dangerous-depths.md`,
`makeshift-warrior-outfits.md`). Level 100, 200 recommended. Play it in the Lunaris Client (D104). The Quest Log shows
"Dangerous Depths" from the first task. The three leaders speak CipSoft's lines; the highlighted words are the ones to
say. Each task pays a point with its faction and a surprise jar (a bonus objective: one more of each) and can be taken
again 20 hours after its report; with full bags a report is refused and nothing moves.

1. **Gnomus** (the Gnome Deep Hub, 33753,32165,14): `hi`, `help`, then `measurements`, `charting` or `ordnance`, `yes`.
   Measurements: a trignometre from the stack behind him, used beside five lava places. Charting: charts from the
   crate beside him, used at the ancient structures (three, or all six for the bonus). Ordnance: the hole east of the
   hub, the lost gnome to the safe cave exit (pack crawlers for the bonus). Report with the task's word. A lost tool is
   replaced from its stack while the task is open.
2. **Klom Stonecutter** (33773,32200,14): `help`, `home` (20 Lost Exiles away from intact makeshift homes; 3 prisoners
   for the bonus) or `subterraneans` (50 diremaws and deepworms), `yes`; report with the word.
3. **Lardoc Bashsmite** (33836,32125,14): `work`, `growth` (explosive barrels on 3 sponge places, all 5 for the bonus)
   or `diremaws` (pesticides from his container, used on 20 diremaw corpses once they are 10 seconds old; a fresh
   corpse is refused, half the time an angry Diremaw appears), `yes`; report with the word.
4. **Any leader:** `suspicious devices`, a number, then `gnomes`, `dwarves` or `scouts`: a point each for that faction.
   `status`, then a faction: your points and the access cost (15, or 10 after Bigfoot's Burden's three warzone
   bosses).
5. **The access:** the faction's energy portal (gnomes 33829,32187; dwarves 33784,32205; scouts 33831,32138; z 14)
   lets you through at the cost; in its area use a fragile lava funnel (below a crude lava pump): your points are
   spent and the zone opens for you ("Zone IV is accessible now!"); the funnel is whole again after two minutes. Then
   the warzone entrance (IV 33827,32172;
   V 33777,32192; VI 33829,32128): the first entry starts 8 hours of free entries; after them, another funnel.
6. **The bosses:** mine 30 heavy crystal fragments (the bosses' own fragments count too) and use them on the hollow
   geode; the stalagmites beside it become a teleport for 8 seconds. Entering the room starts your 4 hours; a kill
   starts them again for everyone in the room; a team still in the room when the time runs out (30 minutes) with the
   boss alive has no cooldown. After the kill, the way out leads to the boss's lava pump: use it (Buried the Baron,
   His Days are Counted, Duked It Out; all three: Death in the Depths).
7. **The Makeshift Warrior outfits:** use the plan for a makeshift armour (the Baron), then the crude wood planks (the
   Duke) and the tinged pot (the Count); both addons: Cobbled and Patched.

GM shortcuts (`Storage.Quest.U11_50.DangerousDepths.` ...): `Questline` (45851), `Gnomes.Points` (45875),
`Dwarves.Points` (45852), `Scouts.Points` (45860), the tasks' `TimeTask...` keys (the 20 hours), `Access.LavaPumpWarzoneIV`
/ `TimerWarzoneIV` (45903 / 45904; V 45901 / 45902; VI 45899 / 45900); Bigfoot's Burden's `WarzoneStatus` (43889) 4 or
more for the cost of 10. Items: `/i 27653` (suspicious devices), `/i 27713` (heavy crystal fragments), `/i 27655`,
`/i 27657`, `/i 27656` (the Makeshift items).

### What to look at

- The boss fights themselves: their mechanics still differ from TibiaWiki (fire does not heal the bosses, the Count's
  pipes never fire, the organic matter, the slimes, the time-out after 30 minutes instead of about 17): batch P0-H3,
  with the Ancient Spawn of Morgathla (not built yet).
- The escorts, the prisoners and the explosive barrels are OTServBR's (credit within 5 squares, the barrels explode on
  their own): P0-H3.
- The lines that are ours: two Quest Log texts (the truth sheet lists them) and the leaders' silence after "no".
