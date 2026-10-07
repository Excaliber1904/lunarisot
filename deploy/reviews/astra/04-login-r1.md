## Summary

- Remember-token replay protection can be bypassed after two rotations, and revocation can race with creation of a new game session.
- Concurrent login attempts exceed the intended failure budgets; delayed client responses can undo an explicit “Forget This Device.”
- Database deadlines and listener-failure handling need attention before launch load testing.
- The biggest opportunities are a staged SHA-1 migration, bounded login workload, and caching public login-screen data.
- Static review covered all 97 embedded files. No project code or tests were executed, and no files were changed.

## Part A

### A-01 · Critical · Two rotations erase the evidence needed to detect a stolen token

- File: `login-server/src/database/remember_tokens.go:224` and `:281` (`UseRememberToken`)
- Problem: The database remembers only the current token and its immediate predecessor. A second ordinary rotation overwrites `previous_id`, so presenting an older stolen token no longer identifies its device chain and does not invoke the promised revocation.
- Trigger: An attacker obtains a current token `T0` and its account identifier. Before the owner next logs in, the attacker exchanges `T0 → T1`, then `T1 → T2`. When the owner presents `T0`, neither lookup finds it: the function returns `ErrRememberTokenInvalid` at line 230, leaving the attacker’s `T2` and game sessions valid.
- Impact: A copied credential can maintain account access despite the owner’s subsequent use of the copied token. This requires prior token theft; it is not a way to guess tokens.
- Fix: Retain a hash-only record of spent tokens associated with their device chain until that chain’s hard expiry. Recognized reuse outside its original grace period/address must revoke the chain and applicable sessions. Bound history growth by requiring password authentication when the bound is reached, rather than silently discarding replay evidence. Preserve each predecessor’s original grace deadline.
- Confidence: High.

### A-02 · Critical · An in-flight token login can create a session after its device was revoked

- File: `login-server/src/database/remember_tokens.go:288` (`UseRememberToken`); `login-server/src/api/login.go:234` (`loginWithToken`); `login-server/src/grpc/login.go:46` (`BuildAccountLogin`); `login-server/src/database/account.go:159` (`insertSession`)
- Problem: Token validation/rotation commits before game-session creation. The later session transaction checks whether the password changed, but not whether the token’s device chain was revoked in the intervening time.
- Trigger: Request A uses `T0`, commits its rotation, and pauses before session insertion. Request B presents `T0` from another address; it finds the predecessor, deletes the device chain and all account sessions, and commits. Request A then inserts a fresh session because the account password is unchanged.
- Impact: A copied-token holder can receive a new 24-hour game session after the reuse protection has reported that the device and account sessions were ended.
- Fix: Make token validation, rotation and session issuance one transaction. Alternatively, carry the authenticated chain into session creation and revalidate its existence while holding the same account/device locks used by revocation. The check and insertion must be atomic relative to revocation; checking the chain before starting the session transaction is insufficient.
- Confidence: High.

### A-03 · Medium · Concurrent requests bypass the intended failed-login budgets

- File: `login-server/src/api/login.go:108`, `:132`, `:145` (`loginAccount`); `login-server/src/api/limiter/failures.go:149` and `:170` (`Blocked`, `Failed`)
- Problem: Admission checks only completed failures. It reserves no capacity for authentication requests already running, so many overlapping requests can all pass before any failure is recorded.
- Trigger: From unfamiliar addresses, submit 21 simultaneous password attempts for one account and delay their authentication responses until all have entered the checker. All 21 are checked despite the account-wide budget of 20. If the first 20 fail and the last succeeds, the last still receives a session and becomes a known address after the account-wide block has been established. A single address can similarly admit overlapping attempts up to its request-rate allowance.
- Impact: Credential guessing gets more attempts than the configured policy promises, particularly during slow database responses. This is an overlap-dependent bypass, not unlimited sustained guessing from one address.
- Fix: Atomically reserve bounded in-flight authentication capacity alongside the failure counters. Count pending attempts when admitting requests, release reservations on every completion/error path, and preserve the intended known-address and valid-token exceptions. A check after password verification alone does not prevent excess guesses.
- Confidence: High.

