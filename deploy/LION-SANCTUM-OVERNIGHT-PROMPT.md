# Overnight prompt for the Lion Sanctum chat

Written 2026-10-01 at the end of chat 5: the version of `LION-SANCTUM-CHAT-PROMPT.md` to run while the owner sleeps
(Opus 5.5, max effort). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). I am asleep while you work and will read your
results in the morning. Your job: build the real Tibia quest **An Ancient Feud** (Grimvale Quest) so the **Lion
Sanctum** opens, completely and tested. The full brief, research and positions are in
`deploy/LION-SANCTUM-CHAT-PROMPT.md`: read it first and treat it as the task; this prompt only changes how you work while
I'm away. Then read `deploy/LAUNCH-PLAN.md` (Part D row of 2026-10-01, the N4 row, Moon Hunts findings, D37, D38),
`deploy/PATCHES.md`, and your memory notes (tibiaot-project-basics, n3-dialogue-workflow, canary-engine-pitfalls,
delegated-decisions, npc-audit-sources).

**I'm delegating the decisions for this chat.** You have my permission to approve any recommended option based on
educated decisions, keeping the well-being of the project in mind, as long as it is not dangerous. Do not use
AskUserQuestion (it would block until morning). At every point where the brief says 🛑, take the option you would mark
"(Recommended)", note it in `deploy/LAUNCH-PLAN.md` as "decided for the owner (delegated 2026-10-01), to confirm", and
carry on. Never do anything risky or hard to undo: no downloads or installs, no `.otbm` edits, no engine C++, no 15.13+
packets, no deletions of data, nothing sent outside this PC. If a stage would need one of those, don't do it: record it
as blocked with the reason and move on to the next stage.

**Order of work:**
1. Check the state: `git status` clean, `ListAgents` (if another chat uses our Canary, message it before any restart),
   and leave the owner's separate engine project alone (memory note owner-engine-side-project).
2. Verify the open points the brief lists under "Not yet confirmed" (investigation places, stonepile, statue item and
   position, Heliodor's room, A Skull's night window, greetings, the Lion Ring moveevent) against TibiaWiki, the
   transcripts and our map (`tools/mapaudit`, BOX/NEAR modes). Firecrawl and the TibiaWiki API are fine for reading.
3. Write the design to `deploy/LION-SANCTUM-DESIGN.md` (stages, NPCs, items, storages from the free range 45154-45179,
   doors, kill counter, quest log, tests, and every choice you made for me), then build it.
4. Build stage by stage, each with its own bot test and its own commit: Daniel's `lion` keyword and Domizian; the
   investigation; A Skull; Rhargu and the cask chain (egg on the campfire, net on cave rats, salt, the cask states);
   the torch, the phrase door and the petals on the mosaic; the 300-kill counter (reuse the Moon Hunts kill-credit
   rule); the Lion Ring and the column; the statue, the boss items and Heliodor; Domizian's ending, his trade by stage
   and the shortcuts; the door/storage fixes; the quest log.
5. At the end: the whole quest from start to finish in one bot run, then the regression set below.

**NPC lines:** exactly as in the transcripts (`deploy/n3/*.json` + `tools/npc-audit/n3-apply.php`, the
`IsleOfDestiny.dialogue` helper for question chains). Where no source has a line the quest needs in order to work, write
the shortest line that fits, in that NPC's voice, mark it as ours in the spec's `source` note, and list it in the
summary for me to approve. Don't invent lore or extra lines beyond that.

**Keep the test bot alive.** Chat 5 lost Bot Tester 1 three times at Percht Island. Before the first test, record its
level, experience, health, mana and capacity; never leave it standing in a hunting area (werehyaenas, werelions, the
boss rooms); test kill credit by creating a creature next to the bot and killing it from Lua with the bot as the killer;
restore the bot to its recorded state at the end and say so in the summary.

**Checks before you finish (all must pass, or say exactly what failed):** startup 0 warnings;
`tools/storage-check.php` 0 missing; every new test green; `deploy/tests/npc-regression.ps1` (whole set) green;
`p3_moon_hunts` (the Werelions and Werehyaenas hunt now reachable through the sanctum; update its note and test);
`scripts/web-crawl-test.ps1` 0 problems if any website text changed.

**If the quest is done and tested with time left:** the Phase 6 "Upstream sync" datapack items in `LAUNCH-PLAN.md`
(#4034 the four reversed item ranges in items.xml, then `tools/item-articles.php`; #4133 correct the PATCHES row about
the eating sounds), each with its own commit and test. Nothing else.

**Finish:** PATCHES rows for every change, tracker rows (the Lion Sanctum row, the N4 row, Moon Hunts, a session-log
row), memory notes for anything a later chat must know, and a short plain summary as your last message: what is done
and tested, what is blocked and why, every decision you made for me (to confirm), every line you wrote yourself, and
the bot's state.

Hard rules (as always): datapack changes in both `server/` and `deploy/server-overrides/` (`tools\copy-to-overrides.ps1`)
with a PATCHES.md row; config values only via `deploy/config-settings.lua` + `deploy\apply-config.ps1`; a missing map
object is created from Lua at startup, never in the map file. Test accounts in `setup/` (never print passwords); bot
tests one per `run.ps1` call; never pipe or redirect `run.ps1` or anything that starts canary.exe (Start-Process with
output files); pick our canary.exe by path. One commit per change with `git commit -F` and a BOM-less UTF-8 message file,
staging only your own files. In-game texts: headings, blank lines, at most 30 letters a line, plain words. Anything not
fixed on the spot goes into the tracker as a finding. Quality over speed: there is the whole night.
