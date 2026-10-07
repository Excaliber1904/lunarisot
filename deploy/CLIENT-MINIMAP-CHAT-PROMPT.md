# Prompt: the client chat 2 (the real map on the minimap, the first login's order, the Latest News card, the window's 1 px)

Written 2026-10-06 by the client chat (the deep check, `deploy/CLIENT-DEEP-DIVE.md` part C) at the owner's request,
with the owner's answers to its three choices. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. The minimap is open research (how RubinOT shows it, what OTClient
  4.1 can already draw, our own map areas that CipSoft's map files don't have), plus one C++ change to our exe.
- **Order:** any time; it can run beside the quest chats. Client builds touch no server; the client's in-game tests
  and the first-login change need server 1 (agree times with the chats on it) and one change in the datapack's
  `login.lua` (a shared file: check who holds it first).
- **Owner:** needed at the start (one round of questions) and at the end (try the client: pictures and a short list).
- **Estimated work:** about 10-16 h (the minimap 5-8 h, the first login 1-2 h, the news card 1-2 h, the C++ round with
  its tests 2-3 h, records 1 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/CLIENT-MINIMAP-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and messages to the other chats, the reading list, my questions), then do parts A to G in order (F only if I asked for it). Find the cause before fixing, prove each bug with a test that fails on the old code, commit each fix with its test before the next, and talk to the other chats before using server 1.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 server, client 15.11, two clients:
the **Lunaris Client** (our official client, "Recommended": OTClient 4.1 with our modules, our own exe, our updater
and installer; memory `client-naming`, `otclient-ltc`) and CipSoft's **Standard Client** ("Classic Experience").
Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for this project: stability, accuracy, quality, player immersion
and Tibia identity. The rules for every chat are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me
with AskUserQuestion: recommended option first, plain words.

**What I decided (2026-10-06), after the client chat's deep check:**

1. **Minimap:** "it shows only your own mark ... make it draw the real map? yes like rubin ot". The minimap must show
   the real map the way RubinOT's client does, not a black square with my cross.
2. **First login:** "a new character gets the welcome window on top of Customise Character, both at once ... do
   welcome first". The welcome first; Customise Character after it.
3. **Latest News card** (on the character list, with many characters it stretches into a large empty space): I asked
   for the recommendation. The client chat recommends **filling it, not shrinking it**: the newest post with a short
   excerpt of its text, then older headlines as far as there is room, and a "More News" link at the foot; the right
   column keeps the same foot as the character list, so the screen stays symmetrical (memory
   `layout-readable-symmetrical`). Confirm this with me in the start questions.
4. **The four OTClient bugs** (`deploy/upstream/`): "yes we need to fix these". Three are already fixed in our client
   (`report-otclient-cancel-freeze.md` = c8, `report-otclient-close-channel.md` = `fixes/party-channel-close.diff`,
   `report-otclient-window-key-repeat.md` = `fixes/window-key-repeat.diff`). The fourth is not:
   `report-otclient-window-grows.md`, the window 1 px larger in width and height at every start. Fix it in our exe
   (this is my OK for that C++ change under D65), and in the same C++ round the latent `Protocol::connect` finding.
   Posting the texts on OTClient's GitHub is a separate question for me at the end: never post anything for me
   without my clear yes.

## At the start

1. Title your session "LunarisOT client chat 2: minimap and first login". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (files: `deploy/ltc/`, `deploy/ltc/cxx/`, the minimap and
   screen modules, `tibiaot_welcome.lua` and `login.lua` in both datapack copies; servers: server 1 for the in-game
   checks; bots: Bot Tester 7, the throwaway account 120 `@keys`). Message the busy chats whose area touches yours.
   **Check who holds `data/scripts/creaturescripts/player/login.lua`** (`git status`, `git log -3 --format=%h%x20%ar --
   <path>` for both copies, the board): another chat had uncommitted lines in it on 2026-10-06. If a chat holds it,
   agree the order with it before you touch the file. The S1 boss sprites chat adds objects to the 15.11 client assets
   that `build-ltc.ps1` copies into `data/things/1511`: tell it you will build clients and touch the minimap.
