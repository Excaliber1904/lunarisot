# Prompt: R2, the leaking tests chat (twelve system tests back into their runner, with their put-backs)

Written 2026-10-16 by R1, the beta readiness chat, at the end of its task (owner D103: the next chats, each with its
model, effort and prompt). Why this chat now:

- **R1 put every test it could into a runner** (`deploy/tests/RUNNER-GROUPING.md`, its status block and the dated line
  under each section). Running them on server 2 with all ten Bot Testers snapshotted found **twelve system tests that
  leave the bots changed** (finding (5) of "Findings (R1, the beta readiness chat, 2026-10-16)" in
  `deploy/LAUNCH-PLAN.md`): a real reward-boss kill, experience, skills, outfits, weapon proficiency, a Store cooldown,
  Bot Tester 10's purchases. They are held out of `systems-suite.ps1` (its comment names them) and still in
  `tools/quality-gate/known-orphans.txt`. A test held out protects nothing (L06, L55).
- **The beta is Sat 14 Nov.** These tests cover systems D101 keeps at launch (Moon Hunts, the Hall of Fame, the Store,
  anti-bot, quality of life).

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high**. Tests only: no game file, no money path, no engine. The risk is the one R1
  met: a test that changes a shared bot. The snapshots of every bot and `deploy/tests/bot_restore.php` carry it.
  Fable 5.1 is not needed. About 6-10 h.
- **Order:** it can start now. Side by side with any chat that does not hold `systems-suite.ps1`; it uses server 2 and
  Bot Testers 1-4 and 10 in booked windows only.
- **Owner:** none at the start; a question only if a put-back needs a game change.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as R2, THE LEAKING TESTS CHAT. Read deploy/R2-LEAKING-TESTS-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the messages, the reading list). Then do parts A to D in order. Book every server window by message first, snapshot every bot you touch, and run scripts\quality-gate.ps1 before every commit. At the end, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack, our MyAAC website, our Go login server, MariaDB, the Lunaris Client (D104). The beta is Sat 14 Nov 2026.

This chat, **R2, the leaking tests chat**, gives twelve system tests the put-backs they lack, proves each with every Bot
Tester snapshotted, and puts them back into `systems-suite.ps1`. It adds no game feature and changes no game file.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option first,
plain words.

**The rules for this chat:**

- **Before every commit:** `powershell -ExecutionPolicy Bypass -File scripts\quality-gate.ps1` (the staged files); before
  your hand-over `-All`. A test that joins a runner leaves `tools/quality-gate/known-orphans.txt` in the same commit.
- **Yours while you hold them:** `deploy/tests/systems-suite.ps1`, the twelve tests and their wrappers, `deploy/tests/
  bot_restore.php`, `deploy/tests/bot_snapshot.php` (part C only, in a scratch copy first: lesson L83). Check `git
  status`, the board and the 6-hour rule first: the second quality backlog chat added `p2_vip`/`p2_vip_perks` rows to
  `systems-suite.ps1` (its part C2).
- **Servers:** server 2 only, in windows booked by message; one run at a time (the lease); never across 06:00.
- **Bots:** `bot_snapshot.php --server=2 save` for **every** Bot Tester (1-10) before your first run of a session; each
  candidate test runs **alone** first, with snapshots before and after, and joins the suite only when the compare is the
  same (R1's method: `run.ps1 -Server 2` for the one test, `bot_snapshot.php` save before and compare after for Bot
  Testers 1-4 and 10). When a run leaves a bot changed, put it
  back with `bot_restore.php` from the session's first snapshot, server 2 stopped (it refuses otherwise), dry run first.
- **Only free sources**; no Firecrawl, PixelLab, Weave or other paid tool; every subagent's prompt says so.
- **Tool traps:** memory `tibiaot-project-basics` and `quest-bot-testing`; lesson L19.

## At the start

1. Title your session "LunarisOT R2: the leaking tests". Read out the owner's open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (owns: the files above; uses: server 2, Bot Testers 1-4 and 10).
3. Read: `CLAUDE.md` sections 2-6; `deploy/tests/RUNNER-GROUPING.md` (its status block and section 10); the tracker's
   "Findings (R1, the beta readiness chat, 2026-10-16)" (5), (7), (8), (9); lessons L06 (its last "Seen again"), L31,
   L55, L83; memory `quest-bot-testing` (kill credit without a hit, the af11 method for a boss, outfits of the other sex).

## Part A: the kills and the experience

`p1_qol`, `p3_hof_record` (a real reward-boss kill: boss points, bosstiary, rewards), `p3_moon_hunts`,
`p3_moon_hunts_npc`, `p3_moon_hunts_shop`, `p3_antibot_botcheck`. For each: find what it changes (run it alone with
snapshots), put that back on every path (a kill credited without the bot's hit, `rm_lib`'s and `af_lib`'s ways; a boss
kill by the af11 method on a boss that crosses no bosstiary step, or the loot rule unit-tested; experience and level
through `removeExperience` and the level guard; outfits by `removeOutfit`/`removeOutfitAddon`), and prove it: the
compare differs on the old test file (a copy), is the same on the new one. `p3_moon_hunts`' performance check is the
Lua fixes chat's (finding (7)): leave its limit as it is, and note in its line whether it passed.

## Part B: the Store's leftovers

