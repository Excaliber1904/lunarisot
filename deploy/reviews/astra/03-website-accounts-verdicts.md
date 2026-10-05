# Astra review 03-website-accounts, round 1: verdicts

Zip made from commit 46a02ac7 (2026-10-05 12:47). Checked against the code at HEAD 36c3c0d3 (2026-10-05); since the
zip the website changed only in the payments plugin (zip 02's fixes), none of it in the lines these findings name.
Astra's answer: `03-website-accounts-r1.md`. Checked by the verify chat of 2026-10-05.

## Summary

- **All 6 problems are real; A-06 only in part** (the slot comes back at the next daily server save, not never).
  Two reach further than Astra saw: **A-01** also works through the game (any player's rule-violation report lands in
  the same admin viewer), and **A-03** covers almost the whole admin panel, not only the account editor (Settings can
  turn plugin uploads back on, and Logs can read any file).
- **One more of ours (X-01):** the log and report viewer opens any file the website can read (`../`), e.g. the
  database password or the payment keys.
- **Our ratings:** A-01 Critical, A-02 High, A-03 High, A-04 Medium, A-05 Medium, A-06 Low, X-01 Low once A-03 is
  fixed (High before).
- **Where they cluster:** the admin panel (raw output, page rights) and state changes a plain link (GET) can trigger.
- **Part B:** B-02, B-03, B-04, B-06 and B-07 are quick wins done with the fixes; B-01 half quick win (account history),
  half owner decision (the password-changed e-mail, written "off" in D-W4); B-05 no; B-08 later (with zip 04, login).
- **Process (owner):** Astra read files outside the zip straight from this PC (its links point into
  `C:\Users\svega\TibiaOT`), so it can read the whole repository, secrets included.

## Problems (Part A, plus X-01)

| ID | Title | Verdict | Our severity | Evidence | Action | Commit |
|---|---|---|---|---|---|---|
| A-01 | Public CSP reports can take over an administrator's session | **Confirmed**, wider | Critical | `Security.php:110-111` stores the report with `json_encode(... JSON_UNESCAPED_SLASHES \| JSON_UNESCAPED_UNICODE)`, which keeps `<` and `>`: reproduced on the local site, a report carrying `<b id="...">` landed raw in `system/logs/csp-report.log`. `admin/pages/logs.php:75` `nl2br(file_get_contents())`, then `admin.logs.view.html.twig:7` `{{ content\|raw }}`; the CSP allows inline scripts and handlers (`Security.php:45`). **Second way in:** the datapack's `data/events/scripts/player.lua:449-484` writes a rule-violation report's comment and translation, typed by any player in the game client, to `data/reports/players/*.txt`, which Admin > Reports shows through the same viewer (`reports.php:50`) | The viewer escapes what it shows (no `nl2br`, a `<pre>` with Twig's escaping), for website logs, server logs and reports; the collector also writes `<`, `>` and `&` as JSON escapes (a second layer) | c097c7f9 |
| X-01 | The log and report viewer reads any file (our own find) | **Confirmed** | Low after A-03's fix (High for a basic Admin before it) | `logs.php:65` and `reports.php:48` allow `/` and `.` in the name, so `?p=logs&file=../../config.local.php` shows the database password and `../../../payments.local.php` the payment keys; for server logs `../../config.lua` | Both pages refuse names with `..` | e29969ed |
| A-02 | Signup passwords are written into access logs | **Confirmed** | High | `account.create.js.html.twig:177-179` sends both passwords with `$.getJSON` (a GET) when either field loses focus (`:19-24`); the theme's form (`templates/tibiacom/account.create.html.twig:59, 70`) has those ids; `tools/validate.php:90-107` reads them from `$_GET`; nginx runs it (`install.sh:875`) and logs `$tibiaot_log_uri`, whose map (`:711-716`) hides only lost-account, payment-return and e-mail-confirmation addresses. The same live check puts the e-mail address and account name in the log too (`:74`, `:122`). The Privacy page promises the password is "stored scrambled, never readable". No live log exists yet (the VPS starts the week of 18 Oct; the local website logs are empty) | The password check goes by POST and `validate.php` reads it from POST only; nginx logs `/tools/validate.php` without its query (pages still cached in browsers) | f92c6338 |
| A-03 | Basic website administrators can promote themselves to Super Admin | **Confirmed**, wider | High | `admin/index.php:45` admits any `admin()`; only News, Pages, Menus, Mailer and Changelog check their content flags, and Payments only its editing (`superAdmin()`). A basic Admin can use Accounts (any account's password and e-mail, web flags `:183`, the game account type, God included, `:227`, Lunari `:239`), Players, Mass Account Actions, Settings (`admin/tools/settings_save.php:13`: e.g. turn `admin_plugins_manage_enable` back on, then upload a plugin = PHP), Logs and Reports (X-01), Server Data, phpinfo. Only the owner has website Admin today (setup: account 1 = Admin + Super Admin), but the GM handbook's daily jobs are in Admin > Anti-Bot, Economy and Hall of Fame, so GMs will get it | One gate in `admin/index.php` (owner D-A03): plain Admin opens only Anti-Bot, Economy and Hall of Fame (any other page: Anti-Bot with a note); everything else needs Super Admin; its side menu and top bar show only those; the admin tools Settings save, Server Data reload, phpinfo and the editor's picture upload need Super Admin | 9d4fce9f, b46d6383 |
| A-04 | Unused recovery links survive password changes and never expire | **Confirmed** | Medium | `lost/email/send-code.php:32-33` stores the code and `email_next` (only the wait before another e-mail); `lost/check-code.php:26` and `set-new-password.php:59` compare the code only, never its age; only a successful reset clears it (`set-new-password.php:75`). Change Password (`change-password.php:69-73`), the recovery-key reset (`recovery-key/step-3.php:38-52`), the admin's password change and a confirmed e-mail change (`change-email.php:90-95`) leave it working. The refusal even says "or it has expired" | A code works 24 hours (`email_code_time`, a new column from `setup/myaac-bootstrap.php`); every password change (the shared `tibiaot_end_game_logins`) and a changed e-mail address (Change E-mail, the admin's editor) clear it; the e-mail says how long the link works | d76ee62a |
| A-05 | A crafted guild link can change rank privileges without a CSRF token | **Confirmed** | Medium | `guilds/save_ranks.php:15, 47-48` read `$_REQUEST` and nothing requires a POST; `guilds/base.php:19` `csrfProtect()` passes every GET (`functions.php:1150`). A link with `?action=save_ranks&guild=<guild>&<rank id>_name=<its name>&<rank id>_level=3`, opened by the guild owner while logged in, makes that rank a leader rank (the other ranks error, the named one is saved: `:62`). `change_nick.php:22-24, 83`: a GET clears the guild nick of one of the clicker's own characters. The other guild actions read their key field from POST (`add_rank`'s name, `delete_rank`'s id, the `todo` of the rest), so a GET changes nothing there | Both pages act only on a POST (with the token); `save_ranks` reads `$_POST` | cb6daf19 |
| A-06 | Deleting a character does not free the slot players are told to free | **Partly** | Low | `CreateCharacter.php:119` and `account.characters.create.html.twig:4` count deleted characters (`getPlayersList(true)`, `OTS_Account.php:802-820`); deleting sets `deletion = 1` (`characters/delete.php:81-82`). But Canary deletes those rows at every start (`server/data/scripts/globalevents/server_initialization.lua:7`), the server shuts down at the 06:00 save (`globalServerSaveShutdown = true`) and systemd starts it again (`install.sh:427`, `Restart=always`): the slot and the name are free within a day. What is wrong is the text "Delete one before you make a new one" | The texts say when (owner D-A03: the texts only): a deleted character's place and name are free after the next server save (06:00 US Eastern); the counting stays | c471854f |

