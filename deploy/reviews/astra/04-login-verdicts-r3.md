# Astra review 04 (the game login), round 3: verdicts

Checked 2026-10-08 by the Astra 04 round-3 verify chat, against the code as it is now. Astra read the extra2 export
(built from fa36c805); of its files only `api/login.go` (the reward wall chat's ca2db105: the daily reward list),
`login-suite.ps1` (a new runner row) and `functions_custom.php` (a death-list helper) changed since, none of them in a
part this round is about. Astra's answer: `04-login-r3.md`. Rounds 1 and 2: `04-login-verdicts.md`,
`04-login-verdicts-r2.md`. This was the last round with Astra: no reply goes back.

**Summary.** All four of Astra's problems are real; none is Critical or High on the brief's scale.

- **A-13 (Medium):** a second Lunaris Client window that never saw the device being remembered can sign in with the
  other window's token while its own box is unticked. It then drops the new token and keeps the old one unmarked, so the
  next sign-in, 2 minutes or more later, is taken for a copy: the device and every game login of the account end, with
  the "someone else used your account" message. A false alarm, not a hole.
- **A-12 (Low):** a forget that commits while a token login (or another forget) waits for the device's row is judged by
  the waiting request's own clock, read before it waited. Reproduced live in all three ways Astra names: the login makes
  the forgotten device work again, a lost reply's grace lets the replaced token in after the device ended, and the owner's
  forget of that token counts as an ordinary one (the thief's game session lives on). It needs a stolen token and a
  forget at that very moment, which a thief can't time.
- **A-14 and A-15 (Low):** a device file the client can't write (another program holding it) can turn a second forget of
  the same old token into a false copy alarm; and an audit line that fails can still hide the "we could not log you out
  everywhere" warning on the password pages. The sweep found the same in Log Out Everywhere.

Our own finds:

- **X-06 (Low), from B-11's sweep:** a password login whose player closes the client writes an error line
  (`LOGIN_SERVICE_UNAVAILABLE ... context canceled`) to the login server's log; so does a token login left during its
  character read (B-11's case). On launch night these would bury real errors (L17).
- **X-07 (Low, the engine, for its next chat):** Canary logs `[error]` for every game login whose session was ended or
  has expired (stock lines; f03 changed only their words), a normal case after Log Out Everywhere or a copy alarm.

Part B:

- **B-10: Owner decision** (it changes D94). Its cap-eviction point also corrects round 2's tracker item (2): the owner's
  password login makes the 11th device, and pushes the mark out, before the client sends its old token as a forget.
- **B-11: Quick win.** The A-11 check never measured the 3-second limit (and its comment still says 10 seconds); the
  character-read cancellation is a real L17 case (X-06 above).

Severity is ours, on the brief's scale; Astra's is in brackets.

| ID | Title | Verdict | Evidence | Action | Commit |
|---|---|---|---|---|---|
| A-12 | A delayed login can reactivate a forgotten device | **Confirmed**, Low (Medium). Needs a stolen token (A-01's prerequisite) and the owner's forget committing while the thief's request waits for the row (or for a database connection under load) | `loginWithToken` reads `time.Now()` before the token's transaction (`api/login.go:263`), the forget before its own (`:88`); `useRememberToken` and `forgetRememberToken` compare the locked row's `expires` with that earlier time (`remember_tokens.go:360-373`, `:507`). A deadlock retry reuses it too (`:319-324`). Live on a test copy of today's build (8288/9290), a second connection holding the device's row while the request waits, then ending the device with endDevice's own statement 2 seconds later: the login got a game session and a new token, and the device worked again (1 row, 1 working); the replaced token from the thief's address within its 2 minutes got the same; the owner's forget of it left the thief's game session (`p5_astra04_r3.php`: 5 of 15 checks fail) | Fix: the time is read after the device's row is locked, on every try | 9710d767 |
| A-13 | An unticked window can discard the new token and make the old one reusable | **Confirmed**, Medium (Medium). A false alarm for a player with two windows, not a hole | `EnterGame.doLogin` (`login-tokens.diff:892-909`) takes `G.rememberDevice` from this window's box, then finds the other window's device in the file (read fresh) and signs in with its token. The server always answers a token login with the next token (`api/login.go:324`). `keepDeviceToken` (`:778-813`) keeps it only when `request.remember`, forgets only when the window showed that device (`request.shown ~= ''`), and otherwise (`elseif same`, `:809`) clears the old token's mark: the file keeps T0, already replaced. The next sign-in of either window sends it: within 2 minutes from the same address the grace lets it in, later it is a copy. The real login screen (`client_lunaris_screen/screen.lua:1076-1089`) passes the card's unticked box to `doLogin` the same way; it re-reads the file only when the card shows again (`:1042-1058`) | Fix (client): a window whose box is unticked follows the file first (its box and hint), and signs in with the token only once it is ticked; an answer's new token is never dropped while the old one stays (kept, or the device ends) | a2fbeaf7 |
| A-14 | A failed local removal can turn a second forget into a false copy alarm | **Confirmed**, Low (Low). Needs a lost answer whose replacement committed, then a write of the device file that fails | `sendSignIn` (`login-tokens.diff:617-632`) sends the forget of a marked token even when the file could not be rewritten; the token stays there, marked, and the next sign-in forgets it again. `keepDeviceToken` (`:788-790`, `:816-818`) forgets the old token after a password login even when the new device could not be written. The first forget of a replaced token ends only the device (D94); a second one, the device ended, is a copy (`remember_tokens.go:507-508`). The writes themselves are sound (`lunaris_boot.lua:265-282`: a temporary file, flushed, then `MoveFileExW` with write-through): the failure needs another program holding the file, a read-only folder or a full disk | Fix (client): an old token's forget goes only once its removal is on disk; a new token the client could not keep is forgotten at once | e41fe9f4 |
| A-15 | An audit failure can still hide A-09's logout warning | **Confirmed**, Low (Low). The game-login delete must fail three times, then the audit insert too | `change-password.php:74-75`, `lost/email/set-new-password.php:82-83`, `lost/recovery-key/step-3.php:52-53`: `logAction()` (`OTS_Account.php:1104-1112`, an Eloquent insert) runs between the logout and the page, uncaught; with `env` not `dev` the visitor gets PHP's error page and never the warning. Sweep: Log Out Everywhere (`plugins/lunaris-site/pages/game-logins.php:21-23`) logs before it notes the result, so a failed audit insert loses its "could not finish" note too. No `logAction()` caller runs inside a transaction | Fix: the four pages keep going when the audit line fails (the failure goes to the error log) | dbc0f0d0 |
| B-10 | Associate remembered-device sessions with their source | **Owner decision** (D94). Astra agrees with round 2: the owner's forget of the replaced token and a lost answer's forget can't be told apart from the token and the row. Its cap point is new and right | `storeRememberToken` (`remember_tokens.go:206-229`) deletes the rows past the 9th, marks first, inside the password login; the client sends its old token as a forget only after the answer (`login-tokens.diff:787-790`). So with 10 rows the mark is gone before the forget arrives, and the thief's game session lives on. Round 2's item (2) said the forget would catch it | 🛑 the owner's round: "Close both" (2026-10-08), built | a40cf749 |
| B-11 | Test the timing and cancellation boundaries | **Quick win**. (1) Test only. (2) A real L17 case, with X-06 | (1) `p5_astra04_r2.php:131-147` waits up to 40 s for the answer and checks only its code; its comment says "the login's 10 now", while the insert waits 3 s (`remember_tokens.go:422`). (2) A Go probe on today's code, the client leaving during the character read: `[ERRO] CHARACTER_LIST_LOAD_FAILED (LS-2003) ... canceling query due to user request`; `LoadPlayers` wraps the cancelled read (`database/players.go`), and `buildLoginErrorResponse` logs every cause (`grpc/login.go:119-121`), before `api/login.go:270` could see the client left | Fix: the A-11 check measures the wait from the held insert; a login whose client left logs nothing | f4740870, 19342bfb |
| X-06 (ours) | A password login whose player closes the client logs an error | **Confirmed**, Low | The same Go probe for a password login: `[ERRO] LOGIN_SERVICE_UNAVAILABLE (LS-3001) ... rpc error: code = Canceled desc = context canceled` (`api/login.go:172-180`: the gRPC call ends with the request, and `writePublicError` logs its cause) | Fix with B-11 | 19342bfb |
| X-07 (ours) | Canary logs `[error]` for a game login whose session ended | **Confirmed**, Low (the engine) | `server/src/io/iologindata.cpp` (f03's line "Couldn't load account (login from IP ...)") and `server/src/account/account.cpp:295-296` ("Session expired"): every refused game login after Log Out Everywhere, a copy alarm or 24 hours on the character list | Tracker, for the next engine chat | (tracker) |

## Astra's open source checks

1. **The engine's use of a session** (`server/src/account/account_repository_db.cpp:39-53`, `account.cpp:294-300`):
   every new game connection looks the session up by its SHA-256 (or a legacy SHA-1) and refuses a missing row or one
   past `expires`. Characters already in the game are not checked again: they stay until they log out, as the website
   says (`GameLogins.php:65-66`, `:194`). Nothing of ours describes the 24 hours as a forced logout. The refusal's
   `[error]` line is X-07.
2. **`database.LoadPlayers`** (`login-server-overrides/src/database/players.go`): one `SELECT` with the login's context
   (`QueryContext`), so a cancel or the deadline stops it. The retry callback only reads, and its results are set again
   by each try. Its cancelled read was logged as an error: B-11 (2).
3. **The client's file functions** (`deploy/ltc/client/lunaris_boot.lua:265-302`): `writeSettings` writes a temporary
   file (opened alone, written, flushed), then moves it over the old one with `MOVEFILE_REPLACE_EXISTING |
   MOVEFILE_WRITE_THROUGH`: a reader finds the old text or the new. A sign-in's sent mark is on disk before its token
   leaves (`sendSignIn` writes it under the device lock first). A file that can be read but not replaced (another program
   holding it without delete sharing, a read-only folder, a full disk) makes the write return false: A-14.

## What a stolen credential still allows (Astra's table)

Checked against the code; it is right as written. A remembered token logs in to the game (30 days from its last use, 180
from its device's first login) and never changes a password or an e-mail. A game session key lasts 24 hours from its
login and outlives its device's end or forget (D94's choice); its row goes with a password change, Log Out Everywhere or
a copy alarm. A character already in the game stays until it logs out.

## B-10: the decision for the owner

Two gaps are left in D94, both after a token was stolen:

1. **The thief's single use, then the owner's forget** (round 2's "left open" case): the thief uses the copied token once
   and leaves the device working. When the owner's client then forgets that token (the password typed, Remember Me
   unticked, Forget This Device), only the device ends, as for a sign-in whose answer never came; the thief keeps that
   game login for up to 24 hours.
2. **The 10-device cap** (Astra's new point): the thief uses the token once and forgets the device. If the account has 10
   rows, the owner's next password login with Remember Me pushes the mark out before the client sends its old token as a
   forget, so the forget finds nothing and the thief keeps that game login.

The choices (the owner's answer goes here):

- **Both closed** (our recommendation): (a) a device the cap pushes out ends and keeps its 24-hour mark like every
  other ended device, and marks no longer count toward the 10; (b) a forget of the token the device replaced, while the
  device still works, also ends the one game login that replacement made (kept with the device in a new column of our
  own table). Our client forgets such a token only after a sign-in whose answer never came, so nobody holds that game
  login except a thief. A player's own Forget This Device still logs nothing else out. About half a chat, with the
  adversarial review; (b) ships with the A-13 client fix.
- **Only (a)**: the mark always lives its full day; the single-use case stays a known limit.
- **Neither**: both stay known limits, recorded.

**The owner's answer (2026-10-08): "Close both (Recommended)".** Built in a40cf749 (D94 refined; the tracker's D94 row
has the dated line), with the client's A-13 (a2fbeaf7) and A-14 (e41fe9f4): shipped together. From its adversarial
review: an account keeps at most 20 marks (a password login with Remember Me deletes the oldest past them). Without a
bound one password could add a row a login, each kept a day; a player ends a few devices a day, and a thief who holds
only a token can end one. The number is ours, inside the owner's answer: to confirm with the owner.

Correction (2026-10-08, the adversarial review of A-13): "Our client forgets such a token only after a sign-in whose
answer never came" (choice (b) above) did not hold in one race before A-14. A window's Forget This Device sent the token
while another window's sign-in with it was still on its way, so (b) would have ended the game login that sign-in was
about to use. A-14 (e41fe9f4) makes it hold: Forget This Device leaves such a token to its sign-in's answer while a
sign-in holds the turn, and that answer ends the device itself only within its turn. One rare case remains: a window
that could not write its new token down (the tracker's round-3 row, item (8)).

## Tests and commits

Each fix has a test that fails on the code before it, and had an adversarial review before its commit; every review's
findings are fixed or in the tracker's Phase 5 row "Findings (Astra 04 verify chat, round 3)" (12 Low).

- **A-12** 9710d767: Go (four tests with a clock that moves when the token's row is looked up; a mutant reading the clock
  before the transaction fails all four); live `p5_astra04_r3.php` (new, in `login-suite.ps1`): a second connection
  holds the device's row while the request waits, then ends the device during the wait. The build before fails 5 of 15
  checks; this one passes. Review: safe; its points folded in, or tracked (a clock that steps back: item (2)). Lesson
  L65.
- **B-11 (1)** f4740870: the A-11 check times the held insert's own 3-second wait (its comment said 10 seconds).
- **A-15** dbc0f0d0: `p5_game_logins.php` (now in `website-suite.ps1 -WithBots`) makes a trigger refuse Bot Tester 3's
  history lines. The pages before fail 12 of 68 checks (among them the recovery key, never shown); these pass 68.
  Review: its Medium (Recovery Key's page lost the key) fixed in the commit. Tracked: the other `logAction` callers
  (item (3)), the paid recovery key (item (4)), `db-copy.php`'s triggers (item (7)).
- **A-13** a2fbeaf7: `twowin-run.ps1` step 11 (the build before fails 5: the copy alarm 2 minutes on) and step 12 (a box
  unticked while the file is held). Review: its race for B-10 (b) went into A-14 (the correction above). Tracked: items
  (5), (6).
- **B-10** a40cf749, the owner's "Close both": Go (the cap, the 20 marks, the cap's clock after the account's lock, the
  rotations, the grace, the forget and its held session, the column; three mutants of the review's fixes fail their
  tests). Live: the code before B-10 fails 3 of round 2's checks, 5 of round 3's B-10 checks, the mark check and
  `login-session-check.php`'s device count. Review: its Medium fixed (`login-session-check.php` still expected 10 rows,
  so the login suite would have gone red), with the 20-mark bound, the forget's held session and the bounded start.
  Tracked: items (8)-(10).
- **X-06 and B-11 (2)** 19342bfb: Go. The code before writes the error lines for every client that left; the first
  `ClientLeft` loses a stalled call's line through gRPC (27 of 40 calls arrive as a cancel); an always-quiet return
  fails the broken-service test. Review: its Medium (that loss) fixed. Tracked: item (12).
- **A-14** e41fe9f4: `twowin-run.ps1` step 13 (the build before A-14 fails 6, both copy alarms among them) and step 14
  (new: the build before A-14 fails 4, the build before the review's fix 3). Review: its Medium (a late answer's second
  forget, a copy) and two Lows fixed. Tracked: items (8), (11).
- **The install** (2026-10-08 12:48, 8088; the exe before kept as `login-server\login-server-before-astra04-r3.exe`):
  `login-suite.ps1` 6 of 6 (122 checks), deep-run login 83/83 and `twowin-run.ps1` 150/150 with a test client of
  e41fe9f4; the login server's log clean but A-11's expected line. Server 2's login server (8188) runs the same build
  since 13:00 (quest lane 2's sync): its first start added the new column to `lunaris_test2`, with no error. The owner's
  Lunaris Client copy (build "2026-10-08 e41fe9f4"; keys-run 89/89 at 1280 x 800 and 2560 x 1400 on an exact copy) and
  its Downloads zip (sha256 b04cb8c5..., `p4_downloads_page.php` passed) rebuilt.
