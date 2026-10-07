# Astra review 04 (the game login), round 1: verdicts

Checked 2026-10-07 by the Astra 04 verify chat, against the code as it is now: none of the zip's files changed since
the commit it was made from (b6b82ee4). Astra's answer: `04-login-r1.md`.

**Summary.** All 7 of Astra's problems are real in our code. Two are narrower than reported, and none is Critical or
High on the brief's scale:

- **Medium:** A-01 (a stolen Remember Me token could dodge the copy check by being used twice) and A-03 (overlapping
  attempts get past the failure limits).
- **Low:** A-02, A-04, A-05, A-06, A-07.

The checks found three more of our own:

- **X-02, Medium:** an accent in the e-mail ("héro@..." for "hero@...") reaches the same account in MariaDB, but the
  limiter counts it under a new key, so the per-account limits could be bypassed.
- ~~**X-01, Low:** the engine logs an account's stored password hash when a password-mode login fails. Our session mode
  never runs that line.~~ **Correction (2026-10-07, engine chat K):** not in our build. Since 2026-10-04 it carries
  Canary's own fix (`deploy/canary/fixes/00-upstream-4143.diff`), which logs the account id; I had read the release
  source in `server/src` without the fixes the build applies. Test `x01_password_log.ps1` (0d0efdcf).
- **X-03, Low:** `account_sessions` has no index on `account_id`, so every revocation scans and locks the whole table.

A-04 is in the Lunaris Client's code: client chat 2 fixes it in its part F.

Part B:

- B-07's cases go into our tests, and its stale check is fixed.
- B-03's connection budget is a quick win.
- B-01 (moving off SHA-1) is the owner's decision.
- B-08 is already done.
- B-02, B-04, B-05 and B-06 become tracker rows.

