# Prompt for the Exaltation Forge chat (Phase 4 follow-up)

Written 2026-10-03 in the wheel chat for the owner to paste into a new chat (Opus 5.5, max effort). Everything below
the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat makes the **Exaltation Forge** perfect
before launch, in the **Lunaris Client** (our branded OTClient Redemption 4.1 for PC and Android, "our official client"
and since D59 the **recommended** one on our Downloads page) and on our server (Canary v3.6.1, protocol 15.11).

My words: "while i was testing out the exhaltation forge, it crashed my game ... that is another system that must be
perfect before launch".

Quality over speed: find the real cause, fix it the right way, test every forge action, show me before calling it done.
At every 🛑 ask me with AskUserQuestion: recommended option first, in plain words.

**Start by asking me** what I clicked before the crash (the forge button on the client's side panel, or a forge in a
town; which tab; which item; how far I got), then reproduce it.

## What happened (collected in the wheel chat, 2026-10-03; verify)

- **The client crashed, not the server.** My copy `deploy\out\LunarisClient` (build `2026-10-03 cfab3473`) closed at
  **20:42:50**, about 2.5 minutes after it started. Windows logged **APPCRASH, exception `0xc0000374` (heap
  corruption) in `ntdll.dll`** (Application log event 1000/1001, WER report `18e51a15-8450-4764-b69a-7791e751eea8`).
- **The server kept running** (`server\canary.exe`, up since 15:21) and logged the character out at 20:43:47, as it
  does when a client vanishes.
- **The character:** Sebhazard, level 18 sorcerer, 0 forge dust, dust level 100. It is my own character: don't use it
  for tests.
- **No forge action reached the server:** `forge_history` is empty. The client died before or while sending one, or
  just from opening and browsing the window.
- **No client log:** `lunarisclient.log` is 0 bytes (the crash lost the buffered log), and the server logs only to its
  console window.

## What exists

**Client: OTClient 4.1's own `modules/game_forge`** (in the build, `deploy\out\<build>\LunarisClient\modules\game_forge`):
- It is built on OTClient's newer HTML/CSS interface engine: `game_forge.html` (44 KB), `game_forge.css`,
  `game_forge.lua` (45 KB, `ForgeController`), `game_forge_helpers.lua`, and images.
- **Its own side-panel button "Open Exaltation Forge"** (`modules.game_mainpanel.addToggleButton`, game_forge.lua 59)
  calls `g_game.openPortableForgeRequest()` (line 125). Actions use `g_game.forgeRequest(...)` (369, 1154-1180), and the
  history uses `g_game.sendForgeBrowseHistoryRequest(page)` (1211-1269).
- We apply one upstream fix to it: `deploy/ltc/upstream/1818-forge-timers.diff` (OTClient #1818, cancel pending events
  on terminate). We have no fix of our own in it yet.
- **Licence:** no licence text was found in its files (OTClient is MIT). Check it anyway before changing it. The
  wheel's module was a trap: never open `modules/game_wheel`, and never copy OTClient's proprietary wheel.
- **No C++ changes in the client** (Lua modules, config and assets only: Phase 4 rule). The exe is OTClient's.

**Server: Canary v3.6.1** (source in `server/src`):
- `protocolgame.cpp`: `parseForgeEnter` (0xBF: 0 fusion, 1 transfer, 2 dust to slivers, 3 slivers to core, 4 raise the
  dust limit, line 6288), `parseForgeBrowseHistory` (6319), `sendOpenForge` (6050), `sendForgeResult` (6327),
  `sendForgeHistory` (6365) and `sendForgeError` (6408). Also `player_forge_history.cpp`, and the forge code in
  `player.cpp` and `game.cpp`.
- **Nothing called "portable forge" was found in `protocolgame.cpp`.** Find what the client's
  `openPortableForgeRequest()` sends and what Canary does with it. Also check whether real Tibia 15.11 has a portable
  forge at all. If it doesn't, the button should not exist in our client, and players use the forges in town.
