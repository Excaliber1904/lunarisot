# NPC looks audit

Game content chat, 2026-10-04. The owner's rule (2026-10-04): every character look we cannot verify is researched and
set to the most accurate version, never "closest by eye". It started with Salbra: matched by eye, wrong. This audit
checked every NPC of the datapack (`server/data-otservbr-global/npc`, 1,035 named NPC files) against its TibiaWiki
sprite.

**Follow-up, 2026-10-05 (all settled):** the manual list, the item looks, the invisible and the no-page NPCs were
researched to the end with a renderer on our 15.11 client's own sprites ("Follow-up" below). Every named NPC file is
now exact or right for 15.11 by evidence (1,022 files, all in the in-game tests); the 16 unused custom NPCs are stubs
that register nothing, and Orion (ours) keeps its look. The owner picked two from pictures.

## Results

| | NPC files |
|---|---|
| **Fixed**: an exact pixel match found, the file changed (both copies) | **492** |
| Already exact (nothing to change) | 393 |
| Manual list: no exact match (below) | 89 |
| Item looks (`lookTypeEx`): not a sprite the tool can render | 32 |
| No TibiaWiki page (Canary-only or renamed NPCs) | 26 |
| No look at all (`a Skull`, `A Sleeping Dragon`, `Grumpy Stone`: invisible NPCs) | 3 |

The 492 changes, by kind: colours only on most; the outfit type changed on 11 (e.g. Neill, Shanoya, Ula and Willem on
the Isle of Destiny still wore Canary's Noblewoman placeholder, Neill being a man on TibiaWiki; Khanna, Mr. West,
Brewster, Ulala, A Beautiful Girl, A Ghostly Woman, Testserver Assistant); addons changed on about 30. Every changed
file says so in a comment above its outfit with the old values: `-- LunarisOT (2026-10, owner rule 2026-10-04):
TibiaWiki's sprite, matched pixel by pixel (NPC looks audit; was ...)`.

## Method

`tools/npc-audit/look-match.js` (the matcher, its header has the how-to and the traps) and this run's script, both in
the browser pane on an outfit-images.ots.me tab:

1. **Our looks**: `tools/npc-audit/npc-looks-list.php` (name and outfit of every NPC file).
2. **TibiaWiki's sprite**: every page of "Category:NPCs" (1,251), our names matched case-insensitively ("Norman the
   Foreman" = "Norman The Foreman", "Willow" = "Willow (NPC)"), each page's `File:<page>.gif` (1,009 found). The green
   name drawn over the sprite is removed and its rows are left out of the comparison.
3. **Shape**: renders of the outfit (walk frames and the standing pose, four directions, four addon sets) aligned with
   the sprite; the overlap of their pixels (1 = identical).
4. **Colours**: each paintable part (head, body, legs, feet) found by rendering it dark, then all 133 palette colours
   tried on the sprite's pixels of that part.
5. **Exact** = overlap at least 0.95 and the whole sprite within 5 of TibiaWiki's colours on average (GIF noise is about
   2). A part's colour is only changed when it fits with an error of 5 or less over at least 10 pixels; otherwise the
   old value stays. People whose outfit type did not fit were searched across all 126 outfits of their TibiaWiki
   gender.
6. Checked by eye on random samples (TibiaWiki, ours, the fix side by side). Written by
   `tools/npc-audit/npc-looks-apply.php` (both copies; LuaJIT syntax check of every changed file).
7. In game: `deploy/tests/looks2_npcs.lua` compares the live outfit of all 851 verified NPC names with these values
   (generated; it fails if anyone changes a verified look later). `looks1_npcs.lua` covers the first 9. Run after the
   restart of 2026-10-05 00:00 (0 startup warnings): 830 NPCs wear their TibiaWiki look; 21 names were not spawned at
   that moment (event and quest NPCs) and were skipped; `looks1_npcs` 11/11.

A first run compared against wrong current head colours (a bug in the run's script, fixed and re-checked), and a second
check per part found 39 more wrong small parts (hair, boots) that the whole-sprite average had hidden. Both are in the
numbers above.

## Manual list (89): no exact match, kept as they are

What the audit's checks found, by kind (all settled by the follow-up below; two notes here were wrong: Rafzan was not
right, and look type 668 renders fine from the client):

