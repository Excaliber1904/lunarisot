Round 2 for zip 03-website-accounts. Thank you: all six of your problems were real (A-06 in part), two reached further
than your traces, and we found one more ourselves (X-01 below). All are fixed with tests. The attached
`LunarisOT-03-website-accounts-extra1.zip` (the same files as one text file: `LunarisOT-03-website-accounts-extra1.txt`,
if the zip does not open) holds the fixed files, `OTS_Account.php` and the GM plugin's pages (list at the end). Its
`00-BRIEF.md` is the same brief as before; the answer format is unchanged.

## First: stay inside the attachments, and change nothing on this computer

- **Read only the files in the attachments of this chat** (the zip-03 export from round 1 and this extra1), even when
  your tools can reach more: your round-1 answer linked files on this computer outside the zip
  (`C:/Users/svega/TibiaOT/...`), and some files on that disk are secrets. Where a file is in both, extra1 wins.
- **Never create, change, move or delete any file or folder on this computer, and never run anything there** (no
  program, script, test, shell or git command): other work is going on in that folder right now.
- **Answer in this chat only**, as text (no files written anywhere).
- If you need a file that is not attached, ask for it at the end; it comes in the next extra zip.

## Not in this round (other reviews cover these: don't review them, don't ask for their files)

- **Payments (zip 02, another Astra chat, three rounds so far):** the payments plugin
  (`website/plugins/lunaris-payments/`: Buy Lunari, VIP, Founder Packs, the return page, webhooks, Admin > Payments),
  checkout limits, coins, VIP time, Founder packs, loyalty, the in-game store (Lua) and the engine's coin functions.
- **The game login (zip 04):** the login server, remember-me tokens, game keys, the clients' login, and the shared
  password format (your B-08: zip 04 gets that question).
- **Website features (zip 10, later):** our feature plugins and theme (`lunaris-site`, `lunaris-rankings`,
  `lunaris-events`, `lunaris-discord`, `lunaris-client`, `templates/tibiacom`), and the GM pages' correctness, charts
  and load. Only the GM pages' security is yours in this round (1b below).
- **The server setup (zip 01):** nginx, `install.sh`, backups.

## What we need from you in this round

1. **Check our round-1 fixes for mistakes and new holes.** In particular:
   a. **The admin gate (A-03):** `admin/index.php` (`TIBIAOT_STAFF_ADMIN_PAGES` and every way `$page` and `$file` are
      decided: `?p=` values, `plugins/...` paths, plugin admin pages, hooks, `?action=` handling, the dashboard's
      POSTs), `admin/template/template.php` (the menu filter), the top bar (`admin-bar.html.twig`, `owner` from
      `system/functions.php`), the four `admin/tools/` files we changed, and anything under `admin/` that runs
      without going through `admin/index.php`. Can plain Admin (web flags 1) reach any page, tool or action outside
      Anti-Bot, Economy and Hall of Fame?
   b. **The GM plugin** (`plugins/lunaris-gm/`, now the only pages plain Admin opens): can a GM do more there than its
      job (reviewing anti-bot flags, economy alerts, Hall of Fame voids), e.g. reach accounts, money or files, or
      rewrite the audit log? Does any player-controlled text (character names, `!report` reasons, notes, IP labels)
      reach these pages unescaped, so that a player's script would run in a GM's or the owner's session? Is every
      action CSRF-checked?
   c. **The log viewer (A-01, X-01):** `admin/pages/logs.php`, `reports.php`, `admin.logs.view.html.twig`,
      `plugins/lunaris-security/lib/Security.php` (`collectReport`).
   d. **Reset codes (A-04):** `system/functions_custom.php` (`tibiaot_reset_code_fresh`, `tibiaot_end_reset_code`,
      `tibiaot_end_game_logins`), `lost/check-code.php`, `lost/email/send-code.php`, `lost/email/set-new-password.php`,
      `lost/recovery-key/step-3.php`, `change-email.php`, `admin/pages/accounts.php`.
   e. **The rest:** `tools/validate.php` with `account.create.js.html.twig` (A-02), `guilds/save_ranks.php` and
      `change_nick.php` (A-05), `src/RateLimit.php` with `pages/account/login.php` (B-02), `status.php` (B-03),
      `pages/online.php` (B-04), `guilds.manager.html.twig` (B-06), `account.redirect.html.twig` (B-07).
