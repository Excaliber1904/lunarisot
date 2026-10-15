# Rules for Every Quest Chat (Track A batches, and the quest parts of C3, M1, X1)

Written 2026-10-04 by the quest research chat. Every batch prompt in `deploy/quest-chats/batches/` tells its chat to
read this file in full and follow it. The plan behind it: `deploy/QUESTS-AND-CONTENT-PLAN.md`; the register:
`deploy/quests/QUEST-REGISTER.md` (one row per real quest).

The owner's words for this project: stability, accuracy, quality, player immersion and Tibia identity. Quality over
speed: a quest is done when its walkthrough test passes, not when its code looks right.

## At the start (every chat)

1. Briefly list the owner's open to-dos (memory: owner-reminders; the tracker's "Owner to-do").
2. `ListAgents`. Message every busy chat that may use the local server (the game content chat, the client launch chat,
   other quest batches, C3, M1, X1): who you are, your batch, the files you will touch, and ask when Canary restarts
   and test runs suit them. If a chat is in a step that must not be disturbed, do the work that needs no server first.
3. Read:
   - memory: MEMORY.md, then tibiaot-project-basics, quests-and-content-plan, map-and-content-tooling,
     quest-bot-testing, n3-dialogue-workflow, canary-engine-pitfalls, npc-audit-sources, ingame-text-style,
     say-lunarisot, track-unfixed-findings, delegated-decisions, use-existing-resources;
   - `deploy/QUESTS-AND-CONTENT-PLAN.md` sections 3 (principles), 4 (Track A), 6 (technical), 7 (writing style);
   - your batch prompt in full, the register rows of your quests, and for each quest its record in
     `deploy/content-research/records/` (search the quest name) and its row in `deploy/content-research/H3-register.json`;
   - `deploy/LAUNCH-PLAN.md`: the Owner to-do, the D-QC row, the "Quests and custom content" section, the session
     log's last rows.
4. 🛑 **Open decisions:** if a D-QC decision your batch needs is still "to confirm" (your prompt names them), ask the
   owner with AskUserQuestion first (recommended option first, plain words). If the owner is away and has delegated,
   take the recommendation and mark it "to confirm" (memory: delegated-decisions).

## How to work on one quest

