# MyAAC 2.0-alpha (ed90791) -> upstream: security inventory for LunarisOT

Snapshot taken 2026-10-02. Our website is MyAAC commit `ed90791` (2026-09-26, the tip of upstream's `2.x` branch) plus
the files listed in `deploy/PATCHES.md`. Upstream's `main` (1.x) and `2.x` have nothing newer. `develop` (now 3.0-dev)
has 14 newer commits; none of them is a security fix. So there is no HIGH upstream port. Every upstream security fix
of 2025-2026 is already in our copy (checked file by file below). What is left is hardening found while reading the
settings, and three upstream weaknesses that upstream has not fixed yet (last section). Nothing here has been applied.

## How this was made

- Blobless clone of github.com/slawkens/myaac in `%TEMP%\lunaris-upstream\myaac` (outside the repo).
  `git branch -a --contains ed90791`, then `git log ed90791..origin/<branch>` for every branch. Diffs read for all 14
  newer `develop` commits (the Blacktek one without its deleted images), the 2FA branch's account files, and open
  PR #341 (fetched as `pull/341/head`).
- Our copy: every tracked `website/` file compared with the `ed90791` tree by blob id; the 24 files that differ were
  diffed with line endings ignored. Each 2025-2026 upstream security fix was then looked up in our files (lines below).
- 15 unauthenticated GitHub API calls (plus 2 rate-limit checks): security advisories, releases, repo, open PRs and
  issues, one issue search, advisories for our installed library versions. NVD API keyword search "myaac".
  OTLand: web search + 1 firecrawl search.
- Settings: `website/system/settings.php` and the places each key is read. Current values read-only with a scratch
  PHP script (`SELECT name, key, value FROM myaac_settings`, `config.local.php` keys with secrets hidden, menus, forum
  boards, accounts with web flags). No writes.
- Raw notes and both scripts: `%TEMP%\lunaris-upstream\myaac-notes` (commit lists, diffs, file comparison, settings
  dump, API answers).
- Re-run: `git -C <clone> fetch`, then `git log --oneline ed90791..origin/2.x` (and `..origin/main`,
  `..origin/develop`); check GitHub releases and security advisories. Last reviewed: `2.x` ed90791, `main` 2881a5f1,
  `develop` 80c96b35, open PRs #341, #327, #381.

## Key facts

- **Base:** `ed90791` "Merge branch 'main' into 2.x", 2026-09-26 19:04 +0200 (slawkens). It is the tip of `2.x` and is
  also inside `develop` and `feature/2fa`; it is not in `main` (main is merged into it). Our `common.php`:
  `MYAAC_VERSION = '2.0-alpha'`, `DATABASE_VERSION = 52`.
- **Branches:** `main` = 1.x, the default branch, source of the v1.x releases. `2.x` = the 2.0 preview. `develop` =
  3.0-dev since 2026-09-16 (`2cc187a8`). Fixes land on `main` first and reach `2.x` as "Merge branch 'main' into 2.x".
- **After our base:** `main` 0 commits (its tip `2881a5f1`, 2026-09-26, is inside our base), `2.x` 0, `develop` 37
  (14 own commits + 23 merges of `2.x` and `main`; tip `80c96b35`, 2026-09-28). Not merged anywhere: open PR #341
  (security: deny rules), #327 (2FA, work in progress), #381 (admin permissions); feature branches blacktek-toml,
  docker-new, dashboard-insights (features only).
- **Releases:** none after our base. Newest: v1.9.5 (2026-09-23) and v2.0-alpha (2026-08-11, a pre-release whose notes
  say "DO NOT USE ON PRODUCTION"). Both are inside our base, so we have every 1.9.x fix, on a pre-release branch.
- **Advisories / CVEs:** GitHub security advisories for the repo: none. NVD lists 2 MyAAC CVEs; neither applies.
  CVE-2023-7076: bug tracker XSS up to 0.8.13; the bug tracker left the core in 2023 and we have none.
  CVE-2024-8783: OpenTibiaBR's fork, forum `new_post.php`, up to 0.8.16; our `new_post.php:45` escapes the topic.
- **OTLand:** no separate notices found; GitHub release notes are the channel. v1.9.0: code scanned by Gesior, many
  fixes. v1.9.1: installer hole that "allows to give admin rights"; check accounts with `web_flags = 3`. Here only
  account 1 has it, set on purpose by `setup/myaac-bootstrap.php:264`.
- **0.8 branch:** its 2026 security fixes all exist in our base as 1.x commits (sessions, Cloudflare IP, bbcode, open
  redirect, 404 escaping, polls removed). The two "copilot security review" branches (2026-04) are fully merged.
- **Our copy vs base:** 2,297 of 2,363 upstream files are identical. 24 differ, all listed in PATCHES.md; the changes
  are small and additive and remove no upstream security line. 42 upstream-only: CI and dev files, `login.php`, the
  signature and template fonts (all removed on purpose), and cache and item placeholder files (on disk, but ignored
  by our git).
- **Libraries:** `vendor/` matches `composer.lock` exactly (twig 3.30.0, phpmailer 6.12.0, guzzle 7.15.2, psr7
  2.13.1, symfony 6.4.x). Front end: tinymce 7.9.3, jquery 3.7.1, jquery-ui 1.14.1, bootstrap 4.6.2. GitHub's advisory
  database has no advisory for any of these versions (bootstrap's CVE-2024-6531 was withdrawn). develop only adds
  devium/toml and php-ds.
- **3.0 warning:** develop changes or deletes 16 of our 24 patched files (it deletes `monsters.php`, `ots-info.php`,
  the Spells/NPCs/Weapons/Monsters loaders and `spells.html.twig`) and needs PHP 8.2. Moving to 3.0 means redoing
  those patches. Follow `2.x`.

## Counts

- Newer upstream work read: 14 `develop` commits + 3 open PRs. Security fixes among them: 0.
- Priorities of those 17 rows: HIGH 0, MEDIUM 0, LOW 3, watch 2, skip 12.
- Upstream security fixes before our base, checked present in our copy: 22 rows (32 commits), all done.
- Hardening from the settings review (not upstream code): MEDIUM 4, LOW 4. Weaknesses upstream has not fixed: 3
  (1 MEDIUM, 2 LOW).

## Upstream commits after our base

develop's dates can be older than our base: develop is never merged back into `2.x`.

| commit | date | title | what it fixes | in our copy? | priority | note |
|---|---|---|---|---|---|---|
| `f5af1f1f` | 2026-08-24 | Require PHP 8.2 | CI test matrix | no | skip | |
| `9e0349c2` | 2026-08-24 | Settings: more input types and attributes (#386) | nothing; admin settings form | no | skip | attributes come from code, not users |
| `a59232d0` | 2026-08-26 | mail_admin is not here anymore | installer template | no | skip | |
| `427dd12c` | 2026-08-26 | Install: use loader from twig.php | installer refactor | no | skip | |
| `f7083895` | 2026-09-05 | Docker rewrite (#388) | Docker files; `MYAAC_CONFIG_DIR` lets config.local.php live outside the web root; ip.txt may hold `*` (anyone may install) | no | LOW | our nginx already 404s config.local.php and it is mode 640; never put `*` in ip.txt |
| `2cc187a8` | 2026-09-16 | 3.0-dev | version string | no | skip | |
| `a16296d5` | 2026-09-23 | Refactor: take status ip and port from settings | not security: drops the config.lua port guessing | no | LOW | touches our patched `status.php` (see PATCHES "always queries status on 7171") |
| `885295bb` | 2026-09-25 | Admin dashboard rewrite (#391) | feature: plugin dashboard modules | no | skip | admin-only, keeps CSRF |
| `fa7e2523` | 2026-09-25 | Fix reset dashboard statistics | UI | no | skip | |
| `378aa561` | 2026-09-26 | Initial Blacktek support (#354) | feature; it also skips the account-create IP cooldown when an env var `CI` exists | no | skip | do not take the CI bypass |
| `1a0e3c4d` | 2026-09-26 | PHP 8.2 is required | version gate | no | skip | |
| `816bb5e7` | 2026-09-26 | Update composer.lock | adds devium/toml 1.1.0, php-ds 1.8.0 | no | skip | no security notes |
| `1198673a` | 2026-09-26 | Update phpstan.neon | dev tooling | no | skip | |
| `80c96b35` | 2026-09-28 | Refactor to use spaceship operator | router sort, same result | no | skip | touches our patched `router.php` |
| PR #341 (`6f29ef26`..`b2173a43`, open) | 2025-12-05 | fix(security): block direct access (gpedro) | deny `.twig`, vendor, node_modules, system, install's includes/steps/tools, admin's includes/pages/tools (Apache file and nginx sample) | partly: our nginx denies system, vendor, install, config.local.php, .md .json .dist .sql .lock .log | LOW | add `.twig` and admin's includes/pages/tools |
| PR #327 `feature/2fa` (open) | 2025-06-22..2026-09-26 | Two-factor auth, work in progress (71 own commits) | e-mail codes and app (TOTP) 2FA, recovery keys, trusted devices, 2FA on admin login, one failed-code mail per 10 min | no | watch | not ready: its new `lost.php` prints the typed e-mail/name unescaped; take it only after it is merged into 2.x |
| PR #381 `feature/admin-permissions` (open) | 2026-08-03 | Admin permissions system (4 commits) | per-page rights for admins | no | watch | we have one admin |

## Upstream security fixes before our base (checked in our copy)

| commit | date | title | what it fixes | in our copy? | priority | note |
|---|---|---|---|---|---|---|
| `a1ee2a41`, `0fd3906c` | 2026-06-16, 2026-08-11 | Fix: Admin-to-RCE exploit chain | the admin router ran any file reached by a `plugins/../` path (with an uploaded fake image = PHP run) | yes, `admin/index.php:55` | done | |
| `279ae0ba`, `17ebad5b` | 2026-06-16 | Don't allow PHP uploaded as image | editor images and guild logos must be real images | yes, `admin/tools/upload_image.php:45-51`, `system/pages/guilds/change_logo.php:69-74` | done | guilds are on here |
| `f4086635` | 2026-06-10 | Rewrite how install works | installer only for IPs in `install/ip.txt`, refused once `install/install.lock` exists | yes, `install/index.php:28-36, 206` | done | we ship ip.txt (loopback only) and no install.lock; nginx 404s /install (port list 9) |
| `8e7cb12a`, `0a0a8e73` | 2026-06-10 | Don't trust Cloudflare IP, can be spoofed | visitor IP no longer read from CF-Connecting-IP / X-Forwarded-For | yes, `system/compat/base.php:78-79` | done | behind a proxy use nginx real_ip, not headers |
| `328f65c3`, `392eacea`, `e828ae27` | 2026-06-06 | Security: fix some session vulnerabilities | strict session mode, HttpOnly cookie, SameSite setting (Lax) | yes, `common.php:179-188` | done | no Secure flag (port list 5) |
| `6f2bfd21` | 2026-06-06 | Do not save sessions in the system folder | sessions in PHP's own folder | yes, `common.php` has no save path | done | install.sh still makes `system/php_sessions` (unused) |
| `0e05213c` | 2026-09-05 | Throw if the session cannot be started | fails closed | yes, `common.php:190` | done | |
| `70f4ff26` | 2026-06-06 | Fix: safer CSRF token generation | token from `random_bytes(32)` | yes, `system/src/CsrfToken.php:18` | done | |
| `65a6895d` | 2026-06-06 | Fix: CSRF token non-constant-time compare | `hash_equals` | yes, `system/src/CsrfToken.php:73` | done | |
| `a1c1c8fc` | 2026-06-06 | Fix: open redirect via redirect parameter | redirect must start with BASE_URL | yes, `system/pages/account/manage.php:26` | done | |
| `1379f8d5` | 2026-06-10 | Fix: XSS in account redirect link | redirect JS-escaped | yes, `system/templates/account.redirect.html.twig:16` | done | |
| `065c1f00` | 2026-06-06 | escapeHtml in 404 & 405 | requested URL escaped | yes, `system/pages/404.php:16`, `405.php:16` | done | |
| `29091368` | 2026-06-06 | Fix: escapeHtml uses UTF-8 | ENT_QUOTES + UTF-8 | yes, `system/functions.php:1767-1768` | done | our functions.php patch is 2 lines elsewhere |
| `a20a9b7b` | 2026-06-06 | Fix inline JavaScript in forum bbcode | url/img only http(s), colours checked | yes, `system/src/Forum.php:282-318` | done | the forum is on here |
| `6db738a8`, `e52d9e48` | 2026-01-31 | Forum: XSS in board name | board names escaped | yes, `system/pages/forum/new_post.php:45` and 3 more | done | |
| `141a6f33` | 2026-06-16 | Fix: protect FAQ with CSRF | FAQ edit actions | yes, `system/pages/faq.php:16` | done | |
| `b6fc73c8` | 2026-05-19 | Move polls to plugins, may have SQL injection | polls page removed | yes: no `polls.php`, no polls plugin | done | |
| `56bd7ec5` | 2025-09-28 | Prevent injection in `$db->hasColumn` | column name quoted | yes, `system/libs/pot/OTS_DB_MySQL.php:249` | done | |
| `5861efdb` | 2025-11-06 | Settings: escapeHtml in values | admin settings form escaped | yes, `system/src/Settings.php:259, 280` | done | |
| `54265f42` | 2026-02-06 | Block create-account spam by IP | one account per IP per 10 min | yes, `system/pages/account/create.php:48-55` | done | setting below |
| `ac9a3282` | 2026-04-24 | Highscores: prevent mass queries | query flood from getPlayerLink | yes (file) | done | our rankings plugin replaced MyAAC's page anyway |
| `10cd71a6`, `c720ccc4`, `dca904e6`, `29faa4f6`, `3c0cb53e` | 2025-06-09..2025-09-23 | Add missing csrf() | account manage, change e-mail, success pages, tibiacom login | yes, e.g. `templates/tibiacom/account.management.html.twig:17` | done | |

## Our security settings

"ours" is the local value; the VPS gets the same (`setup/myaac-bootstrap.php:157-172` and `:314-345`), except
site_url. "default" means the key is not in `myaac_settings` or `config.local.php`, so the default applies.
Paths are under `website/` unless noted.

| setting | what it does | default | ours | note (where it is read) |
|---|---|---|---|---|
| `env` (config) | prod: PHP errors hidden, no Whoops page, no debug bar, cache on | prod | prod | `common.php:159`, `system/init.php:30-35`; dev would also switch off the login lock (no cache) |
| `csrf_protection` | POST forms need the session's token | true | default (true) | `system/src/CsrfToken.php:64`; GET requests are not checked |
| `session_samesite` (config) | SameSite of the session cookie | Lax | default (Lax) | `common.php:181-188`; "None" drops the attribute |
| session cookie (code) | strict mode, HttpOnly, SameSite; no Secure; lifetime 0; name PHPSESSID; PHP's save path | - | same | `common.php:178-191`; see Sessions below |
| `session_prefix` | prefix of the `$_SESSION` keys (not the cookie name) | myaac_ | default | `system/functions.php:1107-1125` |
| idle logout (code) | logged out after 15 min idle unless "remember me" | - | same | `system/login.php:20-22`; "remember me" ends when PHP deletes the session file |
| `account_login_ipban_protection` | locks an IP after failed logins; the site and admin logins share it | true | default (true) | `system/pages/account/login.php:30-31`; works only with the cache on (`system/src/RateLimit.php:46`) |
| `account_login_attempts_limit` | failed logins before the lock | 5 | default (5) | per IP (REMOTE_ADDR) |
| `account_login_ban_time` | lock length in minutes | 30 | default (30) | |
| `account_create_ip_block_cooldown` | one new account per IP per N minutes | 10 | default (10) | `system/pages/account/create.php:48-55` |
| captcha | none in core (MyAAC points to a reCAPTCHA plugin) | - | none | account creation and login rely on the IP limits |
| `account_login_by_email` / `account_login_by_email_fallback` | log in with the e-mail; also with the account name | false / false | true / true | `system/pages/account/login.php:35-45`; the admin can log in as "admin" |
| password rules (code) | 8-29 characters, at least one letter and one digit | - | same | `system/src/Validator.php:147-170` |
| `database_encryption` (config) | password hash: sha1, no salt (Canary's format) | sha1 | sha1 | `system/functions.php:354`; fixed by Canary and the login server |
| `mail_enabled` | e-mail features: lost account, verification, notices | false | default (false) | lost account and e-mail verification stay off until mail is set up |
| `account_mail_verify` | the e-mail must be confirmed before logging in | false | default (false) | `system/pages/account/login.php:50`, `create.php:246` |
| `mail_send_when_change_password` | e-mails the NEW PASSWORD in plain text | true | default (true) | `system/pages/account/change-password.php:76-80`; turn off before mail goes on |
| `mail_send_when_generate_reckey` | e-mails the recovery key | true | default (true) | |
| `mail_lost_account_interval` | seconds between lost-account mails | 60 | default (60) | `system/pages/account/lost/email/send-code.php:33` |
| `account_mail_change` | days before a new e-mail address takes effect | 2 | default (2) | `system/pages/account/change-email.php:48` |
| `account_mail_block_plus_sign` | refuses name+tag@ addresses | true | default (true) | `system/src/Validator.php:124` |
| `smtp_security` | SMTP encryption | None | default (None) | `system/functions.php:951`; pick TLS when mail is set up |
| `admin_plugins_manage_enable` | upload, enable, uninstall plugins (a zip is unpacked into the web root) | true | default (true) | `admin/pages/plugins.php:20`, `system/src/Plugins.php:720`; on the VPS PHP cannot write the web root (`deploy/linux/install.sh:372-376`), so an upload fails there anyway |
| `admin_pages_php_enable` | PHP code in Admin > Pages | false | default (false) | `system/src/Admin/Pages.php:34` |
| admin 2FA / IP allow-list | none in our copy | - | none | upstream 2FA is work in progress (#327); `admin/.htaccess` allow-list is Apache-only and commented out; account 1 is both website super admin and the game's GOD account |
| `html_head`, `html_body`, `html_footer` | the admin's raw HTML on every page | empty | default (empty) | `system/functions.php:525-540`; admin trust only |
| `anonymous_usage_statistics` | reports to MyAAC's authors every 30 days | true | false | `index.php:128` |
| `account_country_recognize` | country lookup at ipinfo.io on account creation | true | default (true) | `system/pages/account/create.php:350-358`; never runs: line 352 compares `getSession()` with false, but it returns null |
| `forum` | built-in forum | site | default (site) | on: menu "Forum", 5 boards, 0 posts (see the last section) |
| `forum_post_interval` | seconds between forum posts | 30 | default (30) | `system/pages/forum/new_post.php:95` |
| `database_log` (config) | logs every query to `system/logs/database.log` | false | not set (false) | keep off |
| installer gate (code) | installer only for IPs in `install/ip.txt` and only without `install/install.lock` | - | ip.txt = 127.0.0.1, 127.0.0.2, ::1, shipped in the bundle; no install.lock | `install/index.php:28-36, 206`; nginx 404s /install (`deploy/linux/install.sh:402`) |
| security headers | MyAAC sends none (only `X-XSS-Protection: 0` on the news and page editors) | - | nginx: `server_tokens off` only | `deploy/linux/install.sh:390` |

### Sessions: how they start and where to harden

- Every web request starts the session in `common.php:178-191`: `session.use_strict_mode = 1`, then
  `session_set_cookie_params(['httponly' => true, 'samesite' => ... ?? 'Lax'])`, then `session_start()`. No `secure`,
  no lifetime (the cookie ends with the browser), the default name `PHPSESSID`, PHP's own save path (Ubuntu:
  `/var/lib/php/sessions`, removed by cron after `session.gc_maxlifetime`, 24 minutes by default).
- Login (`system/pages/account/login.php:55-57`): `session_regenerate_id()` (the old file is kept, not deleted), then
  the account id and its password hash go into the session; every request compares that hash with the database
  (`system/login.php:20-22`). Logout (`system/logout.php`) removes those keys and makes a new CSRF token; it does not
  destroy the session.
- Hardening point A (code, one line, needs a PATCHES row): add `'secure' => isHttps()` to the array in
  `common.php:185-188` (`isHttps()` is in the same file, line 193). Local http://localhost keeps working.
- Hardening point B (no MyAAC change): install.sh writes a php-fpm ini with `session.cookie_secure = 1` (and a
  `session.name`). `session_set_cookie_params` with an array changes only the keys it is given, so the ini value should
  stay; check the `Set-Cookie` header afterwards.
- Headers belong in nginx. install.sh writes the site at lines 382-420 and keeps the file once certbot has edited it,
  so put the headers in an `include` snippet that install.sh writes on every run.

## Port list

From upstream, in priority order:

1. LOW, 10 min: PR #341's extra deny rules in our nginx site: `\.twig$`, `^/admin/(includes|pages|tools)/`,
   `node_modules`. Change install.sh's site text and the live VPS file.
2. LOW, 20 min, not security: `a16296d5` (status ip and port from settings). Take it with the next 2.x sync and
   merge it with our `status.php` patch.
3. LOW, optional: `MYAAC_CONFIG_DIR` from `f7083895` (config.local.php outside the web root). We already return 404
   for it and it is mode 640; only worth it as part of a 2.x sync.
4. Watch: #327 (2FA, also on the admin login) and #381 (admin permissions). Re-check at every sync and before the
   launch (2026-12-12). Follow `2.x` and `main`'s releases, not `develop` (3.0).

Hardening found in the settings review (not upstream code):

5. MEDIUM, 15 min: Secure flag on the session cookie (point A or B above). Test: log in over https and look for
   `secure` in `Set-Cookie`.
6. MEDIUM, 30 min: nginx headers: `Strict-Transport-Security` (once HTTPS works), `X-Content-Type-Options: nosniff`,
   `X-Frame-Options: SAMEORIGIN`, `Referrer-Policy: strict-origin-when-cross-origin`. No CSP yet (inline scripts
   everywhere). Run `scripts/web-crawl-test.ps1` afterwards.
7. MEDIUM, 20 min: protect `/admin/` in nginx (basic auth or the owner's IPs) until upstream 2FA lands. The admin login
   is only rate-limited per IP, and account 1 is also the game's GOD account.
8. MEDIUM, 5 min, before mail goes on: `mail_send_when_change_password` false, `account_mail_verify` true,
   `smtp_security` TLS, in `setup/myaac-bootstrap.php`.
9. LOW, 10 min: installer leftovers. The bootstrap writes `install/install.lock`; `deploy/build-bundle.ps1:50-52`
   leaves out `install/ip.txt`. nginx already blocks /install, so this is a second lock.
10. LOW, 2 min: `admin_plugins_manage_enable` false in the bootstrap (our plugins ship in the bundle).
11. LOW, 2 min: nginx: no PHP under `/images/` (guilds, editor and gallery are writable by PHP).
12. LOW, 5 min: our own router patch redirects to the raw `REQUEST_URI` (`system/router.php:242`). A link starting with
    `//other.host` would leave the site, but only in the short moment the route cache is stale. Redirect to
    `BASE_URL` plus the path without its leading slashes.

Note: if a proxy or Cloudflare is ever put in front, set nginx `real_ip` from the proxy's ranges. Otherwise every
visitor has the proxy's address, and the per-IP login lock and account-create cooldown hit everyone at once.

## Seen in passing: not fixed upstream either (for the local pass)

- MEDIUM: forum "edit post" puts a player's topic and text unescaped into the moderator's edit form
  (`system/pages/forum/edit_post.php:116-117` pass them raw when the editor is a moderator, `forum/base.php:30`;
  `system/templates/forum.edit_post.html.twig:26` and `:32` print them with the raw filter). A post containing
  `</textarea><script>` runs in the admin's browser when the admin clicks Edit. Same in upstream `main` and
  `develop`. Our forum is on.
- LOW: `csrfProtect()` prints the session's last URI into a link without escaping (`system/functions.php:1153-1154`).
- LOW: logout works through GET links without a token (`admin/index.php:38`, `templates/tibiacom/index.php:107`), so
  another site can log a visitor out.
