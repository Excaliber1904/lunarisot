# Prompt: the client chat 3 (two windows on one PC, a login never follows a redirect, the package, the minimap after an update, the forge's cut text)

Written 2026-10-07 by client chat 2 at the owner's request ("whats the next step, craft the prompt for the next chat
and recommended effort level"). Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Two parts are the Critical class: the Remember Me token that two
  windows on one PC share (accounts), and the login's e-mail and password following an HTTP redirect (one small C++
  change to our exe). The rest are known, smaller fixes: switching to extra after part C is fine (the model picker
  keeps the context).
- **Order:** soon, before the beta (Sat 14 Nov). Part A first: once a boss is installed in `client\assets` (S1c,
  `deploy/quest-chats/S1C-ANTIRRA-INTO-GAME.md`), no Lunaris Client release and no Standard Client bundle may be built
  until part A is in. It can run beside the quest chats and beside the passwords chat (D86,
  `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md`): that chat changes the login server and the website, this one the client,
  and both test logins through the login server on 8088, so agree times.
- **Owner:** needed at the start (one round of questions) and at the end (try the client).
- **Estimated work:** about 14-20 h (A 1-2 h, B 4-6 h with its review, C 2-3 h, D 1-2 h, E 2-3 h, F only if asked,
  G 3-4 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/CLIENT-BETA-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages to the other chats, the reading list, my questions), then do parts A to G in order (F only if I asked for it). Find the cause before fixing, prove each bug with a test that fails on the old code, commit each fix with its test before the next, and talk to the other chats before you use server 1, a bot or the login server. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 server, client 15.11, two clients:
the **Lunaris Client** (our official client, "Recommended": OTClient 4.1 with our modules, our own exe, our updater
and installer; memory `client-naming`, `otclient-ltc`) and CipSoft's **Standard Client** ("Classic Experience").
Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for this project: stability, accuracy, quality, player immersion
and Tibia identity. The rules for every chat are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me
with AskUserQuestion: recommended option first, plain words.

**Where the client stands (2026-10-07):** client chat 2 (`deploy/CLIENT-MINIMAP-CHAT-PROMPT.md`, its report
`deploy/CLIENT-DEEP-DIVE.md` part D) is done: the minimap draws our own map on every floor (c11; D88, D89), the welcome
comes before Customise Character, the Latest News card is filled (D87), the window keeps its size (c9), a reconnecting
Protocol closes its old connection (c10), and a cancelled sign-in no longer holds the next one. My copy is build
"2026-10-07 4570a304" on the test channel. This chat takes what client chat 2 and other chats left for the client.
**If I reported a problem with that build** (the Owner to-do "Client chat 2 is done"), it comes first.

## At the start