### A-04 · Medium · A delayed response can undo “Forget This Device”

- File: `deploy/ltc/fixes/login-tokens.diff:214`, `:347`, `:373`, `:403` (`forgetDevice`, `tryHttpLogin`, `keepDeviceToken`, `onHttpLogin`)
- Problem: A request captures the Remember preference when submitted. Its eventual response can persist a token using that old preference, before the stale-request check, even if the player explicitly opted out afterward.
- Trigger: On a fresh device, check Remember and submit a valid password login. Delay the response, cancel, then untick Remember or choose Forget This Device. No token exists locally yet, so the forget action cannot revoke it. Deliver the successful response: `keepDeviceToken` saves the newly issued token.
- Impact: Reusable account credentials remain on a computer the player explicitly asked to forget. The token is still protected by DPAPI, but it remains usable within that Windows user context.
- Fix: Maintain a per-host forget generation, capture it in each request, and increment it on explicit forget/untick. If the generation changed, revoke any returned token and never save it. Do not increment it for ordinary Cancel: retaining a rotated token after cancellation is intentional and useful.
- Confidence: High.

### A-05 · Medium · The ten-second login deadline does not bound the main database reads

- File: `login-server/src/database/account.go:64` (`Authenticate`); `login-server/src/database/players.go:37` (`LoadPlayers`); `login-server/src/api/login.go:130` and `:206` (`loginAccount`, `loginWithToken`)
- Problem: Credential and character queries use `QueryRow`/`Query` without the supplied login context. The password HTTP request can time out while its gRPC database work continues; the token path can remain stuck directly inside `LoadPlayers`, despite its expired context.
- Trigger: A database stall, metadata lock or blocked connection holds one of these reads beyond ten seconds. Additional requests exhaust the corresponding pool and accumulate waiting work whose database calls also lack cancellation.
- Impact: A temporary database problem can produce a longer login outage and retained requests/connections. A token may already have rotated before the character query stalls, further complicating recovery.
- Fix: Pass the caller’s context through `LoadAccount`, `Authenticate`, `LoadPlayers` and their queries, using `QueryRowContext`/`QueryContext`. Derive HTTP login contexts from `c.Request.Context()` so disconnected callers cancel work too. Apply bounded contexts to the public data queries as well.
- Confidence: High.

### A-06 · Medium · One failed listener leaves the service alive but unusable

- File: `login-server/src/main.go:32`, `:39`, `:49` (`main`, `startServer`)
- Problem: If either HTTP or gRPC `Run` fails, the code logs the error and completes only that goroutine’s WaitGroup slot. The other listener keeps the process alive indefinitely.
- Trigger: Start the service while its HTTP port is occupied but its gRPC port is free, or vice versa. One listener fails to bind, while the other continues running.
- Impact: Logins fail while process-based supervision still sees a running service. A supervisor configured to restart failed processes cannot repair this condition from the exit status.
- Fix: Treat unexpected termination of either required listener as failure of the service: stop the sibling listener and exit nonzero. Keep intentional shutdown separate. Readiness should require both endpoints.
- Confidence: High for the process behavior; the omitted deployment health checks may provide additional recovery.

### A-07 · Medium · The login handler accepts requests that can lock out a visiting browser’s network

- File: `login-server/src/api/api.go:69` (`Initialize`); `login-server/src/api/login.go:56`, `:145` (`login`, `loginAccount`)
- Problem: Removing CORS does not prevent a browser from sending simple cross-origin requests. The handler explicitly parses JSON without requiring a JSON content type or checking `Origin`, so a third-party page can submit authentication failures through a visitor’s address.
- Trigger: If nginx forwards these requests unchanged, a hostile page sends ten sequential `fetch` requests to the login endpoint using `method: "POST"`, `mode: "no-cors"` and a string body such as `{"type":"login","email":"random1@example.invalid","password":"bad"}`, changing the nonexistent email each time. These can be sent as `text/plain` without a CORS preflight. The attacker does not need to read the responses.
- Impact: The visitor’s network reaches the address-wide failure limit, preventing new password and token logins for 15 minutes. Other players sharing that public address are affected too; existing game connections need not disconnect.
- Fix: Before authentication, reject any present `Origin` that is not explicitly permitted, including an unapproved `null` origin. Preserve native clients that omit `Origin`. Requiring `application/json` is another useful boundary after verifying both clients’ actual headers.
- Confidence: Low for deployed exploitability. The API path accepts this input, but the missing nginx configuration may already reject it. Confirm the ingress behavior before treating this as a production vulnerability.

