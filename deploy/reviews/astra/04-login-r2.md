Summary
Four source-supported findings remain: a bypass of A-01’s copy response, incomplete password-change revocation reporting, and two token-login failure cases.
The most significant consequence is a previously stolen game session remaining usable for its remaining 24-hour lifetime.
Reviewed the supplied extra1 export and its tests statically; no project code or tests were executed and no files were changed.
The original round-1 export was unavailable. Paths and line numbers below refer to files within extra1.
Part A
A-08 · Medium · A token thief can forget the device while keeping its game session

* File: `deploy/login-server-overrides/src/database/remember_tokens.go:379` (`ForgetRememberToken`), `:279` (`UseRememberToken`); `deploy/login-server-overrides/src/api/login.go:84`.
* Problem: A-01’s copy detection depends on the device row still existing. `forgettoken` deletes that row—including the chain used to recognize older tokens—but leaves the account’s game sessions intact.
* Trigger: A thief possessing T0 and its account identifier logs in, receiving T1 and game session S1. After that login completes, the thief sends `{"type":"forgettoken","token":"<T1>"}`. When the owner subsequently presents T0, all three lookups—current token, previous token, chain—miss. Line 288 returns an ordinary invalid-token error; the session-deleting copy response never runs.
* Impact: S1 survives for the remainder of its 24-hour lifetime, despite the owner trying the copied token. The device’s last-address evidence also disappears. A successful password-change revocation or Log Out Everywhere still removes S1. This requires the same stolen-token prerequisite as A-01, but no race.
* Fix: Make forgetting a device revoke its associated game sessions before discarding the evidence needed for copy detection. With the current schema, the smallest implementation is a transaction that locks the device/account consistently with `UseRememberToken`, deletes the device, deletes the account’s sessions, and commits. That changes Forget This Device to invalidate game-login keys across the account; if that is unacceptable, retain a revoked-chain record until the surviving sessions expire, or associate sessions with devices. Preserve the account-identifier check if chain knowledge alone must not authorize account-wide session deletion. Add the exact login → forget → owner retry regression and assert S1 is gone.
* Confidence: High.

A-09 · Medium · Password changes still hide failed game-session revocation

* File: `website/plugins/lunaris-site/lib/GameLogins.php:91` (`endAfterPasswordChange`); `website/system/functions_custom.php:324` (`tibiaot_end_game_logins`); `website/system/pages/account/change-password.php:95`.
* Problem: The explicit Log Out Everywhere page now handles `endAll()`’s `failed` result correctly. Password-change callers discard it, and Change Password unconditionally states: “Every remembered device and game login was logged out.” This is a narrower correction to the failure-reporting portion of A-02.
* Trigger: Hold an existing, unexpired `account_sessions` row locked in another transaction, without locking the account row. Change the password while holding that lock across all three session-deletion attempts. The password update and device deletion can succeed, while session deletion returns `failed: true`. The helper ignores that result and the page reports complete logout.
* Impact: A previously stolen session key remains usable until its original expiry—potentially almost 24 hours—while the owner believes changing the compromised password removed it. The token password check does not protect an already-issued game session.
* Fix: Return the revocation result through both helpers and handle it in Change Password and both reset flows. Preserve the successful password change, but explicitly report incomplete game logout and provide a retry action. A warning alone does not revoke the surviving key; if password changes must guarantee revocation despite database faults, deletion also needs guaranteed completion. Extend the existing held-lock test to the password-change route, checking both the surviving row and the displayed result.
* Confidence: High.

A-10 · Low · A valid concurrent rotation is mistaken for an ended device

* File: `deploy/login-server-overrides/src/database/account.go:195` (`insertSession`); `deploy/login-server-overrides/src/database/remember_tokens.go:334` (`UseRememberToken`, grace branch).
* Problem: A-02’s new check tests whether the exact replacement token still exists, rather than whether the authenticated device still exists. Another permitted login can replace that token without revoking the device.
* Trigger: Two requests submit T0 from the same address within the allowed grace period. Request A commits T0 → T1, then pauses before creating its session. Request B accepts T0 through the grace branch and commits T1 → T2. A resumes, checks for `Hash(T1)`, finds nothing, rolls back its session and returns code 32.
* Impact: A legitimate login is rejected with the instruction to forget its token and use a password, although its device remains valid. Re-reading the saved token immediately before sending does not prevent two requests already in flight. This differs from the acknowledged stale-window copy alarm: no copy-detection branch is involved.
* Fix: Carry the authenticated device’s stable chain and check `chain` plus `account_id` when deciding whether the device was revoked. Preserve the existing plain read after session insertion and the revocation ordering. Add a regression that lets both rotations commit before A begins its session transaction; A must not receive code 32 solely because B rotated the same device.
* Confidence: High.

A-11 · Low · Session failure after rotation still strands the client with an obsolete token

* File: `deploy/login-server-overrides/src/api/login.go:306` (`loginWithToken`); `deploy/login-server-overrides/src/database/remember_tokens.go:347` (`UseRememberToken`); `deploy/login-server-overrides/src/database/account.go:132` (`CreateSession`).
* Problem: The preparation changes protect failures before token rotation. Session persistence still occurs after the rotation commits, and its error response omits the replacement token. Giving persistence its own three seconds removes the exhausted-request-deadline trigger, but does not prevent database errors or lock timeouts.
* Trigger: Successfully commit T0 → T1, then make the separate session insertion fail—for example, through a lock timeout. The server returns a session error without T1. The client retains T0. Retrying more than two minutes later takes the copied-token branch and deletes the device and the account’s sessions.
* Impact: A recoverable database problem becomes a forced password login and account-wide game-session invalidation. This is a correction to A-05’s token-preservation coverage, specifically a server-generated failure response after a successful rotation; it does not rely on a lost HTTP response.
* Fix: Commit token rotation and session insertion atomically, using a helper that operates on the existing transaction rather than opening a second one. A failed session insert must roll back the replacement. An alternative requires an explicit client/server contract to return and save the replacement token on recoverable errors. Do not restore T0 blindly after failure: a concurrent login or revocation may already have changed the device. Add a regression that fails session persistence after rotation; the current preparation tests cover earlier failures and the successful sequence.
* Confidence: High.

Part B
B-09 · Impact Low · Effort S · Retry token transactions after confirmed deadlocks

* What: Add a small, bounded retry for token transactions that MariaDB explicitly rolls back as deadlock victims.
* Why it helps: `CreateRememberToken` locks the account first (`remember_tokens.go:179`), then may delete the least-recently-used device at the ten-device limit (`:205`). `UseRememberToken` can lock that device before the account (`:239`, `:279`). These paths can deadlock. Currently a legitimate token login fails, or a successful password login silently receives no remembered token.
* How: Retry the complete transaction for confirmed deadlock error 1213, with a short bounded delay and only while the request context remains valid. Do not retry an ambiguous commit outcome as though rollback were certain. Exercise the account-lock/device-lock interleaving at the device limit.
* Fits our rules? Yes. A local reliability change using the existing driver, without dependencies or schema changes.

Questions and files I need

1. For A-08, should Forget This Device also invalidate existing game-login keys? That determines whether account-wide session deletion is an acceptable small fix or whether device-specific tracking is needed.
2. Please include `OTS_Account::save()` and `OTS_Account::logAction()` in the next export. Change Password calls `logAction()` between saving the password and revoking game logins (`change-password.php:71–73`). I need those implementations to determine whether an exception can skip revocation entirely; I have not counted that as another finding.
