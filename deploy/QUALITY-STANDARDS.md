# Quality standards: the checklist, with our examples and the tests that prove them

Written 2026-10-06 at the owner's request ("We need to be thorough and clean with our code to ensure stability and
functionality across the board"). `CLAUDE.md` at the repository root has the rules, and every chat loads it. This file
explains each rule with an example from our own code, and shows how to prove it with a test. `deploy/LESSONS.md` holds
the mistakes behind the rules. The quality review nights (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md`) extend this file;
any chat may add a rule here, with the lesson that taught it.

## 1. Severity

| Severity | Meaning | Examples |
|---|---|---|
| **Critical** | Money, accounts, duplication of items or gold, data loss | the website wrote a whole row back and returned old bank gold (L02); Marks lost or regained (L01) |
| **High** | Crash, exploit, privacy leak | a hang from an endless loop; a key or password in a log |
| **Medium** | Wrong behaviour players notice | boss loot missing for part of a team; a ranking that doesn't add up |
| **Low** | Hardening, noise, cost at scale | `[error]` lines on normal actions; one query too many per login |

Critical and High changes get the adversarial review (section 4.2) before they are committed.

## 2. The checklist

### 2.1 Money, items, progress, accounts

| Rule | Right (our code) | Wrong (what happened) |
|---|---|---|
| Money and its "paid"/"done" flag change in one statement or one save | `founder.lua`'s delivery: one UPDATE over several tables (`JOIN accounts`, `LEFT JOIN lunaris_payments`) | `tibiaot_house_upkeep.lua` takes the rent from the bank in SQL, but keeps "paid until" in the global key-value store, which reaches the database only at the hourly save: a crash in between charges again (L05) |
| Balances change with relative SQL | engine diff h01: `coins = coins + ?`; `vip.lua`'s `addVipDaysBought`: `vip_days_bought = vip_days_bought + %d` | Canary's own `Account::addCoins` read the balance and wrote it back, losing a website purchase made in between (L04) |
| Check-then-act in one step | `tibiaot_take_reset_code()`: `UPDATE accounts SET email_code = '' WHERE id = ? AND BINARY email_code = ? AND email_code_time >= ?`, then the row count; `CreateCharacter.php`: `GET_LOCK('tibiaot_create_character_<id>', 10)` around the count and the insert | five website pages read, checked, then wrote in separate steps (L03) |
| Write only what changed | `OTS_Account`/`OTS_Player` `saveChanged()` (ab9ae2ed); the admin editors' `tibiaot_row` fingerprint (c369ae3f) | accepting a guild invite while logging out wrote the old bank balance back (L02) |
| Async writes only where order doesn't matter | `anti_bot.lua` `AntiBot.flush`: an upsert that adds (`hunt_minutes + VALUES(hunt_minutes)`); `lunaris_gold_transfers`: insert only | `MH.savePlayer` upserted absolute totals async; the economy snapshot runs DELETE, then INSERT, async (L01) |
| In-memory counters never go backwards | `HOF.nextKillId = math.max(HOF.nextKillId, MAX(id) + 1)` (the fix proposed to C3) | `HOF.load()` reset the counter from the database while a kill's insert was still pending: ids repeat (L01's sweep) |
| Gold a script pays reaches the player in full: the coins that fit, the rest to the bank; tested with no capacity | `lib/quests/the_explorer_society.lua` `pay` (32d115f9): `player:addMoney`, then `Bank.credit` for the rest with "N gold coins transferred to your bank.", as Canary's NPC sale does (`npc.cpp` `applyGoldSaleProceeds`); `es_gates` pays with no capacity and finds the gold in the bank | the Explorer Society's buy-backs took the item and paid with `player:addMoney`, which in our build adds only the coins that fit (no drop, no bank): with full bags the gold was lost (L45) |
| A value written by SQL comes before the save that grants what it pays for, and its answer is read: a refused write is retried or the grant refused, never left (L96) | `moon_hunts.lua`: `MH.buy` writes the Marks, then `player:save()`; `MH.savePlayer` answers, and a refused write is written again by the next flush (da259c22); `daily_boosts.lua` records the day only once its reset's DELETE was taken (9a626b0e) | Moon Hunts wrote the Marks and left the goods for the next save; a refused Marks write was never written again; a refused reset was recorded as done (cloud T2-02, T2-04) |

- **The game's state, read on the website** (L99): a decision about money or items that depends on what the game
  holds in memory (a guild's bank while members play) reads who writes the table it uses and when, on every path
  (login, logout, death, respawn, Canary's 10-minute rewrite of `players_online`), errs toward refusing, and is
  tested on the paths that change the table (`ws2_players_online_death.php`).

### 2.2 Lua (the datapack)

- **Nil checks.** `reward_chest.lua:95` (upstream) calls `Game.getOfflinePlayer(con.guid)` and uses the result
  unchecked: one character that can't be loaded stops the loot for the rest of the team. Write `local p =
  con.player or Game.getOfflinePlayer(con.guid)`, then `if p then ... end`.
- **A Use's target.** A plain Use (an item without the client's multiuse flag, or a map item) passes a plain table
  `{uid = 0, itemid = 0, actionid = 0, type = 0}`, not an item and not nil: `target:isItem()` is a Lua error there.
  Check `type(target) == "userdata"` first (`register_actions.lua:252`), and let a test pass that table, never nil
  (L48: the Barbarian Test's horn).
- **Objects across `addEvent`.** Pass ids: `addEvent(function(pid) local p = Player(pid) if not p then return end ...
  end, 1000, player:getId())`.
- **Locals before use.** In `death.lua`, `handleGuildWar` (line 95) calls helpers declared at 116-133: at call time
  they are nil globals (L18). Declare helpers first; luacheck reports this as an undefined global.
- **`a and b or c`.** If `b` can be false or nil, `c` runs anyway (L16). Use `if ... then ... else ... end`.
- **Hot paths.** No query in `onThink`, per step, per kill or per hit. In a tick over every player, one batched query
  (`WHERE id IN (...)`, batches of 500), not one per player (L14: the VIP sync).
- **Keys that can stay missing.** Canary's key-value store keeps no "missing": each read of a key never set is a query.
  A key read on a hot path (by a tick, by the engine every second or every hit) is written once with the value its
  readers take for "missing" (L14 seen again: cloud T2-01, a39093e9).
- **Ticks over many players.** `pcall` each player's work and log a failure once. One bad player must not stop the pass
  for everyone (the anti-bot tick).
- **Bounded tables.** A table keyed by player is emptied at logout (a logout event) or limited.
- **SQL input.** Numbers through `%d`; text only through `db.escapeString(x)`, which adds the quotes:
  `VALUES (%s)`, never `VALUES ('%s')` (`death.lua:130` quotes it twice).
- **Names are unique.** For CreatureEvent and Action names, the first registered wins and a second one is dropped
  silently. Script load order is alphabetical on Windows and undefined on Linux, so two files must never define the
  same global.
- **Logs.** `[error]` only for real errors. A normal player action (a name check, a refused purchase) logs nothing.
  Every system logs one `[info]` line at start-up with its key numbers.
- **Decay.** An item a script makes (`Game.createItem`, `player:addItem`) starts no decay of its own, though its type
  has a duration: call `item:decay()` (no argument; an id would write the type) where it should run out, and check in
  the test that its time left drops (`getAttribute(ITEM_ATTRIBUTE_DURATION)` shows the full time on an item whose decay
  never started; L60). Its type needs a `decayTo` as well: a type with a duration and none never decays, whatever a script
  calls (Canary reads it as -1, `Item::canDecay`; `qb2_items_decay_to.php` fails on a new one), and a test's stand-in
  `decay()` follows the same rule (L86).
- **Waits a timer ends.** A wait that an `addEvent` ends is ended only by that timer: the state the timer clears is the
  check, never `os.time()` against the same end (whole seconds against milliseconds: up to a second early; L59). The
  timer carries a token (L54).
- **Login events.** Any login event's Lua error refuses that login, on every character (`CreatureEvents::playerLogin`),
  and a logout event's the logout (`playerLogout`, which also stops the logout events after it): such an event looks its
  library up when it runs and calls it under `pcall` with a nil guard, logging each distinct failure once with what was
  left undone, and its test removes the library and checks the login or logout still goes through (`rs10_waters`,
  `rs13_soothe`, `qb2_login_guards`; L70). The quest audit's `pitfall-login-unguarded` checks every script folder.
- **NPC talk (playtest chat A, 2026-10-15).** A greeting callback returns true (the default greeting follows) or false
  (refused: no talk); one that says its own greeting starts the talk itself (`npcHandler:setInteraction`) before it
  returns false; never nothing (nil refuses, with a warning). An NPC's own message callback and keyword handlers check
  the talk first (`npcHandler:checkInteraction`): the library calls them for players who never greeted (Captain
  Dreadnought took 4500 gold from one; the audit's `pitfall-npc-no-talk-check`). A word that no keyword takes closes
  a keyword's open question (the library); an NPC that keeps one open itself (`keepsKeywordQuestion`) closes every
  other one in its own code. A question's "no" ends it: `reset = true` in StdModule.say, `keywordHandler:reset` in a
  handler of its own (the library looks among an answered question's answers once more). An alias gets its node's
  answers (it copies only the ones its node has when it is made: `pitfall-alias-before-answers`).
- **NPC lines (D107, D108).** A long answer as one `npcHandler:say({ ... })` (the parts come 2 s apart); every word
  that leads on in `{braces}`: CipSoft's where TibiaWiki records the line, else the words the same NPC answers
  (`tools/npc-audit/n3-marks.php`; `n3-apply` refuses a spec without them; the audit's `pitfall-npc-no-highlight`).
- **Quest progress.** A hand-in takes the item (`removeItem` with the count, its result checked) before the step
  (`pitfall-handin-kept`); progress kept in KV sends `player:sendQuestLogUpdate()` when its Quest Log text changes
  (`pitfall-kv-progress-no-log`); the walkthrough counts "Your questlog has been updated." at every step.

### 2.3 PHP (the website)

- **Input:** `$country = isset($_POST['country']) && is_string($_POST['country']) ? $_POST['country'] : '';`. Never
  read a key before checking it (the 70 warnings of `account/create.php:89`).
- **State changes:** POST with `csrfProtect()`; a GET changes nothing (`admin/tools/reload_data.php` answers a GET with
  405 now).
- **Output:** Twig escapes by default; inside an attribute use `|e('html_attr')`; in PHP use `escapeHtml()`.
- **Lists:** no query per row; what changes rarely goes through `Cache::remember` with a time limit.
- **Tests on pages:** check the page's text, its status code, and that `logs\website.log` gained no line.
- **Work queues read in windows** (L97): a list read with a LIMIT and filtered in PHP afterwards (a feed that skips
  what it already sent) leaves out what it finished in the query, or moves a cursor past it; its test fills the window
  with finished rows first (`cloud_t4_discord_news.php`).
- **Rate limits** (L98): an address nginx limits is answered only in the spellings its key counts (the raw
  `$request_uri`: double slashes and case kept), or the key counts every spelling the code answers; the test reads the
  key from `install.sh` (`cloud_t4_endpoint_limits.php`).

### 2.4 Database

- **Schema:** idempotent (`ADD COLUMN IF NOT EXISTS`, as in `vip.lua:48`), in the bootstrap and in the code that
  needs it. A change that reaches the VPS only by hand will be forgotten.
- **Indexes:** every WHERE or JOIN on a hot path has one. Check with `EXPLAIN`: no full scan of a table that grows.
  Measure on data the size and shape of the launch's, on a scratch database: an `EXPLAIN` on an empty table proves
  nothing, and an index added from a reading can make a query slower (T4-17's two indexes took a first-mark query
  from about 61 index reads to 100,000; the website stability 2 chat, 2026-10-21).
- **Retention:** every log or history table has a rule (`economy.lua` keeps holders `keepHolderDays`), pruned counting
  from the real day (L15).

### 2.5 Scripts and ops

- PowerShell: `$ErrorActionPreference = 'Stop'`; bash: `set -euo pipefail`; shellcheck clean.
- A script can run twice safely.
- **Logs:** dated files or append with a size cap, never overwritten (L13).
- **Start order:** wait for MariaDB before Canary; the VPS units have `Requires=`/`After=`.
- **Processes:** pick them by full path (`$_.Path -eq "$R\server\canary.exe"`), never `Get-Process canary` alone.

### 2.6 C++ (engine and client, D65): what a review checks

- Locks are always taken in one order. A transaction's statements can't be interleaved by another thread (j01).
- Async database tasks have no order (`DatabaseTasks`, L01).
- A save step marks what it wrote as saved (clears a queue, a dirty set or a flag) only after the outer transaction
  commits, and writing the same queue again is harmless (an upsert, `INSERT IGNORE`): a failed later step or a failed
  commit leaves the whole of it to the next save (L92). Its test makes the step after it fail on a throwaway database,
  saves the same in-memory player again and reads the rows; a kill between two steps can't show it (the memory goes
  too).
- Every lookup is null-checked.
- The work at logout and at the save is bounded.
- Saves stay compatible with the database and the 15.11 clients. Every fix has a test and a rollback.
- A feature that sends one client's packets or view to another client (the livestream) is tested with the real
  receiving client, with a state only the sender's client has (a creature it met before) in front of the receiver: the
  packets carry what the sender's client knows and its kind of client's layout. Bots that don't read what they get
  prove only that the connection stays up (L68).

## 3. Test methods

### 3.1 Fail on the old code

1. Copy your changed file aside.
2. `tools\git\cmd\git.exe checkout HEAD -- <file>`.
3. Run the test: it must fail, for the reason the fix addresses.
4. Put your file back, and check `git diff --stat` shows only your change.
5. Run the test again: it passes.

For a datapack file, restore both copies (`server/` and `deploy/server-overrides/`), and remember that a running server
keeps the old code until it reloads.

A tool other chats run (`run.ps1`, the suites, `/test`, `bot_snapshot.php`, `copy-to-overrides.ps1`, the gate) is
different: the working tree's file is live for every chat the moment it is saved. Change it in a scratch copy, run its
test on the copy through the test's path override (`QG_RUN_PS1`, `QG_SNAPSHOT_SCRIPT`, ...), run the old version from a
copy too (never a checkout over the shared file), and write it into the working tree only at its announced commit
(L83). A mutation check breaks a copy, never the shared file.

A symptom that depends on a timer's phase (pings, creature thinks, saves, respawns) can pass many runs on the old
code. Prove such a fix with a test that drives the mechanism itself: send the exact input and read the exact answer,
as `deploy/tests/ls2_viewer_ping.php` does with a livestream viewer's ping bytes. Clean runs of the symptom prove
little: three runs miss a one-in-five symptom about half the time. Read both ends of a protocol exchange before you
name its cause (L71).

### 3.2 Standalone Lua with LuaJIT (no server)

- Load the file with stand-in tables for what it touches (`db`, `Result`, `Player`, `Game`, `logger`), run its
  functions, and check the results.
- `deploy/tests/p5_name_rules_game.php` runs a game file under LuaJIT from PHP and compares thousands of answers.
  `deploy/tests/p4_forge_dust_party.lua` uses stand-in tables for party rules.
- **Query counts:** the stand-in `db.storeQuery` counts its calls (the VIP sync must make one call, not one per
  player). Count the steady state too, not only the start: logins at other seconds, the hot paths' calls between ticks,
  ticks at the engine's real spacing (a global event's interval is a fixed rate: two ticks can be 59 s apart by
  `os.time()`): `qb_vip_sync.php` (lesson L85).
- **Async order:** the stand-in `db.asyncQuery` queues the queries, and the test runs the queue in reverse. Code that
  depends on order fails this; chained callbacks pass.

### 3.3 Server tests (`deploy/tests/run.ps1`)

- **Running:** one test per call when it uses a bot (they share Bot Tester 1). Always end with `t.done()`: one test
  that never ends blocks every later one. Never pipe or redirect `run.ps1`: Canary inherits the pipe and the caller
  hangs.
- **Before and after:** record the bot with `tools\php\php.exe deploy\tests\bot_snapshot.php save <file.json> ["Bot
  Tester 1"]`, and check it with `compare` at the end: exit 1 means something changed that shouldn't have.
- **The rules:** `deploy/quest-chats/BATCH-RULES.md` (sharing the server, the bot, restarts) and memory
  `quest-bot-testing`.
- **NPCs that walk** (lesson L94): an NPC with a `walkInterval` walks up to its `walkRadius` around its spawn, so
  hours into a regression it stands somewhere else than right after a start. A test that needs NPCs to hear the bot
  places it within 3 squares of every one of them, measured from where they stand at that moment (`pp1_royal_guards`'
  `besideCourt`), or holds them with `setMasterPos` and puts them back at the end (`g3_window_scene`). A test that walks
  the bot out of an NPC's reach walks until it is out, measured from where the NPC stands (`npc_window_test`'s
  `walkAway`), not a fixed number of steps.

### 3.4 Races on the website

A second database connection holds the row in an open transaction (`BEGIN; UPDATE ...`, uncommitted). The real page
request is then started, and the test waits until `information_schema.PROCESSLIST` shows the page's **own** statement
waiting (match its start, ignoring case: Canary runs `UPDATE accounts` and `UPDATE players` too). Then the second
connection commits or rolls back, and the test checks the result. Example: `deploy/tests/p5_astra03_r3.php`. The PHP
built-in server handles one request at a time, so the "other request" is always a database connection.

### 3.5 Races between the game and the website

`deploy/tests/p2_coins_one_step_locker.php` holds the row from PHP while the game acts, and a signal table tells each
side when to move.

### 3.6 Crashes between two steps

`deploy/tests/j02_crash.ps1` runs on server 2 only. It kills `canary.exe` by its full path at the moment between two
steps, starts it again, and checks what survived. Use it for anything that must never be paid twice or lost.

### 3.7 The log check after a server test

Note the time before the test. Afterwards, read `logs\canary-*.log` from that time (Canary writes dates as
YYYY-MM-DD since engine k06, 3bdb3a9f, 2026-10-07; logs from before it have day and month swapped). Any new `[error]`
or Lua script error fails the run, even when every check passed.

### 3.8 Query counts and timing

- **Website:** a Super Admin page view ends with MyAAC's `<!-- Queries done: N -->`. The tests log in as a bot account
  with raised web flags and put them back in a shutdown function (`deploy/tests/p5_astra03.php`).
- **Lua:** count `db` calls with stand-ins (3.2), and time a call with `os.clock()`: `systemTime()` doesn't move
  within one call.

### 3.9 Layout checks in the Lunaris Client (lesson L50)

- **Every text a box can show, set by the test:** call the code that makes the words (each hover and each state that
  changes them); never measure what the mouse or an earlier step left on the screen (the client's mouse is the last
  mouse message it got). Example: `deploy/ltc/feasibility/forge_suite.lua`, `r4_descriptions_<size>`.
- **Count what was measured:** a check fails when a part measured nothing, so "nothing seen" can neither pass nor pose
  as the bug. A check of Canary's log reads from a mark taken at the start (the log's length), not by the lines' dates
  (3.7: the date format changed on 2026-10-07).
