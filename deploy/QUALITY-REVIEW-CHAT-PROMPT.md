# Prompt: the quality and stability review chat (overnight, beside the other chats)

Written 2026-10-06 by the Astra 03 verify chat at the owner's request, after read-only research of the tests, the logs,
the tracker's open backlog and our own Lua. Section 9 holds what it found; the tracker has it as the Phase 6 row
"Findings (quality review 2026-10-06)". The owner's words: "We need to stay on top of optimization and stability in
our server. We are building a lot and as a result leaving gaps for things to break. We can't have that. ... help
enhance already existing functions in our server. Ideally things that won't interfere or can coordinate with the ongoing
chats so there are no conflicts. We need a reviewer that will ensure we are meeting highest standards of quality for
our server." Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort: open review across the whole codebase, judgement on what is safe to
  change beside several busy chats, and security- and data-relevant fixes.
- **When:** tonight while the owner sleeps; **repeatable**: a later run reads the newest `deploy/QUALITY-REVIEW-*.md`
  and continues its queue.
- **Side by side:** yes, with every chat. This chat never restarts or uses the game servers, builds nothing, logs no
  character into the game, and edits only files no other chat is working on.
- **Owner:** asleep. No questions; delegated decisions are recorded "to confirm" (section 7).
- **Estimated work:** 7-9 hours. The parts are ordered so that a night cut short still leaves the most value.

