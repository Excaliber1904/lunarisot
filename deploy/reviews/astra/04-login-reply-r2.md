Round 3 for zip 04-login, the last round in this chat. Thank you: three of your four problems were real (A-08, A-09,
A-11), A-10 is answered below, and B-09 is done. Your question 2 led to one more of ours (X-04), and our own tests
found X-05. All are fixed with tests. You said the round-1 export was unavailable, so the attached
`LunarisOT-04-login-extra2.zip` (the same files as one text file, `LunarisOT-04-login-extra2.txt`, if the zip does not
open) holds every file this round needs: the changed files, their tests, `OTS_Account.php` and the Lunaris Client's
token handling (list at the end). Its `00-BRIEF.md` is the same brief as before; the answer format is unchanged.

## First: stay inside the attachments, and change nothing on this computer

- **Read only the files attached in this chat**, even when your tools can reach more: some files on this computer are
  secrets. Where a file is in more than one attachment, extra2 wins.
- **Never create, change, move or delete any file or folder on this computer, and never run anything there** (no
  program, script, test, shell or git command): other work is going on in that folder right now.
- **Answer in this chat only**, as text (no files written anywhere).
- This is the last round, so no more files come after it. If a file you would need is missing, say what you would check
  in it.

## Not in this round (other reviews cover these)

The same as round 2: website accounts (zip 03, finished), payments (zip 02), the Lunaris Client beyond its token
handling (zip 05, later; `login-tokens.diff` is attached only as the evidence for A-10), the engine (zip 06) and the
server setup (zip 01).

## Our verdicts on round 2

Severity is ours, on the brief's scale. Each fix has a test that failed on the code before it.

- **A-08: Confirmed (Medium).** Reproduced on the real database: after the thief's T0 -> T1 (session S1) and a forget
  with T1, the owner's T0 matched nothing and got the plain invalid answer, and S1 lived on. Fixed by the owner's
  decision (D94), in the form of your "revoked-chain record":
  - A device that ends (Forget This Device, its expiry, a password change seen at its use) keeps its row as a hidden
    mark, with `expires` set to the moment it ended. That time only ever moves back, so a second forget can't stretch
    it. The hourly prune deletes the mark 24 hours and a minute later, when every session the device made has ended.
  - An older token of a marked device is a copy: every game session of the account ends, and the log names the
    device's last address.
  - The owner widened it after our own review found the forget path. Our client sends its old token as a forget
    whenever the player types the password, unticks Remember Me or forgets the device. So an older token sent as a
    forget is a copy too: the token the device replaced, once the device has ended, or any older one. So is the token
    it replaced, sent again within its 2 minutes from the same address once the device has ended.
  - Not a copy: the token it replaced, forgotten while the device still works (that is how our client forgets a
    sign-in whose answer never came), and the device's last token sent again (refused, the mark kept).
  - A player's own Forget This Device still logs nothing else out (the owner's choice).
  - A forget now runs in a transaction with a token login's locks. It carries no e-mail, so the own-e-mail rule of a
    login's copy check can't apply to it.
  - An account keeps at most 10 rows, marks included; marks are evicted first. Privacy now says a remembered device is
    kept a day after it ends.
- **A-09: Confirmed (Low: the delete must fail three times, from a lock held over 9 seconds or the database's
  trouble).** Reproduced: with a second connection holding the account's game logins, Change Password and the e-mail
  reset said everything ended while two game logins remained. Fixed: the result goes back to every caller. Change
  Password now says "We could not log out every remembered device and game login just now. Please use Log Out
  Everywhere in Game Logins on Account Management.", with a link to that box. Both resets say so too (for after the
  next login), and so does the admin panel. The test checks that the held rows are still there, as the page says.
- **A-10: Rejected.**
  1. Its trigger needs two requests with the same token from one address. Our client never sends a token twice. It
     marks a token as sent before the request leaves, never sends a marked token again, and lets only one window sign
     in at a time (`login-tokens.diff`: `keepDeviceToken`, the device file read under a lock). Two senders of one token
     mean a copy.
  2. In your trace, B's grace rotation keeps T0 as the device's previous token, so A's T1 becomes an older token of the
     chain. Refusing A keeps T1 from being handed out. A check by chain would hand out a token that is already a copy
     at its next use.
  3. Since A-11 (below) the window is gone: A's session commits with its new token in one transaction, and A-02's
     after-insert check, the one that answered code 32, no longer exists.
- **A-11: Confirmed (Low).** Reproduced on the real database: with a second connection holding the account's part of
  `account_sessions`, the code before had already replaced the device's token when the session failed, and the next try
  from another address was a copy. With our client the cost was smaller than your trace: after a failed sign-in it
  never sends that token again. It asks for the password and ends the old token on the server, so the cost was one
  password login. Fixed as you proposed:
  - the session is inserted in the token's own transaction, after the new token and before its one commit;
  - the insert has its own 3-second lock wait (`SET STATEMENT innodb_lock_wait_timeout = 3 FOR INSERT ...`), so a held
    sessions row can't keep the device's and the account's rows locked for the login's whole 10 seconds;
  - a failure rolls both back, and the device keeps the token it sent;
  - the device's and the account's rows are locked from the lookup on, so the copy check, Log Out Everywhere and a
    password change wait for the commit, and then end the new session too. A-02's after-insert check is gone;
  - a client that leaves during the transaction gets no answer and leaves no error line.
