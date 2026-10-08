# Roshamuul Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: PARTIAL -> PARTIAL (this batch: the cistern's stairs, the Lower Roshamuul tasks, Eruaran; the Upper Roshamuul missions, the Quest Log and The First Mate go to P0-G2, D-RS1) |
| Tier, batch | P0 / P0-G (Roshamuul repair), then P0-G2 |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: see the commits' lines |
| Walkthrough tests | `deploy/tests/rs1_cistern_stairs.lua` (the cistern), `rs2_giant_traverse.lua` (the mortar, the troughs, the cave ramps), `rs4_walls.lua` (the box, the bones, the horns, the shrines, the excretions, the chambers and the raid, the Sights), `mon010_roshamuul_kills.lua` (the kills Sandomo pays for), `rs3_sandomo.lua` (Sandomo's tallies, book and clusters; Maun's trade words), `q2025_sandomo_record.lua` (the book adds to the record), `n3_roshamuul_camp.lua` (the camp's CipSoft lines), `rs5_eruaran.lua` (Eruaran's Umbral creation and the Dream Warden addons), `n3_roshamuul_eruaran.lua` (his CipSoft lines) (`quest-regression.ps1` row `rs`) |
| Commits | see the register row |

## The Quest in Short

A server-wide world change on the island of Roshamuul (10.30, December 2013), reached by Captain Chelop's ship from
Thais. In real Tibia a new world starts at stage 1 (only Lower Roshamuul open); the players' tasks rebuild the bridge
(stage 2: Guzzlemaw Valley), breach the wall (stage 3: Upper Roshamuul, Gaz'haragoth on the central mountain) and kill
Gaz'haragoth (stage 4: the Upper Roshamuul NPCs, Umbral creation). **LunarisOT: open from day one (owner D-RS2)**: our
map is the stage-4 island (the bridge built, the wall open), and the tasks pay their rewards without opening anything.
Premium; no level gate (200 recommended). Rewards: inquisition gold (100 = one cluster of solace at Sandomo), essences
of dread and of wishful thinking (Upper Roshamuul), achievements, the Dream Warden outfits (own sheet:
`dream-warden-outfits.md`) and Umbral items at Eruaran.

## Missions

The Spoiler groups the tasks; all repeatable, none gated by another.

| # | Task (Spoiler section) | Starts with | Done when | This batch? |
|---|---|---|---|---|
| 1 | Lower: The Giant Traverse, Delivering Mortar | gravel (pick on a stone) + chalk (the "twisted" caves) + water | a bucket full of mortar poured into a trough by Mortis: 100 inquisition gold | yes |
| 2 | Lower: The Giant Traverse, Killing Monsters | killing frazzlemaws and silencers | each: 1 inquisition gold | yes |
| 3 | Lower: The Walls, Blowing Horns | a mouthpiece (camp box, every 24 h) + a crude horn of bone (bone piles) | the horn used on the wall: 100 gold | yes |
| 4 | Lower: The Walls, Desecrating Shrines | a silencer excretion | used on a maw shrine (each shrine 10 min soiled, a guzzlemaw): 10 gold | yes |
| 5 | Lower: The Walls, Luring Silencers | silencer resonating chambers on the Silencer Plateau | each success 50 gold; five successes light five lava holes and bring four silencer waves and 3-5 Sights of Surrender; achievement Luring Silence; again after 25 min | yes |
| 6 | Lower: The Walls, Killing Sights of Surrender | killing them | each 10 gold; 100 = achievement Never Surrender | yes |
| 7-14 | Upper: Ancient Dreams, A Cup of Tea, Not Afraid of the Dark, Waters of Life (Morax); A Retched Beginning, Face Your Fears, Mend What's Broken, Soothing Bad Dreams (Dream Butterfly) | NPCs in Upper Roshamuul | see the Spoiler | **no: P0-G2** |
| 15 | The First Mate (11 messages in bottles, a dig spot, Han's papers, achievement Nevermending Story) | fishing the bottles | the skeleton | **no: P0-G2** |

## NPCs and Keywords

Lines are copied from the sources by script (`deploy/n3/src/roshamuul/`), never retyped.

| NPC | Position (ours) | Source | This batch |
|---|---|---|---|
| Sandomo | 33506,32553,7 | s2ward `Lower_Roshamuul/Sandomo.txt`; TibiaWiki BR (newer "mortar" and the post-breach "wall") | the whole talk: mission, bridge, mortar, wall, gratitude, repairs, destroying, books, trade, record and the lore topics. No source has his answers to the book's "yes", to "record" or to a cluster trade (its result and refusals): ours, worded as OTServBR's script had them. TibiaWiki: patch 10.31 (2013-12-18) reworded his "book" answer and greeting; s2ward's recording cannot be dated against it and is used |
| Mortis | 33536,32503,5 | s2ward `Lower_Roshamuul/Mortis.txt` | his CipSoft lines (N3; the N3 batch 15 missed s2ward's sub-folders) |
| Maun | camp (33523,32563,7 per TibiaWiki 130.243,127.51) | s2ward `Lower_Roshamuul/Maun.txt`; TibiaWiki "Maun" (the list can be filtered by tools, potions, runes, ammunition; ammunition shows his distance weapons too) | his lines; his list matches CipSoft's trade data (`tools/npc-shops.php`: 0 differences); "trade", "supplies", "ammunition" and "runes" open the list or its part with the transcript's line ("tools" and "potions" have no recorded line: N4) |
| Gederas | camp | s2ward `Lower_Roshamuul/Gederas.txt` | his lines |
| Eruaran | 33618,32372,5 (TibiaWiki: 131.88,126.113,5 = 33624,32369,5) | s2ward `Eruaran.txt` (post-forge, pre-monk: katars added by TibiaWiki "Umbral Creation") | the whole talk: his topics (N3, `deploy/n3/roshamuul_eruaran.json`), the Umbral creation and the Dream Warden addons as CipSoft's lines; ours: the katar in his lists, a step's result (OTServBR's words, what a failure took added), the forge's refusal, no room, the claw before the mask, an addon he has already |
| Morax, Dream Butterfly | Upper Roshamuul | s2ward `Upper_Roshamuul/*.txt`, TibiaWiki BR | P0-G2 |

## Quest Log

Real Tibia has one ("Roshamuul (Lower Roshamuul) > The Walls of Roshamuul" shows the Never Surrender count, TibiaWiki
"Never Surrender"). Its texts are not in any source checked yet: **P0-G2** (D-RS1).

## Items and Positions

### The Roshamuul Cistern (MAP-003)

TibiaWiki "Roshamuul Cistern" (rev 1117021, 2025-07-26): a destinations table for 31 stairs (A-Z, @, #, $, %, &) and
four marked floor maps (2014; top = z8, main = z9, bottom = z10, gateway = z11). Each letter was located by reading the
pictures' pixels (letters are 18 px black shapes centred on their squares) and lining each picture up with our stairs
(z8, z11: every letter exactly on our stairs; z10 is stitched from two screenshots one row apart: every letter within
one row of exactly one of our stairs). TibiaWiki BR's "Mapa_Deep_Cisterns.png" (a minimap-based map with "N i"/"N o"
numbers) confirms the table independently (BR 1 = A -> beside L; BR 10 = N -> beside C; BR 2 = L -> beside Z; BR 17o
beside @ = I's arrival) and shows the stairs D, E, T, U that our map lacks.

| Letter | Stair (ours) | Item | Destination (TibiaWiki) | Ours |
|---|---|---|---|---|
| A | 33669,32268,8 | 20142 | 33668,32274,10 | set |
| B | 33672,32257,8 | 20143 | 33665,32298,10 | set |
| C | 33680,32257,8 | 20142 | 33669,32274,9 | set |
| D | 33700,32257,8 (no square on our map) | - | 33709,32274,9 | added at 33700,32260,8 (the room's nearest square) |
| E | 33706,32257,8 (no square on our map) | - | 33671,32292,8 | added at 33706,32260,8 |
| F | 33703,32288,8 | 20143 | 33666,32279,8 | set |
| G | 33698,32284,8 | 20142 | 33680,32258,8 | set |
| H | 33671,32291,8 | 20142 | 33664,32285,10 | set |
| I | 33665,32279,8 | 20143 | 33670,32279,11 | set |
| J | 33666,32275,8 | 20143 | 33666,32281,11 | set |
| K | 33669,32273,9 | 20142 | 33710,32270,10 | set |
| L | 33668,32273,10 | 20143 | 33666,32281,11 | set |
| M | 33663,32285,10 | 20143 | 33709,32270,10 | set |
| N | 33676,32279,10 | 20142 | 33679,32257,8 | set |
| O | 33724,32267,10 | 20142 | 33673,32282,11 | set |
| P | 33708,32270,10 | 20143 | 33672,32303,10 | set |
| Q | 33700,32292,10 | 20143 | 33676,32280,10 | set |
| R | 33692,32288,10 | 20142 | 33673,32277,11 | set |
| S | 33672,32295,10 | 20142 | 33698,32285,8 | set |
| T | 33671,32303,10 (a ruined foundation on ours) | - | 33666,32276,11 | added (the foundation piece removed) |
| U | 33664,32298,10 (bare floor on ours) | - | 33666,32279,8 | added |
| V | 33721,32277,10 | 20142 | 33666,32276,11 | set |
| W | 33724,32277,10 | 20142 | 33691,32290,10 | set |
| X | 33666,32274,11 | 20142 | 33721,32279,10 (no square on ours) | set to 33722,32277,10 (the pocket's nearest square) |
| Y | 33665,32276,11 | 20143 | 33701,32292,10 | set |
| Z | 33665,32281,11 | 20143 | 33690,32287,8 | set |
| @ | 33670,32278,11 | 20142 | 33669,32270,8 (TibiaMaps: "Towards exit") | set |
| # | 33671,32276,11 | 20143 | 33697,32257,8 (no square on ours) | set to 33698,32260,8 |
| $ | 33675,32274,11 | 20142 | 33693,32266,10, the Shiversleep chamber | **shut** until P0-G2: only players who pulled the three Waters of Life levers enter, and the chamber's only ways out are the vortex to the reward room or a timed kick-out (none built yet: it would be a trap) |
| % | 33672,32277,11 | 20143 | 33723,32268,10 | set |
| & | 33672,32282,11 | 20143 | 33680,32258,8 | set |
| - | 33659,32287,9 | 20143 | no source names it | left without a destination (P0-G2: Waters of Life research) |
| - | 33683,32274,10 (inside the Shiversleep cave) | 20143 | no source names it | left (P0-G2) |
| - | 33682,32273,11 | 20143 | no source names it (BR shows a stair there, unnumbered) | left (P0-G2) |

The cistern's entrance is the staircase at 33666,32271-32272,7 (TibiaWiki BR; TibiaMaps "Roshamuul Cistern"). Our map
lacks the top three rows of the north-east z8 room (33694-33707,32256-32259: D, E and #'s arrival; the third Waters of
Life lever, 33699,32262,8, is in this room), the south rows of the V/W room (33720-33724,32278-32280, X's arrival) and
has a foundation piece on T's square: the stairs go on the nearest squares of the same rooms, so every connection is
the real one; the missing rows are a finding for a map chat. Lever 1 (33677,32276,8, item 9110) exists; levers 2
(33676,32281,8) and 3 are not on our map (P0-G2).

### The six tar-yard stairs (counted in MAP-003's 36)

33687,32397,6; 33687,32404,7; 33684,32414,7; 33688,32414,7; 33686,32417,7; 33720,32399,8 (all 20142/20143, no
destination). TibiaWiki ("Soothing Bad Dreams") and TibiaWiki BR: the reward rooms of Soothing Bad Dreams, by song book
(Strange Good Night Songs: 33686,32417,7; Eerie Song Book: up at 33687,32404,7; a third book), a cabinet or skeleton
with three essences of dread, thrown out after 30 seconds: **P0-G2** (they need the mission).

MAP-003's 36 are the cistern's 30 and these six. The map's other 18 ruined stairs belong to the Nightmare Isles dungeon
(33416-33484,32579-32645, z8-z11; `world_changes/nightmare_isles.lua`, action ids 64103-64128), not to this quest; one
of them, 33428,32601,11, has no action id (no stair carries the script's 64120): a finding.

### The Roshamuul Mines

Reached by ordinary stairs at 33690-33691,32348,7 (z8-z10, about 2,600 squares); no ruined stair; reachable today.

### Lower Roshamuul objects

| What | Item id | Position (ours) | Our id | Does (real Tibia) |
|---|---|---|---|---|
| gravel stone ("stone") | 20135 | 9: 33509,32515,6; 33527,32525,6; 33550,32524,6; 33560,32521,6; 33569,32542,7; 33538,32551,7; 33564,32554,7; 33576,32549,7; 33548,32560,7 (TibiaWiki marks 12: 33547,32543; 33552,32533; 33557,32537 missing on ours) | - | pick: 50% "Crushing the stone produces some fine gravel." (fine gravel 20133 on the square), else a frazzlemaw and "Crushing the stone yields nothing but slightly finer, yet still unusable rubble." (crushed stone 20134); back after 1 minute |
| fine gravel | 20133 | on a crushed stone's square | - | use with an empty bucket carried: ten times = bucket filled with gravel 20053 (TibiaWiki; BR says 11) |
| chalk | 20125 | 58 squares in the caves (z8, 33549-33564,32535-32566) | - | use with a bucket: ten spots = bucket filled with chalk 20054; a spot used recently does not count; back after 2 minutes |
| cave ramps | (ground) | 33560,32525,7; 33554,32545,7; 33573,32547,7; 33543,32562,7; 33579,32567,7 | aid 55000 (startup table) | each ramp leads into a cave; its destination changes every 2 minutes |
| troughs for mortar | 20216 | **none on our map**: two placed at startup, 33536,32499,5 and 33538,32499,5 (ours: TibiaWiki BR's two 2013 screenshots show two troughs in one row, one square apart, on the bridge then being built, a few rows north of Mortis; our finished bridge is three squares wide, so its two outer lanes, the middle one free) | - | "You fill the trough with the mortar from your bucket." (BR screenshot); 100 gold |
| mouthpiece box | 2469 (box) | 33502,32545,7 (TibiaMaps "Mouthpiece supply") | uid 9307 | a mouthpiece for a horn (20057) every 24 hours |
| large pile of various bones | 20179 | 19 in Guzzlemaw Valley | - | a crude horn of bone (20055, 24 h) or a guzzlemaw; 2 minutes unusable |
| the great wall | strange walls 19447, 19498 | the line at 33605-33654,32448-32449,7 | - | the crude horn with mouthpiece used on any part of it: 100 gold, the horn used up |
| silencer excretion | 20165 | 89 on our map (floors 6 and 7, 33508-33706,32327-32547), taken away at start-up (`RS.MAP_EXCRETIONS`: they never decayed there, Canary turns decay off for map items of a type with a decayTo, and the map brought them back at every start) | - | silencers make them at random while they have a target; they decay after 60 minutes |
| maw shrine | skull 5015 | TibiaWiki's 12 marks, each a skull on ours: 33536,32469; 33568,32453; 33596,32462; 33584,32493; 33626,32493; 33652,32469; 33651,32489; 33630,32509; 33653,32509; 33681,32522; 33687,32499; 33676,32479 (all z7; two more skulls at 33697-33699,32454,7 are no marked shrine) | - | the excretion used on the skull: 10 gold, a guzzlemaw, the shrine soiled for 10 minutes |
| silencer resonating chamber | 20201 | silencer loot (8.41%) | - | used on the Silencer Plateau (33648,32527,5; ours: 33636-33666,32514-32539,5, every square of floor 5 its lava holes connect to) |
| lava holes | 20238 (out), 20237 (lit) | the plateau's west end: 33638,32525; 33636,32528; 33639,32531; 33638,32533; 33639,32534 (z5) | - | one lights at each chamber that works (BR) |

## Creatures and Bosses

Lower Roshamuul: frazzlemaws, silencers, shock heads; the cistern: feversleeps and terrorsleeps (z8-z10: 65 on our map,
37 and 28; more live in the caves south of it), three Shiversleeps by script in the chamber; the Sights of Surrender of
the plateau's raid. Bosses (Roshamuul Prison, Gaz'haragoth, Mawhawk, Omrafir) are outside this batch.

## Rewards

Inquisition gold (Sandomo's book): mortar 100, frazzlemaw 1, silencer 1, horn 100, shrine 10, chamber 50, Sight of
Surrender 10; 100 gold = 1 cluster of solace (20062). Achievements: Luring Silence (id 342, five chambers on the
plateau), Never Surrender (id 343, 100 Sights of Surrender, every participant counts).

## Gates and Timers

Premium. Mouthpiece box 24 h; bones 2 min; shrines 10 min each; gravel 1 min; chalk 2 min; the plateau 25 min after a
raid. The world change's stages: none here (D-RS2).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Roshamuul Quest/Spoiler" | rev 1104388, 2025-06-03 (before 15.11's cut-off) | the tasks, messages, numbers |
| TibiaWiki "Roshamuul Cistern" + its four marked maps | rev 1117021, 2025-07-26 (maps 2014) | the stairs and destinations |
| TibiaWiki BR "Roshamuul Quest" | 2025-07-23 | the newer Sandomo lines, the trough message, the tar-yard stairs, the plateau's lava holes, timers; `Mapa_Deep_Cisterns.png` |
| TibiaWiki item and achievement pages | 2021-2026 (each page's revision in the fetch log) | item ids, achievement ids |
| TibiaWiki "Template:Roshamuul State" | rev 802453, 2020-05-15 | new worlds start at stage 1 (D-RS2) |
| TibiaWiki "Umbral Creation", "/Statistics" | 2025-04-08, 2021-08-03 | Eruaran's numbers |
| s2ward/tibia `data/npcs/text/Roshamuul/` | main, fetched 2026-10-07 | CipSoft's transcripts |
| TibiaMaps `markers.json` (MIT) | `reference/tibiamaps/` | spot checks |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| 30 cistern stairs with destination 0,0,0 (MAP-003) | the map | the destinations set at startup (`lib/quests/roshamuul.lua`, `scripts/quests/roshamuul_quest/startup_cistern.lua`); D, E, T, U added |
| no troughs on the bridge | the map | two placed at startup (`RS.TROUGHS`, `startup_troughs.lua`) |
| gravel stones never come back (fine gravel and crushed stone have no decay); "rubber" | `scripts/lib/register_actions.lua:826-836` | back a minute after the pick (waiting while a creature stands on the fine gravel), "rubble" (`RS.crushStone`, `RS.stoneBack`); ours: a stone brings no more frazzlemaws while three of its own live (they have no spawn and stay until killed) |
| any chalk on the map counted for Roshamuul (the Falcon patch's other four squares, 48 near 34060,31497,11) | `actions_chalk.lua` | only Lower Roshamuul's caves (`RS.CHALK_CAVES`); elsewhere no use |
| ramps: a random cave at every step, the event twice a step (the startup table's aid 55000 on each ramp's ground and stairs) | `movements_lower_roshamuul.lua`, `startup/tables/item.lua` | each ramp keeps its cave for 2 minutes (`RS.rampDestination`), the map's own aid 1500 |
| eleven gravels or chalk spots fill a bucket (TibiaWiki: ten); the counts in an in-memory table never emptied; a chalk spot back after 30 s (TibiaWiki: 2 minutes); the Falcon's chalk squares counted toward Roshamuul too | `actions_gravel.lua`, `actions_chalk.lua` | ten, storages 44405/44406, that residue's own 2 minutes; the Falcon's squares as before and counting nothing |
| trough gives no message | `actions_trough.lua` | CipSoft's message |
| Sandomo: no lore topics, older mortar and wall lines; "bridge" only after "mission", "mortar" only after "bridge"; the tally refused when it was 0 and "trade" when the book held under 100 (lines of OTServBR's, not CipSoft's); clusters added without a room check (they fell on the floor) | `npc/sandomo.lua` | his topics from the transcripts (N3), the tally and "trade" as CipSoft's (zeros too), "books" banks everything earned (as the transcript, after other topics), clusters only with capacity and a free slot per stack, the gold taken after them (`RS.tradeClusters`); "destroying" (the Walls commit): CipSoft's tally of horns, shrines, lured silencers and Sights, its gold booked and traded with the repairs' |
| Maun: no trade words; Mortis and Gederas silent (the N3 batch 15 missed their transcripts) | `npc/maun.lua`, `mortis.lua`, `gederas.lua` | their CipSoft lines (N3); Maun's trade words |
| horn + mouthpiece, horn on the wall, shrines, chamber gold, Sights gold, both achievements: missing; the plateau raid starts at the first success | scripts | `actions_walls.lua` (the horn's two parts either way round, the horn at the great wall, the excretion on a shrine's skull), `RS.useChamber` (half the chambers break; each one that works lights the next lava hole, the fifth brings the four waves and the Sights, then 25 minutes' rest), the silencer's think event (`RS.silencerThink`: excretions) and the Sight's death event (`RS.sightKilled`: everyone in its damage map, a summon's hits for its player, each player once), four counters (storages 44407-44410), Luring Silence and Never Surrender; the plateau rests until its own timer has run (a rest measured in whole seconds let a chamber in its last second start a second raid: the adversarial review) |
| the horns and the excretion never expire | `items.xml` | 24 hours and 60 minutes (decayTo 0); their time starts when they are made (`item:decay()`: Game.createItem and player:addItem start none) |
| 89 silencer excretions on the map (free gold at every start) | the map | taken away at start-up (`startup_excretions.lua`) |
| the bone pile's message misses a word ("you find  large"), and every use ended in "You cannot use this object." (the script answered nothing) | `actions_bone.lua` | TibiaWiki's "you find a large"; the use answers true |
| mouthpiece box: the boss cooldown (about 20 h), not 24 h | `bigfoot_burden/actions_mouthpiece.lua` | 24 hours |
| Eruaran: "or ... and" precedence (L16 class: "blade" and "axe" answered at any time), the mask flag on Percht1's key (30043), no base outfit, rates 70/55/45% against TibiaWiki's measured 63/39/8%, no forge check, a failed creation took the dream matter and kept the clusters (the other way round), OTServBR's lines, no "one handed or two handed", a greeting that said "Welcome" the first time | `npc/eruaran.lua` | `RS.umbralStep` (TibiaWiki's materials, the statistics' chances, a failed creation takes the 20 clusters and keeps the dream matter, a failure's two outcomes half each, unfused pieces only, a created piece only with room for it: nothing taken otherwise), CipSoft's talk (one greeting: in the lore he met you in your dreams), the addons on their own keys (44411, 44412) and kept for the base outfit (`dream-warden-outfits.md`) |

## Open Questions

- The three cistern stairs no source names (above) and the Shiversleep chamber: P0-G2 (Waters of Life).
- The stairs and arrivals moved into the nearest squares of our truncated rooms (D, E, #, X): exact once a map chat adds
  the missing rows (finding).
- The trough squares (33536,32499,5 and 33538,32499,5) are ours: the only sources are TibiaWiki BR's 2013 screenshots of
  the bridge then being built (two troughs one square apart; measured from the pictures' scale, Mortis's sprite 50 px
  for 64), CipSoft's satellite map is too coarse (2 px a square) and no other map has troughs. To confirm in a playtest.
- Sandomo "will mark some of the spots" on the map (BR): which spots and texts is unknown; no marks added (N4).
- Maun's "tools" and "potions" (TibiaWiki: filter words) have no recorded line (N4).
- The chance of a horn from a bone pile (ours 20%) and of a resonating chamber breaking (BR: 50%) are not in CipSoft's
  data; the plateau's waves follow TibiaWiki (8, 11, 11, 15 silencers; 3-5 Sights).
- The Walls' details no source gives, all ours: how often a silencer leaves an excretion (1 in 100 a think, about one in
  a fight of a minute and a half), a raid wave a minute, the breaking chamber's line ("PRRRR...*crackle*", OTServBR's),
  the raid's creatures still alive after the 25 minutes leaving (they have no spawn), and a desecrated shrine shown by
  the skull's name ("a desecrated skull": BR's screenshots show it soiled, and no object of ours looks so).
- The horns' 24 hours and the excretion's 60 minutes: Canary counts an item's decay only while it lies on the map or
  its owner is online (it stops at logout and goes on at login: `player.cpp`, `iologindata_load_player.cpp`); whether
  CipSoft's count offline time too is not in the sources. Each horn's 24 hours start when it is made: the horn with
  mouthpiece starts its own (so a horn can last up to 48 hours from the bone pile).
- A failed creation keeps the dream matter: TibiaWiki's statistics name only "Losing Clusters of Solace", its "Dream
  Matter" page needs more only when a piece breaks, and its averages for a master piece (12.7 dream matter, 2100
  clusters) fit only that (with a lost dream matter the same chances would give about 1340 clusters to 12.7). No source
  says it in words.
- A piece Eruaran transforms keeps its own attributes (Canary's transform changes the same item): an umbral piece with
  an imbuement that falls back to a crude one keeps the imbuement hidden, and it shows again after the next
  improvement. Whether CipSoft's does the same is not known (no gain either way).
- A Sight of Surrender pays every player who hurt it, with no least share of the damage (TibiaWiki's "anyone
  participating" is the achievement's rule): several characters that each hit a Sight once each earn 10 gold. To
  confirm with the owner (a finding). A summon's hits count for its player only while the summon lives (the damage map
  holds the summon's own id; one gone before the Sight has no master to find).