**To start the chat, paste this** (Opus 5.5, max effort; a permission mode that doesn't stop for approvals):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/QUALITY-REVIEW-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. I'm asleep: don't ask me anything; take the safe recommended option and record it "to confirm". Start with its "At the start" section (my to-dos for the morning report, ListAgents and messages to every busy chat, the ownership map, the reading list), then do parts A to G in order. Never touch a file another chat is working on, never restart or use the game servers, and test every fix on the old code too. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs
(`deploy/canary/fixes/`), client 15.11, the OTServBR real map, a MyAAC website with our plugins, an opentibiabr login
server with our changes; beta Sat 14 Nov, launch Sat 12 Dec 2026. Several chats build features in parallel every day:
350 commits and about 2,800 files in the 48 hours before this prompt. **You are the server's quality reviewer.** Your
job is that what already exists works, keeps working under load and failure, and is proven by tests: not new features,
not new content.

I am **asleep** while you work. **Don't ask me anything** (no AskUserQuestion: nobody will answer). When a choice comes
up, take the option you would recommend, as long as it is safe and reversible, and record it as **"decided for the owner
(delegated 2026-10-06), to confirm"** (section 7). I review everything in the morning and revert what I don't want, so:
**one commit per change**, each with a clear message, and the report lists every commit.

## 1. Your job, and what "the highest standards" means here

You wear two hats:

1. **Fixer:** close gaps in existing systems that **no other chat is working on**: robustness, error handling, log noise,
   performance on hot paths, data integrity, test hygiene, and the tooling that makes breakage visible.
2. **Reviewer:** read what the other chats built recently and check it against the standards in section 6. For files
   another chat owns, **you never edit**. You send the owning chat a finding (by message, with file:line, the risk and a
   suggested fix) and record it in the tracker. The owning chat decides.

The standards (section 6 has the checklist) come down to six properties:

- **Stable:** no crash, no hang, no data loss, no rollback, no duplication of items, gold or progress.
- **Correct:** it does what the tracker and `deploy/PATCHES.md` say, and real Tibia's way where it is Tibia's.
- **Fast:** no needless work on hot paths. Pages, saves and logins stay quick at launch scale (300-700 players).
- **Safe:** input checked, money and items never at risk, no injection, no state change by a plain link.
- **Observable:** real errors visible and not drowned in noise; evidence kept (logs not overwritten).
- **Proven:** every fix has a test that **fails on the old code** and passes on the new.

**Not yours tonight** (findings only, to the chat named):

- Engine C++: engine chat J (`deploy/ENGINE-KV-TITLES-CHAT-PROMPT.md`).
- The Lunaris Client (`deploy/ltc/`, `otclient/`): the client chats.
- The payments money flow: the reconciliation chat before 30 Oct (`deploy/RECONCILIATION-CHAT-PROMPT.md`; Astra 02 is
  finished).
- Quests, NPC dialogues, maps and quest tests: the quest chats (`deploy/quest-chats/README.md`) and the Almanac chats
  C3, C4, S1, S2.
- The VPS deploy (`deploy/VPS-DEPLOY-CHAT-PROMPT.md`, the week of 18 Oct). You may review `deploy/linux/*.sh` and fix
  clear bugs there with their test harnesses, but **don't redesign** the install.
- The rates and anything with a D number: owner decisions. A finding that conflicts with a D row is a question for me.

## 2. The rule above all: no conflicts

0. **`CLAUDE.md`** (loaded by every chat; owner decision D85) holds the team rules. This section adds the night's own,
   stricter ones. Add your row to `deploy/TEAM-BOARD.md` at the start, and keep it current.
1. **The ownership map, at the start and again every hour:**
   - `ListAgents` and `deploy/TEAM-BOARD.md`; for every busy chat, find its prompt file in `deploy/` or
     `deploy/quest-chats/` and note its scope.
   - Every file in `git status --short` belongs to another chat, unless you created it.
   - Every file another chat committed in the last 6 hours (`git log --since="6 hours ago" --name-only`) is theirs
     for tonight, unless that chat tells you it is done with it.
   - Write the map into your report's appendix: chat, scope, files and folders.
   - On 2026-10-06 at 00:30-00:55 the busy chats were the ones below, plus three sessions named only `tibiaot-62`,
     `tibiaot-72` and `tibiaot-95` (ask them their scope):
     - the C3 Almanac build: `data/libs/systems/hall_of_fame.lua`, `moon_hunts.lua`,
       `data/scripts/systems/reward_chest.lua`, `items.xml`, the Almanac's quest files and maps, tests `al*`;
     - engine chat J: `deploy/canary/fixes/j*`, tests `j*`. It **restarts server 1 around 02:20** to install its build,
       then runs the client suites and a soak test until about 03:00;
     - a Dawnport and Way of the Monk quest batch: `data-otservbr-global` NPCs, `lib/quests/*`,
       `creaturescripts/player/login.lua`, `register_actions.lua`, `register_achievements.lua`;
     - client chats: `deploy/ltc/`;
     - a chat with uncommitted changes in `deploy/login-server-overrides/src/database/client_services.go`;
     - marketing and quest-chat documents.
2. **Before every edit:** `git status --short -- <file>` must be empty, **and**
   `git log -1 --since="6 hours ago" --format="%h %an %s" -- <file>` must show no other chat's commit. Otherwise don't
   edit: message the owner of the file with the finding and record it.
3. **Messages at the start:** message every busy chat. Say:
   - who you are: the quality review chat;
   - what you will touch, by folder;
   - what you will never touch (section 2);
   - that you will send them findings in their areas;
   - ask for any file or time to avoid.

   Follow their answers. Before you edit a file next to theirs (the same folder or system), message them again.
4. **Servers: hands off.**
   - Never start, stop, restart or `/reload` Canary (server 1: `server\`, ports 7171/7172; server 2: `server2\`,
     7271/7272) or either login server; send them no in-game commands.
   - Run no bot test, `run.ps1`, quest or NPC regression, soak test, load test or client suite, and nothing else that
     logs a character into the game.
   - A Lua fix whose proof needs the running game server is **not done tonight**. Write the fix's design and its test
     as a finding for a day chat, unless the logic can be proven standalone with LuaJIT (section 5).
5. **Bot accounts:** you have none of your own.
   - The website suites log in with fixed bots (section 9.1). Run a suite that uses a bot only in your baseline (Part A)
     and in your final pass, and only after checking all three:
     - no `setup\bot.php` process is running: count them by command line, but print only the count, never the command
       lines (they hold passwords);
     - no chat has announced a game test with that bot;
     - it is outside engine chat J's 02:20-03:00 window on server 1.
   - Never run `p5_bans_page`, `p3_economy_page` or `p3_antibot_page` (they use @bot1, the quest chats' Bot Tester 1),
     `p2_payments*`, `login-session-check.php`, `gamekey-check.php` or any `deploy/ltc/feasibility/*` suite.
6. **Database:**
   - **Read only** on the game's tables, except for what the website suites you run seed and put back themselves.
   - Experiments go in a scratch database you create (`test_quality_<yyyymmdd>`, allowed by the `canary` user's grants)
     and drop at the end.
   - **No schema change** to the live database tonight: an index or a key is a finding with its exact SQL and its
     bootstrap line for a day chat.
7. **Config:** don't change `deploy/config-settings.lua` and don't run `deploy/apply-config.ps1`. Engine chat J's 02:20
   restart would pick up an untested change. Config findings go to the tracker.
8. **Shared files:**
   - `deploy/LAUNCH-PLAN.md` and `deploy/PATCHES.md` get only your own lines, staged with
     `tools\php\php.exe tools\git-stage-rows.php <edits.json>`, then committed with a plain `git commit -F <file>`.
   - Never `git add` a file another chat has uncommitted lines in.
   - Before every commit, `git diff --cached --name-only` must list only your files.
9. **Git** is `tools\git\cmd\git.exe`. Write commit messages to a file and use `git commit -F <file>`: PowerShell 5.1
   breaks `-m` messages that contain double quotes.

## 3. At the start

1. **My open to-dos:** read the "Owner to-do" table in `deploy/LAUNCH-PLAN.md` and put a short version at the top of
   the morning report (I'm asleep; memory `owner-reminders`).
2. `ListAgents`, the ownership map, and the messages (section 2).
3. **Read:**
   - `CLAUDE.md` (the rules every chat follows), `deploy/QUALITY-STANDARDS.md`, `deploy/LESSONS.md` and
     `deploy/TEAM-BOARD.md`;
   - memory: MEMORY.md, then `tibiaot-project-basics`, `canary-engine-pitfalls`, `quest-bot-testing`,
     `outside-ai-review` (the lessons: race tests, the waits), `website-admin-roles`, `track-unfixed-findings`,
     `delegated-decisions`, `owner-engine-side-project`, `data-pages-must-add-up`, `security-enables-features`,
     `vps-deploy-ops`;
   - `deploy/LAUNCH-PLAN.md`: the Decisions table (D65 for C++, D-A03 admin roles), the Phase 6 table ("Scale,
     stability and hosting"), every row whose name starts with "Findings", the Blocked rows, the session log's newest 15
     rows (at its top);
   - `deploy/PATCHES.md`, the sections of the areas you touch;
   - `deploy/reviews/astra/*-verdicts*.md`, for the kind of problems an outside review found here: races, stale writes,
     GET state changes, unescaped output;
   - `deploy/quest-chats/README.md` sections 1-2 and `BATCH-RULES.md`, so you know how the quest chats work and avoid
     them;
   - section 9 of this prompt: what the research found on 2026-10-06, 00:15-00:40.
4. `git log --oneline -40` and `git status`.

## 4. The work, in order

### Part A: the baseline, measured before you change anything (about 45 minutes)

Record every number in the report; the final pass (Part G) compares against it.

- **Static:**
  - `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data`
    (must be 0);
  - `tools\php\php.exe tools\quest-audit\quest-audit.php` ("0 new problems");
  - `tools\php\php.exe -l` on every PHP file in `website/` changed in the last 14 days;
  - `tools\luacheck\luacheck.exe` on `deploy/server-overrides` (no config exists yet: note the counts by warning code;
    Part F turns them into a baseline);
  - `tools\shellcheck\shellcheck.exe` on `deploy/linux/*.sh` and `deploy/tests/*.sh`.
- **Website:**
  - the suites that need no bot (section 9.1), one after another (two use port 8097: never in parallel);
  - the bot suites only under section 2.5's conditions;
  - `scripts\web-crawl-test.ps1 -MaxPages 250`. Never cut its output with `Select-Object -First`: that breaks its exit
    code and, for test scripts, their cleanup;
  - `scripts\page-check.ps1 -BaseUrl http://localhost:8080` (always that host name) at 1280 and 375 for the ten
    busiest pages.
- **Logs:**
  - the current and last three days' `logs\canary-*.log` and `logs\server2\canary-*.log`, grouped by message with
    counts; Canary writes dates as YYYY-DD-MM;
  - `logs\website.log`, `website\system\logs\*.log`, `login-server\logs\*`.
- **Database:**
  - table sizes and row counts (`information_schema.TABLES`);
  - the indexes of our `lunaris_*` tables.
- **Known older failures** (other chats' areas, already tracked: don't fix, just note them):
  - `login-session-check` expects the old message;
  - `p5_trust_pages` reads `Payments.php`'s shape from before payments round 3;
  - `p5_name_corpus`: "Test Server";
  - `p5_rules_page`: the local database still has the old Server Rules text.

### Part B: what is breaking now, from the logs (about 1-1.5 hours)

Start with section 9.2's ranked list, check each against the code as it is now, then fix the ones in unclaimed files:

1. **Website PHP warnings:**
   - `website/system/pages/account/create.php:89` reads `$_POST['country']` before its isset check (70 warnings);
   - `website/system/pages/spells.php:34` looks up `$vocation_ids[$vocation]` unguarded (154 warnings from probes).

   Read input with `??` and type checks. A test: the request without the field leaves no new warning line in
   `logs\website.log`, and the page still answers.
2. **`[error]` lines on normal player actions**, which flood a live server's log and hide real errors:
   - `Monsters::getMonsterType - Monster with name <x> not exist` on every character-name check: find the Lua caller
     (the in-game name rules, D77, or the Store's name change) and use a lookup that doesn't log;
   - `IOLoginData::loadPlayer - Result is nullptr` after a refused Store name change: find the caller;
   - `WeaponProficiency::getActiveAugments - Invalid weapon ID: 0` is C++: a finding for engine chat J.

   If a caller's file is claimed, it's a finding for its owner.
3. **Tests that hurt the shared server:**
   - tests that replace a global (`math.random` in `seymour1_destiny.lua`, `p0e2_postman`) made 11 Lua errors in real
     global events;
   - `p4_helper_suite.lua:136` runs an event callback file again with `dofile`, a duplicate registration;
   - the Almanac regression left Bot Tester 1's storage 45159 changed (fixed by C3 in 5c1ab393);
   - `n3_lib` parks the bot among monsters;
   - `af5_kills`, `af11_boss_kill` and `p3_moon_hunts` keep the skill tries they give.

   Fix only tests in unclaimed files, without running them; otherwise send findings to the owners (quest chats, C3).
   Write the rule into the standards (Part F).
4. **Evidence that disappears:** `scripts/start-all.ps1` overwrites `logs\mariadb.log`, `logs\login-server.out.log` and
   `logs\website.log` on every start (the MariaDB side of the 5 Oct 09:33 outage is gone). Keep them: dated files or
   append with a size cap. Test it with a dry run of the changed function. **Never run `start-all.ps1` or
   `stop-all.ps1`.**
5. **Local start order:** `start-all.ps1` starts Canary without waiting for MariaDB. On 5 Oct at 09:33, after a Windows
   restart, Canary started five minutes before the database, failed to load, then spent 70 s trying to save houses and
   key-values for a world it never loaded.
   - Add a wait for MariaDB to accept connections (a few seconds' poll, then a clear message). The VPS unit already has
     `Requires=`/`After=mariadb.service`, `KillSignal=SIGINT` and `TimeoutStopSec=180`.
   - The engine half, a shutdown that saves an unloaded world, is a finding for engine chat J.
6. **Startup time:** each Canary start spends about 6.4 of its 11.3 seconds writing the Lua API documentation. Find the
   switch (config or code) and record it as a finding with the saving. Config changes are off limits tonight.

### Part C: our own systems, hardened (about 2 hours; unclaimed files only)

- **Start with section 9.4**, the verified hits, in this order, if their files are still unclaimed:
  1. the economy snapshot's write order (9.4 item 1);
  2. the VIP sync's one query per account (item 4);
  3. the daily reward's repeated query (item 6);
  4. the guild war helpers (item 7);
  5. the anti-bot tick's `pcall` (item 8).

  Section 9.4's items 1a, 2 and 3 (Moon Hunts, the Hall of Fame ids, the reward chest) were fixed by C3 in 5c1ab393.
  It's a Critical-class change, so review it read-only in Part D. Send C3 any finding; don't edit it.
- Then go through our other datapack systems with the Lua checklist (section 6), most-used first: VIP and loyalty,
  events and boosts, the Store, the Helper zone, forge prices, the trade log, house upkeep, the GM digest, raids, the map
  fixes, `tibiaot_*` scripts. Skip claimed files (section 2.1).
- **Fix** what is safe and provable without the game server: a pure function tested with LuaJIT, a nil check whose
  path a LuaJIT stub can drive, a log line. Everything else: a finding with the exact fix and the test a day chat should
  run.
- **House rent can be charged twice after a crash** (tracker "Findings (engine chat J)" (45)):
  `data/scripts/globalevents/tibiaot_house_upkeep.lua` takes the rent from the bank in SQL at once. The "paid until"
  state lives in the global key-value scope `tibiaot-house-rent`, which reaches the database only at the hourly save. A
  crash in between charges again.
  - Write the fix: the rent state in its own table, the charge and the date moved in one statement, as `founder.lua`
    does.
  - Write the game-server test it needs, as a finding for a day chat (or engine chat J, who recorded it).
  - Don't change the money flow without a running test.
- **Tables that only grow:** for each log or history table, find its writer and whether anything ever prunes it:
  - `lunaris_activity`, `lunaris_bot_checks`, `lunaris_hunts_log`, `lunaris_captcha_used` (it has `expires_at`: is
    there a cleanup?), `account_sessions`, `lunaris_login_tokens`, `lunaris_payment_events`, `store_history`,
    `coins_transactions`, `player_deaths`, the CSP and payments logs.
  - Recommend a retention per table in a finding (how long is my call).
  - Implement a cleanup only where a rule already exists and the cleanup is a website or cron script you can test on
    the scratch database.
- **Global Lua tables keyed by player** that are never cleared on logout: section 9.4 item 11 lists the ones found.
  Look for more, and fix one only where it's a line or two in an unclaimed file.

### Part D: a review of what the other chats built (about 2 hours; read only for their files)

Rank by risk and review from the top. Don't try to read everything.

1. **Engine diffs from the last 48 hours** (`deploy/canary/fixes/`, the i and j series: j01 the transaction lock, j02
   key-values saved with the player, j03 titles, j04 Resting Areas).
   - Check against section 6's C++ points: lock order, transaction boundaries, null checks, what runs on which thread,
     the cost at logout and save, compatibility with saves and the 15.11 clients.
   - Also look for two async writes that depend on each other's order: `DatabaseTasks` gives them no order (section
     9.4 item 1).
   - **j01-j04 already had an adversarial review** by engine chat J before its install (01:53 and 02:17 on 6 Oct). It
     found no async writes and nothing Critical or High; its Medium and Lows are in J's findings row. Spot-check
     j01-j04, and spend the time on the other recent diffs.
   - Send findings to engine chat J by message, and record them. Never edit a diff.
2. **Shared datapack hot paths changed in 48 hours:**
   - `data/scripts/creaturescripts/player/login.lua` and logout;
   - `data/libs/systems/*`;
   - global events with short intervals;
   - `register_*` libs;
   - `data/events/scripts/player.lua`.

   Review them read-only and send each finding to the chat that changed the file.
3. **The login server** (`deploy/login-server-overrides/`): read only; one file is another chat's uncommitted change
   tonight.
4. **The website's plugins and system** changed in 48 hours (`git log --since="48 hours ago" -- website`): you may fix
   issues in unclaimed files, with their suites.
5. **Tests added in 48 hours:**
   - state leaks;
   - globals they replace;
   - registrations they repeat;
   - tests missing from their runner: the `wotm_*` tests are not yet in `quest-regression.ps1`'s table; that's the
     quest batch's, so a message.

For every finding write down:
- the severity, on this scale: **Critical** = money, accounts, item or gold duplication, data loss; **High** = crash,
  exploit, privacy leak; **Medium** = wrong behaviour players notice; **Low** = hardening;
- the evidence: file:line, plus a reproduction if it is cheap and needs no game server;
- the owning chat;
- the suggested smallest fix.

### Part E: performance (about 1 hour)

- **Website:**
  - per-page time and query count for the 15 busiest pages: home, news, a character page, highscores, who is online,
    Moon Hunts, the Hall of Fame, events, guilds, a creature page, the shop pages, Server Info. Time them as a guest.
    For query counts, a Super Admin page view ends with MyAAC's `<!-- Queries done: N -->`. To see it, borrow @bot6
    (the Astra 03 suites' account; nobody runs them tonight) the way `p5_astra03.php` does:
    - raise its web flags to 3 and put them back in a shutdown function;
    - only under section 2.5's conditions, and never during 02:20-03:00;
  - look for queries made once per row (N+1) and for things worth caching (`Cache::remember` with a TTL).
- **Database:** `EXPLAIN` the hot queries (the character page, the online list, the highscores rebuild, the economy
  snapshot, the anti-bot hourly job): no full scan on a table that grows.
- **Lua:**
  - global event intervals and `onThink` work, per-tick queries (from Part C);
  - the synchronous queries one login runs, counted from the code (section 9.4 item 6).
- **Canary:**
  - the logs show saves of at most 106 ms with at most 11 players online;
  - the real numbers come from the Phase 6 load test (300/500/700 bots, not tonight). Write down what that test must
    measure:
    - save time, the login burst, memory over an hour, the website under load;
    - the economy snapshot on a seeded big item table, and how long the game's own queries wait meanwhile (section
      9.4 item 5).
- Fix only clear wins in unclaimed files: a cached query on a page, one query instead of N, a cheaper Lua loop. Each
  with a test (a query count or timing check). Indexes and keys go to Part G's findings with their SQL.

### Part F: the safety net, so breakage shows up at once for every chat (about 1-1.5 hours)

1. **`scripts/quality-gate.ps1`**: one command any chat can run before it commits to a shared area, and that you run
   in Part G.
   - It runs:
     - the static checks of Part A, on the files changed since a given commit, or all with `-All`;
     - the website suites that need no bot and no game server (section 9.1);
     - the crawl.
   - Three checks from `deploy/LESSONS.md`:
     - `tools\records-check.php`: no D, lesson or finding number used twice (L25; it exists, so run it);
     - every file in `deploy/server-overrides` equals its `server/` copy (L12; they were byte-identical on 6 Oct);
     - every test file in `deploy/tests` is named by a runner, or listed as known (L06; a warning, not a failure, until
       R1's grouping is in).
   - It compares against a **known-failures file** (`deploy/tests/quality-gate-known.txt`, one line per known failure
     with its tracker reference), so an old failure doesn't hide a new one. A new failure exits 1.
   - Add its command to `CLAUDE.md` section 5 (replace "once it exists"). That is your line in a shared file: stage it
     alone.
   - It never starts a server, never logs a character in, never uses a bot, never writes outside `logs\`.
   - It writes `logs\quality-gate-<stamp>.txt`.
   - Prove it: seed a failure (a syntax error in a scratch copy, a test made to fail), see it caught, take it out.
2. **A luacheck setup for the datapack:**
   - a config for our overrides: LuaJIT, Canary's globals (find a clean source for the list: Canary's generated Lua API
     documentation, or the `luaRegister` names in `server/src` read only), unused-argument noise off;
   - a baseline file of today's warnings, so `quality-gate.ps1` reports only new ones.
3. **The rules and the lessons already exist.** They were written on 2026-10-06 at the owner's request (D85):
   `CLAUDE.md`, `deploy/QUALITY-STANDARDS.md`, `deploy/LESSONS.md` (L01-L19).
   - Extend them; don't rewrite them. Add `quality-gate.ps1`'s use and the luacheck baseline to
     `QUALITY-STANDARDS.md` section 5.
   - Add a lesson (with its sweep) for each mistake of ours you find tonight, and update the statuses of L01-L19.
   - Check the last 48 hours of commits against the lesson classes. A repeat gets a "Seen again" line and a stronger
     prevention.
   - Send the quest chats a message proposing a line in `deploy/quest-chats/BATCH-RULES.md` (theirs) that points to
     `CLAUDE.md` section 4.
4. **Tests that no runner calls** (227 of 427 Lua tests: the 2026-09-28 audit set q1001-q3024, map0xx, mon0xx, looks1-5,
   cmd1-3, most p1-p4, the j and p0e2 engine tests):
   - write a grouping (which runner each belongs in, how long it takes, which server) as a proposal for R1, the beta
     readiness chat;
   - don't run them, and don't edit the runners: they belong to the quest and client chats.

### Part G: the final pass, the records and the morning report (about 45 minutes)

1. Run `scripts\quality-gate.ps1 -All` and compare with Part A, number by number.
2. **The report:** `deploy/QUALITY-REVIEW-2026-10-06.md`, and the same summary as your last message, in plain words:
   - at the top, anything that broke or needs me first, then my open to-dos (short);
   - what you fixed: per fix, the commit, what it changes, its test, and how to undo it (`git revert <hash>`);
   - findings by area and owner: what you messaged each chat and what they answered;
   - before and after numbers: suites, static checks, log error counts, page times;
   - every delegated decision, with the alternative I can pick instead;
   - the queue for the next review night, most valuable first.
3. **The tracker:**
   - the Phase 6 row "Findings (quality review 2026-10-06)" already exists, written by the research. Its items (1)-(18)
     match section 9.4 for (1)-(12); (13)-(18) are the logs and tooling of 9.1-9.2.
     - Update its items: what you fixed (with the commit), and the owners' answers. C3 already added 5c1ab393 to
       (1a), (2), (3) and (16).
     - Add your own from (19), each naming its owner chat and severity. Items that belong to another open row may go
       there instead, as your own lines;
   - a session-log row;
   - Owner to-do lines only for things only I can do;
   - stale rows: section 9.3 lists rows that are done but not struck through. Strike an item only when you can name its
     commit, and only in rows of chats that are not busy.
4. **Memory:** the quality gate, the standards, and any lesson a later chat must know.
5. **The team board:**
   - move your row to "Finished";
   - remove "Finished" rows older than 7 days (D85; the session log keeps them);
   - tell the owner about any Active row that looks stale; don't delete it.
6. Leave the working tree clean of your own changes: everything committed or deliberately left out and reported.

## 5. How to fix (the house rules)

- **Datapack:**
  - the whole file goes in `deploy/server-overrides/<path>` **and** `server/<path>`, in the same commit;
  - a `deploy/PATCHES.md` row;
  - `luajit -bl <file>` for syntax (LuaJIT: `tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe`,
    the Lua Canary is built with);
  - `storage-check` 0 and `quest-audit` "0 new".
  - Standalone LuaJIT proofs: load the file's functions with stubs for the Canary objects they touch (as
    `p5_name_rules_game` does), and check the old file fails where the new one passes.
- **Website:**
  - a `deploy/PATCHES.md` row in "MyAAC (website)";
  - the suites for that area;
  - `page-check` for any page you touched, and the crawl at the end;
  - after a template change, run `tools\php\php.exe setup\myaac-clear-cache.php`.
  - Races are proven with a second database connection holding the row while the real page runs, waiting for the page's
    **own** statement (memory `outside-ai-review`; `deploy/tests/p5_astra03_r3.php` shows the method).
- **Scripts and ops:**
  - shellcheck clean;
  - for `deploy/linux/install.sh`, the existing harnesses (`install-*-check.ps1`, `backup-restore-check.ps1`,
    `healthcheck-check.ps1`) pass.
- **Every fix:**
  - the smallest change;
  - a test that **fails on the old code**. Run it there: copy your file aside, `git checkout HEAD -- <file>`, run,
    restore, check `git diff --stat`;
  - one commit;
  - no file of another chat in it.
- **C++ and the client:** findings only, never edits.

## 6. The standards: the review checklist

The full rules are `CLAUDE.md` sections 3-5 and `deploy/QUALITY-STANDARDS.md`. Below is the review's short form.

**Lua (our datapack):**

- Keep no Player, Creature or Item object across an `addEvent`. Pass the id or guid and fetch it again inside; it may be
  gone (nil).
- Nil-check every `Player()`, `Creature()`, `Item()` and `Game.get*` result and every `db.storeQuery` result; always
  `Result.free` it.
- No database query on a hot path (`onThink`, `onStepIn`, per kill, per move), and no query per player in a loop over
  every player on each tick. Batch it, cache it, or use `db.asyncQuery`.
- **Async writes have no order** (section 9.4 item 1). Use `db.asyncQuery` only where the order doesn't matter: rows that
  are only inserted, or an upsert that adds (`col = col + VALUES(col)`). Absolute totals, or a DELETE followed by an
  INSERT, need `db.query` or callbacks chained one after another.
- Everything that goes into SQL is a number or passes `db.escapeString`.
- Tables keyed by player are emptied at logout; no global table grows without a bound.
- Callbacks return what Canary expects.
- Money, items and the flags that say "done" or "paid" change together: one SQL statement, or a key-value write that is
  saved with the player (j02). Never split across a crash boundary: the global key-value store reaches the database
  only at the hourly save.
- `[error]` only for real errors; no log line on a normal path.

**Tests:**

- Every global a test replaces is put back on every exit path.
- A handler is never registered twice.
- Bots end exactly as they started: `bot_snapshot.php compare` says unchanged.
- A fix's test fails on the old code.

**PHP (website):**

- Prepared statements.
- Twig's escaping or `escapeHtml` for output.
- CSRF on every POST; no state change by a GET.
- Input read with `??` and type checks: no undefined-key warnings, arrays refused where a string is expected.
- **Check-then-act is atomic:** one conditional UPDATE (`... AND col = ?`, then `rowCount()`) or a MariaDB named lock
  (`GET_LOCK`, as `CreateCharacter.php` does). Astra 03 found five of these.
- Never write back a whole row read earlier. The POT classes write only changed columns since ab9ae2ed; admin editors
  carry a row fingerprint (`tibiaot_row`).
- No query per row in a list; what changes rarely is cached with a TTL.

**Data:**

- Every log or history table has a retention rule, or a recorded reason not to.
- Every WHERE or JOIN on a hot path has an index; `EXPLAIN` shows no full scan of a table that grows.

**Ops:**

- Scripts stop on errors, can run twice safely, and pass shellcheck.
- Services start after what they need and stop with a save.
- Logs are kept, not overwritten.

**C++ (for reviewing, never editing):**

- Locks taken in one order.
- A transaction's statements cannot be interleaved by another thread.
- Null checks on every lookup.
- The work at logout and save is bounded.
- Saves stay compatible with the database and the 15.11 clients.

## 7. Deciding while I sleep

- Take the option you would mark "(Recommended)".
- Never anything risky or irreversible:
  - no installs or downloads;
  - no purchases or sign-ups;
  - no public posts (Discord, social, e-mail) and no paid AI runs;
  - no deleting data or files that aren't yours;
  - no history rewrites or force pushes;
  - no schema change to the live database;
  - no config change;
  - no server restart.
- Each delegated choice goes into the tracker as "decided for the owner (delegated 2026-10-06), to confirm" and into the
  report.
- If a command is refused by a permission or safety check, don't look for a way around it: write what you wanted and
  why in the report, and move on.
- If something breaks that you didn't touch (the website down, the database not answering, a server crash): stop
  working in that area, write it at the top of the report, message the chat that is using it, and continue with
  read-only work.

## 8. Done when

- Parts A to G are worked through. A part cut short is written down in the report's queue.
- Every fix has its test, its PATCHES row and its commit; every finding is in the tracker with its owner.
- `quality-gate.ps1` exists and is proven, and `CLAUDE.md` names it. `deploy/QUALITY-STANDARDS.md` and
  `deploy/LESSONS.md` are updated with the night's findings.
- The final pass's numbers are no worse than the baseline's.
- The report, the tracker and the memory are written, and the working tree is clean of your changes.

## 9. Research seeds (2026-10-06, 00:15-00:40, read only)

Check each against the code before acting: chats change things every hour.

### 9.1 Tests and checks

- **Website suites that need no bot:**
  - no server or database: `p5_name_corpus`, `p5_name_rules_game` (LuaJIT), `p5_password_mails`;
  - a scratch database: `p5_payments_logic` (a stand-in on :8097), `p5_discord_bridge` (about 3 minutes, :8098),
    `p5_bootstrap_indexes`, `p5_privacy_schema`;
  - the website only: `p5_changelog_page`, `p5_landing_page`, `p5_rules_page`, `p5_server_info_page`,
    `p5_shop_pages`, `p5_support_page`, `p5_trust_pages`, `p5_contact_info` (its own server on :8097),
    `p5_security`, `p4_downloads_page`, `p3_events_page`, `p3_client_hints`, `pp5_creature_pages`.
- **Website suites with bots** (section 2.5):
  - @bot3: `p5_game_logins`, `p5_logout`, `p5_name_ideas`, `p5_name_rules`, `p5_character_page`,
    `p5_payments_schema`, `p3_moon_hunts_page`. Never in parallel;
  - @bot6: `p5_astra03`, `_r2`, `_r3`. They hold row locks and do a real password reset: let them finish;
  - @player1: `p5_vip_loyalty_page`, `p3_highscores_page`, `p3_halloffame_page`;
  - never tonight: @bot7+8 `p5_bans_page`, @admin+@bot1 `p3_economy_page` and `p3_antibot_page`, the payments
    suites.
- **Static tools:**
  - `storage-check`, `quest-audit` (baseline `tools/quest-audit/baseline.tsv`, 458 known);
  - `mapaudit` (its baseline lives only in `logs\`, 8 days old);
  - luacheck v1.2.0: no config anywhere; it is wired only for the client (`deploy/ltc/check-lua.ps1`);
  - shellcheck: no wrapper; 11 files clean on 4 Oct;
  - `deploy/canary/build-canary.ps1 -StageOnly` checks the 75 fix diffs still apply (writes `deploy\out` only: engine
    chat J's area, don't run it).
- **Gaps:**
  - no single runner for the 45 website suites; no checks in `build-bundle.ps1`;
  - 227 of 427 Lua tests are in no runner; nothing re-checks all 75 engine fixes after a rebuild;
  - our datapack files no test names: `tibiaot_forge_prices`, `tibiaot_spell_levels`, `tibiaot_hit`,
    `tibiaot_monster_lookup`, `tibiaot_export_monsters`, `systems/custom_monster_loot`, `systems/item_tiers`,
    `golden_outfit_display`, `save_interval`, `movements/trap`;
  - named by only one test: the `daily_reward`, `hall_of_fame` and `exaltation_forge` libs, `tibiaot_trade_log`,
    `tibiaot_helper_zone`, `tibiaot_vip_familiar`, `tibiaot_gm_digest`.
- **Port clashes:** 8099 (the payments mock and `update-run`), 8097 (`p5_contact_info` and `p5_payments_logic`),
  18081-18082 (`healthcheck-check` and `net-test`).

### 9.2 The logs (3-6 October), most important first

1. **5 Oct 09:33: Canary started with the database down** (after a Windows restart MariaDB came up at 09:38). The load
   failed, then the shutdown path retried saving houses and key-values for 70 s: 90× "Server has gone away", "Failed to
   save map", "Failed to save key-value store". There is no readiness check (Part B.5), and an engine finding for J:
   don't save a world that never loaded.
2. **Four Canary runs ended without a save when Windows restarted** (1, 2, 3 and 3 Oct): up to an hour of progress
   lost locally. No engine crash anywhere.
3. **Website PHP:** 70× `create.php:89`, 154× `spells.php:34` (Part B.1). No fatals.
4. **`[error]` on normal actions:** 16× `WeaponProficiency::getActiveAugments - Invalid weapon ID: 0` (C++), about 15×
   `Monsters::getMonsterType ... not exist` (name checks), 9× `IOLoginData::loadPlayer - Result is nullptr` (after Store
   name-change refusals).
5. **16 Lua errors, all from tests:** 11× `bad argument #2 to 'random'` in `soul_war_mechanics.lua:411`,
   `globalevents_demon_oak_voices.lua:19` and `raids.lua:110` while a test replaced `math.random`; 5×
   `EventCallback is duplicated ... TibiaotHelperZoneNote` from `p4_helper_suite.lua:136`.
6. **Server 2 hung once**, on 5 Oct 15:34, on an endless loop in a test (`p0e2_depot_limits`). There is no watchdog for
   a runaway Lua script (a C++ finding).
7. **Observability:**
   - logs are overwritten at every start (`start-all.ps1` lines 27, 48, 60);
   - 6.4 s of each start goes to the Lua API documentation;
   - Canary's log dates have day and month swapped (tracker, engine).
8. **Soak tests:** 20 runs, all of them 10 bots for 10 minutes. The latest: 11/11 OK, RAM 1545 to 1548 MB, 0 warnings,
   slowest website answer 158 ms. **There is no load evidence above 11 players.**
9. **Noise, low priority:**
   - about 450 lines from deliberate wheel and forge packet tests, and RSA decrypt failures from clients with the old
     key;
   - status checks timing out during restarts (`status-error.log`), CSP reports from pages opened under 127.0.0.1;
   - the login server: 142 WARN (all tests), 2 ERRO (an old unsupported request type, a log-injection probe);
   - mail is off (69× "Mail Support is disabled": expected until SMTP).

### 9.3 The open backlog that fits this chat (tracker rows; the line numbers drift)

- **House rent double-charge** after a crash: "Findings (engine chat J)" (45). Part C.
- **The website login lock counts parallel tries as one:** Astra 03 X-02, Phase 5 "Findings (Astra 03 verify chat,
  round 2)" (1). Website: a `GET_LOCK` around load, check, increment and save. Doable tonight with a race test.
- **`accounts.email` has no unique key:** X-03, round 3 row. A schema change, so a finding with its SQL for a day chat.
- **Lost Account blank page:** a refresh or old link to `account/lost/email/step-1` and `recovery-key/step-1` gives a
  500, because `$account` is only set by the form's POST (Phase 5 "Findings" N-1). Website.
- **Hidden pages still answer:** `/forum` and `/gallery` (the gallery throws a script error) should say "Page Not Found"
  (N-2). Website.
- **Recovery keys e-mailed in plain text:** `mail_send_when_generate_reckey` defaults to true (N-4). A bootstrap
  setting, so a finding.
- **MyAAC caches `hasTable()` answers forever** (Phase 5 Findings (30)). Website.
- **"Stay Logged In" ends after about 24 idle minutes:** `session.gc_maxlifetime` is 1440 and `install.sh` doesn't set
  it (N-14). Ops, a finding.
- **Shell injection risk in `FS.mkdir`:** upstream #4102, `server/data/libs/functions/fs.lua:16` runs `os.execute`
  with a path; only player names reach it today. Datapack, if unclaimed.
- **Rule-violation report files:** `data/events/scripts/player.lua` checks the name with `_` but writes it with
  spaces, and the target name is unsanitized in the path (Phase 5 Findings (2)). Probably unreachable (v3.6.1 turns
  the packet off): settle that first.
- **Guild bank moves are not in the transfer log** (Phase 3 Findings (4)).
- **Stale tracker rows** (done, not struck through):
  - the Blocked row "regeneration in protection zones" and finding (38): j04 (61d5a280);
  - the public RSA key row;
  - P0-E's quest chest and helmet items;
  - the OTClient overlay list;
  - "Open PvP" on the character list;
  - the titles re-stamped at login: i01.

### 9.4 Our own Lua: the static scan (verified against the code at 00:40)

`deploy/server-overrides` and `server/` were byte-identical. Ranked; "claimed" means a busy chat changed the file in the
last 6 hours.

1. **Async writes have no order.**
   - **How it works:** Canary runs every `db.asyncQuery` / `db.asyncStoreQuery` as its own thread-pool task
     (`server/src/database/databasetasks.cpp:25,34`). One lock (`database.hpp:86`) lets only one run at a time, in no
     fixed order. Two async writes to the same row or day can land in either order.
   - **(1a) Moon Hunts:** `MH.flush` and `MH.savePlayer` wrote absolute totals async: Marks lost or regained, a hunt claimable
     twice. Found by this research. **Fixed by C3 in 5c1ab393** (01:49): written with `db.query` in order, and a refused
     batch stays to be written. Test `deploy/tests/qs_scan_fixes.php`, 27/27, each check failing on the old code; the Moon
     Hunts suites and real boss kills green. The tracker and L01 name the commit.
   - **(1b) The economy snapshot** (`data/libs/systems/economy.lua:482-491`; unclaimed, last changed 30 Sep):
     - The problem: `DELETE ... WHERE day = today`, then the day's INSERT and REPLACE, all async. If an INSERT lands
       first, the DELETE removes the fresh rows. The day's holders and items vanish while `lunaris_economy_daily` still
       counts them: Admin > Economy doesn't add up, and the next day's alerts compare against nothing. Medium.
     - The fix: chain the writes with `db.asyncQuery(query, callback)` (`server/src/lua/functions/core/libs/db_functions.cpp:41`),
       or `db.query` for these few statements.
     - **Tonight's first Lua fix.** A LuaJIT test whose stub `db.asyncQuery` queues the tasks and runs them in reverse
       order: the old code loses the rows, the new code keeps them.
   - **(1c) The online list:** `data-otservbr-global/scripts/creaturescripts/customs/tibiaot_players_online.lua:11,21,30`
     inserts at login and deletes at logout, both async. A quick relog can leave the character out of `players_online`.
     Low: first check who reads that table.
   - **Safe as they are:**
     - `anti_bot.lua:401-405`: an upsert that adds, so the order doesn't matter;
     - the insert-only logs: `lunaris_gold_transfers`, `lunaris_hunts_log`, `lunaris_hof_marks`.
   - **The rule:** already in `CLAUDE.md` section 3, `QUALITY-STANDARDS.md` 2.1 and lesson L01.
2. **Hall of Fame kill ids can repeat** (`hall_of_fame.lua:306-309`; C3's, claimed; messaged to C3 at 00:39):
   - `HOF.load()` sets `nextKillId = MAX(id)+1` from the database, at start-up and after every website void or undo
     (`HOF.poll`, 316-328).
   - If a boss kill's async INSERT (620) hasn't landed yet, the number is out of date and the next kill gets the same id.
     Its row fails on the duplicate key, and its team rows (627) end up on the earlier kill.
   - Fix: `math.max(HOF.nextKillId, MAX(id) + 1)`. Medium, rare.
   - **Fixed by C3 in 5c1ab393:** the id never goes back, and the marks, kills and teams are written at once.
3. **One missing participant stops boss loot for everyone after them** (`data/scripts/systems/reward_chest.lua:95-97`;
   upstream code; C3 changed the file at 23:50, so claimed; messaged to C3):
   - `Game.getOfflinePlayer(con.guid)` isn't nil-checked. If one participant can't be loaded (a deleted character, for
     example), the error ends the loop.
   - The participants after it get no loot, and both `HallOfFame.onBossKill` (166) and `_G.GlobalBosses[bossId] = nil`
     (168) are skipped.
   - Fix: skip that participant. Medium.
   - **Fixed by C3 in 5c1ab393:** the participant is skipped with a warning, and the unique items' roll goes to the
     first participant rewarded.
4. **The VIP sync runs one synchronous query per online account every minute** (`globalevents/tibiaot_vip_sync.lua:8-17`
   calls `vip.lua:56-71`; unclaimed, last changed 5 Oct 16:31):
   - `cacheSeconds = 60` is the same as the sync's interval, so the cache is always stale when the sync runs. At 700
     players that's 700 SELECTs in one burst on the game thread, every minute.
   - Fix: one `SELECT id, vip_until, vip_days_bought, creation FROM accounts WHERE id IN (...)` (batches of 500)
     refreshes the cache before the loop.
   - Provable with LuaJIT: count the `db.storeQuery` calls with a stub. Medium at launch scale.
5. **The economy snapshot can stall the game's own queries:**
   - It runs 8 full `GROUP BY` scans (`economy.lua:243-378`), starting 120 s after the start-up that follows the 06:00
     save (`globalevents/tibiaot_economy.lua:6`).
   - They run async, but every query shares one connection and one lock (`database.cpp:250-309`). While a long scan
     runs, every synchronous query of the game waits: logins, saves, the VIP sync.
   - Its log line gives the time: 0.0-0.1 s today, on a tiny database.
   - Not a fix tonight: add "seed a big item table and time the snapshot" to the load-test list (Part E). If it takes
     seconds, recommend a quiet hour or the website's cron.
6. **A login runs about 10 synchronous queries; cut the repeated ones:**
   - **The daily reward:** `GetDailyRewardLastServerSave()` (`data/libs/systems/daily_reward.lua:102-118`) runs a
     SELECT on `global_storage` every call: up to 6 times per login or Daily Reward window (`login.lua:137`,
     `data/modules/scripts/daily_reward/daily_reward.lua:269-372`).
     - Fix: cache it. It changes only at the server save, so `UpdateDailyRewardGlobalStorage` can refresh the cache.
     - Unclaimed: fix it with a LuaJIT count test.
   - **The recruiter query:** `login.lua:72` never frees its result, and it finds the account by name instead of using
     `player:getAccountId()`. `login.lua` has the quest batch's uncommitted lines, so this is a finding for that batch.
   - Count the rest yourself (Part E).
7. **Guild war kills are never recorded** (`data/scripts/creaturescripts/player/death.lua:95-158`; unclaimed):
   - `handleGuildWar` calls `checkForGuildWar`, `recordGuildWarKill` and `checkAndUpdateGuildWarScore`, but they're only
     declared as locals below it (116, 128, 133). At call time they're nil globals: a Lua error at the death.
   - Inside, `killer` and `player` (152-153) are undefined, and line 130 puts `db.escapeString`'s already-quoted value
     in quotes again.
   - Low: our world is no-pvp, so it only happens in PvP zones during a war.
   - Fix: helpers above, objects passed in, the extra quotes dropped. A LuaJIT test can drive it with stubs.
8. **The anti-bot tick has no `pcall`** (`anti_bot.lua:488-513`): one bad player ends the minute's pass for everyone and
   logs an error every minute. For example, `party:getLeader()` can be nil during a party change (line 435). Fix: catch
   each player's work. Low.
9. **The Store's "Home Offers" branch never runs** (`data/libs/gamestore/parsers.lua:161`; upstream code):
   - There, `category` is an undefined global.
   - Don't simply switch it on: the branch passes a string where `sendShowStoreOffers` expects a category table.
     Settle what real Tibia's home page sends, then record it. Low.
10. **Player objects kept across `addEvent`** (Lua errors, not crashes):
    - the GOD talkaction `talkactions/god/icons_functions.lua:197-207`;
    - the Dangerous Depth lever, `data-otservbr-global/scripts/quests/dangerous_depth/actions_lever_barrel.lua:92-147`,
      which also uses `Game.getPlayers()[1]` (the quest chats'). Low.
11. **Tables keyed by player and not emptied at logout:**
    - `vipCache` (`vip.lua:53`, by account), `reportExhaust` (`anti_bot.lua:520`), `TibiaOTStackHint.last`,
      `TibiaOTRestingBonuses`, `HOF.excluded` (`hall_of_fame.lua:235-242`);
    - each holds at most one server day's players, since the daily restart clears them. Low: record them, and fix one
      only where it's one line in an unclaimed file.
12. **luacheck:**
    - there's no `.luacheckrc`; across 2,428 files, 0 syntax errors;
    - our 184 override files give mostly W113, Canary's API globals;
    - the real signals are items 7 and 9. Part F's config should leave only signals like those.
