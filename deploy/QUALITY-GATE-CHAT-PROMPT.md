# Prompt: the quality gate chat (the safety net `CLAUDE.md` names, and the test tools' known faults)

Written 2026-10-15 by the next-chat research chat ("LunarisOT next-chat research: 2 quality tasks (prompts)") at the
owner's request: two quality tasks for Opus 5.5 at high effort, in two chats that don't conflict. The other one is
`deploy/QUALITY-BACKLOG-CHAT-PROMPT.md`. Why this chat now:

- **The gate every chat is told to run doesn't exist.** `CLAUDE.md` section 5 says "`scripts\quality-gate.ps1` (once it
  exists; the quality review night of 2026-10-06 builds it)". That night never ran: there is no session-log row after
  its prompt, no `deploy/QUALITY-REVIEW-2026-10-06.md`, no `scripts/quality-gate.ps1`, no `.luacheckrc` anywhere, no git
  hook (only `.sample` files) and no CI (checked 2026-10-15, 19:15).
- **Lessons promise a check that isn't there.** L12 (overrides equal their `server\` copies), L16 (`and nil or`), L18
  and L41 (undefined globals, `addKeyword` without a callback), L22 (table rows), L35 (EXPLAIN), L55 (the website suite)
  all name "the quality gate" or "a luacheck rule" as their prevention. L25's index row says the gate is part of its
  prevention: the record claims more than is true until the gate exists.
- **324 of 839 test files in `deploy/tests` are called by no runner** (245 Lua, 37 ps1, 35 php, 7 sh; 31 helper
  libraries left out), and one of them already fails unseen: `p5_name_corpus.php` 3/4 since 0376b948 (2026-10-05).