## Part B

### B-01 · Impact High · Effort M · Migrate SHA-1 with dual readers before changing writers

- What: Move to a salted, slow password verifier through a staged migration. Argon2id is the proposed target, conditional on verifying compatibility with the installed PHP and engine implementations.
- Why it helps: It substantially increases the cost of offline password guessing after a verifier leak. The supplied engine already attempts Argon2 before SHA-1 in `engine-patched/src/account/account.cpp:288`; the missing Argon2 implementation determines whether it accepts the exact encoding chosen for PHP and Go.
- How:

  1. **Establish one interoperable format first.** Confirm the engine’s Argon2 variant, PHC-string parsing and parameters; PHP’s available password algorithms; and the database column width. Make room for complete encoded verifiers, commonly with a 255-character column. Agree on exact cross-language test vectors, including non-ASCII passwords. Preserve the existing password byte encoding—do not introduce trimming or Unicode normalization during migration.

  2. **Deploy dual readers everywhere while all writers still produce SHA-1.**

     | Component | Transitional reader | Transitional writer |
     |---|---|---|
     | Website | Strictly identified legacy SHA-1 or the agreed modern verifier | Initially SHA-1 |
     | Go login server | Fetch stored verifier, identify its scheme, verify in application code | Initially unchanged |
     | Engine password mode | Both formats, proven against the same vectors | Can remain read-only for passwords |
     | Both clients | Existing HTTPS login and game protocol | No client-side hashing change |

     In Go, the current `WHERE ... AND password = ?` authentication query must become an account lookup followed by scheme-specific verification. Use a dummy modern verification for nonexistent accounts so the new implementation does not create an obvious account-existence timing distinction.

  3. **Only after every reader supports both formats, change every password writer.** Registration, password changes, recovery/reset flows and any account-management utilities must all write the modern format. A leftover SHA-1 writer would continually reverse the migration.

  4. **Upgrade at verified plaintext login.** After successfully checking a legacy password through the website or Go login service, compute the modern verifier and replace the old one with a compare-and-swap or equivalent locked check. If another request changed the credential meanwhile, do not overwrite it. Complete this before issuing the new session/device token.

  5. **Update the race protections to use the real stored verifier.** `api/login.go:161` currently reconstructs SHA-1 when requesting a remembered token. Replace that assumption with the actual verifier/authentication version established by the login, carried internally or revalidated under lock. `database/account.go:162` and `remember_tokens.go:134` must not compare modern, case-sensitive verifier strings with `EqualFold`. Preserve legacy hex compatibility only where appropriate.

  6. **Choose explicit remembered-device behavior during rehash.** `password_check` is bound to the stored hash string, so merely changing its encoding invalidates existing device checks. The smallest safe policy is a one-time, intentional remembered-device reset for that account, with the current successful password login issuing its replacement token. If preserving other remembered devices is required, update only checks valid against the old verifier inside the same account transaction. Actual password changes must still revoke them. Token-only logins cannot upgrade SHA-1 because they do not have the plaintext password.

  7. **Handle dormant accounts deliberately.** Keep dual reading during an announced transition period. Accounts still using SHA-1 afterward should require the established recovery/reset process; retain their characters, purchases and balances. Existing SHA-1 values cannot be transformed into a normal Argon2id-of-password verifier without the password. Once modern hashes exist, rollback must retain modern readers—even if opportunistic rehashing is temporarily disabled.

  Bound concurrent modern-hash verification separately from database connections and select the work factor through measurements on the target host.
