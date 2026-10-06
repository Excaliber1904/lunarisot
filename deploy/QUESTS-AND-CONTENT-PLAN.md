# Quests and Custom Content Plan

Research and planning chat, 2026-10-04 ("Tibia quests research and planning"). **No game changes were made in this
chat.** This file is the plan later chats follow for two linked goals:

- **Track A, the full real-Tibia experience:** every real Tibia quest that belongs to our version (client 15.11)
  works, accurately and stably, and is tracked in one register.
- **Track B, LunarisOT exclusive content:** custom quests and map areas that look, read and play like real Tibia, are
  safe for the economy and the server, and become a selling point on the website (with pictures).

Owner's key considerations for both: **stability, accuracy, quality, player immersion and Tibia identity.**

How to use it: every quest or content chat reads this file first, then the quest register
(`deploy/quests/QUEST-REGISTER.md`), then the research files it needs (`deploy/content-research/`, index in
section 14). **The chats, their order, efforts and ready prompts: `deploy/quest-chats/README.md` (the board).** Decisions are D-QC1..D-QC28 (section 13); until the owner confirms them, they are recommendations.

---

## 1. The Goal in One Paragraph

Players should find **complete real Tibia 15.11**: every quest they know from the real game works the way TibiaWiki
describes it, with the same NPC conversations, Quest Log, rewards and access. On top of that, LunarisOT adds a few
**exclusive** pieces that feel as if CipSoft had made them: a moon-themed questline that continues canon lore, new
areas built with the client's own graphics, bosses with real mechanics, and earned-only cosmetics. The big servers we
model ourselves on (RubinOT, Aurera, Gunzodus) lead with complete real content and show custom content as the extra
on top; we do the same.

---

## 2. What the Research Found

Full reports in `deploy/content-research/` (section 14). The short version:

### 2.1 Real quests (Track A)

- **358 real quests exist up to 15.11** (TibiaWiki, 373 quest infoboxes checked; 15.11 = builds of 5 Aug to
  14 Oct 2025). By type: 50 main, 44 access, 53 outfit/addon, 136 mini/side (28 Tibia Tales), 21 Rookgaard/Dawnport,
  14 seasonal/world events, 15 world changes, 24 mini world changes, 1 achievement-only. 132 have a Quest Log entry in
  real Tibia. Ten newer quests (Newhaven, Targuna, Shards of a Broken Moon, Make Believe...) are **not** ours.
- **Changed after 15.11, so build OUR version:** The Way of the Monk's 6th shrine stays on the Thais Peninsula (it
  moved to Targuna in 15.24); Jack to the Future opened to Monks only in 15.12; Soul War, Rotten Blood and Primal
  Ordeal got harder variants after 15.11.
- **Our datapack:** 54 Quest Log quests (462 missions), 115 quest script folders, 2,335 scripts, grouped into 119
  quest units plus 57 small chest/addon ones. First guess: 86 look complete (no red flag, not playtested), 22
  partial, 2 broken, 5 stubs. Only two quests have an end-to-end test (An Ancient Feud, Ravenous Madness).
- **Strongest problems found:**
  - Kilmaresh: Saideh's part is missing; 16 action/unique ids exist on no map item.
  - The Deeplings world change is broken (audit Q1-020 open; boss teleports on no map item).
  - Heart of Destruction: the final lever spawns "Spark of Destruction2", a creature that does not exist.
  - In Service of Yalahar: the 4th reward chest is missing (Q2-027).
  - **32 big quests have no Quest Log entry** (Ferumbras' Ascension, Heart of Destruction, Soul War, Feaster of
    Souls, Rotten Blood, Kilmaresh, Hero of Rathleton...), and 22 mission states would show "nil" in the client.
  - Stubs (boss levers only): Rotten Blood, Adventures of Galthen, No Rest for the Wicked, Too Hot to Handle, Marapur.
  - Missing outright: 20 Years a Cook, Shadows of Yalahar, Twenty Miles Beneath the Sea,
    Scatterbrained Sorcerer, Top of the City, Glooth Bandits, Within the Tides, The Isle of Evil (storage table empty);
    The Cradle of Monsters stops after mission 1. (Bakragore's Final Taint stays out on purpose, D38.)
  - Rewards nobody can earn today because their quest is missing: Citizen of Issavi, Royal Bounacean Advisor, Draccoon
    Herald, Rootwalker and Illuminator outfits; Giant Beaver, Gloom Maw, Glooth Glider, Shellodon, Mystic Jaguar and
    other mounts.
  - The Way of the Monk (the Monk is a whole vocation): Canary issue #4057 says 3 of 10 shrines are unreachable and 2
    are on wrong floors; the Inquisition has no Monk prize (#4091). To verify on our map.
  - 382 map objects carry an action/unique id nothing handles (178 near quest scripts: Soul War 71, Secret Library 36,
    Beregar 17...), 87 action ids + 20 unique ids are registered in scripts but exist on no map item.
  - The old audit's 10 open quest items (MAP-003, Q2-027, Q1-030, Q1-020, Q2-006/MAP-016, Q1-016, Q1-024, Q3-021,
    NPC-016, MON-021) were never put in the tracker (now they are, see LAUNCH-PLAN).
  - **Our marketing promises more than we have yet:** the landing page's pillar says "Quests, NPCs and bosses work as
    in the real game", and the announcement texts for Tue 3 Nov say the same (`deploy/marketing/discord/01`,
    `news/01`); the tracker's changelog row is titled "every quest works". Not true yet (D-QC16).
- **Clean results:** none of 339 Canary logs shows a quest warning or Lua error; no upstream Canary quest fix for 15.11
  is missing (Canary has no release newer than v3.6.1, and main has no quest work we lack).
- **Missing real map areas** (CipSoft's 15.11 minimap vs our map): Temple of Light (0% present), Norcferatu Fortress
  (7%, plus its dungeons; the Bloody Tusks area of 15.10), Blue Valley (67%; the Monk homeland, floor 6 missing),
  floor-6 parts of Upper Roshamuul and Nargor, and about 20 underground spots where CipSoft has NPCs and we have no
  tile (The Cube, Grotto of the Lost, Temporal Tides, Book World...).
- **Missing NPCs:** of 1,164 NPCs in the client's own map data, 206 have no spawn and 177 of those no script: the whole
  village of Bounac (21), Feyrist's Dream Labyrinth (13), Rascacoon (9), Candia (8), Marapur's Silvertides and
  Moonfall (all 11), Book World and Azzilon (14)... Whole 2020-2025 area packs are missing with their quests.
- **Sources to fix them:** Crystal Server (GPL-2.0, same family as Canary) has better versions of Blood Brothers, The
  Isle of Evil, Shadows of Yalahar and The New Frontier, partial fixes for about 15 more, and a newer, bigger real map
  (193 MB, March 2026). A reference copy is in `reference/crystalserver/` (see section 6.5).
- **Crystal's 15.11 map vs ours** (its `appearances.dat` is byte-identical to ours; 99.5% of shared tiles match): it
  adds **Norcferatu Fortress with its dungeons and parts of Vengoth** (about 21,300 walkable tiles) and the **Book
  World inkborn hunts** under Port Hope/Meriana (about 11,100); its later `summer-update-2025.otbm` (15.11 ids) adds an
  Edron inkborn hunt and small Liberty Bay and Carlin underground parts. It does **not** have the Temple of Light, a
  better Blue Valley or the missing underground NPC spots. Bounac, the Dream Labyrinth, Rascacoon, Candia, Marapur and
  Azzilon are complete on the map: their gaps are NPCs, not tiles.
- **Spawn gaps we can close fast:** 13 creature types we have (files and tiles) but never spawn, among them the
  Oskayaat werecreatures (about 340 spawns in Crystal), Bulltaurs (392, the 20 Years a Cook area) and Iks Yapunac
  (307). Crystal also has Lua for 12 Bounac NPCs and the 24 Norcferatu and inkborn creatures we lack.

### 2.2 Map, client and tools

- **Map editor:** Canary's own Remere's Map Editor v4.0 (opentibiabr, June 2026) reads our 15.11 assets and saved
  our main map itself. Windows zip 130 MB, freeware licence (local use only). Not downloaded yet (D-QC4).
- **New areas without touching the main map:** Canary loads up to 50 extra `.otbm` files from `world/custom/` when
  `toggleMapCustom = true`, each with its own monster/NPC/zone XML. Tiles in them replace the main map's tiles whole.
  **Houses do not work in custom maps.** Today the switch is off because OTServBR's own add-on island (a trading
  island, an "Event Room", a casino NPC in Thais) would come back: disable those files with a `#` prefix first.
