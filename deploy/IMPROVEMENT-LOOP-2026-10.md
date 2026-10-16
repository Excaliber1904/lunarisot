# The improvement loop, October 2026: why lessons come back, a review that runs by itself, what our records cost

Written 2026-10-16 by the improvement loop chat ("LunarisOT improvement loop: lessons, reviews, records, prompts";
`deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md`). Every number below was measured on 2026-10-16 (a snapshot); where a
number is an estimate, it says so. This chat used no server, bot or client.

## What needs you (the owner)

Everything you decided (D115-D118) is built and committed. What is left for you:

1. **Start the weekly review** once a week (about 5 minutes, then a 10-minute round at its end): paste the kickoff at
   the top of `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` (Opus 5.5, high). Its queue today: 43 old findings whose row names
   no living owner.
2. **Start the records housekeeping chat before Sun 18 Oct** (`deploy/RECORDS-HOUSEKEEPING-CHAT-PROMPT.md`, Opus 5.5,
   high): the VPS deploy prompt lacks the house parts and holds facts from 2026-10-04; then the two big memory files
   split by topic. It asks your OK before it changes another chat's prompt.
3. **Start the checks chat when you like** (`deploy/CHECKS-CHAT-PROMPT.md`, Opus 5.5, high): eight more rules from the
   lessons become checks the gate runs.
4. **The 36 findings only you can decide** (F.2 below): features, tuning after real play, wordings. Say "drop" or a chat
   for any of them; the weekly review brings back the rest.
