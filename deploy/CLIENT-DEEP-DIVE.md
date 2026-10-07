# The Lunaris Client: typing on the login screen, then a check of the whole client

The client chat of 2026-10-05 (prompt `deploy/CLIENT-LOGIN-INPUT-CHAT-PROMPT.md`). The owner's report: "i cant input
anything in the client login info. i just cant type. nothing shows up." The owner's answers (2026-10-05): the client
in the project folder (`deploy\out\LunarisClient`, built from 6f23d6a1); a click into the e-mail field changes
nothing; nothing typed works anywhere in the client; it never worked on the new login screen. Windows here: US
English keyboard, code page 1252, no other input method.

## Part A: the cause (found 2026-10-05, before any fix)

**In plain words:** the new login screen (commit c5e24bd5, 2026-10-04) is one big panel laid over the painting, and it
was marked "never takes the keyboard" (`focusable: false` in `screen.otui`). OTClient sends each key press from the top
of the screen down a chain of "focused" parts, one per level, and only into parts that are visible. Our panel could
never be in that chain, so the keys stopped at the top. The top kept pointing at OTClient's own login window instead,
which our screen hides the moment it opens, just before OTClient's code focuses it again (`EnterGame.show`:
`enterGame:show()` runs our hook, which hides it, then `enterGame:raise()` and `enterGame:focus()`). A hidden part gets
no keys, so every key press went nowhere. The e-mail field was focused inside its card from the start (that is why its
gold frame showed and a click changed nothing), but never "active", so no blinking cursor and no letters. The character
list (`characters.otui`, 1997ad69) has the same mark, so its Up, Down and Enter never worked either.

**Proof** (`logs/keys-repro/`, pictures and the client's own logs):
- A copy of the owner's client (`deploy\out\keys-repro\LunarisClient`, its own settings name `lunarisclient-keys`) with
  a probe mod that logs the focus chain from the top, the keys that reach the top unused, and the fields' state. The
  runner posts real Windows messages to the client's window: a left click (WM_MOUSEMOVE, WM_LBUTTONDOWN, WM_LBUTTONUP)
  on the e-mail field, then the keys a, b, c (WM_KEYDOWN, WM_KEYUP; Windows' own TranslateMessage in the client's
  message loop makes the WM_CHARs, as for a real keyboard).
- **Our screen** (`ours-client.log`, `ours-login.png`, `ours-typed.png`): the chain stays
  `root > enterGame<UIWindow> HIDDEN > accountNameTextEdit HIDDEN`; our panel is listed as
  `lunarisScreen<UIWidget> UNFOCUSABLE`; the e-mail field reports `focused=true active=false`; the click lands on the
  field (`emailField HIT emailField`) but changes nothing; each key arrives in the client and is logged at the top
  unused: `ROOT got unhandled keydown 65`, `ROOT got unhandled text "a"`, then b and c. The field stays empty.
- **OTClient's own login window, same build, same exe, same posted keys** (our screen switched off for that run;
  `upstream-client.log`, `upstream-typed.png`): the chain is `root > enterGame<UIWindow> > accountNameTextEdit`, the
  field `focused=true active=true`, and the keys arrive: `emailField text changed: "a"`, `"ab"`, `"abc"`.
- So Windows, the keyboard and our exe (C1-C7) are fine: the keys reach the client's Lua both times. Only our
  screen's focus is wrong.
