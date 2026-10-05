# Review of 03-website-accounts

## Summary

Reviewed all 403 listed files and the manifest from snapshot `46a02ac7`, using the extracted copy; the project remains unchanged. No tests or code were executed.  
The largest risk is an unauthenticated CSP report becoming executable HTML when an administrator opens its log.  
Signup also sends plaintext passwords into access logs, and basic website administrators can grant themselves Super Admin.  
Recovery-token invalidation, guild CSRF and character-slot handling need smaller fixes. The best improvements are security notifications and reducing unnecessary work during busy periods.

## Part A

### A-01 · Critical · Public CSP reports can take over an administrator’s session

- **File:** [website/plugins/lunaris-security/lib/Security.php:101](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/plugins/lunaris-security/lib/Security.php:101) (`collectReport`); [website/admin/pages/logs.php:75](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/admin/pages/logs.php:75); [website/system/templates/admin.logs.view.html.twig:7](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/templates/admin.logs.view.html.twig:7).
- **Problem:** The public `/csp-report` endpoint writes attacker-controlled JSON strings into `csp-report.log`. JSON encoding preserves HTML tags; the administrator’s log viewer applies `nl2br()` and renders the result with `|raw`. The configured CSP permits inline scripts.
- **Trigger:** An outsider posts a valid JSON report containing HTML with a script, then an authenticated administrator opens `csp-report.log` through the admin panel. The script executes on the website’s origin. It can read an account-edit form and its CSRF token, then submit that form to give the attacker’s ordinary account administrative rights.
- **Impact:** Persistent administrative account takeover and access to account passwords, permissions and authentication settings. HttpOnly cookies and CSRF tokens do not stop actions performed by a script already executing on the authenticated origin.
- **Fix:** Render log content as escaped text. Remove `nl2br()` from the log loader and use `<pre>{{ content|e }}</pre>` in the template. Make the corresponding loader change in [website/admin/pages/reports.php:50](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/admin/pages/reports.php:50), which shares this viewer. Fix the output boundary rather than only filtering CSP input.
- **Confidence:** High. The trace reaches account administration: the submitted flags are accepted and saved at [website/admin/pages/accounts.php:183](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/admin/pages/accounts.php:183) and line 207.
- **Likelihood:** Targeted and dependent on an administrator inspecting the poisoned log. For a server with 1,000 players, routine troubleshooting makes that plausible; one malicious report and one inspection suffice. Ordinary player traffic alone does not cause takeover.

### A-02 · High · Signup passwords are written into access logs

- **File:** [website/system/templates/account.create.js.html.twig:177](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/templates/account.create.js.html.twig:177) (`checkPassword`); [website/system/pages/account/create.php:379](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/create.php:379).
- **Problem:** Password validation calls `$.getJSON()` with both password fields. This places their plaintext values in a GET query string. The active signup template uses the matching field IDs and event bindings.
- **Trigger:** A prospective player fills in the password fields and moves focus away from them. The validation request contains the passwords even if the player subsequently abandons signup. The endpoint accepts these GET parameters, and the supplied nginx installation configuration logs the request URI without redacting this route.
- **Impact:** Account passwords become persistent plaintext log data. This establishes a credential privacy leak; it does **not** establish that outsiders can retrieve those logs.
- **Fix:** Perform advisory password checks in the browser and retain authoritative validation in the existing signup POST. Alternatively, change this checker and its endpoint to POST. Also redact queries for the validation route so old clients cannot continue leaking passwords. Existing logs need credential-sensitive handling during remediation.
- **Confidence:** High. Outside-ZIP reads confirmed the receiver at [website/tools/validate.php:90](C:/Users/svega/TibiaOT/website/tools/validate.php:90), the nginx redaction/log format at [deploy/linux/install.sh:711](C:/Users/svega/TibiaOT/deploy/linux/install.sh:711), and access logging at line 781.
- **Likelihood:** Routine during JavaScript-enabled signups. Among 1,000 players, many or most registrations would generate these requests; no attacker or unusual timing is required.

### A-03 · High · Basic website administrators can promote themselves to Super Admin

