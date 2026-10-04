# I: Crystal Server's real map compared with ours (LunarisOT)

This was research only. Nothing under `C:\Users\svega\TibiaOT` was changed. The only new files are in `reference\crystalserver\extracted\`:

- `4.1.7\` holds `world.7z` unpacked: `world.otbm` and the four xml files.
- `main\world.otbm` is main's gzip file `world_clean.otbm`, unpacked.
- `main\maps\` holds main's `maps.7z` unpacked.

Main has no `world.7z`. Its map is a gzip `world.otbm` plus a separate `maps.7z`, and both differ from 4.1.7.

**Work folder:** `...\scratchpad\research\I-work\`

- Go source, reusing G-work's `pb.go`, `app.go`, `mm.go`, `draw.go`, `dat.go` and its xz copy
- `build.ps1` builds `i.exe` with GOPROXY=off and caches inside I-work
- `i.exe meta` takes about 5 s, `i.exe diff` about 15 s, `i.exe cut` about 5 s
- Outputs: `out-meta.txt`, `out-diff.txt`, `out-cut.txt` and the `png\` folder

**Preview layout.** Each preview row is one floor. The four columns are:

1. ours
2. Crystal, or the extra map named in the file name
3. a diff, coloured like this:
   - green: same item names
   - yellow: both have the tile but its content differs
   - red: only in Crystal
   - blue: only in ours
   - dim colours: plain sea
4. CipSoft's 15.11 minimap. Purple means no data, which is the case for every floor below 7.

## Short answers

1. **Crystal 4.1.7's `world.otbm` is a 15.11 map.**
   - It uses 24,620 distinct item ids. Only one is missing from our `appearances.dat`: id 2141 "RESERVED SPRITE", on one tile at 33572,32528,14. Our map has the same tile.
   - Crystal 4.1.7's own `data\items\appearances.dat` is byte-identical to ours (sha256 5997985A…).
   - Crystal **main** is built for a newer client. Its world uses 544 ids we do not have (48,682 uses), so it is unusable for us as a whole.
2. **Where both maps have a tile, they are the same map.** More than 99.5% of shared tiles on every floor have the same item names. The real differences are:
   - **Crystal has two real areas that we lack** (both are 2025 content and both are in CipSoft's 15.11 data):
     - **Norcferatu Fortress + Norcferatu Dungeons + Vengoth parts:** about 21.3k walkable tiles, z0-15.
     - **Book World "Between the Lines" inkborn hunts** under Port Hope/Meriana: about 11.1k walkable tiles, z8-11. On our z11 that spot is solid mountain filler.
   - **Crystal does NOT have** the Temple of Light, the missing third of Blue Valley, or the floor-6 bits of Upper Roshamuul, Nargor and the Oramond hideout.
   - It also lacks every underground CipSoft NPC spot we lack, such as The Cube, Grotto of the Lost, Temporal Tides, Boss Lairs, Dark Void, Menesto, Thais Ghost Captain/Lorenzo/Eclesius, Alberto, Emilio, Fabiana, Agostina and Morax. None of these spots has a tile in 4.1.7, main or any `maps.7z` file.
   - Bounac, Dream Labyrinth, Rascacoon, Candia, Marapur and Azzilon are map-complete in both. They are **NPC gaps, not map gaps.**
3. **Content differences in shared tiles are few.**
   - Book World z11 and the Norcferatu shoreline: covered above.
   - Razachai z15: re-randomised ground variants, which is cosmetic.
   - Our extra caves at the Thais Trolls' Cave (z9) and Rookgaard (z10), which Crystal has filled in.
   - Small shoreline and filler edits.
4. **Crystal places 11 NPC names that we do not place.** All but Elgar are CipSoft NPCs, and Crystal has a Lua file for all 11. It also spawns 37 monster names we never spawn:
   - 24 of them have no Lua in our datapack: the Norcferatu creatures and the inkborn creatures.
   - 13 do have our Lua. These are spawn-only gaps: Oskayaat weres, Bulltaurs, Iks Yapunac, Dark Soul, Sugar Cube Worker and Lacewing Moth.
5. **Crystal custom content to avoid:**
   - the whole `data-crystal` datapack (custom world at x/y 158-4356)
   - main-branch `newheaven.otbm`, the "Newhaven" and "Targuna" towns, and `winter-update-2025.otbm` (newer client ids)
   - Crystal's own "Blue Valley" town entry
   - Crystal's 770k-tile z7 sea fill, which is harmless
6. **Cutting an area into `world\custom` works for tiles and spawns, with a few traps:**
   - Houses in custom maps are broken in our engine.
   - `toggleMapCustom = true` also loads our existing `otservbr-custom.otbm`.
   - Three new stairs need `items.xml` entries.
   - The monsters, NPCs and quest scripts must be ported.
   - Details are in section 6.

## 1. Map metadata

| | ours `otservbr.otbm` | Crystal 4.1.7 `world.otbm` | Crystal main `world.otbm` |
|---|---|---|---|
| file | 184.8 MB | 192.9 MB (in `world.7z`, dated Mar 2026) | 185.5 MB unpacked (gzip `world_clean.otbm`) |
| OTBM version / items major.minor | 4 / 4.4 | 2 / 3.62 (Canary accepts version ≤5 with major ≥3) | 4 / 4.4 |
| description | "Saved with Canary's Map Editor 4.0.0" | "Saved with Remere's Map Editor 3.8.0" | "Saved with RME 4.0.0" |
| spawn / npc / house / zone files | `otservbr-*.xml` | `world-*.xml` | `world-*.xml` |
| header size | 35143x34812 | same | same |
| tiles | 17,972,761 | 18,800,624 | 18,997,668 |
| houses (house tiles) | 993 (109,539) | 993 (109,468) | 995 (109,744) |
| towns | 30 | 31: ours + "Blue Valley" (id 32, 33614,31494,7) | 33: + "Newhaven" 32536,32514,7, "Targuna" 31934,31925,7; Dawnport Tutorial moved there |
| waypoints | 8 | 0 | 18 |
| items with action id / unique id / teleports | 2,248 / 587 / 838 | 2,301 / 599 / 856 | 0 / 0 / 866 (action and unique ids are stripped) |
| ids unknown to our `appearances.dat` | 1 (id 2141) | 1 (id 2141, same tile) | 544 |

**Per-floor tile counts** are in `out-meta.txt` and section A of `out-diff.txt`.

- Bounding boxes match on every floor except z7, where Crystal reaches 34020,33049 against our 34014,33026.
- The +765k tiles on Crystal's z7 are **plain sea**: 770,586 sea-only tiles that fill the void inside 31840,30944 - 34047,33055.
- Every other floor differs by less than 37k tiles.

**Walkable tiles only in Crystal / only in ours, per floor:**

| floor | only Crystal | only ours |
|---|---|---|
| z0-z6 | 305-1,178 each | 0-590 |
| z7 | 1,478 | 2,822 |
| z8 | 4,649 | 1,968 |
| z9 | 5,590 | 1,517 |
| z10 | 7,807 | 877 |
| z11 | 7,373 | 217 |
| z15 | 2,287 | 473 |
| z14 | 143 | 2,146 |

**Other item-id notes:**

- 850 ids are used only by Crystal, mostly 50xxx/51xxx (Norcferatu and inkborn graphics).
- 237 ids in Crystal's map have a name in Crystal's `items.xml` but not in ours.
- The 86% "identical ids" figure on z7 is only shallow-water variants: we use 4609-4614, Crystal uses 4597-4602.

**Crystal's other maps:**

| map | tiles | ids we lack | what it is |
|---|---|---|---|
| main `summer-update-2025.otbm` | 286k | 0 | tracked real map ("TibiaAPI") |
| main `blue_valley.otbm` | 22.8k | 0 | Blue Valley |
| main `newheaven.otbm` | 21.6k | 35 | "New Heaven RL Map Tracked by LuN" |
| main `winter-update-2025.otbm` | 138k | 415 | newer-client areas |
| `data-crystal\world\world.otbm` | 1.18M | 0 | custom world: Karmia, Desert City, Inferno, Thyranox, Frostania… at x 158-3304, y 46-4356 |

## 2. Area differences, by place

### Clusters

Section C of `out-diff.txt` groups 32x32 blocks by walkable-tile difference.

| # | Crystal-only walkable | box, floors | what it is | preview |
|---|---|---|---|---|
| A | 21,277 | 32801,31360 - 32975,31532, z0-12,14,15 | **Norcferatu Fortress + Dungeons + Vengoth parts.** Against CipSoft's land on z0-7, Crystal has 95-100% and we have 20-56%. All 5 CipSoft Anaztassja Moroia spots and the "orchish ancestor spirit" spot have tiles only in Crystal. | `png\target-norcferatu-fortress.png`, `target-norcferatu-dungeons.png`, `conly-01-*.png` |
| B | 11,081 | 32516,32503 - 32678,32637, z8-11 | **Book World "Between the Lines" inkborn hunts** (Lion Hydra, Bluebeak, Crusader, Headwalker, Bramble Wyrmling, Hawk Hopper). CipSoft's Quill spot 32541,32519,8 has a tile only in Crystal. | `conly-02-*.png`, `target-book-world.png` |
| small | 467 / 355 / 58 / 34 / 31 | Razachai z15, A Sleeping Dragon z9-10, Plains of Havoc z10, Daramian Pyramid z9, Thais Peninsula z7 | Reworks. The Sleeping Dragon CipSoft spot has a tile only in Crystal. | `conly-03..*` |

Our walkable tiles that Crystal lacks:

| area | walkable tiles | where |
|---|---|---|
| azzilon events | 2,107 | z14, 34020-34098, 32361-32529 |
| Thais Trolls' Cave / Outlaw Camp grass cave | 2,079 | z8-9 |
| winterlight island | 1,583 | z7; Crystal loads it at runtime instead |
| Rookgaard tunnels | 987 | z8-11 |
| OTServBR far-away instance areas | | 17050,16888 z7; 2015,3584 z8; 1784,3596 z4 |

### Requested places

| place | ours | Crystal 4.1.7 | anywhere else in Crystal? |
|---|---|---|---|
| Temple of Light (31900-32041, 31965-32113) | CipSoft z7 land: 3% | 3% (same) | No. Lucius's spot 31972,32045,6 has no tile in any Crystal map. |
| Norcferatu Fortress z0-7 | 20-56% | 95-100% | also in `summer-update-2025.otbm` |
| Norcferatu Dungeons z8-15 | 2,380 walkable | 9,917 walkable | same |
| Blue Valley (33500-33695, 31370-31545) | z7: 63% of CipSoft land; z2-6: 68-79% | z7: 57%; z2-6: 39-57% (**worse**) | Main's `blue_valley.otbm` is 100% present in ours (98% same names), so it adds nothing. The missing ~37% is CipSoft's larger mountain ring plus a south-west beach (`target-blue-valley.png`). |
| Upper Roshamuul z6 / Nargor z6 / Oramond Mountain Hideout z6 | 47% / 70% / 93% | identical | none |
| The Cube, Grotto of the Lost (both parts), Temporal Tides, Boss Lairs, Dark Void, Menesto, Thais underground NPC spots, Alberto, Emilio, Fabiana, Agostina, Morax, Telas/Ghouliver/Anaztassja (Edron z8-9), A Runaway Goblin, Jimmy | identical to ours | CipSoft spot missing in every Crystal map (section J) | none |
| Bounac | 98-100% | identical | Crystal places Bounac Guard and Innkeeper Alphonse, and has Lua for 12 Bounac NPCs (see section 4) |
| Dream Labyrinth | tiles exist at all CipSoft spots | same | no Lua for any of its 13 NPCs |
| Rascacoon / Candia / Silvertides / Moonfall | 98% / 95% / 100% / 100% | identical | no Lua for the missing NPCs. Crystal spawns more in Candia (Nibblemaw 94 against our 26) |
| Book World | partial; z11 is filler | much better (B) | Crystal places Quill |
| Azzilon Castle / events | 100% / ours has more | Castle the same; events: Crystal lacks our z13 and part of z14 | Crystal places Ortelio and The Forgemaster |

### `summer-update-2025.otbm` (main's `maps.7z`)

It uses 15.11 ids only. It is a tracked map with these areas:

- **Norcferatu:** Crystal 4.1.7 already has 99% of it.
- **Book World:** Crystal 4.1.7 has 94%.
- **Edron inkborn hunt, z8-12** (box 33152,31744 - 33471,31903; Cinder Wyrmling x59, Shell Drake x41 on z10). It has **4,028 walkable tiles that are in neither map**. Preview: `png\extra-summer-update-2025-03-*.png`.
- **Liberty Bay, z12-15:** 1,151 walkable tiles in neither map.
- **Carlin underground:** 458 walkable tiles in neither map (Ink Splash, Inkwing).
- **Yalahar Centre:** 408 CipSoft land tiles that we miss on z0-7.

## 3. Biggest content differences in shared tiles

Compared by item names, the top 20 blocks are listed in section G of `out-diff.txt`. Cluster previews are `png\contentcluster-NN-*.png`.

| top-20 blocks | where | what changed (guess) |
|---|---|---|
| 1, 3-6, 8, 9, 12, 17, 19, 20 (11 blocks) | 32512-32671, 32480-32639, z11 | Ours is solid "mountain" 1128. Crystal has the inkborn Book World floor (50343/50344/50356, deep black gap, water). This is a 2025 CipSoft area that OTServBR lacks. |
| 2, 16 | 32896,31424,7 and 32928,31392,7 | Ours is sea. Crystal has Norcferatu Fortress ground (50815-50820). Real 2025 content. |
| 7, 10, 14, 15 | Razachai / Emperor's Castle z15 (33024-33119, 31072-31135) | Same layout. Earth-shrine and sulphur grounds are swapped and Crystal uses 11213 framing. Re-randomised variants, so cosmetic. |
| 11, 13 | 32512-32575, 32160-32223, z9 (Thais Trolls' Cave / Outlaw Camp) | Ours has a grass and rock-soil cave with Troll and Rabid Wolf spawns. Crystal is solid earth. This is OTServBR-specific or removed by Crystal: no CipSoft data exists to tell. |
| 18 | Rookgaard z10, 32128,32128 | Ours has dirt-floor tunnels. Crystal is solid earth. |

Further clusters, each with 186-508 differing tiles:

- Temple of Light z12: filler rock only
- Port Hope lake z7, 32608,32640: Crystal's shore and pier edit; ours matches CipSoft
- Blue Valley z7
- Isle of Evil z9
- Muggy Plains z8
- Oramond Minotaur Camp z4
- Bloody Tusks z6 (Norcferatu)
- azzilon events z14

## 4. Spawns and NPCs (section K of `out-diff.txt`)

The spawn files compared are Crystal 4.1.7's git-folder `world-monster.xml` (86,304 monsters) and `world-npc.xml` (1,025 NPCs), against ours (83,306 / 1,056).

- The 4.1.7 `world.7z` copies are older. They lack A Fading Memory, A Wandering Soul, Augustin, Bounac Guard and Innkeeper Alphonse.
- Main adds 27 NPC names. Among them are Dal the Huntress, Jehan the Baker, Lesh the Seer and Omniphant, plus Newhaven's own NPCs.

### NPC names Crystal places that we don't

All have Crystal Lua at `data-global\npc\<name>.lua`.

| NPC | position | CipSoft? | our tile there | our Lua |
|---|---|---|---|---|
| A Fading Memory | 32952,31440,3 | yes | yes | **yes** (file exists) |
| A Wandering Soul | 32914,31490,7 | yes | yes | no |
| An Orchish Ancestor Spirit | 32956,31420,6 | yes | **no** | no |
| Anaztassja Moroia | 5 spots (z6, z10, z12, z14, z15) | yes | **no** | no (Crystal also has `anaztassja_moroia_init.lua`) |
| Awareness Of The Emperor | 33062,31153,15 | yes | yes | We place it misspelled as "Awarness Of The Emperor". |
| Bounac Guard | 32401,32479,4 | yes | yes | no |
| Innkeeper Alphonse | 32417,32500,7 | yes | yes | no |
| Ortelio | 33874,32407,8 | yes | yes | no |
| Quill | 32538,32574,11 | yes | yes | no |
| The Forgemaster | 34068,32333,14 | yes | yes | no |
| Elgar | 32070,32335,7 | **no** | yes | **yes** |

**Bounac NPC Lua:**

- Crystal 4.1.7 has Lua for 12 Bounac NPCs that we have no file for: Innkeeper Alphonse, Bounac Guard, Dal the Huntress, Evrard the Miller, Evrard, Fitzmaurice, Fral the Butcher, Jehan the Baker, Kesar the Younger, Kesar's Valet, Onfroi, Wes the Blacksmith.
- Main also has Lesh the Seer and Omniphant.
- No Crystal branch has a file for any of these: John the Carpenter, a Captive Forest Fury, the Dream Labyrinth NPCs, Candia, Rascacoon, Marapur, Lai, A vision of the past, Death, Skullfrost, Thundergiant, Grovebeast, MUD, Gnomnerdia, Planestrider.

### Monsters Crystal spawns that we never spawn

**No Lua in our datapack (Crystal has Lua for all):**

- Norcferatu Heartless, Norcferatu Nightweaver, Gloom Maw, Orclops Bloodbreaker, Dworc Shadowstalker, Varg, Digestive Ooze, Vampiric Essence, Vampire Bat, Norcferatu Minion, Norcferatu Abomination, Blood Totem, Blood Guardian, Blind Monstrosity, Vampiric Flesh, Vladrukh
- Lion Hydra, Bluebeak, Crusader, Headwalker, Bramble Wyrmling, Hawk Hopper, Crusader Guardian, Imp Minion
- Not spawned in 4.1.7, but in `summer-update-2025.otbm`: Cinder Wyrmling, Shell Drake, Inkwing

**We have the Lua and the tiles, but no spawns (100% of spawn spots have our tile):**

| what | where |
|---|---|
| Oskayaat: Werecrocodile 102, Werepanther 75, Weretiger 50, Cunning Werepanther 48, Feral Werecrocodile 38, White Weretiger 25 | 32896-33087, 32896-33023, z4-9 |
| Bulltaur Alchemist / Brute / Forgepriest: 392 | 32768-32959, 32320-32447, z8-9 |
| Iks Yapunac: 307 | 33952-34111, 31424-31743, z9-11 |
| Larva and Ancient Scarab | Kha'zeel z10 |
| Dark Soul | 33024,31904,14 |
| Dragons | near Spirittrails, z13-14 |
| Firestarter | Shadowthorn |

## 5. Crystal custom content: never import

These items are verified from the files:

- **`data-crystal\` datapack** (config comment: "if you want use Crystal Server map, put data-crystal"). Its own world sits at x 158-3304, y 46-4356, with 9 custom towns and 143 houses. Our far-away instance areas sit in the same coordinate range.
- **Main `maps.7z\newheaven.otbm`** (21.6k tiles at 32500-32640, 32401-32527, z4-10):
  - Its NPCs are Gustavo, Flavius, Anna, Avriel and Viola. Its monsters are Muglex Clan and Corrupted creatures.
  - It overlaps our Dark Cathedral and Book World ground, and only 22% of the overlap has the same item names.
  - It uses 35 ids we do not have.
- **Main's "Newhaven" and "Targuna" towns.** Main adds 16.8k tiles at 31872-31999, 31840-31999, z3-9, next to the Temple of Light. These are newer-client additions.
- **`winter-update-2025.otbm`** and main's other newer-client areas: 415 unknown ids. Examples are Draconia/Orc Lands underground and east of Oramond at 33760-33951, 32064-32287.
- **Crystal's "Blue Valley" town entry.** This is inferred to be Crystal's own: the real Blue Valley is not a residence town.
- **Crystal's `world\custom\global-custom.otbm`.** This is Canary's sample custom map, like ours.

In the 4.1.7 global map, every Crystal-only walkable cluster has a real CipSoft or TibiaWiki name. There are no trainer or dummy spawns, and its z7 extras are plain sea. So no custom islands were found in Crystal's global map (verified by cluster naming and spawn names).

## 6. Feasibility: cut a real area into `world\custom` without touching our .otbm

Section `out-cut.txt` has the numbers per box.

### Engine facts (verified in our `server\src`)

- **Custom tiles replace main tiles.** `MapCache::setBasicTile` overwrites the cached tile.
- **Empty tiles are skipped** (`tile.isEmpty`), so a custom map **cannot delete** our tiles.
- **Spawn, NPC and zone files load** for custom maps. The file names come from the OTBM header, or default to `<name>-monster.xml`.
- **Houses are broken in custom maps.**
  - House tiles call `map.houses.addHouse(id)` on the *main* list.
  - The custom `house.xml` is loaded into a separate `housesCustomMaps[i]`.
  - `loadHousesXML` there finds no house, logs "Unknown house" and stops.
  - Name, entry, rent and town are therefore never set, and the ids can merge with our 993 houses.
  - Neither area A nor area B contains house tiles, so this does not matter for them.
- **`toggleMapCustom` is false in our `config.lua`.** Turning it on also loads `world\custom\otservbr-custom.otbm` (Cassino and other pieces). Rename that file to `#…` to skip it.
- **Alternative:** a startup `Game.loadMap(...)`, the way our quest and world-change maps load. It gives tiles only, with no spawns.

