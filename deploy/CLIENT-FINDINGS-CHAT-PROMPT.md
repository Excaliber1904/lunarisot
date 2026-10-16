# Prompt: client chat 4 (the Lunaris Client's open findings: Remember Me's last gaps, two windows' settings, the forge's fusion rows, lost clicks, layout checks)

Written 2026-10-14 by client chat 3 when the owner closed it (D103: every finished task names its follow-up chats).
It gathers the Lunaris Client findings that client chat 3 and the Astra 04 verify chats (rounds 2 and 3) left open in
the tracker. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max**. Part A changes Remember Me's tokens (accounts: the Critical class, with an
  adversarial review), and part C probably needs a small C++ change in OTClient's layout code (D65). Parts B, D and E
  are plan-driven; extra would do for them, but one chat at max is simpler than switching. Fable 5.1 is not needed.
- **Order:** after **playtest chat B** (`deploy/playtest-fixes/B-CLIENT-HELPER-REWARD-WALL.md`), which works in the
  same client (the Helper, the Reward Wall, NPC keywords, the downloads, D104). Side by side only if B agrees by
  message: this chat then stays out of B's files (`game_lunaris_helpers`, the Reward Wall's diff, the NPC keyword diff,
  the downloads and `build-bundle.ps1`), and only one of the two rebuilds the owner's copy, the other after it.
  Before the beta (Sat 14 Nov).
- **Owner:** one round of two questions at the start (about 2 minutes); at the end, a short list of things to try.
- **Estimated work:** about 14-20 h (A 4-6 h with its review, B 3-4 h, C 3-5 h, D 2-3 h, E 2-3 h, the final suites
  and records 2 h).

**To start the chat, paste this** (Opus 5.5, max effort; stay for the first two questions):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/CLIENT-FINDINGS-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages to the other chats, the reading list, my two questions), then do parts A to E in order and the final suites. Check each finding against today's code first, prove each bug with a test that fails on the old code, commit each fix with its test before the next, never build into deploy\out, and talk to the other chats before you use a server, a bot or the login server. Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 server, client 15.11. **The Lunaris
Client is our one client** (D104: OTClient 4.1 with our modules, our own exe with the C++ fixes c1-c13, our updater and
installer; memory `client-naming`, `otclient-ltc`); CipSoft's Standard Client is a reference for features and looks
only: no tests or fixes for problems only it has. Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for this project:
stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat are in `CLAUDE.md`: read it
first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option first, plain words.

