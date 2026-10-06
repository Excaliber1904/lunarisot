# The Hall of Phases: map notes (C2)

Written by the C2 map chat (`deploy/quest-chats/C2-ALMANAC-MAP.md`), 2026-10-05. The design is
`deploy/quests/almanac-of-the-dark-orders.md` (sections 3.8 and 7); this file holds what the map chat learnt and
decided: the tile sets with their exact ids, the squares of every room and object, and what C3 needs. Item ids are
15.11 client ids (= server ids); names are the server's `items.xml` names unless said otherwise.

## 1. Tools used

- **The map editor driven by script:** `tools/rme-bridge/` (`rme-bridge.ps1` + `lunaris_bridge.lua` +
  `lunaris_lib.lua`). The editor runs Lua only from its Scripts menu; the bridge writes the Lua to run, clicks the
  menu item through a window message and reads the result back. Its helpers dump squares (`LB.dump`), count ids
  (`LB.census`) and find ids (`LB.find`) on the open map; `Save-RmeView` takes the editor's own screenshot centred on
  a square. The main map is only ever opened as the read-only copy (`scripts\map-editor.ps1 -MainMap`).
- **Client flags:** `tools/rme-bridge/appflags.php` lists every object of the client's `appearances.dat` with its
  flags (ground, border, unpass, unmove, take, hang, rotate...), light (brightness/colour), hook side and elevation.
- **Pictures:** `tools\npc-audit-bin\outfitserver.exe` renders any object (`/api/render.png?kind=object&id=`).

## 2. What the real places use (studied in the read-only main map, 2026-10-05)

### 2.1 Drefia (the House of Howls belongs here)

- **Necromancer Halls, z10** (33000-33045 x 32335-32375; the star study and the ritual room): black marble floor 410
  (by far the most), terracotta 17544-17547 in paths and patches, edged by cobblestone borders 17469-17480; pillars
  11890; limestone walls 9259/9260/9293; debris 6373-6385 scattered as floor borders; wall lamps 12431/12432/12434;
  large candelabrum 8523 (light 5, colour 192: orange-red); blood basin 8525; dripping candles 19039; bookcases 6370;
  counters 2343-2345. The four blazing altar basins 19092-19095 (light 4/192).
- **Vampire crypt, z12** (around 32958,32395,12: the closest model for a House of Howls crypt): black marble floor
  410; beige sandstone 923 laid as crosses in the floor; terracotta patches with cobblestone borders; tomb walls
  11902 (vertical) / 11903 (horizontal) with pillar blocks 11890 at most corners and junctions, horned-skull pillars
  11888/11889 as accents; stone coffins 1983/1984 and sarcophagi 205/206/209/210 along the walls; wooden coffins
  162-165; spider webs 182-192 and cobwebs 2699-2701 in corners; wall lamps 2907/2909 (unlit) and 2908/2910 (lit, light
  6/206: warm yellow); dripping candles 19034-19040 and 19174-19178; black candles 9098; small lit pagoda 2075;
  molten lava wells 11494-11497; banners 10046/10049; sacrificial stones 3521/3522/3530; archways 1528/1529 over
  openings; blood 18615, bloodstains 2696-2698, warm blood 18593-18601, bloodspots 8816/8817; skulls 12198/3114,
  skeletons 216/217, human remains 3133; papyrus scrolls 11961/11967. The rock around the crypt: sandstone fill 18880
  (solid: unpass, unsight) and earth 101, edged with sandstone mountain 18629-18641.
- **Tomb walls** (one family, server name "tomb wall"): plain horizontal 11903 / 12191, plain vertical 11902 / 12190 /
  12192, pole 12157; decorated horizontal 11907-11909, 11913-11916, 12193 (bones, ribs, skulls); decorated vertical
  11904-11906, 11910-11912; thicker pieces 11917-11920. **The editor's own "dark desert wall" brush names 11921 as
  the corner piece, but 11921 is "dragon scales" in 15.11:** its auto-wall must not be used for this family; the map
  is walled by our build script with the pieces below (section 4).