- **The test tools have recorded faults with no owner:** two runs at once on one server (finding (169)), server 2 left
  down by `run.ps1 -Server 2 -Restart` (the reward wall chat's (15)), `/test` reporting a top-level failure to GOD only
  ((125)), `bot_snapshot.php` hashing whole rows ((14)), `copy-to-overrides.ps1` stopping on a second copy ((142)),
  `start-all.ps1` overwriting three logs (the quality review's (14), lesson L13).
- **It's cheap to run.** Measured on 2026-10-15: every offline check below takes about 40-60 s together.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high**. Tooling and tests, no money path, no engine, no client C++. The risk is
  breaking a shared tool every chat uses (`run.ps1`, `/test`): standalone tests, a seeded failure for every check, and a
  message to every chat before a shared tool's commit carry the quality. Fable 5.1 is not needed.
- **Order:** it can start now. **Side by side with** the quality backlog chat (`deploy/QUALITY-BACKLOG-CHAT-PROMPT.md`),
  the Lua fixes chat, engine chat N, chats E, F and G, N2, V1, V2, client chat 4 and the quest lanes: it uses no game
  server, no login server, no bot and no client window, and it edits only the tool files listed in "Owns" below.
  - **One wait:** playtest chat A committed `deploy/tests/tools-suite.ps1`, `npc-regression.ps1`,
    `quest-regression.ps1` and `deploy/QUALITY-STANDARDS.md` between 16:56 and 17:00 on 2026-10-15. Under the 6-hour rule
    they are chat A's until about 23:00 that day, or until chat A says it is done. Ask it first; parts A-C don't need
    those files.
- **Owner:** a few minutes at the start (the to-dos); one 🛑 at the end: the line in `CLAUDE.md` section 5 (the owner's
  rulebook) and in `QUALITY-STANDARDS.md` section 5 that replaces "once it exists" with the gate's command.
- **Estimated work:** about 9-12 h. Part A 3-4 h, part B 2-3 h, part C 1-2 h, part D 2-3 h, part E 1 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE QUALITY GATE CHAT. Read deploy/QUALITY-GATE-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the messages to the chats it names, the reading list). Then do parts A to E in order. You use no game server, no login server, no bot and no client window. Every check you add must catch a failure you seed on purpose before you trust it. Message every chat before you commit a change to run.ps1 or /test. At the end, ask me about the CLAUDE.md line, then tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`):

- Canary v3.6.1 with our engine diffs (`deploy/canary/fixes/`);
- the OTServBR datapack (`server\data`, `server\data-otservbr-global`), with our changed files in
  `deploy\server-overrides`;
- our MyAAC website (`website\`), our Go login server (`deploy\login-server-overrides\`), MariaDB;
- client 15.11: the Lunaris Client (`deploy\ltc\`) is the one we ship (D104).

Live payments start Fri 30 Oct, the beta Sat 14 Nov 2026, the launch Sat 12 Dec.

This chat, **the quality gate chat**, builds the safety net every chat is told to use (`CLAUDE.md` sections 4-6), and
fixes the test tools' recorded faults. It adds no game feature and changes no game file except the `/test` harness (part
D3).

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules for this chat:**

- **No servers.** Never start, stop, restart or `/reload` Canary (server 1 `server\`, server 2 `server2\`), either login
  server or the website. Never run `run.ps1`, a regression, a suite other than `tools-suite.ps1`, the soak test or a
  client runner, except the one booked check in part D1. The gate itself never does any of these.
- **Writes:** the gate writes only under `logs\quality-gate-<stamp>\`. Its child processes get `TMP` and `TEMP` pointed
  there. quest-audit gets `--out=` that folder (its default, one folder a day, is overwritten by later runs). It never
  stages, resets or checks out anything: the git index is shared (L08).
- **`deploy\out` is never swept.** It holds dozens of client and bundle copies full of Lua and PHP.
- **"Changed files"** in a shared working tree include other chats' uncommitted files. The gate's default is the staged
  files (`git diff --cached --name-only`); `-Files <list>` and `-Since <commit>` are explicit; `-All` is everything. The
  report says which listed files have uncommitted changes the caller may not own.
- **Only free sources**; no Firecrawl, PixelLab, Weave or other paid tool, and every subagent's prompt says so.
- **Tool traps** (memory `tibiaot-project-basics`, lesson L19):
  - git is `tools\git\cmd\git.exe`, PHP `tools\php\php.exe`, LuaJIT
    `tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe`, luacheck
    `tools\luacheck\luacheck.exe` (v1.2.0), shellcheck `tools\shellcheck\shellcheck.exe` (v0.11.0), Go `tools\go\bin\go.exe`.
  - The Grep tool rooted at `server` finds nothing: search `server\data` and `server\data-otservbr-global` apart, or use
    `Select-String`.
  - PowerShell 5.1:
    - check `$LASTEXITCODE` after every native tool, and don't let `$ErrorActionPreference='Stop'` meet a tool that
      writes to stderr;
    - `-File` passes "a,b" as one string;
    - wrap results in `@()` before `.Count`;
    - variable names ignore case (`$r` is `$R`);
    - `>` writes UTF-16, and `Set-Content -Encoding utf8` adds a BOM;
    - a `.ps1` without a BOM is read as ANSI: keep the gate ASCII.
  - Never pipe a runner into `Select-Object -First` (L07). Never `Start-Process -Wait` a script that can start Canary.
  - `server\docs\lua-api\lua_api.json` has both `KV` and `kv` keys: PowerShell's `ConvertFrom-Json` fails on it, so read
    it with PHP.

## At the start

1. Title your session "LunarisOT quality gate: the gate, luacheck, runners, test tools". Read out the owner's open to-dos
   briefly (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row:
   - **Owns:** `scripts/quality-gate.ps1`, `deploy/tests/quality-gate-known.txt`, the luacheck config and baseline (part
     B: `tools/quality-gate/`), the gate's own tests, `deploy/tests/run.ps1`, `server\data\scripts\talkactions\god\tibiaot_test.lua`
     and its override copy, `deploy/tests/bot_snapshot.php`, `tools/copy-to-overrides.ps1`, `scripts/start-all.ps1`, a
     proposal file `deploy/tests/RUNNER-GROUPING.md`; your rows in LAUNCH-PLAN, LESSONS and PATCHES.
   - **Uses:** no server, no bot, no client; one booked check on server 2 in part D1.
3. Message, in `CLAUDE.md` section 2's format:
   - **playtest chat A** (busy on 2026-10-15): you will add the gate's checks to `tools-suite.ps1` and a line to
     `QUALITY-STANDARDS.md` section 5 after its 6-hour window, or when it says it's done; ask for its answer;
   - **the quality backlog chat**, if it runs: you change `run.ps1` and `/test`, which its tests use; you'll tell it
     before each commit. Its new quest-audit check (its part B) is called by your gate as it is;
   - **the Astra 03 verify chat** ("Website accounts review round 2"), whose board row still holds `CLAUDE.md`,
     `QUALITY-STANDARDS.md`, `LESSONS.md` and `QUALITY-REVIEW-CHAT-PROMPT.md` (since 2026-10-05; it looks stale: say so to
     the owner, don't delete the row);
   - every other busy chat: one FYI that the gate exists once part A is committed, and how to run it.
4. Read:
   - `CLAUDE.md` (sections 4-6 above all); `deploy/QUALITY-STANDARDS.md`; `deploy/LESSONS.md`'s index and L06, L07, L12,
     L13, L16, L18, L19, L22, L25, L31, L41, L50, L55, L58, L62;
   - `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` Part F (lines 333-371) and section 9.1: what the 2026-10-06 night was to
     build. This chat takes Part F, Part B's items 4-5 and the tooling items of section 9.3. The rest of that prompt
     stays as written; the quality backlog chat takes its Part C items;
   - memory `tibiaot-project-basics` (the checks and their commands), `quest-bot-testing` (`run.ps1`, server 2's sync,
     the traps), `rules-quality-lessons-team`;
   - the runners: `deploy/tests/tools-suite.ps1`, `website-suite.ps1`, `engine-suite.ps1`, `systems-suite.ps1`,
     `login-suite.ps1`, `release-suite.ps1`, `quest-regression.ps1` (its `-List` is offline and writes nothing),
     `npc-regression.ps1`, `deploy/tests/run.ps1`, `deploy/ltc/check-lua.ps1` (how the client's luacheck guard builds
     its globals list), `deploy/ltc/build-ltc.ps1` step 4.
   - In the tracker (rows move, so find them by title): "Findings (quality review 2026-10-06)" items (12), (14), (16),
     (18); "Finding: no runner calls the Lunaris Client's tests together"; "Findings (the release build chat ...)" (6),
     (10); "Findings (the reward wall chat ...)" (5), (14), (15); "Findings (engine chat K, 2026-10-07)" (13);
     "Findings (S2 Phase Regalia art ...)" (5); "Findings (P0-H1 Gnome chain ...)" (169); "Findings (P0-F Kilmaresh +
     Grave Danger ...)" (141), (142); "Findings (P0-G2 Upper Roshamuul ...)" (123), (125); "Findings (A: NPC talk, ...)"
     (20).

## What the research measured (2026-10-15, about 19:15; a snapshot, check it again)

| Check | Command | Time | Result |
|---|---|---|---|
| Record numbers | `tools\php\php.exe tools\records-check.php` | 0.05 s | OK |
| Storages | `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data` | 0.4 s | 0 missing |
| Quest audit | `tools\php\php.exe tools\quest-audit\quest-audit.php --out=<dir>` | 7 s | 496 known, 0 new. It rebuilds `tools\mapaudit\mapaudit.exe` when `main.go` is newer |
| Lua syntax | one LuaJIT process calling `loadfile()` over a file list (3,261 files: the overrides and the tests) | 0.3 s | 0 failures. `luajit -bl` per file costs about 8 ms a process |
| PHP syntax | `tools\php\php.exe -l a.php b.php ...` in batches of 100 (774 tracked files) | 0.7 s | 0 errors |
| luacheck, upstream's flags (`server\.reviewdog.yml`) | `luacheck deploy\server-overrides --formatter=plain --no-color --no-config --no-global --no-unused --no-unused-args --no-cache --no-max-line-length --no-max-code-line-length --no-max-string-line-length --no-max-comment-line-length --ignore 4 211 212 213 311 542` | 2 s | 6 warnings: unreachable code (`npc\cobra.lua:70`, `actions_fire_bug.lua:120`, `actions_oldLock.lua:29`), `not (x == y)` (`register_actions.lua:1172`, `creaturescripts_Izcandar.lua:66`, `:69`) |
| luacheck, undefined globals | `--no-config --std luajit --no-unused-args` | 4 s | 101,488 warnings: W113 71,892 over 1,155 names (588 used once or twice: where typos hide), W631 27,532 (line length: turn off), W112 856, W111 487 |
| shellcheck | `shellcheck -f gcc <15 tracked .sh>` | 1.7 s | `deploy/linux/*.sh` clean; 11 in test harnesses (`install-gamekey-check.sh` SC2329 x4, SC2034 x3; `install-hardening-check.sh` SC2016 x4) |
| Overrides = `server\` copies | size, then MD5, for every file under `deploy\server-overrides` | 3.5 s | 2,626 files, 0 differ |
| Tests in a runner | names matched outside comments in the 8 suites, npc-regression's patterns, `quest-regression -List`, and every script they reach | 1.3 s | 324 orphans |
| tools-suite | `deploy\tests\tools-suite.ps1` with TMP/TEMP pointed at a scratch folder | 7.6 s | 25/25 |
| Offline tests in no runner | `php deploy\tests\<name>`: `p5_name_corpus`, `p5_name_rules_game`, `p3_daily_boosts_rules`, `qs_scan_fixes`, `p5_password_mails`, `release_datapack_test` | 0.1-4.7 s each | **`p5_name_corpus` fails 3/4** (its "Test Server" refusal reports NOW PASSING since 0376b948 made `test_server.lua` a stub: the expectation is stale, the filter is fine); the rest pass |
| Client offline checks | `deploy\ltc\check-lua.ps1`, `check-styles.ps1`, `feasibility\spells-test.ps1` (all read `deploy\out\LunarisClient`, read only) | 2 s, 2 s, 0.2 s | clean, clean, 14/14. `feasibility\preset_name_test.lua` is called by nothing |
| Marketing facts | `tools\php\php.exe deploy\marketing\check-facts.php` | 0.1 s | PASS, 26 WARN |

The research's scratch scripts (`orphans-strict2.ps1`, `syntax_all.lua`, `orphans-final.csv`) were in a session's
temporary folder: rebuild them in the repo; don't look for them.

## Part A: `scripts/quality-gate.ps1`, the offline tier

1. **One command, for every chat, before a commit** (`CLAUDE.md` section 5). Parameters: `-Files`, `-Since`, `-All` (the
   default is the staged files), `-Quick` (only the checks that take under 10 s together), `-ListServerTier`.
2. **The checks, in this order** (each named, timed, PASS/FAIL/WARN, with its output in the stamped folder):
   1. `records-check.php` (L25).
   2. storage-check, with the command above (must be 0).
   3. quest-audit with `--out=` the stamped folder ("0 new problems").
   4. Lua syntax: one LuaJIT process over the changed `.lua` files (with `-All`: the overrides and `deploy\tests`).
   5. PHP syntax: `php -l` in batches.
   6. luacheck against its baseline (part B).
   7. shellcheck on the tracked `.sh` files, against a baseline.
   8. **Every file in `deploy\server-overrides` equals its `server\` copy** (L12): size first, then a hash; a FAIL names
      the file.
   9. **Every test is named by a runner, or listed as known** (L06, part C): a WARN, not a FAIL, until R1's grouping is
      in.
   10. **The tracker's tables keep their shape** (L22): in `deploy/LAUNCH-PLAN.md`, `deploy/PATCHES.md`,
       `deploy/LESSONS.md` and `deploy/TEAM-BOARD.md`, every table row has its header's column count, and no line holds
       two rows. Count only real `|` separators: escaped `\|` and pipes in backticks don't split a cell.
   11. `tools-suite.ps1`.
   12. The offline tests in no runner (the table above) and `release_datapack_test.php`.
   13. When `deploy\out\LunarisClient` exists: the three client checks and `preset_name_test.lua` (read only).
   14. `check-facts.php`.
   15. Optional with `-Go`: the login server's `go test ./src/...` and boss-sprites' tests, each in a scratch copy with
       `GOPROXY=off GOTOOLCHAIN=local GOFLAGS=-mod=readonly`. Never `build-login-server.ps1`: it overwrites the live
       login server's exe.
3. **The known-failures file** `deploy/tests/quality-gate-known.txt`: one line per known failure, with its tracker
   reference. An old failure is reported as known; a new one exits 1. Seed it with what is known today:
   `p5_name_corpus` (until C2 fixes it), the 6 luacheck and 11 shellcheck lines (until part B's baseline replaces them),
   and, for the server tier's list, `qp1_guide_keys` (finding (20)), `af1_start`, `af3_rhargu` (playtest chat A's
   session-log row) and `p0e2_pale_count` (flaky).
4. **`-ListServerTier` prints what needs a server**, with its command, what it uses (server, bot, port, about how long)
   and the announcement it needs. It never runs any of them:
   - website-suite (with and without `-WithBots`), the crawl, page-check, login-suite;
   - quest-regression, npc-regression, engine-suite and systems-suite (with and without `-WithRestarts`);
   - release-suite (`-Quick`, full, `-Live`), the soak test, the client runners.
5. **Prove every check (L31):** for each one, seed a failure in a scratch copy or a temporary file the gate is pointed
   at with `-Files`, and see that check fail with a message that names it. Examples:
   - a Lua syntax error;
   - an override that differs from its `server\` copy;
   - a duplicated finding number;
   - a table row with a missing cell;
   - a new luacheck warning;
   - a test named by no runner.

   Take each seed out again, and put the proof in the gate's own test, `deploy/tests/tools_quality_gate.php`, which
   tools-suite calls (after chat A's window).
6. Under 60 s for `-All` without `-Go` on this PC; measure it and write the number in the script's header.

## Part B: luacheck for the datapack, with a baseline

1. **A config** (`tools/quality-gate/luacheckrc.lua`, passed with `--config`; no `.luacheckrc` at the root, which
   OTClient's and Canary's own trees could pick up): `std = "luajit"`, W631 off, unused-argument noise off, and
   Canary's globals.
2. **The globals list**, generated, never typed by hand:
   - Canary's own API documentation, `server\docs\lua-api\lua_api.json` (git-ignored, written 2026-10-03: regenerate it
     only if a start writes it anyway; never restart a server for it), read with PHP;
   - quest-audit's `qaEngineConstants` (it writes `<out>\lua\engine-constants.lua`);
   - the datapack's own globals, collected the way `deploy/ltc/check-lua.ps1` does for the client (a W111 pass first).

   Write the generator and its output into `tools/quality-gate/`.
3. **A baseline of today's warnings** (file, code, message, the line's text, not its line number, so edits above it
   don't move it). The gate reports only new warnings. The baseline may shrink: a fixed warning drops out. The quality
   backlog chat fixes several of today's warnings beside you, so take the baseline at the start and refresh it at the
   end.
4. **Three rules from the lessons**, each with a seeded failure (part A5):
   - L16: `and false or` / `and nil or`;
   - L41: an `addKeyword({` line without `callback =` in NPC files;
   - W314 (a field assigned twice in one table: finding (141)).
5. **Read the 588 rare undefined names** (used once or twice) for real typos. Each one in a file no active chat holds
   is a fix with its test, in its own commit. Each one in another chat's file is a message and a tracker line.

## Part C: tests that no runner calls

1. **The orphan scan as a gate check** (part A, check 9), with a list of known orphans that shrinks as R1 groups them.
2. **`deploy/tests/RUNNER-GROUPING.md`**, a proposal for R1, the beta readiness chat:
   - which runner each of the 324 orphans belongs in, how long it takes, which server and bot it uses;
   - which are destructive or hang and must be fixed before any runner calls them (`p0e2_depot_limits` hung server 2
     on 5 Oct; tests that replace `math.random`; registrations repeated);
   - which are obsolete (their feature changed or was scratched, D93 and D102).

   Don't add server tests to `quest-regression.ps1` or `npc-regression.ps1`: those belong to the quest chats and chat A.
   Send them the list instead.
3. **`p5_name_corpus.php`'s stale expectation** (0376b948 made `test_server.lua` a stub): fix the test, not the filter.
   Its line still checks that a real refused name is refused. Show the old test failing and the new one passing.
4. **The client's offline checks** into the gate (part A, check 13), which closes the row "Finding: no runner calls the
   Lunaris Client's tests together" for its offline half. The server half stays as `-ListServerTier` lines.
5. **The release build chat's (10):** the six `install-*-check.ps1` and `release-suite.ps1` go into `-ListServerTier`
   (they need Git bash, and `-Live` needs the owner's OK). Run nothing.

## Part D: the test tools' known faults

Every chat uses these tools, so for each: a standalone test that fails on the old file, a message to every busy chat
before the commit (what changes, what they must do differently: ideally nothing), and the tools-suite test in the same
commit.

1. **`run.ps1`: one run per server at a time (finding (169)), and server 2 started in the right order (the reward wall
   chat's (15), the same as C3's (65)).**
   - Design it as a per-server lease, not a refusal that breaks a long regression between two of its calls:
     - the outermost runner (`run.ps1`, `quest-regression.ps1`, `npc-regression.ps1`, a suite) takes the lease for the
       whole run (a named mutex or a lock file holding its PID and start time);
     - the runs it starts inherit the lease through an environment variable;
     - a second run on that server waits a short time, then refuses, naming when the other run started (never its
       command line);
     - a lease whose process is gone is free.
   - With `-Server 2`: `setup-server2.ps1 -Sync` before the login server starts, and server 2 never left down when the
     sync refuses.
   - Test the lease in PowerShell alone: two processes, one holding it, with no Canary involved.
   - Then **one real check**: `run.ps1 -Server 2` with one harmless test (no bot), in a window booked by message with
     server 2's users. Read the Canary log from that start.
   - `quest-regression.ps1` and `npc-regression.ps1` take the lease through `run.ps1` as they are. If they need a line
     to hold it for their whole run, that line is chat A's or the quest chats': send them the line.
2. **`bot_snapshot.php` hashes whole rows (the reward wall chat's (14)):** any new column looks like a bot change. Hash
   only the columns the "before" file has.
3. **`/test` reports a top-level failure to GOD only (finding (125)):** `tibiaot_test.lua` 260-262. Write a result line
   the runner reads.
   - It's a datapack file: both copies, and it goes live at the next restart of either server. Announce it.
   - Its class guard (50e13910) and its tests in tools-suite must still pass.
4. **`tools/copy-to-overrides.ps1` stops on a file's second copy (finding (142)):** line 22, `git show` under
   `$ErrorActionPreference = 'Stop'`.
5. **`scripts/start-all.ps1` overwrites `logs\mariadb.log`, `logs\login-server.out.log` and `logs\website.log` at every
   start** (the quality review's (14), lesson L13: the MariaDB side of the 5 Oct outage was lost). Lines 27, 48 and 60:
   dated files, as `run.ps1` already writes Canary's. Test it with a dry run of the changed function. **Never run
   `start-all.ps1` or `stop-all.ps1`.** `website-suite.ps1` overwrites `logs\website-suite\<name>.txt` the same way:
   that's chat A's file today, so send it the line.
6. **Recorded only, unless they take minutes:**
   - `setup/tibia-protocol.php` retries only HTTP 429, while the login server's "Too many logins" is HTTP 200 with an
     error code (engine chat K's (13));
   - the S2 finding (5): deleted test characters' `kv_store` rows. Write the read-only query for the server tier's list;
     deleting them is the owner's call;
   - `release-build-run.ps1`'s junction to `tools\` (the release build chat's (6)).

## Part E: the gate in the rules, the records, the hand-over

1. 🛑 **The owner:** may the gate's command replace "(once it exists; ...)" in `CLAUDE.md` section 5?
   - Recommended: yes, `scripts\quality-gate.ps1` before every commit to a shared area, and `-All` before a hand-over.
   - The same line goes in `QUALITY-STANDARDS.md` section 5, whose lines 258-259 still say there is no single website
     runner (wrong since `website-suite.ps1`).
   - Stage each line alone (`tools\php\php.exe tools\git-stage-rows.php`).
2. **The lessons:** a "Seen again" or status line on L06, L12, L16, L18, L22, L25, L41 and L55 that names the check now
   blocking the class, with its commit.
3. **The tracker:** strike each finding you fixed where it is ("fixed by the quality gate chat in <commit>, test <name>,
   <date>"). For the quality review row's (12), (14), (16) and (18), say which parts are done and which stay for whom.
   Add your own findings, each with its owner and severity.
4. **Memory:** in `tibiaot-project-basics`, how to run the gate and what it never does.
5. **Board and hand-over:** your row to "Finished". Then name the next chats (CLAUDE.md, D103), at least R1's
   runner-grouping work, with its model, effort and a prompt file.