## Improvements (Part B)

| ID | Title | Verdict | Why | Action | Commit |
|---|---|---|---|---|---|
| B-01 | Security notifications and account history | **Quick win** (history) + **Owner decision** (the e-mail) | The password-changed e-mail holds no password since the client launch chat (`mail.password_changed.html.twig`), but `myaac-bootstrap.php:371-372` keeps `mail_send_when_change_password` off with the old reason, and D-W4 (`WEBSITE-PLAN.md:188-189`) says "off". The two lost-account resets write no account history line (`set-new-password.php:73-76`, `recovery-key/step-3.php:38-52`) | History lines for both resets; the e-mail on (owner D-A03; it goes out once SMTP is set) | 275a95db |
| B-02 | Login lockouts that end on time | **Quick win** | `RateLimit.php:47-49`: every try while locked, the right password included (`login.php:47` needs `!exceeded`), moves `last`, so the 30 minutes start again; `:111` saves before `:116` assigns the cleaned list | The lock ends 30 minutes after the try that set it; the message says the minutes left; `load()` assigns first | d5e7c831 |
| B-03 | Keep a failed status check briefly | **Quick win** | `status.php:108-110, 126-134`: while the game server is down, `lastCheck` stays, so every page view probes again (up to `status_timeout`, 1 s, when the server hangs) and rewrites about 15 status rows | An offline answer is kept 10 seconds (no one-at-a-time refresh) | a94e06b6 |
| B-04 | The online list without reloading every character | **Quick win** | `online.php:88` calls `getPlayerLink()`, which loads each character again (`functions.php:99-105`), with `online_cache_ttl` 0 (`myaac-bootstrap.php:343`): about 1,000 extra queries per view at 1,000 online | The link from the name the query already has (escaped) | 5ebfa4f2 |
| B-05 | CAPTCHA table creation in deployment | **No** | `CREATE TABLE IF NOT EXISTS` runs only when a sign-up passes the robot check (rate-limited), changes nothing once the table exists, and the website's database user has all rights on its database by design (`install.sh:224-225`); the GM tools make their table the same way | | |
| B-06 | Separate forms for the guild rank controls | **Quick win** | `guilds.manager.html.twig:76-110`: the Delete forms sit inside the Save All form; browsers ignore a nested `<form>` tag and the first `</form>` closes the outer form, so the first rank's Delete button submits Save All (that rank is not deleted); the later rows work | The Delete forms after the table, each button tied to its form by `form="..."` (confirmed first in the browser's parser: 3 forms, the first Delete in the save form) | 3f04be50 |
| B-07 | The automatic return after login under the CSP | **Quick win** | `account.redirect.html.twig:14` `setTimeout("automaticRedirect()", 1000)` is code in a string, which the enforced CSP (no `unsafe-eval`) blocks: the automatic return never ran (the link worked) | `setTimeout(automaticRedirect, 1000)` (checked in the browser: the return happens) | b4a7136e |
| B-08 | Stronger password storage as one change | **Later** | Real (SHA-1, `myaac-bootstrap.php:172`), but the website, the Go login server and the engine read the same hash: zip 04 (login) is the place | Tracker row (Phase 5, "Astra 03 B-08") | |

