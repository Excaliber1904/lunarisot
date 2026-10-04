# Child of Destiny - the Isle of Destiny route

Design for a later game chat (written 2026-10-04, owner asleep, decisions delegated: every choice made for the owner is
marked **(decided for the owner (delegated 2026-10-04), to confirm)**, short form **D-IoDn**, all listed at the end).
Tracker: `deploy/LAUNCH-PLAN.md` rows "N2 follow-ups" item (1) and "N4 Missing NPCs = missing content" ("the Isle of
Destiny route"), decision D37. Already built (chat 5, N3 batch 14): the talk and the masters' quiz
(`deploy/n3/isle_of_destiny.json`, `data-otservbr-global/lib/others/isle_of_destiny.lua`, `deploy/tests/n3_isle_of_destiny.lua`).

In short: today our Oracle sends level-8 players straight to Carlin/Thais/Venore with a vocation picked at the statue
(Monk included). Real Tibia 15.11 sends them to the Isle of Destiny instead: the Festival of Initiates (four training
tents), one of the four vocation masters, the vocation's cellar with its equipment (and the Weaponmaster for knights),
then Captain Kurt sails them to a city of their choice. This document is everything a game chat needs to build that in
one sitting.

**How NPC lines are given here.** Every CipSoft line is given by its source and line number, never retyped (copy it
verbatim from the source; "Player" becomes `|PLAYERNAME|`, a named vocation becomes `|VOCATION|`). Only the lines we
write ourselves are spelled out (section "Lines written by us"). Lines already in the repo are named by their N3 entry.

## Built (game content chat, 2026-10-04)

Built as designed (PATCHES row "The Isle of Destiny route, Child of Destiny"; owner: as 15.11 (D-IoD1, D-IoD2) and
Narai's four lines (D37); the rest to confirm), with these differences, all from the review and the tests:
- **Towns by number.** `TOWNS_LIST` is not loaded yet when the quest libraries load (lib.lua: core, others, quests,
  tables), so the Isle's town and Kurt's destinations use the town ids.
- **The quest chests stay put.** The festival's chests and boxes, Kurt's chest and Yandur's rune carry action id 44017
  (set at startup). Their items are movable in the client's data, so two event callbacks refuse moving or turning
  them (Canary refuses a move or turn when any callback says no); no change to the core files.
- **Real steps in the tests.** The Gate of Initiates and the sorcerer dungeon's hole are walked onto with
  `creature:move` (a teleport onto the gate would refuse the gate's own teleport back as recursive; a teleport onto
  the hole would not change the floor).
- **Narai's quiz.** Her four lines are our cheer in front of her existing question (the question never retyped); her
  older test lines that give a right answer expect the new text.
- **Looks (D-IoD17; owner rule 2026-10-04: every look researched to the most accurate version)**, matched pixel by
  pixel to TibiaWiki's sprites: the outfit, direction, walk frame and addons by overlap with outfit renders
  (outfit-images.ots.me), then each coloured part (head, body, legs, feet) against all 133 palette colours; every
  match below is 100% of the pixels with a colour difference of about 2 (GIF noise). Salbra: female Druid 148, no
  addons, 95/104/9/112. Willow: **male** Druid 144 (TibiaWiki: male), no addons, 115/98/99/39. The Weaponmaster:
  Citizen 131, no addons, 78/3/1/21. Paladin Narai: **female** Hunter 137 (TibiaWiki: female) with both addons (bow,
  feathered hat), 114/101/0/93 (her feather tips sit under the name in the picture). Kurt's creature look 96 is exact;
  the Destiny Seer is item 19131 (dark mage statue) and the Oracle item 2031 (TibiaWiki: "Looks like an Angel
  Statue"). The first version (Salbra as the Assassin 156, Willow a female Druid, the Weaponmaster 78/40/0/40) was
  matched by eye and wrong.
- The build scripts edit the server copy and its override together and refuse when they had drifted apart.

## Sources

| Key | What | Where |
|---|---|---|
| `Kurt:n`, `Neill:n`, `Tylius:n`, `Shanoya:n`, `Estrella:n`, `Yandur:n`, `Hykrion:n`, `Narai:n`, `Weaponmaster:n` | CipSoft's transcripts, line n (raw file) | github.com/s2ward/tibia, `data/npcs/text/Isle_of_Destiny/<Captain_Kurt, Neill, Tylius, Shanoya, Sorcerer_Estrella, Druid_Yandur, Knight_Hykrion, Paladin_Narai, Weaponmaster>.txt`; the same files are cached in the repo: `logs/npc-audit-20261001-final/n3-cache/s2ward-texts.json` (checked 2026-10-04: identical to the raw files, same line numbers) |
| `Salbra:n`, `Willow:n`, `Seer:n`, `Oracle:n` | CipSoft's transcripts (not in the cache) | `https://raw.githubusercontent.com/s2ward/tibia/main/data/npcs/text/Isle_of_Destiny/Salbra.txt`, `.../Willow.txt`, `.../The_Destiny_Seer.txt`, `.../data/npcs/text/Rookgaard/The_Oracle.txt` (fetched 2026-10-04: 83, 51, 38 and 14 lines) |
| `TW CoD` | TibiaWiki "Child of Destiny Quest/Spoiler": the tour step by step, the festival messages (the congratulation when leaving Salbra's tent, the festival items vanishing near Kurt), Salbra's 85 damage, a 2012 chat log (Neill's sword offer, Salbra's full-backpack line) | tibia.fandom.com MediaWiki API |
| `TW IoD` | TibiaWiki "Island of Destiny": level 8, the vocation equipment lists, the dungeons' creatures, the three level-10 messages, the 2000-gold rule, the chest near Kurt (Adventurer's Stone and "New Hero (Book)"), Yandur's everlasting rune | same |
| `TW Seer` | TibiaWiki "The Destiny Seer/Transcripts": the "close" answer (missing in CipSoft's file) and "bye" | same |
| `TW Book` | TibiaWiki "New Hero (Book)": the parchment's text, item "Parchment (Yellow)" | same |
| other TibiaWiki | "The Oracle" (+ /Transcripts), "Festival of Initiates", "Weaponmaster" (+ /Transcripts), "Captain Kurt", the four masters, "Neill", "Tylius", "Shanoya", "Salbra", "Willow (NPC)", "Party Skeleton", "Destiny Stayer" (Yandur's hut heals to full), "Updates/8.20", "Updates/9.62" (Weaponmaster, quiz, level 10), "Updates/9.80" (festival), "Updates/15.00.249ccc" (Monk), "Updates/15.12.c7d92c" (Newhaven), "Dawnport", "Rookgaard", item pages (ids) | same; page histories scanned for Hykrion's, Narai's and Kurt's missing lines: nothing |
| 15.11 client | CipSoft's NPC list with places (`client/assets/map-*.dat`, reader as in `tools/npc-audit/npc-presence.php`): the area "Isle of Destiny" has exactly 15 NPCs, no Monk master; Ambassador Manop is in Dawnport | local |
| our map | `tools/mapaudit` (DUMPBOX, BOX, NEAR), plus a read-only PHP OTBM reader for container contents (scratch) | local |
| our datapack | the Oracle (upstream Canary version: town + vocation picked at the statue, Monk included), Captain Dreadnought's harbour squares, Oressa/Inigo/`Player.changeVocation`, `LevelStats` (our level 8/9 guard), quest doors, chest systems | `server/` |

Not reachable: TibiaWiki BR (403), tibia.com news (the Monk news "Fate and Destiny" could not be read). firecrawl not
used (credits low).

## What the map holds (checked)

All on our main map; "walkable" checked with `mapaudit NEAR` 2026-10-04.

| Place | Our map |
|---|---|
| The Oracle | `32104,32190,6` (Rookgaard academy, first floor), as in the client |
| Isle temple (town 4 "Island of Destiny") | `32091,32027,7`, walkable, **not** a protection zone. No square on the Isle's surface is PZ (no harm on our no-PvP world) |
| Festival tents (z7, south part) | Neill stands at `32076,32027` in front of the **first tent** (`32069-32075,32019-32024`, red carpet, entrance `32072-32073,32025`, way on north at `32072-32073,32018`); the shield box "left of the entrance" = chest `32070,32024`; a second empty chest `32073,32020`. **Tylius' tent** `32068-32081,32009-32012`: his side `32069-32072` (carpet, Tylius `32071,32011`), counter `32073,32009-32013`, the practice side `32074-32080`, entrance `32071-32072,32013`. **Food chest** `32079,32014` (by the sign `32080,32014`). **Shanoya's tent** `32083-32093,32010-32012`: her side `32084-32086` (Shanoya `32085,32011`), railing `32087`, practice side `32088-32092`, the spear box `32085,32009`. **Salbra's tent**: her side `32095-32097` (her place `32097,32011`, free), the mana potion box behind her `32097,32010`, railing `32098`, practice side `32099-32104`, railing `32105`. **Last tent / Destiny Seer** `32115,32015` (black marble square, free). **Willow** `32079,32019` (free). Willem `32063,32020`, Ula `32067,32013` (spawned) |
| Gate of Initiates | the only way from the festival to the north is the dirt path through `32107,32012` and `32108,32012` (two squares between a bamboo lamp `32106,32012` and a rosebush `32109,32012`), framed by pillars with lampions and emblems (`32106,32007`, `32109,32008`, `32109,32011`); north of it a strip `32082-32107,32008` leads to the houses. The fence `32093-32105,32005` with the gap `32098-32099` is the square's garden fence, not the gate |
| The square | fountain `32098-32099,31997-31998`; Raffael `32096,31989` (his stall `32095-32097,31990`); sign `32097,31987`; ramp up to the hill and the ship `32098-32100,31985-31986` |
| Masters' houses (z7) and the way down | Hykrion (north-west, `32089,31992`): stairs down `32086,31991,7` (ground 566). Narai (north-east, `32111,31991`): stairs down `32112,31991,7` (414). Estrella (south-west, `32090,32003`): stairs down `32085,32000,7` (437). Yandur (south-east, `32109,32004`): stairway down `32112,32001,7` (485). Yandur's healing rune: item 8091 "spell rune" ("It is Yandur's healing rune ... you may use it") at `32110,31999,7`, no script today. The other stairs in the houses lead up to z6 rooms |
| Cellars (z8) | Each: a stair room, a **locked door**, a corridor, the chamber. Knight: room `32083-32087,31989-31993`, door `32085,31988` (1644), chamber `32076-32094,31976-31983`, chests `32078,31976` / `32079,31976` / `32091,31976` / `32092,31976` (uid 61900-61903, also aid 2000), **Weaponmaster** spawn `32085,31977,8` (inside), dungeon stairs down `32093,31980,8`. Paladin: room `32109-32113,31989-31993`, door `32112,31988` (1644), chamber `32105-32118,31972-31983`, chests `32110,31976` (61907), `32112,31976` (61908), `32111,31977` (61909), `32105,31978` (61910, item 2481), stairs down `32116,31977,8`. Sorcerer: room `32083-32087,31998-32002`, door `32085,32003` (1676), chamber `32076-32094,32007-32019`, chests `32083,32012` (61911), `32087,32012` (61912), `32081,32007` (61913), `32089,32007` (61914), **no way down** (see Findings). Druid: room `32109-32113,31998-32002`, door `32111,32003` (6203), chamber `32104-32121,32007-32017`, chests `32114,32008` (61915), `32117,32008` (61916), `32119,32011` (61917, item 2482), `32108,32007` (61918), hole down `32107,32016,8` (8144) |
| The cellar doors today | closed quest doors (QuestDoorTable 1644->1645, 1676->1677, 6203->6204) with **aid 1001**: `quest_door.lua` opens them only for storage 1001, which nobody has (DB checked) -> "The door seems to be sealed against unwanted intruders." for everyone |
| The cellar chests today | **all 16 empty** (OTBM read with container contents). No script handles uids 61900-61918; the four knight chests carry aid 2000 (`quest_system1.lua`), which for an empty chest would hand out the chest itself (finding) |
| Dungeons (z9 and below) | knight: dwarves, dwarf miners, bugs (`32046-32102,31965-31988,9` and below); paladin: z9 room `32114-32123,31965-31979`, stairs `32118,31977,9` -> trolls and troll champions (z10/z11); sorcerer: skeleton cave with skeletons, skeleton warriors, bats (`32040-32092,32003-32035,9`), its up-stairs at `32084,32017,9` (856); druid: wolves, bears, rotworms, a rabbit (`32104-32150,32013-32043,9-10`). No monsters on z5-z8 inside the island |
| The ship (z6) | deck `32093-32103,31962-31966`, gangway `32097-32099,31967-31976`, hill `32093-32101,31977-31985`; Captain Kurt spawns at `32097,31964,6` (client `32099,31965,6`). **No chest near Kurt** (the real one gives the Adventurer's Stone): free deck square for it `32102,31963,6` |
| Party Skeletons | the monster exists (`monster/event_creatures/party_skeleton.lua`) but **none is spawned** on the Isle |
| Destinations | Captain Dreadnought's (Dawnport) harbour squares, all walkable and PZ: Ab'Dendriel `32734,31668,6`, Ankrahmun `33092,32883,6`, Carlin `32387,31820,6`, Darashia `33289,32481,6`, Edron `33175,31764,6`, Liberty Bay `32285,32892,6`, Port Hope `32527,32784,6`, Thais `32310,32210,6`, Venore `32954,32022,6`; Thais Peninsula (Hector the Mentor `32476,32286,7`): the pier with a small boat, `32476,32292,7` (PZ) |

The festival and the square (z7; `.` walkable, `#` blocked, `f` fence, `r` railing, `C` chest/box, `S` stairs or ramp,
`c` counter, `s` sign, `t` tent; N Neill, T Tylius, H Shanoya, A Salbra*, D Destiny Seer*, W Willow* (*not spawned
yet), M Willem, U Ula, O temple, K Hykrion, P Narai, E Estrella, Y Yandur, R Raffael, `G g` the Gate of Initiates):

```
     6         7         8         9         0         1         2
     012345678901234567890123456789012345678901234567890123456789012345
31985##################.....#.....#.....###SSS###.............#########
31986#################.#.................##SSS##....#...#....#.########
31987################...#.................s.................#...#######
31988##############..........#########.####.......#########....#.######
31989##############........#.###...#.#.#.R#.......#..#..#.#.......#####
31990#############...........#.......###cct.......#.......#.........###
31991############....##......##S.....#............#.....PS#........#.##
31992############............#....K..##..........##.......##......#..##
31993#############.........#.#.........................S..#.........###
31994#############...........#.S..........................#......######
31995#############..........##............................#.....#######
31996#############...........##########..........##########....########
31997#############.........................##..................########
31998#############.#...#.....#########.....##.....######S##.....#######
31999#############...........#...#...##..........##....c.##......######
32000#############..#####..###S...........................##.....######
32001################.#.####.#............................#.#....#..###
32002###############......#..#...#........................#..........##
32003###############.......#.#.....E.##..........##.......##.........##
32004################...#....#.S.....##..#....#..##...YS..#.........#.#
32005##########tt###........##.......#fffff..ffffff......###..........#
32006##########tt............#########...##..##...####S####..........##
32007##########.....................####.#....#.##.##....#.......#....#
32008#######.#rrrrrrrrrrrrr..........................#..###..........##
32009######..r##..c.......r#rrCrrrrrrrr############.......#......#...##
32010######..r##..c.......r#r...r.....r#..Cr......r.......#.....#.#####
32011######..r..T.c.......r.r.H.r.....r#..Ar......r....#..#.......#####
32012##......r....c.......r.r...r.....r#...r......r#Gg#################
32013###....Urrr..rrrrrrrrr.rr..rrrrrrr#..............s###.....########
32014###.....###..######Cs####..###.####.........................#.####
32015#####..........................s###...r......r#..#.....D....#.####
32016####..............................##..r######r....#.........#.####
32017####.#.....s..........................#########...###.....###.####
32018####....####..#####............###....#########.#.##########t..###
32019##......##.....##..W.#....#################tt.#........#####...###
32020##.M....#....C..#..########################tt.#....tt.############
32021##......#.......############.#...#.##########.#....tt#############
32022###tt..##.......#.#######.##.....#.#############..#.##############
32023###tt...###...###..#####.........#...#############################
32024####....#.C.....#.#........#..........############################
32025############..###.......##.........#.#.###########################
32026#########.##..##.s.................#.....#########################
32027##########......N..............O....#.....########################
32028###########..............s..............#.########################
32029###########..............#.............###########################
32030###################.....#.............############################
```

(The `S` marks in the houses on rows 31991/32000/32001 are the ways down to the cellars; those on rows 31993/31994/32004
lead up.)

## What real Tibia does (15.11) and what we have today

| Step | Real Tibia 15.11 | Ours today |
|---|---|---|
| Who reaches Rookgaard | new characters start in Dawnport; Inigo sends level <= 9 characters of accounts that already reached the mainland to Rookgaard (TW "Inigo"). 15.12 (Newhaven) changed this, 15.11 not | same (Inigo, `Storage.Dawnport.Mainland`); see Finding 1 |
| The Oracle | speaks only to level 8 or 9 (`Oracle:2`, `Oracle:4`); "yes" -> warns there is no way back (`Oracle:8`) -> "yes" -> `Oracle:12`, teleported to the Isle of Destiny. The town choice and "KNIGHT, PALADIN..." are the pre-8.2 version (TW "The Oracle/Transcripts", "changed in Update 8.2") | upstream Canary's old version: picks Carlin/Thais/Venore **and a vocation including Monk** at the statue, sets town and vocation, teleports to the temple. Its level-10 line says "LEVEL 9 OR LOWER" (CipSoft: "8 OR 9") |
| What the player keeps | everything (items, gold, bank); TW IoD advises selling Rookgaard gear first | (same once built) |
| Arrival | the Isle temple; the Festival of Initiates (9.80): Neill's welcome and melee tent (training sword, shield box), Tylius' staff tent, the food chest, Shanoya's spear tent (spears every 60 s), Salbra's spells/runes/healing tent (mana potion), "skip"/"skip tutorial" at any time; leaving Salbra's tent shows the congratulation; past the gate the festival is over (TW CoD) | NPCs Neill, Tylius, Shanoya, Willem, Ula spawned with their first talk (N3); Salbra, Willow, the Destiny Seer not spawned (placeholder files); no gifts, no stages, no skeletons |
| The masters | Estrella, Hykrion, Narai, Yandur: lecture and quiz, then the vocation ("SO BE IT ..."), the first spells, the right to enter the cellar; a player who has not finished the festival hears "You did not learn all there is to know at the festival..." (`Estrella:6`, `Yandur:6`) | lecture and quiz done (N3); the last "yes" gets no answer |
| Monk | the Isle has only the four classic masters (15.11 client: 15 Isle NPCs, no Monk master); Monk is chosen in Dawnport (the vocation trial's Monk pedestal, then Ambassador Manop takes monks to Blue Valley) | our Oracle offers Monk directly; Dawnport's trial and Manop work as in 15.11 |
| The cellar | the vocation's equipment in chests (TW IoD lists: knight soldier helmet, brass armor, brass legs, steel shield, health potion + a weapon from the Weaponmaster; paladin ranger's cloak, ranger legs, bow, spear, arrows, health potion; sorcerer mage hat, magician's robe, spellbook, wand of vortex, mana potion; druid the same with a snakebite rod); a dungeon below for levels below 10 | doors sealed for everyone, chests empty, Weaponmaster silent, sorcerer dungeon unreachable |
| Level 10 on the Isle | three messages over ten minutes, then out of the dungeon (TW IoD) | nothing |
| Captain Kurt | first the Adventurer's Stone from the chest by him (`Kurt:4`); no vocation: `Kurt:6` / `Kurt:12`; with a vocation `Kurt:8` and the passage: home city chosen (Ab'Dendriel, Ankrahmun, Carlin, Darashia, Edron, Liberty Bay, Port Hope, Thais, Thais Peninsula, Venore); festival items vanish near him (TW CoD); at most 1000 gold carried (TW IoD) | city talk only (N3); vocation players get his usual greeting; no passage |
| Quest Log | "Child of Destiny" exists (TW "Child of Destiny Quest": log yes), its texts are not recorded anywhere; it never completes in real Tibia (TW CoD) | none |

## The steps

`Questline` = `Storage.Quest.U9_80.ChildOfDestiny.Questline` (44001), `Festival` = `.Festival` (44002); all storages in
section "Storages".

| # | Trigger | Lines (source) | Storage | Items | Teleport |
|---|---|---|---|---|---|
| 1 | **The Oracle**, "hi", level 8-9, no vocation | greeting `Oracle:6`; "yes" -> `Oracle:8`; "yes" -> `Oracle:12`. Any other answer to either question -> `Oracle:10` and the talk ends (D-IoD4). Level < 8 -> `Oracle:2`; level >= 10 -> `Oracle:4`; with a vocation -> the upstream line "YOU ALREADY HAVE A VOCATION!" (kept, D-IoD4); farewell/walkaway `Oracle:14` (already) | `Questline` = 1 | keeps everything | Isle temple `32091,32027,7`, town = 4 |
| 2 | **Neill**: the welcome (N3, unchanged) -> "yes" -> "OK" -> the tour question; "skip" here or any time -> `Neill:46`; "yes" -> `Neill:48` = skipped. Otherwise his last tour step (N3 `f4`, `Neill:34-36`) | `Neill:46`, `Neill:48` | after `f4`: `Festival` = max(1), `SwordTime` = now; skip: `Festival` = 7, `Questline` = 2 | mean knight sword 17109 with the `f4` lines (D-IoD6); "sword" later: `Neill:42` + sword, within 5 min `Neill:44` | - |
| 2b | the shield box in Neill's tent `32070,32024` | standard "You have found a studded shield." | - | studded shield 3426, only while the player has none | - |
| 3 | **Tylius**: greeting (N3) -> "yes" -> lesson (N3, `Tylius:17-21`, ends "Ready for the staff?") -> "ready"/"yes" -> `Tylius:25-26` | `Tylius:25-26`; later greeting `Tylius:7`; "staff" -> `Tylius:43-44`, within 5 min `Tylius:46`; "skip tutorial" -> `Tylius:48`, "yes" -> `Tylius:52` (skip), "no" -> `Tylius:50` | `Festival` = max(2), `StaffTime`; skip as in 2 | sorcerer and druid staff 17111 | - |
| 3b | the food chest `32079,32014` | standard "You have found 3 meats." | `Boxes` bit 1 | 3 meat 3577, once | - |
| 4 | **Shanoya**: `Festival` < 2 -> `Shanoya:6` and the talk ends; = 2 -> greeting (N3, `Shanoya:10`) -> "yes"/"again" -> lesson (N3, `Shanoya:14-16`); >= 3 -> `Shanoya:8`, "yes"/"again" -> the lesson again | - | after the lesson `Festival` = max(3) | - | - |
| 4b | the spear box `32085,32009` (players without a vocation) | standard "You have found 3 mean paladin spears."; within 60 s standard "The box is empty." | `SpearTime` | 3 mean paladin spears 17110 every 60 s | - |
| 5 | **Salbra** (new spawn): `Festival` < 3 -> `Salbra:6`, talk ends; = 3 -> `Salbra:16-17` and chapter 1 (spells); = 4 -> `Salbra:12` (again -> chapter 1 from `Salbra:31`, "proceed" -> chapter 2); = 5 or more -> `Salbra:14` ("again" -> a new rune, "proceed" -> chapter 3). The chapters' yes/no paths are in "NPCs" | see NPCs | chapter 1 done: `Festival` = max(4); chapter 2: max(5) + `RuneTime`; chapter 3: `Festival` = 6, `Questline` = 2 | 10 lightest magic missile runes 17512 (every 5 min: `Salbra:48`; no room: TW CoD's backpack line); chapter 3 hurts the player 85 (never below 1 health) | - |
| 5b | the mana potion box `32097,32010` | standard "You have found a mana potion." | `Boxes` bit 2 | mana potion 268, once | - |
| 6 | **Gate of Initiates** `32107,32012` / `32108,32012`, stepping north with `Questline` >= 2 | the congratulation from TW CoD, once | `Gate` = 1 | - | - |
| 6b | stepping south over the gate with `Gate` = 1 or a vocation | ours: "The festival is over for you." | - | - | back to where the player came from (D-IoD8) |
| 7 | **The Destiny Seer** (optional, new spawn): "question" -> distance/close -> bow, spear, magic -> heal, death | `Seer:26/28/30/32/34/36`, "close" TW Seer | - | - | - |
| 8 | **A master**, no vocation, `Questline` < 2 | `Estrella:6` (= `Yandur:6`) at all four, the talk ends (D-IoD5) | - | - | - |
| 9 | **A master**, no vocation, `Questline` >= 2: the existing talk and quiz, then the vocation (per master in "NPCs") | Estrella `Estrella:113-116`; Yandur `Yandur:173-176`; Hykrion and Narai ours | vocation set (skills kept, D-IoD3; `LevelStats.check`), the vocation's door key (`KnightDoor`...`DruidDoor`) = 1, `Questline` = 3 | - | - |
| 10 | **Cellar door** of the master's house | others: Canary's "The door seems to be sealed against unwanted intruders." | key via `QuestDoorAction` | - | the door's own teleport through |
| 10b | **Cellar chests** (16, by uid) | standard "You have found a/an X."; again: standard "The chest is empty." | `Chests` bit (uid - 61900) | per chest, see "Items" | - |
| 10c | **Weaponmaster** (knights): `Weaponmaster:2` -> "choice" `:4` -> mace `:6-8` / axe `:10` / sword `:12-13` -> "yes" `:15`; afterwards `:19` and the talk ends | - | `Weapon` = 1 | daramian mace 3327, steel axe 7773 or jagged sword 7774 | - |
| 10d | Yandur's rune `32110,31999,7` (anyone) | - | - | heals to full (D-IoD19) | - |
| 11 | **Captain Kurt**, vocation, the stone chest `32102,31963,6` not opened | `Kurt:4`, the talk ends | - | - | - |
| 11b | the stone chest | standard "You have found a bag." | `StoneChest` = 1 | bag 2853 with adventurer's stone 16277 and a parchment 2835 with TW Book's text, once | - |
| 11c | **Kurt**, vocation, chest opened: `Kurt:8` -> "yes" -> `Kurt:103`; "no" -> `Kurt:96` -> "no" -> `Kurt:98-99`; anything else once -> `Kurt:101`. "passage"/"sail"/"travel" any time -> `Kurt:103`. In the city question a city name -> its "So it's ..." line (`Kurt:48/52/56/60/64/68/72/76/80`; Thais Peninsula / Hector's Peninsula `Kurt:105`) -> "yes" -> `Kurt:109`; "no" -> `Kurt:107` | see left | `Questline` = 4; `Storage.Dawnport.Mainland` = 1 (as Captain Dreadnought) | festival items 17109/17110/17111/17512 removed, with TW CoD's message when any were removed | the city's harbour square, town = that city (Thais Peninsula: the pier `32476,32292,7`, town Thais) |
| 12 | **Level 10** reached while on the Isle | TW IoD's three messages: at once; after 5 minutes if still in a dungeon (z >= 9 inside the island); after 10 minutes, still there -> moved out with the third | `LevelTen` = 1 | - | after 10 min: the Isle temple |

Between steps the NPCs repeat their stage's greeting; nothing later answers early (a player without a vocation asking
Kurt for a passage gets `Kurt:12`; a master's last "yes" before the festival is impossible because the talk ends at the
greeting).

## NPCs

How the route plugs in (see "Code"): `IsleOfDestiny.dialogue` gets a per-NPC **route** table
(`IsleOfDestiny.route[<npc name>]`) consulted first: its greeting (may end the talk), its states (may add answers to the
N3 states of the same name), its entries, and `after[<N3 state>]` hooks that run after an N3 answer from that state
(they may give items and set the next state, e.g. Tylius' `ready`). Lines below are
"route" unless marked N3 (already in `deploy/n3/isle_of_destiny.json`, unchanged).

| NPC | File / spawn | Look | What changes |
|---|---|---|---|
| The Oracle | `npc/the_oracle.lua` (in overrides already: upstream copy) | as is (angel statue) | talk rewritten: step 1. Town list, vocation list and Monk removed (D-IoD2) |
| Neill | as is | as is | greeting by stage: `Festival` <= 0 -> N3 welcome (start `f1`); = 1 -> `Neill:10-11` (no question; "sword", "tell" answer); >= 2, or any vocation -> `Neill:13` (D-IoD7). `after.f4`: sword + `Festival` 1 + `SwordTime`. Entries: "skip" (also "skip tutorial") -> `Neill:46` -> state `skip`: "yes" -> `Neill:48` + skip; "sword" (`Festival` >= 1, no vocation) -> `Neill:42` + sword or `Neill:44` |
| Tylius | as is | as is | greeting: `Festival` >= 2 or a vocation -> `Tylius:7`; else N3 (start `intro`). `after.intro` (the "yes" answer) -> state `ready`: "ready"/"yes" -> `Tylius:25-26` + staff, `Festival` max(2), `StaffTime`. Entries: "staff" (`Festival` >= 2, no vocation) -> `Tylius:43-44` + staff or `Tylius:46`; "skip tutorial" -> `Tylius:48` -> state `skip`: "yes" -> `Tylius:52` + skip, "no" -> `Tylius:50`. "again" and "mana" stay N3 keywords |
| Shanoya | as is | as is | greeting: `Festival` < 2 -> `Shanoya:6`, talk ends; = 2 -> N3 (start `intro`); >= 3 (also 7) -> `Shanoya:8`, start `intro` (D-IoD7). `after.intro` on "yes"/"again" -> `Festival` max(3) |
| Salbra | `npc/salbra.lua` (placeholder today); **new spawn** `32097,32011,7` | today female Noblewoman 140 (placeholder): match TW's sprite (turquoise head cloth, white top, red skirt) in the 15.11 client as D-AF7 did (D-IoD17) | N3 (new JSON entry): name `Salbra:8`, job `:10`, farewell `:81`, walkaway `:83`, voices `:2-4`, `dialogue {}`. Route greeting as step 5. **Chapter 1** (state names ours): `c1` ("Are you ready?"): "ready"/"yes" -> `Salbra:19` in its ready form ("Lovely! ..." + the shared rest) + `:20-21`; "no" -> `:19` in its no form ("Hmm. But you really need to hear this: " + the shared rest) + `:20-21`; both -> `c1a`. `c1a`: ready/yes/ok -> `:33`, no -> `:23`; -> `c1b`: ok/yes -> `:35`, no -> `:25`; -> `c1c`: ok/yes -> `:37`, no -> `:27`; -> `c1d`: ok/yes -> `:39`, no -> `:29`; chapter done. `c1done` (after `:12`): "again" -> `:31` -> `c1a`; "proceed" -> `:41` -> `c2`. **Chapter 2** `c2`: "no" -> `:43` (stays); ready/yes/again -> `:45-46` + runes (5 min: `:48`). `c2done` (after `:14`): "again" -> `:45-46` + rune (or `:48`); "proceed" -> `:50` -> `c3`. **Chapter 3** `c3`: ready/yes -> `:67` -> `c3b`; no -> `:52` -> `c3a`. `c3a`: ready/yes -> `:67` -> `c3b`; no -> `:54` -> `c3c`. `c3b`: ok/yes -> `:69` -> `c3c`; no -> `:54` -> `c3c`. `c3c`: ok/yes -> `:71` -> `c3d`; no -> `:56` -> `c3d`. `c3d`: ok/yes -> `:73-75` + 85 damage -> `c3e`; no -> `:58-60` + 85 damage -> `c3e`. `c3e`: yes -> `:77-79`; no -> `:62-65`; both: `Festival` 6, `Questline` 2. Her "skip tutorial" claim (`:65`) is not backed by a line of hers (D-IoD20) |
| Willow | `npc/willow.lua` (placeholder); **new spawn** `32079,32019,7` | female druid in green and brown (TW sprite; D-IoD17) | N3 only: greeting `Willow:5`, keywords `:7-47` (name, willow, yandur, tylius, shanoya, neill, ula, salbra, nature, druids, sorcerers, paladins, spells, runes, magic; multi-line answers split at "..."), farewell `:49`, walkaway `:51`, voices `:2-3` |
| The Destiny Seer | `npc/the_destiny_seer.lua` (placeholder, in overrides); **new spawn** `32115,32015,7` | an object NPC: a dark hooded statue (TW sprite); proposal `lookTypeEx` 19131 "dark mage statue" (on our map in the cellars), check it against the sprite (D-IoD17) | N3 only: greeting `Seer:8`, keywords name `:10`, job `:12`, "the destiny seer" `:14`, trainer `:16`, knight/paladin/sorcerer/druid `:18-24`; `dialogue`: entry "question" -> `:26` -> state `q`: distance -> `:28` -> `d`; close -> TW Seer ("go seek the knight Hykrion ..."); `d`: bow/spear -> `:30`; magic -> `:32` -> `m`; `m`: heal -> `:34`; death -> `:36`. Farewell TW Seer ("Goodbye, child."), walkaway `:38`, voices `:2-4`. Optional: `:6` to anyone speaking to it without a greeting (hand-written outside the N3 block, as the Blind Orc's A3 fix) |
| Sorcerer Estrella | as is | as is | route greeting (no vocation, `Questline` < 2): `Estrella:6`, ends. States: `sure` "yes" -> the same N3 text ("Be aware ...", `Estrella:111`) **and** next `announce`; `announce` "yes" -> `Estrella:113-116` + sorcerer. `q5` "yes" -> `Estrella:109` -> `sure` (D-IoD11) |
| Druid Yandur | as is | as is | route greeting as above (`Yandur:6`). `sure` "yes" -> `Yandur:173-176` + druid. `lecture` "short" -> N3 text (`Yandur:105`) and next `shortq`; `shortq` yes/no -> the N3 `q5` text ("Well, anyway ...", D-IoD11) -> `q6` |
| Knight Hykrion | as is | as is | route greeting as above (`Estrella:6`'s text). `choice` "knighthood" -> N3 text (`Hykrion:101`) and next `sure`; `sure` "yes" -> **ours** (Hykrion's speech) + knight; "no" -> nothing. `q5` "yes" -> `Hykrion:101` -> `sure`. `lecture` "short" -> N3 text (`Hykrion:111`) and next `shortq`; `shortq` "yes" -> the N3 `start`/"yes" text ("Yes, that's the attitude ...") -> `choice`; "no" -> the N3 `q5`/"no" text (D-IoD11) |
| Paladin Narai | as is | as is | route greeting as above. `shortq` "yes" -> the N3 `shortq`/"no" text ("Anyway um ...") -> `turn` (D-IoD11). `turn` "yes" -> **ours** (Narai's speech) + paladin. Her right quiz answers (bow, holy, distance, arrows) are the Narai chat's (`deploy/NARAI-CHAT-PROMPT.md`); until it runs, "arrows" ends her quiz without the `turn` question (Finding 11) |
| Weaponmaster | `npc/weaponmaster.lua` (silent; spawned at `32085,31977,8`) | today Noblewoman 140: TW sprite shows a blond man in white and beige (D-IoD17) | route: greeting (knight, `Weapon` unset) `Weaponmaster:2`; "choice" `:4`; "daramian mace"/"mace" `:6-8`, "steel axe"/"axe" `:10`, "jagged sword"/"sword" `:12-13`, each -> `confirm`; `confirm` "yes" -> `:15` + the weapon, `Weapon` = 1; "no" -> nothing (D-IoD23). Greeting with `Weapon` set: `:19`, talk ends. Farewell `:17` (N3) |
| Captain Kurt | as is | today Noblewoman 140: TW sprite shows a pirate captain (male) (D-IoD17, Finding 4) | route greeting: vocation and `StoneChest` unset -> `Kurt:4`, ends; vocation -> `Kurt:8` with the vocation's name filled in -> state `greet` (see step 11c); no vocation -> N3 (`Kurt:6`). Entries: "passage"/"sail"/"travel": no vocation `Kurt:12`; vocation `Kurt:103` -> `city`. `city`: "thais peninsula", "hector", "peninsula" (before "thais") -> `Kurt:105`; Ab'Dendriel, Ankrahmun, Carlin, Darashia, Edron, Liberty Bay, Port Hope, Thais, Venore -> their confirm lines; -> `confirm`: "yes" -> `Kurt:109` + sail; "no" -> `Kurt:107` -> `city`. Other cities keep their N3 answers in every state. Optional voice: TW sound ("Harr! Wanna go off this island? ...", `Kurt:2`) |
| Raffael, Willem, Ula | unchanged | | |

Players with a vocation keep the masters' N3 greetings (Estrella/Yandur "own", Hykrion/Narai "other"); the missing
greetings (Estrella/Yandur for other vocations, Hykrion/Narai for their own) stay missing: no source (as in N4).

## Storages

`Storage.Quest.U9_80.ChildOfDestiny` (the empty table already in `storages.lua` line 1829, update 9.80's reserved range
44001-44100):

| Name | Key | Values |
|---|---|---|
| `Questline` | 44001 | 1 on the Isle (the Oracle), 2 festival done (finished or skipped), 3 vocation chosen, 4 sailed with Kurt |
| `Festival` | 44002 | 1 Neill's lesson, 2 Tylius' staff, 3 Shanoya's lesson, 4 Salbra spells, 5 Salbra runes, 6 Salbra healing (finished), 7 skipped |
| `Gate` | 44003 | 1 = crossed the gate northwards after the festival (no way back) |
| `SwordTime` | 44004 | `os.time()` of the last training sword (5 minutes) |
| `StaffTime` | 44005 | the last staff (5 minutes) |
| `RuneTime` | 44006 | the last runes (5 minutes) |
| `SpearTime` | 44007 | the last spears (60 seconds) |
| `Boxes` | 44008 | bits: 1 food chest, 2 mana potion box |
| `Chests` | 44009 | bits: uid - 61900 (bits 0-3, 7-18) |
| `KnightDoor` | 44010 | 1 = may pass the knight cellar door (it is the door's action id) |
| `PaladinDoor` | 44011 | the same, paladin |
| `SorcererDoor` | 44012 | sorcerer |
| `DruidDoor` | 44013 | druid |
| `Weapon` | 44014 | 1 = the Weaponmaster's weapon taken |
| `StoneChest` | 44015 | 1 = Kurt's chest opened |
| `LevelTen` | 44016 | 1 = the level-10 messages ran |

The U9_80 range is shared out so no two designs collide (overnight chat, 2026-10-04): **44001-44030 Child of Destiny**
(this design: 44001-44016, room to grow), **44031-44050 Goblin Merchant** (not designed yet), **44051-44061 Venore
Daily Tasks** (`deploy/quests/norman-the-foreman.md`, renumbered from 44001-44011), 44062-44100 free.
**Proof the range is free (2026-10-04):** `tools/storage-check.php` with `DUMP_PATHS=1` lists
2,626 defined paths, none with a value in 43990-44120; `Select-String` over all 6,067 `.lua/.xml/.json/.sql/.toml/.cpp/
.hpp/.h` files under `server\` (Grep alone misses files there) finds 44001-44100 only as item ids (corpses 44012-44026
and 44036-44039, spiritual horseshoe 44048, exercise shields 44064-44067: loot, shops, items.xml) and the range comment
in `storages.lua:1807`; the same in `deploy\tests` and `deploy\server-overrides`; no map action/unique id in the range
(`logs/mapaudit-20260928-p2/map-ids.tsv`, 2,626 items); no `player_storage` row in 44001-44100 (read-only SELECT).
Also free: no row for 61900-61920 (the cellar chests' uids, which `quest_system1` would use as storage keys) and none for
1001 (the doors' current key).

## Items and creatures

All ids exist in our `items.xml` and in the 15.11 client's appearances (checked).

| Id | Item | Where |
|---|---|---|
| 17109 | mean knight sword ("only for players without vocation"; no `weaponType` in items.xml, see Finding 8) | Neill |
| 3426 | studded shield | Neill's box `32070,32024` |
| 17111 | sorcerer and druid staff (wand, energy, range 3) | Tylius |
| 3577 | meat (x3) | food chest `32079,32014` |
| 17110 | mean paladin spear (x3, stackable) | spear box `32085,32009` |
| 17512 | lightest magic missile rune (x10; rune spell "adori dis min vis" exists) | Salbra |
| 268 | mana potion | Salbra's box `32097,32010`; sorcerer/druid chests |
| 266 | health potion | knight/paladin chests |
| 3375, 3359, 3372, 3409 | soldier helmet, brass armor, brass legs, steel shield | knight chests 61900, 61901, 61902, 61903 (+ health potion) |
| 3327, 7773, 7774 | daramian mace, steel axe, jagged sword | Weaponmaster |
| 3571, 8095, 3350 + 3447 x100, 3277 | ranger's cloak, ranger legs, bow + 100 arrows, spear | paladin chests 61907, 61908, 61909, 61910 (+ health potion) |
| 7992, 7991, 3059, 3074 | mage hat, magician's robe, spellbook, wand of vortex | sorcerer chests 61911, 61912, 61913, 61914 (+ mana potion) |
| 7992, 7991, 3059, 3066 | mage hat, magician's robe, spellbook, snakebite rod | druid chests 61915, 61916, 61917, 61918 (+ mana potion) |
| 2853, 16277, 2835 | bag, adventurer's stone, parchment (writeable; TW Book's text) | Kurt's chest |
| 2472 | chest | created at `32102,31963,6` (Kurt's) |
| 8144 | large hole (floor change down) | created at `32084,32017,8` (sorcerer dungeon, D-IoD15) |
| 8091 | spell rune ("Yandur's healing rune") | on the map `32110,31999,7` |
| Party Skeleton | 40 health, 0 experience, not hostile | new spawns (step "Code"); TibiaWiki: melee 0-3 only, ours also drains life (Finding 7) |

Spells: Practise Fire Wave ("exevo dis flam hur") and Practise Healing ("exura dis") are vocation "none" level 1 and
need no learning; Light, Light Healing, Wound Cleansing and Apprentice's Strike need no learning either (no `needLearn`):
Salbra and the masters only talk, nothing to teach in code.

## Quest Log

Real Tibia has a log ("Child of Destiny", TW "Child of Destiny Quest": log yes) whose text nobody recorded: ours
(D-IoD18). New catalog file `lib/core/quests/catalog/055_child_of_destiny.lua` (+ `init.lua`), mission ids 55001-55002 (the Venore Daily Tasks design takes `056` and 56001-56004; build order: this quest first)
(free: the highest today is 54002). Quest "Child of Destiny", start `Questline` 1:

| Mission | Storage, values | Text (ours; "/" = a new paragraph) |
|---|---|---|
| "The Festival of Initiates" | `Questline` 1-2 | 1: You came to the Isle of Destiny to choose your vocation. / The Festival of Initiates in the tents near the temple shows how each vocation fights. Neill, in front of the first tent, starts the tour. / Close combat (Neill): done or not yet / Staff (Tylius): ... / Distance (Shanoya): ... / Spells (Salbra): ... / Runes (Salbra): ... / Healing (Salbra): ... / If you already know your vocation, say "skip tutorial" to Neill or Tylius. 2: You finished the festival. (skipped: You skipped the festival tour.) |
| "Choose Your Vocation" | `Questline` 2-4 | 2: Talk to one of the four masters. Their houses stand around the fountain north of the festival: Knight Hykrion, Paladin Narai, Sorcerer Estrella and Druid Yandur. / Not sure? Ask the Destiny Seer in the last tent. 3: You are a <vocation> now. / Your equipment waits in the chests in the cellar of <master>'s house. (knights: The Weaponmaster down there gives you your first weapon.) / When you are ready, ask Captain Kurt for a passage. His ship lies north of the houses. Take your adventurer's stone from the chest on his ship first. 4: Captain Kurt brought you to <town>. Your adventure begins! |

The Rookie Guard's last log text already sends players to the Isle (catalog 042, state 15).

## Rewards

Festival: mean knight sword, studded shield, sorcerer and druid staff, 3 meat, 3 mean paladin spears (every 60 s), 10
lightest magic missile runes, a mana potion (the sword, staff, spears and runes vanish at Kurt). Vocation: the four or
five items of the cellar plus a potion (and the knight's weapon). Kurt: a bag with the adventurer's stone and the
parchment; the free passage to a home city. No achievement (none known). Experience only from the dungeons (level < 10).

## Code

Every file in both `server/` and `deploy/server-overrides/` (same relative path), one `deploy/PATCHES.md` row. Line
endings: the NPC files are LF; `Edit` flattens mixed endings (memory "canary-engine-pitfalls"), check with `git diff`.

| File | Change |
|---|---|
| `data-otservbr-global/lib/core/storages.lua` | fill `ChildOfDestiny` (16 keys above) |
| `data-otservbr-global/lib/others/isle_of_destiny.lua` | the route hooks: `IsleOfDestiny.route = {}`; in `CALLBACK_GREET`, `route.greet(player)` first (returns text, start state, close; close = say it, `resetNpc`, return false, as the Oracle does); in `CALLBACK_ON_SAY` the order farewell -> `route.states[asked]` -> N3 `def.states[asked]` (then `route.after[asked]`, which may set the next state) -> `route.entries` -> N3 `def.entries` -> keywords. Answer fields added: `action = function(npc, player)` (may return a replacement text and next state, e.g. a cooldown), `need = function(player)` (the answer counts only if true), `text` may be a function of the player. Header comment updated (the route now exists) |
| `data-otservbr-global/lib/quests/child_of_destiny.lua` (new; `dofile` in `lib/quests/quest.lua`) | `ChildOfDestiny`: storages, stages, item ids, positions, destinations (table above), `DOOR[vocation]`, the chest table (uid -> items), `becomeVocation(player, id)` (`setVocation(Vocation(id))`, `LevelStats.check(player)`, door key, `Questline` 3, a blue sparkle), `skipFestival`, `giveTraining(player, kind)` (cooldowns), `removeFestivalItems`, `sail(player, townId)`, `questLog` texts, and the `IsleOfDestiny.route` tables of Neill, Tylius, Shanoya, Salbra, the four masters, the Weaponmaster, Kurt. CipSoft lines copied verbatim from the sources named here |
| `data-otservbr-global/npc/the_oracle.lua` | step 1 (CipSoft's lines; `TOWNS_LIST.ISLAND_OF_DESTINY`) |
| `deploy/n3/isle_of_destiny.json` | new entries Salbra, Willow, The Destiny Seer (with its `dialogue`), Weaponmaster (farewell, `dialogue {}`); `dialogue {}` for any route NPC that has none; Kurt's `source` note; the test fixes in "Tests"; then `tools\php\php.exe tools\npc-audit\n3-apply.php . deploy\n3\isle_of_destiny.json` (writes the NPC blocks in both copies and `deploy/tests/n3_isle_of_destiny.lua`) |
| `npc/salbra.lua`, `willow.lua`, `the_destiny_seer.lua`, `weaponmaster.lua`, `captain_kurt.lua` | looks (outside the N3 block; D-IoD17); the Seer's unfocused line (optional) |
| `data-otservbr-global/world/otservbr-npc.xml` | three spawns: Salbra `32097,32011,7`, The Destiny Seer `32115,32015,7`, Willow `32079,32019,7` (radius 1, next to the other Isle entries around line 1616) |
| `data-otservbr-global/world/otservbr-monster.xml` | Party Skeletons, 60 s (D-IoD16): first tent centre `32072,32021` r 2 (`32070,32020`, `32072,32021`, `32074,32022`); Tylius `32077,32010` r 2 (`32075,32009`, `32077,32011`, `32079,32010`); Shanoya `32090,32011` r 1 (`32089,32010`, `32091,32012`); Salbra `32101,32011` r 2 (`32100,32010`, `32102,32012`); all walkable |
| `data-otservbr-global/startup/tables/door_quest.lua` | `QuestDoorAction`: `[KnightDoor] = { itemId = 1644, itemPos = {{32085,31988,8}} }`, `[PaladinDoor] = { 1644, {{32112,31988,8}} }`, `[SorcererDoor] = { 1676, {{32085,32003,8}} }`, `[DruidDoor] = { 6203, {{32111,32003,8}} }` (replaces aid 1001; `closing_door.lua` keeps others out of the open door) |
| `data-otservbr-global/startup/tables/create_item.lua` | `[8144]` at `32084,32017,8`; `[2472]` at `32102,31963,6` |
| `data-otservbr-global/scripts/quests/child_of_destiny/actions_child_of_destiny.lua` (new) | the 16 cellar chests by uid (uid beats the knight chests' aid 2000); by position: Neill's box `32070,32024,7`, the food chest `32079,32014,7`, the spear box `32085,32009,7`, the mana box `32097,32010,7`, Kurt's chest `32102,31963,6`; Yandur's rune by item id 8091. Messages and capacity/room refusals as `quest_reward_common.lua` / `quest_system1.lua` word them |
| `.../movements_child_of_destiny.lua` (new) | `onStepIn` by position on `32107,32012,7` and `32108,32012,7` (step 6/6b; compare `fromPosition.y`) |
| `.../creaturescripts_child_of_destiny.lua` (new) | login registers an `advance` event for players whose town is 4; level 9 -> 10 on the Isle: step 12 (two `addEvent`s; delays in `ChildOfDestiny.LEVEL_TEN_DELAYS` so the test can shorten them) |
| `data-otservbr-global/lib/core/quests/catalog/055_child_of_destiny.lua` (new), `init.lua` | the Quest Log |
| `data-otservbr-global/monster/event_creatures/party_skeleton.lua` (optional) | TibiaWiki's attacks: melee 0-3, no life drain (Finding 7) |
| `data/items/items.xml` (only if the test shows the sword does not hit) | `weaponType="sword"` on 17109 (Finding 8) |
| `deploy/PATCHES.md` | one row: what, why, the decisions, the tests |
| `deploy/LAUNCH-PLAN.md` | N2 follow-ups (1) and the N4 row: the route done; one D row (next free number) listing D-IoD1..25 "to confirm"; the findings below as rows; owner to-do: confirm the decisions and our lines |

## Tests

Bot tests in the style of `af_lib.lua` / `af1_start.lua` / `n3_isle_of_destiny.lua`, run one per `run.ps1` call
(`-Bots 1`; GOD and the bot are needed). Bot Tester 1 (DB 2026-10-04): level 48 knight (vocation 4), town 8 (Thais),
`32367,32230,7`, health 1035/1035, mana 475/475, capacity 1845, holds `RookgaardDestiny` 30020 = 1. Rules:

- `deploy/tests/iod_lib.lua` (new, like `af_lib.lua`): `KEYS` (44001-44016), `ITEMS` (17109, 17110, 17111, 17512, 3426,
  3577, 268, 266, 3375, 3359, 3372, 3409, 3327, 7773, 7774, 3571, 8095, 3350, 3447, 3277, 7992, 7991, 3059, 3074, 3066,
  2853, 16277, 2835), `snapshot`/`restore` (items, vocation, town, position, health, mana), `reset` (keys to -1),
  `fakeLevel(bot, n)` (a Lua override of `Player.getLevel` for the bot's id, returns a restore function), `forgetTracker`
  (as `AFT.forgetTracker`, quest "Child of Destiny"), `handlers(t, path)` (as `AFT.handlers`).
- The bot's vocation is set to none (`setVocation(Vocation(0))`) only for the steps that need it and set back to knight
  at the end of every test, also on failure (pcall); town back to 8, position back home, keys reset, items restored.
- **Never fake the level while `ChildOfDestiny.becomeVocation` runs**: `LevelStats.check` would rewrite the bot's base
  health/mana/capacity to level-8 values. Fake the level only around the Oracle's greeting (iod1); everything else runs
  at the bot's real level 48 (`LevelStats.check` returns at once above level 9).
- Only z7 and z8 of the Isle are visited (no monsters there; the new Party Skeletons are not hostile). The sorcerer hole
  leads to z9 next to skeleton spawns: that check is one server tick (teleport onto the hole, read the position, teleport
  back), as `AFT.visit`.

| Test | Covers |
|---|---|
| `iod1_oracle` | level 7/10 lines (fake level), vocation line, the two questions with "no" and with "yes"; arrival square, town 4, `Questline` 1, Quest Log mission 1 |
| `iod2_neill_tylius` | Neill's three greetings by stage, the tour, the sword with the last tour line, "sword" and its 5-minute refusal (set `SwordTime` back to test again), "skip"/"skip tutorial" (both NPCs, yes and no), Tylius' staff, "staff" and its refusal, the shield box (one at a time), the food chest (once) |
| `iod3_shanoya_salbra` | Shanoya's three greetings, the spear box and its 60 s; Salbra's greetings at every stage, all three chapters on the ok path and on the no path, the runes and their 5 minutes, the 85 damage (health restored after; never lethal: check with health set to 50), the mana box; `Questline` 2 at the end |
| `iod4_gate_seer` | the gate north (message once, `Gate`), south refused after (`Gate` = 1 or a vocation), south allowed before; the Destiny Seer's four answers and its topics; Willow (also in the N3 test) |
| `iod5_masters` | the "did not learn" greeting at all four; each master's way to the vocation (Estrella sure/announce and q5, Yandur sure and short, Hykrion knighthood, q5, short, Narai shortq and turn): vocation, door key, `Questline` 3, the speech word for word; the bot back to knight after each |
| `iod6_cellars` | the four doors (own key opens, no key: Canary's message), the 16 chests (items, once, "empty", no capacity), the Weaponmaster (all three choices, once, the second greeting), the sorcerer hole exists and leads down, Yandur's rune heals |
| `iod7_kurt` | the chest gate (`Kurt:4`), the chest (bag, stone, parchment text), the vocation greeting and its three answers, "passage" without a vocation, every city's confirm line, sailing to each of the ten places (town, square), the festival items removed with the message, `Questline` 4, `Storage.Dawnport.Mainland` |
| `iod8_level_ten` | the advance handler (shortened delays): the three messages, out of a dungeon square after the second delay, nothing when the player left in time or is not on the Isle |
| `iod9_full` | the whole route in one run: Oracle -> festival -> gate -> master -> cellar -> Kurt |
| `n3_isle_of_destiny` (regenerated) | must stay green after the JSON fixes below |

**Fixes to the N3 test** (through `deploy/n3/isle_of_destiny.json` "test" lines, then `n3-apply.php`): Kurt: say his
first "hi" with the vocation already set to none (his vocation greeting and passage are iod7's); Neill: after "go"
remove the training sword and reset `Festival`/`SwordTime`; Shanoya: set `Festival` 2 before her "hi", reset after; the
masters: wherever the test sets vocation 0, also set `Questline` 2, and reset it with the vocation; drop Hykrion's and
Estrella's `{ "yes", false }` steps (iod5 covers the last "yes"). Then `deploy/tests/npc-regression.ps1 -Only n3`.

Checks after the tests: startup 0 warnings (the new door/create-item entries log an error if an item id is not on its
square), `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
reports 0, `tools\npc-audit\npc-presence.php` shows the three NPCs present, optional full `mapaudit` run (no new
"missing" positions), and the bot's level/health/mana/capacity/vocation/town unchanged (`SELECT` on `players` id 14).

## Decisions made for the owner (delegated 2026-10-04, to confirm)

- **D-IoD1** Follow 15.11 (CipSoft's transcripts, the 15.11 client's NPC list), not the pre-8.2 Oracle.
- **D-IoD2** Monk: the Isle offers the four classic masters only, as 15.11 (no Monk master in the client's Isle list);
  the Oracle's direct vocation choice (Monk included) goes. Monk stays open through Dawnport, where every new character
  starts (trial pedestal, then Ambassador Manop); Rookgaard is reachable only from Dawnport. Alternative if the owner
  wants Monk for Rookgaard players: a fifth master with lines we write.
- **D-IoD3** Skills and magic level stay as they are (`setVocation`); Canary's `Player.changeVocation` converts skill
  tries and would lift a rook player's melee skills enormously (no-vocation multiplier 2.0 vs knight 1.1). Base health,
  mana, capacity from our `LevelStats.check` (only matters at level 9).
- **D-IoD4** The Oracle: any answer but "yes" to either question gets `Oracle:10` and ends the talk; a player with a
  vocation keeps the upstream "YOU ALREADY HAVE A VOCATION!" (no CipSoft line exists). No 1000-gold limit at Kurt and no
  "donate": our bank is one global account with no Rookgaard/Isle limit, so a limit on carried gold alone would only
  annoy.
- **D-IoD5** The festival counts as done after Salbra's healing chapter or a "skip"; the masters greet unfinished
  players with the CipSoft line recorded at Estrella and Yandur (the same text at all four) and end the talk.
- **D-IoD6** The training sword comes with Neill's last tour line (TW CoD's 2012 log shows the sword handed over at
  that step; CipSoft's current file has no offer); "sword" gives another after 5 minutes.
- **D-IoD7** Greetings no source has for a stage: Neill to players with a vocation `Neill:13`; Shanoya after a skip
  `Shanoya:8`; Salbra after finishing (or a skip) `Salbra:14`.
- **D-IoD8** The Gate of Initiates is `32107-32108,32012`: the congratulation northwards once the festival is done;
  afterwards (or with a vocation) the way back south is closed with our line. Players who did not finish may go back.
- **D-IoD9** The cellar doors become quest doors keyed per vocation (four storages set by the master).
- **D-IoD10** Which chest holds what and how many: one item per chest, the potion (1) with the weapon/shield chest, 100
  arrows with the bow, 1 spear (TibiaWiki lists the items, not the chests or amounts).
- **D-IoD11** Gaps inside the masters' talks are filled with their own CipSoft lines: Estrella/Hykrion's quiz "yes" ->
  their "Are you sure ..." question; Yandur's "Easy, right?" -> his "Well, anyway ..." question; Hykrion's "Alright?"
  yes -> his "Yes, that's the attitude ..." line, no -> his "Well, I won't talk you into it ..." line; Narai's "Cool,
  right?" yes -> her "Anyway um ..." line (CipSoft only recorded "no").
- **D-IoD12** Kurt: his chest created at `32102,31963,6`; the talk ends after `Kurt:4`; "yes" to his "Learn about the
  main Tibian cities?" gets no reply (no source; the city names answer); destinations are Captain Dreadnought's harbour
  squares; Thais Peninsula = the pier by Hector the Mentor with Thais as home town; the passage sets
  `Storage.Dawnport.Mainland` like Dreadnought (lets the account send later characters to Rookgaard through Inigo).
- **D-IoD13** The festival items vanish at Kurt's final "yes" (not on a square "near" him), with TW CoD's message.
- **D-IoD14** Level 10: the three messages and the move out after 10 minutes; the dungeon stairs do not refuse
  level-10 players (they are evicted by the timer only if it started on the Isle).
- **D-IoD15** The sorcerer dungeon gets a large hole (8144) at `32084,32017,8` above its existing up-stairs (missing
  on our map); if the engine's floor change misbehaves there, an `onStepIn` teleport to `32084,32018,9` instead.
- **D-IoD16** Party Skeletons in the four tents (2-3 each, counts ours); TibiaWiki's weaker attacks (optional).
- **D-IoD17** Looks of Salbra, Willow, the Destiny Seer, the Weaponmaster and Kurt matched to TibiaWiki's sprites in
  the 15.11 client during the build (as D-AF7), proposals in "NPCs"; the owner picks if unsure. **Built:** matched
  pixel by pixel, Narai too (owner rule 2026-10-04; see "Built").
- **D-IoD18** Quest Log "Child of Destiny" with two missions and our texts; it completes at Kurt (real Tibia's never
  completes, TW CoD calls that odd).
- **D-IoD19** Yandur's rune heals to full, unlimited, anyone (TW IoD "everlasting", TW Destiny Stayer "heal to full").
- **D-IoD20** "skip tutorial" works at Neill and Tylius only (the two with CipSoft lines), although Salbra's line says
  any festival NPC.
- **D-IoD21** Hykrion's and Narai's vocation speeches are ours (no source has them).
- **D-IoD22** The Seer's "close" answer and "bye" come from TibiaWiki's transcript (CipSoft's file lacks them).
- **D-IoD23** The Weaponmaster's weapon is given once; "no" to his question gets no reply.
- **D-IoD24** The training items are given only to players without a vocation; the boxes (shield, spears) too; the
  food chest and mana box to anyone, once.
- **D-IoD25** Kurt's "anything else" answer (`Kurt:101`) counts once right after his vocation greeting; after it his
  topics answer normally.

## Lines written by us (to confirm)

| Where | Line(s) (one NPC message per row) |
|---|---|
| Knight Hykrion, the knighthood | "SO BE IT! Rise, knight \|PLAYERNAME\|! Strength and courage be with you! Your first two spells are 'UTEVO LUX' and 'EXURA ICO' - light and wound cleansing. ..." |
| | "Say their magic words while you have enough mana. From now on, the cellar of this house is open to you. Take what you find in the chests down there, and ask the Weaponmaster for your first weapon. ..." |
| | "Prove yourself in the caves below, but do not linger too long - your place is on the main continent. ..." |
| | "The captain on the ship to the north will take you to a city of your choice. Farewell, young knight, and keep your blade clean!" |
| Paladin Narai, the paladin | "Yaaay! SO BE IT! You're a paladin now, \|PLAYERNAME\|! Your first two spells are 'UTEVO LUX' and 'EXURA' - light and light healing. Teehee! ..." |
| | "Just say the magic words when you have enough mana. Oh, and the cellar of this house is all yours now! Grab what's in the chests down there - a bow, arrows and more! ..." |
| | "Then go and hunt some trolls in the caves below! Run run run! But don't stay forever, the main continent is waiting for you! ..." |
| | "Captain Kurt's ship is up north, he'll bring you to any city you like. Seeeeee you out there, ranger!" |
| The Gate of Initiates, going back south | "The festival is over for you." |
| Quest Log | the texts in "Quest Log" |

(The spells match TW IoD: Light and Wound Cleansing for knights, Light and Light Healing for paladins. The standard
chest/box messages are the datapack's existing wording, not new lines.)

## Findings (for the tracker)

1. **Inigo (Dawnport) sends players to Rookgaard by accident** - `npc/inigo.lua:573`:
   `elseif npcHandler:getTopic(playerId) == 2 and MsgContains(message, "yes") or MsgContains(message, "sure") or MsgContains(message, "leave") then`
   binds as `(topic 2 and yes) or "sure" or "leave"`: any sentence with "sure" or "leave" ("how do I leave?") teleports
   the player to Rookgaard, resets the vocation (`changeVocation(NONE)`) and deletes the equipped items and nearly all
   of the backpack's contents (lines 581-629), with no level, account or confirmation check (a level 10+ character
   would then be stuck: the Oracle refuses it). Needs brackets. High.
2. The Oracle's level-10 line says "LEVEL 9 OR LOWER" (CipSoft `Oracle:4`: "8 OR 9"); fixed by step 1.
3. Seymour's destiny guess shows a placeholder to one player in four: `npc/seymour.lua:203`
   (`"<missing message, destiny for paladin>"`).
4. Captain Kurt, the Weaponmaster and the Salbra/Willow/Seer placeholders use look type 140 (the female Noblewoman);
   TibiaWiki's sprites differ (Kurt: a male pirate captain).
5. The knight cellar chests (aid 2000, uids 61900-61903) are empty: if reached, `quest_system1.lua` would hand out the
   chest item itself (120 oz); unreachable today (sealed door), fixed by the route's uid action.
6. The sorcerer dungeon cannot be entered: its up-stairs exist at `32084,32017,9`, the cellar above has no way down.
7. Party Skeleton: ours drains 7-13 life and hits 0-20; TibiaWiki: melee 0-3 only.
8. The mean knight sword (17109) has no `weaponType` in items.xml (the jagged sword has `weaponType="sword"`): check
   in-game that it attacks.
9. The Isle's surface has no protection zone at all (TibiaWiki: parts of the festival and the north are PZ); no effect
   on our no-PvP world.
10. Real Tibia limits the Isle bank (Raffael) to 1000 gold; ours has no limit (D-IoD4).
11. Narai's right quiz answers are not written yet (`deploy/NARAI-CHAT-PROMPT.md`); after "arrows" her quiz does not
    reach the "turn" question, so a perfect score cannot end in the vocation (the "information"/"short" path can).
12. Still missing (no source): Estrella's and Yandur's greeting for other vocations, Hykrion's and Narai's for their own.

## Could not verify

Hykrion's and Narai's real vocation speeches; Kurt's refusal over 1000 gold and his reply to "yes" after "Learn about
the main Tibian cities?"; what each cellar chest holds and the amounts; the number and places of the Party Skeletons;
the exact square of the Gate of Initiates (ours is the only passage); Salbra's greeting after the festival; the real
Quest Log texts; whether 15.11 really had no Monk path for Rookgaard players (strong evidence: the client's Isle list;
the tibia.com Monk news could not be read); whether the mean knight sword hits without a `weaponType`; whether the
engine's floor change works for a hole created over the "eastalt" stairs; TibiaWiki BR (blocked).

## Build plan (one game chat)

Rough time: 7-9 hours (code 3-4 h, tests 3-4 h, checks and paperwork 1 h). Before starting: read this file, the
memory notes on N3 and bot testing, `ListAgents` (other chats use the one local Canary: warn before restarting), and
whether the Narai chat ran (Finding 11).

1. **Storages**: fill `ChildOfDestiny` in `storages.lua` (both copies); `storage-check.php` -> 0.
2. **Lib hooks**: extend `lib/others/isle_of_destiny.lua` (route greeting/states/entries/after, `action`, `need`,
   text functions). Restart Canary (`run.ps1 -Restart` with a tiny test) and run `n3_isle_of_destiny`: 439/439 must still
   pass with no route registered.
3. **Quest lib**: `lib/quests/child_of_destiny.lua` (+ `quest.lua` line): ids, positions, destinations, chest table,
   `becomeVocation`, gifts and cooldowns, `sail`, Quest Log texts; then the route tables NPC by NPC (Neill, Tylius,
   Shanoya, Salbra, Estrella, Yandur, Hykrion, Narai, Weaponmaster, Kurt), copying each CipSoft line from the sources.
4. **The Oracle**: rewrite `npc/the_oracle.lua` (step 1).
5. **N3 JSON**: add Salbra, Willow, The Destiny Seer, Weaponmaster; `dialogue {}` where needed; the N3 test fixes;
   run `n3-apply.php`; set the looks in the NPC files (compare with the client's sprites; D-IoD17).
6. **World**: the three NPC spawns; the Party Skeleton spawns; `door_quest.lua` (four doors); `create_item.lua` (hole,
   Kurt's chest).
7. **Scripts**: `scripts/quests/child_of_destiny/` actions (chests by uid, boxes, Kurt's chest, Yandur's rune),
   movements (gate), creaturescripts (level 10).
8. **Quest Log**: `055_child_of_destiny.lua` + `init.lua`.
9. Optional: Party Skeleton attacks; 17109 `weaponType` if iod2 shows it does not hit.
10. **Restart and startup check**: 0 warnings (watch `loadLuaMapAction` errors for the doors/items).
11. **Tests**: write `iod_lib.lua`, then `iod1` ... `iod9`, one per `run.ps1` call, each green before the next;
    `n3_isle_of_destiny` and `npc-regression.ps1 -Only n3`; `p3_hector_flow` (Kurt's Thais Peninsula arrivals meet
    Hector) and the `af` tests are not affected but `npc0xx` should stay green.
12. **Checks**: `storage-check.php` 0; `npc-presence.php` (three NPCs present); the bot unchanged (`SELECT` players 14);
    optional full `mapaudit`.
13. **Paperwork**: `deploy/PATCHES.md` row; `deploy/LAUNCH-PLAN.md` (N2 (1), N4, the D row with D-IoD1..25, the
    findings, owner to-do "confirm the Isle decisions and our lines"); commit only your own files (one commit per
    part: lib, NPCs, world, scripts, tests, docs), `git diff --cached --name-only` first.
14. **Owner summary**: plain words, the decisions to confirm, our lines, how to try it (a level-8 character in Rookgaard
    -> the Oracle).
