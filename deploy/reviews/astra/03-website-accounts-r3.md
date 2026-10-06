Summary
Two corrections remain: reset expiry can mix different token generations, and stale administrator forms can still restore old player values.
Four new findings concern guild cleanup, email-change timing, character limits, and recovery-mail cooldowns.
The supplied A-08/A-09 fixes look correct; ordinary loaded-object saves now preserve untouched fields.
This was an attachment-only static review. Nothing was changed or executed.
Part A
Paths and line numbers below refer to the newest supplied version of each file. Concurrent-request examples use separate sessions.
A-04 · Critical · Correction: an expired code can borrow another code’s timestamp

* File: `website/system/pages/account/lost/email/set-new-password.php:60`; `website/system/pages/account/lost/check-code.php:27`; `website/system/functions_custom.php:219`–222; `website/system/libs/pot/OTS_Account.php:754`–762.
* Problem: Validation reads `email_code` and `email_code_time` in separate database queries. Issuance now updates them together, but a validator can still combine the previous code with the replacement code’s fresh timestamp.
* Trigger:
   1. An attacker possesses an expired code C that remains stored, and knows the account’s email and character name.
   2. Their password-reset request passes the code comparison against C.
   3. A concurrent `send-code` request replaces the stored pair with C2 and the current time.
   4. The first request reads that new timestamp, passes freshness, and saves its chosen password.
The attacker need not receive C2 or control the mailbox. The interleaving must occur between the two reads.
* Impact: The 24-hour expiry can be bypassed, allowing an expired credential to reset the password. This does not revive a code already cleared before the first comparison.
* Fix: Fetch the code and timestamp together in one query and validate that same pair in both endpoints. Add a regression case that replaces the pair between the old implementation’s two reads.
* Confidence: High for the demonstrated interleaving; practical exploitation requires the narrow timing window. This differs from the previously accepted concurrent consumption of an otherwise valid code.

A-07 · Critical · Correction: stale player-editor forms still restore game values

* File: `website/admin/pages/players.php:78`–85, `:243`–244, `:310`–322, `:512`, `:534`–538; `website/system/libs/pot/OTS_Player.php:364`–371.
* Problem: Dirty tracking correctly compares an object against its load snapshot. However, the administrator editor reloads the current row on POST, then assigns every value from the old form. Fields the administrator never edited consequently become “changed” relative to the fresh database row.
* Trigger:
   1. The owner opens an offline player’s editor showing a bank balance of 1,000,000.
   2. The player logs in, withdraws that balance, and logs out. The database now contains balance 0, with the gold saved in inventory.
   3. The owner saves an unrelated comment or group change from the existing tab.
   4. The POST loads balance 0, assigns the submitted balance 1,000,000, and saves it. The online check passes because the player has logged out.
* Impact: Ordinary owner editing can restore withdrawn gold or roll back experience, skills, and other progress. This requires an owner using a stale form; it is not an administrator-access bypass.
* Fix: Preserve the form’s original snapshot and apply only fields actually edited, with conflict checks for those fields. Alternatively, reject stale forms using an original-state fingerprint checked against the current row under the same lock or conditional update used for saving.
* Confidence: High. The loaded-object fix handles the original in-request race, but does not protect the earlier GET-to-POST interval.

A-10 · Medium · Any logged-in user can run cleanup during guild creation

* File: `website/system/pages/guilds/cleanup_guilds.php:15`, `:35`–63; `website/system/pages/guilds/create.php:124`–152; `website/system/functions.php:470`–474.
* Problem: Guild creation publishes the guild row before finishing ranks and owner membership. The cleanup endpoint permits any logged-in user to delete guilds whose owner currently appears outside that guild, and accepts GET.
* Trigger: While another request is between creating its guild at `create.php:124` and assigning its owner’s membership at `:152`, request `/guilds?action=cleanup_guilds` from an ordinary authenticated account. Cleanup can observe the incomplete membership and delete the new guild.
* Impact: An unrelated player can disrupt legitimate guild creation. Whether the interrupted creator then encounters a foreign-key error or leaves other partial state depends on the schema; the premature deletion itself follows from the supplied code.
* Fix: Restrict cleanup to a SuperAdmin POST with CSRF protection. Create the guild, ranks, and owner membership in one transaction, and make cleanup revalidate its deletion condition under appropriate locks.
* Confidence: High for the code-level interleaving.

A-11 · Medium · A replacement email request can inherit the previous request’s completed wait

* File: `website/system/pages/account/change-email.php:22`–25, `:53`–54, `:81`–95, `:179`–181.
* Problem: The pending email address and its deadline are read separately and also updated separately. Confirmation can combine a completed deadline from one request with the address from its replacement.
* Trigger:
   1. The account has a matured pending change to E1.
   2. Confirmation request A reads E1’s expired deadline at line 22.
   3. Another authenticated session cancels that request, then schedules E2 using the current password.
   4. A reads E2 at line 25, evaluates the previously read deadline, and confirms E2 immediately.