- **File:** [website/admin/index.php:45](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/admin/index.php:45); [website/admin/pages/accounts.php:183](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/admin/pages/accounts.php:183); [website/system/functions.php:765](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/functions.php:765) (`admin`, `superAdmin`).
- **Problem:** The application distinguishes basic Admin from Super Admin, but the account editor checks CSRF without enforcing that privilege boundary. A basic administrator can change their own website flags, or change credentials belonging to a more privileged account.
- **Trigger:** A staff account with `FLAG_ADMIN=1` opens its account-edit form and submits the otherwise valid form with `web_flags=3`. Validation accepts the value; `setWebFlags()` and `save()` persist it.
- **Impact:** Delegated basic administrators can obtain Super Admin privileges. This also makes compromise of a restricted staff account more damaging than its assigned role suggests.
- **Fix:** Require `superAdmin()` before entering the account editor. If basic staff genuinely need account-edit access, restrict it to explicitly permitted fields and require Super Admin for privileges, privileged targets, passwords and authentication secrets.
- **Confidence:** High for the escalation. Its production exposure depends on whether basic Admin is delegated to staff.
- **Likelihood:** Zero through this route if only the owner has administrative access. Once less-trusted staff receive basic Admin, escalation is straightforward and repeatable; the relevant population is the staff team, not all 1,000 players.

### A-04 · Medium · Unused recovery links survive password changes and never expire

- **File:** [website/system/pages/account/lost/email/send-code.php:31](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/lost/email/send-code.php:31); [website/system/pages/account/lost/check-code.php:26](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/lost/check-code.php:26); [website/system/pages/account/lost/email/set-new-password.php:59](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/lost/email/set-new-password.php:59); [website/system/pages/account/change-password.php:69](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/change-password.php:69).
- **Problem:** Recovery stores `email_code`, but both acceptance paths check only equality. `email_next` controls sending frequency, not expiration. A successful email reset clears the code; an ordinary password change does not.
- **Trigger:** Someone obtains an unused recovery link during temporary access to a player’s mailbox. The player secures that mailbox and changes the game-account password while retaining the same email address. The old link still lets its holder choose another password.
- **Impact:** Changing the password does not revoke an outstanding recovery credential. Account recovery can therefore fail to remove an intruder’s access. This is not a claim that a successfully consumed link remains reusable.
- **Fix:** Clear outstanding reset codes on password changes, email changes and recovery-key resets. Store a bounded expiry and enforce it in both acceptance paths. Consume the matching code conditionally with the password update so competing submissions cannot both succeed.
- **Confidence:** High. The underlying account save method was checked and does not implicitly clear `email_code`.
- **Likelihood:** Uncommon among 1,000 players: an unused link must first be exposed. It is plausible during a real account-compromise incident. Issuing new links requires mail delivery to be enabled.

### A-05 · Medium · A crafted guild link can change rank privileges without a CSRF token

- **File:** [website/system/pages/guilds/save_ranks.php:47](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/guilds/save_ranks.php:47); [website/system/pages/guilds/base.php:19](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/guilds/base.php:19); [website/system/functions.php:1147](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/functions.php:1147) (`isValidToken`).
- **Problem:** Rank changes read `$_REQUEST` and do not require POST. The shared CSRF helper permits non-POST requests. Consequently, an authenticated guild owner can perform a mutation merely by following a link.
- **Trigger:** A malicious guild insider learns a member rank’s ID and sends the owner a link to the guild page with `action=save_ranks`, the guild name, and that rank’s name and level set to `3`. The owner check succeeds in the victim’s session, and the level is saved. Missing fields for other ranks produce errors but do not prevent this rank’s update.
- **Impact:** Members assigned to the changed rank gain leader-level actions, including removing lower-ranked members. The actual guild owner remains protected, and this does not transfer ownership.
- **Fix:** Require POST before processing `save_ranks`, read mutation fields from `$_POST`, and retain the token and owner checks. Apply the same method restriction to [website/system/pages/guilds/change_nick.php:23](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/guilds/change_nick.php:23), where a GET can currently clear a character’s guild nickname.
- **Confidence:** High. Direct promotion through the separate change-rank handler is checked correctly; this finding concerns the owner’s rank-definition handler.
- **Likelihood:** Uncommon targeted guild sabotage among 1,000 players. It requires a logged-in owner to follow a crafted link, but a malicious guild insider can deliberately arrange the prerequisite rank and link.

### A-06 · Medium · Deleting a character does not free the slot players are told to free