- **Measure where OTClient draws:** in an HTML window the words are a text widget of their own inside the box (the
  box's own text stays empty): measure it against the box's padding rect, and take the copy the tab shows
  (`findWidgets` and `isVisible`; `findWidget` gives the first in OTClient's class index, which lists copies backwards).
- **Offline first:** a test mod in a scratch build can open an HTML window with no login (enable the game feature,
  stand in for what needs a player) and measure it in a minute, before a run on a shared server.
- **Against the reference (lesson L76):** a window modelled on CipSoft's client is measured against a picture of
  CipSoft's window, part by part (`deploy/ltc/lookcheck/`: an offline probe, the two side by side, a pixel heat map,
  text boxes and colours), and every number goes into the window's suite as a layout check within 1 px
  (`rewardwall_test.lua` `checkLayout`). An expected text comes from the reference or from the data as the server sends
  it, never from the code's own steps (the Reward Wall's test once agreed with "a a training sword"). A box's own words
  (not a child's) are drawn from its corner plus its text offset and wrap at its width less that offset: measure them
  against the inside of its frame. A scene covers the moves a player makes that change the state (a target walks off
  the screen, a relog), not only the states it sets up.

## 4. Review

### 4.1 Your own diff, every time

Read `git diff` line by line against `CLAUDE.md` section 3, and check:

- debug code is gone, and the comments say what the code does;
- both datapack copies are in, with the PATCHES row;
- no line-ending churn (`git diff --stat` shows only the lines you meant to change).

A finding names the cases its reviewer saw, not its class (lesson L93): before fixing a finding's list, search for the
class (the same arithmetic, the same data shape, the same call), and fix or record every case the search finds; where
the class can be read from data (items.xml, the loot lists), build the check over the whole class.

### 4.2 The adversarial review (Critical and High)

Before you commit a change that moves money, items, progress or account data, or touches logins, saves or the engine,
give a reviewer subagent the diff and this brief:

```text
Review this LunarisOT change (diff below). Using CLAUDE.md section 3 and deploy/QUALITY-STANDARDS.md section 2, try to
break it: item or gold duplication, two requests at once (two tabs, the website and the game together), a crash or
restart between two steps, a player who logs out, relogs or dies midway, nil or missing objects, wrong or hostile
input, async writes in the wrong order, a hot path made slower. For each problem: file:line, the exact sequence that
triggers it, the severity (Critical/High/Medium/Low), the smallest fix. Report only what you can show from the code.
```

Check each finding yourself before acting on it (the wheel review used reviewers plus skeptics: 45 of 48 findings held
up). Fix what is real, or record it in `deploy/LAUNCH-PLAN.md`.

### 4.3 Outside reviews

Astra (ChatGPT) reviews read-only zips; a Claude chat checks every claim (memory `outside-ai-review`,
`deploy/review-pack/VERIFY-CHAT-PROMPT.md`).

## 5. Where each test is registered

A test that no runner calls stops protecting us: register it in the same commit.

**Which tests block** (owner D118, 2026-10-16): only what the gate runs before every commit blocks: its static
checks, `tools-suite.ps1`, its offline tests (the six it names and `systems-suite.ps1`'s stand-alone PHP tests) and
the quest audit. A test in a runner that needs a server, a bot or a client runs **by hand**, when a chat chooses to:
a lesson or a record calls it that, never "a check that blocks". A test that needs no server belongs where the gate
runs it (part A of `deploy/IMPROVEMENT-LOOP-2026-10.md`: of 86 lessons, 49 rested on by-hand runners).

- **Quest tests:** the `$Quests` table in `deploy/tests/quest-regression.ps1`.
- **NPC tests:** `deploy/tests/npc-regression.ps1`.
- **Other server tests:** `deploy/tests/*.lua`, run by name with `deploy/tests/run.ps1`. Add them to the runner of their
  area.
- **Standalone tests** (LuaJIT with stand-ins, the tools; no server): `deploy/tests/tools-suite.ps1`. The NPC library's
  (`pa1_npc_pacing`, `pa3_questlog_logic`, `pa5_npc_traps`) and real NPC files' (`pa5_npc_files`: money and items in a
  talk, with no gold on a bot) are there since playtest chat A (2026-10-15).
- **Website suites:** `deploy/tests/*.php`, run by `deploy/tests/website-suite.ps1` (the read-only ones; `-WithBots` for
  those that use Bot Tester 3's account). `scripts\quality-gate.ps1 -ListServerTier` lists it and the other suites
  that need a server, a bot or the owner.
- **Client suites:** `deploy/ltc/` (the client chats). A client test of an engine fix goes into
  `deploy/tests/engine-suite.ps1` as a script with its `Path` (the livestream viewer test, `livestream-run.ps1`, L68).
- **The quality gate, before every commit to a shared area:** `powershell -ExecutionPolicy Bypass -File
  scripts\quality-gate.ps1` (the staged files; `-All` before a hand-over). It runs the static checks below, the offline
  tests and `tools-suite.ps1`, reads only, and names any new failure; known ones are in
  `deploy/tests/quality-gate-known.txt`, today's luacheck and shellcheck warnings in `tools/quality-gate/`.
- **Static checks:**
  - `tools\php\php.exe tools\storage-check.php ...` and `tools\quest-audit\quest-audit.php` (memory
    `tibiaot-project-basics`);
  - `tools\luacheck\luacheck.exe`;
  - `tools\shellcheck\shellcheck.exe`;
  - `tools\php\php.exe tools\records-check.php`: no D, lesson or finding number used twice (L25). `--plan=` and
    `--lessons=` check other copies.

## 6. Prompts for the next chats

A prompt is the next chat's whole start: what it misses, the chat guesses (owner D103; memory `chat-prompt-kickoff`).
`tools\php\php.exe tools\improvement\prompt-check.php --files=<it>` checks the parts marked (lint), and the gate runs it
on every prompt file it commits (owner D118).

Above the `---` line:

1. `# Prompt: <the chat>`, who wrote it, from which records, and "Everything below the line is the prompt" (lint).
2. **Model and effort, with one line on why** (lint): Opus 5.5 by default; extra for plan-driven work; max for C++,
   security, the Critical class and wide shared changes; Fable 5.1 only for one step Opus at max could not crack.
3. **Order and side by side** (lint): what it waits for (by commit), what runs beside it, the servers, bots and ports,
   booked by message.
4. **Owner** (lint): when the owner is needed; the owner's steps first.
5. **Estimated work**, per part (lint warns).
6. **The kickoff in a `text` block** (lint): the repo path, this file's own path, "read it in full and follow it
   exactly: everything below the --- line is your prompt", the start section, the parts in order, "Quality over speed".

Below the line:

7. **At the start** (lint): the session title; the owner's to-dos (`records-view.php --owner-todo`); `ListAgents`; the
   board row; the messages; the reading list (files, sections, memory notes, lessons by number).
8. **The files to stay out of**, and "check every mapped fact against today's code": a prompt is a snapshot.
9. **Each part:** what and why, the cause with file:line where known, a test that fails on the old code first (lint
   warns), the regression (`scripts\quality-gate.ps1 -Suggest`), the records.
10. **The traps of the work:** shared tools in scratch copies (L83); never pipe a test; server windows by message.
11. **At the end** (lint): the board row to Finished; the records (a D number read right before staging,
    `records-check.php`); the lessons; the next chats, each with model, effort and a prompt file.