# Prompt: the client chat (typing does not work on the login screen, then a full client check)

Written 2026-10-05 by the P0-E2 chat at the owner's request: "i cant input anything in the client login info. i just
cant type. nothing shows up. we need to analyze this problem and fix it and do a deep dive of client to make sure
everything is working properly." Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. An unexplained input bug in our own client (Lua UI, our C++ exe,
  Windows input), then a client-wide check: diagnosis first, open-ended.
- **Order: now, high priority.** The owner cannot sign in, so every owner playtest and Standard-Client-free check
  waits on it. It can run beside the quest chats: client builds touch no server. The client's tests log in to server
  1: agree times with the chats using it.
- **Owner:** needed at the start (what exactly happens on the PC) and to try each fix (the owner types; you never
  type the owner's own password, you use the test accounts).
- **Estimated work:** about 3-6 h for the login bug (more if it is in the C++ exe), 6-10 h for the full check.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/CLIENT-LOGIN-INPUT-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents and messages to the other chats, the reading list, my questions), then do parts A to D in order. Find the cause before fixing, every fix tested and committed before the next, and talk to the other chats before using server 1.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 server, client 15.11, two clients:
the **Lunaris Client** (our official client, "Recommended": OTClient 4.1 with our modules, our own exe, our updater
and installer; memory `client-naming`, `otclient-ltc`) and CipSoft's **Standard Client** ("Classic Experience").
Launch Sat 12 Dec 2026, beta Sat 14 Nov. My words for this project: stability, accuracy, quality, player immersion
and Tibia identity. At every 🛑 ask me with AskUserQuestion: recommended option first, plain words.

**The problem, as I reported it (2026-10-05):** "i cant input anything in the client login info. i just cant type.
nothing shows up." I cannot sign in, so it blocks everything I do in the game.

