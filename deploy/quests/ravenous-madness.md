# Ravenous Madness (Hector the Mentor) - the Thais Wolf Den

Design for one game chat (written 2026-10-04 while the owner was asleep, decisions delegated: every choice made for
the owner is marked **(D-RMn, decided for the owner (delegated 2026-10-04), to confirm)** and listed at the end).
Tracker: `deploy/LAUNCH-PLAN.md`, rows "Owner playtest: Hector the Mentor missing" ("His quest (Ravenous Madness:
Rabid Wolf Cave, Rabid Wolf, Ragged Rabid Wolf, Trollwut) is not built: NPC plan N4") and "N4 Missing NPCs = missing
content". Shape and habits follow `deploy/LION-SANCTUM-DESIGN.md` (An Ancient Feud) and
`deploy/quests/norman-the-foreman.md` (Venore Daily Tasks).

Real Tibia name: **Ravenous Madness Quest** (TibiaWiki page "Ravenous Madness Quest"; its infobox spells it "Ravnous
Madness Quest", aka "Rabid Wolf Quest, Trollwut Quest"). Added with patch **13.32.14520** (16 January 2024, "A new
beginner quest, at south east of Thais, handled by NPC Hector The Mentor"). Level 8 (10 recommended), free accounts,
about 30 minutes, Quest Log: **Tibia Tales**. Hector sends you into the **Thais Wolf Den** east of his camp: kill 20
rabid wolves, report, go back down to find the cause, kill the mini boss **Trollwut** behind a quest door, take a
**maddening mushroom** from a dead scholar's remains, take your vocation's reward behind a barred gate, report to
Hector, who has you bring the mushroom to **Benjamin** (Thais post office) to send it to the Edron academy.

## Built (game content chat, 2026-10-04)

Built as designed (PATCHES row "Ravenous Madness"; owner: D-RM1 and D-RM2 confirmed, the rest to confirm), with these
differences, all from the review and the tests:
- The four piles of bones are found by an **action id (47978)** set at startup, not by position: their squares are
  walkable, and a position action there would refuse every item a player standing on them uses (`Actions::getAction`).
- Hector's and Benjamin's questions must be answered right away (`RavenousMadness.dropQuestion` in their
  CALLBACK_ON_SAY); the quest never takes a message with "transfer" or one the bank is waiting for.
- A reward needs a free backpack slot for every stack it gives.
- Tests: Trollwut's credit is checked with a stand-in of the dead boss (a real kill would change the Bosstiary and the
  Hall of Fame); kills are 5 energy damage by the bot plus a finishing hit by no one, so the bot gets the credit but no
  weapon proficiency (the last hit decides that).

## Sources