- **Settings:** `server/config.lua` 159-184 (`forgeMaxItemTier`, the dust and core costs, `forgeBaseSuccessRate`,
  `forgeTierLossReduction`, the influenced/fiendish limits). The Phase 3 tuning pass recorded them as matching real
  Tibia (tracker row "#3 Tuning built-in systems"): check again.
- **Two upstream forge fixes we don't have yet** (engine C++, approved below as E1 and E2): Canary **#4010**
  `bd6217f3` and **#4120** `7ef12bc6` (`deploy/upstream/canary-v3.6.1-to-main.md`, sections 1 and 76).
- **We build our own Canary** (`deploy/WHEEL-ENGINE-PLAN.md` sections 0-3): `server/src` stays exactly v3.6.1, every
  change is one diff in `deploy/canary/fixes/` (made with `deploy/canary/make-fix.ps1`; upstream ports are named
  `00-upstream-NNNN.diff` so they apply first), `deploy/canary/build-canary.ps1` builds them in
  `deploy\out\canary-build`, and the exe goes into `server\canary.exe` after its tests (the official one is kept as
  `server\canary-official-3.6.1.exe`, and `deploy\canary\use-official.ps1` puts it back).

**What our tests cover today:** the feasibility run's forge step (`deploy/ltc/feasibility/feasibility.lua` 167) only
checks the `onOpenForge` signal after the server opens the forge (`player:openForge`). Nothing clicks a tab, makes an
action or browses the history. That untested path is the first suspect.

**Earlier heap-corruption crashes in our client** (memory otclient-ltc): C++ functions called from Lua with unexpected
arguments, or objects used after they were freed (`EnterGame.setAccountName`/`setPassword`, asking the login server
again during start-up). Look for the same pattern: a forge request with missing or wrong values, a window or callback
used after `terminate`, or a packet the 4.1 exe parses differently from what Canary 3.6.1 sends.

## Engine changes (approved: D60)

My words: "if c++ engine changes are required post it in the prompt clearly with what needs to be done. we need our
engine working properly". So **engine C++ for the forge is approved** (D60, as D54 was for the wheel). Do these, each as
its own diff in `deploy/canary/fixes/` with a PATCHES row ("Our own engine build") and a test. E1 and E2 are described
as upstream describes them: confirm each in our v3.6.1 source first (read the upstream patch, apply it to our copy).

- **E1. Canary #4010, one item used twice** (`bd6217f3`, as `00-upstream-4010.diff`).
  - **Today:** `Player::getForgeItemFromId(itemId, tier)` returns the first matching item. Fusion looks up its two items
    with it, but a normal fusion uses two copies of the **same** item, so both lookups can return the same copy. The
    second removal then fails halfway ("[Log 2] Failed to remove forge item"), and with only one copy the result can be
    given while just one item is used up (an item-saving exploit). Transfer has the same flaw when the donor and the
    receiver share an item id.
  - **The fix:** `getForgeItemFromId(itemId, tier, exclude = nullptr)` skips `exclude`; `forgeFuseItems` excludes the
    first item when it looks up the second, and `forgeTransferItemTier` excludes the donor when it looks up the
    receiver (`player.cpp`, `player.hpp`).
  - **Test:** fusion with two copies of one item uses both copies and gives the result; fusion with one copy changes
    nothing (no chest, the item, dust and gold kept); the same for transfer.
- **E2. Canary #4120, transfer by classification** (`7ef12bc6`, as `00-upstream-4120.diff`).
  - **Today:** transfer candidates are matched by equipment slot, a tier-0 donor isn't refused, and the gold price is
    taken from the result tier.
  - **The fix:** `sendOpenForge` lists receivers by upgrade classification only (`protocolgame.cpp`);
    `forgeTransferItemTier` refuses a tier-0 donor (normal transfer) and a receiver of another classification before
    touching anything, and charges the **donor** tier's regular gold price with the **result** tier's core price
    (`player.cpp`).
  - **Check** that this matches real Tibia (TibiaWiki) before keeping it; if real Tibia differs, follow real Tibia and
    write down why.