**What the P0-E2 chat saw while writing this (a lead, not a diagnosis):** the Lunaris Client's login screen was
rebuilt on 2026-10-04 in LunarisOT's own look (owner D68; commits c5e24bd5 "the login screen in LunarisOT's own look",
1997ad69 the character list, c9fe8ecc "the suites sign in through the new screens"), the same day as our own exe
(27a49fe0, C1-C6), the update check apart from OpenSSL (c69e2183), the Options window (1ab5803d) and "English only, no
language window" (b8ca2b3c). The screen is `deploy/ltc/client/modules/client_lunaris_screen/` (`screen.otui`: the
fields `emailField` and `passwordField` with the style `LunarisUiFieldS`; `screen.lua`: focus around line 691, the
keys around line 950, and the copy into `client_entergame`'s hidden `accountNameTextEdit` / `accountPasswordTextEdit`
around lines 636-650); the launch screen and its steps are `modules/client_launch/` (`launch.lua`, `ui.lua`,
`ui_steps.lua`). **Every automated client test (the wheel, forge and Helper suites, `login-run.ps1`) signs in by
script, never by typing**, so nothing would have caught keys that never reach a field. Possible causes to rule in or
out with evidence, not guesses: the keyboard focus held by an invisible or phantom widget (a card, a shadow, the
launch screen left on top, a modal What's New or update window), the field not focusable or disabled by a style
state, text drawn with no visible colour or a font that did not load, our exe's window or message loop (C1-C7: does it
still turn WM_KEYDOWN/WM_CHAR into OTClient's key and text events?), the keyboard layout or an input method on my PC,
or the Standard Client instead (if that is the one I meant: ask).

## At the start

1. Read out my open to-dos briefly (LAUNCH-PLAN "Owner to-do", with their sources).
2. `ListAgents`, message the busy chats: who you are (the client chat), that you will build test clients and log them
   in to server 1 (ask their test times), and that you may ship a client update.
3. Read: memory `otclient-ltc` (the build: `deploy/ltc/build-ltc.ps1` = upstream + `fixes/*.diff`, Lua fixes with
   `make-fix.ps1`, C++ with `make-cxx-fix.ps1` / `build-otc.ps1`; the UI pitfalls and `check-styles.ps1`; "Lua runs on
   a pool worker"; the game key every test client must carry, `client-key-check.ps1`), `client-naming`,
   `layout-readable-symmetrical`, `website-capitalization`; LAUNCH-PLAN Phase 4 rows (the client launch chat's: own
   exe C1-C7, problem reports, the updater, the installer, What's New); `deploy/PLAYER-REPORTS.md`;
   `deploy/CLIENT-LAUNCH-CHAT-PROMPT.md` (what that chat built). `git log --oneline -- deploy/ltc` for what changed.
4. **🛑 Questions for me** (one round; offer the likely answers as options): which client (the Lunaris Client from the
   installer, the one in a `deploy\out\...` folder, the zip, or the Standard Client); its version (the window title or
   What's New) and where I started it; what I see when I click into the e-mail field (a blinking caret? the field's
   edge lights up?); does pasting (Ctrl+V) work there; does typing work anywhere else (Options, the chat after a login
   through "Remember Me", another program); my Windows keyboard layout and any input method; did it ever work on this
   PC, and since when not.

## Part A: find the cause (evidence first)

- **Reproduce with real keys, not scripts.** Start the same client build I use (copy it first; never touch my own
  settings folder without asking) and type into the field as Windows does: `SendInput` / `PostMessage` with
  WM_KEYDOWN, WM_CHAR, WM_KEYUP to the client's window (the forge runner already posts real mouse clicks:
  `deploy/ltc/feasibility/forge-run.ps1`, "REALCLICK"; build a "REALKEYS" the same way). Take screenshots
  (`deploy/ltc/login-shot.ps1`) before and after, and log from Lua which widget has the keyboard focus
  (`rootWidget:getFocusedChild()` down the tree), what `onKeyPress` / `onTextChange` see, and the field's text.
- Compare with the build before 2026-10-04's login screen (check out the earlier modules into a test copy) and with
  upstream OTClient's own login window: which commit made it stop?
- If the keys never reach Lua: our exe (`build-otc.ps1`, C1-C7 in PATCHES' client section or `deploy/ltc/fixes/`):
  the window procedure, focus and activation (WM_ACTIVATE, WM_SETFOCUS), IME messages. Look at the client's log file
  and `%LOCALAPPDATA%\CrashDumps`.
- Write the cause down in plain words, with the proof, before fixing.

## Part B: fix it, the right way

- Fix the cause (not a workaround that hides it), with a test that **types with real keys** into the e-mail and
  password fields and logs in a test account (`@bot...` accounts in `setup/bot-accounts.local.sql`, or the suites'
  testers; **never my own account or password**), plus: Tab and Shift+Tab between the fields, Enter logs in, Backspace,
  Ctrl+V, Ctrl+A, the hidden password, "Remember Me", a wrong password's message, special letters (é, ñ, ü) and a
  space in an e-mail. Add the test to the client suites so a later change cannot break typing again.
- Then ask me to try it on my PC (🛑): the exact build to start, what to type. Only my "it works" closes Part B.
- Ship it to me the way players will get it: the client launch chat's release path (`deploy/ltc/release-update.ps1`,
  `setup/releases.json` What's New line in plain words, the update feed, the signing rules in
  `deploy/CODE-SIGNING.md`); if the stable release is not possible yet (it waits for the VPS), give me the fixed build
  the same way I got the current one, and say which.

## Part C: the deep dive (every part of the Lunaris Client works)

**One known item first (the P0-E2 chat, 2026-10-05):** since the engine's i08 (owner: "match Tibia for spells on a
shared square") the server refuses only attack spells, area and field runes, Heal Friend and Mass Healing to a player
standing on another player's square; healing and support work there. The Helper still pauses **every** spell for 2 s
after "Sorry, not possible." (`modules/game_lunaris_helpers/engine.lua`, `onTextMessage`, `REFUSAL_WAIT`: "Optional PvP
refuses every spell while the player shares a square"), so on a shared square its heals wait after each refused attack
spell. Make the pause apply to the refused spell's channel only (attack), keep the back-off, and extend the Helper
suite's `refusal_backoff` case (`deploy/tests/p4_helper_suite.lua` and `deploy/ltc/feasibility/helper_suite.lua`, T+184
to T+196: the character on Bot Tester 1's square, a tough rat east) with "the heals keep their pace after a refused
exori ico".

With real mouse and keyboard input wherever a player uses them, on server 1 with test accounts, at 1280x800 and at the
smallest supported window: the first start (launch screen, update check, What's New, Repair Files), the login screen
(every control, "Forgot Password?", "Create Account", Players Online, the news and events cards), the character list
(choose, enter, back, scroll), entering the game; in the game: typing in chat (Default, NPC, private, party), hotkeys
and the action bar, the Options window (every option it shows works: D70, D71), the Helper (`helper-run.ps1`), the
wheel (`wheel-run.ps1`), the forge (`forge-run.ps1`), the Market, the Cyclopedia (titles, bestiary, houses), the Store,
the Quest Log, problem reports (`deploy/PLAYER-REPORTS.md`), logout and login again, closing and starting again
(settings kept). Write each finding with what you did and saw; fix what is ours (with a test each); what belongs to
OTClient upstream goes into `deploy/upstream/` as a report text for me to post. Check the Standard Client's login too
if I said I use it (that one is CipSoft's: only our server's side can be fixed).

## Part D: records

`deploy/LAUNCH-PLAN.md`: a row in Phase 4 for this chat (the cause, the fix, the tests, the deep dive's findings,
each fixed with its commit or tracked with its owner), the Owner to-do for what I must try, a session-log row; memory
lessons in `otclient-ltc` (for example "tests must type with real keys"); a short summary in plain words: what was
wrong, what is fixed, how I get the fixed client, what is left and whose it is. Stage only your own lines in shared
files (`tools/git-stage-rows.php`); never stage another chat's uncommitted files.

## Done when

- I can type into both login fields and sign in with the client I use (my own words), and a real-keys test guards it.
- The deep dive's list is done: every finding fixed and tested, or tracked in LAUNCH-PLAN with its reason and owner.
- The fixed client reaches me through the release path (or the agreed stopgap), and the records are written.
