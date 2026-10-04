# Prompt for the Exaltation Forge and engine chat (Phase 4 follow-up)

Written 2026-10-03 in the wheel chat for the owner to paste into a new chat (Opus 5.5, **max effort**; see "How to run
this chat"). Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat makes the **Exaltation Forge** perfect
before launch and applies the **engine fixes our server needs**: our Lunaris Client (branded OTClient Redemption 4.1 for
PC and Android, "our official client", **recommended** on the Downloads page since D59) and our server (Canary v3.6.1,
protocol 15.11, our own engine build).

My words:
- "while i was testing out the exhaltation forge, it crashed my game ... that is another system that must be perfect
  before launch";
- "if c++ engine changes are required post it in the prompt clearly with what needs to be done. we need our engine
  working properly";
- "the idea is to apply necessary engine fixes to make sure we are optimized and without conflicting code that will
  cause crashes like this".

Quality over speed: one commit per change, every change tested, nothing called done until seen working. At every 🛑 ask
me with AskUserQuestion: recommended option first, in plain words.

**Your map is `deploy/FORGE-ENGINE-AUDIT.md`:** a read-only multi-agent audit run in the wheel chat (2026-10-03). It
decoded the crash, compared every forge message between server and client, judged every upstream Canary engine commit
since v3.6.1 and checked our 35 engine diffs for conflicts. Each item has what is wrong, the fix, the files, the source,
its conflicts and its test. It is verified, but **confirm each item in the code before you change it**, and say so when
something turns out different.

## The crash (solved in the audit; confirm it)

- **What happened:** my copy crashed at 20:42:50 with heap corruption (0xc0000374). Windows kept a full dump
  (`%LOCALAPPDATA%\CrashDumps\LunarisClient.exe.14096.dmp`), and the audit read it with OTClient 4.1's matching release
  symbols (`otclient\4.1\otclient-windows-solution-opengl.zip`, `otclient_gl_x64.pdb`).
- **The cause:** I play with **Left Smart-Click** on. Clicking an item picture in the forge window made the client call
  `g_game.move` with no position (an item in a window has no map position). The C++ binder threw, and OTClient 4.1's
  `luaCppFunctionCallback` calls `lua_error` inside its catch block, which corrupts the heap on Windows. No forge request
  was ever sent, and the server is not at fault.
- **Wider lesson:** any Lua call into C++ that throws can crash the Windows client this way. The C++ can't change
  (no client C++), so the fix is Lua that never passes nil or bad values to C++ on a click path (C1).
- **First, ask me** which item I clicked and confirm Left Smart-Click is on (`config.otml`), then reproduce the crash in
  your test build before fixing it.

## The work list (details in `deploy/FORGE-ENGINE-AUDIT.md`)

**Client Lua** (fix diffs with `make-fix.ps1`, never client C++):

| Id | Priority | What |
|---|---|---|
| C1 | must | The crash: guard `UIItem:onMouseRelease` and every `g_game.move(x, x:getPosition(), 1)` against a nil position (uiitem.lua, gameinterface.lua); sweep the shipped modules for other C++ calls on click paths fed a value that can be nil |
| C2 | must | 13 class-4 forge prices are above 2^31 and reach the Windows client's Lua as 32-bit values (8 become 0, so the button does nothing). 🛑 **My decision:** recommended, the server sends the exact price table to our client through an extended opcode, and the Standard Client keeps 0x86 as it is; the alternative caps the prices, which departs from real Tibia |
| C3 | must | The forge's Lua rules that block or mislead players (the client half of E4 and E5), and error handling |
| C4 | should | Display fixes: history paging, the result window, price lookup, a window leak |

**Engine C++** (approved, D60): each item is one diff in `deploy/canary/fixes/` with a PATCHES row ("Our own engine
build") and a test. Upstream ports are `00-upstream-NNNN.diff`; our own are named to sort after `d01`, for example
`e01-...`.

| Id | Priority | What |
|---|---|---|
| E1 | must | Canary #4010 (`bd6217f3`): **a normal fusion destroys one item and leaves an empty Exaltation Chest** (both lookups find the same copy). This is item loss, not an item-saving exploit as first thought |
| E2 | must | Canary #4120 (`7ef12bc6`), **player.cpp hunks only**: transfer requires the same classification and costs the **donor** tier's gold. Leave out its protocolgame.cpp hunk so normal transfer keeps the same-slot rule. 🛑 Confirm on TibiaWiki; if normal transfer is cross-slot there, take the full patch |
| E4 | must | **No forge session:** forge actions are accepted from anywhere. Add a forge-open state set by `player:openForge` and cleared on close and logout; refuse fusion, transfer and conversion unless it is open and the player is within 3 squares. The client's "portable forge" button sends 0xED, which is Canary's resource-balance request, so it can never open a forge: hide it in the client (C3) |
| E5 | must | **The server trusts the client:** the roll happens before validation, so some outcomes skip the cost checks (resending can get a free success), and nothing checks pairing (convergence on class 1-3 for 0 gold, any tier-0 item fuses). Validate everything first, then roll |
| E7 | must | Canary #4143 (`27226a63`): failed logins write the stored password hash to the log (security) |
| E8 | must | Canary #4058 (`593de82e`): paralysed players lose all speech (spells, chat, NPC talk) during the walk delay |
| E6 | should | Canary #4030's **zone part only** (`9365c1c4`): zone caches store creatures twice, and erasing expired entries **corrupts the heap on Windows builds** (Soul War's Ebb and Flow). The Linux VPS doesn't corrupt but leaks. It is a must while any Windows server serves players |
| E3 | should | Forge message values: the history time, 0x87 counts, zero balances |
| E9 | should | Conversions take the resources first and drop the output on the floor when there's no room |
| E10 | should | Fusion results reported wrong (the two-tier bonus on class 4, convergence history rows) |
| E11 | should | Forge data resent after every item added; 0xED has no throttle of its own (performance) |
| E12 | should | Canary #4133's C++ half (`04b83b51`): two hidden healing combats and sounds on every health combat (performance) |
| E13 | should | `writeToOutputBuffer` copies the whole 65,500-byte message on every send (performance) |
| E14 | could | Small packet values: resource type 0x56, Cyclopedia transcendence (make it after `b16`, which edits the same function) |
| E15 | could | Forge hardening for rare paths: dust maths, the Store inbox, the history text |

**Conflicts:** the audit found none with our 35 diffs. Notes: E2 needs E1 first (name order does it). E5 and E10 edit
the same functions as E1 and E2, so make them on the built tree after both. E14 goes after `b16`.

**Left for later** (audit's reasons; add them to the tracker as findings, don't do them now):
- Canary's performance rewrite (#4009, #4023, #4030 and follow-ups): about 10,500 lines, a new threading model, and it
  conflicts with our diffs. It belongs to a proper Canary upgrade.
- The 15.13/15.25 protocol move: **never** apply #4021, or #3982's version line alone; `CLIENT_VERSION 1513` would lock
  out every 15.11 client.
- #4080, #4134, #4073 and #4098: shutdown-only, or only matter on top of #4030. #4072 and #4078: unreachable with our
  data. The config-gated ones, and the upstream watch list (#4126, #4142).
- Client C++ (`lua_error` inside a catch block, unchanged on OTClient main): needs an OTClient build. 🛑 That is my
  call, later; C1's Lua guards are the defence now.
- The wheel (Phase 4 is signed off for now, with room to improve): d01's supreme cooldown step, b10's last-gem rule.
- Forge history at scale (all rows loaded at login; a failed history save aborts the whole player save); forge results
  lose item attributes; another client crash from 2026-10-02 (helper2 dumps: `UIAnchorLayout::updateWidget` recursion).

## What exists

- **Client:** OTClient 4.1's own `modules/game_forge` (HTML/CSS interface engine + Lua; `game_forge.lua`,
  `game_forge_helpers.lua`, `game_forge.html`, `game_forge.css`), with our upstream fix
  `deploy/ltc/upstream/1818-forge-timers.diff`. Never open `modules/game_wheel` from OTClient (proprietary licence).
- **Server:** Canary v3.6.1 in `server/src`: the forge in `player.cpp`, `game.cpp`, `protocolgame.cpp`,
  `player_forge_history.cpp`; prices in `item_tiers.lua`; settings in `server/config.lua` 159-184.
- **Our engine build** (`deploy/WHEEL-ENGINE-PLAN.md` sections 0-3 and 6): `server/src` stays v3.6.1; diffs in
  `deploy/canary/fixes/` made with `deploy/canary/make-fix.ps1`; `deploy/canary/build-canary.ps1` builds in
  `deploy\out\canary-build`; the exe goes into `server\canary.exe` after its tests (the official one is kept as
  `server\canary-official-3.6.1.exe`, and `deploy\canary\use-official.ps1` puts it back).
- **Tests today:** the feasibility run's forge step only checks that the window opens. No tab, action or history was ever
  clicked.

## The job

1. **Reproduce the crash** in your own test build (`build-ltc.ps1 -Out <full path>\deploy\out\forge -SettingsName
   lunarisclient-forge`) with a test account from `setup/`, Left Smart-Click on. Then fix C1 and prove it: the same
   clicks, no crash, in both control modes.
2. **The client fixes C1-C4**, and **the engine fixes E1-E15** in priority order. Each engine fix gets its test:
   Canary's own `tests/integration/game/forge_it.cpp` cases if the test build works on this PC, plus our server-side
   tests (attack tests for E4 and E5: crafted 0xBF messages from a test client, refused).
3. **Make the forge perfect against real Tibia** (TibiaWiki, via the API or firecrawl): fusion and convergence fusion,
   transfer and convergence transfer, success rates and bonus outcomes, tier-loss protection, costs per class and tier,
   the conversions, the dust limit, history, exalted cores, the dust and slivers from influenced and fiendish creatures,
   and where players open the forge in our world.
4. **A forge suite that stays,** like the wheel suite (client timeline + server helper, `wheel-run.ps1`):
   - it clicks every tab and item and does every action, in both control modes;
   - it checks the results against the server and the database;
   - it checks the layout at 1280x800, 1020x644 and the phone layout;
   - it puts every row back.
   Add a feasibility step that clicks a forge item and does one real action. Test the phone by touch too
   (`deploy/ltc/feasibility/phone.ps1`).
5. **Build, test, install the engine** (WHEEL-ENGINE-PLAN sections 3 and 6):
   - `build-canary.ps1` must apply every diff, the wheel's included;
   - then the storage check, the wheel suite, the Helper suite, the feasibility run and a soak test;
   - then install into `server\canary.exe` (tell me before restarting the server: I may be playing).
   The diffs also join the planned Linux build (tracker row "Our own Canary build on the VPS").

## How to run this chat

Max effort fits: the hard search is done and verified, and what's left is careful, sequential work: one engine build,
one server and one suite at a time. If I turn on **ultracode**, use workflows only for read-only work:
- an adversarial review of each finished diff;
- the real-Tibia rule check;
- a final conflict review across every diff.
Never run two builds, two server restarts or two test suites at once.

## Read first
- `deploy/FORGE-ENGINE-AUDIT.md` (the map), the tracker `deploy/LAUNCH-PLAN.md` (D31, D32, D44, D54, D55, D59, D60, the
  Phase 4 rows and the forge finding, the upstream sync row, "Our own Canary build on the VPS"),
  `deploy/WHEEL-ENGINE-PLAN.md`, `deploy/PATCHES.md` ("Our own engine build" and "Lunaris Client"),
  `deploy/upstream/canary-v3.6.1-to-main.md`, `deploy/CLIENT-PLAN.md`.
- Memory notes: otclient-ltc, canary-engine-pitfalls, client-naming, quest-bot-testing, ingame-text-style,
  use-existing-resources, offer-ways-not-limits.

## Hard rules (as always)

- **Limits:** no client C++. Engine C++: the work list above (D60), the wheel's (D54), and anything else only with my
  OK. No 15.13+ packets, no .otbm edits.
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
- **Other chats may be working:** the website chats, the launch kit chat and the website background chat. Message them
  before rebuilding `deploy/out` or `website/files`, and when you change files they own. The launch kit's
  `deploy/marketing/check-facts.php` reads the Downloads page's card texts.
- **Commits:** `git commit --only -F` with a BOM-less UTF-8 message file, staging only your own files.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.
- **Our own code only:** nothing of vBot's, RubinOT's or OTClient's proprietary wheel; no CipSoft art; no "Tibia" in our
  names.

## At the end

- **Rebuild my copy and the downloads:** the Windows zip and both APKs, with the Android version code +1 (it is 4 now;
  read it from the APK as `deploy/tests/p4_android_apk.ps1` does). Copy them to `website/files`, then run the APK and
  Downloads page tests.
- **Tests that must pass:** your forge suite, the feasibility run, the wheel suite, the Helper suite, the APK test and
  the Downloads page test; the engine's own checks and the soak test.
- **If the engine changed:** our `canary.exe` is in place (the official one kept), every diff is committed, and the VPS
  build row lists the new diffs.
- **Update** the tracker (the forge finding, D60, the left-for-later findings, any new decision), PATCHES, CLIENT-PLAN,
  `deploy/WHEEL-ENGINE-PLAN.md` (or a forge and engine section beside it), `deploy/FORGE-ENGINE-AUDIT.md` (what each item
  became) and memory.
- **Give me a short plain summary:** what was wrong, what is fixed, what is tested, what is blocked, and my decisions
  still waiting.