## Astra's questions (answers for the reply)

1. **Mail:** off today (no SMTP yet). D-W4: e-mail confirmation and Lost Account by e-mail come on with SMTP (Amazon
   SES or Brevo), before the launch; until then Lost Account says to write to support.
2. **Basic Admin:** only the owner has website Admin today, but GMs will get it for their daily jobs (Anti-Bot,
   Economy, Hall of Fame), so A-03 is fixed now.
3. **Deleted characters:** yes: `data/scripts/globalevents/server_initialization.lua:7` deletes them at every server
   start, and the server restarts at the 06:00 save. A-06 is the text, not a lost slot.
4. Files outside the zip: please don't open files on the PC outside the extracted zip, even when you can; ask for them
   (an extra zip comes with the next round).

## After the fixes (2026-10-05)

- **Owner (D-A03):** "Go" on every recommendation: plain Admin = the three GM pages; the password-changed e-mail on;
  reset links 24 hours; A-06 the texts only; Astra to get the zips by upload, not disk access (Owner to-do).
- **Fixed:** A-01, X-01, A-02, A-03 (and its top bar), A-04, A-05, A-06, B-01, B-02, B-03, B-04, B-06, B-07, one commit
  each with its test (`deploy/tests/p5_astra03.php`, 85 checks). The website's suites pass, the crawl finds 0 problems
  on 150 pages; two failures predate these fixes (checked on the commit before them): `p5_name_corpus` (the NPC "Test
  Server" now passes the name filter although "server" is a staff word) and `p5_rules_page` (the local database still
  has the Server Rules text from before e3d9f6d3 (D77); the bootstrap swaps it on its next run). Tracker rows.
- **Left for later (tracker):** B-08 (stronger password storage, with zip 04); the game's report files are named from
  the client's text (`data/events/scripts/player.lua`, stock: Linux blocks `../` through a missing directory, but the
  name should be cleaned) and its "already reported" check never matches names with spaces.
- **Round 2:** `03-website-accounts-reply-r1.md` and `deploy/out/review-pack/LunarisOT-03-website-accounts-extra1.zip`
  (the fixed files, `OTS_Account.php`, the GM plugin's pages; about 98,600 tokens).