`p2_store_pay_first`, `p2_store_r2`, `p2_vip_website_race` (Bot Tester 1's purchase cooldown: keep and put back its
key-value row), `p3_antibot_multiclient` (Bot Tester 3's title), and the scripts `p2_store` and `p2_name_rules_store`
(Bot Tester 10's blessings, its Store summaries, its capacity; and finding (8), the Temple Teleport refused once). The
same proof each.

## Part C: the snapshot's login effects

Finding (9): `bot_snapshot.php` counts what a plain login changes (premium days kept at a year, a worn item's time,
prey and task lists rerolled, a non-permanent title taken back). Make those "info" (a scratch copy first, its test
`tools_bot_snapshot.php` extended: a change of each kind is info, a real change still CHANGED), so a compare fails only
for a test's own change.

## Part D: records and hand-over

- Each test into `systems-suite.ps1` and out of `known-orphans.txt` in its commit; one full run of the suite on server 2
  at the end (VERDICT PASS, every Bot Tester the same).
- The tracker: R1's finding (5), (8), (9) struck where fixed ("fixed by R2 in <commit>, test <name>, <date>"); your own
  findings with owners and severity; the session-log row; an Owner to-do only if something is the owner's.
- Lessons: a "Seen again" on L06 for each case; RUNNER-GROUPING.md section 10's status line.
- Board row to "Finished"; the next chats (CLAUDE.md, D103).

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (Astra 04 verify chat, round 3, 2026-10-08)` (7): `db-copy.php` copies every trigger into server 2's database (Low).
- `Findings (quality review 2026-10-06)` (16): tests that hurt the shared server (`math.random` swaps, a double callback, `n3_lib`, kept tries) (Low-Medium).
- `Findings (the quality gate chat, 2026-10-15)` (3): `setup-server2.ps1:127` and `release-server-run.ps1:181` overwrite their logs (L13) (Low).
- `Findings (R1, the beta readiness chat, 2026-10-16)` (2): Bot Tester 4 is level 51 with no blessings in both databases (note).
- `Findings (engine chat K, 2026-10-07)` (13): Canary's connection flood rule and the login server's busy answer trip the bot tools (Low).
- `Findings (the livestream viewer chat, 2026-10-14: its adversarial review and its runs)` (5): `d3_livestream.ps1` is in no runner (Low).
- `Findings (the livestream viewer chat, 2026-10-14: its adversarial review and its runs)` (7): `tibia-protocol.php`'s `readFrame` loses a frame's length on a timeout (Low).
- `Findings (C3 Almanac build chat, 2026-10-05/06)` (4): `al0_map`'s stair walk passes spawns (risk to Bot Tester 1) (low).
- `Findings (P0-C2 Rashid, Postman, Paw and Fur, quest lane 2, 2026-10-07)` (98): the regressions change Bot Tester 1 (shielding, storages, proficiency) (Low).
- `Findings (P0-G Roshamuul repair, quest lane 1, 2026-10-07/08)` (109): a test that replaces a global table or number keeps it (Low).
- `Findings (P0-G2 Upper Roshamuul, quest lane 1, 2026-10-08 to 2026-10-14)` (123): `setup/bot.php` has no "@usewith" (Low).
- `Findings (C: equipment, /i, respawn)` (158): tools delete test characters while a server runs; their keys come back (Low).

## Added 2026-10-16 by the improvement loop chat: run.ps1 compares every Bot Tester (a proposal, L06)

L06 came back 15 times, each a new way a test changed the shared server; only a snapshot of every character catches the
kinds nobody foresaw, and it exists only in `engine-suite.ps1` and `systems-suite.ps1` (`quest-regression.ps1` compares
Bot Tester 1, `npc-regression.ps1` and `run.ps1` none: `deploy/IMPROVEMENT-LOOP-2026-10.md` part A.4, item 3). Since you
hold `bot_snapshot.php`, weigh this with the owner before you build it:

- `run.ps1` saves every Bot Tester (and GOD) under its lease at its start, compares them at its end, and exits non-zero
  on a change; the regressions inherit it;
- proven by `tools_run_ps1.php` with a stand-in snapshot that reports a change (`QG_SNAPSHOT_SCRIPT`): `run.ps1` must
  fail; changed in a scratch copy and written back at its commit (L83); the time it adds per run measured first.

## Added 2026-10-16 by chat G (NPC talk at once)

Chat G's findings for this chat (`deploy/LAUNCH-PLAN.md` "Findings (chat G: NPC talk at once, 2026-10-16)"):

- **(3) `bot_snapshot.php compare` counts a duplicated row but prints nothing:** a table that is a list is compared with
  `array_diff`, which treats it as a set, so a third copy of a row (Bot Tester 1's third empty cask after chat G's full
  quest regression, 2026-10-16) adds 1 to "CHANGED: 7 difference(s)" with only 6 lines printed. Print a row whose count
  changed (`array_count_values`). A test that fails on today's script first.
- **(7) `wotm_full`'s Pema "healing" check assumes a bot at full health:** once (server 1, 2026-10-16 21:02, run alone
  after `af1_start` and `cs1_start`) the bot came in hurt and the check failed. Set the bot's health before the check
  (and find which test left it hurt).
- The full quest regression of 2026-10-16 (server 1, 14:34-21:00) left on Bot Tester 1: a third empty cask (33917),
  shielding tries +60, kill counters 61305094, 61305119, 61306963, 61306964, and the 7773 weapon proficiency (the known
  leak): put back by chat G by SQL with the server stopped (all but the proficiency); playtest chat A's (19) names the
  likely cask source (`al3n_npcs`).