- **Creature-shaped NPCs whose TibiaWiki sprite is not their current creature type or pose** (best overlap 0.4-0.9):
  A Behemoth, A Dragon Lord, A Dragon Mother, An Old Dragonlord, Tamoril (the dragon look type 39 does not fit their
  pictures), A Grumpy Cyclops, A Sweaty Cyclops, A Majestic Warwolf, A Wrinkled Bonelord, the djinns on look type 80
  (Alesar, Bo'Ques, Fa'Hradin, Gabel, Haroun, Nah'Bob, Ocelus, Umar) and 51 (Baa'Leal, Ubaid, Zumtah), Asnarus and Jean
  Pierre (104), Kais, Malor and Yaman (103), Amra (1537), Auron, Cerebrir, Chuckles, Dr Merlay and Zirkon (285),
  Dreadeye, Emberwing, Ghost Of A Priest, Ghostly Wolf, Golem Guardian, Telas Golem, Ikassis, Izsh, King Tibianus,
  Ninev and Shimun (1199), Oblivion, Pyromental, Pythius The Rotten, Saideh, Stan, The Empress, The First Dragon,
  The Orc King, Vuzrog, Zarak, Strange Pipe (4 files; the look type 668 renders nothing usable).
  **Rafzan** is right (the same goblin sprite; TibiaWiki shows his idle animation, lifting his hat: checked by eye).
- **The shape fits but the colours do not** (an older or newer sprite, or a hood or hat over a paintable part):
  A Dwarven Ghost, Brom, Melfar, Uso (dwarf look type 69), Farhilorn and Shirtalis Of The Summer and Winter Court (990),
  Tamed Lion, Vanys, Eirik, Fynn and Sirik (Svargrond, 251: head and feet fit, body and legs do not), Arkulius,
  Huntsman, Mordecai, Oressa, Tigo, Shadowpunch.
- **People: no outfit of their gender fits** (likely an NPC-only look type, or a newer sprite): A Ghostly Guardian,
  Edron Guardsman, Dronk, Elbert, Eustacio, Fillias, Gnomfurry, Myra, Tamara, Wesley, Dream Butterfly (not a person),
  **Druid Yandur and Raffael** (Isle of Destiny, still Canary's Noblewoman placeholder), **Tylius** (Isle of Destiny:
  outfit 145 with two addons fits the shape exactly and body, legs and feet fit, but not the head: kept as is until
  someone looks), **Domizian** (the Sun Priest with its first addon: the owner's pick of 2026-10-02, kept).

## Not checkable by sprite

- **Item looks (32)**: A Strange Chalice, A Swan, Altar, Alternative Rock, An Idol, Aurita, Cobra, Crowned Tree, Dancing
  Fairy, Denominator, Eighty, Frans, Gelidrazah's Thirst, Larry, Marina, Maritima, Mysterious Ornate Chest, Oberon's
  Bile, Hate, Ire and Spite, Old Rock Boy, Omrabas, Orockle, Rock In A Hard Place, Rock Steady, Rock With A Soft Spot,
  Scrutinon, The Destiny Seer and The Oracle (both checked by hand 2026-10-04), Tired Tree, Yawno. TibiaWiki's notes say
  what most of them look like; a later check can compare item ids.
- **No TibiaWiki page (26)**: A Weakened Forest Fury, Archery, Archery Rook, Awarness Of The Emperor, Battlemart,
  Bright, Cold and Dark Percht Sleigh, Cassino, Gnome, Gnomish Operative (5 files), Guide Kroak, Imbuement Assistant,
  Jack Drone, Jeronimo, Nymph Challenging, Orion, Rashid of Island, Runtel Blackspark, Test Server, The Lootmonger,
  Zuma Magehide. Some are ours or Canary's (Battlemart, Imbuement Assistant, Test Server, The Lootmonger), some carry
  another name on TibiaWiki.

## Follow-up (NPC looks follow-up chat, 2026-10-05)

Prompt `deploy/NPC-LOOKS-MANUAL-CHAT-PROMPT.md`. Every NPC the audit left open, settled with evidence or by the owner
from pictures.

### Totals now

| | NPC files |
|---|---|
| Exact or right for 15.11 by evidence, checked live by `looks2_npcs` / `looks3_npc_items` / `looks4_map_looks` | **1,022** |
| ... of which changed by the follow-up (both copies, each tested): 51 from the open lists, 12 found by the QA pass | 63 |
| ... of which the follow-up confirmed as they were (with the evidence) | 86 |
| ... the audit's own, re-checked by the QA pass (2 NPCs' dialogue changed since, their looks untouched) | 873 |
| OTServBR's and Canary's unused custom NPCs, now stubs that register nothing (listed below) | 16 |
| Our own NPC with no real look (Orion, the Moon Hunts) | 1 |
| Not NPCs (`alesar_functions`, `tereban_functions`: dialogue libraries; `hireling`: the hireling template) | 3 |

