# Prompt: engine chat K (the engine fixes due before the beta, then our engine built for the VPS's Linux)

Written 2026-10-07 by client chat 2 at the owner's request ("What next? Can you craft a detailed prompt I can give a
new chat and the recommended effort level so we can keep things moving or refine?"). Why this chat now:

- The VPS deploy is planned for the week of Sun 18 to Sat 24 Oct (the overnight chat's morning row, 2026-10-04). It
  needs our own Canary on Linux: `install.sh` has no step that builds it yet, and the bundle doesn't carry our engine
  diffs.
- Several engine findings marked "before the beta" wait for "the next engine chat".

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Three reasons:
  - C++ in the save path: a mistake in part A loses or blocks players' progress.
  - A password hash in a log (part B).
  - A first Linux build of more than 75 diffs (part C).
  Each needs judgement, not a plan to follow.
- **Order:** now, before the VPS deploy week. Part C's build step is what that week installs. It runs beside the quest
  lanes, client chat 3, the S1 chats and the passwords chat. Message them before every restart or engine install.
- **Owner:** one question round at the start (where to test the Linux build, the downloads). If the build test runs on
  the VPS, you also unlock the SSH key for the session. Then nothing until the end.
- **Estimated work:** about 12-18 h (A 3-4 h, B 3-5 h, C 4-7 h with the first compile, D 2 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/ENGINE-BETA-LINUX-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages to the other chats, the reading list, my questions), then do parts A to D in order. Find the cause before fixing, prove each bug with a test that fails on the old code, commit each fix with its test before the next, and message the other chats before every restart, engine install or shared-file edit. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`):

- Canary v3.6.1 with our own engine diffs (`deploy/canary/fixes/`, 75 on 2026-10-07);
- client 15.11 (the Lunaris Client and CipSoft's Standard Client);
- the OTServBR real map, our MyAAC website and our Go login server;
- the launch on Sat 12 Dec 2026, the beta on Sat 14 Nov.

This chat, **engine chat K**, does the engine work that is due before the beta:

- the open engine findings;
- a few upstream crash fixes;
- our engine built on Linux for the VPS.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules for engine work** (D65, "C++ where truly necessary", done the safe way; `CLAUDE.md` section 3):

- One small diff per fix in `deploy/canary/fixes/`, made with `deploy/canary/make-fix.ps1`: `-Start -Name <name>
  -Files ...`, edit the work copy, then `-Name <name>`. Never edit `server\src` itself.
- Build with `deploy/canary/build-canary.ps1` into `deploy\out\canary-build`, never over the running server.
- Protocol 15.11, both clients, saves and the database stay compatible.
- Per diff: a PATCHES row (`deploy/PATCHES.md`, "Our own engine build"), a tracker line and a test.
- Keep the exe before as `server\canary-before-<name>.exe`.
- **Names:** the next free letter is `k` (no `k*.diff` on 2026-10-07): `k01`, `k02`, ... Check the board and
  `ListAgents` that no other chat is taking the same letter. Upstream ports are named `00-upstream-<number>.diff`.
- Never touch my side project's `canary.exe` (memory `owner-engine-side-project`). Pick our processes by their full
  path.

## At the start

1. Title your session "LunarisOT engine chat K: before the beta, and Linux". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `deploy/canary/fixes/k*.diff` and the upstream ports, `deploy/linux/install.sh` (the build step), the
     engine part of `deploy/build-bundle.ps1`, your rows in PATCHES, LAUNCH-PLAN and LESSONS;
   - **uses:** servers 1 and 2 for the engine install (restarts announced), Bot Tester 1 for the regressions (times
     agreed with the quest lanes), the VPS only with my yes (part C).

   Message the busy chats whose area touches yours:
   - **client chat 3:** it holds `deploy/build-bundle.ps1` (its part A, the package). Agree who commits first: you add
     only the engine lines, on top of its commit.
   - **every chat that uses server 1 or 2:** before each engine install, since both servers restart (server 2 copies
     server 1's exe when it starts).
   - **the passwords chat** (D86, if it runs): part B's X-01 is about the same stored hashes.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L01-L05 (database, money), L21-L22 (engine chat J) and L35
     (indexes);
   - memory `canary-engine-pitfalls`, `tibiaot-project-basics`, `vps-deploy-ops`, `quest-bot-testing`,
     `owner-engine-side-project`, `no-implicit-downloads`;
   - the tracker:
     - "Quests and custom content", the row "Findings (engine chat J, 2026-10-05)", findings (58)-(66);
     - Phase 5 "Findings (Astra 04 verify chat)", item (1), X-01;
     - Phase 6 rows "Upstream sync" and "Our own Canary build on the VPS";
     - Phase 7 "Findings (launch kit chat)", item (1)(a), the status port's record;
     - "Findings (onHealthChange chat, 2026-10-07)", item (4), the reflection cap;
   - `deploy/PATCHES.md` "Our own engine build" (the rows j01 and j02);
   - `deploy/WHEEL-ENGINE-PLAN.md` section 5 (the Linux plan);
   - `deploy/upstream/canary-v3.6.1-to-main.md` and `deploy/upstream/NOTES.md` (the last reviewed Canary commit,
     04b83b51);
   - `deploy/DEPLOY.md`, `deploy/linux/install.sh` and `deploy/VPS-DEPLOY-CHAT-PROMPT.md` (the deploy week that will use
     part C).
4. **🛑 Questions for me** (one round):
   - **Where to test the Linux build (part C):**
     - on the VPS, in a scratch folder under `/home/ubuntu`, with me unlocking the SSH key for this session
       (recommended: it is the real system and processor, and nothing goes into `/opt/tibiaot`, so the deploy week
       still starts from a clean install);
     - or WSL with Ubuntu 24.04 on this PC (I turn on the Windows feature and approve a download of about 0.5-1 GB);
     - or not before the deploy week.
   - **The downloads part C needs:** list them first, with their sizes:
     - the Ubuntu packages from Canary's build documentation;
     - vcpkg at Canary's pinned baseline;
     - the libraries vcpkg builds from `server\vcpkg.json`.

     OK? (Memory `no-implicit-downloads`: pinned versions, nothing fetched unasked.)
   - Anything part B's research leaves open.

## Part A: a refused key never blocks a player's save (finding (60), Medium, the Critical class; with (62) and (63))

**What we know** (engine chat J's findings, from the review of j01-j04):

- **(60)** One key the database refuses blocks all of that player's saves, the logout's too:
  - `savePlayerKV` throws, the whole save rolls back, and the key stays waiting to be written.
  - `kv_store.key_name` is `varchar(191)` utf8mb3, and our MariaDB runs in strict mode. A key over 191 characters, or
    with a 4-byte character (an emoji), would cost that player everything since their last save.
  - Today's longest key is 74 characters, and no key holds text a player typed (checked).
- **(62)** j01's connection lock stays taken if an exception is thrown between `lock()` and the end of the transaction.
- **(63)** Each removed key is one DELETE in the player's save, and removed keys stay in memory after a successful save,
  so every hourly save sends their DELETEs again (Canary's own code).

**Wanted:**

- `KVStore::set` refuses a key the table can't hold, with an `[error]` line naming the key's start and its length.
- The player's keys are written inside a savepoint (`ROLLBACK TO SAVEPOINT`): a key that still fails never rolls back
  the rest of the save.
- An RAII guard for the connection lock (j01).
- Removed keys deleted in one batched statement, and dropped from memory once written.

**Tests** (CLAUDE.md section 4: the six paths, a crash between steps as in `deploy/tests/j02_crash.ps1`, a second
database connection):

- **The bug, proven on the old exe first:** on the old exe, a bad key blocks the save; on the new one, the save goes
  through with the `[error]` line.
- **Saves:** a logout save and an hourly save with a bad key present.
- **A crash** between the items and the keys.
- **Removed keys:** 300 removed keys go out in one DELETE and are not sent again at the next hourly save.
- **The existing tests:** the KV tests (j02's) and the quest regression's sets that use KV keys.
- **An adversarial review before the commit** (the save path): a reviewer subagent gets CLAUDE.md section 3 and the
  diff, and is asked to break it (a crash at each step, two saves at once, a relog, a key refused in the middle of a
  batch).

## Part B: small engine fixes due before the beta

1. **The status port's record** (the launch kit chat's finding (1)(a)):
   - `Game::checkPlayersRecord` counts every character online: idle ones, a 5th from one address, the load test's bots.
   - otservlist bans a server whose record is false. Use the filtered count that `getPlayerStats` already makes.
   - Test: the record never exceeds the filtered count (bots from one address).
2. **X-01, a stored password hash in the log** (Astra 04):
   - `server/src/account/account.cpp:311` logs the account's stored hash when a password-mode login fails. Our session
     mode never runs that line, but the next server might.
   - First check it against `00-upstream-4143.diff` (upstream's fix for the same leak) and the source with every diff
     applied. If the line is still there, a one-line diff.
   - Test: a failed password-mode login logs no hash (a test account; read the log).
3. **(58) The log's dates:** `log_with_spd_log.cpp` writes `[%Y-%d-%m ...]`; make it `%Y-%m-%d`. Check that nothing of
   ours parses the old order (the finding says none does).
4. **Upstream crash fixes we don't carry yet** (Phase 6 "Upstream sync"):
   - **#4080:** a spawn-callback crash (HIGH);
   - **#4134:** network writes after a socket closed;
   - **#4098:** a crash at shutdown.

   Read each upstream change, check that it applies to our source, and port it as `00-upstream-<number>.diff`, with a
   test where one can be made. Then look briefly at what Canary's `main` fixed since 04b83b51, and only for security,
   crashes, the network, exploits and item duplication. Record it in `deploy/upstream/NOTES.md` and the "Upstream
   sync" row. Port only the security and crash fixes, and ask me first for any change larger than a few lines.
5. **Research only: Canary's 1% cap on creatures' own reflection** (the onHealthChange chat's finding (4)):
   - Find which of the monster files with `monster.reflects` rely on it, and record it with evidence.
   - Change nothing without my yes. I kept Goshnar's Malice's reflection as it is for now (9423f21c).

Build, then run every fix's test.

## Part C: our engine on Linux for the VPS (Phase 6 row "Our own Canary build on the VPS")

**What we know:**

- `deploy/linux/install.sh` installs Canary's official Linux release (pinned sha256) and never replaces an exe that is
  already there. It has no build step.
- `deploy/build-bundle.ps1` ships the v3.6.1 source (`_downloads\canary-src.zip`) but not `deploy/canary/fixes/`.
- Canary builds with `-march=native`, so building on the VPS fits its processor (WHEEL-ENGINE-PLAN section 5).
- Without our build, the VPS would lack all of our fixes, among them:
  - the coins in one locked step (h01);
  - the player's keys saved with the player (j02);
  - the game login fixes (f01-f04);
  - the VIP perks (g01-g05).

**Wanted:**

- **A "build ours" step in `install.sh`:**
  - Canary's documented Ubuntu 24.04 packages, and vcpkg pinned at Canary's baseline;
  - `canary-src.zip` plus every diff in `fixes/`, in name order. When one doesn't apply, stop with a clear line.
  - `-DTOGGLE_BIN_FOLDER=ON`, built as a normal user, never root;
  - the exe replaced only when its checksum changed, with the one before kept;
  - Canary's official release stays the fallback;
  - a re-run skips the build when nothing changed;
  - no download beyond the list I approved.
- **The bundle carries `deploy/canary/fixes/`.** Its list must equal the repository's (the count and each file's
  sha256); the build refuses a mismatch.
- **Nothing on the VPS that the deploy week doesn't expect:**
  - nothing in `/opt/tibiaot`, and no services;
  - the scratch folder removed, or recorded with its size;
  - the packages it added listed for the deploy chat.

**Tests:**

- shellcheck on `install.sh` (`tools\shellcheck\shellcheck.exe` on an LF copy).
- A harness on this PC for the step's logic, as the `deploy/tests/install-*-check.ps1` files do (stand-ins for apt,
  cmake and the compiler): a diff that doesn't apply stops it; an unchanged checksum skips the build; a changed one
  replaces the exe and keeps the old one.
- The real build where I chose:
  - every diff applies and the build finishes;
  - `ldd` shows only libraries the system has;
  - the exe starts, prints its version and the config it read, and stops at the missing database;
  - the build's time and disk use, measured for the deploy week's plan.

## Part D: install, regressions, the records

**The install and regressions:**

- Install the Windows build with parts A and B on both local servers. Message the busy chats first, and keep the exe
  before.
- Run:
  - the quest regression's login part, and the sets that use KV keys;
  - `deploy/tests/j02_crash.ps1`;
  - each fix's test.

  Read the Canary log from each test's start.

**The records:**

- `deploy/PATCHES.md`: a row per diff.
- `deploy/LAUNCH-PLAN.md`:
  - the findings you fixed, marked fixed where they are (struck through, "fixed by engine chat K in <commit>, test
    <name>, <date>");
  - the Phase 6 rows "Upstream sync" and "Our own Canary build on the VPS" updated;
  - new findings with their owner and severity;
  - an Owner to-do if I must do something;
  - the session-log row.
  - Take numbers right before you stage, and run `tools\php\php.exe tools\records-check.php` before and after.
- `deploy/VPS-DEPLOY-CHAT-PROMPT.md`: add a dated line under "Where things stand" saying what its step 2 is now. Add;
  don't overwrite.
- `deploy/LESSONS.md` for anything that went wrong or slowed you down.
- Memory `canary-engine-pitfalls` and `vps-deploy-ops`.
- Stage only your lines in shared files (`tools\git-stage-rows.php`), with the index empty before you stage. Commit
  messages come from a file. Check `$LASTEXITCODE` after every native command in a line that stages or commits (L19).

**At the end:**

- Move your board row to "Finished".
- Tell the chats that use the servers, client chat 3 (the bundle) and the passwords chat (X-01).
- Give me a short plain summary: what was wrong, what changed, and what the VPS deploy week now needs from me.
