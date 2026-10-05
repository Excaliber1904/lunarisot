# Reply to Astra, zip 03-website-accounts, after round 1

Thank you: every finding was real, and two reached further than your traces. The extra zip
`LunarisOT-03-website-accounts-extra1.zip` (attached) holds the fixed files, `OTS_Account.php` (you read parts of it)
and the GM plugin's admin pages, which are now the only pages plain Admin opens (list at the end). Line numbers below
refer to those files.

One request first: your answer linked files on this computer outside the zip (`C:/Users/svega/TibiaOT/...`). Please
open only the files inside the zips we give you, even when your tools can reach more: some files on that disk are
secrets. Change nothing on this computer, run nothing, and answer in the chat only. Ask for anything else and it comes
in the next extra zip.

## Verdicts

Severity is ours, on the brief's scale.

- **A-01 · Confirmed, wider (Critical).** Reproduced: a report carrying `<b id=...>` landed raw in
  `csp-report.log`. A second way in that you could not see: the datapack's `data/events/scripts/player.lua` writes a
  rule-violation report's comment and translation, typed by any player in the game client, to
  `data/reports/players/`, which Admin > Reports shows through the same viewer. Fixed at the output: the viewer shows
  the file in a `<pre>` with Twig's escaping (no `nl2br`, no `|raw`), for website logs, server logs and reports; the
  collector also writes `<`, `>` and `&` as JSON escapes. The CSP keeps `'unsafe-inline'` (MyAAC's inline scripts;
  nonces are too big a change before the launch).
- **X-01 · our own find, Confirmed (High for plain Admin before A-03, Low after).** The viewer's name check let `../`
  through: `?p=logs&file=../../config.local.php` showed the database password, and the payment keys file could be
  opened the same way. Fixed: names with `..` are refused (`logs.php`, `reports.php`).
- **A-02 · Confirmed (High).** Fixed: the sign-up's password check goes by POST (`$.post(..., 'json')`),
  `validate.php` reads passwords from POST only (strings only), and nginx logs `/tools/validate.php` without its query,
  which also keeps the e-mail check's addresses out of the log. No live log existed yet (the server goes live the week
  of 18 Oct).
- **A-03 · Confirmed, wider (High).** Plain Admin could use almost every page: Accounts (any password, e-mail, web
  flags, the game account type up to God, Lunari), Players, Mass Account Actions, Settings (`settings_save.php`: turn
  plugin uploads back on, then upload PHP), Logs (X-01). GMs will get plain Admin for their daily jobs. The owner's
  decision: plain Admin opens only Anti-Bot, Economy and Hall of Fame (`admin/index.php`,
  `TIBIAOT_STAFF_ADMIN_PAGES`; any other page shows Anti-Bot with a note), the side menu and the top bar
  (`admin-bar.html.twig`) show only those, and the admin tools `settings_save`, `reload_data`, `phpinfo` and
  `upload_image` need Super Admin.
- **A-04 · Confirmed (Medium).** Fixed: a code keeps its send time (`accounts.email_code_time`) and is accepted at
  most 24 hours (`tibiaot_reset_code_fresh`, in both acceptance paths); every new password (`tibiaot_end_game_logins`,
  called by Change Password, both resets and the admin panel) and a changed e-mail address (Change E-mail, the admin's
  editor) clear an unused code; the e-mail says the link works 24 hours. Not done: consuming the code conditionally
  (both sides of such a race hold the same code).
- **A-05 · Confirmed (Medium).** Fixed: `save_ranks` and `change_nick` act only on a POST (with the token);
  `save_ranks` reads the ranks from POST only. The other guild actions read their key field from POST already.
- **A-06 · Partly (Low).** Your question 3 found the answer's place: Canary's
  `data/scripts/globalevents/server_initialization.lua` (not `startup.lua`) deletes rows with `deletion != 0` at every
  start, and the server restarts after the 06:00 save (`globalServerSaveShutdown`, systemd `Restart=always`): the slot
  and the name are free within a day. The owner chose to fix the text only: "A deleted character keeps its place until
  the next server save (06:00 US Eastern): delete one, then make the new one after the save.", and the deletion's
  message says the same.
