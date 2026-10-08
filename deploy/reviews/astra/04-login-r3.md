## Summary

Four new findings: two Medium issues in device revocation and two-window token handling, plus two Low failure paths.  
I accept the rejection of the original A-10 race; A-13 below is a different client path that can resend a consumed token.  
A-11’s single commit and B-09’s rollback/retry handling otherwise look sound in the attached code.  
D94’s protection remains conditional on its cap and normal-forget policy.  
This was a static review of the supplied files; I executed no supplied code or tests. References below are package-relative, and `.diff` line numbers refer to the diff itself.

## Part A

### A-12 · Medium · A delayed login can reactivate a forgotten device

- **File:** `deploy/login-server-overrides/src/api/login.go:263`; `deploy/login-server-overrides/src/database/remember_tokens.go:319`, `:365`, `:373`, `:409`, `:465`, `:507` (`UseRememberToken`, `useRememberToken`, `endDevice`, `forgetRememberToken`).
- **Problem:** Token login and forget use a timestamp captured before acquiring their locks, including across deadlock retries. Because a revoked mark is represented only by an earlier expiry, an older request can read a completed forget but judge its mark against the request’s earlier time. The normal rotation then makes the device active again.
- **Trigger:** An exact interleaving, entirely within the ten-second deadline:
  1. Login A captures `12:00:00` but is delayed before its locking lookup.
  2. Forget B starts at `12:00:02`, locks the device, writes `expires = 12:00:01`, and commits.
  3. A resumes at `12:00:03`, reads that mark, and accepts it because its stored `now` is still `12:00:00`.
  4. A writes a renewed expiry and commits a new token and session.

  The same stale comparison can grant predecessor-token grace after a forget. In the forget path, it can misclassify a predecessor of an already ended device as an ordinary forget, preserving sessions that D94 intended to end.
- **Impact:** A completed Forget This Device can be undone by an overlapping token login. Locks serialize the writes correctly, but the stale timestamp defeats their intended ordering.
- **Fix:** Sample the clock **after the matching `FOR UPDATE` lookup completes**, before expiry/grace classification, on every attempt. Use that time for subsequent timestamps. An injected clock function preserves deterministic tests. Sampling only at transaction or retry entry is insufficient. Add the interleaving above for current-token login, predecessor login, and predecessor forget, including a retry.
- **Confidence:** High. This follows directly from the comparisons and writes; no database snapshot anomaly is required.

### A-13 · Medium · An unchecked window can discard the successor and make the old token reusable

- **File:** `deploy/ltc/fixes/login-tokens.diff:892`, `:900`, `:778`, `:800`, `:809` (`doLogin`, `keepDeviceToken`); `deploy/login-server-overrides/src/api/login.go:324`.
- **Problem:** Token selection uses the freshly read shared device file, while saving its successor depends on an earlier checkbox snapshot. A successful token login can therefore skip saving the returned successor and clear the predecessor’s `sent` marker instead.
- **Trigger:**
  1. Window A remains open with Remember Me unchecked and `shownDevice == ''`; the player has entered the account’s email.
  2. Window B remembers that account, saving T0.
  3. A presses Log In with an empty password. It snapshots `remember=false`, but finds B’s T0 and selects token authentication.
  4. The server rotates T0 → T1 and returns T1; token responses include `remembertoken` regardless of the request’s Remember flag.
  5. `keepDeviceToken` skips saving T1 because `request.remember` is false, skips removal because `request.shown == ''`, then takes `elseif same` and clears T0’s marker.
  6. B’s next saved-token login sends T0 again. After two minutes, or from another address, it triggers copy handling.
- **Impact:** Normal two-window use can end the device and every account session with a false copy warning. Within grace, it already disproves the unconditional “the client never sends a consumed token twice” guarantee. This does not restore the original A-10 server race.
- **Fix:** Handle a returned successor according to the token actually used and the shared device’s current ownership, respecting forget counters. Persist its successor or deliberately end the device; never clear the predecessor’s marker after receiving a successor. A simpler behavioral fix is to require a password when the box is unchecked instead of selecting a newly discovered shared token. Add the exact unchecked-A/remembering-B sequence.
- **Confidence:** High.

### A-14 · Low · Failed local removal can turn repeated forgets into a false copy alarm

- **File:** `deploy/ltc/fixes/login-tokens.diff:357`, `:630`, `:746`, `:816` (`forgetDevice`, `sendSignIn`, `keepDeviceToken`); `deploy/login-server-overrides/src/database/remember_tokens.go:507`.
- **Problem:** These client paths can send an old-token forget even when removing or replacing that token in the device file failed. The next attempt can send the same predecessor again. Under D94, that second forget now means “copy.”
- **Trigger:** T0 → T1/S1 commits, but the response is lost, leaving marked T0 on disk. The file remains readable but cannot be rewritten. The next attempt fails to remove T0 yet sends its forget, ordinarily ending the device. Another attempt reads and forgets T0 again; the device is now ended, so the server deletes every account session. `keepDeviceToken` can repeat this through failed password-login replacement writes too.
- **Impact:** A local file failure during legitimate recovery revokes unrelated game sessions and logs misleading evidence of a copy.
- **Fix:** Require successful persistent removal/replacement before sending forgets for **old persisted tokens**, and show a retryable save failure. Keep these separate from newly returned tokens that are intentionally discarded: those should still be revoked when persistence fails. If immediate server revocation despite failed local removal must remain, repeated forgets need server-side idempotency. Test two recovery attempts with failed writes and assert that they produce no false account-wide revocation.
- **Confidence:** High for the shown failure paths.