- **Our login guard** (`tibiaot_map_fixes.lua`) sends non-staff players found at x < 5000 and y < 5000 to their temple:
  custom areas must sit inside the real world's coordinates (around x 31000-34500, y 30700-34000), never near 1000,1000.
- **Free space:** inside the real world there is no 150x150 block free on every floor (the sea has dungeons under it).
  Best sites: **E7**, a new island just south of Liberty Bay (32104,33040 - 32303,33239, room to grow, the sea
  continues naturally), with **G12** free underneath for caves; **E8** north of Svargrond (frost theme); **T2**, a
  surface-only island between Carlin and Okolnir; underground pockets G9-G12. Small pockets near most towns for
  crypts and extensions. Avoid Marapur's and the Temple of Light's coordinates (real content we lack).
- **Standard Client:** its minimap fills in as players explore, so new areas need no client change. Its **Cyclopedia
  map** shows CipSoft's pictures (an island over ocean shows as ocean) until we regenerate them with the map editor's
  "Export Cyclopedia Minimap/Satellite" (it writes new files and the catalog, keeps backups). The client does not check
  the catalog against CipSoft's. The Lunaris Client can ship a full minimap file (`minimap.otmm`).
- **New creatures:** the Bestiary and Bosstiary send only race ids and the client looks names and looks up in its own
  data, so a **brand-new race id shows blank** in the Standard Client. New creatures = existing looks with new names
  and stats, without new Bestiary/Bosstiary entries (D-QC7).
- **Custom items without new art:** an existing object with our own name, description and attributes shows our name
  on look, in Inspect, NPC trade, loot messages and the store; the **Market and the Cyclopedia item list show
  CipSoft's name**, so use base objects that are not on the Market.
- **New sprites/outfits** are possible (Gunzodus sells custom outfits on CipSoft's client) but mean shipping modified
  assets to the server and both clients, a pixel artist for outfits (AI is not good enough for 4-direction outfits),
  and an update path for the Standard Client. Not before launch (D-QC6).
- **Titles** are a hard-coded list in Canary's C++: a new title needs one small engine diff (D-QC10). Achievements can
  be added in Lua and show in both clients.

### 2.3 What players want and what competitors do

- Competitors lead with real content; custom content comes second: RubinOT (castle siege, linked task rooms, yearly
  event bosses with lore pages, a cosmetics-only "Custom" wiki), Aurera ("Map Extensions" per city shown as GIFs, a
  Christmas boss island), Gunzodus (custom city Asylum, no-bot dungeons, custom stat items), Kingsvale (an English
  15.30 newcomer with a custom "Valhalla" and level-800 items).
- Players want exploration, short team quests with a story, solo story quests, fresh hunts at crowded levels, and
  earned exclusive cosmetics; they hate pay-to-win, custom gear above real best-in-slot (it kills real hunts), names
  borrowed from other franchises, bugs at launch, and wipes.
- Best page patterns: RubinOT's event page (requirement strip, short lore, boss card, loot by rarity, mission grid),
  Aurera's before/after GIFs, Gunzodus's numbered maps, one screenshot per quest step, level badge in the title.

### 2.4 Lore (Tibia identity)

- In canon the sky has **two suns** (Fafnar and Suon); Genesis never mentions a moon. The only moon goddess is
  **Amati**, the nagas' belief (Marapur, Moonfall). So any moon myth must be one culture's belief, never world
  creation.
- The werecurse has fixed rules: bite or scratch, first change at full moon, gradual loss of control, purple nightshade
  cures early cases, silver weakens, **a sun artefact counters a moon curse**, werelions control it ("the Gift").
- **The canon full moon is the 12th-15th of each month (Feroxa on the 13th)** - our Full Moon events already match,
  and **our launch day, Sat 12 Dec, is a full moon day**.
- CipSoft's July 2026 update (15.30, not in our client) breaks the moon (moon shards fall on Marapur and Thalassara,
  moonsilver). Our stories must not explain the break, must not use moonsilver, and stay away from Oskayaat/Amati.
- Best open canon hooks: Drefia's two moon-phase books that exist only as titles; the unexplained purpose of the
  Drefia-werehyaena pact; the silent fourth Dark Stone Totem on the Fields of Glory; the lost Chelabdil elves north-west
  of Carlin; the ancients' rituals waiting for a star alignment; the Fae's moon rites. Never resolve: the curse's origin,
  the Moonshadow Temple's builders, Variphor, 469, Excalibug.

### 2.5 Economy (why custom rewards must be careful)

- Experience is 12-80 times real Tibia but loot is 1x: **gold per hour matches real Tibia, gold per level is 8-64 times
  lower** (a level-400 player has earned about 19M gold of NPC loot, real Tibia about 265M). Fixed rewards (quest gold,
  sellable items) are therefore worth far more here.
- Rough hunting time to level: 100 in about 2 h, 200 in about 9 h, 300 in about 26 h, 400 in about 52 h, 500 in about
  94 h (estimate). Players will reach our custom content's levels in days, not weeks.
- Guardrails in section 8.

---

## 3. Principles Every Chat Follows

1. **Real first, then ours.** A broken real quest beats a new custom one in priority. Custom content never replaces,
   blocks or outclasses real content.
2. **Truth before code.** For real quests, TibiaWiki (spoiler pages, transcripts), CipSoft's own data in our client
   and TibiaMaps define what is right; outside code (Crystal, Canary PRs) is a lead to port and verify, never to paste.
3. **Canon-safe.** Custom stories use real places, races and named NPCs, follow the lore rules (section 7), and
   present new lore as belief or guesswork. Nothing borrowed from other games or films.
4. **Stability.** Lua/datapack first; C++ only under D65 (small diff, test, rollback). New areas live in their own map
   files; the main `.otbm` is never edited by hand. Every change has a PATCHES.md row and a test; one quest per commit.
5. **Feels like Tibia.** NPCs talk like CipSoft NPCs, the Quest Log reads like CipSoft's, every action gives feedback,
   no modern words, no "LunarisOT" in NPC speech.
6. **Fair and safe economy.** Earned-only cosmetics, titles and achievements first; gear never above the real
   ceiling for its level; gold once per account and capped (section 8).
7. **Optional-PvP and teams.** No player can block another's progress; team parts share credit and loot; solo story
   where the story is personal.
8. **Tracked.** Every quest's state lives in the register; anything not fixed on the spot goes into LAUNCH-PLAN.md.
9. **Honest marketing.** We only advertise what is built and tested.

---

## 4. Track A: the Full Real-Tibia Experience

### 4.1 The quest register

`deploy/quests/QUEST-REGISTER.md` holds **one row per real quest (358)** with: tier, status, evidence, blockers,
external source, rewards at stake, next action and effort. Statuses:

| Status | Meaning |
|---|---|
| VERIFIED | Passed an end-to-end bot walkthrough test (and, for priority quests, a human playtest) |
| LIKELY OK | Complete in code, no red flag found, not yet walked through |
| PARTIAL | Some missions, NPC parts, Quest Log states or rewards missing |
| BROKEN | A step cannot be done (missing creature, dead id, wrong storage...) |
| STUB | Only a boss lever, a chest or NPCs; no quest flow |
| MISSING | No trace in our datapack |
| OUT OF SCOPE | Removed from real Tibia, a seasonal event we don't run, or newer than 15.11 |

Every chat that touches a quest updates its row (status, test name, commit) in the same commit as the fix.

### 4.2 Tiers and what "done" means