### Area A: Norcferatu (box 32801,31360 - 32975,31532, z0-15)

- 137k source tiles, 0 house tiles, 0 zone tiles.
- 61.4k tiles overlap ours. 51.4k of those are the same and 10k would change.
- 261 of our tiles inside the box would remain.
- The box edge differs from ours on 648 of 11,072 tiles. 201 walkable edge tiles touch our walkable ground.
- **Best cut: a "diff mask".** Take only the tiles that are missing or different, plus a 1-2 tile margin, so every seam falls on identical ground.
- 6 action ids (5 distinct; 41731 is new to our map), no unique ids, 8 teleports, all leading inside the box.
- 0 unknown ids.
- 7 new corpse and decoration ids need `items.xml` entries, including "slain norcferatu nightweaver/heartless", "slain dworc shadowstalker", "blood hood" and "heart amphora".

### Area B: Book World inkborn (box 32480,32480 - 32703,32671, z7-13)

- 212k source tiles, 0 houses.
- 22.6k overlapping tiles would change, mostly our z11 filler.
- 7,365 of our tiles would remain. These are the Book World tiles we have and Crystal lacks, so check them.
- 18 action ids (4 distinct; 29036 is new) and 1 unique id **that our map also uses**. It may be the same item on a tile both maps share, so check it before any cut.
- 7 teleports, one of which leads outside the box.
- **Stairs 50547, 50551 and 50555 have no `items.xml` entry in ours.** Crystal's entries carry `floorchange` north/west/south, and without them the stairs will not work.

