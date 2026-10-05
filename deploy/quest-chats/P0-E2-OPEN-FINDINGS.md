# Prompt P0-E2: finish what P0-E left open (deep research, quest fixes, the engine bugs)

Written 2026-10-05 by the P0-E chat at the owner's request: "fix the things you left as is. For things like Omruc's
treasure-room, let's do some solid deep research ... possibly even search Crystal Server ... or other resources to get
the answer. If not, as a last resort we will do it our way while keeping in line with Tibia style ... Make sure we are
thorough with fixing the engine bugs and we are careful to communicate with other chats so we don't conflict."
Order of all chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Open research whose answer may not exist, engine C++ under D65, and
  fixes in quests that later batches own: each needs judgement, not a plan to follow.
- **Order:** after P0-E (done 2026-10-05). Best **before** the batches that own some of these quests start (P0-C2,
  P0-G, P1-D, P1-G2, P2-C1, M1); if one of them is already running, agree per quest with that chat (see "At the start").
- **Side by side:** desk research and Lua work run beside any chat. The engine part puts a new canary.exe on **both**
  test servers (server 2 copies server 1's exe when it starts): announce it and install it only when no chat is
  testing. Not beside R1 (beta readiness, which needs the build unchanged).
- **Owner:** a short start (four questions), then only for "ours" choices and the soak test (pause your side-project
  engine).
- **Estimated work:** about 14-22 h (research 4-6, quests 5-8, engine 5-8).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/P0-E2-OPEN-FINDINGS.md in full and follow it exactly: everything below the "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents and messages to the other chats, the reading list, the four questions), then do parts A to E in order. Research before fixing, every fix tested and committed before the next, and talk to the other chats before every restart, engine install or shared-file edit.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs, client
15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14 Nov). The P0-E chat (2026-10-05) verified In
Service of Yalahar and The Ancient Tombs and fixed every item of its batch, but left some things as they were because
no source settled them, or because they belong to later batches or to the engine. **This chat finishes them.** The
records you start from:

- `deploy/LAUNCH-PLAN.md`, "Quests and custom content", the row "Findings (P0-E known-bug sweep, 2026-10-05)":
  findings **(26)-(34)**; and the row "Findings (Lion Sanctum follow-up chat)": engine findings **(8), (9), (10)**.
- The truth sheets `deploy/quests/truth/in-service-of-yalahar.md` and `the-ancient-tombs.md` ("Our Code Compared",
  "Open Questions"), and `quest-log-lint-p0e.md`.
- P0-E's rows in `deploy/PATCHES.md`; its tests `deploy/tests/isoy_*.lua`, `tombs_full.lua`, `p0e*.lua`,
  `qw_lib.lua`; its playtest sections in `deploy/QUESTS-PLAYTEST.md` (7-9).

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with
AskUserQuestion: recommended option first, plain words.

## At the start

1. Read `deploy/quest-chats/BATCH-RULES.md` in full and do its "At the start" steps: read out my open to-dos briefly
   (LAUNCH-PLAN "Owner to-do"), `ListAgents`, and **message every busy chat**: who you are (P0-E2), what you will
   touch (the quests and files below, `data/libs/functions/quests.lua` if I say yes to (31), the engine diffs), that
   you will build and install a new canary.exe later, and ask them to tell you their test times and restart plans.
2. Read the records listed above, then the memory notes `quest-bot-testing` (the P0-E block: `qw_lib`, teleport and
   KV restore traps, byte-exact blob staging), `canary-engine-pitfalls`, `npc-audit-sources`, `map-and-content-tooling`.
3. **Who owns what:** findings (26)-(30) point to later batches (P0-C2 Postman, P0-G Omrafir, P1-D Zoltan, P1-G2
   Shargon, P2-C1 Lion's Rock, M1 the Slippery Northern Pike, and a raid/boss chat for the Pale Count). Check the
   register's batch table and `ListAgents`: if that batch's chat is running or done, **do not fix it here**: send it
   the finding and what you found, and agree in writing who fixes what. If it has not started, fix it here and write
   "fixed by P0-E2 (date, commit)" into that quest's register row, so the batch starts from it (the register wins over
   the generated batch prompts).
4. `git log --oneline 16ebd412..HEAD` and `git status`: what changed since P0-E, and which uncommitted files belong to
   other chats (never stage them).