2. **Look harder where round 1's problems clustered**, in the zip-03 export:
   - other places that print stored or file text without escaping: admin pages that echo database values
     (`admin/pages/accounts.php` and `players.php`: account logs, store history, comments), `|raw` in templates,
     `echo` of request values;
   - state changes a plain link (GET) can still make: pages that act on `$_REQUEST` or `$_GET`, since `csrfProtect()`
     passes every GET;
   - admin rights checked in one place but not in another.
3. **New findings in the extra files:** `OTS_Account.php` (`save`, `logAction`, `getPlayersList`, `find`,
   `findByEMail`).

## Ground rules (please keep to them)

- **Read and report only** (see "First" above). Do not send replacement files, rewritten functions, patches, diffs,
  scripts or commands, and do not return modified copies of our files. Describe each fix in words, with at most 30
  lines of code as a hint, as the brief says. A Claude chat checks every finding against our real code and writes the
  fix.
- **Only new findings or corrections.** Do not repeat A-01 to A-06, B-01 to B-08 or X-01, unless our fix of one is
  wrong or incomplete: then a correction that names the ID. Number new findings A-07, A-08 ... and B-09, B-10 ...
- **The same format as before** (`00-BRIEF.md`): Part A, Part B, then questions; every Part A item with a concrete
  trigger tied to specific lines in the attached files.
- **No secrets.** You need no keys, passwords, server addresses, `config.lua` or `.local` files, and we won't send
  them; ask for the code instead.
- If something you need is missing, list it at the end (at most 10 items, each with the reason).

## Our verdicts on round 1

Severity is ours, on the brief's scale.

- **A-01 · Confirmed, wider (Critical).** Reproduced: a report carrying `<b id=...>` landed raw in `csp-report.log`.
  A second way in that you could not see: the datapack's `data/events/scripts/player.lua` writes a rule-violation
  report's comment and translation, typed by any player in the game client, to `data/reports/players/`, which
  Admin > Reports shows through the same viewer. Fixed at the output: the viewer shows the file in a `<pre>` with
  Twig's escaping (no `nl2br`, no `|raw`), for website logs, server logs and reports; the collector also writes `<`,
  `>` and `&` as JSON escapes. The CSP keeps `'unsafe-inline'` (MyAAC's inline scripts; nonces are too big a change
  before the launch).
- **X-01 · our own find, Confirmed (High for plain Admin before A-03, Low after).** The viewer's name check let `../`
  through, so it could open the website's local config (the database password) or the payment keys file as a "log".
  Fixed: names with `..` are refused.