- **File:** [website/system/src/CreateCharacter.php:119](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/src/CreateCharacter.php:119); [website/system/templates/account.characters.create.html.twig:4](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/templates/account.characters.create.html.twig:4); [website/system/pages/account/characters/delete.php:81](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/characters/delete.php:81).
- **Problem:** Both the creation validator and its warning count `getPlayersList(true)`, which includes deleted characters. Deletion only sets a deletion flag, leaving the row counted.
- **Trigger:** A player reaches the character cap, follows the instruction to delete a character before creating another, then immediately tries to create its replacement.
- **Impact:** The replacement remains blocked even though the player followed the advice and deleted a character. The blockage lasts while the deleted row remains; a permanent blockage is not established because an external cleanup process could remove it later.
- **Fix:** If deletion should release a slot, count active characters in both the validator and warning. If retaining the slot until cleanup is intentional, state the actual waiting period instead of presenting deletion as an immediate solution.
- **Confidence:** High for the immediate behavior. The player-list filtering was confirmed in [website/system/libs/pot/OTS_Account.php:802](C:/Users/svega/TibiaOT/website/system/libs/pot/OTS_Account.php:802); external cleanup timing remains unverified.
- **Likelihood:** Deterministic for capped accounts following that advice. Occasional among 1,000 players as established players replace alts.

## Part B

### B-01 · Impact High · Effort S · Enable safe security notifications and complete account history

- **What:** Enable the existing password-change notification once SMTP is configured, and record successful recovery actions in account history.
- **Why it helps:** Owners can notice unauthorized changes promptly. The current notification no longer exposes the password, but bootstrap still disables it. Recovery changes also lack the history entry made by an ordinary password change.
- **How:** Change the notification setting at [setup/myaac-bootstrap.php:372](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/setup/myaac-bootstrap.php:372). Use the existing notification at [website/system/pages/account/change-password.php:76](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/change-password.php:76) and `logAction()` for successful email and recovery-key resets. Never include passwords, reset codes or recovery keys in those entries.
- **Fits our rules?** Yes. Existing mail and audit facilities; small PHP/config changes.

### B-02 · Impact Medium · Effort S · Make login lockouts end predictably

- **What:** Stop extending an existing IP lockout whenever a blocked user retries.
- **Why it helps:** Five failures currently affect everyone sharing the address. Even a subsequent correct password reaches the failure branch while the address is locked, extending its timestamp. Households and shared connections can keep themselves locked out while trying to recover.
- **How:** Preserve a fixed lock-expiration time instead of refreshing it on denied retries. The relevant code is [website/system/src/RateLimit.php:43](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/src/RateLimit.php:43) and [website/system/pages/account/login.php:56](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/login.php:56). Also assign the cleaned state before `load()` saves it at line 111. That ordering issue is hardening, not a proven deterministic bypass of every lockout.
- **Fits our rules?** Yes. Preserve the existing protection and limits; change only expiry behavior and the incorrect save order.

### B-03 · Impact Medium · Effort S · Cache failed server-status checks briefly

- **What:** Apply a short retry interval after an unsuccessful status probe.
- **Why it helps:** During a game outage or restart, players refresh the website to learn what happened. Currently every request can repeat the failed probe and status database writes because only successful probes advance `lastCheck`.
- **How:** In [website/system/status.php:108](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/status.php:108) and `updateStatus()` at line 118, distinguish the last attempt from the last successful response. Cache an offline result for approximately 5–10 seconds and permit one refresh at a time.
- **Fits our rules?** Yes. A small website reliability change using the existing cache.

### B-04 · Impact Medium · Effort S · Avoid reloading every character to build the online list

- **What:** Build character links from the names already selected for the online page.
- **Why it helps:** With 1,000 listed characters, the loop performs 1,000 additional `OTS_Player` lookups solely to construct links. Bootstrap deliberately sets the online-page cache TTL to zero, so this work repeats on every visit.
- **How:** Replace the per-row `getPlayerLink($player['name'])` call at [website/system/pages/online.php:88](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/online.php:88) with a link built from the already-selected name, preserving URL encoding and HTML escaping. The redundant reload is visible in [website/system/functions.php:93](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/functions.php:93).
- **Fits our rules?** Yes. A local change that preserves the live list and its staff filtering.

### B-05 · Impact Medium · Effort S · Move CAPTCHA table creation into deployment

- **What:** Create the CAPTCHA replay-protection table during bootstrap instead of attempting DDL during CAPTCHA consumption.
- **Why it helps:** Registration should not depend on runtime schema-creation privileges or encounter schema work during player requests. The existing unique insert should continue to prevent challenge reuse.
- **How:** Move the `CREATE TABLE IF NOT EXISTS` from [website/plugins/lunaris-security/lib/Captcha.php:110](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/plugins/lunaris-security/lib/Captcha.php:110) into the existing bootstrap. Keep the replay check and insertion behavior.
- **Fits our rules?** Yes. Matches the project’s existing deployment approach without adding dependencies.

### B-06 · Impact Medium · Effort S · Give guild rank controls valid, separate forms