5. **🛑 The four questions** (one AskUserQuestion round; recommended first):
   - (31) The Quest Log: list finished missions as "(completed)" the way real Tibia does (recommended), built in
     `data/libs/functions/quests.lua` so it works for every catalog at once and checked catalog by catalog; or leave it.
   - Engine: fix the Tibian clock drift (9) and the level 8/9 quirk (10, D42 "must not stay") now, as diffs under D65
     (recommended); or keep the Lua guard and the drift.
   - The research rule for dead ends (recommended): when no source answers, the choice follows CipSoft's own pattern
     for the same thing elsewhere, is marked "ours" in the truth sheet and code, and goes on the Owner to-do for you to
     confirm; nothing invented where a pattern exists.
   - If the Owner to-do's "Depot size" is answered by then: include it in the engine part (a gameplay change, so only
     with that answer); otherwise leave it.

## Part A: deep research first, then the fixes (findings (33) and (34))

Research rules for every question below: CipSoft's game at 15.11 is the truth (builds up to 14 Oct 2025; use page
revisions from before that date). Look in this order and **write every source you checked into the truth sheet**,
found or not (`Sources` and `Open Questions`):

1. **TibiaWiki EN** (the MediaWiki API, `rvstart=2025-10-14`): the quest page and `/Spoiler`, each tomb's or NPC's own
   page, the item pages, **talk pages and old revisions** (`rvdir`, history), the `Mapper Coords` the pages give.
   Spoiler pictures (maps, puzzle images): `static.wikia` answers 403 to a direct visit, so open the
   tibia.fandom.com page in the browser pane and look at the pictures there (memory `quest-bot-testing`: an injected
   overlay to crop and scale them).
2. **TibiaWiki BR** (tibiawiki.com.br; firecrawl or the browser) and other language wikis (Polish, German), which
   sometimes keep details the English one dropped.
3. **TibiaMaps** (`reference/tibiamaps/`: markers, and the map pictures of the floor) for what CipSoft's map shows
   around the spot.
4. **Crystal Server**: its map (`reference/crystalserver/extracted/4.1.7/`; `tools/mapaudit` reads it), its datapack
   scripts (`reference/crystalserver/`), **its GitHub issues and pull requests** (search the quest, the NPC, the
   coordinates); then upstream Canary and OTServBR issues/PRs, OTLand and TibiaKing threads, older real-map datapacks
   that are readable on the web (reading is fine; **a download needs my OK first**, memory `no-implicit-downloads`).
5. **Videos and transcripts**: YouTube walkthroughs of the quest (titles, descriptions, comments, chapter lists,
   auto-transcripts where the page offers them), `s2ward/tibia` transcripts (memory `npc-audit-sources`).