3. Read: `CLAUDE.md`; the index of `deploy/LESSONS.md` and L26-L30 (the last client chat's lessons: real input,
   whole key presses, click every control, the smallest window, guards that list what a format keeps); memory
   `otclient-ltc` (the build: `deploy/ltc/build-ltc.ps1`, Lua fixes with `make-fix.ps1`, C++ with `make-cxx-fix.ps1`
   and `build-otc.ps1`; real input; held keys; one HTTP queue; the game key every test client carries,
   `client-key-check.ps1`), `layout-readable-symmetrical`, `website-capitalization`, `ingame-text-style`,
   `map-and-content-tooling` (our custom maps, the OTBM tools, the client's map data), `quest-bot-testing`,
   `canary-engine-pitfalls`; `deploy/CLIENT-DEEP-DIVE.md` part C (findings 9, 14, 15, 16, 17, 19 are yours); the
   tracker's Phase 4 rows "Client chat (2026-10-05/06)" and the findings under it; `deploy/upstream/*.md`.
4. **🛑 Questions for me** (one round):
   - The Latest News card: the recommendation above (recommended), or keep it as it is, or end the right column
     earlier?
   - The minimap: show me two or three pictures of RubinOT's minimap you found (or describe them) and say what you
     will copy: the whole map visible from the start (recommended if that is what RubinOT does), or only what the
     character has seen; the colours; the zoom; the floors. Also ask whether our own areas (the custom maps) show on
     the minimap from the start like the real map, or only once seen (recommended: from the start, like the rest).
   - Optional, only if I want it now (part F): the sign-in that waits behind a cancelled one (finding below).

## Part A: the minimap shows the real map

**What we know** (a lead, not a diagnosis):

- The in-game minimap (`modules/game_minimap/minimap.lua`, OTClient's own; no fix of ours touches it) loads only its
  own `minimap.otmm` (tiles seen before), and in the deep check (`logs/deep-run/20261006-010726-game-1280x800`) it
  stayed black with only the player's cross, even around the temple where the character stood: the tiles the client
  sees did not show either. Find out why first (the seen-tiles path: `Minimap::updateTile`, the items' minimap colours
  from the 15.11 appearances, the module's setup), with evidence.
- **OTClient 4.1 can already draw the real map from CipSoft's files.** Our build ships the 15.11 client's static map
  files in `data/things/1511/` (185 `minimap-*.bmp.lzma`, and `satellite-*.bmp.lzma`). `src/client/satellitemap.cpp`
  reads them (`g_satelliteMap.loadDirectory` / `loadFloors`, bound to Lua), and `UIMinimap` draws them when
  `setUseStaticMinimap(true)` is set (`uiminimap.cpp` line ~43: `else if (m_useStaticMinimap &&
  g_satelliteMap.hasMinimapChunksForFloor(z)) g_satelliteMap.drawStaticMinimap(...)`). The Cyclopedia's map tab uses
  exactly this (`modules/game_cyclopedia/tab/map/map.lua`: `loadFloors`, `setUseStaticMinimap(true)`,
  `setSatelliteMode`). The in-game minimap never does.
- Things to solve: `g_satelliteMap` is one shared object and the Cyclopedia's map tab calls `g_satelliteMap.clear()`
  (it must not leave the in-game minimap empty); the static drawing is an `else`: it replaces the seen tiles instead of
  lying under them (our own areas and anything that differs from CipSoft's map would then be missing); memory and load
  time of the files (load the floors near the player, not all at start; measure); the player's cross, the marks
  (flags), the floor buttons, zoom, centre and the "full map" window must keep working.
- **Our own map areas:** the custom maps (`world/custom/*.otbm`, memory `map-and-content-tooling`) and any square we
  changed on the real map are not in CipSoft's files. Decide with evidence: draw seen tiles over the static map
  (likely a small C++ change in `UIMinimap::drawSelf`, or two widgets), or make our own minimap files for our areas
  from our OTBM with our tools (the client reads files by name and position: `minimap-<size>-<x>-<y>-<z>-<hash>`),
  or both. Ask me if the choice changes what players see.
- **RubinOT:** research how its minimap looks and behaves (its site, its client's pictures and videos, players'
  pictures). Read pages only; no downloads without my OK (memory `no-implicit-downloads`, `use-existing-resources`).
- **Tests** (real input, `deploy/ltc/feasibility/deep-run.ps1` and `deep_test/`): the minimap's picture around the
  Thais temple and at the depot is not black (sample its pixels: most of the widget shows map colours) and matches the
  real map there (a few known spots: water, a street, a wall); after walking or a teleport it follows; another floor
  (stairs); one of our custom areas; the Cyclopedia's map tab opened and closed, then the minimap still drawn; zoom in
  and out by its buttons and the mouse wheel; the full map window; a mark set and kept after a restart. Before the
  fix the "not black" check must fail (run it on a build without your change). Check 1020 x 644 and 1280 x 800, and
  measure the load time and memory before and after (`g_clock`, the process's memory).

## Part B: the welcome first, then Customise Character

- **Where it comes from (server side):** Canary's `data/scripts/creaturescripts/player/login.lua` (about line 12)
  calls `player:sendOutfitWindow()` at a character's first login (`getLastLoginSaved() == 0`); our
  `data/scripts/creaturescripts/player/tibiaot_welcome.lua` (`TibiaOTWelcome.window`, sent by an `addEvent` in its
  `onLogin`) opens the welcome a moment later, on top. Both files live in `server/` and `deploy/server-overrides/`
  (CLAUDE.md 3, L12: change both in one commit).
- **Wanted:** the welcome first; Customise Character opens when the player closes the welcome ("Let's go!", Escape,
  or Enter: its default buttons), once. "Rates" and "Help" open their text and must not lose the outfit window: decide
  (for example: the outfit window after the welcome's last button or after the text closes) and keep it simple. A
  staff character (no welcome) still gets the outfit window. A relog before closing the welcome must not leave the
  character without either (a player who logs out with the welcome open: does the outfit window still come next time?
  Decide with evidence of what Canary sends).
- `login.lua` is a shared hot path (CLAUDE.md 4): run the quest regression (or its login-related part) after the change,
  read the Canary log from the test's start, and keep upstream's structure with a `TibiaOT:` comment.
- **Tests:** a server test (a bot logs in a fresh character: the modal window comes first and no outfit window until
  the welcome's button; the bot's snapshot restored) and the client's deep check (`deep_game.lua` today logs a FINDING
  "a new character's first login opens two windows at once": turn it into a check: the welcome first, and Customise
  Character after "Let's go!", by real keys). Prove the old order with the same checks first.

## Part C: the Latest News card (as I confirmed at the start)

- The card is on the character list (`modules/client_lunaris_screen/`: `screen.lua` builds it from
  `client_bottommenu`'s entries, `newsEntry()`, `characters.otui`); with ten characters the list card is tall and the
  right column ends at the same foot, so the news card shows two lines over a large empty space
  (`logs/deep-run/20261005-230437-login-1280x800/l7-list-last.png`).
- Build the recommended version (or what I chose): the newest post's headline, date and a short excerpt (plain text,
  no HTML; cut cleanly at a word with "..."), then older headlines while they fit, each opening its page, and "More
  News" at the foot; with one post only, the excerpt grows to fill; the right column keeps its foot. The fonts and
  sizes of the screen's other cards; nothing cut mid-letter; at every layout step (1020 x 644, 1280 x 800, 2560 x
  1400; memory `layout-readable-symmetrical`).
- **Tests:** `deep_login.lua` (and `keys-run.ps1` where it fits): with one news post and with several (put test posts
  in the website's news for the run and remove them after, as `deploy/tests/p3_login_screen.php` does), with two and
  with ten characters: the card's text reaches its lower part (no empty band taller than a line or two), nothing
  outside the card, every link opens its page (recorded, as deep-run does). Pictures for me at the three sizes.

## Part D: the C++ round (our exe)

- **The window 1 px larger at every start** (`deploy/upstream/report-otclient-window-grows.md`): `startup.lua`
  restores the size, then the position; `WIN32Window::move` reads the size from `getClientRect()`, which takes
  Windows' exclusive right and bottom edges as inclusive. The one-line fix is in the report. Today deep-run's restart
  phase allows 1 px and logs a FINDING (`deep_test/deep_restart.lua`): make it an exact check, prove it fails on the
  old exe, passes on the new one (and after several restarts, and with the window maximized then restored).
- **`Protocol::connect` replaces its connection without closing the old one** (the tracker's Phase 4 finding, latent
  since c8): close the old connection first; test with `deep-run.ps1 -Part cancel` (no server) and the game part.
- One small diff per fix (`deploy/ltc/cxx/c9-...`, `c10-...`: `make-cxx-fix.ps1`), each with a PATCHES row, built by
  `build-otc.ps1` into a new exe; keep the old exe for a rollback. Then every client suite on the new exe:
  keys-run (1280 x 800, 2560 x 1400), deep-run login, cancel and game (1280 x 800 and 1020 x 644), update-run,
  reports-run, rsa-test, options-game-run, and the Helper, wheel and forge suites (`helper-run.ps1`, `wheel-run.ps1`,
  `forge-run.ps1`, server 1, agreed times). An adversarial review of both diffs before you commit (CLAUDE.md 5:
  engine and login changes).
- Mark the upstream reports' state in each report's header (fixed in our exe by which commit; still in OTClient's
  `main`?).

## Part E: the owner's copy

Rebuild my copy from the committed tree and release it on the test channel, as the last chat did:
`build-ltc.ps1 -Out C:\Users\svega\TibiaOT\deploy\out -Exe <the new exe>`, then `release-update.ps1 -Client
deploy\out\LunarisClient -Channel test -Baseline -Zip`, an exact copy with only its settings name changed for the
tests (never touch my own settings folder), keys-run on it, the zip and its `.sha256` into `website\files`, and
`deploy\tests\p4_downloads_page.php`. Rebuild the suite test builds (`deploy\out\wheel`, `forge`, `helper2`) from the
last commit and tell the chats that run them.

## Part F (only if I asked for it at the start)

- **A cancelled sign-in holds the client's HTTP queue** (the tracker's Phase 4 finding; `CLIENT-DEEP-DIVE.md` finding
  19): `g_http` runs one request at a time, so after Cancel on a sign-in that gets no answer, the next sign-in waits up
  to 60 s. Cancelling the request (`g_http.cancel`) would lose a Remember Me token the server may already have
  replaced. The options (cancel only a password sign-in without Remember Me; a 15 s limit for sign-ins; a second HTTP
  client for logins, C++) are in the finding: do the one I picked, with deep-run login's step 9 (a sign-in to the
  silent port) plus a retry that must get through.
- **`modules/game_wheel/wheel_view.lua` line ~814** `add(text, gem and nil or QUIET)` is always `QUIET` (the Quests
  finding (55), quest lane 2's L16 sweep): find what was meant, fix it, check the wheel window's text with the wheel
  suite, and mark finding (55)'s client line fixed where it is.

## Part G: the records

- `deploy/PATCHES.md`: a row per change (the minimap, the welcome order in both datapack copies, the news card, c9,
  c10, part F); `deploy/LAUNCH-PLAN.md`: my three decisions as D rows (take the next free numbers right before you
  stage, `tools\php\php.exe tools\records-check.php` before and after), the Phase 4 findings you fixed marked fixed
  where they are (struck through, "fixed by client chat 2 in <commit>, test <name>, <date>"), new findings with owner
  and severity, an Owner to-do (what to try, pictures), the session-log row; `deploy/LESSONS.md` for anything that went
  wrong or slowed you down; `deploy/CLIENT-DEEP-DIVE.md` (add a part D for this chat, or a short report of your own
  linked from it); memory `otclient-ltc` for what you learned about the minimap and the static map files.
- Stage only your lines in shared files (`tools\git-stage-rows.php`), the index empty before you stage, commit
  messages from a file, and check `$LASTEXITCODE` after every native command in a line that stages or commits (L19).
- At the end: your board row to "Finished", tell the chats whose findings you fixed, and give me a short plain
  summary: what was wrong, what changed (pictures of the minimap, the first login and the news card), how to get the
  new client, and the question about posting the OTClient texts on GitHub.