* Impact: The replacement address bypasses its two-day wait. This requires an existing matured request, authenticated sessions, the password needed to schedule E2, and the specified timing.
* Fix: Update the pending address/deadline together. During confirmation, lock and reread the current pair, validate its deadline, and consume that exact pair while changing the address in the same transaction.
* Confidence: High for the interleaving; the prerequisites limit practical exposure.

A-12 · Medium · Concurrent creation exceeds the character limit

* File: `website/system/src/CreateCharacter.php:119`–123, `:220`; `website/system/libs/pot/OTS_Player.php:307`–313.
* Problem: Character counting and insertion are separate operations without per-account serialization. The new Player save implementation does not enforce this limit.
* Trigger: With nine characters and a limit of ten, submit two valid creations with different names from two authenticated sessions. Both requests can count nine before either inserts, leaving eleven.
* Impact: Players can exceed the configured account limit. This is separate from A-06’s corrected treatment of deleted characters.
* Fix: Lock the account row and perform the count and creation within one transaction. Ensure the POT queries and Eloquent insertion participate in that same transaction and connection.
* Confidence: High for the supplied application path.

A-13 · Medium · Recovery-mail cooldowns are claimed only after sending

* File: `website/system/pages/account/lost/email/send-code.php:21`, `:35`–39, `:55`–57; `website/system/functions_custom.php:231`–236.
* Problem: Requests check `email_next` before issuance, but reserve no cooldown until after SMTP finishes. Multiple requests can therefore issue and send competing codes. A failed request also clears the account’s current code unconditionally.
* Trigger: Send concurrent reset requests from separate guest sessions, each with a valid CSRF token, while the cooldown has expired. Both pass line 21 before either reaches line 39. Both send mail; if the earlier request subsequently fails, line 56 can erase the later request’s successfully delivered code.
* Impact: The intended cooldown does not prevent a burst of recovery emails. Users can receive already-invalid links, including a successful link invalidated by another request’s failure.
* Fix: Atomically check the expired cooldown and reserve `email_next` in the same conditional update that stores the code and timestamp. Failure cleanup should clear or adjust state only while the stored code still matches that request’s code.
* Confidence: High. This is distinct from X-02’s login-counter race.

Part B
B-11 · Impact Medium · Effort S · Preserve dirty tracking across object lifecycles

* What: Keep the new snapshots valid through serialization and successful initial saves.
* Why it helps: `OTS_Player::__sleep()` at `website/system/libs/pot/OTS_Player.php:120`–123 preserves only `data` and `skills`, omitting `loaded` and `loadedSkills`. A restored existing object therefore lacks the snapshot needed by the dirty-save branch at `:250`. Newly inserted objects also return without establishing a baseline.
* How: Preserve both snapshot properties in supported serialization, establish baselines after successful initial persistence, and define safe behavior for `setData()` hydration. Add focused serialize–restore–save and insert–save-again cases that verify unrelated database updates survive.
* Fits our rules? Yes. Small changes to the existing classes. I found no attached live caller that serializes and subsequently saves a Player, so this is completeness work rather than a demonstrated duplication route.

B-12 · Impact Low · Effort S · Generate the initial recovery key atomically

* What: Allow only one request to create the first key.
* Why it helps: `website/system/pages/account/register.php:24`–32 checks for an empty key before an unconditional update. Two authenticated sessions can both generate keys, and the page can display a key the other request has already replaced.
* How: Conditionally set the key only while it remains empty. Display and email it only when that update succeeds; the losing request should report that a key already exists.
* Fits our rules? Yes. One conditional write and corresponding result handling.

B-10 · Impact Low · Effort S · Follow-up: treat failed cache reads as misses

* What: Finish the reader-side failure handling alongside the corrected atomic writer.
* Why it helps: `website/system/src/Cache/File.php:69` checks existence and expiry, but `:73`–74 returns success even if the subsequent read fails. A legitimate cache deletion between those operations can produce `false` as a successful cached value. For example, `Settings::load()` assigns the deserialized result to a typed array at `website/system/src/Settings.php:28`.
* How: Return a cache miss when `file_get_contents()` fails, allowing the normal database reload. Add a read-versus-delete case alongside the existing read-versus-write test.
* Fits our rules? Yes. A small failure-path correction; the new temporary-file-and-rename writer itself addresses the reported truncated-write race.

Questions and files I need

1. `website/system/libs/pot/OTS_Base_DAO.php`: needed to finish checking inherited serialization/wakeup behavior and database-handle restoration. It is absent from the supplied archives.
2. Sanitized index and trigger definitions for `accounts` and `players`: needed to resolve concurrent email/name uniqueness conclusively. `functions_custom.php:199` says email has no unique key, but the actual constraints are not attached. No account data or secrets are needed.