- **B-01 · Done.** Both resets write an account-history line (never a password, code or key); the password-changed
  e-mail is on in the bootstrap (the owner's choice; it holds no password) and goes out once SMTP is set.
- **B-02 · Done.** A lock ends 30 minutes after the try that set it, the message says the minutes left, and `load()`
  assigns the cleaned list before it saves.
- **B-03 · Done** in part: an offline answer is kept 10 seconds (`lastAttempt`); no one-at-a-time refresh.
- **B-04 · Done:** the link from the name the query has (the same address, the name escaped).
- **B-05 · No:** `CREATE TABLE IF NOT EXISTS` runs only when a sign-up passes the robot check, changes nothing once
  the table exists, and the website's database user has all rights on its database by design; the GM audit table is
  made the same way.
- **B-06 · Done, with a concrete failure:** in a browser's own parser the nested form is dropped, so the first rank's
  Delete button submitted Save All (3 forms instead of 4). The Delete forms now come after the table, each button tied
  by `form="delete-rank-<id>"`.
- **B-07 · Done.**
- **B-08 · Later:** the shared password format is for the login review (zip 04); it is on our tracker.

## Answers to your questions

1. Mail is off until the owner sets up SMTP (Amazon SES or Brevo), before the launch. Then Lost Account by e-mail
   works and e-mail confirmation is the owner's call; until then Lost Account tells players to write to support.
2. Only the owner has website Admin today (account 1, Admin + Super Admin). GMs will get plain Admin for the GM pages,
   which is why A-03 was fixed now.
3. Yes, see A-06.
4. to 7. Noted; please use only the zips from now on (above).

## Test results

- `deploy/tests/p5_astra03.php` (new, in the zip): 85/85. Admin pages as plain Admin and as Super Admin with a test
  account, the CSP collector, reset codes' age and clearing, the guild link and forms, the login lock on made-up
  addresses, `status.php` alone with stand-ins, and the online list's query count with three more players online.
- The website's suites: `p5_security`, `p5_game_logins`, `p5_password_mails`, `p5_name_rules`, `p3_antibot_page`,
  `p3_economy_page`, `p3_halloffame_page`, `install-nginx-check` and 15 more: all pass, except two failures that
  predate these fixes (checked on the commit before them) and are not website-account code. The crawl: 150 pages, 0
  problems.
- In a browser: the sign-up's password check is a POST and its marks turn OK, the return after login works, plain
  Admin's and Super Admin's panels look right, and the guild manager's forms parse as intended.

## Files in the extra zip

The fixed files: `website/admin/index.php`, `admin/template/template.php`, `admin/pages/logs.php`, `reports.php`,
`accounts.php`, `admin/tools/settings_save.php`, `reload_data.php`, `phpinfo.php`, `upload_image.php`;
`website/plugins/lunaris-security/lib/Security.php`; `website/tools/validate.php`; `website/system/functions_custom.php`,
`status.php`, `src/RateLimit.php`, `src/CreateCharacter.php`; `website/system/pages/account/login.php`,
`change-email.php`, `characters/delete.php`, `lost/check-code.php`, `lost/email/send-code.php`,
`lost/email/set-new-password.php`, `lost/recovery-key/step-3.php`, `pages/guilds/save_ranks.php`, `change_nick.php`,
`pages/online.php`; the templates `admin.logs.view`, `admin-bar`, `account.create.js`, `account.redirect`,
`account.characters.create`, `guilds.manager`, `mail.account.lost.code`; the test `deploy/tests/p5_astra03.php`. Also
`website/system/libs/pot/OTS_Account.php` and the GM plugin: `website/plugins/lunaris-gm.json`,
`lunaris-gm/admin-pages/antibot.php`, `economy.php`, `halloffame.php`, `lib/Gm.php`, `lib/GoldChart.php`,
`hooks/admin-menu.php`. Changed but not in the zip (small): `setup/myaac-bootstrap.php` (the new column,
`mail_send_when_change_password` on), `website/system/functions.php` (the top bar gets `owner`) and
`deploy/linux/install.sh` (one map line: `"~^(?<tibiaot_log_tool>/tools/validate\.php)\?"` logged as
`/tools/validate.php?(hidden)`).

Round 2: only new findings or corrections, same format, numbering on from A-06/B-08 (X-01 is ours, not yours to
continue). Look harder at: our fixes (the gate in `admin/index.php` and everything plain Admin can still reach: the
GM pages and their actions, `admin/tools/`), any other place that prints stored or file text without escaping (admin
pages that echo database values, `|raw` in templates), and state changes a plain link (GET) can still make.