5. **Your 14 quest playtests** wait from 2026-10-04 on (lesson L87's sweep): the weekly review will ask which still
   matter.

What changed for every chat (the commits are in F.3): the gate blocks two more things and shows the review queue;
`CLAUDE.md` has four new lines; old tracker and board rows live in `deploy/records/`; `MEMORY.md` is half its size; a
Grep rooted at `server` is refused.

## Part A: the lessons as data

### A.1 What was measured

All 86 lessons (L01-L86) were read in full, index row and body, by three read-only subagents, and each check a lesson
names was looked up: the file, and the runner that calls it. I checked their claims that change a status myself (the
gate's orphans level, the bot snapshots in each runner, `setup-server2.ps1`'s logs, `BOSS-SPRITES.md` section 9, the
memory notes L79 names, the offline tests in `systems-suite.ps1`). The full table is the appendix.

- **Why they got through:** no test of that kind 29, a wrong idea of how something behaves 25 (Canary 17 of them),
  a process gap 18, a missing rule 8, a tool trap 6.
- **The areas:** Lua and the datapack 21, tests 11, the Lunaris Client 11, NPCs and quests 10, the engine 8, the rest
  2-4 each.
- **Came back:** 33 lessons have at least one "seen again" line in their body (the index rows count fewer: their
  status cells leave cases out). The most: L06 (tests changed the shared server) 15 times, L19 (tool traps) 10, L31
  (tests that passed for the wrong reason) 4, L18 (upstream code we override) 3, L61 (Canary's Lua bindings) 3.
- **Open:** 12 index rows say Open.
- **Where the strongest check runs** (an approximate class per lesson, from the subagents' verdicts): 31 lessons have
  at least part of their check in the gate (`scripts\quality-gate.ps1`: the quest audit, luacheck's rules,
  `tools-suite.ps1`); 49 rely on a test in a runner that needs a server or a client and runs only when a chat chooses
  to; 6 on a rule or a memory note only.

### A.2 Why the prevention did not hold

Four causes, in order of how many lessons they explain:

1. **The check sits in a runner nobody runs at the moment it matters.** 49 lessons name a test in the quest or NPC
   regression, the engine, systems, website or login suite, or a client runner. Those run by hand, often for hours,
   and a chat runs them when it remembers. Some need no server at all: 17 stand-alone PHP tests in
   `systems-suite.ps1`'s `$standalone` list (the quality backlog chats' tests for L01, L05, L14, L17, L60, L70, L84,
   L85, L86) pass offline in 4.6 s together (run here, 2026-10-16, with no server), yet the gate did not run them: its
   `offline-tests` check was a fixed list of six (`gate.php:512`; the gate runs them since be869d55, D118).
2. **The check is narrower than the class.** The returns came through exactly the gaps:
   - L06's all-bot snapshot is in `engine-suite.ps1` and `systems-suite.ps1` only; `quest-regression.ps1` compares Bot
     Tester 1 alone (lines 158, 202), `npc-regression.ps1` and `run.ps1` take none;
   - L16's luacheck rule reads the datapack only; its return was in `deploy/tests/wotm_full.lua`;
   - L13's log fix covers `start-all.ps1`; `deploy/tests/server2/setup-server2.ps1:126-127` still overwrites the login
     server's logs at every start;
   - L69's square check covers `km_lib` only; nine other test helpers still have no house check;
   - L70's login check misses methods our libs add to Canary's classes and a global taken into a local (its own
     comment, `checks.php:1308-1309`).
3. **The prevention is a rule or a memory note, read at a chat's start, not when the code is written.** L19's Grep
   trap came back three times as a memory note; L61's binding traps twice; L67/L73's "give first, take after" lives
   in lesson text only.
4. **Proposals recorded as prevention, never adopted.** L31's mutation method, L33's chains, L34's identity rule,
   L35's EXPLAIN check, L36's install step, L51's two rules, L65's clock rule and L78's check-and-charge row were
   "proposed for the rules' owner": none reached `CLAUDE.md` or `QUALITY-STANDARDS.md`, yet the index rows list them
   as the prevention.

What held: the lessons whose class became a gate check with a seeded failing case (L12, L22, L25, the quest audit's
pitfall checks behind L63, L64, L72, L74, L80) have not come back since. And the gate itself is used: **every one of
the 53 commits since it was built (7c3e1f6b, 2026-10-15 20:56, to 23849c1c) had a gate run in the 30 minutes before
it** (78 runs with a report in `logs\quality-gate-*`). So a check in the gate is the strongest practical home today; a
git hook would add little while the rule is kept.

### A.3 Records that claim more than is true

Each gets a dated correction line in `deploy/LESSONS.md` (part F), the original kept:

| Lesson | The record says | What is true (2026-10-16) |
|---|---|---|
| L06 | "A check that blocks": the gate's orphans check | `gate.php:462` is `'level' => 'warn'`: it never blocks. The all-bot snapshot is in two of four runners (above) |
| L07 | "a killed test is now put back at its next start" | only `p5_game_logins.php` keeps a journal |
| L13 | fixed 2026-10-15 | `setup-server2.ps1:126-127` still overwrites `login-server.out.log` and `.err.log` |
| L16 | "a check since 2026-10-15" | the rule reads the datapack only (`gate.php:286-296`); tests and the client are not read |
| L19 | Closed | the proposed Grep hook and `run.ps1 -KeepExe` do not exist; the class came back on 2026-10-15 |
| L28, L29 | "call only a module's globals"; "every changed screen at 1020 x 644 by test" | no rule or check holds the first; `deep-run.ps1` defaults to 1280 x 800 (line 39) |
| L31 | "a mutation check kept with the tool" | the three `mutation-check.php` are in no runner |
| L35, L65, L78 | rules and an EXPLAIN check as prevention | none is in `QUALITY-STANDARDS.md`; no EXPLAIN check exists under `tools/` |
| L38 | "in the client suites" | no client suite runner exists; `deep-run.ps1` runs alone |
| L54 | Closed | its sweep, finding (91), is still open |
| L57 | the "by any path" question in `BOSS-SPRITES.md` section 9 | it is only in `LESSONS.md` |
| L66 | The Curse Spreads' symbol open, finding (117) | (117) was fixed in 1591af4c (2026-10-15) |
| L68 | "a check that blocks" | `livestream-run.ps1` runs in `engine-suite.ps1`, by hand |
| L69 | ten helpers listed for their owners | `cs_lib` was fixed in 1591af4c; nine are left, and no tracker row lists them |
| L73 | "the item-move cases run with every engine build" | `build-canary.ps1` runs no suite |
| L79 | the 06:00 note in memory `quest-bot-testing` | it is in `canary-engine-pitfalls`; "-Only km before the commit" is in no runner, rule or prompt |
| L86 | `qb2_items_decay_to.php` "blocks a new one" | it runs only in `systems-suite.ps1`, by hand, though it needs no server |

Smaller drift (index rows that leave out "seen again" cases their bodies have: L06, L08, L09, L18, L31, L40, L55,
L61; old "Fixed: open" lines left above later fixes in L01, L05, L13, L14) is listed in the appendix and corrected
the same way.

Two records depend on a process that never ran: `deploy/TEAM-BOARD.md` says "the review nights remove Finished rows
older than 7 days" (29 of its 49 Finished rows are older), and `LESSONS.md` says the review nights update the
statuses.

### A.4 Rules that should become checks (ranked)

Ranked by the lessons a check covers and their returns, then by cost. "Gate" means it runs in
`scripts\quality-gate.ps1` before every commit.

| # | The check | Lessons | Design: what it scans; how it is proven to fail; where it runs | Who |
|---|---|---|---|---|
| 1 | The gate runs the offline tests that sit in server suites | L01, L05, L14, L17, L60, L70, L84-L86 | The gate's `offline-tests` reads `systems-suite.ps1`'s `$standalone` list (its PHP entries) and runs each; a seeded failing PHP entry in a scratch copy fails the gate; +5 s measured | **built** (be869d55, D118) |
| 2 | The orphans check blocks a new test in no runner | L06, L55 | `orphans` fails on a name not in `known-orphans.txt` (the list only shrinks); a seeded new test in a scratch tests folder fails | **built** (be869d55, D118) |
| 3 | `run.ps1` snapshots every Bot Tester and compares at its end | L06 (15 returns) | save all Bot Testers (and GOD) under the lease, compare after, exit non-zero on a change; the regressions inherit it; `tools_run_ps1.php` with a stand-in snapshot that reports a change must see `run.ps1` fail | R2 (it holds `bot_snapshot.php`); `run.ps1` changed in a scratch copy (L83) |
| 4 | Which tests for which change: `-Suggest`, later "runner due" | L02, L05, L09, L14, L29, L79 | part E: the gate prints the server-tier commands for the staged files; later each runner writes a pass stamp and the gate warns when a staged hot-path file has none | `-Suggest` **built** (be869d55); the stamps: a runner chat |
| 5 | Byte hygiene on staged text files | L11, L19 | line-ending churn (the staged diff much smaller with `--ignore-cr-at-eol`), a lost final newline, a control character in an added line; seeds in a scratch repository | the checks chat (`deploy/CHECKS-CHAT-PROMPT.md`) |
| 6 | L16's rule over tests and the client | L16 | `qgLuaRules` on added lines of `deploy/tests/*.lua` and `deploy/ltc/client/**/*.lua` too; a seeded `x == nil and false or x` in a scratch test fails | the checks chat (`deploy/CHECKS-CHAT-PROMPT.md`) |
| 7 | No log overwritten at a start | L13 | a tools-suite scan of tracked `.ps1` for a redirect to a fixed `*.log` with no `Save-OldLog`, against today's baseline; a seeded script fails | the checks chat (the scan); R2 (the `setup-server2.ps1` fix) |
| 8 | Two session hooks | L19, L07 | a `PreToolUse` hook refuses a Grep rooted at the repo's `server` folder (search `server\data` and `server\data-otservbr-global` apart), and a PowerShell command that pipes a test or suite into `Select-Object -First/-Last`; the hook's script is tested on sample payloads | the Grep hook **built** (be869d55, D118); the pipe hook not chosen |
| 9 | More quest-audit pitfalls | L32, L40, L45, L48, L54, L60, L67, L70 | `addMoney` without the bank credit (22 calls today), `target:` before a type check, an `addEvent` room clear without a token, an NPC's own topic left open, an item made with a duration and no `decay()`, take-then-give-back, L70's two gaps, every `onHealthChange` form; each with a seeded case in `pa6_audit_checks.php` | a checks chat (the next chats) |
| 10 | The gate turns on the Go tests when a Go file is staged | L03, L33, L34, L36 | `-Go` on its own for staged files under `deploy/login-server-overrides/` or `tools/boss-sprites/` (+21 s measured by the gate chat) | the checks chat |
| 11 | "No source" lines name what was searched | L82 | an added-lines rule: `no source (gives|says|records)` with no "searched" or `Updates/` nearby | the checks chat |
| 12 | `CLAUDE.md` section 4's fail-first recipe gets the shared-tool exception | L83 | the rule every chat reads first still says `git checkout HEAD -- <file>`, the act L83 forbids for shared tools | you (part F) |

Not recommended now: a git pre-commit hook (the gate is run before every commit today, measured above), and moving
the mutation checks into a runner before their run time is measured.

## Part B: a review loop that runs by itself

### B.1 Why the review night never ran

- **It needed you at bedtime.** `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` (b1df0e5d, 2026-10-06) is "tonight while the
  owner sleeps", Opus 5.5 at max, 7-9 hours. The only place that asked you to start it was a clause inside another
  to-do row ("Beside it, when you like: ... the quality review night", the Owner to-do of client chat 2, 2026-10-07).
  "When you like" never came: no `deploy/QUALITY-REVIEW-<date>.md` report exists.
- **Its prompt was a snapshot.** Its section 9 holds the busy chats, their windows and a backlog as of 2026-10-06
  00:40; by the next day it was stale, and nobody owned refreshing it.
- **Other records lean on it as if it ran:** the team board ("the review nights remove Finished rows older than 7
  days": 29 of 49 are older), `LESSONS.md` ("the review nights ... update the statuses"), `QUALITY-STANDARDS.md` ("the
  review nights extend this file"), and tracker owners: 29 mentions in `LAUNCH-PLAN.md`, among them items still waiting
  for "a review night" (engine chat M's (182), quest lane 2's (115), (118), playtest chat C's (152), (158)).

### B.2 The cadence (your decision, 2026-10-16: the queue and a weekly chat)

- **The queue is a view, not a file to keep:** `tools\php\php.exe tools\improvement\records-view.php --stale` lists the
  open findings older than 7 days whose tracker row names no living owner (none, "a review night", "a later chat",
  "the next ... chat", "a Lua chat"), oldest first. It reads the row's status cell, the last mention of a number
  winning, so a dated owner line added later settles an item. Measured on the tracker of 2026-10-16: 150 before the
  batch below, 43 after it (a pattern count: the weekly review judges each).
- **Every chat sees it:** the gate's check `review-queue` prints the count in every run's summary. It is a note, never
  a failure.
- **The weekly review chat:** `deploy/QUALITY-REVIEW-CHAT-PROMPT.md`, rewritten as a standing prompt that reads the
  queue and today's records, not a dated snapshot. You start it once a week from its Owner to-do line (Opus 5.5,
  high). Its cost is about one quality chat a week: the quality backlog chat of 2026-10-15 made 503 calls (441 in
  its main session), 424,000 output tokens. Each run also moves the records' rows older than 7 days (part C).
- **Sol's reviews count in:** a Sol track's findings get their owners from its steward chat
  (`deploy/SOL-STEWARD-CHAT-PROMPT.md`); the weekly review takes only what a steward left without one.

### B.3 The findings nobody owns (measured 2026-10-16)

A read-only subagent split every open item of the tracker's 64 "Findings" rows (struck and "Done" items left out)
by its owner:

| Owner | Open items |
|---|---|
| a chat that runs or is queued, by name | 90 |
| a vague owner ("the next engine chat", "a Lua chat"), but a queued prompt names the item and takes it | 70 |
| you (a decision or an action only you can take) | 44 |
| **nobody living**: no owner, "a review night", "a later chat", a phase name, "a note", or a chat that finished without handing it on | **283** (226 older than 7 days; 18 more without a date of their own) |

For the 283, the proposal per item (the full list: `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`):

- **won't fix, with its reason** (104): notes recorded as findings ("a note", "a procedure note"), work a later
  decision cancelled (D66 Android, D93 custom items, D102 custom content, D104 the Standard Client), history;
- **close, with the evidence** (14): already fixed or settled elsewhere (the Hall of Fame wipe is in
  `LAUNCH-DAY.md` 159-161; the log date swap fixed in 3bdb3a9f; `install.sh` turns custom maps on; ...); six of them
  "after a check";
- **to a queued chat** (about 124): the Lua fixes chat 18, the quest lanes 18, the VPS deploy chat 15, the client
  findings chat 12, R2 12, the passwords chat 10, engine chat N 7, N2 7, M1 about 8 (it waits for D-QC3/4/5), the
  reconciliation chat 4, V2 4, the third quality backlog chat 3, chats E and G 3;
- **you decide** (33); two are doubts the subagent could not settle without a run.

Found on the way: engine chat N's prompt does not list the reward wall chat's (18), the quality gate chat's (9),
playtest chat C's (148)-(151), or engine chat M's (174) and (199); and items still name chats that finished or will
not run (the client launch chat's (12), (15)-(17); C5, scratched by D102, for the release build chat's (7): the VPS
bundle's check still stops on `almanac_fight.lua`'s race 10001; N1, folded into playtest chat A; S1d).

## Part C: the cost of reading our own records

### C.1 What a chat start costs today (measured 2026-10-16)

| What | Size | Read |
|---|---|---|
| `CLAUDE.md` (loaded into every session and subagent) | 20.5 KB | always |
| `MEMORY.md` (loaded into every session) | 16.4 KB, 52 lines, 44 over 150 characters, the longest 810 | always |
| The owner to-do (`LAUNCH-PLAN.md` lines 19-100, read out at every start) | 69.5 KB, 74 rows (7 struck) | every chat |
| `deploy/TEAM-BOARD.md` | 39.5 KB: Active 2.5 KB, Finished 36 KB (49 rows, 29 older than 7 days) | every chat |
| The lessons index | 36.3 KB | every chat (`CLAUDE.md` section 6) |
| A typical prompt | 10-25 KB | every chat |
| Two memory files a prompt names | `tibiaot-project-basics` 20 KB, `canary-engine-pitfalls` 100 KB (or `quest-bot-testing` 56 KB) | most chats |

That is about 300 KB, about 85,000 tokens (at about 3.5 characters a token, an estimate). Why it matters more than its
share of one read: **every byte read at a chat's start rides in every later call of that chat.** From the session
transcripts on this PC (513 files, main sessions and subagents; usage as recorded there):

- recent work chats made 360-2,550 calls each (engine chat M 2,550, playtest chat A 2,041, R1 449, the quality gate
  chat 363), each call carrying on average 440,000-600,000 tokens of context;
- so a start-of-chat read of 85,000 tokens is about 15% of each later call's context.

The tracker itself: `LAUNCH-PLAN.md` is 1,022 KB (973 KB on 2026-10-15), 908 lines, 30 rows over 5,000 characters,
the longest 27,871. `PATCHES.md` is 1,080 KB. Across all transcripts, chats read `LAUNCH-PLAN.md` in 4,676 tool calls
whose results came to 14.0 MB, and the memory folder in 2,308 calls (9.8 MB); the records together were about 4% of
all tool-result text. The Read tool refused `LAUNCH-PLAN.md` 38 times in 34 transcripts, of 363 Read calls on it.

**A correction to my own prompt** (`deploy/IMPROVEMENT-LOOP-CHAT-PROMPT.md`, "the Read tool refuses such rows"): it
does not refuse a long row. It refuses a whole file over 256 KB, and any slice over 25,000 tokens by its own count
(about 2.6 characters a token on the tracker): one 27,871-character row reads fine (tried here: line 776), eight long
rows together do not (lines 770-777, "32389 tokens"). So the trap is a slice of several long rows, not one.

### C.2 The structure (your decision, D117: views first, then small moves)

1. **Views, no move** (`tools/improvement/records-view.php`, read only, about 60 ms):
   - `--owner-todo`: the open to-dos, one line each with its source: **69.5 KB to 10.3 KB**;
   - `--findings`: each Findings row's owners and its open items' titles: **350 KB of rows to 35 KB**;
   - `--row=<words of its title>`: one row in full, with no line number to go stale.
2. **`MEMORY.md` index lines at most about 150 characters**, the details moved into the files they point to: **16.1k
   characters to at most 7.6k** (loaded into every session).
3. **Rows older than 7 days move to monthly files, each with a stub line where they were**
   (`tools/improvement/records-split.php`, dry run below): the session log's rows to
   `deploy/records/SESSION-LOG-<month>.md` (**`LAUNCH-PLAN.md` 1,022 KB to 885 KB**), the board's Finished rows to
   `deploy/records/BOARD-FINISHED-<month>.md` (**the board 39.5 KB to 18 KB**, its own 7-day rule). The move repeats
   weekly with the review (part B).
4. **The two largest memory files split by topic, under their own names as short indexes**: `canary-engine-pitfalls`
   (100 KB; read 168 times in past sessions) is written by chat, not by topic (lines 1-548 unsorted, then a section
   per chat since P0-D), so a chat that needs the NPC library's traps reads all of it. The same for
   `quest-bot-testing` (56 KB, 70 reads). A follow-up chat with the `anthropic-skills:consolidate-memory` skill, in a
   quiet window (every chat reads them).

**Not proposed:** moving findings out of their rows into a register. It would rewrite other chats' records, and
`git-stage-rows.php` matches exact text; the findings view gives most of the saving without it.

**Before and after, per chat start** (the reading list of C.1, if a chat reads each whole): about 322 KB to about
125 KB: `MEMORY.md` 16.4 to 7.6, the to-dos 69.5 to 10.3, the board 39.5 to 18, the lessons index read through a view
(36.3 to 11.9), a pitfalls topic of about 15 KB instead of 100. About 55,000 tokens fewer in every later call of a
chat (an estimate at 3.5 characters a token): about a tenth of an average call's context in the chats measured.

**What every tool that reads the records needs** (checked in their code): `tools/records-check.php` reads the D rows,
the lessons and the Findings rows, none of which move (it passes on the dry run's tracker with the same counts);
`git-stage-rows.php` works on any file by exact text (a chat that edits an old session-log row edits it in the month
file); the gate's table check reads every table, and its one known table problem in a moved row
(`deploy/tests/quality-gate-known.txt`, "2026-10-08 :: 3 of 4 cells") is relabelled in the same commit (the dry run
names it); prompts name rows by title, and the stub line names the file a row went to.

### C.3 The dry run

`tools/improvement/records-split.php` wrote the new structure into a scratch folder and checked it: every table row of
the two files found again as many times as before, every other line in order, `records-check.php` the same counts (118
decisions, 86 lessons, 64 findings rows), and no new table problem (the one known problem in a moved row named for the
gate's known list). Its test (`tools_improvement.php`) catches a copy of the tool that drops or changes a row.

**The move, done after your D117** (47c18d12, in a window the busy chat confirmed free): `LAUNCH-PLAN.md` 1,040,300 to
903,286 bytes (103 session-log rows to `deploy/records/SESSION-LOG-2026-10.md` and `-09.md`); `TEAM-BOARD.md` 39,804 to
17,946 bytes (29 Finished rows to `deploy/records/BOARD-FINISHED-2026-10.md`); a stub line where each set was. Checked
in git: each removed line is in an archive; the only added lines are the stubs and the board's dated line. The gate's
table check reads `deploy/records/` since be869d55. **`MEMORY.md`:** 16,355 to 7,912 bytes (52 lines; 44 shortened,
each long line moved word for word into the file it points to, checked: no link or text lost; the longest line now 182
characters, most of it the title and file name).

## Part D: prompts and hand-overs

### D.1 The prompt checklist

From the three models (`ENGINE-CHAT-N-PROMPT.md`, `LUA-FIXES-CHAT-PROMPT.md`, `playtest-fixes/G-NPC-TALK-AT-ONCE.md`)
and from what went wrong in others. Above the `---` line:

1. `# Prompt: <the chat>`, who wrote it, from which records, and "Everything below the line is the prompt".
2. **Model and effort, with one line on why** (memory `chat-prompt-kickoff`: Opus 5.5 by default; extra for
   plan-driven work; max for C++, security, the Critical class and wide shared changes; Fable 5.1 only for one step
   Opus at max could not crack).
3. **Order and side by side:** what it waits for (by commit), what runs beside it, the servers, bots and ports it
   uses, booked by message.
4. **Owner:** when you are needed; your steps first (S1c).
5. **Estimated work**, per part.
6. **The kickoff in a `text` block:** the repo path, this file's path, "read it in full and follow it exactly:
   everything below the --- line is your prompt", the start section, the parts in order, "Quality over speed".

Below the line:

7. **At the start:** the session title; your to-dos (`records-view.php --owner-todo`); `ListAgents`; the board row
   (owns, uses); the messages; the reading list (files, sections, memory notes, lessons by number).
8. **The files to stay out of**, and "check every mapped fact against today's code": a prompt is a snapshot (the VPS
   deploy prompt's "Where things stand (2026-10-04)" is 12 days old the week it runs).
9. **Each part:** what and why, the cause with file:line where known, a test that fails on the old code first, the
   regression (`scripts\quality-gate.ps1 -Suggest`), the records.
10. **The traps of the work:** shared tools in scratch copies (L83); never pipe a test; server windows by message.
11. **At the end:** the board row to Finished; the records (a D number read right before staging, `records-check.php`);
    the lessons; the next chats, each with model, effort and a prompt file.

### D.2 The prompt lint (built: `tools/improvement/prompt-check.php`)

It checks parts 1, 2, 3, 4, 6, the line, 7 and 11 (and warns on 5 and on a missing fail-first line). It is proven by
`deploy/tests/tools_improvement.php`: a whole prompt passes; each part removed fails and is named; a kickoff that names
another prompt's file fails; and a copy of the tool without its kickoff check lets that case through. On the 79 prompt
files of 2026-10-16 (I count 79 by its rule: `deploy/*PROMPT*.md` and the prompt folders, without their README, LANES
and BATCH-RULES): **47 have every required part**. The other 32 are mostly from before 2026-10-07, when the format
settled (25 of them). Those still to run matter most:

| Prompt (queued) | It misses |
|---|---|
| `deploy/VPS-DEPLOY-CHAT-PROMPT.md` (the VPS week starts Sun 18 Oct) | the title, the model line, order, owner, a kickoff, "At the start", the hand-over |
| `deploy/RECONCILIATION-CHAT-PROMPT.md` (before 30 Oct) | the model line, order, owner, the hand-over |
| `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md` (before 14 Nov) | the model line, order, owner, a kickoff in the form, "At the start", the hand-over |

Their misses are in the lint's baseline (`tools/improvement/prompt-check-baseline.txt`), so the gate fails only on a
new prompt that misses a part, or an old one that loses one. Those three get the parts they miss in the follow-up chat
named in Part F.

## Part E: which tests for which change

### E.1 The map (built: `tools/improvement/test-map.php`, and `scripts\quality-gate.ps1 -Suggest`)

It is built fresh at every run (R1's advice: the runners change every day, so a fixed table would go stale, L55's
class), from three sources:

1. **The area rules** (`CLAUDE.md` section 4's shared hot paths): `data/npclib/` to the NPC and quest regressions;
   `login.lua` to `quest-regression.ps1 -Only login`, the systems and login suites; `data/libs/systems/` to the
   systems suite; the Store; `website/system/` to the website suite; an engine diff to the engine suite (and the
   quest groups that fill a backpack, L79); the login server; the client; the VPS build; the shared test tools.
2. **The tests committed with the file**, from `git log` (`CLAUDE.md`: a fix and its test go in one commit). A datapack
   file's two copies count once; commits of more than 40 files are skipped (imports, sweeps).
3. **Each test's runner and command, read from the runners**: the quest regression's `$Quests` keys, the suites'
   lists (through their wrappers), or the test's own header line when no runner calls it.

`-Suggest` prints this for the staged files (or `-Files`, `-Since`) and runs nothing (about 2.5 s). Example, for
`login.lua` and `website/system/functions.php`: the login group, the systems, login and website suites, and the six
tests most often committed with them.

**Where no test covers a path:** of the 1,976 files our commits of up to 40 files changed, 1,501 had a test committed
beside them and **475 never did** (`test-map.php --coverage`). The most: `deploy/assets` 79 and `website/images` 55
(pictures), `deploy/ltc` 78 (the client: its tests live in its own runners, outside this map's tests folder),
`deploy/canary` 57 (engine diffs whose tests came in a separate commit; the area rule covers them), `website/system`
24, `tools/boss-sprites` 29 (Go tests beside the code, not in `deploy/tests`). A limit to know: a test committed in a
later commit than its fix is not linked; the area rules cover the hot paths regardless.

### E.2 A smoke tier for the shared hot paths (a proposal for R2 and the runners' owners)

About 18 minutes on one server, from measured times (`logs\quest-regression-*\summary.txt`) where they exist and the
tests' own `-Seconds` where not; not yet run as a whole:

| Path | Tests | Time |
|---|---|---|
| `login.lua`, the first login | `quest-regression.ps1 -Only first_login_order,p1_welcome` | 50 s measured |
| damage handlers, start-up items, the Quest Log, item slots | `hc1_damage_sign`, `startup_items_block`, `p0e2_quest_log`, `p0e7_item_slots` | 100 s measured |
| the NPC library, as the client sees it | `npc-regression.ps1` parts `pa1_talk`, `pa3_questlog`, `pa5_greet_gates` | at most 285 s (their `-Seconds`) |
| the NPC library's gates | `dj_talk_gates`, `ft_marina_answers` | 306 s measured |
| item moves (the engine) | `engine-suite.ps1 -Only eq_moves` | at most 150 s |
| the Store, the systems | `systems-suite.ps1 -Only p2_store_r3,a5_broken_commands` and its 17 offline tests | at most 85 s |

It would run before a commit to a shared hot path when the full regression (hours) cannot. It belongs in the runners'
holder's hands (R2 or the next runner chat): this chat edits no runner.

## Part F: the decisions, the lessons, the hand-over

### F.1 Your decisions (2026-10-16)

| D | What you chose |
|---|---|
| D115 | The review loop: the queue (`records-view.php --stale`), its count in every gate run, and a weekly review chat you start from its Owner to-do line |
| D116 | The ownerless findings as one batch: 104 won't fix, 10 closed with evidence, 6 for the weekly review to check, 127 to 15 queued prompts, 36 to you (below); the Astra 03 verify chat's board row moved to Finished |
| D117 | The records: views first, `MEMORY.md` lines at most about 150 characters, rows older than 7 days to monthly files (this chat, in a quiet window), the big memory files split by a follow-up chat |
| D118 | The rules: four `CLAUDE.md` changes, three `QUALITY-STANDARDS.md` changes, two gate checks that block, the Grep hook |

### F.2 The 36 findings for you

Each needs a choice only you can make: a feature to want or drop, a tuning after real play, a wording. Say "drop" or a
chat for any of them when you like; the weekly review brings back the ones still open.

- `Findings to address later (Phase 3 chat 2)` (1): weekly economy summary and review flags to a staff Discord channel *(a feature; no Discord chat queued)*
- `Findings to address later (Phase 3 chat 2)` (2): tune AntiBot/Economy thresholds with real play; the load test's one IP raises flags *(beta tuning; T1 does quest triage only)*
- `Findings to address later (Phase 3 chat 3)` (2): post Hall of Fame firsts to the public Discord *(feature)*
- `Findings to address later (Phase 3 chat 3)` (5): more quests for the Hall of Fame *(Hall of Fame scope)*
- `Findings to address later (Phase 3 chat 3)` (6): guild rankings with #7a *(feature idea)*
- `Findings to address later (Phase 3 chat 4)` (6): tune kill counts, `expShare` and shop prices *(beta tuning)*
- `Findings (the reward wall chat, 2026-10-07/08)` (18): Cyclopedia Recent Deaths name a summon by its master and say "(soloed)" *(first (to-do "Engine chat M's hand-over" (2): real Tibia's words), then engine chat N)*
- `Findings (Lion Sanctum chat)` (5): Halif, Mugluf and Asima have a second spawn outside the world *(an NPC placement check no queued chat holds; today's N2 is NPC talk)*
- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (1): Canary's performance rewrite waits for a Canary upgrade *(D39; no upgrade chat queued)*
- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (5): the wheel: d01's supreme cooldown step, b10's last-gem rule *(the wheel was signed off)*
- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (16): no normal transfer to the donor's own kind (real Tibia unverified) *(after research)*
- `Findings: left for later from the wheel review (2026-10-04)` (13): Nature's Embrace's supreme mod: -5 s or -10 s *(research)*
- `Findings: the client launch research (2026-10-04, `deploy/CLIENT-LAUNCH-RESEARCH.md`)` (15): "Inspect" hidden; the engine work E-e (0xCE handler) stays open *(a feature, D70)*
- `Findings (the release build chat, 2026-10-08: its adversarial review and its runs)` (7): `almanac_fight.lua` names race 10001; the release check stops the bundle on it *(D102 scratched C5, but the release check still stops the VPS bundle on this (row L807). The VPS deploy chat...)*
- `Findings (Phase 5 chat 1)` (19): throwers and pillars all look like object 2190 *(a creature-looks check; no queued chat holds monster looks)*
- `Findings (Phase 5 chat 2)` (1): crypto lines for four pages when Stripe's crypto goes live *(crypto stays off for now)*
- `Findings (Phase 5 chat 2)` (3): the changelog was seeded once and goes stale *(staff process)*
- `Findings (website wording review chat)` (3): while mail is off a recovery key can't be used (N-3) *(SMTP)*
- `Findings (website wording review chat)` (5): Change Info's country list order and old names (N-5) *(an account page; no queued chat; Sol T4 leaves the account pages out)*
- `Findings (website wording review chat)` (6): the weekend events end on 8 Mar 2027 (N-6) *(picks the events, then the Lua fixes chat)*
- `Findings (website wording review chat)` (10): bosses lack "Where to Find It"; loot chances only on hover (N-10) *(website feature); Sol T4 reads these pages)*
- `Findings (website wording review chat)` (11): "Download" twice; links end in » and › (N-11) *(wording)*
- `Findings (website wording review chat)` (24): the guild pages' own messages were never reviewed *(a wording pass)*
- `Findings (website wording review chat)` (25): public free text is not checked by the name rules
- `Findings (website wording review chat)` (26): Create Character shows no name-rules help line *(an account page)*
- `Findings (quality review 2026-10-06)` (5): the economy snapshot's 8 full scans share the game's one connection *(the Phase 6 load test; engine chat N's soak test could measure it)*
- `Findings (R1, the beta readiness chat, 2026-10-16)` (1): ten creature pages have no picture of their own *(on the six held (D102), then W1 for the four in-game ones)*
- `Findings (R1, the beta readiness chat, 2026-10-16)` (3): the orphan scan counts a test as in a runner when any file names it *(no queued chat changes `tools/quality-gate`)*
- `Findings (quest research chat, 2026-10-04)` (16): Grimvale's Paradise Lost part is in no design or batch *(no batch file names it; needs MAP-015's tile)*
- `Findings (C4 Phase Regalia chat, 2026-10-07)` (9): eleven CipSoft items differ from 15.11 (soulgarb ... the five Soul weapons) *(start the "Item data audit" row (L754); CipSoft items, so not obsolete by D93)*
- `Findings (engine chat J, 2026-10-05)` (44): our Bosstiary holds 242 bosses against about 300 in 15.11 *(a data batch; FACTS.md `hof.bosses` follows)*
- `Findings (P0-G2 Upper Roshamuul, quest lane 1, 2026-10-08 to 2026-10-14)` (124): no plural in items.xml for four stackable quest items *(the words, then QB3)*
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (137): Urmahlullu's fight is OTServBR's, not TibiaWiki's *(no batch file names Urmahlullu)*
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (141): a module field assigned twice: a luacheck check to add *(no queued chat changes the gate)*
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (144): Duke Krule's elemental transformation is not built *(Grave Danger's batch P0-F is done; no batch names it)*
- `Findings (C: equipment, /i, respawn)` (151): the equip hotkey refuses a bow while a shield is worn *(then engine chat N)*

### F.3 What was committed (2026-10-16)

| Commit | What |
|---|---|
| 26bf1dfd | the tools: `prompt-check.php`, `records-view.php`, `records-split.php`, `test-map.php`, their test (44 checks) |
| 68aed281 | D115-D118; the 283 ownerless findings given owners (58 rows, 15 prompts); the Astra 03 row moved; this report |
| 47c18d12 | the rows older than 7 days moved to `deploy/records/` (D117) |
| be869d55 | the gate: offline tests of systems-suite, orphans that block, `prompts`, `review-queue`, `-Suggest`, the archives in `tables`; the Grep hook; tests 75 + 55 checks, mutations 42 of 42 |
| 0c2f913b | `CLAUDE.md`, the four changes (D118) |
| 3eb35642 | `QUALITY-STANDARDS.md`, the three changes; the weekly review's standing prompt (D115) |
| 9434fefc | lesson L87; dated corrections on 29 lessons' records; L83 seen again |

Outside git: `MEMORY.md` capped and three memory notes updated (`chat-prompt-kickoff`, `tibiaot-project-basics`,
`rules-quality-lessons-team`).

### F.4 The lessons

- **L87 (new):** a review that needed someone to remember to start it never ran, while records counted on it. Its sweep:
  your quest playtests and the Sol tracks start "when you like" too; the weekly review asks about both.
- **L83 seen again (this chat):** after its tools went into `tools-suite.ps1`, I edited one in place once; every later
  change went through scratch copies. `CLAUDE.md` section 4 now says it where the fail-first recipe is.
- **29 corrections** (A.3), each a dated line with its evidence; the originals kept.

### F.5 The next chats

| Chat | Model, effort, why | Prompt | When, beside whom |
|---|---|---|---|
| The records housekeeping chat | Opus 5.5, high: careful text work on records every chat reads, each step checked by a tool | `deploy/RECORDS-HOUSEKEEPING-CHAT-PROMPT.md` | part A before Sun 18 Oct; beside any chat; part B in a quiet window; no server |
| The checks chat | Opus 5.5, high: static checks with seeded cases in our own tools; no engine or money path | `deploy/CHECKS-CHAT-PROMPT.md` | when you like; beside any chat that does not hold `tools/quality-gate/` or the quest audit; no server |
| The weekly review | Opus 5.5, high: reading records against the code, owners, the rows' move | `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` | once a week, from its Owner to-do line; beside any chat; no server |
| R2 (already queued) | as its prompt says | `deploy/R2-LEAKING-TESTS-CHAT-PROMPT.md`, now with 12 findings and the `run.ps1` snapshot proposal added | as planned; server 2 |

The records housekeeping chat and the checks chat can run side by side: they touch different files (prompts and
memory; the gate and the quest audit). The checks chat and R2 both add tests to runners: the checks chat to
`tools-suite.ps1`, R2 to `systems-suite.ps1`; agree by message if either touches the other's.

## Appendix: the 86 lessons classified

"Strongest check" is where the strongest check a lesson names runs: `gate` (in the gate, so before every commit),
`by-hand` (a runner that needs a server or a client), `rule` or `memory` (no check). The subagents' full notes, with
paths and line numbers, were working files of this chat; the claims that change a record are in A.3.

| Lesson | Area | Why it got through | Came back | Status | Strongest check |
|---|---|---|---|---|---|
| L01 | Lua/datapack (database) | wrong-idea | 0 | Closed | gate |
| L02 | website PHP | no-test-of-that-kind | 1 | Closed | by-hand |
| L03 | website PHP (also login server Go) | no-test-of-that-kind | 1 | Closed | by-hand |
| L04 | engine C++ (money) | no-test-of-that-kind | 0 | Closed | by-hand |
| L05 | Lua/datapack (money, saves) | wrong-idea | 1 | Closed | by-hand |
| L06 | tests | missing-rule | 15 | Open | gate |
| L07 | tests, tooling | tool-trap | 1 | Closed | by-hand |
| L08 | records/git/process | process-gap | 1 | Closed | gate |
| L09 | NPC+quests (shared libs) | process-gap | 2 | Closed | by-hand |
| L10 | research (diagnosis of Canary) | wrong-idea | 1 | Closed | by-hand |
| L11 | tooling | tool-trap | 2 | Closed | gate |
| L12 | Lua/datapack | process-gap | 0 | Closed | gate |
| L13 | ops/release | missing-rule | 0 | Open | gate |
| L14 | Lua/datapack (performance) | no-test-of-that-kind | 1 | Closed | by-hand |
| L15 | tests (data) | missing-rule | 0 | Closed | by-hand |
| L16 | Lua/datapack | wrong-idea | 1 | Closed | gate |
| L17 | Lua/datapack (logs; also login server Go and engine) | no-test-of-that-kind | 4 | Open | by-hand |
| L18 | Lua/datapack (upstream files we override) | process-gap | 3 | Open | gate |
| L19 | tooling (process) | tool-trap | 10 | Closed | gate |
| L20 | research | wrong-idea | 0 | Closed | memory |
| L21 | Lua/datapack (game rules) | process-gap | 0 | Closed | by-hand |
| L22 | records/git/process | process-gap | 0 | Closed | gate |
| L23 | records/git/process (git tooling) | tool-trap | 0 | Closed | memory |
| L24 | tests | wrong-idea | 0 | Closed | by-hand |
| L25 | records/git/process | process-gap | 2 | Closed | gate |
| L26 | Lunaris Client | no-test-of-that-kind | 0 | Closed | by-hand |
| L27 | Lunaris Client | no-test-of-that-kind | 0 | Closed | by-hand |
| L28 | Lunaris Client | no-test-of-that-kind | 0 | Closed | by-hand |
| L29 | Lunaris Client | missing-rule | 2 | Closed | by-hand |
| L30 | Lunaris Client | missing-rule | 0 | Closed | gate |
| L31 | tests, tooling | missing-rule | 4 | Closed | by-hand |
| L32 | tests (Canary) | wrong-idea | 1 | Closed | gate |
| L33 | login server Go | no-test-of-that-kind | 2 | Closed | by-hand |
| L34 | login server Go, database | wrong-idea | 0 | Closed | by-hand |
| L35 | database | wrong-idea | 0 | Open | by-hand |
| L36 | login server Go | wrong-idea | 0 | Closed | by-hand |
| L37 | boss art | no-test-of-that-kind | 0 | Closed | by-hand |
| L38 | Lunaris Client | no-test-of-that-kind | 0 | Closed | by-hand |
| L39 | NPC+quests | wrong-idea | 0 | Closed | gate |
| L40 | NPC+quests | no-test-of-that-kind | 1 | Closed | gate |
| L41 | NPC+quests (NPC Lua) | process-gap | 0 | Closed | gate |
| L42 | boss art | no-test-of-that-kind | 0 | Closed | by-hand |
| L43 | Lunaris Client | wrong-idea | 1 | Closed | by-hand |
| L44 | Lunaris Client | wrong-idea | 0 | Closed | by-hand |
| L45 | NPC+quests (money) | wrong-idea | 0 | Open | by-hand |
| L46 | tooling | no-test-of-that-kind | 0 | Closed | gate |
| L47 | NPC+quests (N3) | tool-trap | 0 | Closed | by-hand |
| L48 | NPC+quests, tests | wrong-idea | 0 | Open | by-hand |
| L49 | Lua/datapack (items, tools) | wrong-idea | 0 | Closed | by-hand |
| L50 | Lunaris Client, tests | no-test-of-that-kind | 2 | Closed | by-hand |
| L51 | engine C++ | missing-rule | 0 | Closed | by-hand |
| L52 | ops/release (Linux build) | tool-trap | 0 | Closed | none |
| L53 | boss art | process-gap | 0 | Closed | rule |
| L54 | Lua/datapack (quests) | no-test-of-that-kind | 2 | Closed | gate |
| L55 | tests, website | process-gap | 2 | Closed | gate |
| L56 | Lua/datapack | no-test-of-that-kind | 0 | Closed | gate |
| L57 | ops/release | process-gap | 1 | Closed | gate |
| L58 | ops/release, tests | process-gap | 0 | Closed | by-hand |
| L59 | Lua/datapack | no-test-of-that-kind | 0 | Closed | by-hand |
| L60 | Lua/datapack | wrong-idea | 1 | Closed | by-hand |
| L61 | Lua/datapack (engine API) | wrong-idea | 2 | Closed | by-hand |
| L62 | tests | process-gap | 1 | Closed | gate |
| L63 | Lua/datapack | wrong-idea | 0 | partly | gate |
| L64 | NPC+quests | wrong-idea | 0 | Closed | gate |
| L65 | login server Go | no-test-of-that-kind | 0 | Closed | by-hand |
| L66 | tests (client data) | no-test-of-that-kind | 1 | partly in the index; really Closed | gate |
| L67 | Lua/datapack (items) | wrong-idea | 1 | Closed | by-hand |
| L68 | engine C++ / Lunaris Client | no-test-of-that-kind | 0 | Closed | by-hand |
| L69 | tests | wrong-idea | 0 | Open | gate |
| L70 | Lua/datapack (login) | wrong-idea | 1 | Closed | gate |
| L71 | engine C++ / tests | process-gap | 0 | Closed | by-hand |
| L72 | NPC+quests (Lua) | no-test-of-that-kind | 0 | Closed | gate |
| L73 | engine C++ (items) | no-test-of-that-kind | 0 | Closed | by-hand |
| L74 | Lua/datapack | no-test-of-that-kind | 0 | Closed | gate |
| L75 | engine C++ | process-gap | 0 | Open | by-hand |
| L76 | Lunaris Client / tests | no-test-of-that-kind | 0 | Open | by-hand |
| L77 | engine C++ (saves) | no-test-of-that-kind | 0 | Closed | by-hand |
| L78 | engine C++ (payments) | process-gap | 0 | Closed | by-hand |
| L79 | tests (engine to quests) | process-gap | 0 | Closed | memory |
| L80 | NPC+quests / tests | no-test-of-that-kind | 0 | Open | gate |
| L81 | Lunaris Client / tests | wrong-idea | 0 | Closed | by-hand |
| L82 | research | process-gap | 0 | Open | rule |
| L83 | tooling | missing-rule | 1 | Closed | gate |
| L84 | Lua/datapack (houses, saves) | no-test-of-that-kind | 0 | Closed | by-hand |
| L85 | Lua/datapack (performance) | no-test-of-that-kind | 0 | Closed | by-hand |
| L86 | Lua/datapack (items) / tests | wrong-idea | 0 | partly | by-hand |