- **X-04 (ours, Low), from your question 2:** Change Password ran `logAction()` between the save and the logout, so a
  database error there would have kept the new password and skipped the logout. It now ends the game logins right
  after the save, as both resets already did.
- **X-05 (ours, Low, tests):** round 1's live test checked the login server's log for `[ERROR]` or `level=error`, but
  its logger writes four-letter levels (`[ERRO]`), so that check could never fail. Both log readers are fixed, each
  proven against a log with one real error line. Each now also fails when the log holds none of the test's own `[INFO]`
  lines.
- **B-09: Done as you proposed.** A token transaction that MariaDB ends as a deadlock (1213, which rolls the whole
  transaction back) runs again, at most twice more, 20 and 40 ms apart, while the request's time lasts. That covers
  token logins (their character read runs again with them), new devices and forgets. Nothing else is retried: a lock
  wait (1205) ends only its statement, and any other error, a commit's included, is answered as before.

## Answers to your questions

1. **Should Forget This Device also end the account's game logins?** The owner chose no (D94). A player's own forget
   logs nothing else out. The mark makes an older token a copy instead, and a copy ends every game login of the
   account.
2. **`OTS_Account::save()` and `logAction()`** (attached):
   - `save()` of a loaded account writes only the columns it changed (zip 03's A-07 fix). It throws `PDOException` on
     a database error, and then nothing was saved;
   - `logAction()` is one insert into `myaac_account_actions` and throws only on a database error;
   - Change Password ran it between the save and the logout: that became X-04.

## Test results

- **Go:** every package passes. The new tests cover:
  - A-11: the token's steps in one commit; a session insert that fails leaves no commit; a client that leaves logs no
    error;
  - D94: a forget writes the end and deletes nothing; an older token sent as a forget is a copy, but the token it
    replaced, while the device works, is not; an ended device keeps its mark when its last token is refused; the grace
    from the same address after the device ended is a copy; the prune at 24 hours and a minute; the cap's order;
  - B-09: a deadlock at the session's insert, then a login; three deadlocks give up; a new device and a forget after a
    deadlock.
- **Live, `p5_astra04_r2.php`** (27 checks, on the real database through a test copy of the login server):
  - A-11 with the account's sessions held;
  - A-08 and D94: the thief's login from another address, its forget and its last token, then the owner's token at a
    login, as a forget, and from the thief's address within 2 minutes; two uses, then a forget; a lost answer's token
    forgotten (only the device ends); the player's own forget (another game login stays); the 11th device takes a
    mark;
  - the log: its only error lines are A-11's own; the copy line names the thief's address; nothing secret.
  - On the code before each fix: A-11's 9 checks, 2 fail; the full 27 on A-11's commit (before D94), 10 fail.
- **`p5_astra04.php`** (round 1's live test): A-02's section now shows the order. Log Out Everywhere, started while a
  token login waits at its insert, waits for that login's commit, then ends the device and the new session (2 checks
  fail on the code before).
- **`p5_game_logins.php`** (54 checks): a second connection holds the account's game logins (by the sessions' index
  only, which the run checks first) during Change Password and the e-mail reset. The pages before said everything
  ended; now they say what didn't, and the held rows are still there. The recovery-key reset and the admin panel are
  checked by their source, and so is Change Password's order. The files before fail 8 checks.
- On the installed build: a real Lunaris Client login and the two-window test pass, and the login server's and the
  game server's logs are clean apart from A-11's expected line.

## The extra zip's files

The login server (`deploy/login-server-overrides/src/`): `database/remember_tokens.go`, `database/account.go`,
`api/login.go`, `api/api.go`, `grpc/login.go`, and their tests `database/remember_tokens_test.go`,
`api/login_token_prepare_test.go`, `api/login_lunaris_test.go`. The live tests: `deploy/tests/p5_astra04_r2.php`,
`p5_astra04.php`, `login-session-check.php`, `login-suite.ps1`, `p5_game_logins.php`. The website:
`plugins/lunaris-site/lib/GameLogins.php`, `system/functions_custom.php`, `system/pages/account/change-password.php`,
`lost/email/set-new-password.php`, `lost/recovery-key/step-3.php`, `system/libs/pot/OTS_Account.php`. The Lunaris
Client: `deploy/ltc/fixes/login-tokens.diff`.

Round 3: only new findings or corrections, same format, numbering on from A-11/B-09 (X-04 and X-05 are ours, not yours
to continue). Look harder at:

- the D94 mark's rules: login, forget and grace, the cap, the prune;
- the case we left open: a thief who used a copied token once and left the device working keeps that session when
  the owner's client then forgets the token it replaced (only the device ends). Is there a safe way to tell it from a
  lost answer?
- the one-commit token login: the locks held across the session insert, its lock wait, the rollbacks, a client
  leaving mid-transaction;
- what the deadlock retry could run twice;
- the password pages' failure paths;
- what a stolen token or session key still allows, and for how long.