- **E3. The forge packets against the 15.11 client.** Compare every forge message Canary 3.6.1 writes (`sendOpenForge`,
  `sendForgeResult`, `sendForgeHistory`, `sendForgeError`, the dust and sliver balances) with what OTClient 4.1 reads and
  with the Standard Client: every count must match the entries written, and every field must have the size and order
  the client expects. A mismatch can make the client read garbage, which fits a heap-corruption crash. Fix every
  mismatch in the engine.
- **E4. The portable forge.** Find what the client's `openPortableForgeRequest()` sends and what Canary does with it
  today (no handler was found).
  - If real Tibia 15.11 has a portable forge, give the server a proper handler (its real conditions, a clean refusal
    otherwise).
  - If it doesn't, the server refuses the request cleanly (no crash, no disconnect) and our client's button goes (Lua).
- **E5. Anything else the crash or the audit proves is the engine's fault**, the same way: a diff, a PATCHES row, a test.
  Anything outside the forge still needs my OK (🛑).
- **Build, test, install** as `deploy/WHEEL-ENGINE-PLAN.md` sections 3 and 6 say:
  - `build-canary.ps1` must apply every diff, the wheel's included;
  - run Canary's own forge integration tests (`tests/integration/game/forge_it.cpp`, upstream has the cases for E1 and
    E2) if the test build works on this PC, plus our own server-side tests;
  - the storage check, the wheel suite and a short soak test;
  - then install into `server\canary.exe` (tell me before restarting the server: I may be playing).
- **The VPS:** these diffs join the planned Linux build (tracker row "Our own Canary build on the VPS").

## The job

### 1. Find the cause
- **Reproduce it in your own test build** (`build-ltc.ps1 -Out <full path>\deploy\out\forge -SettingsName
  lunarisclient-forge`) with a test account from `setup/`. Give a test character (Bot Tester 9 or similar) forge items,
  dust, slivers, cores and gold through a test script, and put everything back after (the wheel suite's
  `deploy/ltc/feasibility/wheel-run.ps1` shows how DB rows are copied and restored).
- **Keep a trace that survives a crash:** a test-only mod that logs every forge call and packet to its own file and
  flushes each line. The client's own log is lost when it crashes.
- **Compare with the Standard Client** (CipSoft 15.11, `client\bin\client.exe`) doing the same steps on our server:
  if it works there, the server's data is right and the fault is in OTClient (or in how it reads 3.6.1's packets).
- **A crash dump if needed:** 🛑 Windows' LocalDumps is a system setting and Sysinternals ProcDump is a download. Ask me
  first with the source, files and size.
- **Check OTClient's main branch** after 4.1 for forge or HTML-UI crash fixes (`deploy/upstream/otclient-4.1-to-main.md`
  stops at 396f0b39; look past it). Lua fixes can join `deploy/ltc/upstream/`; a fix that needs a newer exe is a
  download (🛑).

### 2. Fix it the right way
- **Client Lua:** our own fix diff (`make-fix.ps1 -Start -Name <fix> -Files ...`, see memory otclient-ltc), never a
  path that can call the crashing code. If the portable forge isn't real or isn't supported, take the button out
  cleanly (the window still opens from the forges in town).
- **Server Lua or datapack** where the server is at fault; **engine C++** as the approved list above says (E1-E5).
- Record every change in `deploy/PATCHES.md`.

