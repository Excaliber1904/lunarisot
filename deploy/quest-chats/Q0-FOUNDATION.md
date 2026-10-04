# Prompt Q0: the quest foundation chat (tools, test capacity, map switch-on, honest wording)

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` (sections 4.4, 6, 10, 11);
order of all chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort (switch to max for step 5, the second test server, if you like).
- **Order:** first, together with C1 (the Almanac design). Every Track A batch, C2, M1 and X1 wait for it.
- **Side by side:** fine beside C1, W1 and non-game chats; it shares the local server with the game content chat and
  the client launch chat (restarts announced). Run it as **one chat** (its steps build on each other).
- **Owner:** stay for the first 10 minutes (the decision round).
- **Estimated work:** about 10-14 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/Q0-FOUNDATION.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the decision round), then do "The work, in order", step by step, following its rules and deploy/quest-chats/BATCH-RULES.md. Quality over speed: each step tested and committed before the next.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). A research chat (2026-10-04) planned two
tracks: **A**, every real Tibia quest of 15.11 working (register `deploy/quests/QUEST-REGISTER.md`, 358 rows, 58
batches, 0 VERIFIED today), and **B**, LunarisOT exclusive content (flagship "The Almanac of the Dark Orders").
**This chat builds the foundation both tracks need:** the static quest checker, the quest test runner, a second test
server so two quest chats can test at once, the honest wording of our "works as in the real game" claim, the map
editor and the custom-map switch, and the reference data. It builds no quest itself.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with
AskUserQuestion: recommended option first, plain words.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. `ListAgents`. Message the busy chats (at least the game content chat and the client launch chat): who you are, what
   you will touch (`tools/quest-audit`, `deploy/tests/quest-regression.ps1`, `deploy/quests/truth/`, the landing pillar
   and two marketing texts, `deploy/config-settings.lua` for the custom-map switch, `.gitignore`, the bundle and
   install scripts for the custom map folder, a second test server), and ask when Canary restarts suit them.
3. Read: memory MEMORY.md and the files `deploy/quest-chats/BATCH-RULES.md` lists; `deploy/QUESTS-AND-CONTENT-PLAN.md`
   in full; `deploy/content-research/H2-coverage.md` (section "Checks a future audit tool should automate") and
   `B-toolchain.md` (sections 1, 2 and "Recommended toolchain"); `deploy/quest-chats/README.md`.
4. 🛑 **Decision round** (one AskUserQuestion call, at most 4 questions; skip any the tracker's D-QC row already shows
   as confirmed): D-QC3 (new areas only as separate map files, the main map never edited), D-QC4 (download Canary's Map
   Editor v4.0, 130 MB), D-QC16 (the new wording, show the exact before/after lines), D-QC25 (a second test server on
   this PC). Mention that the other D-QC items stay "recommended, to confirm" unless the owner says "go with your
   recommendations", which covers all of them.

## Other chats' work in progress (checked 2026-10-04 15:30; check again at the start)

- **The game content chat** (idle at that time) holds its whole Ravenous Madness build **uncommitted** in about 35
  files, including `storages.lua`, `items.xml`, `otservbr-monster.xml`, `door_quest.lua`, catalog 031, and
  `deploy/marketing/FACTS.md`, `discord/01-announcement.md`, `news/01-announcement.md` (the Hall of Fame's boss count
  242 -> 243). So: **step 1's marketing edits, step 8 (storages.lua) and the quest-audit baseline (step 3) wait until it
  has committed** (ask it, or the owner, to commit first); if they can't wait, change only your own lines and stage only
  your own hunks (memory: tibiaot-project-basics), never its files.
- **The client launch chat** (busy) works on the Lunaris Client (`deploy/ltc/`) and runs its client suites against the
  local Canary; it owns `deploy/tests/run.ps1`, `setup/` and has recently changed `deploy/build-bundle.ps1`. So: **no
  Canary restart (the custom-map switch-on test in step 6) while its suites run** (ask it for a gap), **step 5 (the
  second test server) only with its agreement**, and for the bundle/install check in step 6 write a finding for it and
  the VPS deploy chat rather than editing `build-bundle.ps1` yourself.
- **Safe at any time:** step 2 (reference data), step 3's tool code (not its baseline), step 4 (the runner script; run
  it later), step 7's template, the map editor download and setup (step 6, first part; watch the PC's free memory
  before opening the main map: Canary and the client suites run too), and step 1's landing-page line
  (`Landing.php` is no other chat's open file).

## The work, in order

1. **The honest wording (D-QC16), first, because the announcement is Tue 3 Nov.**
   - The landing pillar `website/plugins/lunaris-site/lib/Landing.php` (the "Faithful to the Real Game" card, about line
     237), `deploy/marketing/discord/01-announcement.md` (about line 17) and `deploy/marketing/news/01-announcement.md`
     (about line 16) say quests, NPCs and bosses "work as in the real game". Change them to what is true, for example
     "Quests, NPCs and bosses built to match the real game, more restored every week; every change is listed" (use the
     owner's pick).
   - Check `deploy/marketing/FACTS.md` and `check-facts.php`, the website tests that assert the landing text
     (`p5_landing_page` and others: grep), and re-run `deploy/marketing/fill.php` only if the launch kit's process says
     so (its README). Clear the MyAAC caches (`setup/myaac-clear-cache.php`). Page-check at 1280 and 375 px.
   - Rename the tracker's changelog row title "every quest works" to something true.
2. **Reference data.**
   - 🛑 if D-QC17 is not confirmed: download TibiaMaps `markers.json` (`https://raw.githubusercontent.com/tibiamaps/tibia-map-data/main/data/markers.json`,
     MIT; say its size first) to `reference/tibiamaps/` (git-ignored) with a `SOURCES.txt` (URL, date, sha256, MIT
     notice).
   - Check `reference/crystalserver/SOURCES.txt` is intact (Crystal Server, downloaded 2026-10-04).
