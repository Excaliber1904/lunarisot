# Astra review 04 (the game login), round 2: verdicts

Checked 2026-10-07 by the Astra 04 round-2 verify chat, against the code as it is now. None of the files Astra read
(the extra1 export, built from aa26c8c1) had changed since. Astra's answer: `04-login-r2.md`. Round 1:
`04-login-verdicts.md`.

**Summary.** Of Astra's four problems, three are real, and none is Critical or High on the brief's scale:

- **A-08 (Medium):** a token thief can forget the stolen device and keep its game session. The owner chose the fix
  before this chat: **D94**, a forgotten device keeps a 24-hour mark. During this chat the owner also widened it
  (2026-10-07, "Yes, count it"): an older token is a copy when it is sent as a forget too.
- **A-09 and A-11 (Low):** both were already in the tracker from round 1's reviews (Phase 5, "Findings (Astra 04 verify
  chat)", items (12) and (6)). A-11's impact is smaller with our client than Astra traced: our client never sends a
  token again after a sign-in that failed. It asks for the password instead.
- **A-10: Rejected.** Its trigger needs two senders of one token, which our client never is, and the code's answer to
  it is the safe one.

Our own finds:

- **X-04 (Low), from Astra's question 2:** Change Password logged the change before it ended the game logins, so a
  database error in between would keep the new password and skip the logout.
- **X-05 (Low), from this chat's tests:** round 1's live test checked the login server's log for `[ERROR]`, but the
  server writes `[ERRO]`, so that check could never fail.

Part B:

- **B-09: Quick win, done.** A token login or forget that MariaDB ends as a deadlock is tried again.

All fixed and tested (each test fails on the code before it). The adversarial review of the fixes found nothing
Critical or High. It found one Medium gap: the forget path, now covered by the owner's second answer. Its Low points
are fixed, or recorded below.

Severity is ours, on the brief's scale; Astra's is in brackets.

