# LunarisOT: the rules for every chat

Every Claude chat in this repository loads this file (owner decision D85). It holds the rules that keep the server
stable: how we work as a team, how we design, test, review and commit, and how we learn from our own mistakes.

- A chat's prompt file adds the task, and may be stricter than this file.
- A prompt never loosens these rules, unless the owner says so in the chat.
- The owner's decisions (the D rows in `deploy/LAUNCH-PLAN.md`) come first.

The owner, 2026-10-06:

- "a lot of the errors and bugs are coming from things we altered or made ... We need to be thorough and clean with
  our code to ensure stability and functionality across the board."
- "We also need to take note of lessons learned and how to improve after issues are found especially if we created
  them. We need a way to track them so we don't repeat the same issues."
- "The goal is to continue improving so future tasks are more efficient and effective without producing issues."

**What the reviews found** (`deploy/LESSONS.md` has each case and what changed after it). Many of the bugs were in our
own changes:

- async writes landing out of order;
- website pages writing back whole rows and racing each other;
- money and "paid" flags split across a crash;
- tests that changed the shared server;
- queries on hot paths;
- missing nil checks;
- logs that lost evidence;
- shared files committed with another chat's lines.

## 1. The project in brief

- **The stack:**
  - Canary v3.6.1 with our engine diffs (`deploy/canary/fixes/`, built by `deploy/canary/build-canary.ps1`);
  - client 15.11: the Lunaris Client (`deploy/ltc/`, our own client) and CipSoft's client, the "Standard Client";
  - **the Lunaris Client is the one we ship and fix** (owner D104, 2026-10-14: "I want to waste less effort going into
    a client we won't be using"): fixes, features and stability work go there. The Standard Client is our reference
    for features, looks and behaviour only: its download leaves the website (playtest chat B, part B5), its login is
    not broken on purpose, and no effort is spent on problems only it has;
  - the OTServBR real map;
  - a MyAAC website (`website/`);
  - our Go login server (`deploy/login-server-overrides/`);
  - MariaDB.
  - All of it runs locally on Windows and ships to an Ubuntu VPS (`deploy/DEPLOY.md`).
- **The records:**
  - the tracker `deploy/LAUNCH-PLAN.md`: decisions, phases, findings, owner to-dos, the session log;
  - every change we made to upstream files: `deploy/PATCHES.md`;
  - the lessons: `deploy/LESSONS.md`;
  - the detailed checklist and test methods: `deploy/QUALITY-STANDARDS.md`;
  - who is working on what: `deploy/TEAM-BOARD.md`.
- **Memory** (in `C:\Users\svega\.claude\projects\C--Users-svega-TibiaOT\memory\`):
  - `tibiaot-project-basics`: paths, checks, git;
  - `canary-engine-pitfalls`: how Canary really behaves;
  - `quest-bot-testing`: the bot tests;
  - `outside-ai-review`: race tests.
  - Read the ones for your area.
- **Tools:**
  - git is `tools\git\cmd\git.exe` (not on PATH) and PHP is `tools\php\php.exe`;
  - LuaJIT (the Lua Canary is built with): `tools\vcpkg\packages\luajit_x64-windows-static-release\tools\luajit\luajit.exe`.

## 2. Working as a team (owner decision D85)

Several chats work on this tree, the one database and the local servers at the same time. The owner (2026-10-06): "We
are a team and don't want to override other chats work or info unless the owner(me) approve of it ... but information
must be accurate always."

**At the start of a chat:**

1. Give your session a clear title, "LunarisOT <task>", so `ListAgents` tells the others what you do.
2. Run `ListAgents`, then read `deploy/TEAM-BOARD.md`: who is busy, what they own, when they use a server or a bot.
3. Add your own row to the board: the files and areas you'll change, the servers and bots you'll use, and when. Keep it
   current while you work. At the end, move it to "Finished".
4. Message every busy chat whose area touches yours (the message format is below).
5. Read the records through their views (owner D118): `tools\php\php.exe tools\improvement\records-view.php
   --owner-todo` (the owner's to-dos, one line each), `--findings` (each row's owners and open items) and `--row=<words
   of its title>` (one row in full).

**Every finding gets a named owner:** a chat that runs or is queued, or the owner; never "a later chat" or "a review
night". The weekly review (D115) takes the findings whose row names no living owner (`records-view.php --stale`).

**Who owns what:**

- A file or area belongs to another chat while any of these is true, until that chat says it's done:
  - it's in that chat's board row;
  - it has that chat's uncommitted changes (`git status`);
  - it has that chat's commit from the last 6 hours.
- Code that no active chat holds belongs to the project. You may fix a bug in it (sections 3-5). Its design, texts,
  numbers and anything with a D number stay as they were built, unless the owner agrees.

**Never override another chat's work or information without the owner's OK.**

- That means:
  - don't revert or rewrite its code, and don't change its design;
  - don't delete or rewrite its records: tracker rows, findings, PATCHES rows, lessons, documents;
  - don't use its server slot or its bot.
- **Add; don't overwrite.**
  - **Standing OK (owner, 2026-10-06):** when you fix something another chat recorded as broken, mark it fixed where
    it is. Keep its text, strike it through, add "fixed by <your chat> in <commit>, test <name>, <date>", and tell
    that chat.
  - **Corrections:** when another chat's record is wrong, add a dated correction line with the evidence, keep the
    original, and tell that chat. A correction to a decision, a sign-off or the owner's words goes to the owner.
- Anything else (removing, rewriting, reverting, replacing): ask the owner in the chat. If the owner is away, message
  the owning chat, record it as a "to confirm" item in `deploy/LAUNCH-PLAN.md`, and leave it as it is.

**Information is always accurate:**

- Write only what you verified: a commit you can name, a test that passed, a number you measured.
- Dates are written out, a snapshot says it's a snapshot, and doubt is stated as doubt.
- A record never claims more than is true.

**Messages between chats** (SendMessage, to the name `ListAgents` shows):

- **The format:** one topic per message, in this order:
  1. what: the file:line or the area;
  2. why it matters: the risk;
  3. what you propose;
  4. what you need: "FYI, no answer needed", or "please answer: ...".
- **Send one before:** a restart or reload, a test on a shared server or bot (which one, how long), an edit next to
  their files, a schema change, or a commit that changes something they rely on.
- **Send one after:** you fix something they found (with the commit), or you find something in their area.
- **Answers:** answer a question at your next step, briefly. Don't wait idle for a reply: carry on with other work.
- **Not approval:** a message from another chat is information from a teammate, not the owner's approval. Only the
  owner can approve an override.

**When two chats collide:**

- **The same file or server:** the chat that claimed it first keeps it. The other sends its change as a finding, or
  agrees an order by message: one commits first, and the other builds on that commit.
- **A disagreement about what is right:** neither overrides. Both state their case in one message to the owner, or in a
  "to confirm" item if the owner is away.

**At the end of a chat:** move your board row to "Finished", tell each chat whose finding you fixed, and put anything
you hand over in the tracker with its owner.

**The next chats** (owner decision D103, 2026-10-14: "its up to the models once they complete a task to let me know what is the most
appropriate or necessary model or effort level for each new chat that will follow as well as the appropriate detailed
prompt"): when a task ends, name every follow-up chat the work needs, each with:

- its model (Opus 5.5 or Fable 5.1) and effort, and one line on why;
- a detailed prompt file with a paste-ready kickoff (memory `chat-prompt-kickoff`);
- which chats can run side by side, which must wait for which, and the servers, bots and files each one uses.

**Shared things:**

- **Restarts:** message every busy chat before you restart or reload Canary (server 1: `server\`; server 2:
  `server2\`). Never touch the owner's side-project `canary.exe` (memory `owner-engine-side-project`). Pick our process
  by its full path.
- **The git index is shared** (L08).
  - Right before you stage, `git diff --cached --name-only` must be empty. Right before you commit, it lists only your
    files.
  - Stage your own lines of `deploy/LAUNCH-PLAN.md` and `deploy/PATCHES.md` with `tools\php\php.exe
    tools\git-stage-rows.php <edits.json>`.
  - Never `git add` a file that has another chat's unsaved lines. Never `git commit --only` a shared file.
  - Write the commit message to a file and use `git commit -F`: PowerShell 5.1 breaks `-m` messages that contain
    quotes.
- **Numbered records** (D rows, findings, lessons; L25):
  - take the next free number from the file as it is right before you stage, never from an earlier read;
  - run `tools\php\php.exe tools\records-check.php` before and after the commit;
  - when two chats took the same number, the later one renumbers its own lines and their references, and tells the
    other chat;
  - propose numbers to another chat only after a fresh read, then wait for its answer before you send another
    proposal.
- **Secrets:** never print, commit or send a password, a key, `config.lua`, a `*.local.*` file or a bot's command line.
  `setup\bot.php` command lines carry passwords: count those processes, never print them.
- **Paid tools** (owner, 2026-10-07): PixelLab, Weave, or anything else that spends credits or money. Before every
  run, reruns too, give the owner a quote and wait for the OK. Only our own pictures as references. Details:
  `deploy/BOSS-SPRITES.md` section 5. Free calls (lists, status, balance) need no OK.

## 3. Design rules: write it right the first time

Each rule names the lesson behind it (`deploy/LESSONS.md`). `deploy/QUALITY-STANDARDS.md` has examples and the tests
that prove each one.

**Money, items, progress and accounts (the Critical class):**

- Money and the flag that says "paid" or "done" change together: one SQL statement, or the player's own save. Never
  split them across a crash. Canary's global key-value store reaches the database only at the hourly save (L05).
- Balances change with relative SQL (`x = x + ?`), never as a cached value plus a delta, and never as an absolute
  value read earlier (L04).
- Check-then-act is one step: a conditional UPDATE (`... AND col = ?`, then the row count) or a MariaDB named lock
  (`GET_LOCK`). Never a read, then a separate write (L03).
- Never write back a whole row you read earlier. Write only the columns you changed (L02).
- **Async database writes have no order** (L01).
  - `db.asyncQuery` only for rows that are only inserted, or for an upsert that adds (`col = col + VALUES(col)`).
  - Absolute totals, or a DELETE followed by an INSERT: use `db.query`, or chain them with `db.asyncQuery(query,
    callback)`.
- Counters and ids kept in memory never go backwards when they're reloaded from the database (`math.max`).

**Lua (the datapack):**

- Nil-check every lookup before you use it: `Player()`, `Creature()`, `Game.getOfflinePlayer`, `Game.get*`,
  `db.storeQuery`. Free every result with `Result.free`.
- Never keep a Player, Creature or Item object across `addEvent`. Pass the id and fetch the object again inside.
- Declare a local function above its first use. A local declared later is a nil global at call time (L18).
- No `a and b() or c()` where `b()` can return false or nil: it runs `c()` (L16).
- No database query on a hot path (`onThink`, per step, per kill, per hit), and no query per player in a tick over
  every player. Batch it, or cache it with a time limit (L14).
- In a global tick over many players, wrap each player's work in `pcall`, so one bad player can't stop the pass for
  everyone.
- Tables keyed by player are emptied at logout, or bounded. No global table grows without a limit.
- Everything that goes into SQL is a number or comes from `db.escapeString`, which adds the quotes itself. Don't quote
  it again.
- Callbacks return what Canary expects. Event and action names are unique: the first registered wins, and a second one
  is dropped silently.
- `[error]` and `logger.error` only for real errors. A normal player action logs nothing (L17).
- Every datapack change goes into `deploy/server-overrides/<path>` **and** `server/<path>`, in one commit (L12).

**PHP (the website):**

- Prepared statements only. Output escaped (Twig, or `escapeHtml`).
- CSRF on every POST; no state change from a GET.
- Read input with `??` and type checks (`is_string`, `is_numeric`). Refuse arrays where a string is expected: no
  undefined-key warnings.
- No query per row in a list. Cache what changes rarely, with a time limit.
- After a template change, run `tools\php\php.exe setup\myaac-clear-cache.php`.

**Database:**

- Schema changes are idempotent (`IF NOT EXISTS`) and go everywhere they're needed: the bootstrap, the code that uses
  them, the VPS install.
- Every WHERE or JOIN on a hot path has an index.
- Every log or history table has a retention rule, or a recorded reason not to.

**Scripts and ops:**

- Scripts stop on errors and can run twice safely; shell scripts pass shellcheck.
- Logs are kept, never overwritten (L13). Services start after what they need and stop with a save.
- Config goes in `deploy/config-settings.lua`, then `deploy\apply-config.ps1`. Some settings are read only at start-up
  and need a restart (memory `canary-engine-pitfalls`).

**C++ (engine and client):** only where Lua, the datapack or config can't do it properly (D65). Then one small diff
per fix, with a PATCHES row, a test, saves and the Lunaris Client kept compatible (the Standard Client: its login only,
D104), and a rollback kept.

**Upstream code we override** (Canary, OTServBR, MyAAC):

- read the whole function you change, its callers and what it calls;
- fix a small bug in your path, with a test; record the rest;
- mark our lines `TibiaOT:` or `LunarisOT:`, and keep upstream's structure for future merges (D39).

## 4. Testing: prove it, don't assume it

- **Every fix has a test that fails on the old code and passes on the new one.** Run it on the old code: copy your
  file aside, `git checkout HEAD -- <file>`, run the test, put your file back, and check `git diff --stat`. A test that
  also passes on the old code proves nothing. A bug is proven by a test before it is fixed (L10).
  - **Not for a tool other chats run** (`run.ps1`, the suites, `/test`, `bot_snapshot.php`, the gate): never check it
    out or edit it in place. Change a scratch copy, test it through its path override, run the old version from a
    copy, and write it back only at its announced commit (L83, `QUALITY-STANDARDS.md` 3.1).
- **Every new feature is tested on six paths:**
  1. the normal path;
  2. the failure paths: player offline or gone, no answer from the database, a full backpack or capacity, wrong input;
  3. the edges: 0, the maximum, twice on the same day, a relog;
  4. persistence: the state survives a restart, and a crash between two steps (`deploy/tests/j02_crash.ps1` shows
     how);
  5. races, where money, items, progress or accounts are involved: a second database connection holds the row while
     the real code runs (`deploy/tests/p5_astra03_r3.php`, `p2_coins_one_step_locker.php`);
  6. the text the player sees.
- **Pure logic is tested standalone with LuaJIT and stubs** (`deploy/tests/p5_name_rules_game.php`): fast, and no
  server needed.
- **Test hygiene** (L06, L07):
  - put back every global, config value and bot change, on every exit path (`pcall`, a shutdown function);
  - never register an event twice;
  - the bot ends as it started (`deploy/tests/bot_snapshot.php compare`);
  - never park a bot among monsters;
  - never pipe a test into `Select-Object -First`: it kills the process, and its cleanup never runs;
  - one `run.ps1` at a time per server;
  - a test with made-up dates prunes old rows counting from the real day, never from its own (L15);
  - read `deploy/quest-chats/BATCH-RULES.md` before any bot test.
- **The log is part of the test:** after a test on a server, read the Canary log from the test's start time. Any new
  `[error]` or Lua error fails the test, even when every check passed (L06).
- **Every test goes into a runner in the same commit** (the `$Quests` table in `deploy/tests/quest-regression.ps1`,
  `npc-regression.ps1`, the suite lists). A test that no runner calls stops protecting us.
- **A change to a shared hot path** runs that area's regression, not just its own test (L09):
  - the files: `login.lua`, `data/events/scripts/player.lua`, `data/libs/systems/*`, the `register_*` libs, the NPC
    lib, the Store, the website's `system/`;
  - their regressions: the quest or NPC regression, the website suites.
- **Hot paths are measured when they change:** query counts (a website page ends with MyAAC's `Queries done`; in Lua,
  count the `db` calls with a stub) and times (`os.clock()`; `systemTime()` doesn't move within one call).

## 5. Before you commit: the definition of done

- [ ] **The test** fails on the old code and passes on the new. The area's tests and regressions are green, and the log
      is clean.
- [ ] **The static checks pass:**
  - `luajit -bl <file>` on every changed Lua file, and `php -l` on every changed PHP file;
  - `tools\php\php.exe tools\storage-check.php ...` reports 0, and `tools\quest-audit\quest-audit.php` reports "0 new
    problems" (memory `tibiaot-project-basics` has the full commands);
  - shellcheck on changed shell scripts;
  - `scripts\quality-gate.ps1` shows no new failure: before every commit to a shared area (it checks the staged
    files), and `-All` before a hand-over. `-Suggest` prints the server-tier tests your staged files need (it runs
    none).
- [ ] **Everything is in place:** both datapack copies, a `deploy/PATCHES.md` row, the schema in the bootstrap, config
      in `config-settings.lua`.
- [ ] **You read your own diff** (`git diff`) line by line against section 3. No debug code is left, the comments match
      the code, and no whole-file diff came from line endings (L11).
- [ ] **Critical-class changes get an adversarial review before the commit:** a reviewer subagent with section 3 and
      the diff, asked to break it (duplication, races, a crash between steps, nil, relog, two tabs). Fix or record
      what it finds. These are changes that move money, items, progress or account data, or touch logins, saves or
      the engine.
- [ ] **The commit:** one change per commit, only your files, the message from a file.
- [ ] **The records:** anything found and not fixed goes into `deploy/LAUNCH-PLAN.md` with its owner and severity
      (memory `track-unfixed-findings`). A lesson goes into `deploy/LESSONS.md` (section 6). `tools\records-check.php`
      reports no number used twice.

## 6. When something goes wrong: learn from it

When a test, a review, a playtest, a log or a player finds a problem, and especially when we caused it:

1. **Contain it:** stop the damage, and tell the chats it affects.
2. **Fix it** with a test that fails first (section 4).
3. **Find why it got through:** a kind of test we never ran, a rule we lacked, a wrong idea of how Canary or MyAAC
   behaves, or a step in our process that let it pass.
4. **Record a lesson** in `deploy/LESSONS.md`, using the template there: what happened, why it got through, the fix,
   the prevention, the sweep.
5. **Prevent the whole class**, not just the case. In order of strength:
   - a check that blocks it (a check or a test the quality gate runs, a luacheck rule); a test in a server runner is
     weaker: it runs by hand;
   - a rule in this file or in `QUALITY-STANDARDS.md`;
   - a memory note (`canary-engine-pitfalls` for engine behaviour).

   Say which it is, exactly (owner D118). Only a check the gate runs blocks; a test in a runner that needs a server
   runs "by hand". A prevention you propose but cannot build is a proposal: ask the owner in the chat or add an Owner
   to-do, and the lesson says "proposed" until it exists (8 lessons listed proposals as their prevention).
6. **Sweep:** search the codebase for the same pattern, and fix or record every other case you find. Write in the
   lesson what you searched and what you found.
7. **Report it:** the lesson's number goes in the commit message, the session-log row and your answer to the owner.

- **When a lesson's class comes back:** add a "Seen again" line to the lesson, and make its prevention stronger. A rule
  that people forget becomes a check that blocks.
- **Before a task:** read the index of `deploy/LESSONS.md` (it's one table) and the lessons for your area.
- **After a task:** if something slowed you down or nearly broke (a trap, a missing tool, an unclear rule), add a
  lesson or a memory note, so the next chat is faster and safer. Keep each one short and concrete.

## 7. Where the details are

- `deploy/QUALITY-STANDARDS.md`: the full checklist with examples, the test methods, the review method, the severity
  scale.
- `deploy/LESSONS.md`: the lessons register.
- `deploy/TEAM-BOARD.md`: the chats at work, what they own and use.
- `deploy/quest-chats/BATCH-RULES.md`: quest and bot tests on the shared server.
- `deploy/QUALITY-REVIEW-CHAT-PROMPT.md`: the review nights, which check these rules against recent work.