**Where the client stands.** Client chat 3 (`deploy/CLIENT-BETA-CHAT-PROMPT.md`, report `deploy/CLIENT-DEEP-DIVE.md`
part E) made two windows share Remember Me's device safely (6602c3ac, L43), stopped redirects (c12, D90), fixed the
forge's descriptions (L50) and the minimap after an update. The Astra 04 verify chats (rounds 2 and 3) hardened the
tokens further (D94's 24-hour mark; A-13 a2fbeaf7, A-14 e41fe9f4; `twowin-run.ps1` 150/150). The owner's copy is
`deploy\out\LunarisClient` (build "2026-10-08 e41fe9f4" when this was written; check `init.lua`). This chat takes
what they left for a client chat.

## At the start

1. Title your session "LunarisOT client chat 4: open client findings". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `deploy/ltc/fixes/login-tokens.diff` (Remember Me), `deploy/ltc/client/modules/client_lunaris_screen/`
     (the login screen's hint), the settings saving (part B: wherever `config.otml`, `settings/clientoptions.json` and
     `controls/` are written), `deploy/ltc/fixes/forge-window.diff` and maybe one new `deploy/ltc/cxx/c14-*.diff`
     (part C), `deploy/ltc/feasibility/` (twowin, deep, forge and the new layout tests), your rows in PATCHES,
     LAUNCH-PLAN and LESSONS;
   - **uses:** the login server on 8088 (never restart it), server 1 or 2 for the in-game suites by agreement, Bot
     Tester 7 and the throwaway accounts the runners make (120 `@keys`, 122 `@twowin`), never my account or a player's;
     client windows with real input (they take the focus: say when).

   Message: playtest chat B (the order above); any chat with uncommitted files in `deploy/ltc` (`git status`); the
   chats on the servers you will use.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L26-L31 (the client), L33-L36 (Remember Me and the login
     server), L38, L43 (two windows), L44 (addresses), L50 (layout checks), L58 (never build into `deploy\out`), L68
     (the livestream);
   - memory `otclient-ltc` (the build, `make-fix.ps1`, `make-cxx-fix.ps1`, `build-otc.ps1`, real input, the HTML
     engine's traps, the offline probe), `tibiaot-project-basics`, `outside-ai-review` (race tests), `no-implicit-downloads`;
   - `deploy/reviews/astra/04-login-verdicts-r2.md` and `-r3.md` (A-11, A-13, A-14, B-10 and the items below);
   - the tracker rows below, each in full.
4. **🛑 Questions for me** (one round):
   - **Two windows' settings (part B):** today the window closed last writes all its settings over the other's
     changes. Recommended: each window, when it saves, reads the file fresh and writes back only the settings it
     changed (as Remember Me's device file does since L43). Or keep "last closed wins"?
   - **The fusion rows (part C):** if no Lua or stylesheet way fixes them, one small C++ change to our exe (c14, D65)?
     (Recommended: yes; the forge is a paid system players use daily.)

**Traps:**
- Never build into `deploy\out` (L58): every test build goes to your own scratch folder with its own `-SettingsName`;
  only the final step rebuilds the owner's copy (test channel; a stable build needs `-ReleaseList`, e2aed566).
- Never touch my settings folder (`%APPDATA%\lunarisot\lunarisclient`) or my account.
- A copy whose `init.lua` you changed fails deep-run login's Repair Files check (its signed baseline lists the
  original): deep-run needs a build with its own settings name and its own baseline (memory `otclient-ltc`).
- Canary's log is read from a byte mark taken at a test's start.

## Part A: Remember Me's last gaps (the Critical class)

Check each against today's `login-tokens.diff` first (A-13 and A-14 changed this code): say what is still true.

1. **Round 2's (3):** since A-11, codes 2003, 2004, 2005 and the world-name refusals mean the token login replaced
   nothing, but `keepDeviceToken` clears the sent mark only after 30, 31 and 33, so the player must type the password.
   Clear it after those too; never after 2002 (its commit is unknown).
2. **Round 3's (8):** a window that could not write its new token down (another program held the device file) keeps
   the old token there, marked; the next sign-in in any window forgets it and so ends the first window's game login
   (B-10). That window could write its new token again while it is open.
3. **Client chat 3's "a forget that doesn't get through is never sent again"** (Phase 4): a failed forget leaves a
   token valid on the server for 30 days while this computer forgot it. Keep such tokens in `lunaris-device.json` and
   send their forget again at the next start (check what A-14's "busy" path already covers).
4. **Round 3's (5)** (cosmetic, same code): "Remembered on this device" beside an unticked box while the password is
   asked for (`syncRemembered`, `screen.lua`).
5. **Round 3's (6):** `keepDeviceToken`'s branch for a token sign-in without Remember Me can't be reached since A-13:
   a test that reaches it (a twowin action calling `EnterGame.tryHttpLogin` with `G.loginToken` and no
   `G.rememberDevice`), or remove the branch with proof that nothing reaches it.
6. Round 3's (11) (devices nobody holds) is accepted: leave it unless a fix falls out of 1-3.

Each fix: a `twowin-run.ps1` step (or a standalone LuaJIT test) that fails on the build before and passes after; a
race where a second process holds `lunaris-device.json`; the whole twowin suite and deep-run login green against 8088;
an **adversarial review** (CLAUDE.md section 5) before each commit.

## Part B: two windows' other settings (the answer to my first question)

The tracker's "with two Lunaris Client windows open, the one closed last keeps its settings": `config.otml` (options,
the Helper's settings and presets, hotkeys, wheel presets, console tabs, window places, the remembered e-mail),
`settings/clientoptions.json` (action bars) and the presets in `controls/` are read once at a window's start and
written at its exit. Build what I chose, with a two-window test (real input: change a setting in each window, close
both, start one: both changes are there) that fails on the build before. Mind OTClient's own config manager
(`configmanager.cpp`) and every module that saves.

## Part C: the forge's fusion rows laid out before their styles (low-medium)

The tracker's row has the evidence: now and then the success and tier-loss rows are laid out once before the
stylesheet reaches their parts, and their texts stay over each other (`UILayoutFlexbox`, `uilayoutflexbox.cpp`
653-655 takes an auto item's base size from its current width; Lua's `updateLayout` does not rerun the HTML flex
pass). Reproduce it offline first (memory `otclient-ltc`: a scratch build, a test mod, no login, `g_app.setMaxFps(8)`,
after the suite's `r4_layout` sequence). Try a stylesheet or Lua fix before C++; if C++ is needed (my answer), one
small diff with `make-cxx-fix.ps1`, a PATCHES row and a rollback. Proof: the offline probe and the forge suite's
`r4_layout` at 2560 x 1400 over many runs: the old exe shows the overlap, the new one never does.

## Part D: clicks on the character list that are lost now and then

The tracker's "a click on the character list's Latest News card is lost now and then" (3 of 9 deep-run login runs at
1280 x 800 on 2026-10-07; its "seen again" on the "Get VIP" link) and round 2's (6). Find the cause with real input
and many runs (log which widget each click reaches and what changed the layout between the move and the click); fix
it, or write what you learned into the row. If the cause is the test's timing, fix the test; if it is the client, a
player loses those clicks too.

## Part E: layout checks outside the forge (lesson L50's sweep)

- The tracker's "hover texts written into fixed boxes outside the forge are not measured": imbuing (both designs),
  prey and the console (the Helper's box is playtest chat B's: ask it). The method: set every text the code can make
  through the module's own code, then measure the words' widget against the box (`forge_suite.lua`
  `checkDescription`, `rewardwall_test.lua`).
- The tracker's "text in two kinds of HTML boxes can sit past its box": the soul seal list's long creature names
  (`game_taskboard/template/html/modal_soulseal.html`) and the padded buttons with a set width
  (`game_blessing/blessing.html` `#historyButton`, `game_taskboard` `.diffBtn`).
- Each overflow found is fixed with a check that fails on the build before.

## Not in this chat (they stay recorded)

- Websockets would still follow redirects: latent, for the chat that first opens a websocket.
- The Android APK lacks our exe's C++ fixes: Android is paused (D66).

## The end

- **The final suites** on the final exe (as client chat 3 ran them): keys-run at 1280 x 800 and 2560 x 1400 on an exact
  copy of the owner's copy; deep-run login, cancel, game and minimap at 1280 x 800 and 1020 x 644 (a build with its
  own baseline); window-run, update-run, reports-run, rsa-test, options-game-run, twowin-run; the Helper, wheel and
  forge suites on a server by agreement (with a session mark planted before each); Canary's log after each server test.
- **The owner's copy** rebuilt (agreed with chat B), its zip on the Downloads page (`p4_downloads_page.php`), and the
  wheel, forge and helper2 test builds rebuilt; tell the chats that use them.
- **The records:** each fixed row marked where it is (struck, "fixed by client chat 4 in <commit>, test <name>,
  <date>"); new findings with owner and severity; PATCHES rows; a lesson where something nearly broke; a decision row
  for my answers (the number right before you stage, `tools\php\php.exe tools\records-check.php` before and after);
  memory `otclient-ltc`; the session-log row; your board row to "Finished". Stage only your lines in shared files
  (`tools\php\php.exe tools\git-stage-rows.php`), commit messages from a file.
- **The next chats** (D103): name every follow-up chat with its model, effort, prompt file and kickoff.
- A short plain summary for me: what was wrong, what changed, what to try.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (7): client crash: `UIAnchorLayout::updateWidget` recursion (helper2 dumps).
- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (9): OTClient's Smart-Click/Classic loot pick-up is a no-op.
- `Findings: left for later from the wheel review (2026-10-04)` (1): a save's answer after a 1.1 s+ round trip can come from an older wheel message.
- `Findings: left for later from the wheel review (2026-10-04)` (16): the Helper's auto-skinning missed a one-hit kill.
- `Findings: the client launch research (2026-10-04, `deploy/CLIENT-LAUNCH-RESEARCH.md`)` (12): `game_shop/serverSIDE` and `otclientrc.lua` still ship in the client.
- `Findings: the client launch research (2026-10-04, `deploy/CLIENT-LAUNCH-RESEARCH.md`)` (16): "Move to Obtain Containers" is a no-op.
- `Findings: the client launch research (2026-10-04, `deploy/CLIENT-LAUNCH-RESEARCH.md`)` (17): the wheel suite was kicked by the 25 packets/s limit (cause not analysed).
- `Findings (the release build chat, 2026-10-08: its adversarial review and its runs)` (4): the client's minimap is drawn from `server\`'s working copy, not the commit (Low).
- `Findings (the release build chat, 2026-10-08: its adversarial review and its runs)` (11): `make-installer.ps1`'s default `-Client` path is one no build makes (Low).
- `Findings (the second quality backlog chat, 2026-10-15)` (13): the resting helmets may show 0 time in the Lunaris Client (Low).
- `Findings (P0-G2 Upper Roshamuul, quest lane 1, 2026-10-08 to 2026-10-14)` (133): the client's minimap paints the cave right only from its next build (Low).
- `Findings (engine chat M, 2026-10-14)` (199): the client shows the "Error" box twice for an untradeable offer (Low).