- Every automated client test signs in by script (it sets the field's text and calls the login), so none could see it.

**Which commit:** c5e24bd5 "the login screen in LunarisOT's own look (owner D68)" brought `focusable: false` on the
login screen's panel and the hook that hides OTClient's window; 1997ad69 did the same for the character list. Before
them the login was OTClient's own window (restyled), which focuses itself.

## Part B: the fix and the test that guards it

**The fix** (`modules/client_lunaris_screen/`, PATCHES "Typing on the login screen and the character list"):
- both screens can take the keyboard (`focusable: false` gone) and focus the whole chain each time one shows: the
  e-mail field when it is empty, else the password field; the same when OK closes "Please enter your password." (the
  first test run found the keys staying in the e-mail field there);
- OTClient's two hidden windows can no longer take the keyboard (`setFocusable(false)`; put back if our module unloads);
- on each screen only the two fields and the character list can be focused, so a click on a card, a picture, a button
  or the bar leaves the keys where they were (before, even a click on the card's sheen would have taken them).

**The test:** `deploy/ltc/feasibility/keys-run.ps1 -Client <a test build>` (about 1.5 minutes; the test mod
`keys_test/`). It never sets a field's text or calls a login by script: every input is a Windows message to the client's
window. Plain letters go through Windows' own TranslateMessage in the client's message loop; Shift and Ctrl are really
held for the client's keyboard thread while their keys go in (the client reads them with GetKeyState); a letter with no
key on the keyboard (é on a US keyboard) comes as Windows' character message, as after a dead key or Alt+0233. 48
checks: the keys on the e-mail field at the start and after a click; a letter typed by Windows itself; Backspace; the
e-mail with "@" (Shift); Ctrl+A then Backspace; Ctrl+V; Tab and Shift+Tab; the password typed (letters, digits, Shift
signs) and shown as stars only; "Remember Me" ticked and unticked by clicks with the keys staying in the password field;
a click on an empty spot of the card; Enter logs in; Up, Down and Enter on the character list; Log Out (without
Remember Me nothing is kept, the keys go to the e-mail field); "Please enter your password." closed with Enter (the keys
go to the password field); a wrong password's message closed with Enter, then typing at once; é, ñ, ü and a space in
the e-mail; the server's calm answer closed with Escape; Options opened by a click and closed with Escape, then typing.
What's New is tested too when the build has release notes (a build without a release has none: see the findings).
Each run makes a throwaway account (id 120 `@keys`, two characters, a new random password) and removes it.

**A second problem the test found: a password with an accented letter never logged in.** The client's own text is
Latin-1 (OTClient turns typed letters and the clipboard into Latin-1), and its JSON encoder sends bytes above 127 raw.
The login server reads UTF-8, and the website keeps the SHA-1 of a password's UTF-8, so é, ñ or ü in a password never
matched. Proof (`accent-proof`, 2026-10-05, a throwaway account): the same login sent to the login server with é ñ ü
as C3 A9 C3 B1 C3 BC (UTF-8) logged in; as E9 F1 FC (what the client sent) it was refused with "Account email or
password is not correct." The keys test with these letters in its password failed at "Enter logs in" before the fix.
Fixed in `fixes/login-tokens.diff`: the login request sends the e-mail and the password as UTF-8. (Letters outside
Latin-1, e.g. Polish or Russian, can't be typed into OTClient's fields at all: its window and fonts are Latin-1. That
is OTClient's limit, see the findings.)

**Results (2026-10-05):** the owner's build (unchanged): no key reaches the field (part A). The fixed test build
(`deploy\out\keys`, our exe, the same file as the owner's): keys-run 48/48, 0 client errors; the Remember Me test
`login-run.ps1` 15/15 (no change there). Pictures: `logs/keys-run/20261005-210459/` (the password as 12 stars with its
cursor, é ñ ü in the e-mail field, the character list). With the UTF-8 fix and é ñ ü in the password: keys-run 48/48,
login-run 15/15 (`logs/keys-run/20261005-211431/`).

**Shipped (2026-10-05) the way the owner got the last one** (the stable release and its feed wait for the VPS): the
owner's copy `deploy\out\LunarisClient` rebuilt from 14efeeb1 (label "2026-10-05 14efeeb1", our exe), released to the
test channel with its baseline and zip by `release-update.ps1` (serial 202610060118; its zip step failed in a fresh
PowerShell and was fixed on the way, 85a9397f); keys-run 48/48 on an exact copy of that build; the Downloads zip in
`website/files` replaced (`p4_downloads_page` all passed). No What's New line: no player ever had a client with these
bugs (the first release is the beta's), and What's New names only what players notice (`deploy/PLAYER-REPORTS.md` 5).
**The owner tried it: "It works"** (2026-10-05). Part B is closed.

## The character list (the owner's requests, 2026-10-05)

"Make the characters in the character screen after logging in animated"; "players should be able to ... click the login
at bottom ... but also ... log in by double clicking the character"; "maybe make the characters just slightly bigger
... make sure everything still continues to line up properly"; "let's not sacrifice on quality". Done (PATCHES "The
character list: walking characters, double-click to enter, bigger sharp outfits"):
- **Walking:** each character walks in place, at the boosted creature's pace on the login screen.
- **Double-click** a character to enter (found on the way: it could never work, because the list was made again at
  every click and OTClient counts only two presses on the same widget within 200 ms). A click or Up/Down now only
  moves the gold mark, so the walking never starts over either. Entering starts once, whatever is pressed twice.
- **Bigger, and sharp:** OTClient draws a character into a 64 px picture and scales the picture. Only whole multiples
  keep pixel art crisp (in-between sizes give uneven pixels), so: 1x at 1280 x 800, 2x on a 1080p screen and up (the
  owner's 1440p screen too), with the rows a little taller there (96 -> 108 px on 1440p). The character's place was
  measured in the client (five outfits, with and without addons, over a walking step) so every one stays inside its
  row; a pixel check guards it.
- Checked by picture at 1280 x 800, 1640 x 1060 and 2560 x 1400: the cards keep their shared top and foot, the names
  stay beside the characters, nothing overlaps.

The owner then said "Looks great" and picked three of the suggestions (2026-10-05), all built (PATCHES "The
character list's VIP line, daily reward gifts and preview" and the login server's "own block"):
- **The VIP line** was wrong for everyone: it read the free premium every account has (D5) and said "VIP - 365 Days
  Left". Now the login server tells the Lunaris Client the VIP bought on the website: "VIP - 24 Days Left", or "No VIP"
  with a Get VIP link to the VIP & Loyalty page.
- **Daily reward:** a gold gift on each character with a reward to collect (the game's own rule, read by the login
  server; the login service had always sent "collected"), kept right while one plays.
- **The preview:** the chosen character large and walking under the rows, with its name, level, vocation and "Daily
  Reward Ready".
- The Standard Client's login answer stays exactly as it was (a Go test checks it). keys-run 86/86 at two sizes.

## Part C: the deep check (every part of the Lunaris Client, with real input)

**How it is checked:** `deploy/ltc/feasibility/deep-run.ps1` with the test mod `deep_test/`. Every click, key, right-click,
mouse wheel and Alt/Ctrl/Shift combination is a Windows message to the client's window (`real-input.ps1`, shared with
keys-run); a link a click opens is recorded instead of opening the browser. A throwaway account (id 120 `@keys`, ten
characters, a new random password each run) is removed at the end; Bot Tester 7 is the second player in the game and is
put back where it was. `-Part login` (no game server), `-Part cancel` (no game server), `-Part game` (server 1, asked
first). The existing suites ran on the new exe as well (below).

**Findings, in the order found:**

1. **The Helper paused its heals after every refused attack spell** (the P0-E2 chat's item): fixed, 46c2db84. Only the
   refused spell's kind waits now; which spell was refused is read from the order of the server's answers. Helper
   suite: the new check `refusal_heals_keep_pace` (x8 heals in 9 s, at most 1.1 s apart; the old engine: x4, up to 3.0 s
   apart); client 65/65, server 35/35.
2. **The Helper suite's ring case raced the server** (test only): the server took off "the old ring" 0.8 s after the
   Helper had put the chosen one on; its step moved 2 s earlier. Fixed, f24f7956.
3. **The sound button (login screen, character list) never did anything**: it called the options module's
   `toggleOption`, which is local to that module. Fixed, 0f46d7cd.
4. **What's New did nothing in a build that came without a release** (no notes, such as the owner's copy): it opens the
   website's Changelog then. Fixed, 0f46d7cd.
5. **"Players Online" could differ from the website's number**: the login server left out staff characters but counted
   player characters on staff accounts (type 4+), which the website never counts. Today's data has none, so the
   numbers matched; the login server now uses the website's rule. Fixed, eb1ca48e; tests: its Go test, and
   `deploy/tests/p3_login_screen.php` now also puts a player character of a throwaway staff account online for a
   moment (the old rule counted it).
6. **Enter on the character list cancelled the login it started**: our list started the login on the key's DOWN, and
   the key's PRESS that follows went to OTClient's "Connecting to game server..." box, whose Enter is Cancel. It became
   reachable with Part B's typing fix (before it, no key reached the list), so the owner's copy of 2026-10-05 had it.
   The list now enters on the key press, as OTClient's own list does. Fixed, 4454ee1d (with finding 13).
7. **That cancel froze the client for good** (OTClient's C++, our exe's c8): `Connection::connect` gave its address
   lookup a bare pointer to the connection; a login cancelled while it connects destroyed the connection before the
   lookup's answer ran on it, and what ran there threw inside the network poll, which since 4.1 runs in the one task
   that also runs all of the client's Lua. That task ended: the client stayed on its last picture, logged nothing,
   and its close button did nothing. Proof: live thread stacks of the frozen client (main thread drawing nothing new,
   every pool worker idle) and a repro without any server (`-Part cancel`: 24 logins started and cancelled at once and
   at a few delays) that freezes the old exe every time; with c8: 5/5. Fixed, c50d3c51; upstream report
   `deploy/upstream/report-otclient-cancel-freeze.md` (still in OTClient's `main`).
8. **The options suite skipped its wall check** (LAUNCH-PLAN finding (31)): the runner now puts Bot Tester 9 beside a
   pillar of the Thais temple for the run and fails if the check is skipped. Fixed, f7fbbdfb (options-game-run 7/7).
9. **A layout note for the owner (not changed):** with many characters the list card is tall, and the right column's
   Latest News card stretches to the same foot, mostly empty.
10. **A Helper preset name the settings file can't keep** (the wheel review's finding (5)): a preset's name is a tag in
    OTClient's settings file, so a name with ":" or starting with "-" never came back, and one starting with "#" or "//"
    (a comment there) broke the whole file at the next start. Save refuses such a name with one plain line. Fixed,
    5c32d19f, and tightened in 4454ee1d (a name starts with a letter or a digit). Tests: the deep check types
    "Hunt:Rats" with real keys; `deploy/ltc/feasibility/preset_name_test.lua` 9/9 (the code before saved "#1"). The
    second review noted that names such as "[PvP]" or "(Hunt)" are refused too, though the file could keep them: kept
    so (no player has presets yet, and the refusal says what a name may start with).
11. **Closing a channel whose tab is gone raised a Lua error** (OTClient's own `onCloseChannel`, seen at Leave Party):
    fixed, 4e7bb160; upstream report `deploy/upstream/report-otclient-close-channel.md`.
12. **At the smallest window (1020 x 644) the preview cut a long name** ("Keys Tester T...", "Daily Reward Re..."): the
    character's room was as wide as the panel is high. Now it is as wide as the character really draws, a long name
    takes a smaller title size, and the reward line a smaller size or "Reward Ready". Fixed, 4454ee1d (the check
    fails on the code before it: negative control).
13. **The review of the Enter fix found three more ways in** (an adversarial review, as the rules ask for anything that
    touches login): What's New closed on Enter's down and the press reached the screen below (at the login screen it
    signed in, on the character list it entered the game); a held Enter on the list entered, cancelled and entered
    again (32 logins in 1.5 s); and the "#" preset (finding 10). Now Enter counts only as a whole key press on one field
    or the list (its down and its press both there, no held key's repeat), and What's New closes on the press. Fixed,
    4454ee1d. deep-run login 58/58 at 1280 x 800 and 1020 x 644 (What's New and Enter: 0 sign-ins, 0 entries;
    Enter held for 1.5 s: entered once); the build before it: 1, 1 and 32 (negative control).
14. **A new character's first login opens two windows at once**: the welcome over Customise Character (the welcome
    takes the keys). Not changed: the owner's call (LAUNCH-PLAN, Phase 4).
15. **The minimap shows only the player's mark** (black around it, in the temple and at the depot): `game_minimap` loads
    only the tiles seen before (`minimap.otmm`), not the 15.11 map files our build ships. Not changed here: a client
    chat (LAUNCH-PLAN, Phase 4).
16. **The window comes back 1 px larger at each start**: at each start the client restores the size, then the
    position, and `WIN32Window::move` reads the size from `getClientRect()`, which treats Windows' exclusive right and
    bottom edges as inclusive: 1 px more each way, saved again at exit. Low; a one-line C++ fix for the next C++ change
    to the client (D65; LAUNCH-PLAN, Phase 4); upstream report `deploy/upstream/report-otclient-window-grows.md`.
17. **Two small notes from the first review** (LAUNCH-PLAN, Phase 4): OTClient's `Protocol::connect` replaces its
    connection without closing the old one (latent: nothing reconnects a Protocol today, but since c8 the old one would
    live on); Discord's online count leaves out test accounts (e-mails starting with "@", `Feeds.php`), so it differs
    from the client's and the website's while a test account plays.
18. **A held Enter cancelled the login it started** (the second review, of the Enter fix): once a key has been down
    half a second, OTClient passes its repeats to the windows, and a window fired Enter on them; a login's
    "Connecting" box's Enter is Cancel. So holding Enter a moment cancelled any login slower than half a second (every
    login to the VPS), on the character list and on the login screen (then the password had to be typed again). My
    first test missed it: it counted the logins instead of making one. Fixed, c42d89c7 (`window-key-repeat.diff`:
    windows act on a key's own press only). Test: deep-run login steps 7c and 9 send the login to the runner's
    "silent" port (it takes the connection and never answers) and hold Enter 1.5 s: still connecting, one login; the
    build before: both boxes gone (negative control). Upstream report
    `deploy/upstream/report-otclient-window-key-repeat.md`.
19. **A cancelled sign-in holds the client's HTTP queue, so the next one can wait up to 60 s**: OTClient's HTTP client
    (IXWebSocket) runs one request at a time; Cancel on "Connecting" leaves the request running until its answer or
    its 60 s limit (c3), and a new sign-in waits behind it (seen: the retry still "Connecting" after 20 s). Not changed:
    cancelling the request would lose a Remember Me token the server may already have replaced, and the next token
    login would look copied (the client launch chat's design). Options for the owner or a client chat: cancel only a
    password sign-in without Remember Me; a 15 s limit for sign-ins; a second HTTP client for logins (C++, D65)
    (LAUNCH-PLAN, Phase 4).
20. **Escape in the Helper's "Change Key" also closed the Helper** (the sweep of the Enter class): the capture ended on
    the key's down and let go of the keyboard, so the key's press went on to the Helper's window. Fixed, 5e828ea0 (its PATCHES row 3a291509)
    (the capture ends on the key's press, while it still holds the keyboard). Test: deep-run game, the Helper's Change
    Key steps (Escape keeps the key and the Helper open; F9 becomes the attack key).

**Checked and right (deep-run, real input):**

- **Login part** (no game server; 58/58 at 1280 x 800 and 1020 x 644 on a build with a release): the first start
  (What's New, Continue by Enter; the update check's calm line when the feed does not answer), Repair Files from
  Options ("All 9,023 files are as they should be."), What's New from the login screen (Enter closes it and nothing
  more), every link of the login screen and the character list, Players Online against the website's count, the sound
  button both ways, Options opened and closed, signing in with real keys, ten characters scrolled with the mouse wheel
  and the arrow keys, the preview's whole name, Enter held on a game login and on a sign-in that take time (one login,
  still connecting when let go; the runner's silent port), the back arrow. With the fixes: 58/58 at both sizes.
- **Cancel part** (no game server): 24 logins started and cancelled while they connect; the client keeps running (5/5
  with c8).
- **Game part** (server 1; 175/175 at 1280 x 800 and 1020 x 644, then the restart phase 15/15): entering with Enter, the first login's welcome, Local
  Chat (said and sent back), an NPC (Quentin: hi, name, bye in the NPCs tab), a private channel with Bot Tester 7,
  Report Player (opened, typed, cancelled), a party (invite, the Party channel, a message, Leave Party), the Quest Log,
  the Cyclopedia's ten tabs (a Bestiary search, Character Titles), the Store's search, the Wheel of Destiny's preview,
  the Exaltation Forge, the Helper (Ctrl+J, the ignore list, a refused preset name, Change Key with Escape and F9), the action bar (Assign Spell: Light
  on slot 1.6, the hotkey F6, F6 casts it), Options (timestamps off and seen in the chat, creature names off and on,
  Report a Problem sent and answered), the bug report (Ctrl+Z, cancelled), logging out by the button and in again at a
  Thais depot, the Market (a search for "sword", a sword chosen), Ctrl+L; then the window closed and the client
  started again: the options and the action bar slot kept (the window size: finding 16).
- **The existing suites on the new exe:** update-run 28/28, reports-run 27/27, keys-run 86/86 (1280 x 800 and
  2560 x 1400), options-game-run 7/7, the Helper suite 65/65 + 35/35; engine chat J's wheel, forge and Helper suites
  on its j-series server exe with these test builds: 65/65 + 30/30, 52/52 + 39/39, 65/65 + 35/35.
- **The owner's copy** (`deploy\out\LunarisClient`, build "2026-10-06 eb1ca48e", released on the test channel, zip
  sha256 756edf86...): keys-run on an exact copy (only its settings name changed): the first run failed two "nothing
  moves here" strips at random (84/86), the re-run passed 86/86. The list card is 94% opaque and the login art's
  embers drift behind it; those checks now hide the embers for their second (2908c78d), and keys-run passed 86/86
  twice more. The website's Downloads page shows the new zip with its real checksum (p4_downloads_page all passed).

## Part D: client chat 2 (2026-10-07): the minimap, the first login, the news card, the window and the connects

Prompt `deploy/CLIENT-MINIMAP-CHAT-PROMPT.md`; the owner's answers: D87 (the news card filled), D88 (the whole real map on
every floor), D89 (our own areas once open) and part F's safe part. Findings 9, 14, 15, 16, 17 (its first half) and 19
of part C are fixed, and the client line of the Quests finding (55):

- **The minimap shows the real map** (05c47c1f; finding 9): the cause was OTClient's own module, which emptied the
  minimap a moment after the login's squares arrived (L38). Now the whole map on every floor, drawn from our own server
  map (`tools/minimapgen`, `deploy/ltc/minimap/`), and what the character sees drawn over it in CipSoft's colours (c11).
  deep-run `-Part minimap`: the client before part A failed 45 of 121; the Lua fix alone failed the railing's colour
  and the 3 zoomed squares; the c11 exe before its corner fix failed 3c (zoomed out the static map moved a pixel off the
  seen squares; found by the c11 review); the final exe passed all 133 and the restart's 14 at 1280 x 800 and
  1020 x 644. Memory at the end of the run: 685/451 MB (private/working) before, 698/460 after at 1280 x 800.
- **The welcome first, then Customise Character** (1dfce59b; finding 15): `first_login_order` 66/66 (the old code
  failed 28), deep-run game (real keys): the welcome alone, Enter, then Customise Character, at 1280 x 800 and
  1020 x 644; quest regression key `login` (with `p1_welcome` 28/28).
- **The Latest News card filled** (3d4af460; finding 14): the newest post's words, older headlines, More News;
  `news_fill_test.lua` in the build (the old screen.lua fails it), deep-run login with nine test posts (`-NewsPosts`).
- **The window keeps its size** (fe96c09d, c9; finding 16): `window-run.ps1` (the old exe grew 1 px a start and 2 after a
  maximize: 2 of 7; the new exe 7 of 7); deep-run's restart check is exact now.
- **A Protocol that connects again closes the old connection** (fe96c09d, c10; finding 17's first half): deep-run cancel's
  last step (the old exe: 2 onConnect; the new: 1).
- **A cancelled sign-in no longer holds the next one** (c4d4aa4c; finding 19): a password sign-in without Remember Me ends
  at Cancel (deep-run login step 10: the next sign-in at once; the old code 56 s); a late token after a forgotten device
  is not kept and is ended on the server (step 11; Astra 04's A-04).
- **The wheel's Summary** (c4d4aa4c; the Quests finding (55)): a vessel with a gem in the normal colour (the wheel suite).
- **The suites on the final exe** (c1-c11, sha256 fd2c3921...): keys-run 89/89 at 1280 x 800 (after the runner's fix f7f474df) and at 2560 x 1400; deep-run login 83/83 at 1280 x 800 and 1020 x 644 (and against Astra 04's login server on 8288, which is on 8088 since 06:13); deep-run cancel 8/8; deep-run game 177/177 and the restart's 15/15 at both sizes; deep-run minimap 133/133 and 14/14 at both sizes; window-run 7/7 at both sizes; update-run 28/28; reports-run 27/27; rsa-test 27/27; options-game-run 7/7; the wheel suite 66/66 (its server half 30/30); the Helper suite 65/65 with its server half 35/35 (a first run failed two checks on an attack key an earlier deep-run game had left in the build's settings: a test leftover, fixed); the forge suite 51 of 52 with its server half 39/39 (the one failure, a forge window text that runs out of its box at 1280 x 800, fails the same way on the build from before client chat 2: a finding in the tracker); the quest regression's key `login` (66/66, 28/28)
- **The owner's copy** (build "2026-10-07 4570a304", the final exe): keys-run 89/89 on an exact copy (only its
  settings name changed); its zip (251.0 MB, sha256 1733e25d...) on the Downloads page (p4_downloads_page all passed);
  the wheel, forge and helper2 test builds rebuilt on the final exe.
- **Left open** (in the tracker, client chat, low): ~~an unpacked zip keeps old minimap files~~; squares off CipSoft's grid; the static files stay in memory; two clients' minimaps; ~~Escape on the welcome presses Help~~; a reconnect before the welcome; OTClient's `resize` and `getTilePoint` (upstream); the zoom -1 test proves movement, not position; ~~`git-stage-rows.php` and CRLF~~; ~~the forge window's hover text at 1280 x 800 (not from this chat)~~; ~~test leftovers (session marks, test problem reports)~~ (the struck ones fixed by client chat 3, 2026-10-07: part E below)

## Part E: client chat 3 (2026-10-07): the packages, two windows, redirects, the forge text, the minimap after an update

Prompt `deploy/CLIENT-BETA-CHAT-PROMPT.md`; the owner's answers at the start: c12 yes (D90), Escape on the welcome
closes like "Let's go!" (D91), no code signing yet (D92, part F skipped). Fixed: S1's (4), Astra 04's (3) and (16),
part D's "left open" items marked below, and the lesson L44 sweep's item:

- **The packages ship only what players need** (e2da636e, part A; S1's (4)): both packages take what the catalog
  names, the map files, the catalog and `assets.json` with its `.sha256`, and stop on a leftover install;
  `package-run.ps1` 34/34 (the scripts before: 8 fail); since 9fe746d4 its test install builds from the real sources.
- **Two windows share one Remember Me device** (6602c3ac, part B; Astra 04's (16); L43): the device in a file of its
  own, read fresh under a lock, one sign-in at a time; `twowin-run.ps1` 91/91 (the build before: the copy alarm, the
  device and the account's game sessions ended).
- **No request follows a redirect; a login goes only over https or to this computer** (251f5ff8, part C; Astra 04's
  B-04; c12; L44): `redirect-run.ps1` 30/30 (the build before: 19 fail).
- **The forge window's descriptions stay inside their boxes** (5fc1833f, part D; client chat 2's finding; L50): the
  words in a paragraph of their own, 457 px wide, because OTClient's HTML engine gives a text node its box's whole width,
  padding included. The forge suite now sets every description the window can show, through the window's own code, at
  1020 x 644, 1280 x 800 and 2560 x 1400 (`r4_descriptions_<size>`), instead of measuring whatever the mouse had left in
  the box. Found on the way, recorded, not fixed: the fusion rows are now and then laid out before their styles arrive
  (OTClient's flex pass, C++; the suite counts it apart).
- **The minimap after a zip unpacked over an older folder** (07330af5, part E; client chat 2's finding): map files no
  signed list names go at the start; `update-run.ps1 stalemap` and `deep-run.ps1 -Part minimap -StaleMap` (the build
  before drew 29 stale pictures at the Thais temple: 104 passed, 29 failed; the new build 133/133 and 14/14).
- **Part G:** `build-ltc.ps1` keeps building under a caller's `2>&1` (f2fb9d8b; L19); `tools/git-stage-rows.php` stages
  byte for byte (3faec785; L11); the update feed's address is read as IXWebSocket reads it (f3a6bcbf; L44's sweep);
  the wheel, forge, Helper and options-game runners clear the session marks (0ec05c3f); Escape on the welcome does what
  "Let's go!" does (fcfdf45d; D91); `reports-run.ps1` removes the reports it sent (de215603). B-06 (a countdown for the
  wait after failed logins) is not built: the login server's answer carries the wait only in words.
- **The suites on the final exe** (c1-c12, sha256 fad89aae...; the build of de215603): keys-run 89/89 at 1280 x 800 and 2560 x 1400 (the
  owner's exact copy); deep-run login 84/84 at 1280 x 800 and 1020 x 644, cancel 8/8, game 179/179 and the restart's
  15/15 at both sizes, minimap 133/133 and 14/14 at both sizes; window-run 7/7 at both sizes; update-run 30/30;
  reports-run 28/28 (its new check: 4 of 4 removed); rsa-test 27/27; options-game-run 8/8; the Helper suite 66/66 (its
  server half 35/35); the wheel suite 67/67 (30/30); the forge suite 57/57 (39/39; `r4_layout` and `r4_descriptions` at
  three sizes). A session mark was planted before the options-game, Helper, wheel and forge runs: each passed "no report
  question at the start". Canary's log from each server test's start: no new error line (only finding (66)'s known
  ones: the wheel suite's six, the forge suite's three).
- **The owner's copy** (build "2026-10-07 de215603", the final exe): keys-run 89/89 at 1280 x 800 and 2560 x 1400 on an
  exact copy (only its settings name changed); its zip (251.0 MB, sha256 0f1a579c...) on the Downloads page
  (p4_downloads_page all passed); the wheel, forge and helper2 test builds rebuilt at de215603. A trap on the way: a copy
  whose `init.lua` was changed fails deep-run login's Repair Files check (the signed baseline lists the original
  `init.lua`: Repair Files was right), so deep-run ran on a build with its own settings name and its own baseline.
- **Upstream texts** for the owner to post or not: `deploy/upstream/report-otclient-window-resize-corner.md` and
  `report-otclient-minimap-tilepoint.md` (client chat 2's two OTClient findings; checked against OTClient `main`).
- **Left open** (in the tracker, low unless marked): the fusion rows laid out before their styles (low-medium; OTClient's
  HTML engine, C++); hover texts outside the forge not measured; text in two kinds of HTML boxes; with two windows the one
  closed last keeps its settings; websockets would still follow redirects (latent); the Android APK lacks our C++ fixes
  (with D66); a forget that doesn't get through is never sent again; a click on the news card lost now and then; the beta
  packages without unapproved art (D-S2.2: the chat that builds them); B-06's wait in seconds (the login-server chat)