- **A-02 · Confirmed (High).** Fixed: the password check goes by POST (`$.post(..., 'json')`), `validate.php` reads
  passwords from POST only (strings only), and nginx logs `/tools/validate.php` without its query (that also keeps the
  e-mail check's addresses out of the log). No live log existed yet.
- **A-03 · Confirmed, wider (High).** Plain Admin could use almost every page: Accounts (any password, e-mail, web
  flags, the game account type up to God, Lunari), Players, Mass Account Actions, Settings (`settings_save.php`: turn
  plugin uploads back on, then upload PHP), Logs (X-01). GMs get plain Admin for their daily jobs. The owner's
  decision: plain Admin opens only Anti-Bot, Economy and Hall of Fame (any other page shows Anti-Bot with a note), the
  side menu and the top bar show only those, and `settings_save`, `reload_data`, `phpinfo` and `upload_image` need
  Super Admin.
- **A-04 · Confirmed (Medium).** Fixed: a code keeps its send time (`accounts.email_code_time`) and is accepted at
  most 24 hours; every new password (`tibiaot_end_game_logins`: Change Password, both resets, the admin panel) and a
  changed e-mail address (Change E-mail, the admin's editor) clear an unused code; the e-mail says the link works 24
  hours. Not done: consuming the code conditionally (both sides of such a race hold the same code).
- **A-05 · Confirmed (Medium).** Fixed: `save_ranks` and `change_nick` act only on a POST (with the token);
  `save_ranks` reads the ranks from POST only. The other guild actions read their key field from POST already.
- **A-06 · Partly (Low).** Canary's `data/scripts/globalevents/server_initialization.lua` (not `startup.lua`) deletes
  rows with `deletion != 0` at every start, and the server restarts after the 06:00 save: the slot and the name are
  free within a day. The owner chose to fix the texts only ("A deleted character keeps its place until the next server
  save (06:00 US Eastern): delete one, then make the new one after the save.").
- **B-01 · Done.** Both resets write an account-history line (never a password, code or key); the password-changed
  e-mail is on (the owner's choice; it holds no password) and goes out once SMTP is set.
- **B-02 · Done.** A lock ends 30 minutes after the try that set it, the message says the minutes left, and `load()`
  assigns the cleaned list before it saves.
- **B-03 · Done** in part: an offline answer is kept 10 seconds (`lastAttempt`); no one-at-a-time refresh.
- **B-04 · Done:** the link from the name the query has (the same address, the name escaped).
- **B-05 · No:** `CREATE TABLE IF NOT EXISTS` runs only when a sign-up passes the robot check, changes nothing once the
  table exists, and the website's database user has all rights on its database by design.
- **B-06 · Done, with a concrete failure:** in a browser's own parser the nested form is dropped, so the first rank's
  Delete button submitted Save All (3 forms instead of 4). The Delete forms now come after the table, each button tied
  by `form="delete-rank-<id>"`.
- **B-07 · Done.**
- **B-08 · Moved to zip 04** (the login review), where the login server and the engine read the same hashes.

## Answers to your questions

1. Mail is off until the owner sets up SMTP (Amazon SES or Brevo), before the launch. Then Lost Account by e-mail
   works and e-mail confirmation is the owner's call; until then Lost Account tells players to write to support.
2. Only the owner has website Admin today (account 1, Admin + Super Admin). GMs will get plain Admin for the GM pages,
   which is why A-03 was fixed now.
3. Yes, see A-06.
4. to 7. Noted; please use only the attachments from now on (above).

## Test results

- `deploy/tests/p5_astra03.php` (new, in the zip): 85/85. Admin pages as plain Admin and as Super Admin with a test
  account, the CSP collector, reset codes' age and clearing, the guild link and forms, the login lock on made-up
  addresses, `status.php` alone with stand-ins, and the online list's query count with three more players online.
- The website's suites (`p5_security`, `p5_game_logins`, `p5_password_mails`, `p5_name_rules`, the three GM page
  suites, `install-nginx-check` and 15 more) pass, except two failures that predate these fixes (checked on the
  commit before them) and are not account code. The crawl: 150 pages, 0 problems.
- In a browser: the sign-up's password check is a POST and its marks turn OK, the return after login works, plain
  Admin's and Super Admin's panels look right, the guild manager's forms parse as intended.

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
`hooks/admin-menu.php`. Changed but not attached (small): `setup/myaac-bootstrap.php` (the new column,
`mail_send_when_change_password` on), `website/system/functions.php` (the top bar gets `owner`) and
`deploy/linux/install.sh` (one line in nginx's log map: `/tools/validate.php` is logged without its query).

Round 2: only new findings or corrections, same format, numbering on from A-06/B-08 (X-01 is ours, not yours to
continue). Look harder at: our fixes (the admin gate above all), the GM pages' security, stored or file text printed
without escaping in the admin panel and the templates, and state changes a plain link (GET) can still make.
