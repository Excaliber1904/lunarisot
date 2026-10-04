# G: Map space for a custom island or underground area (LunarisOT)

Research only. Nothing in the repo was changed. Everything was computed from:

- `server\data-otservbr-global\world\otservbr.otbm`, streamed (about 1 s, 17.97 M tiles)
- the runtime and custom `.otbm` files
- the 15.11 client assets (`map-*.dat`, `minimap-*.bmp.lzma`, `subarea-*.bmp.lzma`, appearances)

Work folder: `C:\Users\svega\AppData\Local\Temp\claude\C--Users-svega-TibiaOT\e2fb42fe-7ca5-4649-8011-2b18921a59ab\scratchpad\research\G-work\`. It holds the Go source (`*.go`, built `g.exe`), the PNGs and the raw outputs (`analysis.txt`, `occupancy-32.txt`, `dat-areas-npcs.txt`, `stats1.txt`).

To rerun: `g.exe analysis` (about 8 s), `g.exe dat`, `g.exe otbm`, `g.exe cache`.

## Short answers

1. **Inside the world there is no free 150x150 block on all floors.** The world is a sea-filled rectangle on floor 7, about x 31884-34014, y 30976-33026. Almost every stretch of sea has dungeons below it on floors 8-15. The biggest pockets that are free on every floor are 64-80 tiles wide (S1-S5).
2. **Big, clean space exists just outside that rectangle.** The void there has nothing on any floor. An island there needs its own ring of sea water painted around it.
   - Best island sites: **E7**, south of Liberty Bay, and **E8**, north of Svargrond.
   - Best underground sites: **G12** (under E7), **G11**, south of Ankrahmun, and **G9/G10**, north of Svargrond.
3. **An island inside the real sea is possible if it stays on the surface.** **T2**, between Carlin and Okolnir, is 192x192 with only sea on floors 0-7, but our dungeons lie below it.
4. **CipSoft's minimap files cover only x 31872-34015, y 30976-33023, floors 0-7.** There is no underground data.
   - The E and G sites lie outside that data (or where it shows sea), so the Standard Client's static map shows nothing there.
   - The T and S sites show as **sea** on the Standard Client until we ship edited minimap files.
   - The client keeps a per-player cache of explored tiles, so players do see the area after visiting it.
   - The Lunaris Client can show it to everyone if we ship a generated `data/minimap.otmm`.
5. **Real 15.11 areas missing from our map:**
   - **Temple of Light** (0% present)
   - **Norcferatu Fortress** (7%), plus its dungeons
   - **Blue Valley** (67%)
   - small floor-6 parts of Upper Roshamuul and Nargor
   - several underground spots, found from CipSoft NPC positions, such as The Cube and Grotto of the Lost
   - The NPC data shows whole towns with no NPCs: **Bounac**, **Marapur (Silvertides/Moonfall)**, **Candia**, **Rascacoon**, plus Dream Labyrinth NPCs.

## 1. Footprint

### Whole map, per floor

Tile counts and bounding boxes. The bounding boxes are stretched by instance areas placed far away (next table).

| z | tiles | bbox inside main window (x 30720-34559, y 30720-34047) |
|---|---|---|
| 0 | 27,097 | 31918,31008 - 33962,32947 |
| 1 | 48,076 | 31912,31008 - 33963,32982 |
| 2 | 82,344 | 31911,31002 - 33963,32982 |
| 3 | 124,448 | 31911,31008 - 33963,32983 |
| 4 | 207,101 | 31911,31008 - 33963,32983 |
| 5 | 343,910 | 31912,31008 - 34143,32983 |
| 6 | 524,925 | 31904,31008 - 33963,33000 |
| 7 | 3,764,345 (2,005,276 are plain sea) | 31884,30976 - 34014,33026 |
| 8 | 2,283,831 | 30870,30978 - 34124,33812 |
| 9 | 2,244,492 | 31023,30972 - 34117,33022 |
| 10 | 2,017,362 | 31875,30974 - 34122,33021 |
| 11 | 1,614,257 | 31873,30977 - 34131,33020 |
| 12 | 1,510,367 | 31870,30926 - 34139,33019 |
| 13 | 1,136,885 | 31903,30978 - 34137,33015 |
| 14 | 1,199,704 | 31963,30975 - 34138,33020 |
| 15 | 843,617 | 31962,31001 - 34137,32995 |

### Instance areas far from the world

All are in the main map, so they must also stay clear.

- 1312-1439, 3392-3647 (z1-z5)
- 1376-1407, 1632-1663 (z6)
- 1760-1887, 3552-3647 (z4-z5)
- 1984-2047, 3552-3647 (z8)
- 2560-2655, 3232-3295 (z6)
- 4960-5023, 4992-5023 (z7)
- 5088-5151, 5440-5471 (z1-z2)
- 10048-10463, 10016-10335 (z0-z12)
- 11776-12255, 11872-12159 (z3, z7-z14)
- 12960-12991, 12960-13055 (z9-z10)
- 13856-14111, 13920-14111 (z5-z11)
- 16704-16767, 16416-16447 (z15)
- 17024-17119, 16864-16959 (z7)
- 18976-19007, 18976-19007 (z7)
- 33696-33727, 16576-16607 (z9)

### Underground outside the sea rectangle

- **East strip, x 34016-34143.** Real Iksupan, Ingol and Darklight content on z8-15 (Iks, Brachiodemon, Darklight, Carcass monsters).
- **Gnomprona block in the south-east**, about 33350-33600, 32700-33030, z14.
- **West block, 30848-31391 x 32480-32767, z8.** An OTServBR hunt with Execowtioner, Moohtant, Minotaur Amazon, golems, Grim Reaper and Hellspawn.
- A small z8 spot at about 32720,33800.

### How full each floor is inside the world rectangle

Share of 8x8 cells used, and the largest square that is free on that floor alone:

| floor | cells used | largest free square |
|---|---|---|
| z0 | 1% | 600 |
| z3 | 6% | 328 |
| z6 | 24% | 272 |
| z7 (sea counts as free) | 49% | 264 |
| z8 | 58% | 224 |
| z9 | 57% | 224 |
| z10 | 51% | 304 |
| z11 | 42% | 304 |
| z12 | 39% | 400, at 33592-33991, 31240-31639 |
| z13 | 30% | 304 |
| z14 | 31% | 368 |
| z15 | 22% | 360, at 31888-32247, 32104-32463 |

The full list is in `analysis.txt`. The coarse occupancy grids, one character per 32x32 tiles for every floor, are in `occupancy-32.txt`.

### Images

All are 1 px per tile for x 30720-34559, y 30720-34047, with grid lines every 256 tiles. The yellow box marks CipSoft's real minimap coverage, magenta marks runtime maps, cyan the custom map, and white crosses the temples.

- `ours-floor7.png` (and `-half`): our floor 7 in automap colours, black = no tile
- `ours-anyfloor.png`, colour key:
  - green: surface only
  - yellow: surface and underground
  - orange: underground under sea
  - purple: underground under void
  - navy: plain sea
  - black: nothing
- `ours-underground-8-15.png`: brighter = more floors used
- `cipsoft-floor7.png` (and `-half`): CipSoft's 15.11 floor-7 minimap, assembled
- `diff-floor7.png` (and `-half`): green = both, red = CipSoft land that we lack, blue = our land where CipSoft shows sea
- `candidates.png` (and `-half`): E sites red, S cyan, T white, G green

## 2. Maps that must stay clear

These load into the same coordinates at runtime, or when `toggleMapCustom` is set.

### Inside the main window

| map | area | floors |
|---|---|---|
| winterlight island | 33751-33916, 30985-31142 | 5-9 |
| custom map, Thais piece (Cassino) | 32352-32383, 32224-32255 | 7 |
| custom map, south-west piece | 31840-31935, 33024-33119 | 8-9 |
| cults misguided (illusion/reality) | 32480-32578, 32319-32479 | 10 |
| ferumbras habitats | 33610-33649, 32658-32727 | 12 |
| soul war ebb and flow (3 maps) | 33863-33975, 30981-31160 | 8-9 |
| dream courts (5 maps) | 32197-32217, 32033-32059 | 13-14 |
| full moon | 33413-33447, 31520-31554 | 11 |

Small world-change patches: fury gates (10 towns), nightmare isle (3) and oriental trader (3). Exact boxes are in `analysis.txt`.

### Far-away coordinates

- custom map: 928-1151, 928-1759 (z1-z9) and 17056-17087, 16896-16927 (z7)
- ebb-flow-inundate: 1024-1151, 992-1183 (z8-9)
- winterlight: 864-895, 960-1055 (z8-9)
- soul war: 17570-17571, 17406 (z7)

## 3. Candidate sites

Every candidate below has no tiles from the main map, any runtime map or the custom map on the floors it needs. The search also kept clear of every place where CipSoft has real content we lack (missing regions, area masks with low coverage, CipSoft NPC spots with no tile, with 32-48 tiles of margin), so a later import of official areas will not collide.

### Island: outside the sea rectangle (E)

200x200 tiles, nothing on any floor, at least 32 tiles from any existing tile. Ranked by distance to a travel NPC or temple.

| # | box (x0,y0 - x1,y1) | room to grow | near | CipSoft data | verdict |
|---|---|---|---|---|---|
| **E7** | 32104,33040 - 32303,33239 | 408x1040 | Captain Waverider 125, Liberty Bay 214, Treasure Island 201 | outside | **Best.** Next to the southern sea edge, so the ocean continues naturally. G12 below is free for its caves. |
| **E8** | 32352,30776 - 32551,30975 | 392x288 | Captain Breezelda 134, Svargrond 210, Nibelor 200 | outside | **Good for a frost theme.** G9 below. |
| E5 / E6 | 31640,30848 - 31847,31295 | 1152x1208 | Captain Haba (Open Sea) 111-115, Svargrond 365-383 | outside | Good. Very large and empty. |
| E9 / E10 | 32928-33127 / 32336-32535, y 33048-33255 | 480x776 / 680x1024 | Captain Sinbeard 165, Ankrahmun 206 / Captain Max 165, Liberty Bay 231 | outside | Good. G11 below E9. |
| E2 / E3 | 31616-31831, 32512-32943 | 496x2032 | Captain Max (Calassa) 84-106 | outside | Good. Far from temples (400+). |
| E11 | 31664,31688 - 31863,31887 | 1176x528 | Captain Dreadnought 168, Dawnport 201 | outside | OK. Near the reserved Temple of Light. |
| E1 / E4 / E12 | Marapur edge and south of Gnomprona | | | partly inside (sea) | **Avoid.** CipSoft's Marapur underground is probably here, and our Marapur has no NPCs. |

### Island: inside the real sea, surface only (T)

Floors 0-7 hold only sea water. Our dungeons lie below, so an island here gets no deep caves unless they avoid the used floors.

| # | box | underground below (share of the box) | near | CipSoft z7 |
|---|---|---|---|---|
| **T2** | 32320,31376 - 32511,31567 (192x192) | z8 2%, z9 5%, z10 9%, z11 19%, z12 36%, z13 25% | Maris 161, Carlin 215, Mistrock 176 | 100% sea |
| T3 | 33424,32584 - 33607,32767 (184, room down to y 34047) | z11 40%, z13 31%, z14 42% | Captain Chelop 16, Cobra Bastion 27 | 100% sea (our map has void here, so it needs a sea fill) |
| T1 | 33744,32048 - 33975,32279 (232) | z14 54% | Rathleton 211 | 100% sea (void in our map) |
| T4 | 33328,32328 - 33487,32487 (160) | heavy on z10-15 | Roshamuul 26, Petros 38 | 100% sea |

S1-S5 are pockets free on **all** floors. S1 is 32552,31008 - 32631,31087, 80x384 tall, near Hal and Yalahar. S2/S3 sit inside T2, and S5 is at 33408,32488, next to Captain Chelop. They are too small for an island of 150 tiles or more, but fine for a small one.

### Underground (G)

160x160 tiles free on all floors 8-15, at least 16 tiles from other underground tiles. Ranked by distance to a temple.

| # | box | above | nearest temple | verdict |
|---|---|---|---|---|
| **G12** | 32256,33016 - 32415,33175 (room 256x1048) | void (3% sea) | Liberty Bay 190 | **Best.** Pairs with island E7. |
| **G11** | 33000,33032 - 33159,33191 (room 480x776) | void | Ankrahmun 182 | **Good.** Outside CipSoft data. |
| **G9 / G10** | 32240 / 32000, 30800-30959 (room 1456x256) | void | Svargrond 175-181 | **Good.** Outside CipSoft data. |
| G2 | 33320,32928 - 33479,33087 | void | Gnomprona 81 (Ankrahmun 97) | Closest to a town. Borders Gnomprona (z14) and is partly inside CipSoft bounds: moderate risk. |
| G5 / G8 | x 34016-34175 | void | Issavi 151 / Marapur 174 | Same x band as real Iksupan/Darklight underground: moderate risk. |
| G1 / G3 / G6 | Marapur | | Marapur 0-155 | **Avoid.** Probably Marapur's real underground (Temple of the Moon Goddess, Great Pearl Fan Reef), which our map lacks. |
| G4 | 31768,31752 - 31927,31911 | | Dawnport 137 | Borders the missing Temple of Light: avoid. |

A smaller pocket (96-128 tiles, all floors 8-15 free) near each town is listed in `analysis.txt`. The closest ones:

- Gnomprona: 33 tiles
- Ankrahmun: 97 (33256,32928)
- Dawnport: 97 (31840,31768)
- Issavi: 124 (33992,31248, under void)
- Liberty Bay: 126-166
- Svargrond: 157
- Rookgaard: 186
- Port Hope: 256

Big towns (Thais, Venore, Carlin, Edron, Kazordoon) have no free 96x96 pocket within 390 tiles. Their underground is full. If only one or two floors are needed, use the per-floor squares in section 1 (for example z15 at 31888-32247, 32104-32463, near Rookgaard and the Island of Destiny).

## 4. CipSoft's 15.11 map data and our map

### Decoding

No downloads were needed. `github.com/ulikunitz/xz@v0.5.17` was already in `tools\gopath\pkg\mod`. I copied it into the work folder and used it through a `replace` directive, with `GOPROXY=off`. 7-Zip and xz are not installed.

**File layout:**

1. padding bytes of `00`
2. a 5-byte magic, `70 0A FA 80 xx`
3. a 7-bit varint size
4. LZMA props (1 byte) and dictionary size (4 bytes)
5. an 8-byte compressed size
6. a raw LZMA stream

To decode, build a classic `.lzma` header with an unknown size and read to the end.

**File names:** `minimap-<scale>-<x/32>-<y/32>-<z>`.

- Scale 32: 512x512 BMP at 1 tile per px.
- Scale 64: 2 tiles per px.
- The x=1060 column is only 96 px wide.

**Coverage:** x 31872-34015, y 30976-33023, **floors 0-7 only**. The `map-*.dat` bounds say x up to 34143.

**Pixels:** 32-bit BMP in the 6x6x6 automap palette. Water is colour 51 (51,102,153). Blank is alpha 0. Floor 7 is fully painted, either sea or land.

**Other files:**

- `subarea-NNNN.bmp.lzma`: white-on-transparent area masks. NNNN is the area id, and all of them are on floor 7.
- `satellite-*`: the painted Cyclopedia view.

**`map-*.dat` fields:**

- field 1: areas `{id, name, type (1 = region, 2 = area), child area ids, label position, hidden}`. There are 436 areas: 29 regions (names below) and 407 sub-areas.
- field 2: NPCs `{name, position, area id}`, 1,164 entries.
- field 3: masks `{position, file, w, h, id}`, 196 entries.
- fields 4 and 5: bounds.

### (a) Real areas in 15.11 but missing or partial in our .otbm

Found by comparing pixels with the area masks (`diff-floor7.png`).

1. **Temple of Light** (Thais region, area 293): 31910-32031, 31975-32103, floor 7. **0% present** (5,834 land px). NPC Lucius is at 31972,32045,6.
2. **Norcferatu Fortress** (Zao, area 511): 32896-32967, 31400-31463, floors 2-7. **7% present.**
   - **Norcferatu Dungeons** is missing too: Anaztassja Moroia stands at 32879-32948, 31422-31503, z10-15.
   - Zao NPCs "an orchish ancestor spirit" (32956,31420,6) and Vengoth Mountain Caves have no spawns.
3. **Blue Valley** (Quirefang, area 507): 33504-33690, 31376-31537. **67% of floor-7 land** is present, and the floor-6 part is missing. The island outline differs: see the red ring in the diff.
4. Floor-6 pieces:
   - Upper Roshamuul: 33568-33655, 32264-32327
   - Nargor: 31896-31935, 32800-32903
   - Small: 33512-33607, 31800-31871, near Oramond Mountain Hideout
   - The Boss Lairs mask is 64% present.
5. Underground spots where CipSoft has an NPC and we have no tile:
   - Thais underground: Ghost Captain 32169,32305,8 and 32214,32312,11; Lorenzo 32297,32203,11; Eclesius 32291,32294,10
   - Kazordoon: Alberto 32816,31812,12
   - Edron Castle: Emilio 33489,31815,9
   - Rathleton: Fabiana 33539,31698,9
   - Ankrahmun: Agostina 33203,32963,10
   - The Cube: 33824-33938, 32496-32525, z14
   - Roshamuul: Morax 33670,32217,15
   - Grotto of the Lost / Dwelling of the Forgotten: 32060,31393,15 and 32424-32427, 31111-31152, z15
   - Temporal Tides: 33328,30986,15
   - Boss Lairs: 33394,31419,15 and 33424,31505,15
   - Book World: 32541,32519,8
   - The Dark Void: 32888,31534,10
   - Zao: A Sleeping Dragon 33242,31213,10
   - Dawnport: Menesto 32076,31846,13

The reverse case: our map has land where CipSoft shows only sea. These are areas CipSoft hides on purpose:

- 33760-33903, 31000-31135
- 33440-33647, 30984-31071
- 33656-33735, 32096-32239
- small blobs near Banuta and Carlin

### (b) Candidate sites in CipSoft's data

| sites | what CipSoft's data shows |
|---|---|
| E5-E11, G9-G12 | No data (fully outside) |
| E1 / E4 / E12, G2 / G3 | Partly sea, partly no data |
| T1-T4, S1-S5 | 100% sea |

## 5. NPC check from map.dat

Of 1,164 CipSoft NPC entries, **206 have no spawn of that name** in any `*-npc.xml`. **177 of those have no NPC script either.** Full tables (all 436 areas, per-area counts, every entry) are in `dat-areas-npcs.txt`.

### Regions

Format: id name: NPC entries / missing.

- 1 Ab'Dendriel: 42/1
- 2 Southern Darama: 30/2
- 3 Carlin: 62/2
- 4 Northern Darama: 48/3
- 5 Dawnport (hidden): 14/1
- 7 Edron: 96/27
- 8 Zao: 65/15
- 9 Feyrist: 40/29
- 10 Gnome Deep Hub (hidden): 0
- 11 Quirefang: 15/0
- 14 Kazordoon: 115/18
- 16 Krailos: 11/1
- 17 Vandura: 93/23
- 18 Nostalgia (hidden): 2/1
- 19 Tiquanda: 39/7
- 20 Oramond: 52/7
- 22 Roshamuul: 20/9
- 23 Hrodmir: 37/0
- 24 Thais: 145/10
- 25 Venore: 99/13
- 27 Yalahar: 62/4
- 305 Boss Lairs (hidden): 11/9
- 329 The Void (hidden): 2/1
- 352 Secluded Island (hidden): 1/1
- 355 Kilmaresh: 41/11
- 434 Marapur: 21/**11 (all)**
- 466 Secret Area (hidden): 1/0
- 467 Water (hidden): 0

### Biggest gaps

These are missing and have no script. That points to content that is not built, not just a missing spawn.

| area | missing | notes |
|---|---|---|
| Vandura / Bounac | 21 | whole village: guards, innkeeper, miller, baker, smith and others |
| Feyrist / Dream Labyrinth | 13 | |
| Kilmaresh / Rascacoon | 9 | |
| Feyrist / Candia | 8 | Candia is a town in our map |
| Edron / Azzilon events | 7 | |
| Edron / Book World | 7 | |
| Kazordoon City | 6 | |
| Roshamuul / Deeper Ingol | 5 | |
| Boss Lairs | 5 | |
| Marapur / Silvertides + Moonfall | 9 | both are towns in our map |
| Tiquanda / Oskayaat | 4 | |
| Zao / Vengoth Mountain Caves | 4 | |
| Edron Castle | 4 | |
| Oramond / Podzilla Maw | 3 | |

29 of the missing NPCs do have a script. These are probably spawned by Lua (Dead Bureaucrat, Corym Worker, Gnomish Operative, Menesto, Isle of Destiny NPCs). Treat them as weak signals.

## 6. How it would look to players

**On screen.** Tiles that do not exist render black. Our sea fill stops at the rectangle edge, and there is also void in it around Gnomprona, east of Oramond and east of Marapur.

- For an E site, paint sea from the world edge to the island plus a margin of at least 10 tiles beyond anything walkable. The view is 15x11 tiles plus floors 0-6 above.
- E7 and E9/E10 sit 14-30 tiles south of the existing sea, so the ocean simply continues.
- T sites need nothing extra, except T1 and T3, which need sea fill over their void parts.

**Standard Client (15.11).** The Cyclopedia map and the unexplored minimap come from the static files.

- Inside x 31872-34015, y 30976-33023, a custom island shows as **sea**.
- Outside that box it shows **nothing**.
- The client also keeps a per-player explored cache: `client\minimap\Minimap_Color_X_Y_Z.png`, 256x256 tiles per file, 34 files found. All explored underground pixels there match our map, so the client records what the server shows. Players will see the area after visiting it.
- Whether the explored cache paints over the static sea on the surface inside the box is **not proven**. Test it in game: walk onto one of our "hidden" areas, for example 33760-33903, 31000-31135, and look at the minimap.

Ways to make the Standard Client show the island to everyone:

1. Re-encode the affected `minimap-32/64` tiles, and the `satellite-16/32/64` ones too, with the island painted in, using the same header and LZMA.
2. Rename the files with their new sha256 and update `catalog-content.json`.
3. Optionally add an area name and mask to `map-*.dat` (fields 1 and 3).

This changes the client's assets, so the launcher's integrity check and the licence question need checking first. Sites outside the box would also need new tiles and bounds, so a site inside the box (T2) is easier to do this way.

**Lunaris Client (OTC).** The Cyclopedia tab loads `/data/minimap.otmm` first if it exists (`modules\game_cyclopedia\tab\map\map.lua:112-126`). None ships today, so its minimap is exploration-only. Generating `minimap.otmm` from our `.otbm`, including the island, would show the full map to every player. This is a small Go addition to the parser used here.

**Follow-up for the tracker.** Under the owner's rule, the missing areas (Temple of Light, Norcferatu, Blue Valley, and the unbuilt Bounac/Marapur/Candia/Rascacoon NPCs) belong in `deploy/LAUNCH-PLAN.md`. This run was read-only, so they have not been added.