6. **Decision:** two independent sources agree: follow them. One credible source: follow it and say so. None: the
   research rule from question 3 above (CipSoft's own pattern, marked "ours", Owner to-do).

**A1. Omruc's treasure-room exit** (finding (34)). On our map and on Crystal Server's, the treasure room beside Omruc
(sarcophagus 33186,33010,14) has its exit teleport at 33187,33015,14 leading to the Shadow Tomb's entrance
(33250,32832,8). The other six treasure rooms' exits lead to their own tomb's entrance (Vashresamun's is confirmed by
TibiaWiki's spoiler). Find where Omruc's leads in the real game (the Peninsula Tomb's entrance is about 33025,32868,8;
TibiaWiki "Peninsula Tomb" 129.2,128.102,7). The fix is a startup map fix (`scripts/globalevents/tibiaot_map_fixes.lua`,
`Teleport(item.uid):setDestination`, only when the teleport still has the old destination; the main .otbm is never
edited), with a test.

**A2. Dipthrah:** which seven of his eleven levers (aid 12122, positions in `lib/quests/the_ancient_tombs.lua`) must
face right (the spoiler's picture "Dip Pic02.JPG" marks them; we count any seven), and his **door riddle**: TibiaWiki
says to walk through eight doors in order (endless, pale-faced, deceased, unholy, doomed, righteous, sharpened,
mortal), OTServBR makes the player *use* eight signs (aid 40032-40039, `actions_dipthrah_signs_doors.lua`). Find what a
wrong door does in the real game, look at the doors on our map beside those signs (`tools/mapaudit` DUMPBOX), and
build the real mechanic if the map has the doors; also the book "Ancient Tombs" and the Poet Laureate achievement the
spoiler mentions (do we have both, and how is the achievement earned).

**A3. Vashresamun's instruments:** the order in the spoiler's picture "Vashresamun puzzle.jpg" against ours (3255,
3261, 3258, 3260, 3257 in `actions_ruins_instruments.lua`).

**A4. The tombs' map mechanics**, checked with the bot (one-tick visits, `qw_lib`, never inside a pharaoh's room) or
GOD's client: Mahrdis' purple fire (300 damage, "cold" squares), Morguthis' trapdoors, rope holes and the seven blue
flames' places (50139-50145), the deathslicers that cannot be killed, Omruc's invisible maze route (the red fires),
Rahemos' coin path over the lava. Fix what does not work as TibiaWiki describes; extend `tombs_full.lua`.

**A5. The Ancient Tombs' Quest Log texts** (OTServBR's; TibiaWiki says the quest has a log): look for the real texts
(videos showing the Quest Log, TibiaWiki BR, forum posts). Replace them where found; otherwise leave them and say so.

**A6. In Service of Yalahar** (finding (33)):
- The three lines no source had: Palimuth after warbeasts ("Rumours travel fast in Yalahar. ..."), Azerus after the
  weapon crystal ("I'm impressed by your support for our cause. ..."), Azerus' reward line ("Great work, take this
  outfit ..."). Also: on Azerus' side, who gives the outfit and the treasure room after the last fight, Azerus or
  Palimuth (TibiaWiki's bad-side end says "needs to be added").
- Mr. West: TibiaWiki says the bad way is decided by killing at least one of his men before talking to him; ours by
  the door used (`actions_mr_west_door.lua`, `mr._west.lua`). Find which creatures are "his men" (his building's
  spawns) and build the real rule (a kill counted during mission 4) with a test; keep the doors as the way in.

## Part B: the quest findings routed to other batches ((26)-(30))

Only those whose batch has not started (At the start, step 3). For each: the facts from the sources (Part A's
rules), the fix, a test (`deploy/tests/p0e2_*.lua` or an extension of the quest's test), the quest's register row
("fixed by P0-E2"), a PATCHES row.

- **(28) The Postman's Mission 07 count** (Kevin wants 8, six measurements reach 7; Lokur, Kroox and Ninos check the
  wrong flags): which NPCs measure the player in the real game and in which order (TibiaWiki's spoiler and the NPCs'
  transcripts).
- **(29) Lion's Rock:** `scripts/actions/other/gems.lua` puts the questline back to 6 whenever a gem is used anywhere.
- **(30) Zoltan** resets the Mage/Summoner headgear mission to 0 when he gives the addon (the finished mission vanishes).
- **(26a) Death Priest Shargon** (Dark Trails): his vanish on Wild Growth or Magic Wall and the 20-30 Death Reapers,
  his minions' evolution into Necromantic Energy; "Death Reaper" needs a monster file: research its health,
  experience, attacks (TibiaWiki EN/BR give resistances but no health; look at videos, fansites, Crystal Server);
  last resort: numbers in line with the creatures it resembles, marked ours. Register the creature events on the
  monsters (`ShargonGrowthCheck`, `NecromanticMinion`), with our map's positions (the script's 176,386,7 is not our map).
- **(26b) Omrafir's split** into Hellfire Fighters (`OmrafirExplode` on no monster, "Omrafir2" missing), **(26c) The
  Pale Count's** descent to the mirror (32972,32418,15; "the pale count2"), **(26d) the Slippery Northern Pike**
  (Quirefang; the type is missing: Crystal Server may have it).
- **(27)** The two unused summon spells: "Chest Guard" (no real creature, an invented line): empty stub, as P0-E did
  for dead scripts; `mindmasher_summon.lua` stays for P2-I2 (the Hive boss is missing).

## Part C: the Quest Log "(completed)" (finding (31)): only after my yes

OTServBR hides a mission once its storage passes the end value (`Player.missionIsStarted`), and many quests keep
every mission on one storage, so only the current step shows; real Tibia lists finished missions as "(completed)".
Change it in `data/libs/functions/quests.lua` (one place for every catalog), then check every catalog: the Quest Log
test from P0-E (`p0e2_quest_log`) extended, `tools/quest-audit` 0 new, and the Quest Log seen in the Standard Client on
a character with finished quests (ask me to look in my client if a check needs a person's eyes).

## Part D: the engine bugs (D65: "C++ where truly necessary", done the safe way)

**The rules (D65, LAUNCH-PLAN Decisions):** one small diff per bug in `deploy/canary/fixes/` made with
`deploy/canary/make-fix.ps1` (`-Start -Name <name> -Files ...`, edit under the work copy, then `-Name <name>`);
`server\src` itself is never edited; the build `deploy/canary/build-canary.ps1` (into `deploy\out\canary-build`, never
over the running server); protocol 15.11, the Standard Client, saves and the database stay compatible; a PATCHES row,
a tracker line and a test per diff; the previous exe kept for a rollback (`server\canary-before-<name>.exe`); each
change named in your summary. Names: the next free letter series after the newest file in `deploy/canary/fixes/`
(it was `h01-coins-one-step.diff`, the payments chat's, on 2026-10-05: ask before taking a letter).

**Before building:** `deploy/canary/fixes/` may hold another chat's diff that is not committed yet (h01 was the
payments chat's): the build applies every diff in the folder, so ask its chat whether it is final; never ship an exe
that drops or half-includes another chat's fix.

- **D1. (32) Titles re-stamped at every login** (`src/creatures/players/components/player_title.cpp`,
  `src/io/functions/iologindata_load_player.cpp`): `checkAndUpdateNewTitles` runs before `loadUnlockedTitles` fills
  the list it checks, so every qualifying title gets the login's time again, and the list can hold a title twice. Fix
  the order (load, then check) and the duplicate. **Check the same pattern** in the badges
  (`checkAndUpdateNewBadges` right before it), the achievements, and any other "check then load" step in the login
  path. Test: a title's stored date unchanged across two logins of a bot (keep the first value in a Lua global between
  two run.ps1 calls, no restart in between), and no duplicate in the Cyclopedia list.
- **D2. (8) `player:removeReward(id)`** reads the reward id as 32 bits but ids are 64-bit timestamps (it never
  removes a reward); and Lua cannot move items out of a reward container (tests need both: the An Ancient Feud boss
  test leaves a reward behind).
- **D3. (9) The Tibian clock** starts without the real seconds and loses about 10 s an hour (time-of-day content runs
  up to ~5 minutes late before the 06:00 restart): only with my yes from the start.
- **D4. (10) The level 8/9 quirk** (owner D42: "it must not stay"; read the finding and the Lua guard it names): fix it
  in the engine, keep or remove the guard with a reason; and write the upstream report text in `deploy/upstream/`
  (posting it is mine).
- **D5. A sweep for other open engine bugs:** the tracker's findings marked "Engine", the Blocked section, and
  `canary-engine-pitfalls`. List each with a recommendation; fix the ones that are clear bugs with no change to how
  the game plays; ask me about the ones that change gameplay (the depot size only if I answered it).

**Proving the build (D65's checks), in this order:** the quest regression on server 2
(`deploy/tests/quest-regression.ps1 -Server 2 -Full` plus the P0-E tests); the client suites that only run on server 1
(wheel, forge, Helper; their scripts and how to run them: `deploy/WHEEL-ENGINE-PLAN.md` and the tracker's Phase 4
rows), **after agreeing a time with every chat that uses server 1**; `p1_commands`; `tools/storage-check.php` 0; then
the **soak test** `scripts/soak-test.ps1 -Minutes 10 -Bots 10` (ask me first to pause my side-project engine, memory
`owner-engine-side-project`). **Installing:** message every chat, wait until no test runs on either server, stop
server 1 (Canary saved), `build-canary.ps1 -Install` (or copy the exe, keeping the old one), start it, restart server 2
so it picks up the exe, check both startup logs for 0 warnings, tell every chat it is done.

## Coordination (stricter than usual: this chat touches files other chats own and both servers)

- Before every Canary restart, engine install, edit of a shared file (`storages.lua`, `items.xml`, the Quest Log
  catalogs, `quests.lua`, `PATCHES.md`, `LAUNCH-PLAN.md`, the register, the monster and NPC XML files) and before
  touching a quest another batch owns: `ListAgents` and a message to the chats that could be affected; wait for the
  busy ones to answer before a restart.
- One `run.ps1` at a time per server; count `setup\bot.php` processes first (never print command lines); use server 2
  for quest tests unless the README's lanes say otherwise, and say which server in every message.
- Shared records: stage only your own lines. When the Edit tool says a file was "modified on disk", another chat has
  uncommitted lines in it: build the blob byte-exact (`cmd /c "git cat-file blob HEAD:<path> > file"`, edit in PHP,
  check `git diff --no-index --stat`, then `hash-object -w` + `update-index --cacheinfo`) or use
  `tools/git-stage-rows.php`. Never `git add` such a file.
- When you hand something to another chat (a finding for its batch, an engine change it must know), write it in the
  message **and** in the register row or the tracker, so it survives that chat's context.

## Done when

- Every finding (26)-(34), (8)-(10) and (31) is fixed and tested, or its row says exactly why not (handed to a named
  chat that agreed, an owner decision, or "no source; ours" with my confirmation on the Owner to-do).
- The truth sheets' "Open Questions" are answered with their sources; `tombs_full`, `isoy_palimuth`, `isoy_azerus` and
  every new test pass; `tools/quest-audit` 0 new; storage-check 0; a clean restart of both servers logs no warnings.
- The engine diffs pass D65's checks (the regression, the client suites, the soak test) and are installed on both
  servers with the old exe kept.
- BATCH-RULES "At the end" is done: PATCHES rows, the tracker's findings marked done with commits, a session-log row,
  `deploy/QUESTS-PLAYTEST.md` for anything I should try, the Owner to-do for every "ours" choice and decision, memory
  lessons, and a short summary in plain words (what is fixed, what each engine change does, what is left and whose it
  is).
