# Prompt C3: build and test "The Almanac of the Dark Orders"

Written 2026-10-04 by the quest research chat; **brought up to date 2026-10-05 by the C2 map chat** (what C1 and C2
decided and built since). Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 5; order of all chats:
`deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort. The work is plan-driven: the design is approved, the map is built
  and checked, and the tests have patterns to copy (An Ancient Feud, `al0_map`). Max adds little here; keep max for
  open research chats.
- **Order:** now (wave 3 of the board). Done before it: Q0, C1 (the design), C2 (the map), P0-E and P0-E2. Ready
  before the beta (Sat 14 Nov), ideally by Sun 1 Nov so the owner can playtest and W1 can show it.
- **Side by side:** beside the two Track A quest lanes (lane 1 tests on server 1, lane 2 on server 2) and desk chats.
  C3 shares a server with a lane: announce restarts and keep one `run.ps1` per server at a time (BATCH-RULES).
  **One chat** for the whole build (a second chat with the same prompt continues if it runs long: the tracker says
  where it stopped).
- **One piece is not built yet: Antirra Grayhound's own sprite** (owner D-QC27, design D-AL30; the tracker row
  "Custom boss sprites pipeline": style brief, AI drafts quoted to the owner, cleanup, new client objects, Bosstiary
  data). That is its own chat, S1 (`deploy/quest-chats/S1-BOSS-SPRITES.md`), running beside this one. C3 builds and
  tests the whole finale with a stand-in look marked temporary, and swaps in the sprite when S1 delivers (agree with
  S1 on Antirra's monster file).
- **Owner:** the start (D-AL30: approve renders of the creature looks before they are built) and the playtest at the
  end.
- **Estimated work:** about 25-35 h (likely two long sessions).

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/C3-ALMANAC-BUILD.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the prerequisite checks), then build in the order of the design's build plan (section 15.2), testing each step before the next, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: nothing is done until its test passes.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The flagship questline is designed
(`deploy/quests/almanac-of-the-dark-orders.md`, approved, decisions D-AL) and its crypt is mapped and checked
(`world/custom/lunaris-hall-of-phases.otbm`, C2, commit fb5b973d; as built in `deploy/quests/almanac-map-notes.md`).
**This chat builds the quest in the game and proves it with tests**: NPCs, Quest Log, items, creatures, the boss, the
mechanics, rewards, the Moon Hunts entry, the Hall of Fame firsts, the playtest guide. Model: An Ancient Feud
(`lib/quests/ancient_feud.lua`, `scripts/quests/grimvale/`, `deploy/tests/af*`).

My words: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion:
recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message busy chats (your files, your restarts, which test server you use). The quest lanes may be
   running: agree on a server with them.
3. Check: the design approved (D-AL row), C2 done (`deploy/tests/al0_map.lua` passes on the server you use: 30/30),
   Q0 done (`tools/quest-audit`, `deploy/tests/quest-regression.ps1`, the LunarisOT storage block in
   `storages.lua`). If not, stop and tell me.
4. Read: `deploy/quest-chats/BATCH-RULES.md` and the memory files it lists; the design in full (sections 3-15); C2's
   notes in full (`deploy/quests/almanac-map-notes.md`: 2.6 CipSoft's conventions, 3 the map file, 4 rooms, 5 the 112
   action-id items, 6 "For C3", 7 the 60 spawn squares); `deploy/quest-chats/README.md` section 6 ("From C1" and
   "From C2"); the tracker's rows "Findings (C1 Almanac design chat)" and "Findings (C2 Almanac map chat)"; the
   decisions D-AL30, D-AL31, D-AL32 (design 14.1) and D80 with `deploy/marketing/PRESENTING-NEW-AREAS.md`; the An
   Ancient Feud code and tests; `deploy/TASK-SYSTEM.md` (Moon Hunts list entries); the Hall of Fame code.
5. 🛑 **D-AL30 is still "to confirm":** before writing the creature files (step 5) show me renders of the four
   creatures' looks (the outfit renderer `tools\npc-audit-bin\outfitserver.exe`, memory custom-creature-looks): the
   two moonbound werehyaenas in their colours, and the phase keeper's and the moonwailer's new looks (the plain lich
   and banshee looks cannot be told apart by colour). Do not design Antirra's sprite here.

## The work (the design's build plan, section 15.2, in its order)

For each part: code in `server/` and `deploy/server-overrides/`, a PATCHES row, its test, a commit. What changed since
the plan was written:

1. **Step 1:** the raceless-boss cooldown key is **done** (2026-10-05, test `bs1_raceless_cooldown`): skip it. Then
   the storages, the catalog module, `almanac.lua` (ids, positions from the notes, messages, lines, Quest Log texts).
2. **Step 2:** server names for objects that have none: the statue 43495/43496, the mosaic 34001/34003, the reliefs
   (543, "ornamented floor" in the client only; the four reliefs are one medallion: their names and look texts tell
   the phases apart). The aids are **41100-41133** (C2 added 41132, the binding circle's way out, and 41133, a wing's
   way back): record them in `startup/README.md`; the move and rotate guards cover 41100-41133.
3. **Step 3:** Antaly's square is in the notes (section 6); add him to `lunaris-hall-of-phases-npc.xml` (both
   copies) once his NPC file exists.
4. **Step 5:** creatures after my OK on the renders; spawns on the 60 squares of the notes, in
   `lunaris-hall-of-phases-monster.xml` (both copies; if you save it from the map editor, diff it afterwards: bug #126
   resets spawn times). `al0_map` must still pass; 0 startup warnings.
5. **Step 6:** every way in and out is a "magic field" 21463 with a step-in script by aid (not a teleport: notes
   section 6). **The moon's road (D-AL31, mine):** draw the whole road as in the website's hero picture (an ice effect
   on every square the light crosses, the lit reliefs glowing; `deploy/tests/al0_tour.lua` shows how the picture was
   made), tuned so three wings at once stay light on the server. The tracer as a unit test first (the design's 8,192
   settings; `deploy/maps/hall-of-phases/beam-squares.php` and `hop_build.lua`'s `beamSquares` trace the same grid).
   The seals and the Door of Phases are quest doors 9567: decide whether Canary's door scripts close them behind a
   player (notes section 6).
6. **Step 8:** Antirra gets **her own race id and Bosstiary data** (D-AL30; not "no raceId" as older text says) and
   a stand-in look until the sprite pipeline delivers (say so in the monster file and the tracker). BossLever's room,
   the boss's square, the team's and the adds' squares are in the notes. **The beta (D-AL32, mine):** while the beta
   runs, the Gate of Phases, the Door of Phases and the lever open only for invited testers marked by a GM (a flag a
   staff command sets); the catacombs stay open to everyone; the flag is off at the launch.
7. **Rewards** (C1): achievements only, no title (D-QC10); the bound book is the keepsake (no separate house
   decoration); Moon Marks; the Hall of Fame firsts.
8. **Step 9:** when the scripts handle the map's 411xx items, remove the quest-audit baseline row "aid 411xx (107
   items...)" (`tools/quest-audit/baseline.tsv`): the audit must show 0 new problems.
9. **Step 10 and D80 (mine):** besides the playtest guide, take the **staged pictures** of
   `deploy/marketing/PRESENTING-NEW-AREAS.md` with the tour scripts (`deploy/maps/hall-of-phases/tour/`): a party of
   3-4 in proper outfits fighting a moonbound pack in the catacombs, a player turning a mirror with the road crossing
   an unsolved chamber (and a 3-5 second GIF of the road turning, made from client frames without any download), the
   lectern scene, the boss with the team (her name and one signature effect, never her weakness). Never a solved
   puzzle, no GM or test names in the frame. Add them to `deploy/marketing/screens/almanac/` and its `SOURCES.txt`.
   🛑 Show me the best three.

## Rules

`deploy/quest-chats/BATCH-RULES.md` applies in full. The map file is C2's: change it only for small fixes the tests
find, through `deploy/maps/hall-of-phases/hop_build.lua` (rebuilt with the Lunaris Bridge, memory
map-and-content-tooling; never by hand in a way the next rebuild would lose), then `al0_map` and both copies; say so in
the commit.

## At the end

- The tracker: the C1-C3 row (built, tests and their pass counts), D-AL answers, the Owner to-do (the playtest, our
  lines to confirm), findings, a session-log row; `deploy/quest-chats/README.md` (C3 done).
- W1 needs: the staged pictures (D80), the Hard Facts box and the website blurb from the design (check it is still
  true).
- Memory: quest-bot-testing (new test lessons), canary-engine-pitfalls.
- A short summary in plain words: what works, how to try it, what is left (the boss sprite, if the pipeline has not
  delivered).