### 2.2 Grimvale's Moonshadow Temple, z11 (33414-33494 x 31528-31605)

- Thin stone walls 8201-8206/8210/8220 and 8291-8298 (some with hooks), buttresses 7143/7144/1637, dark stone floors
  9849-9857, white marble rooms, wooden floors, rock between the rooms.
- **Wall mirrors:** on horizontal (north) walls, whose hook is "south": clear **8667**, cracked **8754**; on vertical
  (west) walls, hook "east": clear **8689**, cracked **8753**. So the clouding pairs are **8667 <-> 8754** and
  **8689 <-> 8753** (C3: the mirror swaps of the binding circle). None of the four is a "hang" item: each is drawn
  with its wall and must stand on a wall square of its own orientation.

### 2.3 The Lion Sanctum, z11

- The sun and moon mosaic is four ground tiles (2x2): 34000 north-west, 34001 north-east, 34002 south-west, 34003
  south-east (33096-33097 x 32267-32268); the werelions' sanctum is sandstone (33097/33098 walls, 33126/33128
  buttresses, lion statues 33085-33088 and 33093-33096, torches 33089-33092, wall carvings 33141-33147).

### 2.4 Oskayaat, z10 (the two moon phase statues)

- The statues stand at 33029,32905 and 33037,32905: the base **43496** on z10 and the top **43495** on **z9 at the
  same square, with no ground under it**. CipSoft leaves the room's floor above open (no ground over the room on z9,
  only the two statue tops and the tops 43493 of the two pedestals 43492 in the corners) and keeps the walls on both
  floors: the room is two storeys high, so the client draws the floor above and the statue reads as one tall object.
  The design's "keep z11 empty about 10 squares around" is replaced by this (section 4).
- Light there: the small cyan glints **43728 / 43741** (hang, light 4/179: pale cyan-white) on the walls.

### 2.5 Light sources for moonlight (client light colours: 179 = pale cyan-white, 173 = pale lavender, 215 = white)