1. Title your session "LunarisOT client chat 3: two windows, redirects, package". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `deploy/ltc/` (Lua fixes, `cxx/c12-...`, the `feasibility/` tests, `build-ltc.ps1`),
     `deploy/build-bundle.ps1`, `deploy/ltc/minimap/` if part E needs it, your rows in PATCHES, LAUNCH-PLAN and LESSONS;
   - **uses:** the login server on 8088 (never restart it: every bot and client test logs in through it, and the
     passwords chat may hold it), server 1 for the forge suite and the in-game checks (agreed times), Bot Tester 7 and
     the throwaway account 120 `@keys` (client chat 2's), or a test account your test makes and removes (never my
     account or a player's).

   Message the busy chats whose area touches yours:
   - **S1c (and S1, S1b):** part A changes what `build-ltc.ps1` and `build-bundle.ps1` copy from `client\assets`.
     Ask which files the boss install added or adds (the catalog's new entries, `lunaris-*` sources, `*.s1tmp`) so the
     new rule ships the boss and never its sources.
   - **The passwords chat** (if it runs) **and the Astra 04 verify chat:** parts B and C are the client's side of their
     login work. Tell them before your login tests (8088, how long).
   - **The chats on server 1** (the board): agree a slot for the forge suite and the in-game suites.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L26-L31 (the client's), L33-L36 (Remember Me and the login
     server) and L38;
   - memory `otclient-ltc` (the build: `build-ltc.ps1`, Lua fixes with `make-fix.ps1`, C++ with `make-cxx-fix.ps1`
     and `build-otc.ps1`; real input; the game key every test client carries; the minimap notes),
     `tibiaot-project-basics`, `outside-ai-review` (race tests with a second connection), `security-enables-features`,
     `no-implicit-downloads`;
   - `deploy/reviews/astra/04-login-verdicts.md`: A-01 (how the login server tells a copied token from a window one
     replacement behind: the 2-minute grace), item (16), B-04, B-06;
   - the tracker: the Phase 4 rows of client chat 2 and the findings under them (search "client chat 2"); Phase 5
     "Findings (Astra 04 verify chat)" items (3), (5) and (16); "Findings (S1 boss sprites chat)" item (4) with client
     chat 2's correction; `deploy/BOSS-SPRITES.md` section 7;
   - the code: `deploy/ltc/fixes/login-tokens.diff` (Remember Me: the `lunarisDevice` node in `config.otml`, sealed by
     Windows through `cxx/c4-dpapi.diff`; `keepDeviceToken` and the forget counter of c4d4aa4c) and
     `deploy/ltc/cxx/c3-size-caps.diff` (`Http::buildRequest`).
4. **🛑 Questions for me** (one round):
   - Part C needs one small C++ change to our exe (c12, D65), unless you find a Lua setting that turns redirects off
     for one request. OK? (Recommended: yes. A login's e-mail and password must never follow a redirect.)
   - Escape on the welcome: should it close the welcome like "Let's go!", as the server asks (recommended), or stay as
     it is (it presses "Help")?
   - Code signing: have I finished Parts A-E of `deploy/CODE-SIGNING.md`? If yes, part F does its Part F. If not, skip
     part F.

## Part A: the package ships only what players need (before any release carries a boss)

**What we know:**

- `deploy/ltc/build-ltc.ps1` (line ~413) copies all of `client\assets\*` into `data/things/1511`, then replaces the
  `minimap-*` files with our own (c11, `deploy/ltc/minimap/make-minimap.ps1`).
- `deploy/build-bundle.ps1` (line ~129) copies the whole `client` folder into the Standard Client's zip (only the
  personal folders left out). Its outfit-picture part (lines ~101-104) already copies only what the catalog names.
- Once a boss is installed (S1c, `deploy/quest-chats/S1C-ANTIRRA-INTO-GAME.md`, with S1b's
  `deploy/quest-chats/S1B-STEP3.md`), `client\assets` also holds:
  - CipSoft's base appearances and staticdata, no longer named by the catalog (about 4.9 MB);
  - our `lunaris-*` source files;
  - maybe `*.s1tmp` leftovers.

  Today both packages would ship them.
- The catalog (`catalog-content.json`) names neither itself nor the map files that the Cyclopedia and the minimap read
  by name (`minimap-*`, `satellite-*`, `subarea-*`).

**Wanted** (one rule for both scripts; a shared helper if it fits):

- copy what the catalog names, plus the map files, the catalog, `assets.json` and its `.sha256`;
- a build stops with a clear line when a file the catalog names is missing, or when a `lunaris-*` or `*.s1tmp` file
  would ship;
- check with the real files what the Standard Client reads at its start (the catalog; does it check `assets.json`?),
  so that a package without the unnamed files still starts.

**Tests:**

- A scratch copy of `client\assets` with a fake boss install: a catalog entry, a `lunaris-test` file and an `x.s1tmp`.
  Never another chat's scratch copies (`deploy\out\s1-test\`, `deploy\out\s1b\`, S1c's). If a script can't take
  another client folder, add a parameter for it (the default unchanged). If S1c's install is already in
  `client\assets`, check the real files too.
- The old scripts ship the fake files (the test fails); the new ones ship every named file and nothing else.
- Each package starts:
  - the Lunaris Client: keys-run on the built copy;
  - the Standard Client: started from the bundle up to the character list (by hand with real input if no test does
    it; write down how).
- Tell S1c and S1b with the commit.

## Part B: two windows on one PC share one Remember Me device (Astra 04's item (16), Medium; the Critical class)

**What we know:**

- Several clients at once are allowed (D18). Remember Me keeps one device per login host in `config.otml` (the node
  `lunarisDevice`; the account and the token sealed by Windows). Each OTClient process reads `config.otml` once at its
  start and writes it at its exit (`configmanager.cpp` 69-79, 128-132).
- The login server replaces the token at every use (A-01).
  - When window 1 has used it twice (T0 -> T1 -> T2) and window 2 then signs in with the T0 it read at its start, the
    server takes T0 for a copy.
  - The device ends (window 1's T2 too) and every game session of the account is deleted.
  - Window 2 shows "someone else used your account".
  - The server can't tell this from a thief's use of an old token, so the fix is the client's.
- The exit save has the same flaw: the window that closes last writes its older device entry over the newer one.
- The same class, lower stakes (the tracker's finding, client chat 2): each window reads `/minimap.otmm` at its start
  and writes it at each game end, so the later one overwrites what the other saw.

**Wanted:**

- **The device entry in its own small file**, still sealed by Windows:
  - read fresh from disk right before every token sign-in, and written right after its answer;
  - one window at a time: a lock both windows honour, with a time limit, so a crashed window can't block the other.
- **`config.otml` no longer holds the device:**
  - an old entry moves to the new file once and leaves `config.otml`;
  - when both are there (an old build's exit save wrote the node back), the file wins and the node goes.
- **Every rule Remember Me has today stays:**
  - nothing is kept where Windows can't protect it;
  - Forget This Device ends the token on the server and on this PC, the other window included (it reads the file
    fresh);
  - a late answer after a forget never keeps its token (`keepDeviceToken`; deep-run login steps 10 and 11).
- If the fresh read can't be made safe, ask me before you fall back to one remembered window (the second asks for
  the password).
- **`minimap.otmm`:** decide with evidence: merge at the save (what is on disk plus this session's squares), or record
  it as accepted. Keep it small: the token is the point.
- **Sweep:** list everything else a window reads once and writes at its exit (`g_settings` nodes, files in the settings
  folder). Fix what costs security or data, and record the rest in the lesson.

**Tests** (CLAUDE.md 4: the six paths, a race test, and an adversarial review before the commit):

- **The bug, with two real windows:** two processes of one build. Window 2 starts first and waits. Window 1 signs in by
  token twice. Then window 2 signs in by token:
  - new build: no copy alarm, both windows on the character list, the newest token on disk;
  - old build: the same steps show the alarm and the device ended (prove it, with the login server's answer).
- **The race:** both windows sign in at the same moment, and both get in; a third sign-in by token then works.
- **Persistence:**
  - window 2 closes last, and the device on disk is still the newest (a third window signs in by token);
  - the device survives a restart;
  - an old `config.otml` with a device entry moves into the file once;
  - a damaged file, or one sealed by another Windows account, is dropped calmly (the box off, no Lua error).
- **A real copy is still refused:** `deploy/tests/login-suite.ps1` (the server side, unchanged) passes.
- **Forget:** forget in one window, then the other window shows the password form and sends no token.
- **The suites:** deep-run login (every step, at 1280 x 800 and 1020 x 644), keys-run, update-run,
  `deploy/tests/p3_login_screen.php`.
- **The review:** a reviewer subagent gets CLAUDE.md 3 and the diff, and is asked to break it: two windows in every
  order, a crash between the answer and the write, a stale lock, a copied settings folder, the forget race, an old
  build's exit save.

## Part C: a login never follows a redirect (Astra 04 B-04)

**What we know:**

- `Http::buildRequest` (`src/framework/net/protocolhttp.cpp`) sets `request->followRedirects = true` for every
  request; our `cxx/c3-size-caps.diff` keeps it.
- IXWebSocket's `IXHttpClient.cpp` (lines ~368-399) sends the POST body again to any `Location`, from https to http
  too.
- Our nginx never redirects `/login.php`. But a mistake in a server's setup, a hotel's sign-in page or a hostile
  network could send the e-mail and password (or a Remember Me token) somewhere else, in clear text if the new address
  is http.

**Wanted:**

- Every request that carries a password or a token (the sign-in, the token sign-in, the forget) never follows a
  redirect, and goes only to an https address. Plain http only to this PC's own address (127.0.0.1, localhost) for the
  local tests; decide how a players' build makes that impossible.
- A redirect answer is an error the player sees in plain words.
- List every `g_http` use, ours and OTClient's (the update check, the news, the hints, the reports, the Store), and
  check whether any needs redirects. Keep them only where one does, or turn them off for every request if none does.
  Write the evidence in the PATCHES row.
- If Lua can't turn redirects off for one request: the C++ change (c12, with my OK from the start):
  - one small diff (`make-cxx-fix.ps1`), a PATCHES row, `build-otc.ps1` into a new exe;
  - the old exe kept for a rollback.

**Tests:**

- A small local test server answers the login with 301, 302, 307 and 308 to another port (http) and records whether
  the body arrives there:
  - on the old exe it arrives (prove it);
  - on the new exe it doesn't, and the client shows the error.
- The normal login still works (deep-run login, keys-run), and every client suite passes on the new exe (part G's
  list).

## Part D: the forge window's cut text (the forge suite fails in every run)

**What we know** (the tracker's finding from client chat 2's suite runs):

- The text is the transfer page's hover text, "You can transfer the tier of an item to another item ...":
  `modules/game_forge/game_forge_helpers.lua`, `transfer-donors-items`.
- It is set by `onhover` in `game_forge.html`, which OTClient calls on entering and on leaving.
- It is wrapped 517 px wide in a 465 x 75 box, and runs out of it.
- The forge suite's `r4_layout_size_1280` fails on it in every run of 2026-10-07: on the final exe, and on the build
  from before client chat 2.
- Every run up to 2026-10-06 02:00 showed "Please select all required ingredients." there. What changed in between is
  not found (the server, the test data or the suite).

**Wanted:**

- Find why the text changed: git log on the forge suite, `game_forge`, the server's forge data and the bot's items,
  since 2026-10-05.
- Make every text fit its box at 1020 x 644, 1280 x 800 and 2560 x 1400, whichever text shows.
- The overflow check fails on the old build and passes on the new one, and the forge suite is green (server 1, an
  agreed time).

## Part E: the minimap after an update

**What we know:**

- For each part of the map, the client takes the first `minimap-*` file by name (`loadFloors`).
- The names carry each file's sha256, so they change only where the map changed. Checked 2026-10-07: my copy and the
  mm-new build have the same names.
- The Setup deletes them all before it installs (`LunarisOT.iss` `[InstallDelete]`; `installer-test.ps1` checks it).
- But a zip unpacked over an older folder keeps the old files, and where an old name sorts first it wins: the player
  sees the old map there.
- Not checked for the self-update: does it delete files the new baseline doesn't list?
- The map will change at least once before the launch: the Hall of Phases rows come out of
  `deploy/ltc/minimap/hidden-areas.tsv` (client chat 2's session-log row).

**Wanted:**

- Find what the self-update does with files the new baseline doesn't list: read the updater (`client_launch`), and
  test it with `update-run.ps1` on a release that changes one minimap file.
- Then make every path show the new map: the self-update, the Setup, and a zip over an old folder. The finding's
  options: a name part that changes with each build, or the client deleting the `minimap-*` files its baseline doesn't
  list.
- Prove that the stale file wins on the old build, and that the new build shows the new map (a pixel check, as deep-run
  minimap does).
- **If time** (low, recorded by client chat 2):
  - the absolute zoom -1 test;
  - a long session's memory (the static map's textures are never freed).

## Part F (only if I said so at the start): code signing

`deploy/CODE-SIGNING.md` Part F, with my OK for each download (memory `no-implicit-downloads`).

## Part G: smaller items, the owner's copy, the records

**Smaller items**, each with a test that fails first. Skip and record what doesn't fit.

- **Escape on the welcome presses "Help"** (the tracker's finding): OTClient's `game_modaldialog`
  (`resolveModalButtons`) moves Escape off the Enter button. Find why it does (git log, upstream), then do what I chose
  at the start; `first_login_order` and deep-run game check it with real keys.
- **`reports-run.ps1` leaves its reports in `login-server\reports`:** the runner removes its own reports by the run's
  word, as deep-run's game part does. The 27 already there stay unless I agree.
- **The wheel, forge, Helper and options-game runners don't clear the session marks** after a forced stop (keys-run
  does since f7f474df): the same clean-up there.
- **B-06** (Astra 04, low): a countdown for the wait after failed logins, only if the login server's answer already
  carries the wait (no login-server change in this chat).
- **`tools/git-stage-rows.php` reads HEAD through `shell_exec`** (CRLF lost on Windows; the tracker's finding): read
  it in binary, with a test on a CRLF file. Every chat uses this tool: message the busy chats before you commit.
- **If time:** upstream texts in `deploy/upstream/` for the two OTClient bugs client chat 2 recorded
  (`WIN32Window::resize`; the cross and marks below zoom 0), for me to post or not.

**The records' accuracy** (the standing OK, CLAUDE.md 2):

- **The Phase 4 row "Finding: the game login uses the public OTServ RSA key, and logins carry the password"** (todo,
  client launch chat): check it against the code and its tests:
  - our own game key: b75a3278, `build-ltc.ps1`, `client-key-check.ps1`;
  - session mode, and no password kept: 4273bf89.

  Strike what is done, with the evidence, and keep what isn't.
- **The client launch research row:** items (6), (10), (12), (13), (16), (17) and (23) are neither struck nor marked
  fixed. Check each against the code, and strike it or keep it with evidence. (6) looks fixed by the client chat of
  2026-10-05/06 ("Helper preset names the settings file can't keep").

**The owner's copy**, as the last chat made it:

1. `build-ltc.ps1 -Out C:\Users\svega\TibiaOT\deploy\out -Exe <the exe>`.
2. `release-update.ps1 -Client deploy\out\LunarisClient -Channel test -Baseline -Zip`.
3. keys-run on an exact copy with only its settings name changed. Never touch my settings folder
   (`%APPDATA%\lunarisot\lunarisclient`).
4. The zip and its `.sha256` into `website\files`, then `deploy\tests\p4_downloads_page.php`.
5. Rebuild the suite test builds (`deploy\out\wheel`, `forge`, `helper2`), and tell the chats that run them.

**Every client suite on the final exe** (as client chat 2 ran them):

- keys-run at 1280 x 800 and 2560 x 1400;
- deep-run login, cancel, game and minimap at 1280 x 800 and 1020 x 644;
- window-run, update-run, reports-run, rsa-test, options-game-run;
- the Helper, wheel and forge suites (server 1, agreed times);
- after each test on a server, the Canary log from the test's start time.

**The records:**

- `deploy/PATCHES.md`: a row per change.
- `deploy/LAUNCH-PLAN.md`:
  - the findings you fixed, marked fixed where they are (struck through, "fixed by client chat 3 in <commit>, test
    <name>, <date>"): Astra 04's items (3), (5) and (16), S1's (4), client chat 2's;
  - new findings with their owner and severity;
  - an Owner to-do: what to try;
  - the session-log row.
  - Take numbers right before you stage, and run `tools\php\php.exe tools\records-check.php` before and after.
- `deploy/LESSONS.md`: at least the two-window class (client state that a window reads once and writes at its exit).
- `deploy/CLIENT-DEEP-DIVE.md`: a part E, or a short report of your own linked from it.
- Memory `otclient-ltc`.
- Stage only your lines in shared files (`tools\git-stage-rows.php`), with the index empty before you stage. Commit
  messages come from a file. Check `$LASTEXITCODE` after every native command in a line that stages or commits (L19).

**At the end:**

- Move your board row to "Finished".
- Tell S1c and S1b (part A), the Astra 04 verify chat and the passwords chat (parts B and C), and every chat whose
  finding you fixed.
- Give me a short plain summary: what was wrong, what changed, how to get the new client, and what I should try.