- Fits our rules? Yes, using the existing Go `x/crypto` dependency and compatible existing PHP/engine support. Any missing algorithm support or required dependency needs the owner’s approval before proceeding.

### B-02 · Impact High · Effort S · Cache public login-screen data

- What: Briefly cache online counts, news, boosted creature/boss information and parsed event schedules.
- Why it helps: Launching clients request shared information that currently causes repeated database reads or file parsing. A shared 5–15 second cache would reduce each continuously requested data family to roughly 4–12 refreshes per minute per service instance.
- How: Add a small cache with one concurrent refresh in `database/client_services.go`, `database/creature_boost.go` and `database/event_scheduler.go`. Cache successful results and allow a bounded last-known-good response during transient failures. Store the boosted creature/boss pair as one synchronized snapshot: the current handler mutates shared `Api` fields without synchronization. Keep authentication and account-specific responses outside these caches.
- Fits our rules? Yes. Standard-library changes, no new service or dependency.

### B-03 · Impact High · Effort M · Give launch traffic an explicit connection and work budget

- What: Bound total login work and budget database connections across the login service, engine and website.
- Why it helps: HTTP and gRPC each call `PullConnection`; each pool allows 100 open connections. That is up to 200 login-service connections, not a single shared allowance of 100. A per-address request limiter does not bound aggregate work from thousands of players.
- How: Make each pool’s limit explicit and size their combined allowance against the deployed MariaDB budget. Add bounded admission for active authentication work and modern-hash workers; reject excess work promptly with the existing HTTP-200 login-error envelope. Measure pool waits, completion rates and tail latency during the planned stress test.

  Use the existing game waiting list for world capacity. For launch, favor predictable FIFO behavior over a new VIP queue implementation. If VIP priority is retained or added, derive it from actual VIP entitlement—not `freePremium`, which applies to everyone—and cap its advantage so other players cannot starve.
- Fits our rules? Yes. This is targeted capacity protection; it does not require another database, message broker or framework.

### B-04 · Impact High · Effort S/M · Enforce a credential-specific HTTPS destination policy

- What: Make credential-bearing requests reject insecure destinations and unsafe redirects explicitly.
- Why it helps: The supplied fixes remove the old HTTPS-to-HTTP retry and enable certificate validation. A separate destination policy protects those gains against future URL or redirect changes.
- How: In the login path, allow HTTPS in production and plain HTTP only for literal loopback development addresses. Reject redirects for credential-bearing POSTs, or permit only explicitly approved same-origin HTTPS redirects. Inspect the complete `protocolhttp.cpp` and underlying redirect implementation before claiming this is already enforced: the supplied diff does not show it. Apply the same destination rule to `forgettoken`.
- Fits our rules? Yes. Lua can validate the starting URL; if redirect enforcement is unavailable there, one small C++ HTTP change is justified.

### B-05 · Impact High · Effort S/M · Measure login health without logging credentials

- What: Add operational measurements that distinguish overload, bad credentials, token problems and dependency failures.
- Why it helps: “Login failed” alone cannot tell the owner whether players are mistyping passwords, the database is stalled, a deployment broke gRPC, or rotation failures are increasing.
- How: Record aggregate counts by request type and result code, authentication latency, active/pending requests, database pool waits, token-reuse events and report refusals by quota. Make readiness verify both listeners and essential database operations. Keep metrics local or access-controlled. Do not use email, token, session key or arbitrary request text as labels.
- Fits our rules? Yes. Existing logging and Go’s standard library are sufficient; no monitoring dependency is required.

### B-06 · Impact Medium · Effort S · Give players actionable retry information

- What: Distinguish temporary service trouble, rate-limit waits, expired remembered login, maintenance and world capacity.
- Why it helps: Clear recovery instructions reduce repeated login attempts and support requests during launch or server saves.
- How: Preserve the Standard Client’s recognized response structure and existing HTTP-200 refusal behavior. For Lunaris Client responses, add machine-readable retry timing where appropriate and display a countdown instead of encouraging immediate retries. Preserve the remembered credential on temporary failures; clear it only for a definitive invalid/revoked-token result. Obtain maintenance/full-world status from an authoritative source rather than treating every network failure as one of those states.
- Fits our rules? Yes. Small Go/Lua changes, compatible with both clients.

