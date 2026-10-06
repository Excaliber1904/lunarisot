Summary
Three new findings and one correction to A-04 remain.
The highest-priority issues are overlapping requests that restore revoked recovery access or overwrite changed credentials.
I found no new bypass of the restricted Admin gate or confirmed GM-to-owner escalation.
This was a static review of both archives, with extra1 taking precedence; no files were changed or tests executed.
Part A
A-04 · Critical · Correction: an in-flight reset email can recreate revoked access

* File: `website/system/pages/account/lost/email/send-code.php:32`–35; `website/system/pages/account/change-email.php:90`–95; `website/system/functions_custom.php:230`–237.
* Problem: The reset code is saved after `_mail()` completes. An email-address change clears the existing code, but an earlier reset request can subsequently install a fresh code delivered to the former mailbox.
* Trigger: With mail enabled:
   1. Someone controlling the old mailbox submits its address and a character name to `account/lost/email/send-code`.
   2. While synchronous mail delivery is in progress, the owner confirms a pending change to a safe email address. This clears `email_code`.
   3. Mail delivery finishes, and the suspended request saves its code and timestamp.
   4. The former mailbox’s recipient uses that code. `lost/email/set-new-password.php:60` accepts it.
* Impact: Someone controlling the former mailbox can reset the password after the owner has changed the account’s email address.
* Fix: Publish the code and timestamp together before sending mail, using a conditional update that matches the email and credential state originally read. Credential changes should clear the code in the same database operation or transaction as their update. Abort issuance if the original state no longer matches; keep SMTP outside the transaction.
* Confidence: High for the interleaving. It requires mail enabled and overlapping requests from different sessions. This correction concerns issuing a code across an email change.

A-07 · Critical · Account saves can restore a replaced password

* File: `website/system/libs/pot/OTS_Account.php:46`, `:255`, `:352`–368; `website/system/pages/account/change-email.php:90`–95.
* Problem: `OTS_Account::save()` updates every loaded column, including `password`, `email`, and `web_flags`, even when the caller changed only one field. A stale object can therefore overwrite a successful credential change made by another request.
* Trigger:
   1. An authenticated email-confirmation request loads an account with password P0. Its pending email change has already matured.
   2. A different session completes a password change or reset to P1.
   3. The first request reaches `change-email.php:94`. Its full-row update writes P0 back alongside the new email.
Conversely, a password-only save can overwrite an email address changed after that request loaded the account.
* Impact: A successful credential change can be silently undone. A previously compromised password can become valid again.
* Fix: Use targeted updates for these credential operations, preserving unrelated current values. Alternatively, make `OTS_Account::save()` update only explicitly changed fields. Where authorization depends on previously read credentials, use a conditional update against that state. Reloading immediately before another full-row save does not eliminate the race.
* Confidence: High for the stale-write behavior and specified interleaving. Occurrence requires overlapping requests; this is separate from the reset-email issuance problem.

A-08 · High · Recovery-key Back buttons expose the key in URLs

* File: `website/system/pages/account/lost/recovery-key/step-2.php:48`; `website/system/pages/account/lost/recovery-key/step-3.php:117`; `website/system/templates/account.back_button.html.twig:17`.
* Problem: Both recovery pages append `&key=` to the Back form’s action URL. Using `method="post"` does not remove the action’s query string.
* Trigger: Enter a valid recovery key, then press Back on the password/email screen. Alternatively, submit mismatched passwords or an unavailable email address and press the resulting Back button.
* Impact: The reusable credential appears in the browser URL/history and becomes available to anything recording full URLs. Possession of it permits replacing both the password and email address. The stated query-free nginx logging addresses one logging destination, but the browser exposure remains.
* Fix: Remove the key from both action URLs. Return with the character name alone and ask for the key again, or carry it in a hidden POST field if preserving it is necessary.
* Confidence: High. This is a separate recovery-key path from the repaired password-validation request.

A-09 · Low · Server-data reload still accepts a forged GET

* File: `website/admin/tools/reload_data.php:36`–48; `website/system/templates/admin.data.html.twig:27`.
* Problem: The endpoint checks `superAdmin()` but does not require POST or validate a CSRF token before calling `DataLoader::load()`.
* Trigger: While the owner is signed in, an external page navigates their top-level browser to `/admin/tools/reload_data.php`. The configured/default `SameSite=Lax` behavior permits the session cookie on that GET.
* Impact: An external party can trigger an unwanted server-data rebuild. The supplied UI warns that this operation can take minutes; the available code does not justify claiming data loss.
* Fix: Require POST and validate the CSRF token before starting the loader. Update the existing reload caller to submit that token.
* Confidence: High.

The supplied regression tests do not cover these triggers. `p5_astra03.php` seeds reset codes directly and exercises sequential recovery requests; recovery-key handling and reload authorization receive source-text checks rather than the interactions above. It also lacks a stale-object save test.
Part B
B-09 · Impact Medium · Effort S · Normalize highscore inputs before caching

* What: Give equivalent highscore requests one canonical cache key and reject invalid pagination.
* Why it helps: Unknown vocation strings leave the query unfiltered but remain in the cache key. Requests such as `?vocation=random1` and `?vocation=random2` therefore repeat the same query and create separate cached results. With the File backend, expired entries are left on disk.
* How: In `website/system/pages/highscores.php:28`–56, validate vocation against the configured choices and normalize accepted values. Parse page as an integer and bound it to available pages. Build the key at `:134` from those normalized values; avoid caching invalid or out-of-range requests.
* Fits our rules? Yes. A small validation change using existing code, with no dependencies.

B-10 · Impact Medium · Effort S · Publish file-cache entries atomically

* What: Prevent readers from observing partially written cache values.
* Why it helps: `website/system/src/Cache/File.php:33` overwrites the live file while `:59` reads it without synchronization. A concurrent reader can receive incomplete serialized data, which `Cache::remember()` immediately deserializes. Consumers such as `Server/XML/Vocations.php:28` expect an array.
* How: Write a uniquely named temporary file in the cache directory, set its expiry, then rename it into place. Check failures and treat corrupt cached data as a miss. The existing PHP cache backend already demonstrates temporary-file publication at `website/system/src/Cache/PHP.php:40`–45.
* Fits our rules? Yes. A contained reliability fix with no new dependency. Prioritize it if production uses the File backend.

Questions and files I need

1. Which cache backend does production’s `auto` setting select? This determines whether B-10 and B-09’s persistent disk-growth concern apply.

No additional files are needed to substantiate the four Part A findings.