**Fixed (2026-10-07):** A-01, A-02, A-03, A-05, A-06, A-07, X-02, X-03 and B-03, each with a test that fails on the code
before; two follow-ups from the adversarial reviews; B-07's stale check. **Installed** on the local login server (8088)
at 03:46 and its suite passed, but the first A-07 build refused every Lunaris Client request (its HTTP library adds an
`Origin`): client chat 2 found it at 03:51, 8088 went back to the build before at 03:55, and 644d7c9a corrects A-07
(lesson L36). A real Lunaris Client login then passed on the fixed build (client chat 2's deep-run, 83 of 83), and it
went on 8088 at 06:13 (aa26c8c1; the suite passed, both logs clean). **The owner:** B-01 becomes D86
(off SHA-1 before the beta, its own chat); the Standard Client's requests were checked live before A-07 went in. Left for the tracker: B-02, B-05, B-06 and the
reviews' Low follow-ups (`deploy/LAUNCH-PLAN.md`, Phase 5, "Findings (Astra 04 verify chat)").

Severity is ours, on the brief's scale; Astra's is in brackets.

| ID | Title | Verdict | Evidence | Action | Commit |
|---|---|---|---|---|---|
| A-01 | Two rotations erase the evidence of a copied token | **Confirmed**, Medium (Critical): it needs a stolen token first (the client keeps it with Windows' DPAPI), then lets the thief stay in | `remember_tokens.go:224-246`: a token is recognized only as its device row's `id` or its one `previous_id`. After a thief's T0→T1→T2, the owner's T0 matches neither, so it gets "Please log in with your password again." while T2 and its game sessions stay valid | **Fixed:** a token's first 32 hex digits are its device's `chain`, so any older token of a device that still exists is recognized as a copy: the device ends, and so do the account's game sessions (offered for the device's own e-mail only). From the review: `restore.sh` empties the sessions and devices after a restore, since a restored device row would make every newer token look copied. Its trade-off (tracker, item 16, the client's fix): two Lunaris Client windows on one PC share the saved token, so a stale window's older token now ends the device and the sessions too, a false alarm; fixed in the client by client chat 3 (6602c3ac: the device in its own file, read fresh before each token sign-in) | c2a424c1 |
| A-02 | A token login in flight makes a session after its device was ended | **Confirmed** (a race of milliseconds), Low (Critical): at most one 24-hour game session, and only by winning the race at the moment the copy is found | `UseRememberToken` commits the rotation (`remember_tokens.go:288`) before `BuildAccountLogin` makes the session, and `insertSession` (`account.go:147-169`) checks only the password. The copy check's DELETEs and the website's Log Out Everywhere (`GameLogins::endAll`) can land in between | **Fixed:** the session is kept only if the device's new token row still exists, read in the session's own transaction after its insert (a plain read; both revocations end the device first, then the sessions). Otherwise code 32 and a warning line. From the review: Log Out Everywhere tries a deadlock with a token login again and says when it could not finish (it was logged and ignored) | 1effcb20, e2f76edd |
| A-03 | Overlapping attempts get past the failure limits | **Confirmed**, Medium (Medium) | `login.go:108` checks finished failures only, and `Failed` counts after the answer (`login.go:145`), so every attempt in flight passes the check | **Fixed:** each attempt holds room in every budget it could fail (the address, the account at the address, the account from new addresses) until its outcome is counted. A full budget answers "Too many logins at the same moment. Please wait a moment, then try again." (code 30). An address that logged in to the account before holds no address room (players behind one shared address) | 20a0ae57 |
| A-04 | A late answer undoes Forget This Device | **Confirmed**, Low (Medium): it needs a slow answer, then Cancel and an untick or Forget, with the client left open on the login screen | `login-tokens.diff`: `keepDeviceToken` runs before the stale-request check and saves the token whenever the request was sent with Remember | Client chat 2 fixes it in its part F (its area): a forget counter, so a late token after a forget is never saved and is ended with `forgettoken`; test in deep-run. **Fixed** (client chat 2, 2026-10-07) | c4d4aa4c |
| A-05 | The login's 10 s deadline doesn't bound the main database reads | **Confirmed**, Low (Medium) | `account.go:64` (`QueryRow`) and `players.go:37` (`Query`) take no context, and the DSN has no timeouts. A stalled token login has already rotated its token, so 2 minutes later the copy check ends the device | **Fixed:** the login's context reaches `Authenticate` and `LoadPlayers`, and HTTP logins use the request's context, so a client that leaves stops the work. From the review: a token login now replaces its token only once the login is ready (the world's name checked before the token's transaction, the characters read inside it), and after the commit the session gets its own 3 seconds | 1b0970b2, 9102e0a7 |
| A-06 | One failed listener leaves the service alive | **Confirmed**, Low (Medium) | `main.go:39-50` waits for both servers. systemd's `Restart=always` acts only when the process exits, and the health check asks only the HTTP side (`cacheinfo`) | **Fixed:** either listener stopping ends the process with exit 1, and systemd starts both again | fc6ab45a |
| A-07 | A web page can send failed logins through a visitor's browser | **Confirmed**, Low (Medium, low confidence) | gin's `ShouldBindJSON` reads the body whatever its Content-Type, nginx forwards `/login.php` as it comes, and nothing checks `Origin`. Ten such requests block the visitor's address for 15 minutes; behind Cloudflare the fail2ban jail can't take hold. `/client-report` takes them too (its 3,000-a-day cap) | **Fixed:** a request carrying `Sec-Fetch-Site` other than `none` (every current browser sends it with a page's request) is refused (code 33) before anything counts. The Standard Client's requests were checked live first (2026-10-07, the owner's OK): Qt's own headers, no Sec-Fetch. **Correction (2026-10-07, 644d7c9a):** the first build also refused any `Origin`, on the belief that the Lunaris Client sends none (`protocolhttp.cpp:759-763`); its HTTP library adds one of its own to every request (`IXHttpClient.cpp:212-216`), so that build refused every Lunaris Client request (installed 03:46, rolled back 03:55). From that correction's review (aa26c8c1): an `Origin` of another host than the request's own, or `null`, is refused too, which covers browsers too old to send `Sec-Fetch-Site` and plain HTTP; the client's library writes the Origin of the address it calls, the host nginx passes on | 709e89a8, 644d7c9a, aa26c8c1 |
| X-01 (ours) | The engine logs an account's stored password hash when a password-mode login fails | ~~**Confirmed**, Low: our `authType = "session"` never runs that line~~ **Not in our build** (correction 2026-10-07, engine chat K: it carries Canary's fix #4143 since 2026-10-04, which logs the account id; I read the release source without the build's fixes) | `server/src/account/account.cpp:311` (stock Canary; f03 cleaned only the other login lines) | ~~Tracker row for the next engine chat: a one-line diff with the next engine build~~ None needed: corrected in the tracker by engine chat K (eba93027), which also added the test `x01_password_log.ps1` (0d0efdcf) | none |
| X-02 (ours) | An accent in the e-mail bypasses the per-account limits | **Confirmed**, Medium | `accounts.email` and `name` are `utf8mb3_general_ci`, where 'hero@...' = 'héro@...' (checked on MariaDB 11.4). The limiter keys the e-mail as typed (`failures.go:107`), so each variant is a new account to it and the same account to `Authenticate` | **Fixed:** the website takes ASCII only for both (`Validator.php:98`, `:132`; 0 non-ASCII rows), so the login server refuses any other character before any database read, answered and counted as a wrong e-mail or password, and gives the password check the trimmed e-mail the limits count | e8314062, 845133bb |
| X-03 (ours) | `account_sessions` has no index on `account_id` | **Confirmed**, Low | `SHOW CREATE TABLE`; Canary's `schema.sql` has none. A DELETE by account (the copy check, Log Out Everywhere, a password change) scans and locks every row, and holds up other logins' session inserts until it commits | **Fixed:** the login server adds the index at its start, online (`ALGORITHM = INPLACE LOCK = NONE`), giving up after 2 seconds on a busy table and trying again each round | 1effcb20 |
| B-01 | Off SHA-1, readers first | **Owner decision: D86** (2026-10-07: "Yes, before the beta") | The engine reads no password in session mode (`iologindata.cpp:33-36`). The website (`login.php:47`), the login server (`account.go:62`) and the token and session checks (`remember_tokens.go:134`, `account.go:162`) compare SHA-1 | The plan below, in its own chat before the beta (14 Nov): `deploy/PASSWORDS-ARGON2-CHAT-PROMPT.md` | D86 |
| B-02 | Cache the login screen's public data | **Later** | Each request runs a COUNT, the news query or a JSON file read; `HandleBoostedCreature` writes shared `Api` fields unlocked | Tracker row before the stress test (4-7 Dec) | tracker |
| B-03 | A connection and work budget for launch | **Partly a quick win** | The HTTP and gRPC sides each call `PullConnection`, 100 connections each (`connector.go:10`): up to 200, while MariaDB allows 151 (the default; install.sh sets none) | **Done now:** each pool capped at 30 (60 at most for both sides), idle ones closed after 5 minutes, and every connection's lock waits and statements end after 10 seconds (the DSN's session settings). Later: admission and measurements at the stress test. VIP first in the queue stays as decided (D78; g05 already uses real VIP, not the premium everyone has) | 02633c29 |
| B-04 | Credentials only to HTTPS, no redirects | **Later** (client area) | `protocolhttp.cpp:1154` follows redirects for every request, and `IXHttpClient.cpp:368-399` sends the POST body again to any Location, https to http too, up to 5 times. Our nginx never redirects `/login.php` | Tracker row; owner: client chat (told; not in its round). **Fixed in the client** (client chat 3, 2026-10-07): no redirect is followed, and a login, a token or a forget goes only over https or to 127.0.0.1 (`redirect-run.ps1` 30/30) | 251f5ff8 |
| B-05 | Login health metrics | **Later** | | Tracker row (Phase 6 monitoring) | tracker |
| B-06 | Retry information for players | **Partly done**, rest Later | The waits already say the minutes (`WaitMessage`); the Standard Client shows only its text | Tracker row: a countdown in the Lunaris Client (low) | tracker |
| B-07 | Lifecycle regressions | **Quick win**, with the fixes | `login-session-check.php:104` expects the old message: already recorded by the Astra 03 chat (tracker, its round-2 findings, item 2) | **Done:** the stale check fixed; new tests per fix (two rotations then the first token; a session insert held while the device ends; overlapping attempts; a stalled read), all in `deploy/tests/login-suite.ps1` with the Go tests. The forget race is client chat 2's. "An online player's name with a wrong session" is already `gamekey-check.php` (f01) | 983006bb |
| B-08 | Refuse the public OTServ game key | **Already done** | `install.sh:371-389` refuses the OTServ modulus, and any key other than the one the clients were built with. `build-ltc.ps1` stops a build for another address without our key; `patch-standard-client.ps1` | None: an engine check would add nothing the installer doesn't (D65) | |

## Handover for round 2 (Astra's answer: `04-login-r2.md`, saved 3b4b15de)

Round 2 goes to a new verify chat (the owner, 2026-10-07). What it can take from round 1:

- **The owner already answered Astra's question 1 (A-08): D94**, "Keep a 24-hour mark": a forgotten device keeps a
  hidden mark for 24 hours, so an old token is still caught as a copy; Forget This Device logs nothing else out.
- **Two findings are already in the tracker** (Phase 5, "Findings (Astra 04 verify chat)"): A-09 is item (12), the
  password pages ignoring a failed revocation; A-11 is item (6), a session that fails after the token's commit (the
  full fix there: the session inside the token's transaction, which also changes A-02's check).
- **Astra's question 2:** put `website/system/libs/pot/OTS_Account.php` (`save()`, `logAction()`) in the next extra zip.
- **8088:** client chat 3 runs Lunaris Client login tests through it; message it before any restart. An install ends
  with a real Lunaris Client login (lesson L36: `deploy\ltc\feasibility\deep-run.ps1 -Part login`, agreed with the
  client chat), the exe before kept beside it for a rollback.
- **Tests to build on:** `deploy/tests/p5_astra04.php` (a second connection holds a step while a revocation lands),
  `deploy/tests/p5_game_logins.php` (a held lock on the devices; one run at a time), the Go tests in
  `deploy/login-server-overrides/src`; runner `deploy/tests/login-suite.ps1`.

## B-01: the recommended way off SHA-1

1. **The engine needs nothing.** In session mode it never checks a password. Its own Argon2 format (`argon.cpp`:
   `$salt$hash`, costs from config.lua) isn't PHP's PHC string, so password mode stays as it is.
2. **Readers first.** The login server's `Authenticate` reads the stored hash and verifies by its scheme: 40 hex digits
   are SHA-1, `$argon2id$...` is Argon2id (`golang.org/x/crypto/argon2`, already in go.mod). It compares in constant
   time, with a dummy Argon2 check for unknown accounts. The website does the same with PHP's `password_verify` at every
   password check (login, change password, the admin panel). PHP 8.3 here has `PASSWORD_ARGON2ID`; the VPS's PHP is to
   be checked.
3. **Then every writer:** registration, change password, both lost-account resets, the admin panel, `install.sh`'s
   admin account, the bot accounts' setup.
4. **Rehash at the next password login** (website or login server) as one conditional UPDATE (`... WHERE id = ? AND
   password = <old>`). The same transaction moves the remembered devices' `password_check` to the new hash, so devices
   stay remembered. This happens before the session or token is made.
5. **Exact comparisons** for the new hashes in the token and session checks: no `EqualFold`, since Argon2's base64 is
   case-sensitive.
6. **Dormant accounts** keep SHA-1 until their next login. Six months after the launch, those still on SHA-1 could be
   asked to reset by e-mail.

Effort: one chat (M). Best before the beta (14 Nov), so beta accounts start on the new hash. The work factor is measured
on the VPS (about 50-100 ms a check), with a cap on parallel checks so a login flood can't use up the CPU.

## Tests and commits

Each fix's test failed on the code before it and passes after it. The live tests ran against a test copy of the login
server (ports 8288/9290, the same database) built from the commit before and from the fix.

| Commit | Fix | Tests (the code before) |
|---|---|---|
| 983006bb | B-07: `login-session-check.php` expects the copied-token words after the grace | the check itself (its old expectation failed on the current server) |
| c2a424c1 | A-01; `restore.sh` empties the sessions and devices | Go; `p5_astra04.php` A-01 (the build before answered the owner's first token as merely invalid and kept the thief's newest); `backup-restore-check.sh` 53/53 (2 fail before); runner `login-suite.ps1` |
| e8314062, 845133bb | X-02 | Go (accents and invisible characters, written as escapes); `p5_astra04.php` X-02 |
| 709e89a8 | A-07 | Go (`web_pages_test.go`); `p5_astra04.php` A-07 (code 3 before: the request reached the password check) |
| fc6ab45a | A-06 | `login-server-listener-check.ps1` (the exe before kept running with one server down) |
| 02633c29 | B-03 | Go (`connector_test.go`) |
| 1b0970b2 | A-05 | Go (a 3-second stall ends at a 0.2-second deadline; a client that leaves ends its login) |
| 20a0ae57 | A-03 | Go (25, 15 and 9 attempts held at the password check: all passed before; now 20, 10 and 5; every way out gives its room back) |
| 1effcb20 | A-02, X-03 | Go; `p5_astra04.php` A-02 (the build of the commit before kept the session and logged nothing; now code 32, no session, the log line) and X-03 (a scratch copy of the table without the index holds another account's insert 1 second, then refuses it; with the login server's own statement, through at once; the statement gives up after 2 seconds on a busy table) |
| e2f76edd | A-02 review: Log Out Everywhere | `p5_game_logins.php` (the file before fails 4 checks; now 42/42) |
| 9102e0a7 | A-05 review: the token replaced only once the login is ready | Go API tests (all three fail before: a character list that fails, a world mismatch with no database work, a good token's steps in order) |
| 644d7c9a | A-07 corrected: `Sec-Fetch-Site` alone | Go (the Lunaris Client's real header set, with its library's `Origin`: 33 before); `p5_astra04.php` A-07 (a cacheinfo request with those headers: 33 on the build before, answered now) |
| 4299a68b | the review of e2f76edd: each delete try waits at most 3 s; the test runs one at a time and writes its rows down first | `p5_game_logins.php` (a second connection holds the devices: 50 s and no note on the file before, 10 s and the "could not finish" note now; a second run during a first refuses to start) |
| d8d3166c | the same review: comments and check texts say what the code and tests show | comments only; the Go tests and `p5_astra04.php` pass |
| aa26c8c1 | the review of 644d7c9a: an `Origin` of another host, or `null`, is refused too | Go (an older browser's three requests reached the password check before; `originIsThisHost` on 11 cases); `p5_astra04.php` A-07 (an older browser's request: code 3 on the build before, 33 now) |

Adversarial reviews: each Critical-class change had one before its commit, except two. e2f76edd was reviewed right after, with 1effcb20 and 9102e0a7: no bug; its points are fixed in 4299a68b and d8d3166c, or are Low items in the tracker. 644d7c9a, the urgent A-07 correction (one condition removed), was tested against both clients' requests and reviewed right after its commit: no bug, and its one risk (older browsers, plain HTTP) is fixed in aa26c8c1, the rule that review proposed.

Installed on 8088 at 03:46 (build of 9102e0a7; the exe before kept as `login-server\login-server-before-astra04.exe`);
`login-suite.ps1` passed there, with a clean Canary log, but its clients are PHP: the first Lunaris Client login
(client chat 2's deep-run, 03:51) was refused, and 8088 went back to the exe before at 03:55 (lesson L36). The fixed
build (aa26c8c1) passed a real Lunaris Client login on the test server (client chat 2's deep-run, 83 of 83, 05:54) and
went on 8088 at 06:13:42, at the moment the client chat named: `login-suite.ps1` passed, Canary's and the login
server's logs clean. The exe before stays as `login-server\login-server-before-astra04.exe`.
