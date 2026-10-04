# B: Toolchain for custom map areas, custom items and website images

Research only, 2026-10-04. Nothing was downloaded or installed. Sources: web pages (cited inline) plus read-only checks of
the local repo (`C:\Users\svega\TibiaOT`) and the RubinOT client installed on this PC.
Confidence tags: **[verified]** = seen in code, files or an official page; **[likely]** = strong indirect evidence;
**[unverified]** = test it in game before relying on it.

---

## 0. Short answer

- **Map editor: opentibiabr/remeres-map-editor v4.0 ("Canary's Map Editor"), released 12 Jun 2026.** It has a Windows
  build (130 MB zip), reads 11+/15.x protobuf assets (appearances + catalog + sprite sheets), and saved the stock Canary
  v3.6.1 `otservbr.otbm` itself. The header of our local copy reads "Saved with Canary's Map Editor 4.0.0", OTBM v4,
  items v4.4 **[verified locally]**. It can also export the Cyclopedia map files the 15.11 client ships, with
  hash-named files and an updated catalog.
- **New areas: separate small `.otbm` files in `world/custom/`** (Canary's `toggleMapCustom`, up to 50 files, each with
  its own monster, NPC and zone XML). **Houses don't work in custom maps**, so houses go in the main map (or need a
  small engine fix). We currently have `toggleMapCustom = false` to keep OTServBR's own add-on island out.
- **Standard Client and new areas:** the small minimap draws from what the player has explored, so new areas show up on
  it with no client change. The Cyclopedia map's surface floors (0-7) use pictures shipped with the client, so a new
  island over ocean shows as ocean until we regenerate those files with RME's "Export Cyclopedia Minimap/Satellite".
  The 15.11 client does **not** check `catalog-content.json` against CipSoft's manifest **[verified locally]**.
- **Custom items with no new art** are possible on the server side only, but the Market and Cyclopedia lists show the
  client's own names. The clean fix is new appearance objects that reuse existing sprites, which means shipping
  modified assets to the server and both clients.
- **Website images:** in-game screenshots from the Lunaris Client for the "feel" shots. For top-down area renders,
  RME's Take Screenshot now, and later a small Go renderer built from our own `mapaudit` and `itemicons` code.
- **AI pixel art:** fine for concepts and simple 32x32 items after hand clean-up. Not realistic for Tibia outfits
  (4 directions, walk frames, colour-mask layers, addons) without a pixel artist.

---

## 1. Map editor for Canary + 15.x

### 1a. opentibiabr/remeres-map-editor (recommended)