### A-15 · Low · An audit failure can still hide A-09’s logout warning

- **File:** `website/system/pages/account/change-password.php:75`; `website/system/pages/account/lost/email/set-new-password.php:83`; `website/system/pages/account/lost/recovery-key/step-3.php:53`; `website/system/libs/pot/OTS_Account.php:1104` (`logAction`).
- **Problem:** All three pages receive `$gameLoginsEnded`, then perform an uncaught audit insert before displaying its failure warning. Moving the insert fixed X-04: it no longer prevents the logout attempt. It can still prevent the player from seeing that the attempt failed.
- **Trigger:** The password save succeeds; game-session deletion fails; the following `logAction()` insert also throws—for example, during continuing database trouble. The page exits before rendering the instruction to use Log Out Everywhere.
- **Impact:** The password changed, but surviving session keys remain without the intended recovery instruction. This is a residual reporting failure, not the former false-success message.
- **Fix:** Contain the audit insert’s database exception and continue to a response based on `$gameLoginsEnded`. Preserve the correct save → revoke → audit order. Extend the existing held-session test by making the audit insert fail too, and assert that the warning still appears.
- **Confidence:** High.

## Part B

### B-10 · Impact Medium · Effort M · Associate remembered-device sessions with their source

- **What:** Record which remembered device—and, if needed, which rotation—issued each game session, so selected sessions can be ended without deleting unrelated ones.
- **Why it helps:** It addresses both residual cases you asked about:
  - **Thief uses T0 once and leaves the device working:** the owner’s predecessor forget and a legitimate lost-response forget are indistinguishable using the available bearer token and row state. IP does not reliably establish ownership. The forget correctly ends T1; keeping S1 follows the chosen policy.
  - **Cap eviction:** the mark need not survive for a day. With ten rows, a thief can rotate T0 → T1/S1 and forget T1. The owner’s ordinary password login with Remember Me creates the eleventh row and evicts that mark **before** the client sends its old T0 forget. That forget then matches nothing, and S1 survives. The thief needs no password or device-creation ability.

  Consequently, “every session ends before its mark disappears” is true of timed pruning, but not of cap eviction.
- **How:** Add session-to-device attribution at token-session insertion. Use it to revoke that device’s surviving sessions before evicting its last record. For the lost-response ambiguity, selectively revoking sessions issued by the forgotten predecessor is possible if that attribution is recorded. Relevant locations are `remember_tokens.go:206`, `:422`, and the client’s delayed old-token forget at `login-tokens.diff:787`.
- **Fits our rules?** No new dependency or broad rewrite, but this requires an explicit refinement of D94. Selective revocation preserves unrelated sessions; it does not preserve the stricter rule that an ordinary forget ends no sessions. If that rule remains absolute, accept the ambiguity and conditional retention as deliberate limits.

### B-11 · Impact Low · Effort S · Test the timing and cancellation boundaries directly

- **What:** Add two specific assertions to the existing tests.
- **Why it helps:** The current tests do not fully establish the claimed three-second insert limit or cancellation behavior throughout the transaction.
- **How:**
  - In `deploy/tests/p5_astra04_r2.php:124–147`, assert elapsed time from the observed blocked insert, with reasonable scheduling slack. The present test can wait until the ten-second request deadline and still receive the expected failure and rollback.
  - Extend `deploy/login-server-overrides/src/api/login_token_prepare_test.go:179` to cancel during the **character query**, after successful token lookup. The existing test cancels during the initial lookup. Character failures pass through `grpc/login.go:69–71` and its error-response builder before `api/login.go:270–279` reaches its cancellation guard. Assert rollback, no response body, and no error line. The missing `LoadPlayers` implementation determines the exact canceled-error wrapping, so I am treating this as an unverified boundary rather than a confirmed logging finding.
- **Fits our rules?** Yes; small extensions to existing tests.

## Questions and files I would check

No further uploads requested. These are the remaining boundaries and handoffs for the other reviews.

**What stolen credentials still allow:**

| Credential or state | Remaining capability and duration |
|---|---|
| Current remembered token, with its account login name | Game authentication and further rotations: 30 days since last use, capped at 180 days from creation of that device. It does not authorize the website password-change/reset paths shown here. |
| Issued game session key | Its database expiry is 24 hours from issuance (`database/account.go:133–144`). Ending its device does not itself end the session. It can therefore outlive the device’s expiry or forget. |
| Password change whose session deletion fails | Tokens fail their password check on subsequent use, but existing game-session rows remain until successfully revoked or expired. |
| Character already connected | The website explicitly says existing characters remain until logout (`GameLogins.php:65–66`, `:194`). The 24-hour authentication expiry must not be described as a guaranteed forced-disconnection deadline. |

For the remaining source checks:

1. **Engine session consumer, in zip 06:** verify expiry and deletion are enforced on each new connection, and confirm the documented behavior of already connected characters.
2. **`database.LoadPlayers`:** verify cancellation propagation and that the retry callback has no effects beyond reads. The attached retry paths otherwise safely repeat rolled-back SQL; copy warnings occur only after commit.
3. **`LunarisFS` write/lock primitives, in zip 05:** verify atomic replacement and durable sent markers, including readable-but-unwritable failure cases. A-13’s checkbox/state mismatch remains independent of those primitives.
