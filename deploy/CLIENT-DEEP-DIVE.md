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