### B-07 · Impact High · Effort M · Add the exact lifecycle regressions the current tests miss

- What: Extend the existing tests around token lineage, revocation, request overlap and client persistence.
- Why it helps: Most current token tests mock one operation at a time. They confirm individual SQL sequences but cannot demonstrate that a sequence of rotations or concurrent transactions preserves the security invariant.
- How: Add these specific cases:

  - `T0 → T1 → T2`, then replay `T0`: the attacker’s chain and applicable sessions must end.
  - Pause a successful token exchange after validation; revoke its chain; resume session creation: no surviving session may result.
  - Hold concurrent password-check responses and verify that pending plus failed attempts obey the chosen admission budget.
  - Delay the first remembered-login response; explicitly forget; release it; restart the client: no remembered device remains.
  - Delay a database read past cancellation and verify that both password and token paths release their work.
  - Send an invalid session naming an already-online victim: the victim must remain connected.
  - Exercise legacy and modern password vectors through website, Go, engine password mode and both clients.

  Also update `deploy/tests/login-session-check.php:104`: its expired-predecessor case still expects the old generic token message, while the implementation now returns the copied-token warning. Prefer stable error-code and state assertions, with separate checks for intended wording.
- Fits our rules? Yes. These are targeted security and compatibility cases using the existing test stack.

### B-08 · Impact Medium · Effort S · Reject accidental deployment of the public OTServ game key

- What: Extend the game-key startup check beyond “a key loaded successfully.”
- Why it helps: `f04` prevents starting without a key, but a valid copy of the publicly known OTServ key can still load. An accidental old bundle would therefore undo the intended confidentiality improvement.
- How: Compare the loaded public modulus against the known stock modulus and refuse it for Lunaris production. Log only a public-key fingerprint. Have packaging checks compare that fingerprint with the modulus patched into the Standard Client and configured for the Lunaris Client. Keep private key material out of logs and review packs.
- Fits our rules? Yes. A small extension to the existing startup/key checks; no claim that the currently deployed key is wrong.

## Questions and files I need

1. **Complete engine session and first-packet handling:** `account_repository_db.cpp`, `account_info.hpp`, the full patched `protocolgame.cpp`, and the relevant RSA backend. These are needed to verify session lookup/hash/expiry behavior, character ownership, challenge validation and authentication-before-disconnect ordering beyond the supplied diffs.

2. **Sanitized deployed ingress configuration:** the nginx login/report locations, forwarded-IP handling, relevant Cloudflare-origin restrictions, firewall rules and listener bind settings. This determines whether address spoofing or direct gRPC access is possible and whether A-07 is already blocked. Please omit credentials and unrelated configuration.

3. **Password migration dependencies:** the engine’s `security/argon.*`, schema definitions for account identity/password and session columns, and the website’s actual password verification, registration, change and recovery helpers. These establish compatible verifier encoding, schema capacity and every writer that must change.

4. **Complete client HTTP request and redirect code:** patched `protocolhttp.cpp` plus the relevant IX redirect implementation/options. This is needed to verify that a credential-bearing POST cannot be redirected to HTTP or another origin.

5. **Client settings persistence implementation:** the OTML writer/parser, `ServerList` implementation and a synthetic saved-settings fixture. `lunarisDevice` uses a raw URL as a node key, while the research notes describe colon-sensitive OTML tags. The omitted code may encode this correctly; I cannot establish persistence behavior from the diff alone.

6. **Website revocation transactions:** the implementations of Log Out Everywhere, password-change session cleanup and device revocation. These are needed to extend the A-02 ordering analysis across website-triggered revocation without assuming how those transactions work.

7. **Sanitized service supervision and database capacity settings:** the login service unit, health-check/restart logic, MariaDB connection budget and engine/PHP pool allowances. These determine whether A-06 has an external recovery mechanism and provide the numbers needed to size launch admission safely.
