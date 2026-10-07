Round 2 for zip 04-login. Thank you: all seven of your problems were real (two narrower than your traces), and we found
three more ourselves (X-01 to X-03 below; X-01 turned out to be fixed in our engine build already). All are fixed with
tests, A-04 and B-04 in the Lunaris Client by its own chats (the client's files come with zip 05). The attached
`LunarisOT-04-login-extra1.zip` (the same files as one text file: `LunarisOT-04-login-extra1.txt`, if the zip does not
open) holds the fixed files and the website pages you asked about (list at the end). Its `00-BRIEF.md` is the same
brief as before; the answer format is unchanged.

## First: stay inside the attachments, and change nothing on this computer

- **Read only the files in the attachments of this chat** (the zip-04 export from round 1 and this extra1), even when
  your tools can reach more: some files on this computer are secrets. Where a file is in both, extra1 wins.
- **Never create, change, move or delete any file or folder on this computer, and never run anything there** (no
  program, script, test, shell or git command): other work is going on in that folder right now.
- **Answer in this chat only**, as text (no files written anywhere).
- If you need a file that is not attached, ask for it at the end; it comes in the next extra zip.

## Not in this round (other reviews cover these)

- **Website accounts (zip 03, finished):** the website's own login lock, sign-up, recovery and the admin pages.
- **Payments (zip 02):** coins, VIP time, the payments plugin.
- **The Lunaris Client (zip 05, later):** its code beyond the login request (A-04 and B-04 are on its list already).
- **The engine (zip 06, later)** and **the server setup (zip 01):** nginx, `install.sh`, backups.

## Our verdicts on round 1

Severity is ours, on the brief's scale. Each fix has a test that failed on the code before it.

- **A-01: Confirmed (Medium; it needs a stolen token first, which the client keeps with Windows' DPAPI).** Reproduced on
  the real database: after T0 -> T1 -> T2, the owner's T0 got "Please log in with your password again." while T2 and
  the account's sessions stayed. Fixed without a spent-token table: a token is now its device's chain (32 hex digits)
  plus 32 random ones, so any older token of a device that still exists is a copy. The device ends, and every game
  session of the account, with the copied-token words; a copy offered for another e-mail ends nothing; the device's
  last address and time are logged. From our own review: a restore now empties the sessions and devices, since a
  restored device row would make every newer token look copied. A known trade-off: two client windows on one PC
  (multi-client is allowed) share the saved token, so a stale window's older token now ends the device too, a false
  alarm; the client will re-read its token right before each token login.
- **A-02: Confirmed (Low: a race of milliseconds).** Reproduced deterministically: a second connection held the
  login's session insert while the device and sessions were deleted as Log Out Everywhere does, and the old code kept a
  24-hour session. Fixed: the session's transaction reads, after its insert, whether the device's new token still
  exists (a plain read: both revocations end the device first, then the sessions; the account row is locked first, as
  before, so it can't deadlock with the copy check). If it's gone: no session, code 32, a log line. From our review:
  Log Out Everywhere now tries a deadlock with a token login again and says when it could not finish (it logged the
  error and still said everything had ended).
- **A-03: Confirmed (Medium).** 25, 15 and 9 overlapping attempts all reached the password check (budgets 20, 10 and
  5). Fixed: each attempt holds room in every budget it could fail until its outcome is counted; a full budget answers
  "Too many logins at the same moment. Please wait a moment, then try again." (code 30). An address that logged in to
  the account before holds no address room (players behind one shared address).
- **A-04: Confirmed (Low).** The client's code: fixed by its own chat with a forget counter (a late token after a
  forget is never saved, and is ended with `forgettoken`).
- **A-05: Confirmed (Low).** Fixed: both reads take the login's context, derived from the request, so a client that
  leaves stops the work; a cancelled read counts as the database's trouble, never as a wrong password; the login
  screen's reads end after 5 seconds. Its review found more: a token login that failed after its new token was
  committed left the client a replaced token, which looked copied two minutes later. Now the world's name is checked
  before the token's transaction, the characters are read inside it before the new token is written, and after the
  commit the game session gets its own 3 seconds.
- **A-06: Confirmed (Low).** Fixed: either listener stopping ends the process with exit code 1, and systemd starts both
  again.
- **A-07: Confirmed (Low).** Fixed: a request carrying a `Sec-Fetch-Site` other than `none` is refused (code 33) before
  anything is counted. Your suggested `Origin` rule broke our own client: its HTTP library (IXWebSocket) adds `Origin:
  <scheme>://<host>:<port>` of the request's own address to every request, so our first build refused every Lunaris
  Client request until we rolled it back. Now `Sec-Fetch-Site` decides for current browsers, and an `Origin` of
  another host than the request's own, or `null`, is refused too (older browsers, plain HTTP); the client's Origin is
  the address it calls, the host nginx passes on. The Standard Client sends neither header (its requests recorded
  live). Left (tracked): nginx's `limit_req` still counts a page's requests.
- **X-01 (ours, withdrawn):** Canary's release source logs the stored hash when a password-mode login fails
  (`account.cpp`), but our engine build already carries Canary's own fix (#4143), which logs the account id; and our
  session mode never runs that line.
- **X-02 (ours, Medium):** `accounts.email` and `name` are `utf8mb3_general_ci`, so "héro@..." logged in as "hero@..."
  under a fresh limiter key, around the per-account limits. The login server now takes printable ASCII only, as the
  website makes them, and gives the password check the trimmed e-mail the limits count.
- **X-03 (ours, Low):** `account_sessions` had no index on `account_id`, so every revocation locked the whole table and
  held up other accounts' session inserts until it committed. The login server makes the index at its start, online.
- **B-01: Accepted, as the owner's decision:** your order (readers first, then writers, a rehash at login, dormant
  accounts later), in its own chat before our beta.
- **B-02: Later** (before our stress test): caching, the boosted creature's unlocked writes, `config.lua` read twice
  per login.
- **B-03: Done in part:** each pool is capped at 30, idle connections close after 5 minutes, and every connection's lock
  waits and statements end after 10 seconds. VIP first in a queue already uses real VIP (an owner decision). Admission
  is measured at the stress test.
- **B-04: Confirmed, fixed in the client:** it followed redirects for POST, https to http too. Now it follows none, and
  sends a login, a token or a forget only over https or to the computer itself.
- **B-05, B-06: Later** (monitoring; a countdown in the Lunaris Client).
- **B-07: Done** with each fix. Your stale check is fixed, and "an online player's name with a wrong session" already
  had a test.
- **B-08: Already done:** the installer refuses the OTServ modulus, and any key other than the one the clients were
  built with.

## Answers to your questions

1. **Engine sessions:** session mode only. The engine finds the account by `account_sessions.id` = SHA-256 of the key
   (a legacy SHA-1 form too), refuses an expired one, then requires the character to belong to that account. The
   challenge and the account check both come before f01's "already logged in" kick. Password mode, where `argon.cpp`
   would run, is not used.
2. **Ingress:** nginx is the only way in for `/login.php` and `/client-report`.
   - It allows 120 requests a minute plus a burst of 40 per address, and a body of 16 KiB.
   - It sets X-Real-IP and X-Forwarded-For to the address it saw. Behind Cloudflare, `real_ip` takes
     CF-Connecting-IP from Cloudflare's ranges only.
   - The login server trusts forwarded headers from loopback only.
   - HTTP and gRPC listen on 127.0.0.1, and the firewall opens only SSH, 80, 443, 7171 and 7172.
3. **Passwords:** `accounts.password` is `varchar(255)`. The website's `encrypt()` (`functions.php`, attached) is plain
   SHA-1. The engine's Argon2 format is not PHP's, and session mode never reaches it. The website's login, change and
   reset pages are attached.
4. **Client redirects:** see B-04 (`protocolhttp.cpp` sets `followRedirects = true`; IXWebSocket sends the body again
   to any Location).
5. **OTML:** the parser has a rule for keys that start with `http://` or `https://`, so `lunarisDevice` keyed by the
   login URL saves and loads like upstream's ServerList.
6. **Website revocation:** `GameLogins::endAll` deletes the devices, then the sessions, each its own statement, and
   every password change calls it. A-02's check covers it; the file is attached, with its new retry.
7. **Supervision:** systemd `Restart=always`. A health check asks the HTTP side every minute and alerts. MariaDB has the
   default 151 connections; PHP-FPM uses the default pool.

## Test results

- Go: every package passes. The new tests cover token chains, a copy for another e-mail, the session's device check,
  a token kept on a failed login (and a refused token never prepared), overlapping attempts, every login giving its
  room back, ASCII names, web pages, a stalled read, a client leaving, the pool and session limits, and the index.
- Live (`p5_astra04.php`, 27 checks): through a test copy of the login server on the real database, the build before
  each fix fails its section (A-01, X-02, A-07, A-02); a scratch copy of `account_sessions` shows the lock without the
  index; A-07 now also replays the Lunaris Client's real headers. All pass on the fixed build.
- Also: `login-session-check.php`, `login-server-listener-check.ps1`, `backup-restore-check` (53 of 53),
  `p5_game_logins.php` (42 of 42).

## The extra zip's files

The login server (`deploy/login-server-overrides/src/`): `main.go`, `api/api.go`, `api/login.go`,
`api/limiter/failures.go`, `database/account.go`, `database/remember_tokens.go`, `database/players.go`,
`database/connector.go`, `database/client_services.go`, `grpc/login.go`, and their tests (`api/*_test.go`,
`api/limiter/attempts_test.go`, `database/remember_tokens_test.go`, `database/connector_test.go`,
`database/client_services_test.go`, `grpc/login_context_test.go`). The live tests: `deploy/tests/p5_astra04.php`,
`login-suite.ps1`, `login-session-check.php`, `login-server-listener-check.ps1`, `backup-restore-check.sh`,
`p5_game_logins.php`; `deploy/linux/restore.sh`. The website: `plugins/lunaris-site/lib/GameLogins.php`,
`plugins/lunaris-site/pages/game-logins.php`, `system/pages/account/login.php`, `change-password.php`,
`lost/email/set-new-password.php`, `lost/recovery-key/step-3.php`, `system/functions_custom.php`,
`system/functions.php` (`encrypt()`), `system/src/RateLimit.php`.

Round 2: only new findings or corrections, same format, numbering on from A-07/B-08 (X-01 to X-03 are ours, not yours
to continue). Look harder at: our fixes (the device chain and its copy check, the session's device check, the
attempts' room in the limiter, the token replaced only once the login is ready), what a stolen token or session key
still allows and for how long, the website's revocations racing the login server, and the error paths after a commit.