- **What:** Remove nested delete forms from the rank-editing form.
- **Why it helps:** The current HTML lets the browser repair conflicting form ownership, making which action a button submits unreliable. I have not claimed a particular “Save All” failure without a browser test.
- **How:** At [website/system/templates/guilds.manager.html.twig:76](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/templates/guilds.manager.html.twig:76), retain one rank-save form. Put the delete forms outside it and associate each delete button with its form using a unique `form` ID. Preserve their CSRF fields.
- **Fits our rules?** Yes. A template-only correction.

### B-07 · Impact Low · Effort S · Make the automatic login return compatible with CSP

- **What:** Pass a function to `setTimeout()` instead of JavaScript source text.
- **Why it helps:** The string form requires evaluation that the enforced CSP does not permit. The manual return link remains available, but the promised automatic return can fail.
- **How:** At [website/system/templates/account.redirect.html.twig:14](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/templates/account.redirect.html.twig:14), use `setTimeout(automaticRedirect, 1000)`.
- **Fits our rules?** Yes. One line; no weakening of CSP.

### B-08 · Impact High · Effort L · Treat stronger password storage as a coordinated authentication change

- **What:** Establish a compatible migration across the website, Go login server and engine before changing the shared password format.
- **Why it helps:** The configured SHA-1 storage gives weak protection if password hashes are exposed. Changing only PHP’s hash setting would risk breaking game authentication.
- **How:** Start from the shared-format configuration at [setup/myaac-bootstrap.php:172](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/setup/myaac-bootstrap.php:172) and verification at [website/system/pages/account/login.php:56](C:/Users/svega/Documents/Codex/2026-10-05/role-and-hard-rules-read-first/work/03-website-accounts/website/system/pages/account/login.php:56). In the login review, establish every password reader/writer and existing crypto support. A safe migration needs old/new-format verification everywhere before rehashing successful logins, plus compatible creation and recovery paths. Keeping an equally usable SHA-1 copy alongside a stronger hash would preserve the original database-leak weakness.
- **Fits our rules?** Conditional. This is larger than the other recommendations and should not become a rushed website-only launch change. It needs the separate login/engine review; any new dependency still requires the owner’s approval.

## Questions and files I need

1. **Which mail settings will be enabled at public registration and launch?** In particular, mail delivery and verification. This determines when new recovery links are issued and when B-01 can operate.

2. **Will anyone besides the owner receive basic Admin or content-editing roles?** A-03 is an immediate staff-isolation issue if those roles will be delegated.

3. **Is there a scheduled process that physically removes soft-deleted characters?** Its file and schedule would establish the waiting period relevant to A-06. The immediate failure after deletion is already established.

4. **Outside-ZIP account dependencies read:** [website/tools/validate.php](C:/Users/svega/TibiaOT/website/tools/validate.php), completely; and targeted lookup/save/player-list sections of [website/system/libs/pot/OTS_Account.php](C:/Users/svega/TibiaOT/website/system/libs/pot/OTS_Account.php). These verified password transport, recovery-field persistence and deleted-character counting.

5. **Outside-ZIP deployment configuration read:** Targeted searches and lines 711–784 and 816–890 of [deploy/linux/install.sh](C:/Users/svega/TibiaOT/deploy/linux/install.sh), to verify nginx logging and access to the validation endpoint.

6. **Outside-ZIP deletion checks read:** [server/data/scripts/globalevents/global_server_save.lua](C:/Users/svega/TibiaOT/server/data/scripts/globalevents/global_server_save.lua) and [server/data-otservbr-global/startup/startup.lua](C:/Users/svega/TibiaOT/server/data-otservbr-global/startup/startup.lua), completely; deletion/cleanup keyword matches in [server/src/database/databasemanager.cpp](C:/Users/svega/TibiaOT/server/src/database/databasemanager.cpp), [server/src/io/iologindata.cpp](C:/Users/svega/TibiaOT/server/src/io/iologindata.cpp) and [server/src/io/functions/iologindata_load_player.cpp](C:/Users/svega/TibiaOT/server/src/io/functions/iologindata_load_player.cpp). These did not establish a scheduled physical purge.

7. **Packaging metadata read before extraction:** [deploy/review-pack/BRIEF.md](C:/Users/svega/TibiaOT/deploy/review-pack/BRIEF.md), [deploy/review-pack/prompts/03-website-accounts.md](C:/Users/svega/TibiaOT/deploy/review-pack/prompts/03-website-accounts.md) and [deploy/out/review-pack/03-website-accounts.files.txt](C:/Users/svega/TibiaOT/deploy/out/review-pack/03-website-accounts.files.txt). The extracted ZIP, including its generated tracker, was then used for the review.
