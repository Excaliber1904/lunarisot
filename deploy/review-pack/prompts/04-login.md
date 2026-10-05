# Area 04: Game login: the login server, game keys and client login

**Why now:** every player passes through this at 00:00 on launch night, and account theft starts here.

## What is in this zip

The whole Go login server as we build it (`login-server/`: opentibiabr/login-server with our changed files on top,
including the failure limiter, "remember me" tokens and the client problem-report upload), our list of login-server
changes (`tracker/PATCHES-login-server.md`), the engine's login-related C++ diffs (`deploy/canary/fixes/f0*.diff`) and
the engine files they touch as built (`engine-patched/`), the Lunaris Client's login pieces (the login-token diff,
`rsa.lua`, `keys.lua`, and the C++ diffs for HTTPS trust and DPAPI token storage), the game-key and Standard Client
patch scripts, PHP helpers that speak the game protocol, the login tests, and our research notes
(`CLIENT-LAUNCH-RESEARCH.md`).

Flow in short (15.11): the client sends account and password (or a remember-me token) over HTTPS to the login server
and gets the character list plus a session key; then it connects to the game server, encrypting its first packet
with the server's RSA public key. We found that the widely used OTServ RSA key is public, and we added our own game
key (`f04-game-key-required.diff`, `new-game-key.ps1`).

## Reading order

1. `tracker/PATCHES-login-server.md`
2. `login-server/src/api/login.go`, `api/api.go`, `api/limiter/`, `database/account.go`,
   `database/remember_tokens.go`
3. `login-server/src/api/client_report.go`
4. `deploy/canary/fixes/f01-*.diff` to `f04-*.diff`, then `engine-patched/`
5. `deploy/ltc/fixes/login-tokens.diff`, `deploy/ltc/client/modules/client_launch/rsa.lua` and `keys.lua`,
   `deploy/ltc/cxx/c2-https-trust.diff`, `c4-dpapi.diff`
6. `deploy/new-game-key.ps1`, `deploy/patch-standard-client.ps1`, `setup/tibia-protocol.php`
7. the tests and `CLIENT-LAUNCH-RESEARCH.md`

## Part A: hunt for

- Brute force and credential stuffing: does the limiter really hold? The real client IP behind a proxy
  (`X-Forwarded-For` spoofing would bypass every limit), per-account vs per-IP limits, account enumeration through
  different errors or timing.
- Remember-me tokens: storage (hashed?), expiry, rotation, theft and replay, logout everywhere.
- Session keys between the login server and the game server: guessable, reusable, bound to the account?
- What an attacker can do with the public RSA key, and whether our game key closes it for both clients.
- The problem-report upload: size limits, disk filling, path traversal, decompression bombs, abuse without an
  account.
- Secrets, passwords or tokens in logs; timing-unsafe comparisons; the gRPC endpoint's exposure.
- Client side: DPAPI token storage, HTTPS trust (`c2`), anything that sends a password where a token would do.

## Part B: improvements we would like your view on

- Surviving launch night: thousands of logins in the first minutes (database load, connection limits, a login
  queue, VIP login priority).
- **A safe way off SHA-1 password hashes** (the website review, zip 03, handed this question here as its B-08):
  accounts store unsalted SHA-1 (MyAAC's `encrypt()`, `database_encryption` 'sha1'), and the website, this login
  server and the engine (password-mode logins) compare against it. Propose the order of steps that keeps every login
  working (website, login server, engine, both clients), what each side must read and write meanwhile, how existing
  hashes move (rehash at the next login?), and what happens to accounts that never log in again.
- Clearer error messages for players (wrong password vs server full vs maintenance).
- Login metrics and alerts.

## Out of scope here

The website's own login (zip 03), the client's update channel (zip 05).