(1,042 files; the audit's 1,035 named ones, plus Canary's "Canary" and three NPCs the audit's name parser missed:
John in Bounac and the two "A Bloodshade". The tools now read `local npcName` too.)

### How

- **A renderer on our client's own files** (`tools/npc-audit/outfitserver`, Go, built offline): draws every one of the
  15.11 client's 1,399 outfits and 40,921 objects exactly as our players see them: four directions, standing and walking,
  every animation phase, addons, and each outfit's own colour masks (so a part's colour is fitted on that part's own
  pixels). An index of all 90,642 outfit frames ranks every outfit by shape in seconds. The audit had rendered on
  outfit-images.ots.me and searched only the 126 player outfits of each gender.
- **TibiaWiki read in the browser pane** (nothing downloaded): each NPC's GIF, **every** frame decoded and compared (most
  NPC GIFs show the 8-phase walk; some turn through four directions, `anydir`). The name drawn over the sprite (pure
  green 0,192,0 and its black outline) is left out pixel by pixel; the audit had cut whole rows, which hid tall heads
  and the middle of big creatures.
- **Exact** as in the audit: overlap at least 0.95 on every frame and the whole sprite within 5 of TibiaWiki's colours
  (GIF noise about 2). Nearly every change below fits at overlap 1.000 and colour error 0.0-0.5.
- **Older sprites:** update 13.34 (Feb 2024) redrew the djinns, the cyclops smith and the crystal golem. Their NPC GIFs
  on TibiaWiki are from 2008-2023. Each such NPC GIF was compared with the creature's own pre-2024 GIF (the file's
  history) and each creature's 2024 GIF with our client: both exact, so our look is the NPC's look in 15.11.
- **TibiaWiki's NPC pictures are cut from the game:** they include map objects (Eighty's machine half on the next
  square, the map's sleeping dragon). Every item-look and invisible NPC's square was checked on our map
  (`tools/mapaudit` DUMP), so no look doubles a map object.
- Checked by eye on side-by-side pictures (`/api/compare.png`: TibiaWiki, ours, the difference).

### The manual list (89)

**Changed, exact on every frame (38):**