- **P0, before the beta (Sat 14 Nov), 47 quests:** everything a new character meets in the first days (Rookgaard,
  Dawnport, the Isle of Destiny route, the Monk start: The Way of the Monk and Blue Valley); the quests that gate core
  systems for most players (both Djinn factions, Rashid, Friends and Traders, Killing in the Name of, the Postman, the
  Explorer Society, the Shattered Isles, the Barbarian Test); every BROKEN or STUB item in a popular quest (Kilmaresh,
  Heart of Destruction's finale, Yalahar's 4th chest, Roshamuul's stairs, Cults of Tibia); and a VERIFY pass of the
  endgame chains that already exist (Forgotten Knowledge, Heart of Destruction, Bigfoot's Burden and Dangerous Depths,
  The Dream Courts, Soul War, Feaster of Souls, Grave Danger, Ferumbras' Ascension, The Secret Library, Primal Ordeal,
  the Rotten Blood levers), because with our rates the first characters reach 250 within days of the launch.
  Imbuements are open on our server (D-QC21), so these quests gate only their bosses and areas here.
- **P1, before the launch (Sat 12 Dec), 81 quests:** the Hall of Fame's ten classic quests (Annihilator, Demon Oak,
  Pits of Inferno, Inquisition, In Service of Yalahar, Wrath of the Emperor, Children of the Revolution, The New
  Frontier, the Grand Postman, the Svargrond Arena), the classic NPC outfit and addon quests, mid-level access quests
  (Ape City, Beregar, Liquid Black, Ice Islands, White Raven, the Oramond and Zao chains, Blood Brothers) and the cheap
  high-value ports (A Pirate's Tail, Blood Brothers).
- **P2, the first months after the launch, 157 quests:** the missing classics, the Tibia Tales, the classic chest
  audit, and the missing 2020-2025 quests whose areas and bosses are already open.
- **P3, later, 73 quests:** world changes and mini world changes, obscure minis, quests that need big map imports,
  seasonal events (out of scope until scheduled, D-QC23).
**Definition of done for one quest:**
1. A truth sheet exists (what TibiaWiki says: missions, storages, Quest Log states, rewards, positions).
2. The static audit is clean (Quest Log states, storages, ids on the map, creatures exist, NPC keywords).
3. A bot walkthrough test passes every mission end to end (rewards, Quest Log, boss timers), and leaves the test
   character as it was (`bot_snapshot.php`).
4. NPC lines match the transcripts (N3 style); missing lines are written in CipSoft's voice and marked as ours.
5. PATCHES.md row (with credit if ported), register row updated, LAUNCH-PLAN updated for anything left.
6. For P0/P1 chains: listed in `deploy/QUESTS-PLAYTEST.md` for the beta testers.

### 4.3 Method per quest (port and verify)

1. **Truth first:** TibiaWiki `<Quest>/Spoiler` + NPC `/Transcripts` (MediaWiki API, plain Invoke-WebRequest),
   TibiaWiki BR as a second opinion, TibiaMaps `markers.json` for object positions (D-QC17), YouTube for tie-breaks.
   Write the acceptance list before looking at any code.
2. **Read our code**, then the external version if one exists (one Crystal PR per quest, at tag 4.1.7 where possible
   because its item ids match 15.11).
3. **Check every dependency on our side:** item ids exist in our `appearances.dat`/items.xml; positions, action and
   unique ids exist on OUR map (tools/mapaudit; Crystal's map differs); Lua functions exist in Canary v3.6.1
   (Crystal-only APIs such as `addDialogOptions` must be rewritten); storages go into `storages.lua` without clashes;
   anything needing C++ goes through D65 with a Lua workaround tried first.
4. **Rewrite into our structure** (N3 NPC files, our Quest Log catalog, `deploy/server-overrides/`).
5. **Test** as in 4.2, then record.

### 4.4 Tools to build first (the foundation chat)

| Tool | What it does | Base |
|---|---|---|
| `tools/quest-audit` | Static checker: Quest Log lint (nil states, placeholder text, values without text, storages never written), Quest Log coverage vs the register, dead action/unique ids both ways (script vs map), teleports to 0,0,0 without a handler, creature names in createMonster/BossLever/spawns/summons that don't exist, NPC spawn vs file both ways, storages only read or only written, event name clashes, known pitfalls (`and MsgContains(..) or MsgContains`) | The research harness (`deploy/content-research/tools/`: LuaJIT registration harness, mapaudit extension, PHP scans) |
| Start-up log gate | Fails a check run on map warnings, duplicate registrations or Lua errors | logs/canary-*.log |
| `deploy/tests/quest-regression.ps1` | Runs every quest test in turn (one per run.ps1 call, as the bot tests need) and prints a table | `npc-regression.ps1` |
| Quest truth sheets | `deploy/quests/truth/<quest>.md`, one per quest worked on | TibiaWiki API cache |
| `markers.json` check | Quest object positions from TibiaMaps vs our map | tools/mapaudit NEAR |

The audit tool must report 0 new problems before each beta build, like `storage-check.php`.

### 4.5 Missing real areas and NPC villages

Some quests cannot work until their area or NPCs exist: Bloody Tusks (Norcferatu Fortress), Between the Lines (Book
World), The Order of the Lion and Adventures of Galthen (Bounac's villagers), Within the Tides and Marapur's quests
(Silvertides and Moonfall NPCs), The Way of the Monk (Blue Valley's floor 6, shrine positions), Threatened Dreams'
Dream Labyrinth, Rascacoon, Candia.

What Crystal's map can supply (`deploy/content-research/I-crystal-map.md`, with side-by-side pictures in the
research work folder):

| Area | Crystal 4.1.7 | Plan |
|---|---|---|
| **Norcferatu Fortress + dungeons + Vengoth parts** (Bloody Tusks, 15.10) | 95-100% of CipSoft's land (ours 20-56%) | Cut into `world/custom/real-norcferatu.otbm` |
| **Book World inkborn hunts** (Between the Lines, 15.10) | complete (our floor 11 there is filler rock) | Cut into `world/custom/real-book-world.otbm` |
| Edron inkborn hunt, Liberty Bay and Carlin underground parts | in Crystal main's `summer-update-2025.otbm` (15.11 ids) | Check against TibiaWiki, then cut the same way |
| Temple of Light, Blue Valley's missing parts, the underground NPC spots | not in any Crystal map | Rebuild by hand from TibiaMaps' explored map (MIT) and TibiaWiki screenshots, or defer (P2/P3) |
| Bounac, Dream Labyrinth, Rascacoon, Candia, Marapur, Azzilon | map complete in both | NPC work only (step 3) |

Plan:
1. **Cut only what differs**, plus a 1-2 tile margin, so every seam falls on identical ground (tiles in a custom map
   replace ours but cannot delete ours). Before the cut: add the missing `items.xml` entries (stairs 50547, 50551,
   50555 have no floor change; Norcferatu needs 7 corpse and decoration entries), check the one unique id in the Book
   World area that our map also uses, and port the 24 Norcferatu and inkborn creatures from Crystal (verified against
   TibiaWiki). Neither area has house tiles. Check every square in-game with a GM.
2. **Spawn the 13 creature types we have but never spawn** (Oskayaat werecreatures, Bulltaurs, Iks Yapunac and others)
   from Crystal's spawn positions, checked against TibiaWiki's spawn maps; balance and Moon Hunts lists updated.
3. **NPC villages:** an N5 batch per area with CipSoft's own NPC positions and trades (client data), transcripts
   (TibiaWiki, s2ward) and Crystal's NPC files where they exist (12 for Bounac; none for the Dream Labyrinth, Candia,
   Rascacoon or Marapur, so those are written from transcripts), verified like N3. We also fix "Awarness Of The
   Emperor" (misspelt in our NPC placement).
4. **Never import** Crystal's own content: the `data-crystal` datapack and world, Newhaven, Targuna, its winter 2025
   map (newer item ids), its "Blue Valley" town entry.
5. After areas are added, run the map editor's Cyclopedia export so the Standard Client's map matches (D-QC15).

### 4.6 Batches and order

The register groups the work into **58 batches** of about 5-15 hours, one chat each, ordered by tier and keeping
quests that share files (same NPC, storage block, city NPC spec, monster XML) together. Hours are research guesses.

**Register totals (2026-10-04):**

| Status | P0 | P1 | P2 | P3 | Total |
|---|---:|---:|---:|---:|---:|
| VERIFIED | 0 | 0 | 0 | 0 | **0** |
| LIKELY OK | 29 | 65 | 122 | 14 | **230** |
| PARTIAL | 14 | 10 | 9 | 3 | **36** |
| BROKEN | 3 | 1 | 1 | 1 | **6** |
| STUB | 0 | 0 | 5 | 0 | **5** |
| MISSING | 1 | 5 | 20 | 40 | **66** |
| OUT-OF-SCOPE | 0 | 0 | 0 | 15 | **15** |
| **Total** | **47** | **81** | **157** | **73** | **358** |

Work guesses: **P0 about 184 h (18 batches), P1 about 209 h (16), P2 about 307 h (18), P3 about 98 h (6)**; about
232 h more of seasonal events and world changes we don't run is not counted. 64 of the LIKELY OK rows rest on a named
chest in `chest.lua` and 16 on a classic map chest nobody names: one automated chest audit (batch P2-K) settles most.

**P0 batches (before the beta), in order:**

| Batch | What | Hours | Notes |
|---|---|---:|---|
| P0-E | **Known-bug sweep first:** the 4 missing creature types (Spark of Destruction2 for Heart of Destruction, Slime Summon, Lizard Dragon Priest2, Death Reaper), the Quest Log lint over all 54 catalogs (22 "nil" states), Yalahar's 4th chest + demon teleports, Cults' placeholders, Elemental Spheres, Koshei | 10 | Unblocks the verify batches |
| P0-A1 | Rookgaard: all 18 quests and chests walked through; Bear Room lever and Goblin Temple ids that are on no map item; Rookie Guard gaps | 13 | With or after the game content chat's Isle of Destiny build |
| P0-A2 | Dawnport: whole-island walkthrough; the Menesto offline tutorial (no tile on our map: build or skip, D-QC24) | 8 | |
| P0-B | **The Monk path:** walk all 10 Way of the Monk shrines on our map (Canary #4057), shrine 6 at its 15.11 place, Blue Valley's missing third and floor 6 | 4+ | May need map work |
| P0-C1 | Both Djinn factions + Friends and Traders (Sweaty Cyclops, Mermaid Marina, Blessed Stake) | 11 | Main loot sink for every level |
| P0-C2 | Rashid, the Postman (a Hall of Fame classic), Killing in the Name of (boss rooms) | 12 | |
| P0-D | The Explorer Society, the Shattered Isles, the Barbarian Test | 9 | Nargor floor-6 gap to check |
| P0-F | **Kilmaresh repair** (Saideh's part, 16 dead hooks, Citizen of Issavi outfit) + Grave Danger | 16 | |
| P0-G | Roshamuul: the 36 ruined stairs without destinations (MAP-003), Upper Roshamuul floor 6 | 5 | Map work |
| P0-H1 | Bigfoot's Burden + Dangerous Depths walkthroughs (GM-raised bot) | 9 | Endgame verify |
| P0-H2 | Forgotten Knowledge + Heart of Destruction | 14 | Endgame verify |
| P0-J1 / J2 | Soul War; Feaster of Souls (Brain Head) | 11 + 11 | Endgame verify; entrance gates D-QC22 |
| P0-K | Ferumbras' Ascension (dead boss teleport ids, Quest Log) | 11 | Endgame verify |
| P0-L1 / L2 | The Secret Library (forcefield, unscripted objects); Cults of Tibia (Misguided amulet, Canary #3605) | 10 + 10 | |
| P0-M | Threatened Dreams + The Dream Courts | 15 | |
| P0-N | Primal Ordeal + Rotten Blood boss levers | 5 | Endgame verify |

The **critical path before the beta is about 110 h** (P0-E, A1, A2, B, C1, C2, D, F, G). The endgame verifies
(P0-H1..N, about 75 h) can run during the beta with GM-raised testers (D-L9) if time runs short.

**P1 (before the launch):** the Hall of Fame classics first (P1-A1 Demon chain: Annihilator, Demon Helmet, Demon Oak,
Demon Outfits; P1-A2 Pits of Inferno + Inquisition, incl. the missing Monk prize; P1-B1/B2 the Zao chain incl. the
Wyrdin fix; P1-C Svargrond incl. the Arena), then the classic NPC addon quests (P1-D, P1-E), then guild and regional
classics, Oramond/Rathleton, and the two cheap ports (P1-H Blood Brothers, P1-I A Pirate's Tail).

**P2 (first months):** the missing classics (Shadows of Yalahar and The Isle of Evil ports, Scatterbrained Sorcerer,
Kissing a Pig, Loose Ends, Repenters...), the Tibia Tales sweep, the classic chest audit, and the missing 2020-2025
quests whose areas are already open (Rotten Blood full, 20 Years a Cook, the Bounac pack, No Rest for the Wicked,
Between the Lines, Too Hot to Handle, The Cradle of Monsters, Podzilla, Within the Tides).

**P3 (later):** world changes and mini world changes (incl. the broken Deeplings change), obscure minis, the quests
that need big map imports (25 Years of Tibia, Bloody Tusks, The Cube), seasonal events (D-QC23).

Rules every batch follows: section 4.3; TibiaWiki's 15.11 revision where a quest changed later; one Bot Tester run per
quest (whole-quest where possible so rows can become VERIFIED); in-game text in our style; storage-check 0; PATCHES row
per change; leftovers into LAUNCH-PLAN.

### 4.7 Already in motion

The game content chat (`deploy/GAME-CONTENT-CHAT-PROMPT.md`) is building Ravenous Madness now, then Isle of Destiny /
Child of Destiny, Goblin Merchant, Venore Daily Tasks and The Curse Spreads (designs in `deploy/quests/`, about 27-33 h
in total, 102 decisions awaiting the owner). Track A batches never duplicate these; they start on other quests and
avoid the files those five touch (storages block 44001-44061, `door_quest.lua`, `otservbr-monster.xml`, Venore's N3
spec) until that chat commits.

---

## 5. Track B: LunarisOT Exclusive Content

### 5.1 For launch: the flagship questline (proposal, D-QC9)

**"The Almanac of the Dark Orders"** - a sequel to An Ancient Feud (which we already rebuilt).

- **One-line hook:** in Drefia's ruined library, a scorched page in the werehyaena shamans' runes suggests the old
  Dark Orders tracked the moon's phases to bind cursed beasts as servants of the dead - and someone is finishing their
  work.
- **Canon anchors:** the two Drefia library books that exist only as titles (Antirra Grayhound's *Phases of the Moon
  and Their Influences on Living Organisms*, Antaly of Drefia's comparative moon-phase chart); the werehyaena-Drefia
  pact and its unexplained purpose; werehyaenas that roam the Darashia Wyrm Hills only at night; the werelions'
  passphrase "The sun guides our hearts. The moon guards our dreams." and their sun/moon mosaic; "a sun artefact
  counters a moon curse" (Milos, Golden Symbol of Suon); canon moon phases (Moon Compass).
- **Level:** 130-250; finale boss for a team of 2-5 at 200+. About 4-6 hours for a first run.
- **Shape (draft for the design chat; mission names in CipSoft's style):**
  1. *Ashes and Ink* - Domizian's unease; the scorched page in the Hyaena Lairs (talk + search).
  2. *Borrowed Eyes* - a scholar reads the runes (Edron's moon-curse expert Milos, or a new Darashian stargazer).
  3. *Where the Dead Keep Their Books* - Drefia's Necromancer Halls library: find the missing pages (puzzle,
     bookcases, a moon-phase order).
  4. *Night Hunters* - in the Wyrm Hills at night (the real :45-:15 window, every hour), take the last fragments from
     werehyaena "page bearers" (a small, guaranteed kill step, party-shared).
  5. *The Hall of Phases* - **the new area**: a sealed crypt below Drefia with four chambers for full, waning, new and
     waxing moon. **Signature moment:** turning the crypt's mirrors so moonlight crosses all four chambers and opens
     the inner hall.
  6. *Sun Guides, Moon Guards* - back to the Lion Sanctum for a sun-blessed relic; Heliodor and Domizian's feud moves
     a step (never settled).
  7. *The Binding Night* - the finale boss (an existing look with a new name, real mechanics: phases, a moonlight
     mechanic). It can be fought **any** night; under the **full moon (12th-15th)** it is stronger and gives an extra
     reward (no waiting gates for the required steps, R14).
- **New NPCs:** at most two or three, each with full N3 small talk; the rest are existing NPCs with new topics.
- **New creatures:** existing looks (werehyaena, lich, necromancer, banshee) with new names, inside the balance
  envelope; no new Bestiary entries.
- **Rewards (economy-safe):** an achievement, a LunarisOT title (if D-QC10), the finished Almanac as a readable book
  for houses, a bound decoration, Moon Marks, Hall of Fame "first" entries, and the crypt as a hunting ground after
  the finale (a shortcut, R20). No gold above the cap, no tradeable gear above the ceiling.
- **Ties into what we have:** An Ancient Feud, Domizian/Heliodor, Moon Hunts (a new hunt list entry for the crypt),
  Full Moon events, the Hall of Fame.
- **Why this one first:** strongest canon anchors, lowest risk of CipSoft contradicting it later, most reuse of our own
  work, and a full-moon finale that lines up with our launch day.

### 5.2 Hunt extensions (D-QC14)

Aurera's "Map Extensions" show the idea: more room at crowded real hunts. With our rates, players reach 200 in about
9 hours and 300 in about 26 hours of hunting, so the crowding moves fast. Plan: **two extensions** at 150-400, chosen
from real-Tibia knowledge of the busiest hunts for those levels and checked against the beta's hunt-analyser numbers;
built as custom map files joined to the real cave by stairs or a passage, with the same creatures, balanced to section
8 (80-100% of the best real spot, never better). Shown on the website as before/after pictures. Built after the
flagship, by its own chat, in the beta at the latest.

### 5.3 The full moon at launch (D-QC19)

The launch (Sat 12 Dec) falls on the canon full moon (12th-15th, Feroxa on the 13th) and inside our Full Moon event.
Use it: "LunarisOT opens under the full moon" in the launch texts, the Almanac's full-moon finale variant available
from day one, Feroxa's night on the 13th. No new system needed; text and calendar only.

### 5.4 After launch (roadmap, one exclusive piece a month)

| When | What | Notes |
|---|---|---|
| January 2027 | **"The Silent Totem"** (levels 60-160): the silent fourth Dark Stone Totem on the Fields of Glory leads to a sealed moonlight observatory in the lost Chelabdil's land; orcs who caught the werecurse | A true new region for mid levels near Carlin; never confirm the Chelabdil's fate |
| February 2027 | **A Full Moon feature**: either the Fae's moon rite in Feyrist (defend the Moon Sculptures from nightmares on full-moon nights, festival tokens) or a monthly Full Moon world boss with a reward for the whole world | Recurring, cheap, on-brand |
| Spring 2027 | **The island south of Liberty Bay (site E7 + G12)**: an explorer-society expedition to an ancients' observatory islet ("The Unrisen Conjunction"), with caves | The biggest piece; may carry houses later (needs the main map or an engine fix) |
| When decided | **Custom outfits/mounts** by a pixel artist (D-QC6) | Shipped to both clients with an update path |

Real-Tibia restoration continues every week beside this (Track A P2/P3), and both feed the changelog and Discord.

### 5.5 Rewards and items policy (D-QC8)

- Earned in game only, never sold. Never stronger than the real best-in-slot for the level; tradeable gear one step
  below the ceiling, bound gear at most at the ceiling (store-inbox binding as Moon Hunts does).
- Never give away the 55 coin-only outfits or 145 coin-only mounts of our store, the tournament exclusives held for
  events and founder packs, or **rewards of real quests** (Citizen of Issavi, Draccoon Herald, Giant Beaver... belong
  to their real quests in Track A).
- Gold and sellable items at most about one hour of hunting income for the level, once per account.
- Custom-named items use base objects with no Market entry; their names and stats come from the server.

### 5.6 Custom creatures and bosses (D-QC7)

- Existing looks only; a new name, stats inside the band's envelope (section 8), loot from existing item ids with
  known NPC prices; no new Bestiary or Bosstiary race ids (they would show blank in the Standard Client); kills that
  matter are tracked by our own code (Hall of Fame, Moon Hunts).
- **They must not look like the usual creatures** (owner, 2026-10-05): a LunarisOT creature or boss is recognisable as part
  of a unique mission, still without new sprites. Ways inside the 15.11 client: a humanoid outfit with its own colours
  and addons (head/body/legs/feet), a rarely seen look (a creature, outfit or mount not met in that area or level band,
  or one the client has but our map does not use), an item look (`lookTypeEx`), a mount under an outfit, and a
  repeating magic effect around it. Never the exact look and colours of a normal creature; each design shows its
  looks to the owner as renders (`tools/npc-audit/outfitserver`) before building.
- **Bosses get their own sprites** (owner D-QC27, 2026-10-05): every LunarisOT boss is drawn new, up to the standard
  of a real Tibia boss (CipSoft's pixel style, palette and outline, 4 directions, idle and walk frames, the right size
  on the 32x32 grid), with real-Tibia-grade mechanics. Drafts are AI-generated (owner pick), then cleaned by hand frame
  by frame; the owner approves each boss's art before it ships. They go into both clients (new objects in the 15.11
  assets: appearances, sprite sheets, catalog; the Standard Client through our patched copy) with Bestiary/Bosstiary
  data so they never show blank. Every AI run is quoted to the owner first (memory: ai-art-weave). Normal custom
  creatures keep existing looks (above).
- Bosses use `BossLever` (cooldown 20 h, finales 44 h to 14 days), reward chests, and real mechanics (phases, adds,
  positioning), never just a bigger health bar.
- **Chase items of our own** (owner D-QC28, 2026-10-05: "I'd also like the boss to drop in highest rarity drop rate 1
  piece of a new armor set ... in our identity ... animated ... a special perk to each armor piece"): the exception to
  "loot from existing item ids" above and to 5.5's "custom-named items use base objects with no Market entry". The
  first is **the Phase Regalia** (`deploy/quests/phase-regalia.md`, approved 2026-10-06): 26 animated level-300 pieces
  (helmet, armor and legs per vocation, one moon phase each, and every vocation's weapon types: owner, the same day),
  each with a perk, Antirra Grayhound's rarest reward (rolled by our own code with a personal chance that grows),
  tradeable, never in the Store. **For this set the owner also made an exception to D-QC8** ("tradeable gear one step
  below the ceiling"): its numbers sit between the level-300 and level-400 pieces, never above the 400 pieces. New
  objects go through the boss sprite pipeline (D-QC27: both clients and the server's `appearances.dat`, the owner
  approves the art); built by C4 and S2 (`deploy/quest-chats/`).

---

## 6. Technical Foundation

### 6.1 Map editing (D-QC3, D-QC4)

- Tool: Canary's Map Editor (RME) v4.0, unzipped to `tools/rme-4.0/` (git-ignored), pointed at `client/assets`
  (15.11.c9d1cf) and `server/data-otservbr-global` for creatures and NPCs.
- **One file per area:** `world/custom/lunaris-<area>.otbm` with `-monster.xml`, `-npc.xml`, `-zones.xml` (file names
  set in the map's properties). Missing real areas: `world/custom/real-<area>.otbm`. The main `otservbr.otbm` is
  never edited.
- Switch-on steps (one chat, one commit): prefix OTServBR's `otservbr-custom*` files with `#`, set
  `toggleMapCustom = true` in `deploy/config-settings.lua` (apply-config, install.sh), PATCHES row, mapaudit run,
  test with both clients.
- Rules: inside the real world's coordinates (the x < 5000 guard); include seam tiles where a file touches the real
  map (its tiles replace the main map's); no houses in custom files; keep clear of every runtime map (world changes,
  quest maps, winterlight) and of real areas we may import later; after saving any spawn file, diff it (RME bug #126
  resets spawn times to 60).
- Version control: `.otbm` is excluded by our `.gitignore` (`*.otbm`). Our custom map files must be **added to the
  whitelist** (their size is small) so they are versioned and reach the VPS bundle; check `deploy/build-bundle.ps1`
  and `install.sh` carry `world/custom/`.
- RAM: work in the small files; open the main map read-only for context.

### 6.2 Client side

- Minimap: nothing to do (explored as players walk). Lunaris Client: optionally ship a generated `minimap.otmm` with
  towns and the surface only (no spoilers).
- Cyclopedia map: run "Export Cyclopedia Minimap/Satellite" + "Export Static House Data" on a scratch copy of the main
  map with every custom file imported, copy into `client/assets`, test on the real 15.11 client (map, houses), rebuild
  both client packages. Before the beta and again before the freeze (D-QC15). It also fixes places where OTServBR's
  map differs from CipSoft's today.
- Bestiary/Bosstiary: no new race ids (6.3 of the toolchain report has the Canary Monster Editor if this ever
  changes; that is a client asset change).
- Asset hash: clients send an asset hash at login that Canary ignores; if we ever ship modified assets, use it to tell
  players with an old Standard Client to update.

### 6.3 Quest code conventions

- **Storages:** real quests use the update blocks in `storages.lua` (the designs in `deploy/quests/` reserved
  44001-44061, 45163-45168, 47971-47977). **LunarisOT's own content gets its own documented block**, chosen in the
  foundation chat after `tools/storage-check.php` and a database check prove it free: **`Storage.LunarisOT`, keys
  80000-84999** (Q0, 2026-10-05; written down in storages.lua's header; each quest or system takes the next free 100
  keys and lists them there: the Almanac of the Dark Orders 80000-80099; Moon Hunts keeps its older 66100-66103). New state that is not a quest-log value
  goes in the KV store (`player:kv():scoped("lunaris-<quest>")`).
- **Quest Log:** catalog modules `lib/core/quests/catalog/NNN_*.lua` (059 and up for new ones: Track A 059-099,
  Track B 100-124); mission ids `59000 + (NNN - 59) x 100 + n` (n = 1-99; module 100 starts at 63101, module 124 may
  use n up to 35). The client receives mission ids as 16-bit numbers (at most 65535), so the first rule, NNN x 1000 + n,
  would overflow from module 066 (Q0, 2026-10-05); ids up to 58001 are taken (058 by Ravenous Madness, inside Tibia
  Tales). Tibia Tales missions numbered without gaps; every mission value has a text (no "nil").
- **One lib file per quest** (`lib/quests/<quest>.lua`, like `ancient_feud.lua`): stages, items, positions, messages,
  handlers; scripts in `scripts/quests/<quest>/`; zones with the Zone API; boss rooms with `BossLever`; chests through
  `startup/tables/chest.lua`; ids from `startup/README.md` ranges.
- Known traps (memory and the research): transform drops action ids, NPC topic precedence, `and/or MsgContains`
  precedence, position actions on walkable squares, reward bosses need a target list, kill credit and weapon
  proficiency in tests, a death processed a tick later, talkactions only see client messages.

### 6.4 Testing

- Per quest: `deploy/tests/<prefix>N` step tests + `<prefix>_full` walkthrough (af_lib / rm_lib patterns, one-tick
  visits, NPCs moved to the bot, kills from Lua with 1-damage credit, GOD's client for spoken phrases), snapshot and
  compare the test character (`bot_snapshot.php`).
- Suite: `quest-regression.ps1` (4.4) plus the existing NPC regression, run before each beta build and after any
  change to shared libraries.
- Real boss kills write permanent Bosstiary and Hall of Fame records: use the af11 method and pick bosses that cross no
  Bosstiary step.
- One Canary on this PC is shared by several chats: check `ListAgents` and message busy chats before a restart.

### 6.5 Sources and licences

| Source | Use | Licence / rule |
|---|---|---|
| Canary (opentibiabr) | Our engine and datapack; PRs and issues as leads | GPL-2.0 |
| **Crystal Server** (zimbadev) | Port-and-verify source for quests, NPCs, map areas. Downloaded 2026-10-04 with the owner's OK to `reference/crystalserver/` (tag 4.1.7 = protocol 15.11, and main at 96d13eff), not loaded by our server; `SOURCES.txt` has hashes | GPL-2.0: credit PR, author, commit in PATCHES.md |
| TibiaWiki EN/BR | Facts: quest flow, positions, rewards, transcripts, books | CC BY-SA: facts; credit if prose is reused |
| TibiaMaps (`tibia-map-data`) | Quest object markers, explored map pictures for rebuilding areas | MIT (keep the notice) |
| s2ward/tibia | CipSoft NPC transcripts and books (stale since 2024-10) | CipSoft's text, as OTServBR already ships |
| CipSoft data in our 15.11 client | NPC positions and trades, area names, minimap | authoritative for 15.11 |
| RubinOT, Aurera, Gunzodus, other private servers | Public pages and wikis as **design inspiration only** | They publish no server files; their client assets are packed or encrypted. **We never extract, decrypt or copy their files, and never use leaked datapacks or leaked CipSoft files.** For art like theirs: our own pixel artist, open-licensed packs, or a licence agreement |

---

## 7. Writing Style: NPCs, Books and the Quest Log

Full guide with examples: `deploy/content-research/D-quest-design.md` (sections 3-6). The essentials:

- **Conversations:** "hi"/"hello" (rulers demand "hail king", elves "ashari", djinns "djanni'hah"); keywords the NPC
  really answers in `{braces}`, one to three per message; long speeches split into messages ending in " ..."; yes/no
  questions end with "?", name the price, and decline on anything but "yes"; **unknown words get silence** (only
  strong characters have a catch-all); farewell and walk-away lines differ; asking "mission" again repeats the task;
  a "lost <item>" keyword; every new NPC gets name, job, time, news and a few opinions (cities, races, other NPCs).
- **Voice:** plain, slightly formal English with British spelling; one consistent archetype per NPC (gruff dwarf,
  haughty elf, greedy merchant, pompous noble, mad scholar, humble priest, superstitious sailor, dialect races with
  one readable sound rule); dry humour; light archaic touches. Never: slang, emojis, "player", "server", "XP", "GM",
  pop culture, the fourth wall, "LunarisOT".
- **Quest Log:** short mission titles (often a pun), descriptions in plain present tense that say what to do next,
  updated at every step that changes the task, short enough for the tracker.
- **Items and books:** look texts short and in-world; books in the style of the real library (titles, authors from
  the right culture).
- **Server messages** in CipSoft's form ("You have found a ...", "It is empty.", boss room warnings) - one shared
  helper; the research found a double full stop and a wrong article in our quest chest message (tracker finding).
- **Lore rules:** see 2.4; present new lore as belief ("some say..."); never resolve the big mysteries; keep the full
  moon on the 12th-15th and night content in the :45-:15 window; nothing from 15.30 (moonsilver, Thalassara).
- **Review:** every custom quest passes the 30-question Tibia-feel checklist (D-quest-design.md section 5) before it
  is built, and again before release.
- In-game windows that are ours (not NPC speech) keep the owner's text style: Title Case headings, short lines (30
  letters), plain words.

---

## 8. Balance Guardrails

From `deploy/content-research/F-balance.md` (all 1,658 monster files, CipSoft's NPC prices):

| Item | Guardrail |
|---|---|
| Custom monster | Health and experience inside its band's real range; experience per health point at most about 0.9 (0.75 above 12k experience); never "compensate" with extra experience |
| Monster loot | NPC value at most about 300 gold per 1,000 experience (400 above 12k), the band's 75th percentile as a hard cap; only existing item ids |
| Hunting area | Raw experience per hour at most the best real spot for the level (50-100: 300k ... 300-400: 3.0M); NPC loot at most 0.3 gold per raw experience point; aim for 80-100% of the best real spot |
| Lever boss | 30k-300k health, experience about half the health (at most 75k), 20 h cooldown, 25-30 loot lines, one signature item at 0.05-0.3% |
| Finale boss | 300k-1M health, 44 h to 14 days cooldown, the only place for ceiling-level gear; size rare drops from expected kills per week (reward chest: solo rolls 2x, 5 players 4.6x in total) |
| Quest gold | At most about one hour of hunting income for the level (10k at 50, 50-100k at 100, 200-300k at 200, 400-600k at 300), once per account |
| Gear rewards | Tradeable: one step below the ceiling for the level; bound: at most the ceiling (ceilings step at 100, 200, 250, 300, 400, 500-600) |
| Safe rewards | Achievements, titles, house decorations without an NPC price, Moon Marks, Hall of Fame entries, bound items |
| Never | Coin-only store cosmetics, real quests' rewards, forge resources or prey/XP items in bulk |

Measure every custom hunt with two testers and the hunt analyser before release.

---

## 9. Website: Exclusive Content With Pictures

- A **LunarisOT Exclusive** hub page (icon-led cards, RubinOT-wiki style, our theme): one card per piece with a picture,
  level and team-size badges beside or under the picture (never over it), a one-line lore hook, reward icons and
  "Earned in game, never sold".
- A **detail page per piece**: requirement strip, short lore, a screenshot per area, a boss card (health, elements,
  mechanics in plain words), rewards, a small location map; hints rather than spoilers until the spoiler date
  (D-QC12). Hunt extensions get before/after pictures.
- A **Real Tibia Quests** page fed by the register (how many quests work, the newest restored ones) - only VERIFIED
  quests are claimed.
- Pictures: in-game screenshots from the Lunaris Client (GM in ghost mode, full light, interface hidden, scaled 2x or
  3x nearest-neighbour) for the hero shots; map editor screenshots for area overviews; later a small Go renderer from
  our mapaudit + itemicons code for exact top-down renders and a zoomable map. AI art (Weave, owner's OK per run) only
  for key art and banners, never as fake game screenshots.
- Page rules from memory: page-check at 1280 and 375 px, Title Case, plain words, contact only via
  `lunaris_contact()`.
- Timing: a teaser card ("Coming at launch") with two or three real screenshots for the announcement (Tue 3 Nov), the
  full pages for the beta, footage for the trailer (Sat 28 Nov).

---

## 10. Schedule and Capacity (realistic)

Today is Sun 4 Oct. Fixed dates: VPS deploy week 18-24 Oct, announcement Tue 3 Nov, beta Sat 14 Nov to Mon 30 Nov,
stress test Fri 4 Dec, wipe Mon 7 Dec, freeze Thu 10 Dec, launch Sat 12 Dec. Other chats run in parallel (client
launch, game content, VPS deploy, website, marketing) and share one Canary.

| Week | Track A (real quests) | Track B (exclusive) | Website / marketing |
|---|---|---|---|
| 5-11 Oct | Owner decision round (D-QC). **Q0 foundation chat:** register checked in, quest-audit tool, quest regression runner, truth-sheet template, the "works as in the real game" wording (D-QC16), RME download + custom-map switch-on | **C1 design chat:** the Almanac's full design (dialogue, Quest Log, map sketch, creatures, boss, rewards, tests, web copy), owner 🛑 approval | Reword the landing pillar and the 3 Nov texts (D-QC16) |
| 12-18 Oct | **P0-E** bug sweep, then **P0-A2** Dawnport and **P0-B** the Monk path | **C2 map chat:** the Hall of Phases crypt (+ Drefia and Wyrm Hills touches) as custom files; first screenshots | - |
| 19-25 Oct | **P0-C1** Djinns + Friends and Traders, **P0-C2** Rashid/Postman/Killing in the Name of (pause during the VPS deploy's restarts) | **C3 build chat:** NPCs, Lua, Quest Log, creatures, boss, tests | Teaser card + screenshots |
| 26 Oct - 1 Nov | **P0-D** travel gates, **P0-F** Kilmaresh, **P0-G** Roshamuul; **P0-A1** Rookgaard once the Isle of Destiny build has landed | C3 continues; internal walkthrough | Teaser card for the announcement; teaser video by 31 Oct |
| 2-8 Nov | **P0-L1/L2** Secret Library + Cults, **P0-M** Feyrist; **M1** Norcferatu + Book World cuts and the 13 unspawned creature types (if time) | Flagship done and tested; **X1** hunt extension 1 | Announcement 3 Nov (teaser card live) |
| 9-14 Nov | Full quest regression, audit tool at 0, Cyclopedia export; `QUESTS-PLAYTEST.md`; beta build | **X2** hunt extension 2 (if time); owner playtest of the flagship | Exclusive Content pages for the beta (W1) |
| Beta 14-30 Nov | Endgame verifies **P0-H1..N** with GM-raised testers; daily triage of tester reports; P1 Hall of Fame classics (P1-A1, A2, B1, C) | Flagship and extensions tuned from tester data | Trailer by 28 Nov |
| 1-10 Dec | P1 addon quests (P1-D, P1-E) until 4 Dec, then fixes only; Cyclopedia export again; freeze 10 Dec | Same | Launch texts ("opens under the full moon") |
| After launch | P1 rest (Jan), P2 (Jan-Mar, incl. the Bounac pack, 20 Years a Cook, Rotten Blood full, the Shadows of Yalahar/Isle of Evil ports, Tibia Tales, chest audit), P3 later, weekly releases | One exclusive piece a month (5.4) | Changelog + Discord each release |

**Capacity, honestly:** Track A is about **800 hours** of work in total (P0 184, P1 209, P2 307, P3 98, guesses),
plus Track B's flagship (about 60-80 h with its map) and the game content chat's five quests (27-33 h). That is
months, not weeks. Checking all 358 quests statically is done; walking all of them through before the launch is not
possible. The realistic target:

- **Before the beta (6 weeks):** the P0 critical path (about 110 h) VERIFIED, the flagship built and tested, hunt
  extension 1 if time allows.
- **During the beta:** the P0 endgame verifies (about 75 h) with GM-raised testers, the Hall of Fame classics.
- **Before the launch:** the classic addon quests; everything else in weekly releases after the launch.
- **The website only claims what the register shows as VERIFIED.**

This needs **two or three content chats working at the same time** (Track A batches, Track B, M1), each on files the
others don't touch. The shared local Canary and the one Bot Tester are the bottleneck: every bot test needs the server,
and restarts break the other chats' tests. Recommendation (D-QC25): the Q0 chat sets up a **second test server** on
this PC (its own ports, database and Bot Tester, same datapack) so two content chats can test at once; the VPS's
staging copy (Phase 6) can take that role later.

If time runs short, drop in this order: hunt extension 2, then extension 1, then M1's map cuts, then the P1 batches;
never P0's critical path, never the flagship's testing.
---

## 11. Chats to Run (the board: `deploy/quest-chats/README.md`)

Every chat has a ready prompt with a paste-ready kickoff message in `deploy/quest-chats/`; the README there is the board:
the full picture (with the other chats of the project), the recommended order in waves, which chats run side by side
and which alone, how many fit in a day, and a suggested calendar. Shared rules for every quest chat:
`deploy/quest-chats/BATCH-RULES.md`. In short:

| Order | Chat | Prompt | Effort | Side by side? |
|---|---|---|---|---|
| 1 | **Q0** quest foundation (audit tool, test runner, second test server, map editor + custom-map switch, honest wording) | `Q0-FOUNDATION.md` | extra | Beside C1; one chat |
| 1 | **C1** design "The Almanac of the Dark Orders" | `C1-ALMANAC-DESIGN.md` | max | Desk chat, beside anything; one chat |
| 2 | **P0-E** known-bug sweep | `batches/P0-E.md` | extra | **Alone** among quest chats |
| 2 | **C2** map the crypt | `C2-ALMANAC-MAP.md` | max | Mostly desk; beside batches |
| 3-4 | **P0 batches** (17 more), two lanes | `batches/P0-*.md` | extra, max for P0-B/F/G/L1/L2 | Two at once (one per test server), never two on the same files |
| 3-4 | **C3** build and test the Almanac | `C3-ALMANAC-BUILD.md` | extra | Shares the server with one quest lane |
| 4 | **M1** missing real areas + unspawned creatures | `M1-REAL-AREAS.md` | max | Beside batches not touching `items.xml`/monster XML |
| 5-7 | **P1 batches** (16), two lanes | `batches/P1-*.md` | extra, max for P1-B2/G2/H/I | Two at once; P1-D before P1-E, P1-G1 before P1-G2, P1-B1 before P1-B2 |
| 5 | **X1** hunt extensions | `X1-HUNT-EXTENSIONS.md` | max | Beside batches |
| 5 / 7 | **W1** website pages (teaser by 31 Oct, full by 13 Nov) | `W1-WEBSITE-PAGES.md` | extra | Website only, beside anything |
| 7 + pre-launch | **R1** beta readiness (and before the freeze) | `R1-BETA-READINESS.md` | extra | **Alone** among game chats |
| Beta | **T1** daily triage | `T1-BETA-TRIAGE.md` | extra | Beside the beta-time batches |
| After launch | **P2/P3 batches** (24, drafts) | `batches/P2-*.md`, `P3-*.md` | per batch | As above |

**Per day:** about 2 extra chats now (Q0 + C1, while the game content and client launch chats are busy); 3-4 at once
after Q0's second test server (two quest lanes + a Track B chat + a desk chat). One batch is about one chat-day, so two
lanes finish about two batches a day.

---
## 12. Risks and How We Handle Them

| Risk | Handling |
|---|---|
| Content not done by the beta | Fixed priority order and the drop list in section 10; nothing half-built ships (feature switch per piece) |
| A ported quest breaks another | Static audit + quest regression before each build; one quest per commit with an undo |
| Custom content contradicts canon later | Canon-safe premises (low-risk hooks), lore as belief, never resolve mysteries |
| Economy damage from rewards | Section 8 guardrails, bound items, once-per-account gold, beta measurements |
| Map work breaks the main map | Main map never edited; custom files only; seams checked; mapaudit after each change |
| Standard Client shows wrong Cyclopedia map | Cyclopedia export before the beta and the freeze; old zips keep working |
| Blank Bestiary entries | No new race ids |
| Shared Canary conflicts between chats | ListAgents, messages before restarts, sequenced batches |
| Licence problems | Only GPL/MIT/CC BY-SA sources with credit; no private servers' files, no leaks |
| Website over-promises | Only VERIFIED quests and built pieces are advertised; the landing pillar and announcement wording fixed before 3 Nov (D-QC16) |

---

## 13. Decisions for the Owner (D-QC1..D-QC28)

Recommended options first. 🛑 = needs your answer before the chat that depends on it.

| # | Decision | Recommendation |
|---|---|---|
| D-QC1 | Positioning | Lead with "complete real Tibia 15.11"; custom content as "LunarisOT Exclusive" extras |
| D-QC2 🛑 | Launch scope | Track A: all P0 verified by the beta, P1 as far as possible by launch, the rest weekly after. Track B: one flagship questline + one new area + up to two hunt extensions before the beta; the rest monthly after launch |
| D-QC3 🛑 | Map rule | Allow new areas and missing real areas as **separate map files** in `world/custom` (never the main map); switch `toggleMapCustom` on with OTServBR's add-on disabled; our map files added to git |
| D-QC4 🛑 | Download Canary's Map Editor v4.0 | Yes: github.com/opentibiabr/remeres-map-editor, Windows zip 130 MB, freeware (local use only), to `tools/rme-4.0/` |
| D-QC5 | Missing real areas | Cut them from Crystal Server's map where complete and compatible, verified square by square; otherwise rebuild by hand or defer |
| D-QC6 | Custom sprites/outfits | **Confirmed (owner, 2026-10-05):** not now except bosses (D-QC27); other custom sprites yes in the future (decide later about a pixel artist for exclusive outfits/mounts; needs modified assets in both clients and an update path) |
| D-QC27 | Custom boss sprites | **Owner, 2026-10-05:** every LunarisOT boss gets its own sprite at real Tibia boss standard; AI-generated drafts cleaned by hand, owner approves each; shipped in both clients with Bestiary/Bosstiary data (plan 5.6; pipeline row in the tracker) |
| D-QC28 | Chase items of our own | **Owner, 2026-10-05:** a LunarisOT boss may drop new top-tier items of our own, animated, in our identity, each with a perk (the first: the Phase Regalia, Antirra's rarest reward; plan 5.6, `deploy/quests/phase-regalia.md`, tracker D84). **Owner, 2026-10-06:** its details as the plan's R1-R8; the pieces drop directly and are tradeable, with numbers between the level-300 and level-400 pieces (an exception to D-QC8 for this set) |
| D-QC7 | Custom creatures | Existing looks, new names and stats; no new Bestiary/Bosstiary entries. **Owner, 2026-10-05:** they must look different from the usual creatures so a mission of ours feels unique (own outfit colours/addons, rarely seen looks, item looks, mounts, effects; section 5.6) |
| D-QC8 | Rewards policy | Earned only; never above real best-in-slot; no coin-only cosmetics or real quests' rewards; gold capped and once per account |
| D-QC9 🛑 | Flagship story | "The Almanac of the Dark Orders" (130-250, Drefia, sequel to An Ancient Feud) first; "The Silent Totem" (60-160, Carlin) in January |
| D-QC10 | Titles | Allow one small engine diff (D65) so our quests can give LunarisOT titles; otherwise achievements only |
| D-QC11 | "Tibia" in NPC speech | Allowed where CipSoft's NPCs would say it (the world's name); our own windows keep the rule |
| D-QC12 | Website spoilers for custom quests | Hint pages at release; full walkthroughs four weeks later (the first finishers get their Hall of Fame entry first) |
| D-QC13 | Access and helpers | As real Tibia: access quests per character; helpers who already finished a team quest may help without a reward |
| D-QC14 | Hunt extensions | Two at 150-400, picked by data, built after the flagship, balanced to section 8 |
| D-QC15 | Cyclopedia map for the Standard Client | Regenerate with the map editor before the beta and again before the freeze; test on the real client |
| D-QC16 🛑 | Our "works as in the real game" claim | Reword before the announcement (Tue 3 Nov) on the landing pillar and in `discord/01` + `news/01` to what is true, e.g. "Quests, NPCs and bosses built to match the real game, more restored every week; every change is listed"; the full claim returns when the register shows P0 and P1 verified |
| D-QC17 | TibiaMaps marker data | Download `markers.json` (MIT, a few MB) for quest position checks |
| D-QC18 | Crystal Server | Used as a port-and-verify source (downloaded 2026-10-04 with your OK; GPL credit rows) |
| D-QC19 | Full moon launch | Use the canon full moon on launch day in the launch texts and the flagship's finale |
| D-QC20 | Private servers' content | Inspiration from their public pages only; never their files or leaks (section 6.5) |
| D-QC21 | Imbuement gating | Real Tibia unlocks some imbuements through Forgotten Knowledge, Heart of Destruction, Dangerous Depths and The Dream Courts; ours has them all open (`toggleImbuementShrineStorage = false`). Keep them open at launch and list it as a known difference; revisit once those quests are VERIFIED (Canary's check has a bug at `imbuements.cpp:407` to fix first) |
| D-QC22 | Entrance gates of areas open today (Soul War and Feaster of Souls check only level 250; Azzilon, Marapur, Falcon Bastion have none; tracker finding (5) of Phase 3) | As real Tibia, but each gate goes live together with its quest's VERIFIED walkthrough, never before, so nobody is locked out of content by a broken quest |
| D-QC23 | Seasonal events (Winterlight Solstice's island and creatures are in the datapack but never loaded; it runs mid-December in real Tibia) | Not in the launch month; decide after the beta whether to run Winterlight late December or next year (it would give the six Percht sleighs and the Percht Raider outfit) |
| D-QC24 | Dawnport's offline tutorial (Menesto, needs a tile we lack) and Measuring Tibia (needs a map-exploration system) | Skip both for the launch (P3), noted as known differences |
| D-QC25 | Parallel test capacity | A second test server on this PC (own ports, database and Bot Tester, same datapack), set up in the Q0 chat, so two content chats can test at once |
| D-QC26 | Dragon Slayer outfit | Stays reserved for events and founder packs (STORE-AUDIT) while its real source (the seasonal Nimmersatt's Lair) does not run; back to the real path if that event ever runs |

Notes: D-QC3 also opens a clean way for two blocked items: the Oskayaat underground tile (MAP-015, needed by Grimvale's
Paradise Lost part) and the Duelling Arenas' PvP-zone squares (flags only), both as small custom map files. D-QC10
would also allow "Founder" as a real Cyclopedia title (tracker "Blocked").

---

## 14. Research Files (appendix)

All in `deploy/content-research/` (copied from this chat's scratchpad):

| File | What |
|---|---|
| `B-toolchain.md` | Map editor, custom maps, client side (minimap, Cyclopedia), custom sprites and items, website images |
| `C-lore.md` | Lore bible: cosmology, moon and werecurse canon, races, naming by culture, open hooks, 8 ranked premises |
| `D-quest-design.md` | How CipSoft designs quests and writes NPCs: taxonomy, 22 design rules, dialogue and text conventions, the 30-question checklist, an example |
| `E-competitors.md` | What other OTs build and how they present it; player wants and complaints |
| `F-balance.md` | Monster, boss, equipment and reward numbers from our datapack; guardrails; cosmetics nobody can get |
| `G-mapspace.md` | Map footprint, free sites for islands and underground areas, CipSoft minimap vs our map, missing areas and NPCs |
| `H1-quest-list.md`, `H1-quests.json` | The 358 real quests up to 15.11 with top-40 impact list |
| `H2-coverage.md`, `H2-coverage.json` | Our datapack's quest coverage, problems, map id checks |
| `H3-register.md`, `.json`, `.csv` | The joined register with tiers, batches and estimates (source of `deploy/quests/QUEST-REGISTER.md`) |
| `H4-sources.md` | Outside sources (Canary, Crystal PRs, data sources), workflow, credit template |
| `I-crystal-map.md` | Crystal Server's real map compared with ours: missing areas it can supply |
| `tools/` | Research scripts to rebuild from: `coverage-harness/` (LuaJIT registration harness, Quest Log lint, PHP scans), `mapaudit-ext/` and `map-space-go/` (map id dump, free space, CipSoft minimap decoder), `crystal-map-go/`, `balance-php/`, `quest-list-php/`, `register-php/` (build.php + curation-1/2/3.txt regenerate H3) |
| `data/` | CipSoft areas and NPCs vs our spawns (`dat-areas-npcs.txt`), free-space analysis, Crystal map diffs, per-quest coverage tables |
| `records/` | Our own records per quest, pulled from AUDIT-REPORT, PATCHES, LAUNCH-PLAN, the six designs and the tests |

The research scratch folders (raw TibiaWiki cache, PNG previews of the map comparisons) stayed in the chat's
scratchpad and are not needed: every script above regenerates its output.