### 3. Make the forge perfect
Check every rule against real Tibia (TibiaWiki's Exaltation Forge pages, via the API or firecrawl):
- fusion and convergence fusion; transfer and convergence transfer (classification, tiers, the donor's tier, #4120);
- success rates, bonus outcomes and tier-loss protection; costs in gold, dust and cores per class and tier;
- the conversions: dust to slivers, slivers to cores, raising the dust limit (100 to its cap);
- the history pages; exalted cores; dust and sliver drops from influenced and fiendish creatures;
- where players open the forge in our world.

Test every case end to end in our client, with the Standard Client as the reference:
- normal cases;
- not enough gold, dust or cores; no matching item; max tier; a full backpack; a capped dust limit;
- the same item used twice (#4010); leaving or logging out mid-window; a history with 0, 1 and many pages;
- the phone layout on the Android emulator by touch (`deploy/ltc/feasibility/phone.ps1`, memory otclient-ltc).

Every text must be clear and player friendly (memory ingame-text-style), and every number must be the server's real
number.

### 4. A forge suite that stays
Like the wheel suite (client timeline + server helper, `wheel-run.ps1`):
- it clicks every tab and button and does every action;
- it checks the results against the server and the database;
- it checks the layout at 1280x800, 1020x644 and the phone layout;
- it takes pictures and puts every row back.

Add a forge step to the feasibility run that does at least one real action.

## Read first
- The tracker `deploy/LAUNCH-PLAN.md`: D31, D32, D44, D54, D55, D59, D60, the Phase 4 rows (the forge finding), the
  upstream sync row, the row "Our own Canary build on the VPS".
- `deploy/CLIENT-PLAN.md`, `deploy/PATCHES.md` (section "Lunaris Client"), `deploy/WHEEL-ENGINE-PLAN.md` (how we
  build and install our Canary), `deploy/upstream/canary-v3.6.1-to-main.md` and `otclient-4.1-to-main.md`.
- Memory notes: otclient-ltc, client-naming, canary-engine-pitfalls, quest-bot-testing, ingame-text-style,
  use-existing-resources, offer-ways-not-limits.

## Hard rules (as always)

- **Limits:** no client C++; engine C++ for the forge as listed above (D60) and for the wheel (D54), anything else only
  with my OK; no 15.13+ packets; no .otbm edits.
- **🛑 Before downloading anything,** tell me the source, files and size. Keep binaries out of git unless I agree.
- **Accounts:** use the test accounts in `setup/`, and never print passwords (nor list process command lines that hold
  them). Don't use my own characters for tests.
- **Server tests:**
  - Bot tests one per `deploy/tests/run.ps1` call.
  - Never pipe or redirect `run.ps1` or `login-shot.ps1` (use Start-Process with output files: cutting their output
    skips their clean-up).
  - Never start a `run.ps1` while a suite runs.
- **Processes:**
  - Pick our canary.exe by path (`server\canary.exe`; the other canary.exe on this PC is my own project: leave it
    alone).
  - I may be playing on the local server: tell me before restarting it.
- **Builds:**
  - Rebuild my copy `deploy\out\LunarisClient` only when no client of it is running.
  - Build your test client into your own folder.
  - Commit before a release build: the version label gets a "+" when `deploy/ltc` has uncommitted changes.
- **Other chats:** another chat may be working (the website and launch kit chats). Message them before rebuilding
  `deploy/out` or `website/files`, and when you change files they own. The launch kit's
  `deploy/marketing/check-facts.php` reads the Downloads page's card texts.
- **Commits:** `git commit --only -F` with a BOM-less UTF-8 message file, staging only your own files.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.
- **Our own code only:** nothing of vBot's, RubinOT's or OTClient's proprietary wheel; no CipSoft art; no "Tibia" in our
  names.

## At the end

- **Rebuild my copy and the downloads:** the Windows zip and both APKs, with the Android version code +1 (it is 4 now;
  read it from the APK as `deploy/tests/p4_android_apk.ps1` does). Copy them to `website/files`, then run the APK and
  Downloads page tests.
- **Tests that must pass:** your forge suite, the feasibility run, the wheel suite (it shares the client and the
  engine), the APK test and the Downloads page test.
- **If the engine changed:** our `canary.exe` is in place (the official one kept), every diff is committed, and the VPS
  build row lists the new diffs.
- **Update** the tracker (the forge finding, Phase 4, D60, any new decision), PATCHES, CLIENT-PLAN,
  `deploy/WHEEL-ENGINE-PLAN.md` (or a forge section beside it) and memory.
- **Give me a short plain summary:** what was wrong, what is fixed, what is tested, what is blocked, and my decisions
  still waiting.