| NPC | Now | Was | Note |
|---|---|---|---|
| Tylius | 145, 0/88/55/90 | 140 (Canary's placeholder) | no addons: the audit's addon 2 put a hat over his white hair |
| Druid Yandur | 144 both addons, 116/78/94/97 | 140 | a man on TibiaWiki |
| Raffael | 128 both addons, 38/39/96/118 | 140 | a man on TibiaWiki |
| Rafzan | 540 both addons | 540 no addons | the "hat lifting" GIF is his walk with the tall hat; our 540 has no idle animation |
| A Ghostly Guardian | 131 both addons, 0/85/9/85 | head 38 | |
| Edron Guardsman | 131 addon 1, 57/19/57/95 | head 38 | |
| Dronk | 160, 20/57/59/115 | 130 addon 1 | the dwarf 160 has colour masks, 69 has none |
| Elbert | 574, 39/87/94/59 | 153 both addons | |
| Eustacio | 472 both addons, 97/110/70/116 | 471 (female) addon 2 | |
| Fillias | 472, 38/114/49/95 | 130 | |
| Gnomfurry | 1378 addon 1, 44/27/58/5 | 1372 both addons | a rascoohan |
| Myra | 138 both addons, 115/0/19/94 | 58/19/0/132 | |
| Tamara | 264, 3/116/23/115 | 149 | |
| Wesley | 133 addon 1, 78/0/80/21 | 153 both addons | |
| Dream Butterfly | the butterfly 589 | 140 (Canary's placeholder) | pixel-identical |
| Zumtah | the efreet 103 | the green djinn 51 | his GIF is the pre-13.34 efreet |
| Izsh | 114 | 338 | |
| Oblivion | 551 | 552 | |
| Ninev | 1200 (male Citizen of Issavi), 77/101/4/0 | 1199, 114/86/68/9 | TibiaWiki's page says female, its own sprite is bearded |
| Shimun | 1200 addon 1, 19/9/0/68 | 1199 | |
| Saideh | 1199, 95/43/11/3 | 330 | |
| Stan | 12, 94/16/82/0 | 94/128/81/128 | |
| The Empress | 1188 both addons, 79/19/19/3 | 79/0/0/3 | |
| The First Dragon | 947 both addons, 94/80/101/79 | 113/117/119/80 | |
| A Dwarven Ghost, Brom, Melfar, Uso | 160: 9/85/9/85, 59/97/96/98, 3/58/20/38, 79/39/77/115 | 69 | |
| Farhilorn and Shirtalis (the Courts) | the elf 62 | 990 | |
| Tigo | 990 | 159 | he and the court elves had each other's types |
| Tamed Lion | 570 | 571 | |
| Vanys | 1136, 0/13/16/91 | 1137, 0/38/34/73 | |
| Eirik, Fynn, Sirik | 251 both addons, 79/116/115/0 | legs and feet 116 | |
| Arkulius | 130 both addons, 0/79/110/76 | 0/79/90/117 | |
| Shadowpunch | 152 both addons, 72/73/111/110 | addon 1, 91/91/93/91 | |

**Owner's pick (1):** Domizian keeps the owner's Sun Priest with its first addon (exactly the shape TibiaWiki shows);
the owner took TibiaWiki's legs and feet (3/3, was 0/40) on 2026-10-05: now exact (colour error 0.2).

**Confirmed as they were (50):**
- Exact on our client's sprites (32): A Behemoth (55), A Dragon Lord, A Dragon Mother, An Old Dragonlord, Tamoril (39),
  A Sweaty Cyclops (22), A Majestic Warwolf (3), A Wrinkled Bonelord (17), Asnarus and Jean Pierre (the marid 104,
  never redrawn), Amra, Cerebrir, Chuckles, Dr Merlay, Zirkon, Dreadeye, Emberwing, Ghost Of A Priest, Ghostly Wolf,
  Golem Guardian, Telas Golem, Ikassis, King Tibianus, Pyromental, Pythius The Rotten, The Orc King, Vuzrog, Zarak,
  Huntsman, Mordecai, Oressa, and the four Strange Pipes (668 draws in all four directions; TibiaWiki shows it facing
  east, ours spawns facing south).
- Right for 15.11 by the 13.34 chain (15): the blue djinns Alesar, Bo'Ques, Fa'Hradin, Gabel, Haroun, Nah'Bob, Ocelus,
  Umar (80; their GIFs equal the 2022 Blue Djinn GIF, the 2024 one equals our 80); the green djinns Baa'Leal and Ubaid
  (51; the 2005 Green Djinn GIF); the efreets Kais, Malor, Yaman (103; the 2007 Efreet GIF); A Grumpy Cyclops (277; the
  2007 Cyclops Smith GIF); Auron (508; the 2012 crystal golem GIFs).

### Item looks (32)

- **Changed (6):** Cobra: the cobra statue 2051 (was its other rotation 2054); Tired Tree: the sentient oak 25407 (was
  25405); Oberon's Bile, Hate, Ire and Spite: invisible (were the blood crask 10980 and two flesh objects). TibiaWiki's
  pictures of all four are their names only: the NPCs players answer in Grand Master Oberon's fight; their files have
  no other code.
- **Confirmed (26):** exact on the client's own objects: A Strange Chalice, A Swan, Altar, Alternative Rock, An Idol,
  Crowned Tree, Dancing Fairy, Denominator, Frans, Gelidrazah's Thirst, Larry, Maritima, Mysterious Ornate Chest, Old
  Rock Boy, Omrabas, Orockle, Rock In A Hard Place, Rock Steady, Rock With A Soft Spot, Scrutinon, The Destiny Seer, The
  Oracle, Yawno; Eighty (847: TibiaWiki's picture adds the map's machine half 846 on the square west, as our map has);
  Aurita and Marina (5811: their 2014/2017 GIFs show the mermaid's older 3-frame animation; Maritima's 2023 GIF equals
  5811 on all 10 frames).

### Invisible NPCs (3)

- **Grumpy Stone:** the sentient stone 25446, exact (was invisible on bare grass; the map's other sentient stones
  around it are other variants).
- **a Skull (both):** stay invisible (D-AF7): the look is the map's column one square south. TibiaWiki's picture is the
  talking column 33999 (six frames of a moving jaw, then a pause); our map had its still twin 33998. **Owner's pick
  (2026-10-05):** `scripts/globalevents/tibiaot_map_fixes.lua` makes it the talking one at startup (checked by position
  and item id). Giving the NPCs the column would have shown three columns.
- **A Sleeping Dragon:** confirmed: invisible on the map's dragon (TibiaWiki's picture is the map's dragon, more than
  5,000 pixels of map objects). Its place is a finding (below).

### No TibiaWiki page (26)

- **Found under another name (10):** Awarness Of The Emperor = "Awareness of the Emperor" (231, exact; our name is
  misspelled: a finding); A Weakened Forest Fury = "Weakened Forest Fury" (569, exact); Bright, Cold and Dark Percht
  Sleigh = the mounts' pages (1164, 1163, 1165, exact on all 32 frames: four directions); the five Gnomish Operatives
  = TibiaWiki's (Firefoot), (Testing), (Moss) by place for our Catching, Resonating, Raiders, and (GT-M-01), (Volcano):
  colours changed, exact (120/66/43/9, 79/94/84/99, 82/77/39/38, 86/78/2/91, 85/9/79/78); each one's head was already
  ours, which confirms the pairing. They share the shown name "Gnomish Operative", so `looks2_npcs` finds each at its
  spawn.
- **No real look (16, plus Canary's "Canary"):** spawned only by OTServBR's custom map, which is switched off: Archery,
  Battlemart, Cassino, Imbuement Assistant, Rashid of Island, Runtel Blackspark, The Lootmonger, Zuma Magehide;
  spawned nowhere: Archery Rook, Canary, Gnome, Guide Kroak, Jack Drone, Jeronimo, Nymph Challenging, Test Server;
  ours: Orion (the Moon Hunts, 129 with both addons, 0/88/95/114). None looked out of place; none was seen by players
  except Orion. The 16 (all but Orion) are stubs now: see "Findings" below.

### Missed by the audit (3)

John (Bounac) (1245 both addons, 40/0/99/28) and A Bloodshade (1414, both files): already exact, now tested.

### QA pass over the audit's own (885)

Every file the audit verified, re-checked on the client's own sprites against every frame of its GIF: 864 exact.
- **Changed, now exact (12):** Alaistar addon 1 (was 0); Ambassador Manop head 40 -> 2; Charlotta body 97 -> 115;
  Zirella body 111 -> 93; Lucius feet 114 -> 78; the gnomes' legs: Gnombold 101 -> 28, Gnomerrow 131 -> 82,
  Gnomespector 59 -> 63, Gnomewart 100 -> 68, Gnominer 81 -> 79, Gnomission 100 -> 40, Gnomux 39 -> 121 (each one
  part; the new values also fit better on outfit-images.ots.me's renders, e.g. Gnombold 3.8 against 12.4).
- **Right for 15.11 by the 13.34 chain (9):** Demon Skeleton, Skeleton Guard, Smiley (their GIFs equal the old Demon
  Skeleton GIF; the 2024 one equals our 37), Elathriel and Irea (the old Elf Scout; 64), Vladruc (the old Vampire; 68);
  An Orc Guard (7), Moe (118) and Yalahari (309) through outfit-images.ots.me, whose renders are pre-13.34: they equal
  these NPCs' 2023 GIFs exactly, and TibiaWiki's 2024 Orc Warrior, Sibang and Azerus GIFs equal our 7, 118 and 309.
  This is also why the audit (which rendered there) passed these and missed the djinns' redraw.

### Findings (tracker finding (12); all three settled the same day at the owner's word: "Fix those findings")

- **A Sleeping Dragon's place: checked, it stays.** The client's own NPC data puts it at 33242,31213,10, TibiaWiki's
  spoiler at about 33243,31219; our NPC stands at the map's dragon (33239,31222,10: its spawn square is the dragon's
  object, so Canary places it on the nearest free square; the dragon lies at 33236-33241,31221-31224). On our map 33242,31213
  is solid rock with nothing walkable north of the hall's big door, so moving the NPC there would put it out of talking
  range and break Wrath of the Emperor's mission 9. TibiaWiki's spoiler describes our layout: players walk north in the
  protected room to the dragon and talk to it, and the big door to mission 10 is north of it. `looks4_map_looks` now
  checks that the dragon NPC lies there and that the hall square south of it is in its talking range.
- **"Awareness Of The Emperor": renamed.** TibiaWiki's actualname; Canary's datapack had "Awarness" in the NPC's name
  and in its spawn (`world/otservbr-npc.xml`, both copies). The file name and the storage key `AwarnessEmperor` stay
  (players never see them; the file keeps replacing Canary's stock file on the VPS).
- **The 16 unused custom NPCs: stubs that register nothing** (server/ and the overrides, so the stock files are
  replaced on the VPS too; `install.sh` copies the overrides over Canary's datapack and never deletes): Archery Rook,
  Canary, Gnome, Guide Kroak, Jack Drone, Jeronimo, Nymph Challenging, Test Server (a helper that handed out outfits,
  coins, money and skills), and the custom map's Archery, Battlemart, Cassino (a dice game for gold), Imbuement
  Assistant, Rashid of Island, Runtel Blackspark, The Lootmonger, Zuma Magehide (that map stays off: the Q0 chat gives
  its files a '#' prefix). Each stub says where the original is. Nothing else used them (the static shop check stays at
  0; the live shop test only lists absent NPCs). `looks5_removed_npcs` checks that none of the 16 names (nor the old
  "Awarness" one) can be placed and that "Awareness Of The Emperor" stands at its place in its look.

### Tests

`deploy/tests/looks2_npcs.lua` (outfits: 942 names, and the 7 NPCs that share a shown name found at their spawns),
`looks3_npc_items.lua` (35 item looks and invisible NPCs: `lookTypeEx`), `looks4_map_looks.lua` (the talking skull
column; A Sleeping Dragon's place and talking range), `looks5_removed_npcs.lua` (the 16 stubs and the renamed NPC),
`looks1_npcs.lua`; looks2 and looks3 generated by `tools/npc-audit/npc-looks-test.php` from `npc-looks-verified.txt`,
looks4 and looks5 by hand. After each batch's restart: 0 startup warnings, every test passing.

Commits: 891694d0 (the renderer), 524d6458 (batch 1), ead065a6 (batch 2), 17e5136a (batch 3), 8d2ccc5b (batch 4),
bc2864e8 (tools: item looks, older sprites), 569ac4c0 (batch 5), 892f605e (tools: turning GIFs, shared names),
ab514bce (batch 6: the operatives, the owner's picks, the QA pass), 0376b948 (the three findings: the stubs, the
name, A Sleeping Dragon checked).

## Doing it again

`tools/npc-audit/outfitserver` (the follow-up's renderer; build and run lines in its header): open
`http://127.0.0.1:7390/` in the browser pane, `LB.resolve([...names])` and `LB.batch(list)` post TibiaWiki's frames;
then `/api/search?key=<name>` (every outfit by shape), `/api/fit?key=&id=&addons=` (colours per part),
`/api/eval` (a look against every frame; `kind=object` for item looks, `anydir=1` for GIFs that turn),
`/api/wikicmp` (an NPC's old GIF against a creature's), `/api/compare.png` (pictures). Write with
`npc-looks-apply.php` (`file|addons|head|body|legs|feet|lookType|note`, or `file|ex=<item>|note`), add the files to
`npc-looks-verified.txt`, run `npc-looks-test.php`, restart, run `looks1`-`looks4`.

The audit's own way: `tools/npc-audit/npc-looks-list.php`, then `tools/npc-audit/look-audit.js` (the audit's matcher: name rows left out,
standing pose, four directions, per-part colours, a cache per NPC; its header has the steps) or the simpler
`look-match.js` in the browser pane (open `https://outfit-images.ots.me/latest/outfit.php?id=128`, paste the file), then
`tools/npc-audit/npc-looks-apply.php <list>`, add the verified files to `tools/npc-audit/npc-looks-verified.txt`, run
`tools/npc-audit/npc-looks-test.php` (regenerates `deploy/tests/looks2_npcs.lua`) and the test after a restart. The
follow-up chat for the manual list: `deploy/NPC-LOOKS-MANUAL-CHAT-PROMPT.md`. TibiaWiki needs no
sign-in (its API answers with `origin=*`; its images load with `referrerPolicy: 'no-referrer'`). Be gentle with
outfit-images.ots.me: this audit made about 20,000 render requests, one at a time.
