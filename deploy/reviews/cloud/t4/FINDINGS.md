# Cloud T4 findings: the website's other pages and our plugins

Base 1ce50bcf. Branch `claude/cool-ptolemy-r528x9`. Severity on `deploy/QUALITY-STANDARDS.md` section 1's scale.
Offline tests use `deploy/tests/cloud_t4_lib.php` (a SQLite stand-in built from the game's and the website's own DDL;
needs PHP's `pdo_sqlite`, see SUMMARY's questions). Each test takes the path of the file it checks as its first argument.

## Findings

### T4-02 · Medium · The Discord bridge stops posting news after its 50th (and deaths, review flags past a full window)
- Status: fixed on the branch (commits 2df6573: news; 8fa246f: deaths and review flags, one helper)
- File: `website/plugins/lunaris-discord/lib/Feeds.php` `news()` 277 (base), `deaths()` 599 (base), `botFlags()` 813-816
  (base); same root cause in all three
- Class: new: a LIMIT window read before the ledger drops what is done (draft lesson: "A feed that reads a window of
  rows with a LIMIT must leave out the rows it has finished in the query itself, or move its cursor past them: rows
  already done fill the window and the newer ones are never read")
- Problem: `news()` reads `... WHERE type = 1 AND hide = 0 AND id > news:after ORDER BY id LIMIT 50`, then skips the
  ledger's finished refs (`due()`). `news:after` is set only at the first run (267) and by `--backfill-news` (273):
  once 50 news are posted, the same 50 come back every minute and news 51 onwards is never posted, with no log line.
  The deaths feed reads the last hour with LIMIT 500 and the open review flags with LIMIT 200 the same way.
- Trigger: news: the 51st visible news since the bridge's first run (about a year of weekly news). Deaths: more than
  500 deaths from level 150 within an hour (the newer ones wait, then age out and are reported as "not listed: this
  feed was paused", a wrong reason). Flags: 200 open review flags no GM has reviewed yet: no new flag reaches
  #staff-reports.
- Impact: #announcements goes silent for good, without an error; players notice. Medium.
- Proof: `deploy/tests/cloud_t4_discord_news.php` and `cloud_t4_discord_windows.php` run the real `Feeds` in the
  bridge's own `--dry-run` mode (nothing sent, nothing written; no network) on the SQLite stand-in with the ledger
  tables from `Store.php`. Base: "FAIL after 50 news already posted, the next run posts the 2 new visible news (it
  posts 0)" (1 passed, 3 failed); "FAIL after 500 deaths posted in the hour, the next death is posted (0 message(s))",
  "FAIL with 200 open review flags already posted, a new review flag is posted (0 message(s))" (2 passed, 2 failed).
  Fixed: 4 passed, 0 failed (each).
- Fix: `notDone($refSql)` adds `AND NOT EXISTS (SELECT 1 FROM lunaris_discord_sent s WHERE s.ref = <the ref in SQL>
  AND s.status IN (Store::FINAL))` to the three windows (only when the ledger table exists; a dry run with no table
  behaves as before). No cursor moves, so a news published later from hidden still posts; `due()` still handles
  retries. The flags' first run now skips every open review flag (its own query without LIMIT), not only the first
  200, so the window no longer backfills the rest later. `s.ref` is the ledger's UNIQUE key: one index read per row.
- Held by: -
- For the records: PATCHES row: "`plugins/lunaris-discord/lib/Feeds.php` (`notDone`, `news`, `deaths`, `botFlags`) |
  **The Discord feeds read past what they already posted** (cloud T4-02): the news (LIMIT 50), the last hour's deaths
  (LIMIT 500) and the open review flags (LIMIT 200) leave out the refs the ledger has finished in the query itself;
  the news cursor moved only at the first run, so the 51st news was never posted. Tests `cloud_t4_discord_news.php`,
  `cloud_t4_discord_windows.php`." Runner: `deploy/tests/tools-suite.ps1`. The steward should also run
  `deploy/tests/p5_discord_bridge.php` (MariaDB, its own scratch database) against the branch.
- Confidence: High (grep: `news:after` is written only at 267 and 273).

### T4-03 · Medium · The outfit picture folder fills for good; then no new look is drawn anywhere
- Status: fixed on the branch (commit 38cc06d)
- File: `website/plugins/lunaris-site/lib/Outfit.php` `draw()` 129-131 (base)
- Class: CLAUDE.md section 3 "Every log or history table has a retention rule" (here a cache folder with a cap and no
  removal); a public endpoint any visitor can drive (`/outfit`)
- Problem: `draw()` returns without drawing when `images/outfits/` holds `MAX_FILES` (50,000) pictures; nothing ever
  removes one (grep of the website, `deploy/linux/install.sh`, `setup/`). Every look players wear (each outfit, addon
  set, four colours of 133, a mount and its colours, trimmed or not) adds a file, and anyone can ask `/outfit` for
  made-up colours (nginx allows 300 a minute per address; the reviewer also found `/index.php/outfit` outside that
  key: see Candidates).
- Trigger: the folder reaches 50,000 (by normal play over months, or by a script in about 3 hours from one address).
- Impact: from then on every new character, colour change or mount shows a blank picture on every page (character,
  highscores, online, guilds), and each such request also counts the 50,000-entry folder. Players notice. Medium.
- Proof: `deploy/tests/cloud_t4_outfit_full.php` runs the real `draw()` on a scratch site folder in the temp folder
  with a stand-in drawing tool (a script that writes the job's file, as `tools/creatureimages` does), 50,000 pictures
  in place. Base: "FAIL with the folder full, a new look is still drawn" (4 passed, 1 failed). Fixed: 5 passed, 0
  failed (the folder at 45,001, the newest pictures kept). About 2 s on Linux (50,000 small files are made and removed).
- Fix: under the drawing lock (one at a time), a full folder drops its oldest tenth by file time (`makeRoom()`), then
  draws. A page that shows a removed look again builds `/outfit?...` (`Outfit::url()` checks `is_file`), which draws
  it again in about 0.1 s. The cap still holds.
- Tried to break (adversarial review): the oldest by file time are the looks drawn first, often the most worn: they
  are drawn again on their next view, under the one-at-a-time lock; a page rendered just before a removal shows a
  broken picture until its next view (nginx serves the file path, 404). `makeRoom()` costs about 50,000 stats and a sort
  once per 5,000 new pictures (about 0.1 s). Drawing only looks a character wears would avoid both (Improvement).
- Held by: -
- For the records: PATCHES row: "`plugins/lunaris-site/lib/Outfit.php` (`draw`, `makeRoom`) | **A full outfit
  picture folder makes room** (cloud T4-03): at 50,000 pictures the oldest tenth is removed and the new look drawn;
  it refused every new look for good. Test `cloud_t4_outfit_full.php`." Runner: `tools-suite.ps1`. Improvement for
  the VPS chat: draw only looks a character wears (would also end the made-up-colour requests).
- Confidence: High

### T4-12 · Medium · PHP-FPM keeps Ubuntu's default pool of 5 workers (report only, for the VPS deploy chat)
- Status: report only (`deploy/linux/install.sh` is T3's file: hosting)
- File: `deploy/linux/install.sh`: it installs `php-fpm` (line 118) and restarts it (995), but never sets the pool:
  no `pm.max_children`, `pm.*` or `request_terminate_timeout` anywhere in `deploy/` (grep)
- Class: cost at scale, stability (a website stall)
- Problem: Ubuntu's `php8.3-fpm` ships `/etc/php/8.3/fpm/pool.d/www.conf` with `pm = dynamic`, `pm.max_children = 5`
  (from Debian's packaging; I could not read the file here: no network for packages). Five PHP requests at a time on a
  6-8 core, 32 GB VPS (`deploy/DEPLOY.md` line 14). Slow requests hold a worker: `/outfit` waits up to 5 s for its
  drawing lock (`Outfit.php` 136-145) and a page of new looks sends about 6 at once; a highscores rebuild; a new
  client's checksum (T4-13); the robot check. With five held, every other page waits in nginx's queue, then 502/504.
- Trigger: launch evening: a highscores or online page full of new looks, plus normal traffic.
- Impact: the website (sign-up, downloads, shop) slow or down at the launch. Medium.
- Proof: a trace (above); the steward or VPS chat: `grep -E '^(pm|pm\.max_children|pm\.start_servers|request_terminate_timeout)' /etc/php/8.3/fpm/pool.d/www.conf`
  on the VPS, and a load test of 50 parallel page views (e.g. `ab -n 500 -c 50 https://<site>/`) before and after.
- Fix (proposed, for install.sh): set the pool idempotently before the restart at line 995, e.g. `pm = dynamic`,
  `pm.max_children = 40` (about 50 MB each: 2 GB), `pm.start_servers = 8`, `pm.min_spare_servers = 4`,
  `pm.max_spare_servers = 12`, `pm.max_requests = 1000`, `request_terminate_timeout = 120s`; with a check in
  `install-settings-check.ps1`. The exact numbers are the VPS chat's call (MariaDB's `max_connections` must stay above
  the pool plus the game's connections).
- Held by: - (T3's area; the VPS deploy chat)
- Confidence: Medium (the Ubuntu default from memory of Debian's packaging: check on the VPS)

### T4-01 · Low · An Anti-Bot review clears a flag level the GM never saw
- Status: fixed on the branch (commits b3e2420; ae6aa16 after the adversarial review: the status too)
- File: `website/plugins/lunaris-gm/admin-pages/antibot.php`:50 (action `review`) and :117 (`$reviewForm`)
- Class: `CLAUDE.md` section 3, check-then-act in one step / a write based on what a form showed earlier (the A-07
  correction's class in `deploy/reviews/astra/03-website-accounts-verdicts-r3.md`: "forms that write back every value
  they once showed"); a row the game also writes (`lunaris_bot_flags`, `AntiBot.raise`)
- Problem: the review form did not carry the level it showed. The save wrote `reviewed_level = level` (the level at
  the moment of the save), and the game reopens a false alarm only above its reviewed level (or after `reopenDays`, 7):
  `anti_bot.lua` 227 `if status == "cleared" and (level > reviewedLevel or now - reviewedAt >= cfg.reopenDays * 86400)`.
- Trigger: a GM opens a character with a "watch" flag (level 1). The game raises it to "review" (level 2; the staff
  online get the alert). The GM, still on the old page, saves "False alarm". The flag is now cleared at level 2: the
  review-level evidence (e.g. 13 hours without a break) is closed for 7 days without a GM having seen it; other GMs
  see it under False Alarms.
- Impact: the anti-bot tool silently drops an escalation; no player, money or item harm. Low (hardening of a GM tool).
- Proof: `deploy/tests/cloud_t4_antibot_stale_review.php` runs the real page with the PHP CLI (SQLite stand-in made
  from `anti_bot.lua`'s and `Gm.php`'s own CREATE TABLEs), submits the form as the page rendered it. Base
  (`git show 1ce50bcf:website/plugins/lunaris-gm/admin-pages/antibot.php`): "FAIL a review from a page shown before
  the flag was raised is not saved (status cleared, reviewed at level 2)" ... "6 passed, 6 failed" (with the reopened
  case: "FAIL a flag reopened at the same level since the page was shown is not closed unseen (status banned)"); with
  the fix: "12 passed, 0 failed".
- Fix: the form sends the `level` and `seen_status` it showed; the UPDATE adds `AND level = ? AND status = ?` (the
  values shown, or the ones just read when a request has none, which keeps `deploy/tests/p3_antibot_page.php`'s POST
  working). On no row changed, a prepared re-read: a flag gone is "Unknown flag or review."; a different level or
  status is "This flag changed since the page was shown (raised again, or reopened): look at it again, then save your
  review." and the flag is shown again; the same values (MariaDB counts changed rows: an identical re-save in the same
  second) count as saved. The status covers the game's other reopen: a false alarm reopened at the same level after
  `reopenDays` (`anti_bot.lua` 227), found by the adversarial review.
- Tried to break (the adversarial review subagent and I): a deleted flag (handled), an identical re-save (saved, a
  second audit line), an array `seen_status` (refused by `is_string` before the lookup), the IP flags (the same form).
- Held by: -
- For the records: PATCHES row (MyAAC website): "`plugins/lunaris-gm/admin-pages/antibot.php` | **An Anti-Bot review
  counts for the level the GM saw** (cloud T4-01): the review form sends the flag's level, and the save waits for it;
  when the game raised the flag meanwhile the GM is asked to look again (a false alarm reopens only above its reviewed
  level). Test `cloud_t4_antibot_stale_review.php`." Runner: `deploy/tests/tools-suite.ps1` (offline). The steward may
  also want `p3_antibot_page.php` to post the form's `level` (it still passes without it).
- Confidence: High (the reopen rule read in `anti_bot.lua` 199-240; the page's update and form read whole).

### T4-04 · Low · The website's server day is an hour off on the mornings the clocks change
- Status: fixed on the branch (commit 5a24e61)
- File: `website/plugins/lunaris-rankings/lib/Highscores.php` `serverDay()` 88-92 (base); the same sum in
  `website/plugins/lunaris-gm/admin-pages/antibot.php` 228-229 (base) and `economy.php` 176-177 (base)
- Class: the Lua fixes chat's finding (205) (`AntiBot.dayOf`, fixed in the game 2026-10-16), seen again on the website:
  a day boundary counted in seconds instead of by the clock
- Problem: `date('Y-m-d', $now - 6 * 3600)`. The game writes `lunaris_activity` by the clock (06:00 to 06:00). On
  1 November from 05:00 to 06:00 EST the website is already on the new day; in March from 06:00 to 07:00 EDT it is
  still on the day before. (It also read only the hour of `globalServerSaveTime`.)
- Trigger: Experience Today / This Week at those hours (twice a year); Admin > Anti-Bot's "today so far" row and
  Admin > Economy's chart axis likewise.
- Impact: "Experience Today" empty (or yesterday's) and the week a day off for an hour. Low.
- Proof: `deploy/tests/cloud_t4_server_day.php` (pure logic, the site's zone America/New_York). Base: "FAIL
  Highscores::serverDay(2026-11-01 05:30:00 EST) is 2026-10-31 (the game's day): 2026-11-01" and March's two (10
  passed, 4 failed). Fixed: 14 passed, 0 failed.
- Fix: `tibiaot_server_day()` in `system/functions_custom.php` (the clock against the save time; before it, the day
  before taken at its noon, as the Lua does); `Highscores::serverDay` and the two admin pages call it.
- Held by: -
- For the records: PATCHES row: "`system/functions_custom.php` (`tibiaot_server_day` new),
  `plugins/lunaris-rankings/lib/Highscores.php` (`serverDay`), `plugins/lunaris-gm/admin-pages/antibot.php`,
  `economy.php` | **The website's server day follows the clock** (cloud T4-04): as the game's `AntiBot.dayOf`
  (finding (205)); 6 hours of seconds were a day off for an hour when the clocks change. Test
  `cloud_t4_server_day.php`." Lesson: a "Seen again" line on the lesson that came with finding (205), if there is one.
- Confidence: High

### T4-05 · Low · A failed highscores rebuild wipes a list, or blanks every page
- Status: fixed on the branch (commits 0081214; ba0d4b3 after the adversarial review: the fallback's own write guarded)
- File: `website/plugins/lunaris-rankings/lib/Highscores.php` `source()` 176-180, `meta()` 257-270 (base); the box
  `website/templates/tibiacom/boxes/highscores.php` calls `Highscores::box()` on every page but the highscores
  pages
- Class: CLAUDE.md section 3 (a failure path read as data); stability of a shared hot path
- Problem: (1) `source()` caught every `PDOException` as "a table the game has not made yet" and returned `[]`; the
  rebuild then deleted the list and wrote `total = 0`. (2) A rebuild that threw (its DELETE/INSERT in one transaction:
  a deadlock, a lost connection) left `meta()` and `box()` uncaught.
- Trigger: any transient database error during the experience list's rebuild (the first page view after 10 minutes).
- Impact: (1) the list, and the Top 5 box on every page, empty for 10 minutes; (2) a blank 500 on whatever page the
  visitor opened, and every later request tries the heavy rebuild again until it works. Low (needs a database error),
  but it turns one error into a site-wide one.
- Proof: `deploy/tests/cloud_t4_highscores_failure.php` (the real class on the SQLite stand-in, which fails a chosen
  statement with a MariaDB error number). Base: "FAIL a failed source read keeps the last snapshot (box: empty)",
  "FAIL a rebuild that throws is no error on the page (SQLSTATE[HY000]: General error: 1213 ...)" (4 passed, 5
  failed). Fixed: 9 passed, 0 failed (also: a missing table is still an empty list; the next rebuild works).
- Fix: `source()` returns `[]` only for MariaDB 1146/1054 and rethrows the rest; `meta()` catches a failed rebuild,
  logs it with `error_log`, keeps the last snapshot and moves `built_at` (the next try waits a TTL); that write has its
  own guard (a lock wait there no longer escapes). A lost connection still fails the page, as it fails every other
  query of that request. Catching `Throwable` also turns a code bug in the rebuild into a stale list plus a log line.
  Base run of the final test: 4 passed, 6 failed; the first version (0081214) fails "a failed rebuild whose fallback
  write fails too is still no error on the page (... 1205 ...)"; now 10 passed.
- Not fixed (an improvement, design): a PHP fatal error (memory: every character of a list is held three times, about
  57 MB at 50,000 characters by the reviewer's estimate) cannot be caught; rebuilding the snapshots from cron instead
  of a visitor's request removes that and the request-time cost.
- Held by: -
- For the records: PATCHES row: "`plugins/lunaris-rankings/lib/Highscores.php` (`source`, `meta`) | **A highscores
  rebuild that fails keeps the last snapshot** (cloud T4-05): only a missing table or column is an empty list; a
  failed rebuild is logged and tried again after 10 minutes, never a blank page. Test
  `cloud_t4_highscores_failure.php`."
- Confidence: High (paths); Medium (how often MariaDB errors happen there)

### T4-06 · Low · The public Bans list is a blank 500 for a decimal or huge page number
- Status: fixed on the branch (commit 95c3d0c)
- File: `website/system/pages/bans.php`:15-21 (base); also reached by the route `bans/{page:int}` (`system/routes.php`:24)
- Class: CLAUDE.md section 3 PHP, input with type checks
- Problem: `is_numeric()` let "1.01", "1e18" and 9223372036854775807 through; the offset became `0.2` or `1.8E+20` in
  `LIMIT 21 OFFSET ...`, which MariaDB refuses (a syntax error); production has no exception page, so a blank 500.
- Trigger: `/bans?page=1.01`, `/bans/9223372036854775807`. Any visitor, any time; a log line each.
- Impact: Low (one page, no data).
- Proof: `deploy/tests/cloud_t4_bans_page.php` (the real page on the SQLite stand-in, which also refuses a non-integer
  OFFSET). Base: "FAIL page "1.01": error: SQLSTATE[HY000]: General error: 20 datatype mismatch" (7 passed, 3 failed).
  Fixed: 10 passed, 0 failed.
- Fix: whole page numbers of up to 6 digits (`is_string`, `ctype_digit`), else page 1; the offset is an integer.
- For the records: PATCHES row: "`system/pages/bans.php` | **The Bans list answers any page number** (cloud T4-06):
  whole numbers only; "1.01" or a huge number made a float OFFSET, a blank 500. Test `cloud_t4_bans_page.php`."
- Confidence: High

### T4-07 · Low · The Houses list loads every owner again: one query per rented house
- Status: fixed on the branch (commits f443df0; 9270220: the same in the Top 5 box, found by the adversarial review)
- File: `website/system/pages/houses.php`:215 (base)
- Class: CLAUDE.md section 3 PHP "No query per row in a list"; Astra 03 B-04 (the same fix on the online list, 5ebfa4f2)
- Problem: the owners' names come from one query (`$players_info`), then each "Rented by" link came from
  `getPlayerLink($name)`, which loads the character by name (`functions.php`:105).
- Trigger: every view of `/houses`, which lists Thais at once (132 of the map's 993 houses,
  `otservbr-house.xml` townid 8); after the launch most are rented.
- Impact: about 130 extra queries per view of the default list. Low (cost at scale).
- Proof: `deploy/tests/cloud_t4_houses_list.php` (the real page; a counting `getPlayerLink` stand-in that queries like
  MyAAC's). Base: "FAIL no character loaded again per rented house (40 lookups)" (3 passed, 1 failed). Fixed: 4
  passed; the link's address and words are the same ("Rented by <a href=".../characters/Owner+Ba">Owner Ba</a>").
- Fix: `generateLink(getLink('characters/' . urlencode($name)), escapeHtml($name))`, as `online.php` does.
- Sweep: `Highscores::box()` (the right column's Top 5, on every page but the highscores pages) called
  `getPlayerLink($name, false)` for each of its five: five queries per page view. Fixed the same way (9270220); test
  `cloud_t4_box_links.php`, base "FAIL no character loaded again for its link (5 lookups)" (2 passed, 1 failed), now
  3 passed. Left: `bans.php` (Improvements 5), the guild pages (T4-16).
- For the records: PATCHES row: "`system/pages/houses.php` | **The Houses list makes no query per rented house** (cloud
  T4-07; the B-04 class): the owner's link from the name the query has. Test `cloud_t4_houses_list.php`."
- Confidence: High

### T4-08 · Low · A guild page is a blank 500 for a field sent as an array, without logging in
- Status: fixed on the branch (commit 5c324e5)
- File: `website/index.php`:33-46 (base; the guard of plain-text fields); every `website/system/pages/guilds/*.php`
  that runs `urldecode($_REQUEST['guild'])` (19 files), `pass_leadership.php`:16 (`player`), `add_rank.php`:16
  (`rank_name`), `change_nick.php`:31 (`nick`), `change_description.php`:46, `change_motd.php`:49
- Class: the Phase 5 security pass's "Fields sent as arrays never crash a public page" (PATCHES row 877), seen again
- Problem: the guard drops array values only for a fixed list of names; the guild pages' own fields were not on it.
- Trigger: `/?subtopic=guilds&action=show&guild[]=x` (or any guild action): `urldecode()` of an array is a TypeError.
- Impact: a blank 500 and a log line per request, no login needed. Low.
- Proof: `deploy/tests/cloud_t4_guild_arrays.php` runs index.php's own guard block (read from the file) and checks every
  field the guild pages hand to a string function. Base: "FAIL "guild[]=x" never reaches accept_invite.php, ...,
  show.php" (4 passed, 6 failed). Fixed: 10 passed, 0 failed.
- Fix: `guild`, `player`, `rank_name`, `nick`, `description`, `motd` added to the list (`nick` also guards the
  lost-account pages' `$_REQUEST['nick'] ?? ''`, which are out of T4's scope: a pure guard, no change in what they do).
- For the records: PATCHES row: "`index.php` | **Guild pages never crash on a field sent as an array** (cloud T4-08):
  the guild pages' fields join the guard's list. Test `cloud_t4_guild_arrays.php`."
- Confidence: High

### T4-09 · Low · The guild invite page is a fatal error for a visitor who is not logged in
- Status: fixed on the branch (commit fe14936)
- File: `website/system/pages/guilds/invite.php`:123-130 (base)
- Class: CLAUDE.md section 3 (nil-check every lookup; here a PHP null)
- Problem: after its error ("You are not logged in. You can't invite players.") the page still built the invite form
  from `$guild`, which it reads only when there is no error: `getName()` on null; for a guild name that does not exist,
  `getName()` on an unloaded guild throws `E_OTS_NotLoaded`.
- Trigger: `/?subtopic=guilds&action=invite&guild=<any name>` while logged out.
- Impact: a blank 500 after the error box, a log line. Low.
- Proof: `deploy/tests/cloud_t4_guild_invite.php` (the real page; the real `Validator`; stand-ins for the database and
  templates). Base: "FAIL a visitor who is not logged in gets a page, not an error (Error: Call to a member function
  getName() on null)" (2 passed, 1 failed). Fixed: 3 passed.
- Fix: the form shows only `if ($show && isset($guild) && $guild->isLoaded())`.
- For the records: PATCHES row: "`system/pages/guilds/invite.php` | **The invite page answers a visitor who is not
  logged in** (cloud T4-09). Test `cloud_t4_guild_invite.php`."
- Confidence: High

### T4-10 · Low · The guild cleanups run on a plain link (a GET)
- Status: fixed on the branch (commit 2fe378d)
- File: `website/system/pages/guilds/cleanup_guilds.php`, `cleanup_players.php` (whole files, base); the links in
  `website/templates/tibiacom/guilds.list.html.twig`:36
- Class: CLAUDE.md section 3 "CSRF on every POST; no state change from a GET"; Astra 03 A-05 and A-09 (the same class)
- Problem: both pages act on any request; `csrfProtect()` (`functions.php`:1148) checks POSTs only. A-10 limited what
  a player's cleanup touches, but not how it is started.
- Trigger: a logged-in Super Admin opens a link (the session cookie is SameSite=Lax, which a top-level link from
  another site carries): every guild whose leader is not in it is deleted with `delete_guild()`, its bank `balance`
  with it (see T4-15); an Admin's `cleanup_players` goes through every character on the server
  (`OTS_Players_List::init()`).
- Impact: Low (needs an admin to open a crafted link, and a leaderless guild to exist).
- Proof: `deploy/tests/cloud_t4_guild_cleanup_get.php` (both real pages; stand-ins for the guild and player objects).
  Base: "FAIL a link (GET) to Cleanup Guilds as Super Admin deletes nothing (guild 7 deleted)" (2 passed, 4 failed).
  Fixed: 6 passed.
- Fix: as Log Out (`account/logout.php`, D-W22): a GET shows the same button (the existing labels "Cleanup Guilds",
  "Cleanup Players", and "Back"); only its POST with the page's token cleans up. The template is unchanged.
- For the owner: the GET page shows the label as a heading and a button; no new sentence.
- For the records: PATCHES row: "`system/pages/guilds/cleanup_guilds.php`, `cleanup_players.php` | **The guild cleanups
  run only from their button** (cloud T4-10): a POST with the page's token; a link shows the button. Test
  `cloud_t4_guild_cleanup_get.php`."
- Confidence: High

### T4-11 · Low · Discord skips a first boss kill read between the game's two inserts
- Status: fixed on the branch (commits 8d3f9ba; 66e2b1e after the adversarial review: a long wait is logged)
- File: `website/plugins/lunaris-discord/lib/Feeds.php` `hallOfFame()` 380 and 439-441, `hofTeams()` 484-502 (base);
  the game: `deploy/server-overrides/data/libs/systems/hall_of_fame.lua` 632 (kill) and 639 (members), two autocommit
  statements
- Class: new (a reader that takes "no rows yet" for "all rows hidden")
- Problem: `hofTeams()` drops hidden members, so a kill with no member rows yet looked like a staff kill; the feed then
  wrote a final `skipped` ("a staff or test character").
- Trigger: the once-a-minute run reads between the two statements (milliseconds), or the members insert fails.
- Impact: that boss's first kill is never posted, and the log gives a wrong reason. Low (rare).
- Proof: `deploy/tests/cloud_t4_discord_hof_team.php` (dry run, the tables from `hall_of_fame.lua`). Base: "FAIL the
  next run posts the first kill of The Pale Worm with its team (0 posted)" (2 passed, 1 failed). Fixed: 3 passed.
- Fix: `hofTeams()` also says which kills have member rows at all; a kill with none waits (no ledger row) for a later
  run; a team all hidden is still skipped. A kill still without a team after 10 minutes (its insert failed) is named in
  `discord.log` (every 6 hours at most). Test now 4 passed (the log check fails on 8d3f9ba: 3 passed, 1 failed).
- For the records: PATCHES row: "`plugins/lunaris-discord/lib/Feeds.php` (`hallOfFame`, `hofTeams`) | **Discord posts
  a first boss kill read before its team** (cloud T4-11). Test `cloud_t4_discord_hof_team.php`."
- Confidence: High (window), the frequency is low

### T4-13 · Low · Every view hashes a new client file at once
- Status: fixed on the branch (commit 0b01bd2)
- File: `website/plugins/lunaris-client/lib/Downloads.php` `all()` 32-57 (base)
- Class: cost at scale (a cache stampede); a cache written in place (Astra 03 B-10's class)
- Problem: each request that found the cache out of date ran `hash_file('sha256')` on the client zip (235 MB, a few
  seconds), and `file_put_contents()` wrote the cache in place (a reader could read half of it as empty and hash again).
- Trigger: the first minutes after a new client is uploaded: every visitor of `/downloads`.
- Impact: N workers hashing the same file at once (with T4-12's five workers, the whole site waits). Low.
- Proof: `deploy/tests/cloud_t4_downloads_hash.php` starts two PHP processes at once on a scratch site folder; a
  stand-in `hash_file()` in the class's namespace counts and takes a second. Base: "FAIL two visitors at once: the
  file is hashed once (2 times)" (3 passed, 1 failed; three runs). Fixed: 4 passed (three runs).
- Fix: an exclusive `flock` on `system/cache/lunaris-downloads.lock` around the re-check and the hash (the others wait,
  then read the cache); the cache written to a temp file and renamed.
- Tried to break (adversarial review): waiters block without a time limit (about 1 s for 235 MB on the VPS's NVMe);
  on Windows a rename over the cache while another request reads it fails, the temp file is removed and the next view
  hashes again (as before the fix, never wrong); `setup/myaac-clear-cache.php` during a hash removes the lock file
  (two hashes once).
- Not fixed (deploy): uploading the zip in place makes the page link a half-uploaded file meanwhile: upload under
  another name, then rename (the release chat's runbook).
- For the records: PATCHES row: "`plugins/lunaris-client/lib/Downloads.php` | **A new client's checksum is worked out
  once** (cloud T4-13): one request hashes under a lock, the cache is written whole. Test `cloud_t4_downloads_hash.php`."
- Confidence: High

### T4-14 · Low · /outfit and /suggest-name answered addresses nginx's limits do not count
- Status: fixed on the branch (commit a005f71)
- File: `website/plugins/lunaris-site/hooks/outfit.php`:8, `hooks/suggest-name.php`:7 (base); nginx's keys:
  `deploy/linux/install.sh` 856-862
- Class: new (a limit keyed on an address the application reads differently: draft lesson "an endpoint answers only
  the addresses its rate limit counts; a test checks the two against each other")
- Problem: nginx keys `$request_uri` with `~^/outfit` and `~^/(index\.php/)?suggest-name`; the hooks accepted
  `^/+(index\.php/+)?...`. `/index.php/outfit` reaches PHP through `location /`'s `try_files` with no key: unlimited.
- Trigger: `GET /index.php/outfit?id=128&head=<n>...` in a loop (also fills the picture folder: T4-03);
  `/index.php//suggest-name` (up to 30 tries of about 6 queries each per request).
- Impact: Low (CPU and queries on demand).
- Proof: `deploy/tests/cloud_t4_endpoint_limits.php` runs both real hooks and checks each address they answer against
  the keys read from install.sh. Base: "FAIL /index.php/outfit?id=128: answered, not counted by nginx" (11 passed, 3
  failed). Fixed: 14 passed.
- Fix: the hooks answer only the addresses the site builds (`/outfit`, `/suggest-name`, `/index.php/suggest-name`).
- For the records: PATCHES row: "`plugins/lunaris-site/hooks/outfit.php`, `suggest-name.php` | **/outfit and
  /suggest-name answer only what nginx limits** (cloud T4-14). Test `cloud_t4_endpoint_limits.php`."
- Confidence: High

### T4-15 · Low · Deleting a guild deletes its bank balance with no record (report only, owner decision)
- Status: report only (a design question: money, D rows)
- File: `website/system/functions.php` `delete_guild()` 429-474 (upstream MyAAC), called by `guilds/delete_guild.php`
  (the leader), `delete_by_admin.php`, `cleanup_guilds.php`
- Class: CLAUDE.md section 3, the Critical class (money)
- Problem: `guilds.balance` (Canary's guild bank; the game's economy counts it: `economy.lua` 323) is deleted with the
  row; nothing refunds it or records it. Canary keeps a loaded guild in memory while members are online, so the
  in-game balance can still be withdrawn until they log out (not verified on the engine: check `Guild` saving in
  `src/io/ioguild.cpp`).
- Trigger: a leader deletes the guild on the website with gold in its bank (or T4-10's cleanup before its fix).
- Impact: the members' deposited gold is gone; Admin > Economy's "guild banks" drops. Low as written (the leader's
  own act), but money.
- Fix (proposed, owner's call): refuse to delete a guild whose `balance` > 0 ("Withdraw the guild's gold first."), in
  `delete_guild()` itself so every caller is covered; or move it to the leader's bank in the same statement.
- Confidence: Medium (the game side not read: the engine source is not in this checkout)

### T4-16 · Low · The public guild page runs about 3-4 queries per member (report only, a proposal)
- Status: report only (upstream MyAAC code and the theme's template; Twig cannot run here, no `vendor/`)
- File: `website/system/pages/guilds/show.php` 99-127 (one query per rank, `OTS_Player::load()` per member),
  `website/templates/tibiacom/guilds.view.html.twig` 52 (`getGuildNick()` -> `loadRank()`, a query per member) and 58
  (`getPlayerLink(playerName, true)`: a query per member), 92 (each invitation the same); `guilds/list.php` 24-37
  (about 3 queries per guild)
- Class: CLAUDE.md section 3 PHP "No query per row in a list"
- Problem / impact: a 200-member guild's page is about 600-800 queries per view, uncached, for any visitor.
- Fix (proposed): one query for all members (`players` JOIN `guild_membership` with `nick` and `rank_id`, the fields
  the template reads), the links built as T4-07 does, the nick from that row; a test that counts queries (as
  `p5_astra03.php` does with MyAAC's `Queries done`). A website chat with the website suite.
- Confidence: High (read); the counts are from the code, not measured

### T4-17 · Low · A top player's character page scans every record of each mark it holds (report only)
- Status: report only (the table is the game's: `hall_of_fame.lua` 83-101, T2's area; an index from the bootstrap is
  the website's)
- File: `website/plugins/lunaris-rankings/lib/HallOfFame.php` `ofCharacter()` 183, 190 (via `hooks/character.php`, on
  every character page view, uncached)
- Problem: `NOT EXISTS (SELECT 1 FROM lunaris_hof_marks o WHERE o.subject = m.subject AND o.voided_at = 0 AND o.id <
  m.id)`: the only index starting with `subject` is `subject_player (subject, player_id)`, so for the character who IS
  the first, MariaDB reads every entry of that subject (one per character that ever reached it).
- Impact: the most-viewed character pages get slower as the server grows (thousands of index entries per mark, tens
  of marks). Low today.
- Fix (proposed): `ALTER TABLE lunaris_hof_marks ADD INDEX subject_first (subject, voided_at, id)` (and
  `(subject, vocation_base, voided_at, id)` for the vocation query) from `setup/myaac-bootstrap.php`, idempotent, as
  the bootstrap's other game-table indexes; the steward checks with `EXPLAIN` on the query above before and after.
- Confidence: Medium (not measured: needs MariaDB)

## Candidates

None left unchecked. Each lead (my reading and five read-only reviewer subagents' reports, 2026-10-17) is a finding
above, or in Rejected or Improvements below.

## Rejected

- `characters.php`:506: the name typed goes into the error box: escaped there (`safe_message` escapes first, then
  allows `<b>` back).
- `characters.php`:488 `comment|raw`: the comment is escaped when saved (`change-comment.php`:27).
- Production error pages showing a path or SQL: `system/exception.php` (Whoops, file, line, trace) loads only when
  `env` is `dev` (`init.php`:30); the bootstrap writes `'env' => 'prod'` (`setup/myaac-bootstrap.php`:162). A blank 500.
- Admin > Hall of Fame void/restore read-then-write (two GMs at once): the second reason wins, both are in the GM audit
  log; no money or progress.
- Admin > Economy alert reviews: the game only inserts alerts (`economy.lua` 219-223), never rewrites a reviewed one.
- `pass_leadership.php`, `create.php` check-then-act (two tabs of one leader): a second leader-rank member or a
  leaderless guild, both from the player's own two clicks; no money moves (`OTS_Guild::save` never writes `balance`).
- `change_rank.php`:216 throws for a target in no guild: a vice leader's own crafted request, a 500 only.
- `Validator` guild name / nick / rank name patterns not anchored (no length limit server-side): the columns' lengths
  (Canary's schema) are not in this checkout; see SUMMARY's questions.
- Discord: mentions, markdown, masked links in names: `allowed_mentions` `parse: []` on every call
  (`Discord.php`:140), `Text::defuse`/`md` (the reviewer checked; I read `call()`).
- Discord duplicates after a timeout or a crash (`Store.php`:4 says "nothing posts twice"): true at-least-once
  delivery; Discord gives no idempotency key for webhooks, so only the comment overclaims (see Improvements).
- Highscores: privacy switches on rankings: the podium and box show only the outfit worn, which D96/Privacy.php keep
  public.
- `headline.php` `t[]=`: a warning, no 500; the file is not linked any more.
- Events month links (`?month=` any YYYY-MM): pages of an empty month; cheap.
- `faq.php`, `news.php` warnings on admin-authored data: admin only.

## Improvements

1. **Rebuild the highscores snapshots from cron, not in a visitor's request** (T4-05's residue): a list's rebuild
   holds every character three times in PHP (the reviewer's estimate: about 57 MB at 50,000 characters), and a fatal
   error there can't be caught. Cost: a CLI script and a cron line (VPS chat). Bends nothing.
2. **The online count without the list of every online id on each page**: `status.php`:117 and the theme's top strip
   (`index.php`:79) take `count(tibiaot_public_online_ids())` (a 3-table join fetching every online player's id, about
   1,500 rows at launch scale, on every page view); a `COUNT(*)` cached 15 s, and `Highscores::box()` asking only its
   5 ids, would leave the full list to the pages that show online marks. Small cost.
3. **A rate limit on `/csp-report`** (nginx; `Security.php`:106-113): the 1 MB log rotates over one `.old`, so about
   130 forged 16 KB reports push the real ones out (L13 "logs are kept"); disk stays bounded. VPS chat.
4. **The forum/gallery "Page Not Found" by the resolved file** (`router.php`:367): `/%66orum/...`, `//gallery/1`,
   `?subtopic=/forum` still load them (the forum says "disabled"; the gallery renders). Test the `$file` path instead
   of `$page`. Small.
5. **Ban list rows**: about 5 queries per row (`bans.php`:179-214, `getPlayerNameByAccount`, `getPlayerLink`); a page
   of 20 is about 100 queries. One JOIN. Small.
6. **Creatures page**: up to about 10,000 `is_file` calls per view (`monsters.php`:124-145, `tibiaot_creature_image`);
   cache the built cards with the rows. Small.
7. **`/outfit` waits up to 5 s for the drawing lock** (`Outfit.php`:136-145): answer the 1x1 picture with
   `Cache-Control: no-store` at once when another drawing runs (with T4-12's small pool, waiting workers stall the
   site).
8. **`headers.php`'s fallback still requires `payments.local.php`** (`Security.php`:55, 77): a syntax error in that
   file breaks every page, the admin panel included; skip the payment origins in the fallback.
9. **`Captcha.php`:110 runs `CREATE TABLE IF NOT EXISTS lunaris_captcha_used` on every check**: move it to the
   bootstrap (CLAUDE.md "schema in the bootstrap").
10. **Discord**: correct `Store.php`:4 and `deploy/DISCORD.md`'s "nothing posts twice" to at-least-once; delete
    `notice:pause:<time>` state keys older than a week (`Feeds.php`:77, `Bridge.php`:202); `--once` runs can pass 60 s
    (a 10 s curl after a 50 s budget): the next run's "busy" line is not throttled.