1. **Truth sheet first** (`deploy/quests/truth/<quest-slug>.md`, from the template the Q0 chat made; make it if it
   does not exist): what the quest is in real Tibia **at 15.11**:
   - missions and their order, NPCs and keywords, Quest Log states (titles and texts), items and positions, creatures
     and bosses, rewards (items, outfits, addons, mounts, achievements, access), level and other gates, timers;
   - sources: TibiaWiki `<Quest>` and `<Quest>/Spoiler`, NPC `<Name>/Transcripts` (MediaWiki API with plain
     Invoke-WebRequest: `https://tibia.fandom.com/api.php?action=query&prop=revisions&rvprop=content&rvslots=main&format=json&formatversion=2&redirects=1&titles=A|B`),
     TibiaWiki BR as a second opinion, CipSoft's own NPC data in our client (tools/npc-audit), TibiaMaps markers
     (`reference/tibiamaps/` if the Q0 chat downloaded it), s2ward transcripts, a video when sources disagree;
   - if TibiaWiki's current page describes a later change (post-15.11), use the page revision from before
     14 Oct 2025 (the API's `rvstart`/`rvlimit` give old revisions) and say so in the sheet.
   - how the game behaves (a timing, a rule, a mechanic): search TibiaWiki's `Updates/` pages and tibia.com news too
     (CipSoft's own change history) before writing "no source", and a "no source" line names what was searched (L82:
     "No source gives CipSoft's pause" missed "Updates/10.36", where NPC answers came at once from 2014 on).
2. **Static check** with `tools/quest-audit` (Q0 builds it; until then the scripts in
   `deploy/content-research/tools/coverage-harness/`): Quest Log states, storages, action/unique ids on our map,
   creature names, NPC keywords, dead ids. Note every red flag in the truth sheet.
3. **Compare our code with the truth sheet**, then with outside code if the register names any:
   - Crystal Server at `reference/crystalserver/` (tag 4.1.7 = protocol 15.11, our item ids; `main` may use newer
     ids); Canary PRs and issues named in the register;
   - **port and verify, never paste**: every item id exists in our `server/data/items/appearances.dat`/items.xml,
     every position and action/unique id exists on OUR map (`tools/mapaudit`; Crystal's map differs), every Lua
     function exists in Canary v3.6.1 (Crystal-only APIs such as `addDialogOptions` are rewritten), storages fit
     `storages.lua` without clashes (`tools/storage-check.php` = 0);
   - rewrite into our structure: our Quest Log catalog (`lib/core/quests/catalog/`), our NPC files and N3 specs
     (`deploy/n3/`, `tools/npc-audit/n3-apply.php`), `startup/tables/*` for chests, doors, levers, teleports.
4. **Fix or build** the smallest correct change. Map gaps:
   - small ones (a missing item, an action id, a teleport destination) from Lua at startup, the way
     `tibiaot_map_fixes.lua` and An Ancient Feud do;
   - anything that needs new tiles goes to a map chat (C2, M1, X1) as a finding, unless your prompt says otherwise.
     Never edit the main `.otbm`.
   - C++ only under D65 (truly necessary, one small diff with `deploy/canary/make-fix.ps1`, a test, a rollback);
     tell the owner first if it changes gameplay.
5. **Test like a player:**
   - one walkthrough test per quest, end to end (`deploy/tests/<prefix>_full.lua` plus step tests where useful), using
     the af_lib / rm_lib patterns (memory: quest-bot-testing): one-tick visits, NPCs moved to the bot, kills from Lua
     with the 1-damage credit trick, GOD's client for spoken phrases, the Quest Log checked at every step, rewards
     checked, boss timers checked;
   - snapshot Bot Tester 1 before (`deploy/tests/bot_snapshot.php save`) and compare after; put everything back;
   - endgame quests: raise the bot's level for the test only (`rawset(Player, "getLevel", ...)` for the bot) and put it
     back; real boss kills write permanent Bosstiary/Hall of Fame records, so use the af11 method on a boss that crosses
     no Bosstiary step, or unit-test the loot rule;
   - add the test to `deploy/tests/quest-regression.ps1` (Q0's runner);
   - **what the player sees in a talk** (the owner's playtest of 2026-10-14, playtest chat A; memory
     `tibia-quest-mechanics`): a long answer comes in parts 2 s apart (the NPC library: `NpcTalkPace`, D107; *2026-10-15: D113 replaces it, every
     part at once as in 15.11, built by chat G*; quest code
     that says several parts uses `npcHandler:say({ ... })`, never several says in a row); every word of a line that
     leads on is in `{braces}` (CipSoft's where TibiaWiki records the line, else the words the same NPC answers: D108;
     N3 specs through `tools\php\php.exe tools\npc-audit\n3-marks.php fetch` and `apply`, which `n3-apply` requires; a
     library's own lines: `n3-marks.php lua <repo> server/<file>` for TibiaWiki's marks, the rest by hand with the same
     rule); "Your questlog has been updated." once a change, right after the NPC's line that made it (the library does
     it for the catalog's keys; progress kept in KV calls `player:sendQuestLogUpdate()`). The walkthrough counts that
     message at every step (`deploy/tests/cs8_full.lua` shows how);
   - **a hand-in takes the item**: `removeItem` with the count, its result checked, before the stage moves or the reward
     comes; an item the next step uses stays, with the reason in the truth sheet and the audit's baseline note;
   - **every object the spoiler names exists** on our map or from the quest's startup Lua, each square checked with
     `tools/mapaudit` (NEAR, DUMPBOX): never "not needed" in a design;
   - **an item used "on" something works with a real client**: the client sends a target only for items with "use
     with" (the appearance's multiuse flag); one use per quest item by a real client (`"@use 65535,0,0,<id>,0"`:
     `km6b_wine_*` and `cs9_symbol_*` show how);
   - **money, items or progress in an NPC's talk also get a standalone test with the real NPC file** (LuaJIT with the
     real library: `deploy/tests/pa5_npc_files.php`), so the cases a bot cannot safely carry (gold, a stack of paws) and
     words sent at once are tested too;
   - the quest audit's `pitfall-npc-no-highlight`, `pitfall-handin-kept`, `pitfall-kv-progress-no-log`,
     `pitfall-npc-no-talk-check` and `pitfall-alias-before-answers` list what is missing: "0 new problems" before the
     batch's commit.
6. **Record** in the same commit as the fix:
   - the register row: Status (VERIFIED only when the walkthrough passes), Test, Commit; correct its tier, effort or
     gap text if the truth turned out different;
   - a `deploy/PATCHES.md` row (with credit when ported: "ported and adapted from Crystal Server PR #n by <author>
     (zimbadev/crystalserver, GPL-2.0, commit <sha>); checked against TibiaWiki <page> (facts only)");
   - anything not fixed goes into `deploy/LAUNCH-PLAN.md` (memory: track-unfixed-findings).

## Sharing the server (one local Canary, one Bot Tester)

- **Restarts:** `ListAgents` and a message to busy chats before every Canary restart; ask the owner once whether they
  are playing on the local server; pick our canary.exe by path (`server\canary.exe`; another canary.exe on this PC is
  the owner's side project); avoid 06:00-06:10 (the server save restart). If the Q0 chat set up the second test server
  (D-QC25), use the one your prompt or the README assigns to you.
- **Test runs:** only one `run.ps1` at a time per server. Before each run, count the php.exe processes whose command
  line contains `setup\bot.php` (print the count only, never the command lines: they hold passwords). One test per
  `run.ps1` call; never pipe or redirect `run.ps1`; start wrappers with Start-Process and output files.
- **Bot Tester 1:** record its state first, never leave it in a hunting area, never let it die, restore it at the end
  and compare with the database. Use the test accounts in `setup/`, never the owner's characters.

## Files and commits

- Every datapack change goes in `server/` **and** `deploy/server-overrides/` (same path; `tools\copy-to-overrides.ps1`),
  with a `deploy/PATCHES.md` row. LF line endings: check `git diff --stat` after each edit (the Edit tool flattens
  mixed line endings).
- **Shared files** (several chats edit them): `storages.lua`, `items.xml`, `otservbr-monster.xml`, `otservbr-npc.xml`,
  the Quest Log catalogs, `door_quest.lua`, `chest.lua`, `register_achievements.lua`, `deploy/PATCHES.md`,
  `deploy/LAUNCH-PLAN.md`, `deploy/quests/QUEST-REGISTER.md`. Re-read before editing, change only your block or rows,
  and stage only your own hunks (memory: tibiaot-project-basics: `git hash-object -w` + `git update-index --cacheinfo`,
  or the copy-and-`git diff --no-index | git apply --cached` method). Before every commit,
  `git diff --cached --name-only` must list only your files.
- One commit per quest (or per fix inside a quest), with `tools\git\cmd\git.exe` and `commit -F` (a BOM-less UTF-8
  message file), ending with the Co-Authored-By line the session gives you.
- Not quest chats' files: Canary's C++ outside D65, the login server, `deploy/config-settings.lua` (except Q0's
  custom-map switch), `key.pem`, `setup/`, `deploy/tests/run.ps1`, the client (`deploy/ltc`), `deploy/build-bundle.ps1`,
  `deploy/out`, the website (except W1). The new server (135.148.136.8): never connect to it.
- Secrets: never print or commit passwords, keys or tokens.

## Texts

- CipSoft's NPC lines are copied from the sources by script (N3 workflow), never retyped. Lines we must write ourselves
  (no source has them) are written in CipSoft's voice (plan section 7), marked as ours (N3 JSON `source`, the truth
  sheet, the tracker) and listed for the owner to confirm.
- Quest Log texts: CipSoft's where known; otherwise short, present tense, what to do next. In-game windows that are ours
  follow the owner's text style (memory: ingame-text-style). "LunarisOT", never "Lunara"; no "LunarisOT" in NPC speech.
- Server messages in CipSoft's form; use the shared chest-message helper once P0-E has made it.

## Downloads

🛑 Before downloading anything, tell the owner the source, the files and their size (open-source, reputable sources are
pre-approved in principle: memory use-existing-resources). Never use files from private servers or leaked datapacks.

## At the end (every chat)

- The register rows and the batch row (status, chat date, commits); the tracker's "Quests and custom content" section
  and findings; a session-log row with every commit; the Owner to-do for anything the owner must do (playtests,
  decisions, lines to confirm).
- `deploy/QUESTS-PLAYTEST.md`: add how the owner tries each P0/P1 quest you verified (who, where, level, what to say,
  what to see, how to reset).
- Memory: new lessons in quest-bot-testing, canary-engine-pitfalls or map-and-content-tooling.
- A short summary in plain words: what is VERIFIED now, what is left (with its register row), decisions waiting for the
  owner, how to try the quests.