| Id | What | Light | Note |
|---|---|---|---|
| 50688 / 50689 | a hanging crescent moon (the two wall orientations) | 6/179 | the moonlight lamps of the wings |
| 43728 / 43741 | small glints (Oskayaat's) | 4/179 | soft moonlight |
| 13656 / 13658 | strange lamp (hanging) | 5/214 | |
| 45029 / 45030 | small hanging flame, cyan | 5/143 | |
| 15120 / 15129 | small glowing mushrooms (hang) | 4/143 | |
| 2908 / 2910 | Drefia's lit wall lamps | 6/206 | warm: the catacombs |

Light in Tibia passes through walls (no occlusion): the dark chamber of the new moon stays dark only if no lamp of
the neighbouring chambers is within its light radius (about its brightness in squares).

### 2.6 CipSoft's rules the build follows (counted in the main map)

- **Wall pictures are single drawings: the orientation is in the id**, not in the wall (the tomb walls carry no hook
  at all). North-wall pieces sit on a straight horizontal wall with the room south of it, west-wall pieces on a
  straight vertical wall with the room east of it (the faces the camera sees); never on a pillar or a floor square.
  On tomb walls CipSoft uses 2910 (lit lamp), 5483 (wall chains) and 2597 (blackboard) on horizontal pieces and 2908
  (lit lamp) on vertical ones (147 tiles); 5020 (burning skull) hangs on north walls; 5482 is the west-wall chain.
- **Two-square pictures:** celestial map 752 + 753 side by side (north wall) and 754 above 755 (west wall); chalk
  board 851 + 852 (north) and 853 above 854 (west). Never half of one.
- **Coffins in crypts sit on the wall square itself** (Drefia's vampire crypt): sarcophagi 205 closed / 210 open on
  north walls, 206 closed / 209 open on west walls, with dripping candles 19034-19040 / 19174-19178 (light 4/180) on
  the floor in front. The stone coffin is two squares: 1983 the head (north, a container), 1984 the foot.
- **Iron bars (2184 vertical, 2185 horizontal) join like walls** (116 corners in the main map): both pieces on a
  south-east corner, the horizontal one on a north-east corner, the vertical one on a south-west corner, nothing on a
  north-west corner (the two runs meet there). The editor's "steel rebar" brush names item 88 as its pole: not an
  object in 15.11.
- Red banner 10049 with a decorative spear 11184/11185 on west walls (the vampire crypt's hunters' trophies).
- Straw: 5484 is the full square; 5485-5489 are partial piles that show the floor through (on black marble they read
  as holes): full straw first, a tuft on top.

## 3. The map file

- `world/custom/lunaris-hall-of-phases.otbm` with `-monster.xml`, `-npc.xml`, `-zones.xml` and `-house.xml` (all
  four named in the map's header, all empty: no spawns yet, no houses, and zones are made in Lua by C3, because
  Canary shifts custom zone ids by index), in `server/data-otservbr-global/world/custom/` and
  `deploy/server-overrides/data-otservbr-global/world/custom/` (identical copies).
- **Built by script, not by hand:** `deploy/maps/hall-of-phases/hop_build.lua` with `hop_lib.lua` describes every
  room in a model (grounds, walls, items), solves the wall pieces (Drefia's grammar: family pieces on straight runs,
  pillar 11890 at corners, junctions and ends) and the borders (the editor's own border table) and writes it into
  the open map. Deterministic: a rebuild gives the same map. It refuses to write when a wall picture breaks 2.6
  (`L.checkHangings`). Rebuild (the editor open on the map file, see 1):
  `. tools\rme-bridge\rme-bridge.ps1; Copy-RmeScripts -From deploy\maps\hall-of-phases -Name hop;`
  `Invoke-RmeLua 'return loadfile("maps/hop/hop_build.lua")().build{}' -TimeoutSec 600; Invoke-RmeMenu File,Save`,
  then copy the .otbm to both copies and restart.
- Two floors: **z11** 8,408 squares (the vestibule, the catacombs, the upper gate hall), **z12** 7,052 squares (the
  gate hall, the inner hall, the binding circle, the three wings). Every square has a ground except the three statue
  tops (z11). Around every room: sandstone fill 18880 (9 squares), edged with sandstone mountain 18630-18641 where
  it meets a room (as CipSoft's crypts). Over the wings z11 is open (no tile): the client draws the floor above there,
  so the statue's top shows; the catacombs on z11 end at y 33118 (fill included), 32 squares from the wings.
- **Checks:** `deploy/tests/al0_map.lua` (run.ps1 -Bots 1 -Seconds 45 al0_map): tile counts, all 112 action ids on
  their items, the walkable regions (8 directions, doors open), no square without ground in view of a reached square,
  the protection zones, the 60 spawn squares, both stairs both ways, Bot Tester 1 standing in every region.
  `deploy/maps/hall-of-phases/tour/run-tour.ps1` + `deploy/tests/al0_tour.lua`: the Lunaris Client tour (every
  walkable square in full light, the named views with a light spell's light, the moon's road), pictures in
  `logs\hop-tour-<stamp>\` (`tour/shots.ps1` makes contact sheets and 2x/3x game-pixel pictures).

## 4. Rooms (outlines include the walls)

| Room | Floor | Outline | Notes |
|---|---|---|---|
| Vestibule | z11 | 33010-33026 x 33046-33060 | protection zone inside (195 squares); arrival dais 33017-33019 x 33056-33058; door east 33026,33053 (key door 9561, closed, no aid) |
| Entry passage | z11 | 33026-33038 x 33051-33055 | lamps, dust |
| Burial gallery | z11 | 33038-33062 x 33038-33066 | a cloister; the sealed mausoleum 33046-33054 x 33046-33058 (nine stone coffins, candles: seen over its walls, no way in); sarcophagi on the outer north and west walls and the mausoleum's south and east walls |
| Ossuary | z11 | 33066-33104 x 33038-33062 | bone-decorated walls, two rows of skull pillars, bones; the south-east corner has caved in (sand, rock) |
| Kennels | z11 | 33030-33058 x 33070-33094 | eight cages (four west, three east: the east side's third place is the passage to the dissection hall), straw, bones; troughs, chains, blood; the sand fall from the burial gallery |
| Dissection hall | z11 | 33062-33086 x 33068-33094 | nine stone tables, blood and coal basins, an iron maiden and shackles beside the two passages, anatomical charts |
| Gallery of the four moons | z11 | 33088-33106 x 33066-33097 | the mural on the west wall (four hanging moons, celestial maps at the ends), a terracotta aisle, a colonnade of carved columns |
| Upper gate hall | z11 | 33091-33107 x 33097-33109 | stairs down 33104-33105,33099 (4824); banners and spears; lamps |
| Gate hall | z12 | 33089-33107 x 33098-33112 | protection zone inside (221 squares); the Gate of Phases in the north wall (granite 33095-33101, aid on 33098,33098); five slabs 33096-33100,33099; stairs up 33104-33105,33099 (1947); the Door of Phases 33089,33105 (west wall, shared with the inner hall) |
| Inner hall | z12 | 33073-33089 x 33097-33113 | the lectern on a white dais 33079-33083 x 33099-33101; the lever 33074,33110 and its five skull slabs 33075-33079,33110; bookcases; blue wall lamps |
| Binding circle | z12 | 33045-33063 x 33097-33115 | 17 x 17 inside; the moon mosaic 33054,33105-33106 (the boss's place: the 3 x 3 around it is clear, room for a boss up to 2x2); a silver ring and four lines; kennels in the corners; four wall mirrors |
| Wings 1-3 | z12 | origins 33014,33150 / 33047,33150 / 33080,33150; 21 x 21 each | the grid of design 3.8 exactly; behind each seal (origin+0,17) a passage west to origin-4 (walls) with the one-way forcefield at origin-3,17 |

Passages (3 squares wide unless said): entry -> burial 33038,33052-33054; burial -> ossuary 33062-33066 x
33044-33046; burial -> kennels 33042-33044 x 33066-33070; kennels -> dissection 33055-33062 x 33079-33081;
dissection -> gallery 33086-33088 x 33079-33081; ossuary -> gallery 33094-33096 x 33062-33066; gallery -> upper gate
hall 33097-33099,33097. The kennels -> dissection -> gallery passages are in line.

**Stairs:** 4824 (stairs down, z11) at 33104,33099 and 33105,33099 over 1947 (stairs, floorchange north, z12) at the
same squares. Walking south onto the upper stairs lands on 33104/33105,33100,12; walking north onto the lower stairs
lands on 33104/33105,33098,11 (tested both ways).

## 5. Action ids on the map (112 items; the build lists them, `al0_map` checks them)

| Aid | Item | Squares |
|---|---|---|
| 41105 | tomb wall 12191 (the Gate of Phases' middle stone) | 33098,33098,12 |
| 41106 | magic field 21463 (the vestibule's moonlight down) | 33024,33048,11 |
| 41107 | statue base 43496 (top 43495 on z11 at the same squares, no aid) | wing origin+3,3: 33017,33153 / 33050,33153 / 33083,33153 (z12) |
| 41108 | standing mirror 2453 ("\") / 2454 ("/"), start settings of 3.8 | 13 per wing at the grid's letters (wing 1: a 33022,33153; b 33022,33155; c 33019,33155; d 33027,33155; e 33027,33158; f 33029,33158; g 33029,33163; h 33031,33163; i 33031,33165; j 33020,33165; k 33020,33167; l 33027,33152; m 33031,33152; wings 2 and 3: x + 33 and + 66) |
| 41109 | quest door 9567 (the seals) | origin+0,17: 33014,33167 / 33047,33167 / 33080,33167 |
| 41110 | sacrificial stone 3522 and large book 11440 on it (the lectern) | 33081,33100,12 |
| 41111 | lever 2772 | 33074,33110,12 |
| 41112 | magic field 21463 (one-way into the inner hall) | origin-3,17: 33011,33167 / 33044,33167 / 33077,33167 |
| 41113 | quest door 9567 (the Door of Phases) | 33089,33105,12 |
| 41114 | magic field 21463 (inner hall -> gate hall) | 33088,33112,12 |
| 41115-41118 | wall mirrors 8667 (north wall) / 8689 (west wall), a glint 43728/43741 on each | 33050,33097 / 33058,33097 / 33045,33102 / 33045,33110 (z12) |
| 41119 | bars 2184/2185 (the kennels' gates; 20 pieces) | NW kennel 33046-33048 x 33098-33100, NE 33060-33062 x 33098-33100, SW 33046-33048 x 33112-33114, SE 33060-33062 x 33112-33114 (the bar squares only) |
| 41127 | ornamented floor 543 (the reliefs; ground items) | origin + F 6,3 / W 13,7 / N 14,15 / X 3,17 (wing 1: 33020,33153; 33027,33157; 33028,33165; 33017,33167) |
| 41128 | limestone windows 9569/9570 (the light slits) | origin + 5,10 / 15,10 / 17,10 / 10,5 / 10,15 |
| 41130 | magic field 21463 (the gate hall's moonlight up) | 33091,33109,12 |
| 41131 | magic field 21463 (the vestibule's way out) | 33018,33059,11 |
| **41132** | magic field 21463 (**ours**: the binding circle's way out) | 33054,33114,12 |
| **41133** | magic field 21463 (**ours**: a wing's way back to the gate hall) | origin+1,9: 33015,33159 / 33048,33159 / 33081,33159 |

41132 and 41133 were spare in 7.4; 41134-41149 stay spare.

## 6. For C3

- **The magic fields are not teleports** (21463 "magic field": walkable, "avoid", light 2/173). Every move is a
  step-in script by aid (41106, 41112, 41114, 41130-41133). 1949 and the mystic flames 775/1959 are teleports in
  items.xml and were not used. The mystic flames 9100 in the inner hall (two on the lectern's dais) are decoration
  (walkable; items.xml's "teleporters" there is only a market category).
- **Arrivals** (free squares): the vestibule 33018,33057,11 (the dais, above the way out); the gate hall from the
  vestibule 33093,33109,12 (beside the moonlight); a wing's team in FULL around origin+2,8 / 4,8 / 6,7 (off every
  beam square); the inner hall from a wing 33081,33111,12 (the arrivals' end of the cross); after the circle or a
  wing's way back: the gate hall 33098,33108,12.
- **Antaly's shade** (the vestibule's NPC, design 7.3): suggested square 33013,33054,11, beside Antirra's desks, two
  squares west of the terracotta runner and four from the arrival dais. Add it to `lunaris-hall-of-phases-npc.xml`
  (both copies) once the NPC file exists: an NPC in that file without its Lua file would warn at startup.
- **The Drefia side, confirmed in the main map (mapaudit, 2026-10-05):** the four fires are 16 blazing altar basin
  items 19092-19095 (each basin 2x2: 19092 north-west, 19093 north-east, 19094 south-west, 19095 south-east) at
  north 33022-33023,32358-32359; east 33027-33028,32363-32364; south 33022-33023,32368-32369; west
  33017-33018,32363-32364 (z10). Suhayla's telescope square 33223,32396,5 is free white marble floor; her square
  33221,32400,5 is white marble with a red carpet.
- **The binding circle for BossLever:** the boss's square 33054,33106 (the mosaic; the 3 x 3 around it is free floor),
  the team's squares e.g. 33052-33056,33111; the adds' squares in front of the kennels 33049,33101 / 33059,33101 /
  33049,33111 / 33059,33111 (blood trails mark them). The lever's five squares: 33075-33079,33110 (skull slabs
  28473), the lever 33074,33110.
- **Doors:** the seals and the Door of Phases are quest doors 9567 (closed; 9568 open). An action registered by aid
  runs before the item-id door script, but Canary's door movement scripts (closing on step-out) act by item id: C3
  decides whether they stay open or close after a player. The wings' own doors (origin + 10,9 / 18,10 / 10,12 /
  8,10) and the vestibule's east door are key doors 9552/9561 without aid: anyone opens them.
- **Names to add in items.xml (startup or items.xml):** 43495 and 43496 (the statue) and 34001/34003 (the mosaic) have
  no server name; 543 is "ornamented floor" in the client only. The design's per-phase relief pictures do not
  exist in the client (no floor mosaic reads as a moon phase; the "moon carpet" 35897/35898 is a house carpet that
  folds up and could be carried off): the four reliefs are the same medallion, told apart by name and look text and
  by their place (the dais of FULL, the terracotta of the others). Four relief sprites could join the custom boss
  sprite work (D-QC27) later: an owner decision.
- **Mirrors:** 2453 and 2454 rotate into each other in items.xml (the client's Rotate works without a script): C3's
  guard turns Rotate into the mirror's own turn. The circle's clouding pairs: 8667 <-> 8754, 8689 <-> 8753.
- **Containers on the map:** the bookcases 2435-2439 (inner hall, vestibule) and the stone coffins 1983 (the
  mausoleum: unreachable) can be opened and are empty; nothing to guard.
- **quest-audit:** until C3's scripts exist it reports the 107 map items with aids 41105-41133 as unhandled (one
  "new problem"); the baseline keeps it with a note.
- **Light as built:** vestibule warm lamps 2910 x2 / 2908 (6/206) and two glints (4/179) over the moonlight;
  catacombs warm (lamps, burning skulls, a skull candle, glowing skull pillars, dripping candles, coal basins);
  the gallery's four hanging moons (6/179); the gate hall's coal basins (8/206) and the gate's four moons; the inner
  hall's blue wall lamps 8931 x2 / 8929 x2 (5/107) and moons; the circle dark but for the mirrors' glints; FULL:
  two hanging moons and two glints; WANING two glints; NEW none; WAXING one glint.

## 7. Planned spawn squares (z11, the catacombs; 60; w werehyaena, s shaman, k phase keeper, m moonwailer)

Burial gallery: w 33042,33043; s 33050,33042; w 33058,33043; k 33059,33052; w 33058,33061; s 33050,33062; w 33042,33062;
m 33042,33048; s 33046,33043; k 33054,33043; m 33046,33062; s 33055,33062.
Ossuary: w 33070,33043; k 33077,33041; w 33084,33044; s 33092,33042; w 33100,33044; m 33073,33050; k 33085,33049;
m 33097,33050; s 33070,33057; w 33080,33058; k 33090,33057; w 33100,33058; w 33088,33041; s 33094,33055; k 33076,33054;
s 33080,33046; m 33095,33046.
Kennels: w 33038,33075; w 33050,33075; s 33044,33078; w 33038,33084; k 33050,33084; m 33044,33088; w 33038,33091;
s 33050,33091; s 33044,33072; w 33041,33087; k 33047,33092.
Dissection hall: k 33066,33075; w 33078,33075; m 33071,33080; s 33083,33080; w 33066,33087; k 33077,33087; w 33083,33091;
s 33071,33092; w 33068,33070; s 33080,33070; k 33074,33086; m 33084,33073.
Gallery: w 33092,33070; s 33102,33072; k 33092,33080; w 33102,33083; m 33092,33090; w 33102,33091; w 33100,33077;
s 33094,33094.
(23 w, 16 s, 12 k, 9 m: 38 / 27 / 20 / 15 %. None in the vestibule, the halls, the circle or the wings.)
