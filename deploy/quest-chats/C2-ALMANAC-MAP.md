# Prompt C2: map the Almanac's crypt (the Hall of Phases) as our first custom map file

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` sections 5.1 and 6.1; order of
all chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (our first custom map with a new tool; the look must match real Tibia).
- **Order:** after Q0 (the map editor installed, the custom-map switch on) and after C1's design is approved.
- **Side by side:** mostly a desk chat (the map editor); it uses the server only for the in-game checks. Runs beside
  Track A batches and W1. **One chat** for the whole map.
- **Owner:** short start; I'd like to see the screenshots before the end.
- **Estimated work:** about 8-12 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/C2-ALMANAC-MAP.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the checks that Q0 and C1 are done), then build the map step by step, following its rules and deploy/quest-chats/BATCH-RULES.md. Quality over speed: it must look like CipSoft mapped it.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The flagship questline "The Almanac of the Dark
Orders" is designed (`deploy/quests/almanac-of-the-dark-orders.md`, approved by the owner). **This chat maps its new
area, the Hall of Phases crypt, as our first custom map file** (`world/custom/`), plus any small touches the design
asks for on the real map, and takes the screenshots for the website. It writes no quest code (C3 does).

The bar: a Tibia veteran walking in should think CipSoft made it: real tile sets, proper borders, believable
architecture, lights, decoration with purpose, paths that make sense for the mechanics. My words: stability, accuracy,
quality, player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion: recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message busy chats: you map in the editor and will restart Canary only for in-game checks (ask when).
3. Check the prerequisites: the tracker's Q0 row is done (map editor in `tools/rme-4.0/`, `toggleMapCustom = true`,
   OTServBR's custom files disabled with `#`, the whitelist for `world/custom/lunaris-*.otbm`); C1's design is approved
   (its D-AL row). If not, stop and tell me.
4. Read: memory map-and-content-tooling, quests-and-content-plan, tibiaot-project-basics; the design's crypt section
   (part 7), its mechanics (parts 3 and 8) and its build plan; `deploy/content-research/B-toolchain.md` sections 1-3;
   `deploy/content-research/G-mapspace.md` (site G11 and the maps that must stay clear); `deploy/quest-chats/BATCH-RULES.md`.

## The work, in order

1. **Learn the tile sets first.** Open the main map read-only in the editor and study the real places the design
   borrows from: Drefia's crypts and Necromancer Halls, Grimvale's Moonshadow Temple (mirrors, black granite, white
   marble), the Lion Sanctum (the sun/moon mosaic), Oskayaat's Moon Phase Statues. Note the item ids and brushes you
   will use (a short list in the design's crypt section or a `deploy/quests/almanac-map-notes.md`).
2. **Confirm the location** (the design's site, G11 by default: 33000,33032 - 33159,33191, floors 8-15): check with
   `tools/mapaudit` (`BOX`/`DUMPBOX`) that the box and a margin are empty on every floor you use and clear of every
   runtime map (world changes, quest maps, winterlight) and of the real areas we may import later (G-mapspace section
   3). It must stay inside the real world's coordinates (the login guard moves players at x < 5000 and y < 5000).
3. **Map it** in a new map file at its real coordinates: `world/custom/lunaris-hall-of-phases.otbm` with
   `lunaris-hall-of-phases-monster.xml`, `-npc.xml`, `-zones.xml` named in the map's properties (no houses: they don't
   work in custom maps).
   - Rooms as the design lays them out: the four phase chambers, the inner hall, the boss room, the shortcut.
   - Every action/unique id the design lists, on the right item (ranges from `startup/README.md`); doors and levers
     the design needs; zones for the mechanics.
   - Lights and darkness that serve the moonlight mechanic; borders with the editor's auto-border, checked by eye.
   - Spawns: none yet (C3 creates the creature files first, then fills the spawn file); leave a list of planned spawn
     spots in the notes.
4. **The entrance and touches on the real map:** prefer a Lua-created portal or item at startup (the way An Ancient
   Feud creates its pagoda) over overlapping real tiles; if a custom file must cover real squares, include the seam tiles
   so nothing vanishes, and keep it minimal. Write the startup Lua only if the design puts it in C2's part; otherwise
   leave the exact item id and position for C3.
5. **Check it:**
   - `tools/mapaudit` over the new file (no stray tiles, every id where the design says);
   - restart (announced), the startup log shows no new warnings; walk every square with a GM in both clients (the
     Standard Client and the Lunaris Client): no black holes, no blocked paths, stairs and holes work, lights look right;
   - diff the spawn XMLs after every save (the editor's bug #126 resets spawn times to 60).
6. **Screenshots for the website** (the design's list): the editor's Take Screenshot for overviews, and in-game shots
   with the Lunaris Client (a GM in ghost mode, full light where it helps, the interface hidden, scaled 2x or 3x
   nearest-neighbour). Save the originals in `deploy/marketing/screens/almanac/` with a `SOURCES.txt` (what, where,
   date). 🛑 Show me three before you finish.
7. **Records:** the map file and its XMLs in both copies if our overrides carry `world/` (check how the main map's
   files are handled and do the same), PATCHES row, the design's notes updated (exact ids and positions), a finding for
   anything C3 must know.

## Rules

`deploy/quest-chats/BATCH-RULES.md` applies (server sharing, files, commits, secrets). Also: never edit the main
`otservbr.otbm`; never save the main map from the editor; only the files named above.

## At the end

- The tracker's C1-C3 row (map done, commit), findings, a session-log row; `deploy/quest-chats/README.md` (C2 done).
- Memory: map-and-content-tooling (editor lessons, tile ids, pitfalls).
- A short summary in plain words with the screenshot paths and what C3 needs.