- Repo: https://github.com/opentibiabr/remeres-map-editor (63 stars, 88 forks, last push 2026-10-04, 15 open issues).
- **Latest release: v4.0, 2026-06-12** (https://github.com/opentibiabr/remeres-map-editor/releases/tag/v4.0).
  - `canary-map-editor-v4.0-windows.zip`: **130,211,626 bytes** (2,371 downloads).
  - `canary-map-editor-v4.0-ubuntu-24.04.zip`: 24.8 MB.
  - Release notes: "Compatible with Canary repository. Compatible with Assets Clients repository"
    (https://github.com/dudantas/tibia-client/releases, which hosts **15.11.c9d1cf**, published 2026-05-21; that is
    exactly our Standard Client's version in `client/package.json`).
- Previous release: v3.8 (2024-12-29, `remeres-map-editor-13x-windows.zip`, 7.7 MB). Our stock
  `otservbr-custom.otbm` was saved with 3.8.0 (OTBM v2).
- Commits after v4.0 that exist only in source: find monster (#203), reload creature Lua when folders change (#208,
  2026-09-23), macOS build. You only need to build from source to get these.
- **Assets:** PR #70 "support reading assets from client 11 or higher" (merged 2025-05-10) reads `appearances.dat` +
  `catalog-content.json` + sprite sheets, with "server id == client id" and **no items.otb**. That matches Canary.
  PR #162 loads monsters and NPCs straight from Canary's Lua files. PR #171 renders from sprite sheets (atlas).
- **Writes .otbm that Canary v3.6.1 loads:** yes. Canary accepts OTBM version ≤ 5 and items major ≥ 3
  (`server/src/io/iomap.cpp` lines 69-75), and the v3.6.1 release map is itself a v4.0 save. Old issue #140
  ("Canary 3.1.2 - RME 4.0 - Unknown OTBM version", Jun 2025, closed) came from a pre-release build.
- **Features useful to us (from `data/menubar.xml` and PRs)**
  - Terrain, doodad, wall and door brushes with auto-borders ("Border Automagic", Borderize Selection/Map) and
    Randomize.
  - Creature and NPC palettes, spawn editing (spawn time, weight, "Update Monster Spawntime on Selection"). NPCs are
    written to an NPC XML (since v3.8).
  - House palette (house tiles, exits, doors), Edit Towns, Waypoint palette, **Zones palette** with zone import/export
    (PR #137, for Canary's `OTBM_TILE_ZONE`).
  - Copy, Cut and Paste, also between maps open in tabs of the same editor.
  - **File > Import Map...** merges another .otbm with an X/Y/Z offset. Houses: Smart Merge/Insert/Merge/Don't Import.
    Monster and NPC spawns: Merge or Don't Import.
  - **Export Minimap...**: All Floors, Ground Floor, Specific Floor or **Selected Area**; 64 to 4096 px; formats
    **.otmm (OTClient minimap)**, .png, .bmp (PR #141, 2025-09-26).
  - **Export Static House Data...** and **Export Cyclopedia Minimap/Satellite...** (PR #160, 2026-05-28), plus
    **Restore Client Assets Backup...** (see section 3).
  - **View > Take Screenshot** (folder and format set in Preferences), Show lights, Show client box, Show as minimap.
  - Lua scripting with a Script Manager (#158/#161), "Generate Map", "Import Bitmap to Map" terrain generator (#166).
  - Search tools: find unique/action/duplicates, walls upon walls; remove unreachable tiles; map statistics.
- **No "save selection as its own .otbm" command.** Work-arounds: draw the area in a new map at its real
  coordinates, or copy a selection, open a new map, use Go To Position and paste at the same top-left.
- **Known open bugs worth knowing**
  - #126 (Critical, open since Nov 2024): after the update that added spawn "weight", every monster spawn time was
    reset to 60 when the map was saved. **Diff the -monster.xml after saving the main map.**
  - #185 (Critical, May 2026): the window freezes when opening a map with NPCs that have missing outfits
    (`wxSafeYield`).
  - #132: duplicated house door IDs. #123: crash when cutting with a ghost paste on the cursor.
  - #145/#148: missing auto-borders for thick sand and earth/stone. #205/#206 (Aug 2026): border tool and Area
    palette problems.
  - No crash reports specific to 15.x assets were found. Outfit-colour bugs (#136) and protobuf `start_frame`
    loading (#163) were fixed before v4.0.
- **RAM:** no published figure for the 185 MB global map. An OTClient test loading a 115 MB otbm used 4-8.7 GB
  (https://github.com/opentibiabr/otclient/issues/624). Expect several GB in RME too; v4.0 shows a live RAM monitor.
  Working in small custom files avoids the problem.
- **Licence:** the repo's `LICENSE.rtf` is a freeware EULA (free use, redistribution only unmodified, no reverse
  engineering). GitHub shows "Other". Using it locally is fine; we wouldn't redistribute it.

### 1b. Other forks and alternatives (avoid or only niche)

| Tool | Status | Verdict |
|---|---|---|
| OTAcademy/RME (https://github.com/OTAcademy/RME) | 4.2.0 (2026-01-24, Lua scripting); latest client support is 13.20 through dat/spr + items.otb (server ids) | Avoid: wrong id model for Canary 15.x |
| hampusborgos/rme (upstream) | last push 2024-08 | Avoid: no 11+ assets |
| TibiaDev/canary-remeres-map-editor | small fork | No reason to prefer |
| JS: V0RT4C/ot-otbm, inconcessus/otbm2json (MIT, v0.2.0), Rrothschild18/tibia-idle-otbm | OTBM up to v3 ("all .OTBM ... up to version 3") | Can't read our v4 main map; old |
| Go: levantocode/tibia-go-otbm-parser; C: shdpl/libotbm | small, old | Not needed: **our own `tools/mapaudit` (Go) already parses the v4 map, the runtime maps and the custom map** |
| inconcessus/OTMapGen (procedural noise terrain, v1.5.5) | old item ids | Not useful; RME's Generate Map / Bitmap-to-Map covers this |
| Web editors | only library demos | None mature |

---

## 2. Canary's custom-map mechanisms (checked in our v3.6.1 source)

### 2a. Start-up custom maps: `toggleMapCustom` + `data-otservbr-global/world/custom/`

- `CanaryServer::loadMaps()` (`src/canary_server.cpp` 241-253) loads the main map. If `toggleMapCustom` is on, it then
  calls `Game::loadCustomMaps(<data>/world/custom/)` (`src/game/game.cpp` 933-974):
  - every `*.otbm` in the folder, **maximum 50** (extra files are ignored with a warning);
  - a name starting with **`#` is skipped** ("[disabled]"), and a file named like `mapName` is skipped;
  - each map is loaded with `Map::loadMapCustom(name, houses, monsters, npcs, zones, index)`
    (`src/map/map.cpp` 107-131), with its own spawn tables `spawnsMonsterCustomMaps[i]`/`spawnsNpcCustomMaps[i]`,
    started in `GAME_STATE_INIT` (game.cpp 838-842);
  - the XML file names come from the OTBM header attributes (RME writes them, e.g. "otservbr-custom-monster.xml"),
    resolved next to the .otbm. **Pitfall:** if the header names no file, the fallback is a bare
    `<map>-monster.xml` with no folder (`src/io/iomap.hpp` 96-150). That resolves against the working directory, so
    always let RME write the names (Map > Properties).
- **Overlap rule:** a tile in a custom map **replaces the whole tile** of the main map. PR #1299 (Jul 2023) added
  "force clean" so non-removable items such as depot boxes aren't duplicated
  (https://github.com/opentibiabr/canary/pull/1299). Tiles the custom file doesn't contain are left alone, so include
  the seam tiles with their borders in the custom file.
- **Houses in custom maps are broken** **[verified in code + upstream]**:
  - House tiles register in the main `map.houses` (`iomap.cpp` 158-162), but the custom house XML is loaded into a
    separate `housesCustomMaps[i]` (`iomap.hpp` 142-150).
  - `Houses::loadHousesXML` there can't find the house ("Unknown house") and stops (`house.cpp` 909-913). Names,
    entry, rent and town stay unset.
  - That matches canary#596 ("houses could be bought ... but no names or towns, can't be auctioned", closed as stale)
    and #1031. PR #1299's author: "this does not fix houses in custom maps, those still don't work / can cause
    crashes".
  - **Put new houses in the main map**, or make a small engine fix (load the custom house XML into `map.houses`).
    That fix is C++, so it falls under the D65 rule.
- **Zones** per custom map work (`Zone::loadFromXML(file, index)`). Monster and NPC spawns per custom map work.
- **Loaded only at start-up:** there is no hot reload of custom maps. Changes need a restart.
- The map width/height in each OTBM header overwrites the previous one (`IOMap::loadMap`). This is only used for
  memory reservation, but keep custom-map headers as large as the main map (RME does).
- Upstream history: PR #988 "load all maps in custom folder" (2023-04-18), #881 unload on map custom, #1009 crash fix,
  #1517 disable async map load. Issue #968: "Rashid of Custom Map respawning next to normal Rashid".
- **Docs:** none found beyond the config comment ("toggleMapCustom set to true will load all maps in custom map
  folder"). docs.opentibiabr.com's maps page only links map downloads
  (https://docs.opentibiabr.com/opentibiabr/downloads/maps), and its RME tutorial URL now returns 404.

### 2b. Runtime overlays: `Game.loadMap(path)` / `Game.loadMapChunk(path, position)`

- Bound in `src/lua/functions/core/game/game_functions.cpp` 295-308. Both queue `Game::loadMap(path[, pos])` on the
  dispatcher, which loads **tiles only** (no houses, spawns, NPCs or zones). `pos` is an offset added to every tile.
  **The documented third `remove` argument of loadMapChunk is ignored.**
- Tiles are swapped lazily (`MapCache::getOrCreateTileFromCache`, `mapcache.cpp` 290-360). The new tile replaces the
  old one wholesale: **items players dropped there disappear**, creatures on it are carried over. Clients nearby are
  not sent a refresh, so teleport players out or load where nobody stands.
- After a non-main map loads, the `mapOnLoad` callback fires (`map.cpp` 102-104). Use it to spawn monsters by Lua.
- Used by OTServBR for world changes and quests: Fury Gates, Nightmare Isle, Oriental Trader, Grimvale full moon,
  Cults of Tibia illusion/reality, Dream Courts bosses, Soul War Ebb and Flow (swaps maps every 2 minutes). Good for
  quest phases, not for permanent areas.

### 2c. OTServBR's stock `otservbr-custom.otbm` (1.3 MB)

- Undocumented upstream. From its XML and our PATCHES.md, it holds:
  - a trading island around x 984-1066, y 991-1037, floors 5-7, with Rashid of Island, Imbuement Assistant,
    Battlemart, The Lootmonger, Archery, Hanna, Lailene, Tamoril, Zuma Magehide, Runtel Blackspark and others;
  - the "Event Room" hub (1054,1040);
  - a "Cassino" NPC in Thais (32354,32226);
  - training-machine rooms.
- **We disable it** (`server/config.lua` `toggleMapCustom = false`, `deploy/linux/install.sh` line 291,
  PATCHES.md row 196). `tibiaot_map_fixes.lua` removes its Thais portals if it is ever re-enabled.
- To use the mechanism for our own areas: rename OTServBR's files with a `#` prefix (or remove them), add ours, set
  `toggleMapCustom = true` in config.lua, install.sh and PATCHES.md, and re-run `tools/mapaudit` (it already knows
  the custom map).

---

## 3. Client side of new map areas

### 3a. CipSoft 15.11 client (Standard Client)

What the client ships (our `client/assets`, checked locally):
- `map-<sha256>.dat` (182 KB): the index of the map pictures.
- `minimap-32-*/minimap-64-*.bmp.lzma` (185 files), `satellite-16/32/64-*.bmp.lzma` (677 files) and
  `subarea-*.bmp.lzma`: the pictures, floors **00-07 only**. The grid covers about x 31872-34431, y 30976-33023
  (16 x 32-square steps per file, from the file names).
- `staticmapdata-<sha>.dat` (house previews) and `staticdata-<sha>.dat` (house metadata; creatures and bosses).
- The minimap pictures are not listed in `catalog-content.json`. The catalog lists `map`, `staticdata`,
  `staticmapdata`, `appearances`, `proficiencies` and 4,745 sprite sheets.

What the player sees:

| View | Source | New area over CipSoft ocean | New underground area |
|---|---|---|---|
| In-game minimap | **Automap of what the player has seen**, stored as `Minimap_Color_x_y_z.png` + `Minimap_WaypointCost_*.png` in **`client/minimap/`** (portable folder, not shared with a real-Tibia install; 68 files there from today's test) **[verified]** | Black fog until explored, then drawn correctly (colours come from each appearance's `automap` colour) | Same |
| Cyclopedia Map, floors 0-7 | Shipped static pictures: tibia.com says there's "no black fog on the surface layer ... and on all map layers above"; Surface View = satellite, Map View = minimap colours (https://www.tibia.com/gameguides/?subtopic=manual&section=interface) | **Shows CipSoft's ocean** (and any CipSoft area our map lacks) until regenerated **[likely; test whether explored data is drawn over it]** | n/a |
| Cyclopedia Map, floors 8-15 | "Floors below the surface will always be displayed in the Map View": the automap | n/a | Shown as explored |
| Cyclopedia Houses | staticdata + staticmapdata | New houses have no preview or metadata until exported | |
| Cyclopedia area names / discovery % | subarea files and map data | No names for our areas | |

Notes:
- A 2022 OTLand FAQ said "Cyclopedia still shows the official real map ... no tool to change it yet"
  (https://otland.net/threads/faq-your-first-13-10-tfs-master-ot-explained.279066/). **That changed in May 2026.**
- **Regenerating the files:** RME v4.0 "Export Cyclopedia Minimap/Satellite" + "Export Static House Data"
  (https://github.com/opentibiabr/remeres-map-editor/blob/main/docs/static-data.md):
  - writes `map-<sha256>.dat`, MINIMAP/SATELLITE chunks at 1/64, 1/32 and 1/16 scale for floors 0-7, `staticdata` and
    `staticmapdata`, and updates `catalog-content.json`;
  - merges with CipSoft's templates where they still match and generates fresh data for custom areas;
  - makes timestamped backups under `bkps/export-*` and has a restore menu item;
  - the docs say "Validate changes on a real CIP client" and give reference house IDs to test.
- Bonus: this also fixes the Cyclopedia wherever the OTServBR map differs from CipSoft's 15.11 world. Today players
  see CipSoft's 15.11 surface even where our map is older or different.
- **Hash checks:**
  - **[verified]** The 15.11 client does not check `catalog-content.json` against CipSoft's manifest. Our repo copy has
    LF line endings (934,281 bytes) while `client/assets.json` records 972,263 bytes / sha256 `c62d75...` (CRLF).
    The client loaded it and ran on 2026-10-04. `package.json`/`assets.json` are CipSoft-launcher manifests, and we
    ship no launcher.
  - **[unverified]** Whether the client checks that each hash-named file's name matches its content. RME names files
    by their real sha256 anyway ("the hash in every hash-named data filename must match the file content").
  - **[verified]** Login packet: 13.34+ clients send an "asset hash identifier" (the contents of
    `assets.json.sha256`). Canary only logs it at trace level (`protocolgame.cpp` 839-840), so modified assets are
    never refused. We could later use it to warn about outdated client assets (OTClient sends it too since PR #1698,
    2026-04-29).
- **Shipping a pre-explored minimap:** some OTs ship a Tibia-format `minimap/` folder with their CipSoft-based client.
  An OTLand guide loads "Ezodus 13.20/minimap" and Gunzodus's
  (https://otland.net/threads/guide-otcv8-tibia-13-minimap-loader-easy-load-minimap-from-tibiamaps-io-or-gunzodus.286977/).
  - We could generate `Minimap_Color_*` and `Minimap_WaypointCost_*` PNGs (256x256 px, CipSoft palette; format at
    https://tibiamaps.io/guides/minimap-file-format; MIT helper https://github.com/tibiamaps/tibia-minimap-png) and
    map markers (`minimapmarkers.bin`) for our areas.
  - `deploy/build-bundle.ps1` currently strips `client/minimap` from the zip (personal data), so a generated folder
    would be added at build time.
  - Design question: a full map spoils hidden areas. Ship towns and surface only, or nothing.
- **Placement advice:** put new areas inside the real map's bounds (unused ocean, or floors 8-15). The Cyclopedia data
  and possibly the automap assume that range **[unverified for outside coordinates]**. OTServBR's island at ~1000,1000
  is outside it.
- RubinOT (installed here) ships CipSoft-format minimap tiles of which 61 of 195 differ from our 15.11 files, plus
  10 new tiles. They run 15.20, so this may be CipSoft's own 15.11→15.20 map changes. **Inconclusive.** Their
  `appearances` files aren't plain protobuf (packed or encrypted).

### 3b. OTClient 4.x / Redemption (Lunaris Client)

- The minimap is `/minimap.otmm` (or `/minimap_<ver>.otcm`), loaded at game start and saved at game end
  (`modules/game_minimap/minimap.lua`). It is per write directory
  (`%APPDATA%\lunarisot\lunarisclient\lunarisclient\`), not per server.
- Like CipSoft's minimap, it fills in as the player explores. There's no Cyclopedia static map, so nothing goes stale.
- **A full minimap can be generated:**
  - easiest: **RME Export Minimap → ".otmm (Client Minimap)"** (whole map, one floor or a selected area);
  - OTClient's own `g_map.loadOtbm` + `g_minimap.saveOtmm` exists only in `FRAMEWORK_EDITOR` builds and needs
    `items.otb` (`src/client/mapio.cpp`), so it doesn't fit Canary's client-id maps without a patch;
  - `g_minimap.loadImage()` can import Tibia-format PNGs.
- A pre-made `minimap.otmm` placed in the client's `data/` is read when the player has none of their own (classic
  method: https://skalski.pro/2020/06/05/otclient-generate-full-minimap-for-your-server/). The player's own explored
  copy then lives in the write dir.

---

## 4. Custom sprites, items and outfits

### 4a. Tools for 13+/15.x protobuf assets

| Tool | 15.11? | Add new objects/sprites? | Notes |
|---|---|---|---|
| **Arch-Mina/Assets-Editor** (https://github.com/Arch-Mina/Assets-Editor) | "Tibia 12+" (+10.98 legacy); OTLand users use it with 13.x Canary clients | Yes: create/copy/delete objects, new sprite sheets, import OBD, bulk import, Lua, export to legacy dat/spr | Last release **2.0.0, 2023-11-09** (`AssetsEditor.7z` 3,100,040 bytes, .NET 8). Main branch active to 2026-07-11 (duplicate-catalog fix #91, legacy export CLI #90) and needs **.NET 10 + build**. **No licence file** (all rights reserved: use, don't redistribute). Reported issues: crashes adding outfits, items only addable at the end of the list (https://otland.net/threads/add-new-sprites-tibia-13-32.288181/). |
| beats-dh/Beats-Assets-Editor (Rust/Tauri) | "Tibia 15.x" | Yes (create, duplicate, import sprites) | **CC BY-NC-SA 4.0**, no releases (build with npm/tauri). Avoid for a commercial server. |
| opentibiabr/Canary-monster-editor | 12.90+ | Edits `staticdata` (creature and boss list for Bestiary, Bosstiary, Prey) | GPL-3.0. Only needed if custom creatures must appear in the Bestiary. |
| Object Builder / ItemEditor | dat/spr only (downgraded-asset projects are on hold) | n/a | Avoid |

### 4b. What breaks or must be kept in step when adding objects or sprites

1. **The server's `server/data/items/appearances.dat` must be the same file as the clients'.** Canary builds its item
   types from it (`Items::loadFromProtobuf`). `items.xml` can't define an id that isn't in it (`parseItemNode`
   returns early for unknown ids ≥ 100, `items.cpp` 330-338). The server sending an id the client doesn't know will
   break that client.
2. **Both clients get the same files.** `deploy/ltc/build-ltc.ps1` (lines 313-317) already copies `client/assets` into
   the Lunaris Client's `data/things/1511`, so one modified asset set serves both. Existing installs must update:
   the Lunaris Client self-updates, but the Standard Client has no updater (a new zip).
3. **catalog-content.json:** new sprite sheets need entries (type sprite, `firstspriteid`/`lastspriteid`, sprite type).
   Use hash-named files. Optionally refresh `assets.json(.sha256)` so the login asset identifier changes.
4. **Id ranges:** 15.11 already uses sprite ids up to **279,764** and object ids up to **51,950** (outfits up to
   1,875) **[verified locally]**. The old Assets Editor habit of putting custom sprites "at 250k+" now **collides**.
   Pick much higher ranges and keep clear of future CipSoft growth.
5. **Market and Cyclopedia** come from appearance flags (`market` category/trade_as/show_as, `npcsaledata`,
   `cyclopediaitem`) and the appearance `name`. New objects need these if they should be tradeable or listed.
6. **Upgrading to 15.2x later** means re-applying every custom object onto CipSoft's new appearances. Keep the
   additions as a reproducible patch (script or Assets Editor Lua), not hand edits.
7. RME, `tools/itemicons` and `tools/creatureimages` read `client/assets`, so they pick up new objects automatically.

### 4c. Does CipSoft's 15.11 client accept modified assets? How do the big 13+ OTs do it?

- **Yes, with care [likely]:**
  - OTLand threads report Assets Editor custom sprites working in the 13.x client with Canary.
  - **Gunzodus** offers CipSoft's 15.30 client (Windows zip, macOS dmg; "the Tibia Client, created and copyrighted by
    CipSoft GmbH") next to its own GunzOTC and a launcher that auto-updates both
    (https://www.gunzodus.net/custom/download_client). Its store sells custom outfits ("Terrorist",
    "Counter-Terrorist") and custom house items, so their CipSoft-client package must carry modified assets.
  - Our own evidence: the client tolerates a modified catalog (3a).
- **RubinOT:** own client (RTC, OTClient family) with its assets in CipSoft's catalog format but packed or encrypted.
  **Aurera:** nothing found.
- **OTClient 4.x needs:** the same protobuf set (catalog + appearances + sheets) in `data/things/<ver>/`, or legacy
  dat/spr. Nothing else. Licence: MIT; the `game_wheel` module has a separate EULA, as already noted in
  LAUNCH-PLAN.md.
- **Legal:**
  - CipSoft's sprites and client are CipSoft's copyright. We already distribute their client; editing its asset files
    goes one step further.
  - New art we make or commission is ours (keep its source files and AI terms).
  - Don't redistribute Assets Editor (no licence) or RME (EULA); local use is fine.

---

## 5. "Custom items" without new sprites

Options:
- **(A) Repurpose an existing object id** (unused or unobtainable on OTServBR) with a new name, description and
  attributes in `items.xml` or Lua. No client change at all.
- **(B) Per-item attributes** on an existing base item (Canary's name, article, plural name, description, armor,
  attack and similar attributes, plus custom attributes and Lua `onEquip` for extra stats).
- **(C) New appearance objects that reuse existing sprite ids, with our own `name`.** Cleanest result, but it is a
  client asset change (section 4b).

Where each name or text comes from in the 15.11 client and OTClient:

| Place | Source | With (A)/(B) players see |
|---|---|---|
| Look ("You see ...") | Server text | **Our name** |
| Inspect window (13+) and the Cyclopedia item **detail** panel | Server: 0x76 sends `item->getName()` + description lines (`protocolgame.cpp` 2322-2352) | **Our name and stats** |
| NPC trade window | Server sends name, weight, prices per item (`AddShopItem`, 9252-9276; a custom per-shop name is supported) | **Our name** |
| Loot message text, loot tracker/analyser | Server text; 0xCF sends `lootedItem->getName()` (5422-5444) | **Our name** |
| Store | Server-defined offers | **Our name** |
| **Market** (browse list, names, categories) | **Client appearances** (`market` flag + `name`); offers are keyed by id only | **CipSoft's name.** Variants sharing an id are indistinguishable. Pick objects with no market flag. |
| **Cyclopedia Items list** (names, categories, "sold by NPC" info) | **Client appearances** (`name`, `market`, `npcsaledata`: CipSoft's NPC names and prices) | **CipSoft's name and prices** (only for listed objects) |
| Tooltips and lists the client fills itself (action bar, quick-loot categories) | Client appearances **[unverified per screen]** | Probably CipSoft's name |

- Canary's changelog mentions fixing "cyclopedia and market items description" and name registration from
  appearances. The server already overrides what it can.
- **Rule of thumb for (A):** choose a base object with **no market flag and no Cyclopedia entry**, and you'll see our
  name everywhere players normally look.

---

## 6. Website images of custom areas

| Method | Look | Effort | Notes |
|---|---|---|---|
| **In-game screenshots, Lunaris Client** (screenshots go to its write dir) or the Standard Client (`client/screenshots`) | Best "real Tibia" feel: creatures, lights, effects | Low | GM character in ghost mode, full light, hide the UI. Scale up 2x/3x nearest-neighbour for crisp pixels on the site. |
| **RME View > Take Screenshot** | Clean editor render of the visible view; lights optional | Low | Only what fits the view (stitch for bigger areas). Good for "area overview" pictures before the area is live. |
| RME Export Minimap (PNG, selected area, up to 4096 px) | Minimap colours | Low | "Where is it" location maps, not hero images |
| RME Cyclopedia satellite | ≤ 2 px per square | n/a | Too small |
| **Own Go renderer `maprender`** (`tools/mapaudit` OTBM reader + `tools/itemicons` sprite-sheet decoder) | 32 px per square, exact client sprites, reproducible, scriptable per area | Medium (draw order, elevation and displacement, multi-square sprites, ground patterns) | Best for consistent, high-res renders and a zoomable map. Output 256 px tiles for Leaflet. |
| gesior/otclient_mapgen (otbm → Leaflet PNG tiles) | Good | n/a | Legacy dat/spr + items.otb only; no 13+ fork found. Avoid. |
| tibiamaps/tibia-map viewer (MIT, https://github.com/tibiamaps/tibia-map) | Leaflet viewer pattern | Low-Medium | Reuse the idea or code with our own tiles; Leaflet from cdnjs |

**Recommended pipeline:**
1. Hero shots: Lunaris Client screenshots.
2. Area overviews: RME screenshots now, our Go `maprender` later. A box of squares on a floor is rendered to PNG with
   the client's own sprites and written as WebP/PNG plus 256 px tiles for an optional Leaflet "area map".
3. Small location map: RME minimap export.
4. Follow the existing page rules: page-check at 1280 and 375 px, no badges over pictures.

---

## 7. AI pixel art for Tibia-style sprites (verdict)

- Tools such as PixelLab (https://www.pixellab.ai/: 16-512 px grids, 4/8-direction rotation, skeleton animation,
  Aseprite plugin), Retro Diffusion and SpriteCook (installed here but needs authorisation) are good enough for
  **concepts and simple 32x32 objects** (decorations, a gem, a scroll) **after manual clean-up** to Tibia's palette,
  light direction and outline style.
- **Not realistic for outfits or creatures.** Tibia needs 4 directions x idle/walk frames, addon layers, mounts, and
  the colour-template mask (head/body/legs/feet). AI can't produce valid masks or consistent frames.
- Plan on a pixel artist in Aseprite for any new outfit. Reuse and recombine CipSoft's existing sprites first.

---

## Recommended toolchain

### Download (each needs the owner's OK; put tools in git-ignored `tools/`)

| # | What | URL | Size | Licence | When |
|---|---|---|---|---|---|
| 1 | **Canary's Map Editor (RME) v4.0, Windows** | https://github.com/opentibiabr/remeres-map-editor/releases/download/v4.0/canary-map-editor-v4.0-windows.zip | 130,211,626 bytes (~124 MiB), 2026-06-12 | Freeware EULA (`LICENSE.rtf`); local use only | Now |
| 2 | Arch-Mina Assets Editor 2.0.0 (or build main with .NET 10) | https://github.com/Arch-Mina/Assets-Editor/releases/tag/2.0.0 | 3,100,040 bytes, 2023-11-09 (+ .NET 8 Desktop Runtime from Microsoft) | No licence (use only) | Only if we decide on custom objects or sprites (phase 2) |
| 3 | Canary Monster Editor | https://github.com/opentibiabr/Canary-monster-editor | small | GPL-3.0 | Only for custom Bestiary entries |
| (none) | Map reader, sprite decoder | already in repo: `tools/mapaudit`, `tools/itemicons`, `tools/creatureimages` | n/a | ours | Base for `maprender` |
| (none) | Leaflet (if we do a zoomable map) | cdnjs | n/a | BSD-2 | Optional |

### Avoid
- OTAcademy RME and upstream hampusborgos RME (no Canary/15.x id model).
- gesior/otclient_mapgen (legacy assets).
- Beats-Assets-Editor (NC licence).
- The JS/Go otbm libraries for writing (OTBM ≤ v3).
- OTClient `loadOtbm` for minimaps (editor build + items.otb).
- **Houses in custom maps.**
- Editing new areas into the 185 MB main otbm (huge diffs; lost on every upstream map refresh).
- Custom sprite ids "at 250k+" (collides with 15.11's 279,764).
- Saving the main map in RME without diffing spawn times (#126).

### Risks to Standard Client compatibility
- **New areas in `world/custom`: no client risk.** The minimap fills in by exploring. Only the Cyclopedia surface
  shows CipSoft's picture until regenerated.
- **Cyclopedia export:** changes `client/assets` (new hash-named map, minimap, satellite and static files plus the
  catalog).
  - Test on the real 15.11 client, confirm houses still show, and keep the RME backup and git as rollback.
  - The Lunaris Client gets the same files (harmless).
  - Players need the new client zip to see the new Cyclopedia; old zips keep working.
- **Custom objects or sprites:** the highest risk.
  - Server, Standard Client and Lunaris Client must change together. A player on an old Standard Client could
    disconnect or crash when shown a new id.
  - The Standard Client has no auto-updater, so plan a version check (the asset hash identifier is already sent at
    login; Canary ignores it today) or a "please update" message.
  - Re-apply on every CipSoft version bump.
- Keep the protocol at 15.11. Nothing here needs engine or client C++ except the optional custom-house fix (D65:
  only if truly needed).

### Set-up order
1. **Owner OK → download RME v4.0** (row 1), unzip to `tools\rme-4.0\`.
   - Point it at `client\assets` (15.11.c9d1cf) and at `server\data-otservbr-global` for monsters and NPCs.
   - Set the screenshot folder.
2. **Scout locations:** open `otservbr.otbm` read-only, and check candidate boxes with
   `tools\mapaudit` `BOX=`/`DUMPBOX=`. Keep inside x ~31872-34431, y ~30976-33023 or underground.
3. **Build each area as its own file:**
   - `world\custom\lunaris-<area>.otbm` + `-monster.xml`/`-npc.xml`/`-zones.xml`, with the file names set in Map
     Properties;
   - include seam tiles; no houses (houses go in the main map);
   - for context while mapping, open the main map in another tab, or Import Map into a scratch copy.
4. **Enable the mechanism:**
   - prefix OTServBR's `otservbr-custom*` files with `#` (or remove them);
   - set `toggleMapCustom = true` in config.lua, `install.sh` and a PATCHES.md row;
   - keep `tibiaot_map_fixes.lua`;
   - run mapaudit; test with both clients.
5. **Images:** Lunaris Client screenshots plus RME screenshots for the website. Later write the Go `maprender` (plus an
   optional Leaflet area map).
6. **Before launch, Cyclopedia refresh:**
   - in a scratch copy of the main map, Import Map every custom file at offset 0;
   - run Export Cyclopedia Minimap/Satellite and Export Static House Data into a scratch folder;
   - copy into `client\assets`, test the 15.11 client (map, houses), rebuild both client packages.
7. **Lunaris Client minimap (optional):** RME Export Minimap → `.otmm`, chosen floors or areas only (spoilers),
   shipped in `data/`.
8. **Custom items:**
   - Phase A: server-side only (non-marketable base objects, attributes, Lua).
   - Phase B (later, owner decision): new appearance objects reusing sprites, then new art. Use Assets Editor with
     high id ranges and a reproducible patch, shipped to server + both clients with an update check.