### Area C: Edron inkborn hunt (from main's `summer-update-2025.otbm`)

- 51.9k tiles; 6,923 of them are walkable.
- No walkable edge touches our ground, so the area is reached by its own stairs.
- 4 new action ids: 29040-29042 and 48023.
- 0 unknown ids, 0 houses.
- Carlin and Liberty Bay pieces from the same file look similar: 0 unknown ids and no houses.

### Needed beyond the tiles

- **Monster Lua:** 24 creatures for A and B, plus 3 for area C, from Crystal `data-global\monster\humanoids`, `inkborn`, `quests\bloody_tusks` and `quests\between_the_lines`.
- **NPC Lua:** Anaztassja Moroia (+init), An Orchish Ancestor Spirit, A Wandering Soul, Quill.
- **Quest scripts.** Crystal has little here: `scripts\quests\between_the_lines` holds 1 file, and there is no Bloody Tusks script folder.
- **The Standard Client's minimap** already shows these areas, because they are in CipSoft's 15.11 data.
- **Owner rules:** GPL credit and porting through `deploy/PATCHES.md`.

## Verified vs inferred

**Verified by code over the files:**

- headers, tile, house and town counts
- id coverage against our `appearances.dat`, and the hash identity of `appearances.dat`
- all tile, walkable and same-name comparisons
- CipSoft minimap coverage on floors 0-7 and CipSoft NPC tile checks
- spawn and NPC comparisons and Lua file presence
- `items.xml` entries
- the engine behaviour for custom maps and houses (read in `server\src`)
- `toggleMapCustom = false`
- no overlap of boxes A, B and C with our 31 runtime and custom maps

**Inferred:**

- the update and quest names (Between the Lines, Bloody Tusks, "summer 2025"), taken from folder names, creature names and the map file name
- that Razachai, Port Hope lake and filler differences are cosmetic
- that our Thais/Rookgaard extra caves are OTServBR-specific
- that Newhaven, Targuna and Crystal's Blue Valley town are custom or newer-client
- underground completeness, since CipSoft has no underground minimap: judged from walkable tiles, spawns and NPC spots only