- **TibiaWiki EN** (MediaWiki API, 2026-10-04): "Ravenous Madness Quest" (steps, level 8 / 10, rewards per vocation,
  dangers, the legend, Quest Log "Tibia Tales", five spoiler pictures: we looked at the two big ones, Trollwut's
  room and his den with the four coloured gates and the corpse to use, and they match our map exactly), "Hector The
  Mentor" (place 126.220/126.30/7 = 32476,32286,7, sound "Be careful out there!"), "Hector The Mentor/Transcripts"
  (greeting with {mission}, "started" with the mission and the cave; **no mission lines at all**: the page was created
  2024-01-26 and never extended), "Rabid Wolf", "Ragged Rabid Wolf", "Trollwut" (stats, loot, sounds, race ids 2417,
  2418, 2419, places), "Loot Statistics:Rabid Wolf / Ragged Rabid Wolf / Trollwut" (version 14.00: 2,189 / 821 / 67
  kills), "Thais Wolf Den" (hunting page, two Brass-Shod Chests), "Brass-Shod Chest" (the Thais Wolf Den chests: one
  per floor, 2 health potions, once every 24 h), "Maddening Mushroom" (item 44180, 0.10 oz, quest item), "Benjamin" +
  "/Transcripts", "Cave Rat", "Power Ring", "Protection Amulet", "Updates/13.32.14520", "Tibia Tales", "Achievements"
  (nothing for this quest), the page histories (no older text with Hector's mission lines).
- **CipSoft's data in the 15.11 client** (`client/assets/staticdata-*.dat`, read with a small protobuf script):
  rabid wolf = race 2417, look type **27** (the wolf's); ragged rabid wolf = race 2418, look type **1684**; Trollwut =
  in the **boss** list, race 2419, look type **15** (the troll's). The Cyclopedia's quest list has "Tibia Tales" and no
  "Ravenous Madness" (it is a Tibia Tales mission, as TibiaWiki says). `server/data/items/appearances.dat`: 44180
  "maddening mushroom" ("An infested mushroom used to enrage wild animals"); the gates, chests and remains have no name.
- **CipSoft's text on our map** (OTBM item texts, read with a small PHP OTBM reader): the note at the entrance
  (32506,32282,7) and the note in Trollwut's den (32530,32156,9), quoted below.
- **Not available:** CipSoft transcripts on github.com/s2ward/tibia have **no Hector file** (checked the Thais folder
  and the repository's full file list through jsDelivr: only `images/npcs/Hector_The_Mentor.png`); Benjamin's CipSoft
  transcript (`Thais/Benjamin.txt`) has no mushroom line. tibia.com's news 7720 (the introduction article) answers 403.
  TibiaWiki BR (Cloudflare 403, known), ES and DE (no Hector page). Crystal Server's `data-global/npc/hector_the_mentor.lua`
  says "Pending to add quest here" and has no rabid wolf monsters (its "wolf" lecture line has no source: not used).
- **Our data:** `npc/hector_the_mentor.lua`, `npc/benjamin.lua`, `world/otservbr-monster.xml`, `items.xml`,
  `appearances.dat`, `storages.lua`, the quest catalog, `startup/tables/door_quest.lua`, `data/libs/tables/doors.lua`,
  the door scripts, the map through `tools/mapaudit` (BOX, DUMPBOX, NEAR, FIND, a full run for `map-ids.tsv`) and a
  flood fill over the dump that follows stairs, holes, ladders and rope spots (scratch scripts in
  `%TEMP%\lunaris-quest-ravenous\`), item and creature pictures drawn with `tools/creatureimages`, the database
  (read-only SELECT).

## What the map holds (checked)

**The whole Thais Wolf Den is on our map** with every object the quest needs; nothing in it has an action or unique
id (full `mapaudit` run: only decorations with aid 100), and **no creature spawns in it** today.

| Place | Our map |
|---|---|
| Hector the Mentor | spawn 32476,32286,7 (= TibiaWiki 126.220/126.30), in a small camp (crates, barrels, a hanging wolf) |
| Cave entrance | **cave entrance 7181 at 32505,32281,7** (floor change down), 29 squares east of Hector; the way there is open grass. A crudely scribbled note at 32506,32282,7 and a warning sign 12782 at 32506,32283,7 (no text). TibiaWiki's "Thais Wolf Den" mark 126.249/126.27/7 = 32505,32283,7 |
| Room 1 (floor -1) | arrival 32505,32281,8; a cave x 32503-32524, y 32279-32285; ladder out at 32505,32282,8 (to 32505,32283,7); a pile of books 27928 at 32508,32280,8; trapdoor 411 at **32522,32281,8** down |
| Room 2 (floor -2) | arrival 32522,32281,9 (ladder back up); x 32521-32541, y 32269-32282; bones and a torn piece of cloth (32538,32271); ladder up at **32540,32272,9** (to 32540,32273,8) |
| Room 3 (floor -1) | a long winding cave x 32539-32580, y 32203-32275 (trapdoor 411 at 32540,32272,8 back down); **brass-shod chest 28828 at 32542,32236,8** (TibiaWiki "Floor -1" chest 127.30/125.237 = 32542,32237: one square off); ramp 6128 at **32561,32207,8** down to 32561,32208,9 |
| Room 4 (floor -2) | x 32513-32569, y 32158-32248: corridors north and west of the ramp, a loop back up through the rope spot 32561,32246,9 (to 32561,32247,8); **brass-shod chest 28827 at 32567,32157,9** (TibiaWiki "Floor -2" 127.55/125.158); two straw-filled **lairs behind locked doors**: door 5732 at **32559,32195,9** (lair x 32554-32559, y 32191-32194) and door 5732 at **32536,32214,9** (lair x 32532-32541, y 32208-32213, bones and a skull) |
| Quest door | **closed door 6260 at 32531,32176,9** (in `QuestDoorTable`; south side 32531,32177, north side 32531,32175) |
| Trollwut's room | the root room behind it, x 32519-32535, y 32162-32175 (roots, giggle and paxillus mushrooms: picture 6). TibiaWiki's Trollwut mark 127.17/125.167/9 = 32529,32167,9 |
| Den gate | **gate 36547 at 32529,32161,9** (horizontal bars, in `QuestDoorTable`; bars 2185 at 32530/32531,32161); south 32529,32162, north 32529,32160 |
| Trollwut's den | straw floor x 32524-32534, y 32155-32160; **the remains 44350 at 32529,32158,9** (a dead scholar: usable container, unpassable; the "corpse (red circle)" of picture 7); a note at 32530,32156,9 |
| Vocation gates (picture 7) | **Blue / knight**: gate 42313 (vertical bars) at **32523,32156,9**, alcove 32521-32522,32156 (pile of bones 4285 at 32521,32156, broken sword), outside 32524,32156. **Purple / paladin**: gate 36547 at **32527,32154,9**, alcove 32527,32152-32153 (pile of bones at 32527,32152, stuck arrows on the walls), outside 32527,32155. **Orange / sorcerer**: gate 36547 at **32533,32154,9**, alcove 32533,32152-32153 (pile of bones at 32533,32152, electric sparks), outside 32533,32155. **Green / druid**: gate 42313 at **32534,32157,9**, alcove 32535-32536,32157 (pile of bones at 32536,32157, leaves), outside 32533,32157 |
| Benjamin | spawn 32349,32219,7, Thais post office (protection zone); TibiaWiki 126.94/125.219 |
| Test kill spot | 32312,32122,7 (the An Ancient Feud / Venore tests' spot: `main:ok`, no protection zone) |

Every square named above was checked with `mapaudit NEAR`: the arrival squares, the sides of every door and gate,
the alcoves, the spawn squares below: `main:ok`, none in a protection zone, no house; the doors, gates, chests and the
remains themselves are `main:blocked` (expected). The flood fill from the entrance (doors and gates closed) reaches
1,802 squares on floors -1 and -2 and never leaves the den (the troll and orc caves next to it are not connected).

CipSoft's texts on our map (OTBM):

- Entrance note (32506,32282,7): "(A crudely scribbled note) / "Ye who wants to enter here, beware! / No trespassing
  or wild wolves will be after your hide. / You have been warned.""
- Den note (32530,32156,9): "This is my last wish. May someone find me and use my equipment to stop the evil creature
  that poisoned and maddened those wild creatures and - me. / Scholar Thimos" (so the remains are Scholar Thimos and
  the four piles of bones are "his equipment").

Map items (ids in our data; none is in a script today):

| Thing | Id | Notes |
|---|---|---|
| remains of Scholar Thimos | 44350 | container + usable + unpassable, no name anywhere; only here on the map |
| horizontal bar gate | 36547 (open 36548) | `QuestDoorTable` (Canary: "sealed against unwanted intruders" without an action id) |
| vertical bar gate | 42313 (open 42314) | in no door table: using it does nothing today |
| quest door | 6260 (open 6261) | `QuestDoorTable` |
| lair doors | 5732 (locked) | `KeyDoorTable` {5732, 5733, 5734}: "It is locked.", no key exists (no action id) |
| pile of bones | 4285 | container (5), not movable |
| brass-shod chests | 28827, 28828 | containers, unpassable, no name (the same ids stand 37 times on the map, e.g. Falcon Bastion) |
| maddening mushroom | 44180 | **not in items.xml**: the engine names it from appearances.dat ("maddening mushroom", flavour text), weight 0 |

## What real Tibia does and what we have today

**Real Tibia** (TibiaWiki's method and pictures):

1. Hector's greeting offers his {mission}; take it.
2. Go down into the Rabid Wolf Cave (Thais Wolf Den) and kill **20 rabid wolves**, back to Hector ("[This step is
   optional]", TibiaWiki).
3. "After reporting your mission head back into the cave to fight the cause of the rabid disease": one rabid wolf;
   two cave rats; many cave rats and rabid wolves and a chest (2 small health potions); many rabid wolves, and "if the
   gate around X is open you also might encounter up to two Ragged Rabid Wolf".
4. Through the **quest door**: the mini boss **Trollwut** (280 hp). "Killing him while standing inside the quest door
   will not count and you will have to kill him again."
5. North through the **quest gate**: use the corpse to obtain a **Maddening Mushroom**.
6. The gate of your vocation: Blue knight **protection amulet**; Purple paladin **25 poison arrows + 25 burst
   arrows**; Orange sorcerer **10 fire field + 10 energy field + 10 poison field runes**; Green druid **10 intense
   healing + 10 cure poison + 10 destroy field runes**; monk **power ring** (added 2025-04, gate not named).
7. Report to Hector: he asks you to bring the mushroom to **Benjamin** in the Thais depot so he can send it to the
   Edron academy.

**What we have today:** Hector stands at his place with his transcript talk, trades, bank, healing and spells
(N2/N3, `p3_hector_flow`), but his greeting and "started" were cut so they do not mention the mission, and there is
no mission. The den, its doors, gates, chests, remains and reward piles are all on the map, but: **the three
creatures do not exist** (no monster file, no spawn; only their soul cores 49040/49041 are in items.xml), nothing
spawns in the den, the quest door and the den gate are sealed for everyone, the 42313 gates do nothing, the lairs
are locked for good, the remains and the piles of bones open as empty containers, the chests are empty containers.
Benjamin has his transcript talk and no mushroom line.

## The steps

Storages: `Storage.Quest.U13_32.RavenousMadness` (below `RM.*`). `Questline` holds the step:

| Step | Meaning | Set by |
|---|---|---|
| 1 | mission taken: kill 20 rabid wolves | Hector, "yes" |
| 2 | 20 killed: report to Hector | the 20th kill |
| 3 | find the cause (Trollwut's door opens) | Hector, "mission" at step 2 |
| 4 | Trollwut killed: the den gate opens, search the remains | Trollwut's death (credit rule below) |
| 5 | mushroom found: show it to Hector | the remains |
| 6 | bring it to Benjamin | Hector, "mission" at step 5 with the mushroom |
| 7 | done | Benjamin, "yes" with the mushroom |

Level 8 to take the mission (TibiaWiki "lvl 8"), free accounts (D-RM14). The 20 wolves are required (D-RM2).

1. **Take the mission** (Hector, "mission" or "quest"): his offer; "yes" sets `Questline` = 1, `WolfKills` = 0 and
   `Storage.Quest.U8_1.TibiaTales.DefaultStart` = 1 (the Tibia Tales quest shows, as every Tibia Tales NPC does);
   "Your questlog has been updated."
2. **20 rabid wolves**: each "rabid wolf" death credited to the player at step 1 adds 1 (up to 20) and refreshes the
   tracker (set `Questline` = 1 again, no message, as `AncientFeud.refresh`); the 20th sets `Questline` = 2 (the
   engine's "Your questlog has been updated." is the cue). Ragged rabid wolves do not count (TibiaWiki: "Kill 20 x
   Rabid Wolf"; D-RM5).
3. **Report** (Hector at step 2): his report lines; `Questline` = 3 and `TrollwutDoor` = 1 (the key of the quest door
   at 32531,32176,9).
4. **Trollwut**: the door opens for `TrollwutDoor` (Canary's quest door: it opens and the player stands in the
   doorway; it closes behind). Trollwut spawns in the root room (map spawn, 2 minutes). His death credits, by the
   Moon Hunts rule, every player at step 3 who **stands inside his room or den** (x 32513-32536, y 32150-32175, z 9;
   the doorway 32531,32176 is outside: TibiaWiki's note) -> `Questline` = 4, `DenGate` = 1 (the key of the den gate
   32529,32161,9). Players at other steps can still kill him (loot, Bosstiary, Hall of Fame).
5. **The remains** (use 44350): at step 4 "You have found a maddening mushroom." + 44180, `Questline` = 5; at steps 5-6
   without a mushroom in the inventory another one (lost item, D-RM15); otherwise our "nothing" line.
6. **The vocation gate** (use the gate from the den): from step 4, the gate of the player's base vocation (monk: the
   blue knight gate, D-RM10) moves the player into the alcove; used from inside it always moves the player back out;
   any other case: "The door seems to be sealed against unwanted intruders." (Canary's quest door text).
7. **The pile of bones** in the alcove (use 4285): from step 4, once per character (`Reward` = 1): the vocation's
   items with "You have found ..."; too heavy / no room: Canary's "too heavy" text and nothing given; otherwise "The
   pile of bones is empty." (D-RM11).
8. **Report** (Hector at step 5, carrying the mushroom): his lines; `Questline` = 6. The mushroom stays with the player.
9. **Benjamin** (step 6): "mushroom" or "hector" -> his question; "yes" with the mushroom: it is taken, `Questline` = 7.
10. **Brass-shod chests** (any time, anyone): 2 health potions per chest, again 24 hours after it was last opened by
    that character (`ChestUpper`, `ChestLower` hold `os.time()`; D-RM12).
11. **The lair doors**: at startup the two locked doors 5732 become the plain closed door 5733 of the same
    `KeyDoorTable` entry (position and id checked first, logged): anyone can open them; one ragged rabid wolf waits in
    each lair (TibiaWiki: "if the gate ... is open you also might encounter up to two"; D-RM9).

## NPCs

No new NPC, no spawn or look change. `NpcHandler:say` with a table for every multi-part answer (a table is cancelled
on walk-away; a single string is sent a second later).

### Hector the Mentor (`npc/hector_the_mentor.lua`, 32476,32286,7)

- Greeting -> TibiaWiki's full line (with {mission}); "started" -> TibiaWiki's full line; `npcConfig.voices` = { interval
  15000, chance 50, "Be careful out there!" } (TibiaWiki sound). The header comment loses "not built yet".
- **The bank swallows answers today:** his `CALLBACK_ON_SAY` hands every message to the bank while the player's topic is
  not 0 and then returns false (no keyword, no default callback). The bank uses topics 1-22 and 122-128. The quest uses
  topic **200** (`RM.TOPIC_OFFER`) and the guard becomes "route to the bank only when the topic is 1-199 or the
  message has 'transfer'" (`if (topic == 0 or topic >= 200) and not MsgContains(message, "transfer") then return true end`).
- `creatureSayCallback` (the default callback, after the keywords): first `if RavenousMadness.onHector(npc, creature,
  message, npcHandler) then return true end`, then the bank as today. No existing keyword is a quest word ("mission",
  "quest", "yes", "no" at topic 200).

| Trigger | Answer | Changes |
|---|---|---|
| greeting | (W) "Hail, traveller and welcome! I can help you getting {started}, offer various {services} or you can assist me on my {mission}, what shall it be." | - |
| "started" | (W) "Besides all of the {services} I can provide, I am also on a {mission} I could need some help with. The cave near here could be just what an aspiring adventurer needs. There are also many fellow adventurers in Tibia, don't hesitate to ask them for help or even join forces with others to overcome the many perils of this world!" | - |
| "mission"/"quest", no step, level < 8 | (ours) "That cave is too dangerous for you yet. Come back when you have reached level 8." | - |
| "mission"/"quest", no step, level 8+ | (ours) { "Some of my students from the Edron Academy were studying the rocks deep in the cave east of here, when rabid wolves fell upon them. ...", "The others ran for the exit, but only I made it out. I was the slowest of us all and had not gone far into the hole. ...", "Those wolves are not natural, traveller. Something has driven them mad. Will you go down and slay twenty of these rabid wolves?" } | topic 200 |
| "yes", topic 200 | (ours + W) "Thank you, traveller! The entrance is just east of here. Be careful out there!" | step 1, kills 0, DefaultStart 1, topic 0 |
| "no", topic 200 | (ours) "I understand. Come back if you change your mind." | topic 0 |
| "mission", step 1 | (ours) "You have slain %d of twenty rabid wolves so far. The entrance is just east of here." | - |
| "mission", step 2 | (ours) { "Twenty rabid wolves! Well done, traveller. But wolves do not go mad on their own. Something deeper in that cave must be the cause. ...", "Please go back down and find it. The door deep in the cave will open for you now." } | step 3, `TrollwutDoor` 1 |
| "mission", step 3 | (ours) "Something deep in that cave drives the wolves mad. Find it and put an end to it." | - |
| "mission", step 4 | (ours) "A troll set the wolves on my students? There must be more to it. Search the place where that brute lived." | - |
| "mission", step 5, carries 44180 | (ours) { "A mushroom? Let me see... it is infested! This must be what drove the poor beasts mad. ...", "The academy in Edron must study it. Please take it to Benjamin at the post office in Thais. He will send it to Edron." } | step 6 |
| "mission", step 5, no mushroom | (ours) "You found the cause, you say? Then bring it to me. Search the place where that brute lived again." | - |
| "mission", step 6 | (ours) "Please take the maddening mushroom to Benjamin at the post office in Thais. He will send it to the academy in Edron." | - |
| "mission", step 7 | (ours) "Thanks to you, the academy can study that mushroom now. My students can rest in peace." | - |

Every other line of Hector stays as it is (W transcript, `p3_hector_flow`).

### Benjamin (`npc/benjamin.lua`, 32349,32219,7)

His file has no N3 block; `creatureSayCallback` (the default callback, today only "measurements" of the Postman
Missions): first `if RavenousMadness.onBenjamin(npc, creature, message, npcHandler) then return true end`. No root
keyword "yes", "no", "mushroom" or "hector" exists. Topic 1 for the question (his file only ever sets 0).

| Trigger | Answer | Changes |
|---|---|---|
| "mushroom" or "hector", step 6 | (ours) "A parcel from Hector for the academy in Edron? Oh yes, he told me about it... I think. Shall I send that mushroom for you?" | topic 1 |
| "yes", topic 1, carries 44180 | (ours) "There, it is on its way to Edron. Hector will be pleased." | mushroom taken, step 7, topic 0 |
| "yes", topic 1, no mushroom | (ours) "Hmm, I don't see any mushroom. Did you forget it?" | topic 0 |
| "no", topic 1 | (ours) "As you wish." | topic 0 |
| "mushroom"/"hector", any other step | no answer (falls through as today) | - |

Everything else of Benjamin stays (C transcript).

### Every line of the two NPCs, by source

| NPC | Line | Source |
|---|---|---|
| Hector | greeting, "started", "Be careful out there!" | W (Hector The Mentor/Transcripts, Hector The Mentor) |
| Hector | trade, services, banking, name, job, time, thais, edron, spectulus, tibianus, eclesius, excalibug, temple, farewell, heal, spells | as today (W, TibiaWiki BR, Canary's bank/teacher texts) |
| Hector | every mission line in the table above | **ours** (D-RM1) |
| Benjamin | all existing lines | as today (C) |
| Benjamin | the four mushroom lines | **ours** (D-RM1) |

## Storages (new block U13_32 = 47971-47990, proven free; this quest takes 47971-47977)

Canary has no 13.32 block: `U13_20` reserves 47952-47970 (only 47952 used, Rotten Blood's door) and the next block is
`U14_15` (49101-49150); upstream Canary `main` has the same blocks (checked 2026-10-04). So a new block right after
U13_20, inside the `Quest = {` table, before `U14_15`:

```lua
		U13_32 = { -- update 13.32 - Reserved Storages 47971 - 47990 (LunarisOT: Canary has no 13.32 block)
			RavenousMadness = { -- LunarisOT (2026-10): Hector the Mentor's quest (data-otservbr-global/lib/quests/ravenous_madness.lua)
				Questline = 47971, -- steps 1-7 (Tibia Tales mission "Ravenous Madness")
				WolfKills = 47972, -- 0-20 rabid wolves at step 1
				TrollwutDoor = 47973, -- 1: the quest door 32531,32176,9 opens (door_quest.lua key)
				DenGate = 47974, -- 1: the gate 32529,32161,9 to Trollwut's den opens (door_quest.lua key)
				Reward = 47975, -- 1: Scholar Thimos' equipment taken (one vocation reward)
				ChestUpper = 47976, -- os.time() the brass-shod chest 32542,32236,8 was last opened
				ChestLower = 47977, -- os.time() the brass-shod chest 32567,32157,9 was last opened
			},
		},
```

47978-47990 stay free for this update. Not touched by the other designs written tonight (44001-44061, 45150-45179).

**Proof that 47971-47990 is free (2026-10-04):**
- `tools/storage-check.php` with `DUMP_PATHS=1`: 2,626 defined paths; the only value between 47940 and 48100 is
  `Storage.Quest.U13_20.RottenBlood.AccessDoor = 47952`. Normal run: 0 missing references.
- `Select-String` (not ripgrep) over every `*.lua`, `*.xml`, `*.json`, `*.toml` under `server\data`,
  `server\data-otservbr-global`, `server\data-canary`, `deploy\server-overrides` and `deploy\tests` (8,104 files) for
  47971-47990 as whole numbers: 20 hits, all item ids (soul cores 47973, 47981, 47984-47990 in `items.xml`, and 47990 as
  loot in `exotic_bat.lua`); no computed key (`4797x +`, `479xx -`) anywhere; the "4797"/"4799" hits are dirt item ids.
- Database: `SELECT COUNT(*) FROM player_storage WHERE key BETWEEN 47953 AND 48100` = 0 (27 characters in the DB).
- Mission id 58001 and the name "Ravenous Madness": unused in every catalog file (both copies).

Also used (existing): `Storage.Quest.U8_1.TibiaTales.DefaultStart` (41472), set to 1 at step 1 as every Tibia Tales NPC
does (0 rows in the DB today).

## Items and creatures

### New monsters (TibiaWiki stats; D-RM7)

| | Rabid Wolf | Ragged Rabid Wolf | Trollwut |
|---|---|---|---|
| File | `monster/mammals/rabid_wolf.lua` | `monster/mammals/ragged_rabid_wolf.lua` | `monster/quests/ravenous_madness/trollwut.lua` |
| description | "a rabid wolf" | "a ragged rabid wolf" | "Trollwut" (no article) |
| look type | 27 (CipSoft static data) | 1684 | 15 |
| race id / list | 2417, Bestiary Mammal | 2418, Bestiary Mammal | 2419, **Bosstiary Bane** (`bossRaceId = 2419, bossRace = RARITY_BANE`, D-RM6) |
| Bestiary | Easy: toKill 500, FirstUnlock 25, SecondUnlock 250, CharmsPoints 15, Stars 2, Occurrence 1 (uncommon) | the same | - |
| hp / exp | 75 / 90 | 120 / 126 | 280 / 250 |
| speed | 90 | 105 | 63 (TibiaWiki blank: the troll's) |
| defenses | defense 5, armor 1, mitigation 0.08 | defense 5, armor 3, mitigation 0.12 | defense 10, armor 6, mitigation 0.20 (blank on TibiaWiki: the troll's) |
| attack | melee 0-30 | melee 0-50 | melee 0-55 |
| elements | fire -10, ice -10 (110 %), the rest 0 | fire -10, ice -10 | all 0 (TibiaWiki "100%?") |
| flags | not summonable/convinceable, illusionable, not pushable, pushes items, avoids fire/energy/poison, `rewardBoss = false` | the same | the same, `rewardBoss = false` (loot in the corpse) |
| corpse | dead wolf **5968** (wolf look) | **44187** (new items.xml chain, D-RM16) | dead troll **5960** |
| voices (W) | "*Grrrowl*", "*Yaaaaaoooooh!*", "*Grrrrrr*" | "*RRRROAAARRR!!!*", "*GRRRRR!!*", "*AOOOOOUUUH!*" | "Hrrrrngh, humans!!!", "FOOD FOR MY WOLVES!!!", "SICK'EM!!!" (yell) |
| events | `monster.events = { "RavenousMadnessDeath" }` | none | `monster.events = { "RavenousMadnessDeath" }` |
| Locations (Bestiary text, ours) | "Thais Wolf Den, east of Hector the Mentor's camp south-east of Thais." | the same | - |

Loot by id (Canary chance out of 100,000; chances = TibiaWiki loot statistics, version 14.00; counts = TibiaWiki
infobox, except where the statistics' average says otherwise):

| Creature | Loot |
|---|---|
| Rabid Wolf | gold coin 3031 52,080 max 18 (avg 9.66 = 1-18); arrow 3447 51,390 max 9; meat 3577 24,940; small health potion 7876 10,640; wolf paw 5897 8,770; mana potion 268 4,930 |
| Ragged Rabid Wolf | arrow 3447 75,640 max 9; ham 3582 59,440; gold coin 3031 59,320 **max 25** (avg 13.1; the infobox says 1-19, D-RM7); meat 3577 40,190; small health potion 7876 18,510; health potion 266 10,840; mana potion 268 10,110; wolf tooth chain 3012 8,770; wolf paw 5897 7,670 |
| Trollwut | bunch of troll hair 9689 100,000; platinum coin 3035 100,000 (1); rope 3003 7,460; studded club 3336 7,460 |

Soul cores need no loot line (`ondroploot_soul_core.lua` finds "rabid wolf soul core" 49040 / "ragged rabid wolf soul
core" 49041 by name for fiendish creatures). The daily boosted creature, Bestiary, Hall of Fame lists pick the new
races up by themselves.

### items.xml (both copies)

```xml
<item id="44180" article="a" name="maddening mushroom">
	<attribute key="primarytype" value="quest items"/>
	<attribute key="weight" value="10"/>
</item>
<item id="44184" article="a" name="dead ragged rabid wolf">
	<attribute key="decayTo" value="0"/>
	<attribute key="duration" value="60"/>
</item>
<item id="44185" article="a" name="dead ragged rabid wolf">
	<attribute key="containerSize" value="10"/>
	<attribute key="decayTo" value="44184"/>
	<attribute key="duration" value="300"/>
	<attribute key="fluidSource" value="blood"/>
</item>
<item id="44186" ... the same, decayTo 44185, duration 300 ...>
<item id="44187" ... the same, decayTo 44186, duration 10 ...>
```

Why 44187: the 15.11 appearances have a black wolf corpse group 44184-44187 (flags: bones, container, container,
fresh unmovable corpse: the pattern of other 13.x corpses such as the elder bloodjaw 43666-43669) right next to the
maddening mushroom 44180, unused by any monster file, and drawn (`tools/creatureimages`) it matches look type 1684, a
black wolf. No source names it (TibiaWiki has no corpse page): to confirm by sight in game (D-RM16). Fallback: corpse
5968 and no 4418x entries.

### Spawns (`world/otservbr-monster.xml`, both copies; D-RM8)

All squares `main:ok` (NEAR). Format as the file: one `<monster centerx centery centerz radius>` per line below, the
creature at offset 0,0 with `z` = the floor.

| Room | Creature | Squares | radius | spawntime |
|---|---|---|---|---|
| 1 (floor -1) | Rabid Wolf | 32514,32282,8 | 3 | 90 |
| 2 (floor -2) | Cave Rat | 32527,32279,9; 32537,32272,9 | 2 | 90 |
| 3 (floor -1) | Rabid Wolf | 32546,32270,8; 32551,32241,8; 32566,32208,8; 32563,32257,8 | 3 | 90 |
| 3 (floor -1) | Cave Rat | 32558,32221,8; 32550,32263,8; 32566,32230,8; 32556,32250,8 | 2 | 90 |
| 4 (floor -2) | Rabid Wolf | 32532,32184,9; 32547,32187,9; 32563,32190,9; 32549,32197,9; 32533,32216,9; 32557,32210,9 | 3 | 90 |
| 4, lairs | Ragged Rabid Wolf | 32557,32192,9 (lair behind 32559,32195); 32537,32210,9 (lair behind 32536,32214) | 1 / 2 | 90 |
| Trollwut's room | Trollwut | 32525,32167,9 | 4 | 120 (D-RM6) |

11 rabid wolves, 6 cave rats, 2 ragged rabid wolves, Trollwut. `otservbr-monster.xml` has **no override copy yet** and
the Child of Destiny design (`deploy/quests/isle-of-destiny.md`) adds spawns to it too: the chat that builds second
adds its blocks to the file the first one wrote; the override is a full copy of `server\`'s file (9.6 MB).

## Quest Log (a **Tibia Tales** mission, id 58001; catalog 058 not used, D-RM3)

Real Tibia lists this quest under **Tibia Tales** (TibiaWiki "log = Tibia Tales"; the client's Cyclopedia list has no
"Ravenous Madness"). `lib/core/quests/catalog/031_tibia_tales.lua` (no override copy yet: create it) gets mission
**[17]**: the quest code counts missions with `#quest.missions`, so the index must follow [16] without a gap; the
commented "Nomads Land" placeholder below it becomes `-- [18]`.

```lua
		[17] = {
			name = "Ravenous Madness",
			storageId = Storage.Quest.U13_32.RavenousMadness.Questline,
			missionId = 58001,
			startValue = 1,
			endValue = 7,
			states = {
				[1] = function(player) return RavenousMadness.questLog(player, 1) end,
				-- ... [2] to [7] the same
			},
		},
```

Texts (ours, D-RM3; `\n\n` between paragraphs, the Quest Log wraps):

| Step | Text |
|---|---|
| 1 | Rabid wolves attacked Hector the Mentor's students in the cave east of his camp, south-east of Thais. He asked you to slay twenty of them. / Rabid wolves slain: n of 20 |
| 2 | You slew twenty rabid wolves. Tell Hector the Mentor. |
| 3 | Hector the Mentor thinks something deep in the wolf cave drives the wolves mad. Find the cause and put an end to it. The door deep in the cave is open to you now. |
| 4 | You defeated Trollwut, the troll who set the mad wolves on the students. North of his room lie the remains of a scholar: search them. / + the equipment line |
| 5 | You found a maddening mushroom on the scholar's remains. Show it to Hector the Mentor. / + the equipment line |
| 6 | Hector the Mentor asked you to bring the maddening mushroom to Benjamin at the post office in Thais. He will send it to the academy in Edron. / + the equipment line |
| 7 | Benjamin sent the maddening mushroom to the academy in Edron. Hector the Mentor thanks you for your help. |
| equipment line (4-6) | not taken: "The scholar's equipment waits behind the barred gates. Take what fits your vocation." / taken: "You took the scholar's equipment." |

Each step change sends the engine's "Your questlog has been updated."; kills and the equipment refresh the tracker by
setting the step again (no message).

## Rewards

| What | Who | Items | Notes |
|---|---|---|---|
| Scholar Thimos' equipment (once per character) | knight (blue gate) | protection amulet 3084 (its 250 charges from items.xml) | TibiaWiki |
| | paladin (purple) | 25 poison arrows 3448 + 25 burst arrows 3449 | TibiaWiki |
| | sorcerer (orange) | 10 fire field runes 3188 + 10 energy field runes 3164 + 10 poison field runes 3172 | TibiaWiki; runes are cumulative in 15.11 (one stack of 10 each) |
| | druid (green) | 10 intense healing runes 3152 + 10 cure poison runes 3153 + 10 destroy field runes 3148 | TibiaWiki |
| | monk (blue gate) | power ring 3050 | TibiaWiki (gate: D-RM10) |
| Brass-shod chests (each, every 24 h per character) | anyone | 2 health potions 266 | TibiaWiki "Brass-Shod Chest" (the quest page says small health potions; D-RM12) |
| Trollwut | his killers | his corpse loot; a Bosstiary kill; Hall of Fame's first three kills (automatic for every Bosstiary boss) | - |

Messages: "You have found a protection amulet." / "You have found 25 poison arrows and 25 burst arrows." / ... (the
"You have found ..." form of Canary's quest chests, `quest_reward_common.lua`); too heavy or no room: Canary's
`checkWeightAndBackpackRoom` and its text, nothing given, no storage set. No experience, no gold, no achievement (none
exists for this quest), no outfit; Hector and Benjamin give nothing (D-RM13). Not in `HallOfFame.quests`.

## Code (every file in both `server\` and `deploy\server-overrides\`, same relative path)

New:
- `data-otservbr-global/lib/quests/ravenous_madness.lua`: global `RavenousMadness` (`RM`):
  `STORAGE` (the block above), `STEP` (TAKEN 1 ... DONE 7), `LEVEL = 8`, `KILLS_NEEDED = 20`, `TOPIC_OFFER = 200`,
  `CHEST_REST = 24 * 60 * 60`, `ITEM` (MUSHROOM 44180, REMAINS 44350, BONES 4285, CHEST_UPPER 28828, CHEST_LOWER
  28827, GATE_H 36547, GATE_V 42313, HEALTH_POTION 266), `POS` (remains, the two chests, the two lair doors, the
  boss area from 32513,32150,9 to 32536,32175,9), `GATES` (knight / paladin / sorcerer / druid: gate square, item id,
  inside square, outside square, base vocations `{4, 9}` / `{3}` / `{1}` / `{2}`), `BONES` (square -> base vocations and
  items: 1 sorcerer, 2 druid, 3 paladin, 4 knight, 9 monk), `LINES` (every NPC line and message of this file, so NPC
  files and tests share one copy) and the functions `step`, `kills`, `refresh`, `take`, `inBossArea(pos)`,
  `onDeath(monster)` (guard: no master, not Soul Pit; "rabid wolf" -> `MoonHunts.creditedPlayers` at step 1, below 20;
  "trollwut" -> the same list filtered by step 3 and `inBossArea(player:getPosition())`), `onHector(npc, creature,
  message, npcHandler)` and `onBenjamin(...)` (return true when they answered), `onRemains(player, item)`,
  `onGate(player, item, gate)`, `onBones(player, item)`, `onChest(player, item, key)`, `questLog(player, step)`,
  `startup()` (the lair doors).
- `data-otservbr-global/scripts/quests/ravenous_madness/ravenous_madness_kills.lua`: `CreatureEvent("RavenousMadnessDeath")`
  onDeath -> `RavenousMadness.onDeath(monster)`. (The monster files name it in `monster.events`, so the spawned ones
  carry it; no startup registration needed. Unique name: the first registered CreatureEvent name wins.)
- `.../ravenous_madness_places.lua`: one `Action()` with `:position(pos)` for the remains, the four vocation gates, the
  four piles of bones and the two chests (never pass an item id to `:position`, it would create the item); `onUse`
  checks `item.itemid` against the expected id first (a position action fires for any item used on that square;
  otherwise return false), then calls the `RM.on*` function. Position actions win over the id action of
  `quest_door.lua` (Canary's `Actions::getAction` looks positions up first), so the two 36547 vocation gates are ours
  while the den gate keeps the standard quest door. `GlobalEvent("RavenousMadnessStartup")` onStartup ->
  `RM.startup()`: for each lair door, `Tile(pos):getItemById(5732)` -> `transform(5733)`, logs what it did or that the
  door was not found.
- `data-otservbr-global/monster/mammals/rabid_wolf.lua`, `ragged_rabid_wolf.lua`,
  `monster/quests/ravenous_madness/trollwut.lua` (the tables above; loot by id).

Changed:
- `lib/core/storages.lua`: the `U13_32` block.
- `lib/quests/quest.lua`: `dofile(DATA_DIRECTORY .. "/lib/quests/ravenous_madness.lua")` with a LunarisOT comment.
- `lib/core/quests/catalog/031_tibia_tales.lua`: mission [17] (+ the placeholder comment renumbered).
- `startup/tables/door_quest.lua` (`QuestDoorAction`, list form `itemPos = { { ... } }`, as `loadLuaMapAction` reads
  `#value.itemPos`):
  `[Storage.Quest.U13_32.RavenousMadness.TrollwutDoor] = { itemId = 6260, itemPos = { { x = 32531, y = 32176, z = 9 } } }`
  and `[Storage.Quest.U13_32.RavenousMadness.DenGate] = { itemId = 36547, itemPos = { { x = 32529, y = 32161, z = 9 } } }`.
- `npc/hector_the_mentor.lua`: greeting, "started", voices, the ON_SAY guard, the call in `creatureSayCallback`, the
  header comment.
- `npc/benjamin.lua`: the call in `creatureSayCallback`.
- `world/otservbr-monster.xml`: the spawns (new override copy, see above).
- `data/items/items.xml`: 44180, 44184-44187.
- `deploy/tests/p3_hector_flow.lua`: its greeting check (line 112) and "started" check (line 116) expect the full W
  lines now.

Unchanged: the map, `doors.lua`, the door scripts, the reward chest, Moon Hunts (only called), Hector's trades, bank,
spells and healing.

**PATCHES.md row** (`deploy/PATCHES.md`, next to the An Ancient Feud / Venore Daily Tasks rows):
`data-otservbr-global/lib/quests/ravenous_madness.lua` (new), `scripts/quests/ravenous_madness/*.lua` (new: kill
counter; the remains, vocation gates, piles of bones, brass-shod chests; the lair doors at startup),
`monster/mammals/rabid_wolf.lua`, `monster/mammals/ragged_rabid_wolf.lua`, `monster/quests/ravenous_madness/trollwut.lua`
(new), `lib/core/quests/catalog/031_tibia_tales.lua`, `lib/quests/quest.lua`, `lib/core/storages.lua`
(`U13_32.RavenousMadness` 47971-47977), `startup/tables/door_quest.lua`, `npc/hector_the_mentor.lua`, `npc/benjamin.lua`,
`world/otservbr-monster.xml`, `data/items/items.xml`; `deploy/tests/rm*.lua`, `deploy/tests/p3_hector_flow.lua` |
**Ravenous Madness** (Hector the Mentor's quest, patch 13.32; design and sources `deploy/quests/ravenous-madness.md`).
Canary's datapack had the Thais Wolf Den on the map with every door, gate, chest and the scholar's remains, but no
rabid wolves, no Trollwut, no spawns and no quest: the quest door and gates were sealed for everyone. Rabid Wolf,
Ragged Rabid Wolf and Trollwut (TibiaWiki stats and loot statistics, CipSoft's look types and race ids), 20 spawns;
Hector's mission (20 rabid wolves by the Moon Hunts kill rule, the cause, Trollwut credited only inside his room),
the maddening mushroom, Scholar Thimos' vocation rewards behind the four gates, Benjamin sends the mushroom to Edron;
Tibia Tales mission "Ravenous Madness"; the brass-shod chests (2 health potions a day); the lair doors open. Hector's
greeting and "started" now TibiaWiki's full lines; his bank no longer swallows other answers. Tests rm1-rm7.

## Tests (Bot Tester 1; one per `run.ps1` call: `run.ps1 -Bots 1 -Seconds <n> rmX`)

Habits from `deploy/tests/af_lib.lua`, the Venore design and the memory notes. Bot Tester 1 is a level 48 knight
(DB: level 48, vocation 4): the den's creatures hit at most 55, so short visits are safe, but it still never stays
there: places are visited inside one tick where possible (`AFT.visit`), kills are made from Lua on a creature created
next to the bot with `doTargetCombatHealth(bot:getId(), monster, ...)` (the death is processed a moment later:
`t.after(200)` before checking), at 32312,32122,7 unless the place matters. Record and restore: experience (take back
exactly what was gained, `removeExperience(gained, false)`), the storages 47971-47977 and 41472 (all -1 today), the
Bestiary storages 61305000 + 2417 / 2418 / 56 (cave rat), the Bosstiary 61305000 + 2419, the shielding skill and
tries, the weapon proficiency kv of the bot's weapon, items 44180 / 266 / the reward items, the quest tracker
(`AFT.forgetTracker` with "Tibia Tales"). Other vocations are faked for the bot only (`rawset(Player, "getVocation",
...)` returning `Vocation(id)` for the bot's id, restored right after; the same trick for `getLevel` = 7).

`deploy/tests/rm_lib.lua` (new): `KEYS`, `reset(bot)`, `snapshot(bot)` / `restore(bot, snap)`, `fakeVocation(bot,
baseId)`, `fakeLevel(bot, n)`, `kill(bot, name, pos)` (create + kill + returns the gained experience), loads
`af_lib.lua` (`visit`, `captureMessages`, `handlers`, `npcsNear`, `moveNpcs`, `forgetTracker`) and `n3_lib`.

| Test | Covers |
|---|---|
| `rm1_hector` | Hector in place (n3_lib): the W greeting and "started"; level 7 -> refusal; the offer (3 messages), "no"; offer, "yes": step 1, kills 0, DefaultStart 1, "Your questlog has been updated."; "quest" = "mission"; step 1 line with "7 of twenty" (kills set to 7); steps 2 (two messages, step 3, `TrollwutDoor` 1), 3, 4, 5 with and without the mushroom (step 6 only with it, the mushroom stays), 6, 7. A bank answer still works (deposit, "yes") and a quest topic never reaches the bank (offer, then "yes" gives the quest answer). Everything restored |
| `rm2_kills` | At 32312,32122,7: a rabid wolf counts at step 1 (+1, tracker refresh, no message), not at steps 0/2/3; a ragged rabid wolf never; a summon's kill counts for its master, a summoned rabid wolf's death never; the 20th sets step 2 (message); never above 20. Trollwut at step 3: killed at the test spot -> no credit (outside the area); in his room (short visit to 32525,32170,9, created beside the bot, killed, `t.after(200)`, back) -> step 4, `DenGate` 1; in the doorway (door opened, bot on 32531,32176,9, Trollwut created at 32531,32175) -> no credit; at step 1 in the room -> no step change. Experience, Bestiary, Bosstiary, skill, proficiency restored |
| `rm3_doors` | After startup: 6260 at 32531,32176,9 has action id 47973, 36547 at 32529,32161,9 has 47974; the lair doors are 5733 (not 5732) and open on use (key_door). `quest_door.lua` (captured) without the key -> sealed text, with it -> opens, the bot stands in the doorway, the door closes when it leaves. The vocation gates (captured places script, real map items): step 3 -> sealed; step 4 knight -> blue gate moves it in, from inside -> out; knight at the purple gate -> sealed; faked paladin / sorcerer / druid at theirs -> in and out; faked monk -> the blue gate only |
| `rm4_rewards` | The remains: step 3 -> our "nothing" line; step 4 -> mushroom + step 5 (message); step 5 carrying -> nothing; steps 5/6 without -> another. The piles of bones, each vocation (faked): the exact items and counts (amulet charges 250, rune stacks of 10, arrows 25 + 25, the ring), `Reward` 1, again -> "The pile of bones is empty."; another vocation's pile -> empty; free capacity faked to 0 -> too heavy, nothing given, `Reward` stays -1. The chests: 2 health potions and the time stored; again -> "empty" line; time set 24 h + 1 s before the real `os.time()` -> potions again. All items removed |
| `rm5_benjamin` | Benjamin in place (post office, protection zone): greeting unchanged; at step 6 with the mushroom "mushroom" -> question, "no" -> line; "hector" -> question, "yes" -> mushroom taken, step 7 (message); step 6 without -> "yes" -> line; at step 5 "mushroom" -> no quest answer; "job" and "measurements" unchanged |
| `rm6_spawns` | Right after a restart: `Game.getSpectators` over the den (floors 8 and 9, x 32500-32582, y 32150-32290): 11 rabid wolves, 6 cave rats, 2 ragged rabid wolves, 1 Trollwut (by name); every rabid wolf and Trollwut carries the death event (`getEvents(CREATURE_EVENT_DEATH)`); `MonsterType` race ids 2417/2418/2419, Trollwut `isBoss`, corpses 5968/44187/5960; `ItemType(44180)` name "maddening mushroom", weight 10; 44187 decays to 44186 |
| `rm7_full` | The whole quest in one run with the real handlers (offer, 20 kills, report, door, Trollwut in his room, gate, remains, blue gate and bones, Hector, Benjamin), then everything restored |

Then: `p3_hector_flow` (updated greeting / started), `deploy/tests/npc-regression.ps1` (Hector, all cities),
`p3_moon_hunts` (kill credit function), a clean startup (0 warnings/errors: no "Wrong item id" from
`loadLuaMapAction`, no "Duplicate item name", the startup line about the two lair doors),
`tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
= 0 missing, a full `tools\mapaudit` run (the new Position literals: the remains, gates, chests and doors show as
`main:blocked`, expected; everything else and the 20 spawns `main:ok`).

## Decisions made for the owner (delegated 2026-10-04, to confirm)

- **D-RM1** Hector's mission lines and Benjamin's four mushroom lines are ours: no source has them (TibiaWiki's
  transcript stops at the greeting, CipSoft's transcripts have no Hector, Benjamin's has no mushroom). They follow
  TibiaWiki's legend (the students' geological studies, only Hector got out as the slowest) and the map's notes.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM2** The 20 rabid wolves are required: the quest door opens only after the report. TibiaWiki marks the step
  "[This step is optional]" without saying what skipping it does; requiring it keeps level 8 players from walking
  straight into Trollwut. Alternative: give `TrollwutDoor` at step 1 and let Hector accept the report at any time.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM3** The Quest Log entry is a **Tibia Tales** mission "Ravenous Madness" (id 58001), as in real Tibia, with our
  texts; catalog file 058 stays unused (alternative: an own quest "Ravenous Madness" in `058_ravenous_madness.lua`,
  same states, start storage = `Questline`). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM4** Storages in a new `U13_32` block 47971-47990 right after `U13_20` (Canary has no 13.32 block), using
  47971-47977. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM5** Kill credit by the Moon Hunts rule; only "rabid wolf" counts for the 20; Trollwut credits only players at
  step 3 standing inside his room or den when he dies (TibiaWiki's doorway note). *(decided for the owner (delegated
  2026-10-04), to confirm)*
- **D-RM6** Trollwut: a regular map spawn in his room, 2 minutes; Bosstiary Bane; speed, armor and defense of the
  troll (TibiaWiki leaves them blank); all elements neutral. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM7** Creature stats from TibiaWiki; loot chances from TibiaWiki's 14.00 loot statistics; the ragged rabid
  wolf's gold up to 25 (statistics) instead of 19 (infobox). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM8** Spawns: 11 rabid wolves, 6 cave rats, 2 ragged rabid wolves, Trollwut; 90 s; squares picked by us along
  TibiaWiki's room order. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM9** The two locked lair doors become ordinary doors at startup (anyone opens them) with one ragged rabid wolf
  in each lair. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM10** The vocation gates move the player in and out (no door state); they open from step 4 for the matching
  base vocation; monks use the blue (knight's) gate (the map has four alcoves; TibiaWiki names no monk gate).
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM11** One vocation reward per character, TibiaWiki's items, the power ring for monks. *(decided for the owner
  (delegated 2026-10-04), to confirm)*
- **D-RM12** Each brass-shod chest gives 2 health potions every 24 hours per character (TibiaWiki "Brass-Shod
  Chest"), not the quest page's 2 small health potions. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM13** No experience, gold or achievement from Hector or Benjamin (none is documented); Trollwut enters the
  Hall of Fame like every Bosstiary boss. *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM14** Level 8 to take the mission (TibiaWiki), free accounts; anyone can enter the den.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM15** A lost mushroom: the remains give another at steps 5-6 when the player carries none.
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM16** Corpses: rabid wolf the dead wolf 5968, Trollwut the dead troll 5960, ragged rabid wolf the black wolf
  corpse 44187-44184 with new items.xml entries named "dead ragged rabid wolf" (by look; fallback 5968).
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM17** Hector answers "quest" like "mission". *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM18** The quest door and the den gate stay open for the character after the quest (Trollwut can be fought
  again; the reward stays once). *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM19** The maddening mushroom gets an items.xml entry with TibiaWiki's weight (0.10 oz).
  *(decided for the owner (delegated 2026-10-04), to confirm)*
- **D-RM20** Hector's greeting and "started" become TibiaWiki's full lines, and he gets his sound "Be careful out
  there!". *(decided for the owner (delegated 2026-10-04), to confirm)*

## Lines written by us (to confirm)

| Where | Line |
|---|---|
| Hector, level < 8 | "That cave is too dangerous for you yet. Come back when you have reached level 8." |
| Hector, offer (3 messages) | "Some of my students from the Edron Academy were studying the rocks deep in the cave east of here, when rabid wolves fell upon them. ..." / "The others ran for the exit, but only I made it out. I was the slowest of us all and had not gone far into the hole. ..." / "Those wolves are not natural, traveller. Something has driven them mad. Will you go down and slay twenty of these rabid wolves?" |
| Hector, yes | "Thank you, traveller! The entrance is just east of here. Be careful out there!" (the last sentence is his TibiaWiki sound) |
| Hector, no | "I understand. Come back if you change your mind." |
| Hector, step 1 | "You have slain %d of twenty rabid wolves so far. The entrance is just east of here." |
| Hector, step 2 (2 messages) | "Twenty rabid wolves! Well done, traveller. But wolves do not go mad on their own. Something deeper in that cave must be the cause. ..." / "Please go back down and find it. The door deep in the cave will open for you now." |
| Hector, step 3 | "Something deep in that cave drives the wolves mad. Find it and put an end to it." |
| Hector, step 4 | "A troll set the wolves on my students? There must be more to it. Search the place where that brute lived." |
| Hector, step 5 with the mushroom (2) | "A mushroom? Let me see... it is infested! This must be what drove the poor beasts mad. ..." / "The academy in Edron must study it. Please take it to Benjamin at the post office in Thais. He will send it to Edron." |
| Hector, step 5 without | "You found the cause, you say? Then bring it to me. Search the place where that brute lived again." |
| Hector, step 6 | "Please take the maddening mushroom to Benjamin at the post office in Thais. He will send it to the academy in Edron." |
| Hector, step 7 | "Thanks to you, the academy can study that mushroom now. My students can rest in peace." |
| Benjamin, question | "A parcel from Hector for the academy in Edron? Oh yes, he told me about it... I think. Shall I send that mushroom for you?" |
| Benjamin, yes | "There, it is on its way to Edron. Hector will be pleased." |
| Benjamin, yes without | "Hmm, I don't see any mushroom. Did you forget it?" |
| Benjamin, no | "As you wish." |
| The remains, nothing to find | "You find nothing else of use." |
| The brass-shod chest within 24 h | "The chest is empty." (the item has no name to use Canary's "The <name> is empty.") |
| Bestiary "Locations" | "Thais Wolf Den, east of Hector the Mentor's camp south-east of Thais." |
| Quest Log | every text in the Quest Log table |

Canary's standard texts reused (not ours): "You have found ...", the too-heavy text, "The pile of bones is empty.",
"The door seems to be sealed against unwanted intruders.", "Your questlog has been updated.".

## Findings (for the tracker)

1. **The whole quest area is on our map but dead:** no rabid wolves, ragged rabid wolves or Trollwut exist in the
   datapack (only their soul cores), nothing spawns in the den, the quest door 6260 and the den gate 36547 have no
   action id (sealed for everyone), the 42313 gates do nothing, the lair doors are locked without a key. The den's two
   Bestiary entries and the Bosstiary entry are impossible today.
2. **Hector's bank swallows other answers:** his `CALLBACK_ON_SAY` passes every message to the bank while any topic is
   set and returns false, so no future yes/no of his can work without the guard above.
3. **Tibia Tales missions must stay contiguous** (`#quest.missions` in `data/libs/functions/quests.lua`): a mission
   added after the commented [17] as [18] would never show.
4. **`otservbr-monster.xml` has no override copy** and two designs add spawns to it (this one, Child of Destiny):
   coordinate (see Spawns).
5. **Nameless map objects:** the brass-shod chests 28827/28828 (37 on the map, also Falcon Bastion) and the remains
   44350 have no name in items.xml or appearances.dat: "You see nothing special"-style looks. Name them later
   (TibiaWiki: "Brass-Shod Chest").
6. **TibiaWiki disagreements:** ragged rabid wolf gold 1-19 (infobox) vs average 13.1 (statistics); the X chest's 2
   small health potions (quest page) vs 2 health potions (chest page); Trollwut's speed, armor and elements blank.
7. **Monk gate:** TibiaWiki added the monk's power ring in 2025-04 but our map (and TibiaWiki) shows only four gates.
8. **Website:** the three new creatures need pictures (`tools\php\php.exe tools\fetch-creature-images.php --animated`
   after MyAAC's creature list knows them; not checked how that list is filled).

## Not verified

- Hector's real mission dialogue, Benjamin's real mushroom lines, the real Quest Log texts, the message on the
  remains / chests, whether real Hector checks level or vocation, what skipping the 20 wolves does, Trollwut's
  respawn time, speed, armor and elements, whether the real lair gates open by themselves, the monk's gate, the
  ragged rabid wolf's corpse id, the official 13.32 news article (403).
- Walking reachability was checked with our own flood fill over the map dump (stairs, holes, ladders, rope spots),
  not by walking in game.
- Item texts on the map were read with a scratch OTBM reader (not `mapaudit`, which does not print texts).

## Build plan (one game chat)

Before: read this file and `deploy/LION-SANCTUM-DESIGN.md`; `ListAgents` (other chats use the one local Canary); the
owner's side-project canary.exe stays apart; ask whether the Child of Destiny chat already wrote the
`otservbr-monster.xml` override. All edits in `server\` and copied to `deploy\server-overrides\` (same path), LF line
endings (`git diff --stat` after each edit; the Edit tool flattens mixed line endings).

1. `lib/core/storages.lua`: the `U13_32` block (both copies).
2. `data/items/items.xml`: 44180 and 44184-44187 (both copies; keep id order).
3. The three monster files.
4. `lib/quests/ravenous_madness.lua` with every line copied from this file (no retyping), `lib/quests/quest.lua`
   dofile.
5. `scripts/quests/ravenous_madness/`: the kill event and the places script (+ startup).
6. `startup/tables/door_quest.lua`: the two entries.
7. `lib/core/quests/catalog/031_tibia_tales.lua`: mission [17] (new override copy).
8. Hector (greeting, started, voices, ON_SAY guard, the call) and Benjamin (the call); `deploy/tests/p3_hector_flow.lua`
   lines 112 and 116.
9. `world/otservbr-monster.xml`: the 20 spawns (override copy).
10. Checks without the server:
    `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
    (0 missing); `tools\luacheck\luacheck.exe` on the new files if present; a full `tools\mapaudit` run (spawns
    `main:ok`).
11. Restart Canary with tests (`run.ps1 -Restart` once, coordinated with the other chats; not 06:00-06:10):
    startup 0 warnings/errors, the lair door line, no "Wrong item id".
12. `deploy/tests/rm_lib.lua`, then `rm6_spawns` first (right after the restart), `rm1_hector` ... `rm5_benjamin`,
    `rm7_full`, each `run.ps1 -Bots 1 -Seconds 60-120 rmX` (one per call); fix and repeat.
13. `p3_hector_flow`, `npc-regression.ps1`, `p3_moon_hunts`; compare Bot Tester 1 with the DB snapshot from before
    (players row, storages 47971-47977 and 41472 back to none, items, Bestiary/Bosstiary).
14. Re-read the finished dialogue once with fresh eyes (a keyword swallowed by a later step; the bank guard).
15. `deploy/PATCHES.md` row; `deploy/LAUNCH-PLAN.md`: the Hector row and the N4 row (Ravenous Madness done), findings
    2-8, the D-RM decisions as "decided for the owner (delegated 2026-10-04), to confirm"; one commit with only these
    files (`git diff --cached --name-only` first).

Rough time: **5-6 hours** (monsters, items and spawns about 1 hour, library, scripts and NPCs about 2 hours, seven
bot tests with fixes 2-3 hours).