3. **`tools/quest-audit`** (the static quest checker; the base is the research chat's scripts in
   `deploy/content-research/tools/`: `coverage-harness/` (LuaJIT registration harness, Quest Log lint, PHP scans),
   `mapaudit-ext/` (every action/unique id and teleport on the maps) and `map-space-go/`):
   - checks: Quest Log lint (nil storages, placeholder text, values between start and end without text, storages
     never written); Quest Log coverage vs the register; action/unique ids registered in scripts but on no map item and
     map ids nothing handles (both directions, startup tables included); teleports to 0,0,0 without a handler; every
     creature name in createMonster / BossLever / spawn XMLs / summons resolves to a monster type (run the monster
     files, don't regex them); NPC spawn vs file both ways; storages only read or only written; event name clashes;
     the known pitfall patterns (`and MsgContains(..) or MsgContains`, transform without re-setting the action id);
   - it reads the main map and the runtime and custom maps (mapaudit's reader), and the startup tables;
   - output: a dated report in `logs/quest-audit-YYYYMMDD/` and a **baseline file** in the repo, so the normal run
     prints "0 new problems" or lists only new ones (like `tools/storage-check.php`); every known problem in the
     baseline points to its register row or tracker finding;
   - LuaJIT is at `tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe`; Go at `tools\go`
     (build output in `tools/quest-audit/`, never in `server/`);
   - a README in the tool's folder; one PATCHES row; add it to the checks list in memory (tibiaot-project-basics).
4. **`deploy/tests/quest-regression.ps1`** (model: `deploy/tests/npc-regression.ps1`): runs every quest walkthrough test
   one per `run.ps1` call, prints a table (test, checks passed, time), takes `-Only <names>`, and knows the existing
   whole-quest tests (`af8_full`, `rm7_full` once the game content chat has committed it). Never pipe `run.ps1`.
5. **The second test server (D-QC25)** - so two quest chats can test at the same time without breaking each other:
   - research first how to run a second Canary on this PC safely: its own folder or a config switch (check how
     `canary.exe` finds `config.lua`), its own ports, its own database (a copy of the test-relevant data, never the
     live accounts), its own GOD and Bot Tester, the same datapack (a junction to `server/data*` or a copy kept in step
     by a script: weigh the risk of drift), and how `deploy/tests/run.ps1` and `setup/bot.php` can target it (a
     parameter, never a hard-coded change that breaks the first server);
   - 🛑 show me the design (folders, ports, database, what it can and can't test, how chats pick a server) before
     building it; the client launch chat owns `run.ps1` and `setup/`: message it and agree on the change;
   - build, then prove it: one bot test on each server at the same time, both pass, neither disturbs the other;
   - write in `deploy/quest-chats/README.md` ("Servers" section) which lanes use which server.
6. **The map editor and the custom-map switch (D-QC3, D-QC4).**
   - Download Canary's Map Editor v4.0 (`https://github.com/opentibiabr/remeres-map-editor/releases/download/v4.0/canary-map-editor-v4.0-windows.zip`,
     130,211,626 bytes) to `tools/rme-4.0/` (git-ignored; check `.gitignore`), with a `SOURCES.txt` (URL, size,
     sha256, licence: freeware EULA, local use only, never redistributed). Point it at `client/assets` (15.11.c9d1cf)
     and `server/data-otservbr-global`; set its screenshot folder to `logs/rme-screens/`. Open the main map
     **read-only** once to prove it loads (watch RAM).
   - Switch the custom maps on, safely:
     - rename OTServBR's `world/custom/otservbr-custom*` files with a `#` prefix (Canary skips them) in `server/` and,
       if they exist there, `deploy/server-overrides/`;
     - `toggleMapCustom = true` in `deploy/config-settings.lua`, then `deploy\apply-config.ps1` (never edit
       `server/config.lua` by hand);
     - make sure our future map files reach git and the VPS: `.gitignore` ignores `*.otbm` today, so whitelist
       `world/custom/lunaris-*.otbm` and `world/custom/real-*.otbm` (both copies); check that
       `deploy/build-bundle.ps1` and `deploy/linux/install.sh` carry `world/custom/` (they may assume the main map
       comes from `mapDownloadUrl`): message the VPS deploy chat if it exists, and record it as a Phase 6 row if not;
     - a tiny test map first: `world/custom/lunaris-test.otbm` with one tile in a free pocket (G-mapspace) to prove the
       loader, spawn and NPC files and our login guard (`tibiaot_map_fixes.lua` moves players at x < 5000 and
       y < 5000, so stay inside the real world's coordinates); then remove it (or rename with `#`);
     - restart, the startup log shows no new warnings, `tools/mapaudit` is clean, both clients connect;
   - one PATCHES row, the tracker's "Blocked" table: MAP-015 and the Duelling Arenas' PvP squares now have a path
     (custom map files), recorded there, not built here.
7. **Truth sheet template**: `deploy/quests/truth/TEMPLATE.md` (missions, NPCs and keywords, Quest Log states, items
   and positions, creatures and bosses, rewards, gates and timers, sources with revision dates, differences found in our
   code, open questions), plus one filled example for a small P0 quest (Captain Iglues Treasure Quest or another
   S-sized one): truth sheet, static check, walkthrough test, register row VERIFIED. This proves the whole pipeline.
8. **The LunarisOT storage block** for Track B (plan 6.3): choose a free documented range with
   `tools/storage-check.php` (DUMP_PATHS) and a read-only database check, write it into `storages.lua`'s header as
   `LunarisOT = {}` (both copies), PATCHES row. C1 and C3 use it.

## Rules

`deploy/quest-chats/BATCH-RULES.md` applies in full (server sharing, files, commits, texts, downloads, secrets). Also:
- This chat may change `deploy/config-settings.lua` (the custom-map switch only), `.gitignore` (the whitelist only),
  the landing pillar and the two marketing texts (D-QC16 only). Nothing else outside quest tooling.
- No quest fixes here (they belong to the batches), except the one example in step 7.

## At the end

- The tracker: the Q0 row done with commits; the D-QC answers; the "Quests and custom content" findings this chat
  closed or found; a session-log row.
- `deploy/quest-chats/README.md`: mark Q0 done; the "Servers" section; anything the next chats must know (paths, how to
  run the audit and the runner).
- Memory: map-and-content-tooling (the editor's paths, the switch-on, the second server), tibiaot-project-basics
  (the new checks), quest-bot-testing (the runner).
- A short summary in plain words: what is ready, how other chats use it, what is left, the decisions still open.