| ID | Title | Verdict | Evidence | Action | Commit |
|---|---|---|---|---|---|
| A-08 | A token thief can forget the device and keep its game session | **Confirmed**, Medium (Medium). It needs a stolen token first (A-01's prerequisite), then no race | `ForgetRememberToken` (`remember_tokens.go:379-395` before) deleted the device's row, and with it the chain that A-01's copy check needs; it ended no game session. After the thief's T0 -> T1 (session S1) and a forget with T1, the owner's T0 matched nothing, so the login answered "Please log in with your password again." and S1 lived out its 24 hours. Reproduced on the real database: `p5_astra04_r2.php`, 10 of its 27 checks fail on the code before | **Owner decision D94** ("Keep a 24-hour mark"). A device that ends keeps its row for 24 hours as a hidden mark, so an older token of it is still a copy and every game login of the account ends. **Widened by the owner during this chat** ("Yes, count it"), after the review found the forget path. The old token is also a copy when the client sends it as a forget: the client does that whenever the player types the password, unticks Remember Me or uses Forget This Device. It is also a copy when sent again from the thief's address within 2 minutes. A player's own forget of a device still in use logs nothing else out | c9df6911 (Privacy v6: 0a5e5a49) |
| A-09 | Password changes hide a failed game-login revocation | **Confirmed**, Low (Medium). The session delete must fail three times (a lock held over 9 seconds, or database trouble), and the player can't see it. Tracker item (12) since round 1 | `GameLogins::endAfterPasswordChange` dropped `endAll`'s `failed`; `tibiaot_end_game_logins` returned nothing; Change Password always said "Every remembered device and game login was logged out." `p5_game_logins.php`: on the files before, the two held-lock pages say everything ended while 2 game logins remain | Fixed: the result goes back to every caller. Change Password, both resets and the admin panel say when the game logins could not all be ended, and point to Log Out Everywhere | 029c1328 |
| X-04 (ours) | Change Password logs before it ends the game logins | **Confirmed**, Low | `change-password.php:71-73`: `save()`, then `logAction()`, then the logout. `logAction()` (`OTS_Account.php:1104-1112`) is one insert into `myaac_account_actions` and throws only on a database error, but then the logout never ran. The resets already ended the game logins first | Fixed with A-09: logout first, then the log line | 029c1328 |
| A-10 | A valid concurrent rotation is mistaken for an ended device | **Rejected** | (1) The trigger needs two requests with the same token from one address. Our client never sends a token twice: it marks it sent before it goes, and after a sign-in without a clear answer it forgets that token on the server and asks for the password (`login-tokens.diff`, `sendSignIn`, `keepDeviceToken`). Only one window signs in at a time. Two senders of one token mean a copy. (2) In Astra's trace, B's grace rotation keeps T0 as the device's previous token, so A's T1 becomes an older token of the chain (a copy alarm at its next use). Refusing A keeps T1 from being handed out; the proposed check by chain would hand it out. (3) Since A-11 there is no gap: the session commits with the new token | None | |
| A-11 | A session that fails after the rotation strands the client with an old token | **Confirmed**, Low (Low). Tracker item (6) since round 1. Narrower than traced: after a failed sign-in our client never sends the old token again. It ends it on the server (no copy alarm) and asks for the password, so the cost is one password login, not the account's sessions | The token's commit (`remember_tokens.go:347` before), then the session in its own transaction (`login.go:306`). `p5_astra04_r2.php` A-11: with a second connection holding the account's part of `account_sessions`, the code before had already replaced the device's token, and the next try from another address was a copy | Fixed: the session is inserted inside the token's transaction, with its own 3-second lock wait, so one commit makes both. A-02's after-insert check, and tracker item (11), are gone with it. A client that leaves mid-transaction logs no error. Left: the client still forgets its device after any error code but 30-33 (tracker) | 98c68c2e |
| X-05 (ours) | A log check that could never fail | **Confirmed**, Low (tests) | `p5_astra04.php` looked for `[ERROR]` or `level=error`; the login server writes `[ERRO]`. On a log with one real error line the old pattern counts 0. Sweep: `login-session-check.php` read the same log and never checked it for errors | Fixed: the pattern takes `[ERRO]`, and a format check fails when the log has none of the test's `[INFO]` lines; the sweep's check added | 2cb8db60, 1049f3f4 |
| B-09 | Retry token transactions after a deadlock | **Quick win, done** | A token login locks a device, then the account; a password login making the 11th device locks the account, then the device it removes. The hourly prune's full scan, and a forget crossing a login, can deadlock too. A token login that lost answered an error, and the client then forgot its device | Fixed: a deadlock (1213, which rolls back the whole transaction) runs again, at most twice more, while the login's time lasts. Covers token logins, new devices and forgets; nothing else is retried | 4aa2311d |

## Astra's questions

1. **A-08: should Forget This Device end the account's game logins?** The owner answered before this chat, with
   **D94**, "Keep a 24-hour mark". Forget This Device logs nothing else out. A forgotten device keeps a hidden mark for
   24 hours (the life of a game session), so an older token of it presented later is still a copy, and every game
   login of the account ends.
   - Widened 2026-10-07 by the owner: the same holds when the older token comes as a forget, or from the thief's
     address within 2 minutes.
2. **`OTS_Account::save()` and `logAction()`:** read here instead of sending them.
   - `save()` of a loaded account writes only the columns it changed (Astra 03's A-07 fix). It throws `PDOException`
     on a database error, and then nothing was saved.
   - `logAction()` is one insert and throws only on a database error.
   - Change Password ran it between the save and the logout: X-04 above.

## The adversarial review of the fixes (before their commits)

It found nothing Critical or High. What it found, and what became of it:

| # | Finding | Outcome |
|---|---|---|
| 1 | Medium: the mark was checked at token logins only. The client sends its old token as a forget whenever the player types the password, unticks Remember Me or forgets the device, so a thief who had forgotten the device kept the session | The owner: "Yes, count it". Built in c9df6911 |
| 2 | Low: the session insert inside the token's transaction could hold the device's and the account's rows up to 10 seconds; a client that leaves logged an error | Fixed in 98c68c2e: the insert's own 3-second lock wait; no error line for a client that left |
| 3 | Low: a forget lost to a deadlock was dropped | Fixed in 4aa2311d (the forget runs again) |
| 4 | Low: the 2-minute grace ignored the mark | Fixed in c9df6911 (with the owner's answer) |
| 5 | Low: the 10-device cap can evict a mark early, if the account has 9 or more newer rows within the day | Tracker (Low). It needs the password: the owner's first password login with Remember Me already sends the old token as a forget, which is a copy since c9df6911. **Correction 2026-10-08** (Astra's round-3 B-10): it needs no password. At 10 rows, the owner's own password login with Remember Me made the 11th row and pushed the mark out before the client's forget of the old token arrived, so that forget matched nothing. Fixed by the round-3 verify chat in a40cf749 (the cap counts working devices only) |
| 6 | Low: A-11's benefit stays on the server: the client still forgets its device after 2003-2005 | Tracker, for a client chat: codes that now guarantee nothing was replaced (2003, 2004, 2005, the world-name refusals; never 2002) |
| 7 | Low: the mark was 25 hours where D94 says 24 | Fixed in c9df6911: 24 hours and a minute (the minute covers the end written a second early) |
| 8 | Low: the new website line used the plugin's `Site::e` | Fixed in 029c1328 (MyAAC's `escapeHtml`) |
| 9 | Low: stale comments (GameLogins' A-02 note, the prune's "once an hour", one doc line) | Fixed in their commits |
| 10 | Low: tests that proved less than they claimed | Fixed: the eviction check first sees the mark, the A-02 check shows the order, the website test's holds go by the index only (checked first). Also noted: the Go test of a forgotten device's older token passes on the old lookups (the live test is the proof), and the recovery-key reset has a source check only |
| 11 | Low: records missing | Done with the records commit |
| 12 | Low, to check: with MariaDB's snapshot isolation (newer versions), the 10-device cap's delete can fail with 1020 | Tracker (Low): 11.4 here and 10.11 on the VPS don't have it on |

**Left open (tracker, Low):** a thief who used a copied token once and left the device working keeps that game session
when the owner's client then forgets the token the device replaced. Only the device ends, as for a sign-in whose answer
never came (`forgetRememberToken`), and the log gets no copy line. Asked of Astra in round 3; a rule by address would
cost a false alarm when a player's address changes, so it is the owner's choice. **Closed 2026-10-08** by the
round-3 verify chat in a40cf749 (Astra's B-10, the owner's "Close both"): the device keeps the id of the game session
its latest replacement made, and that forget now ends it.

## Tests and commits

Each fix's test failed on the code before it and passes after. The live tests ran against test copies of the login
server (ports 8288/9290, the same database), built from each commit's own tree.

| Commit | Fix | Tests (the code before) |
|---|---|---|
| 2cb8db60 | X-05: `p5_astra04.php`'s log check reads `[ERRO]` | a log with one real error line: the old pattern counts 0, the new 1; this version passes all its checks on the code before |
| 98c68c2e | A-11 | Go (the steps in one commit; a session insert that fails leaves no commit; a client that leaves logs no error: each fails on HEAD); `p5_astra04_r2.php` A-11 (2 of 9 fail on HEAD; 9 of 9, the held login gives up in 3 s); `p5_astra04.php` A-02 for the one commit (2 checks fail on HEAD); a real Lunaris Client login 84 of 84 |
| c9df6911 | A-08, D94 and the owner's widening | Go (fail on A-11's commit, but for two cases that were copies there already); `p5_astra04_r2.php` (10 of 27 fail on A-11's commit; 27 of 27) |
| 0a5e5a49 | Privacy v6 | `p5_trust_pages.php` 41 of 41 |
| 4aa2311d | B-09 | Go (4 tests fail on D94's commit) |
| 029c1328 | A-09, X-04 | `p5_game_logins.php` (8 checks fail on the files before; 54 of 54) |
| 1049f3f4 | X-05's sweep | `login-session-check.php` passes on the final build |

**Installed** on 8088 at 21:53 (the exe before kept as `login-server\login-server-before-astra04-r2.exe`):
`login-suite.ps1` 4 of 4, a real Lunaris Client login (deep-run login 84/84) and `twowin-run` 91/91. The login
server's log is clean apart from A-11's expected line, and Canary's is clean. Server 2's login server (8188) keeps the
build before until its next `setup-server2.ps1 -Sync`.
