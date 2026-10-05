# Prompt for the VIP engine findings chat (the three findings of D78 step 4)

Written 2026-10-05 at the end of the VIP engine chat (D78 step 4; commits f3f5a16b, 660009e6, records 57843974), at the
owner's request: "create a detailed prompt to fix the 3 issues you found and recorded". The three are findings (1), (3)
and (4) of the tracker's Phase 2 row "Findings (VIP engine chat, 2026-10-05)" in `deploy/LAUNCH-PLAN.md`; finding (2)
(a bot can't log out during a fight) is how the game works and is not part of this chat. Everything the chat needs is
below the line, with the facts checked in our code that day (file:line). **Finding (1) was re-checked while writing this
prompt and is most likely wrong** (see part 1): that part is now a test that settles it, with an engine fix only if the
test fails. About 2-3 hours: a reload test (and, only if it fails, a small engine diff), a Lua fix, two test-client
rebuilds and a guard in the test runners.

**To start the chat, paste this** (Opus 5.5, extra effort: the fixes are planned here, so this is plan-driven work, not
research). It asks no question unless something below turns out wrong:

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/VIP-ENGINE-FINDINGS-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section: my open to-dos, ListAgents, git status, the reading list. Then settle and fix the three findings in its order, following its rules on sharing the server, builds, commits and records. Stability first: every change small and tested, and if the engine changes, the previous canary.exe kept for a rollback.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The server is not deployed yet (the VPS deploy is
planned for the week of 18-24 Oct); until then we refine it on this PC. If a 🛑 comes up (only when a fact below turns
out wrong and the fix would change what players get), ask me with AskUserQuestion: recommended option first, plain
words. If I said I'm away and delegated, take the recommended option and record it as "decided for the owner, to
confirm" (the tracker's Owner to-do).

## Why this chat

The VIP engine chat (D78 step 4, 2026-10-05) built and tested VIP's engine perks and, on the way, recorded three findings
instead of fixing them (owner rule: anything not fixed on the spot goes into the tracker): two real problems, each a trap
for later work, and one that a second reading puts in doubt and a test must settle:

1. **"Canary's config reload breaks a running server" (recorded, most likely wrong).** The VIP engine chat saw that
   `ConfigManager::reload()` (`configmanager.cpp:408-418`, called by `/reload config` and Lua
   `Game.reload(RELOAD_TYPE_CONFIG)` or `RELOAD_TYPE_ALL`) clears four maps and calls `load()`, and that `load()` reads a
   block of settings only the first time (`if (!loaded)`, lines 42-78: `ip`, the ports, `authType`, the `mysql*`
   settings, `toggleMapCustom`, `toggleMaintainMode`, the depot limits, `houseRentPeriod`, `marketOfferDuration`, the
   map's name), and recorded that those come back empty after a reload. **A second reading says otherwise:** the four
   maps it clears (`m_configString`, `m_configInteger`, `m_configBoolean`, `m_configFloat`, `configmanager.hpp:48-51`,
   all `mutable`) are only the getters' caches. Every `load*Config` writes the value into `configs`
   (`configmanager.hpp:53`, lines 432/445/458/471), the getters (lines 476-549) fill their cache from `configs`, and
   nothing ever clears `configs`. So after a reload the "read once" settings keep their startup values (a change to one
   of them in `config.lua` is simply ignored until a restart), and every other setting takes the file's new value. The
   finding was never tested; this chat settles it with a test and corrects the record (part 1). The VIP engine chat
   also told the Q0 chat (tibiaot-40) never to use the reload: tell it the result.
2. **`!commands` lists An Ancient Feud's phrase listener as a command.** The quest's
   `TalkAction("The", "the", "'The", "'the", '"The', '"the')` (it hears Domizian's phrase said next to the Lion
   Sanctum's door) is a talkaction with `groupType("normal")`, so the command list puts it under "Other" as
   `The, the, 'The, 'the, "The, "the`: a meaningless entry for players, a line of 32 letters (the in-game text style allows
   30), and `deploy/tests/p1_commands.lua` fails 2 of its 38 checks because of it.
3. **The wheel and Helper suites' test clients can't log in.** Since our own game login key (2026-10-04, the client launch
   chat: engine `f04`, `server/key.pem`), a Lunaris Client must carry our public key in `modules/gamelib/const.lua`
   (`OTSERV_RSA`; `deploy/ltc/build-ltc.ps1` writes it at build time from `server/key.pub.txt`). The forge suite's client
   was rebuilt on 2026-10-04; the wheel suite's (`deploy/out/wheel`) and the Helper suite's (`deploy/out/helper2`) were
   not: "RSA Decrypt Failed" in Canary's log, the client never logs in, and the suite fails after 6 minutes without
   saying why. The VIP engine chat put our key into the wheel client's `const.lua` by hand to run its suite (it passed:
   65/65 client, 30/30 server); the Helper client is still on the public key. Nothing stops a runner from starting a
   client that can't log in.

## At the start

1. My open to-dos: read `deploy/LAUNCH-PLAN.md` "Owner to-do" and list them briefly (my standing rule).
2. `ListAgents`, then `git status` and `git log --oneline -8`. Other chats may be working beside you (the Q0 quest
   foundation chat, quest design chats, a review-pack verify chat): note their files and never touch them. Message the
   busy ones with what you will touch and when you need the server.
3. Read, in this order:
   - the tracker's Phase 2 row "Findings (VIP engine chat, 2026-10-05)" (the three findings) and the session log's
     2026-10-05 "VIP engine chat" row;
   - the memory note `canary-engine-pitfalls` (its 2026-10-05 entry: the config reload, bot logouts, Lua setters) and
     `otclient-ltc` (client builds, the shared-RSA trap);
   - `deploy/canary/make-fix.ps1` and `build-canary.ps1` (their headers), `deploy/PATCHES.md` section "Our own engine
     build" (the g01-g06 table, the latest);
   - `server/src/config/configmanager.cpp` lines 26-418 (`load()`, the `if (!loaded)` block at 42-78, `loaded = true` at
     403, `reload()` at 408-418) and `server/src/game/functions/game_reload.cpp` (`reloadConfig`);
   - `server/data/scripts/talkactions/player/commands.lua` (the whole file, 133 lines: the "Other" loop is at 97-119)
     and `server/data-otservbr-global/scripts/quests/grimvale/ancient_feud_events.lua` (lines 1-16);
   - `deploy/ltc/build-ltc.ps1` (its header and the game key part, lines 222-237), `deploy/ltc/feasibility/wheel-run.ps1`,
     `forge-run.ps1`, `helper-run.ps1` (their headers and the client check near line 20).

## The work, in order

### 1. Settle the config reload with a test (an engine diff `h01-config-reload.diff` only if it fails)

**First read the code yourself** (`configmanager.cpp` 26-549, `configmanager.hpp` 40-60) and confirm the second reading
in "Why this chat" item 1: the cleared maps are caches, `configs` keeps every value, `load()` has no conditional
`load*Config` outside the `!loaded` block (checked 2026-10-05: none between lines 79 and 402), and nothing clears
`configs`. Then prove it on the running server with the test below; it runs on today's exe (62 diffs), no build needed.

**The test** (new: `deploy/tests/p6_config_reload.lua` and a wrapper `p6_config_reload.ps1`; one `run.ps1` at a time):
- The wrapper keeps the bytes of `server\config.lua`, sets `maxPlayers = 0` to `maxPlayers = 999` (it is not one of
  `deploy\config-settings.lua`'s settings; the VIP engine chat's queue test changed the same line), runs the test, puts the
  bytes back (check they are equal) and runs the test's second half, which reloads again. Tell the Q0 chat before and
  after (it edits `config-settings.lua` and runs `apply-config.ps1`, which rewrites `config.lua`). **If the reload turns
  out to break something after all, restart Canary at once** (with `config.lua` put back) and tell the other chats.
- The test reads, before and after `Game.reload(RELOAD_TYPE_CONFIG)`: every read-once setting (`configKeys.IP`,
  `GAME_PORT`, `LOGIN_PORT`, `STATUS_PORT`, `AUTH_TYPE`, `TOGGLE_MAP_CUSTOM`, `TOGGLE_MAINTAIN_MODE`, `DEPOT_BOXES`,
  `FREE_DEPOT_LIMIT`, `PREMIUM_DEPOT_LIMIT`, `HOUSE_RENT_PERIOD`, `MARKET_OFFER_DURATION`, `MAP_NAME`, `SQL_PORT`,
  `MYSQL_HOST`, `MYSQL_USER`, `MYSQL_DB`, `MYSQL_PASS`) and a few ordinary ones (`SERVER_NAME`, `WORLD_TYPE`,
  `RATE_SPELL_COOLDOWN`). Every read-once value is unchanged; `MAX_PLAYERS` follows the file (999, then 0 after the
  second reload). **Compare the `mysql*` values, never print them** (log "unchanged" or "CHANGED" only).
- After the reload a bot logs in (session login: `authType` intact) and its depot opens or an item moves into it
  (`freeDepotLimit` intact): `run.ps1 -Bots 1`.
- `allowReload` stays `false` (a reload of scripts or monsters has its own risks; nothing in this chat changes that).
- **Also look (record, don't fix):** the getters are `const` but fill `mutable` caches (`std::unordered_map`, no lock),
  and `reload()` clears them on the dispatcher. Find whether any getter runs off the dispatcher thread (the network
  threads: `ProtocolGame::onRecvFirstMessage`, `ProtocolLogin`, `ProtocolStatus`, the connection code). If so, a reload
  while players log in could race with it (and two network threads could race with each other even without a reload):
  record it in the tracker with the call sites (a reload on the live server only in a quiet moment; a lock or a
  prefilled cache would be a later engine diff). A test can't prove a race away; say so.

**If the test passes (expected):** no engine change. The test stays (it guards the behaviour for a later Canary), the
tracker's finding (1) is corrected ("checked: the reload keeps the read-once settings; their changes need a restart"),
the memory note `canary-engine-pitfalls` too, and the Q0 chat is told. Optional, only if cheap: a line in
`deploy/DEPLOY.md` or the GM handbook that a reload never applies the read-once settings (ports, `authType`, depot
limits, `toggleMapCustom` ...): they need a restart.

**Only if the test fails** (a read-once value changed, or the bot can't log in or use its depot): fix it in the engine
(D65: a reliability trap Lua can't fix; no gameplay change, so no question to me). Upstream Canary has no fix:
`deploy/upstream/canary-v3.6.1-to-main.md` lists `configmanager.cpp` only in #4009 (multiprotocol profiles), #4023 and
#4030 (performance); check their `reload()` once, and port one as `00-upstream-NNNN` if it fixes this. Otherwise
`h01-config-reload.diff`: keep the read-once values over a reload (a list of the `!loaded` block's keys in one place,
copied back after `load()`), and optionally one warning line when a reload sees one of them changed ("<name> changed: it
takes effect after a restart"; never print a `mysql*` value). Then the test again on the new exe, and as regression
`p2_vip_engine.ps1` (21/21), `p2_store.ps1`, `p2_vip.ps1`, `scripts/soak-test.ps1 -Minutes 10 -Bots 10`,
`gamekey-check.php` and `gamekey-startup-check.ps1`.

**Build and install** (only for h01; as the VIP engine chat did, `deploy/PATCHES.md` g01-g06):
- `deploy\canary\make-fix.ps1 -Start -Name h01-config-reload -Files src\config\configmanager.cpp` (add
  `src\config\configmanager.hpp` if you add a helper), edit `%TEMP%\canary-fix\new\...`, then
  `make-fix.ps1 -Name h01-config-reload` (it checks that all 63 diffs still apply in order). The Edit tool rewrites a
  file with mixed line endings: check the work copies' endings first (they were LF on 2026-10-05).
- `build-canary.ps1` (incremental, about a minute; it prints a harmless "'vswhere.exe' is not recognized" line on
  stderr: a wrapper with `$ErrorActionPreference = 'Stop'` and `2>&1` dies on it, so check `$LASTEXITCODE` instead).
  Tell the busy chats before the build (the client launch chat builds too).
- **Install** with Canary stopped: keep the running exe as `server\canary-before-h01.exe` (+ `.pdb`; the 56-diff exe
  stays as `server\canary-before-g01.exe`), copy the built `canary.exe` and `canary.pdb` from
  `deploy\out\canary-build\canary\build\windows-release\bin`, start Canary with `TIBIAOT_TEST_DIR` set (as
  `deploy\tests\run.ps1 -Restart` does) and check "Startup warnings/errors: 0". Run the stop/install/start script with
  `Start-Process` and its own output files, never from the Claude shell's pipe (Canary inherits it and the call never
  returns). Ask the busy chats for GO before you stop Canary.

### 2. `!commands` lists only commands (datapack: `data/scripts/talkactions/player/commands.lua`)

- In the "Other" loop (`commands.lua:99-110`), list a talkaction only when its words start with `!` (a player command)
  or `/` (a staff command, shown to staff as today). A talkaction that listens to ordinary speech (An Ancient Feud's
  phrase, any later quest listener) is not a command. Keep everything else as it is (the groups, `hidden`, the 30-letter
  layout).
- Edit `server/` and `deploy/server-overrides/` (same relative path; check that the override exists and is identical
  first: it was on 2026-10-05).
- `deploy/tests/p1_commands.lua`: add one check that no line under "Other" lacks `!` or `/`; then run it with
  `run.ps1 -Bots 1 -Seconds 20 p1_commands`: **38/38** (36/38 before; its `!serverinfo` VIP and loyalty lines were
  brought up to date by the VIP engine chat). The new `commands.lua` loads at the next restart (a reload of scripts is
  not used here): ask the busy chats for a restart, or fit it into the h01 install if part 1 needed one.
- `!commands` is also the welcome dialog's text (`creaturescripts/player/tibiaot_welcome.lua:90`): nothing to change.

### 3. Test clients that can log in, and runners that check it first (`deploy/ltc`)

- **Rebuild the two stale test clients** with the OTClient release exe, exactly as their runners say (the forge client,
  rebuilt 2026-10-04, is the model: `deploy\out\forge\LunarisClient\LunarisClient.exe` sha256 starts `0BE63D4CBDC0`):
  - `powershell -ExecutionPolicy Bypass -File deploy\ltc\build-ltc.ps1 -Out C:\Users\svega\TibiaOT\deploy\out\wheel -SettingsName lunarisclient-wheel`
  - `powershell -ExecutionPolicy Bypass -File deploy\ltc\build-ltc.ps1 -Out C:\Users\svega\TibiaOT\deploy\out\helper2 -SettingsName lunarisclient-helper2`
  (a full `-Out` path: memory `otclient-ltc`). Only Lua, config and assets are built (no C++), no downloads. The build
  writes our key from `server\key.pub.txt` (it prints "game key: <fingerprint>"). Never build into `deploy\out` itself
  (the owner's own copy). The runners copy their suite mods in at run time (`wheel-run.ps1:114`, `helper-run.ps1:94`),
  so nothing else is needed.
- **The state on 2026-10-05** (`modules\gamelib\const.lua` under `deploy\out`): our key in every client built since
  2026-10-04 and in `wheel` (by hand); **the public OTServ key** in `helper2` (Helper suite), `dev`, `applytest`,
  `fixbase` and `phone`. Rebuild `wheel` and `helper2`. Leave `fixbase` (the client fix base: `-FixBase`, never logs
  in), `phone` (Android is paused, D66: no APK work) and `dev`/`applytest` unless a runner uses them (grep
  `deploy\ltc` for them; if one does, rebuild it the same way, else list them in the tracker as stale).
- **A guard in the runners** (new `deploy/ltc/feasibility/client-key-check.ps1`, dot-sourced or called with `-Client`):
  before a runner starts a client that logs in on this PC, compare the client's `OTSERV_RSA` in
  `modules\gamelib\const.lua` with the `decimal=` line of `server\key.pub.txt`; on a mismatch stop at once with "This
  test client carries another game key (built before our own key?): rebuild it with deploy\ltc\build-ltc.ps1 -Out
  <folder> -SettingsName <name>" (the runner's own build line). Use it in `wheel-run.ps1`, `forge-run.ps1`,
  `helper-run.ps1`, and every other runner in `deploy\ltc\feasibility` that starts a client against the local login
  (`login-run.ps1`, `options-game-run.ps1`, `flicker-check.ps1`, `launch-preview.ps1`, `launch-probe.ps1`, `run.ps1`
  with `-Ltc`: check each; skip the ones that build their own client from the current sources, like `rsa-test.ps1`,
  `net-test.ps1`, `exe-facts.ps1`, `lua-error.ps1`, `unicode-path.ps1`, `dpapi-test.ps1`). Print nothing secret (the
  key is public, but print only the fingerprint).
- **Test:** the guard stops on a copy of a client with the public key (make a throwaway copy of `const.lua` in a temp
  folder; never break a real test client) and lets a rebuilt one through; then run the **wheel suite**
  (`wheel-run.ps1`: 65/65 client, 30/30 server on 2026-10-05) and the **Helper suite** (`helper-run.ps1`, with Bot
  Tester 1; see its header for its last results) on the rebuilt clients, and the **forge suite** (`forge-run.ps1`:
  52/52, 39/39) once for the guard. Each suite opens a client window and takes about 6 minutes; one at a time, with the
  server's other users told first.

## Records (after the tests pass)

- `deploy/PATCHES.md` (shared: your rows only, staged as exact blobs with `tools\git-stage-rows.php`):
  - only if part 1 needed h01: "Our own engine build", a sentence after the g01-g06 table ("63 diffs since ...") and
    an `h01-config-reload.diff` row (what reload did, what it does now, the test); otherwise a row for the new reload
    test under "Maintenance tools" or the tests' rows (what it proves);
  - the `commands.lua` row (there is one for `server_info.lua`, `commands.lua`, `tibiaot_commands.lua`: extend it or add
    one);
  - "Lunaris Client": the rebuilt test clients and `client-key-check.ps1`.
- `deploy/LAUNCH-PLAN.md` (shared, exact blobs): finding (1) of "Findings (VIP engine chat, 2026-10-05)" corrected with
  the test's result (or fixed by h01), (3) and (4) marked fixed with their commits; only if h01 was needed, the Phase 6
  row "Our own Canary build on the VPS" says **63 diffs**; a session log row; take the Owner to-do row for this chat out.
- A changelog entry only for what players notice: `!commands` without the stray "Other" entry, if you think it worth a
  line (`setup/changelog-entries.php`, at most 160 letters, then `setup/myaac-bootstrap.php` and
  `deploy/tests/p5_changelog_page.php`). The reload and the test clients are not for players.
- Memory: `canary-engine-pitfalls` (its 2026-10-05 "Config reload" line: replace "not yet tested" with what the test
  showed, and the thread-safety answer) and `otclient-ltc` (test clients must be rebuilt after a game key change; the
  guard).

## Rules

- **Sharing this PC**: before every Canary restart, every build and every suite `ListAgents`, message the busy chats and
  wait for their go. One `run.ps1` at a time; count the `setup\bot.php` processes first and print only the count, never
  command lines (they hold passwords). Never pipe or redirect `run.ps1`; run wrappers with `Start-Process` and output
  files. Pick our Canary by path (`server\canary.exe`); another `canary.exe` on this PC is the owner's side project: leave
  it alone. Avoid 06:00-06:10 (the daily save). PowerShell variables are case-insensitive: never name a loop variable `$r`
  or `$p` next to `$R` or `$P`.
- **Secrets**: never print or commit passwords, keys or tokens (`*.local.*`, `.env`, `key.pem`, `credentials.env`, the
  `mysql*` settings).
- **The VPS (135.148.136.8)**: never connect to it or change anything on it.
- **Never change** prices, rates, dates or rules; never weaken security (`allowReload` stays false).
- **Commits**: only your files, one per fix (the reload test, with h01 if it was needed; `commands.lua` with
  `p1_commands`; the test clients' guard), then one for the records. `deploy/LAUNCH-PLAN.md` and `deploy/PATCHES.md`
  are shared: stage your rows as exact blobs (`tools/git-stage-rows.php`), check `git diff --cached --name-only` is
  empty before staging and lists only your files before committing; messages written to a BOM-less UTF-8 file and
  `git commit -F`, ending with the Co-Authored-By line. `deploy/out` is build output (not in git).
- Anything you find and don't fix goes into the tracker (my standing rule).
