# Cloud T4 findings: the website's other pages and our plugins

Base 1ce50bcf. Branch `claude/cool-ptolemy-r528x9`. Severity on `deploy/QUALITY-STANDARDS.md` section 1's scale.
Offline tests use `deploy/tests/cloud_t4_lib.php` (a SQLite stand-in built from the game's and the website's own DDL;
needs PHP's `pdo_sqlite`, see SUMMARY's questions). Each test takes the path of the file it checks as its first argument.

## Findings

### T4-01 · Low · An Anti-Bot review clears a flag level the GM never saw
- Status: fixed on the branch (commit b3e2420)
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
  the flag was raised is not saved (status cleared, reviewed at level 2)" ... "6 passed, 4 failed"; with the fix:
  "10 passed, 0 failed".
- Fix: the form sends `level`; the UPDATE adds `AND level = ?` (the level shown, or the one just read when a request
  has none, which keeps `deploy/tests/p3_antibot_page.php`'s POST working); on no row changed and a different level now,
  the page says "This flag was raised again since the page was shown: look at it again, then save your review." and
  shows the flag again. A row count of 0 with the same level (an identical re-save in the same second) still counts
  as saved.
- Held by: -
- For the records: PATCHES row (MyAAC website): "`plugins/lunaris-gm/admin-pages/antibot.php` | **An Anti-Bot review
  counts for the level the GM saw** (cloud T4-01): the review form sends the flag's level, and the save waits for it;
  when the game raised the flag meanwhile the GM is asked to look again (a false alarm reopens only above its reviewed
  level). Test `cloud_t4_antibot_stale_review.php`." Runner: `deploy/tests/tools-suite.ps1` (offline). The steward may
  also want `p3_antibot_page.php` to post the form's `level` (it still passes without it).
- Confidence: High (the reopen rule read in `anti_bot.lua` 199-240; the page's update and form read whole).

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
- Held by: -
- For the records: PATCHES row: "`plugins/lunaris-site/lib/Outfit.php` (`draw`, `makeRoom`) | **A full outfit
  picture folder makes room** (cloud T4-03): at 50,000 pictures the oldest tenth is removed and the new look drawn;
  it refused every new look for good. Test `cloud_t4_outfit_full.php`." Runner: `tools-suite.ps1`. Improvement for
  the VPS chat: draw only looks a character wears (would also end the made-up-colour requests).
- Confidence: High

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
- Status: fixed on the branch (commit 0081214)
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
  logs it with `error_log`, keeps the last snapshot and moves `built_at` (the next try waits a TTL).
- Not fixed (an improvement, design): a PHP fatal error (memory: every character of a list is held three times, about
  57 MB at 50,000 characters by the reviewer's estimate) cannot be caught; rebuilding the snapshots from cron instead
  of a visitor's request removes that and the request-time cost.
- Held by: -
- For the records: PATCHES row: "`plugins/lunaris-rankings/lib/Highscores.php` (`source`, `meta`) | **A highscores
  rebuild that fails keeps the last snapshot** (cloud T4-05): only a missing table or column is an empty list; a
  failed rebuild is logged and tried again after 10 minutes, never a blank page. Test
  `cloud_t4_highscores_failure.php`."
- Confidence: High (paths); Medium (how often MariaDB errors happen there)

## Candidates

Each to be checked against the code before it becomes a finding (sources: my own reading and five read-only reviewer
subagents, 2026-10-17; their claims are leads, not proofs).

- `plugins/lunaris-discord/lib/Feeds.php`:277: the news cursor `news:after` never moves: after 50 visible news the feed posts nothing more (Medium).
- `plugins/lunaris-discord/lib/Feeds.php`:599, :806: deaths (LIMIT 500) and review flags (LIMIT 200) count rows already sent: newer ones wait or age out (Low).
- `plugins/lunaris-discord/lib/Feeds.php`:362, :439: a first boss kill read between the game's two INSERTs (`hall_of_fame.lua` 632/639) has no team, is taken as hidden and skipped for good (Low).
- `plugins/lunaris-discord/lib/Store.php`:4, `deploy/DISCORD.md`: "nothing posts twice" is at-least-once after a timeout or crash (docs, Low).
- `plugins/lunaris-discord/lib/Feeds.php`:77: `notice:pause:<time>` state keys never deleted (Low).
- `system/functions.php` `delete_guild()` (429-474): a deleted guild's bank `balance` is gone with no record (Critical class: money; owner decision).
- `system/pages/guilds/cleanup_guilds.php`, `cleanup_players.php`: state changes on a GET (a link opened by an admin deletes leaderless guilds) (A-05/A-09 class).
- `system/pages/guilds/*.php`: `urldecode($_REQUEST['guild'])` / `stripslashes($_REQUEST['player'])` with an array: TypeError, blank 500, no login (Low).
- `system/pages/guilds/invite.php`:251: `$guild->getName()` on null when logged out: blank 500 (Low).
- `system/pages/guilds/change_rank.php`:216: `getRank()->getGuild()->getName()` on a guildless target throws (Low).
- `system/src/Validator.php`:436/463/496: guild name, nick, rank name patterns not anchored: no server-side length limit (Low).
- `system/pages/guilds/create.php`, `pass_leadership.php`: check-then-act across separate writes (two tabs) (Low).
- `system/pages/guilds/show.php`, `list.php`: about 4 queries per member, 3 per guild, no cache (cost).
- `system/pages/bans.php`:15-30: `?page=1.01` or a huge page: a float OFFSET, SQL error, blank 500 (Low).
- `system/pages/houses.php`:215: `getPlayerLink()` loads each owner again: one query per rented house (cost, the B-04 class).
- `system/pages/bans.php`:179-214: about 5 queries per ban row (cost).
- `system/status.php`:117 and `templates/tibiacom/boxes/highscores.php` -> `Highscores::box()`: every page view fetches every online player's id (cost).
- `system/router.php`:367: the forum/gallery "Page Not Found" check misses `/%66orum`, `//gallery`, `?subtopic=/forum` (Low).
- `system/status.php`:111: the status probe has no lock (stampede) (Low).
- `system/pages/monsters.php`:124-145: thousands of file checks per view (cost).
- `plugins/lunaris-rankings/lib/Highscores.php`:88-92: `serverDay()` subtracts 6 h of seconds: wrong day for an hour at each DST change (the game's finding (205) class) (Low).
- `plugins/lunaris-rankings/lib/Highscores.php`:176-180: any failed source query reads as an empty list and wipes the snapshot for 10 minutes (Low).
- `plugins/lunaris-rankings/lib/Highscores.php`:246-276, `box()`: a rebuild that throws (or runs out of memory) inside any page view's right box is a blank 500 on every page until it succeeds (Low/Medium).
- `plugins/lunaris-rankings/lib/HallOfFame.php`:183/190: first-place NOT EXISTS scans every row of a mark on character pages (cost).
- `plugins/lunaris-rankings/lib/Highscores.php`:136: staff accounts (type 4+) and test accounts not filtered, though the page says staff are not listed (owner question).
- `plugins/lunaris-site/lib/Outfit.php`:249/358: the outfit picture folder fills at 50,000 and is never pruned: anyone can fill it, then no new look is drawn (Medium?).
- `plugins/lunaris-site/hooks/outfit.php`:8, `suggest-name.php`:7: PHP accepts `/index.php/outfit`, nginx's limit key only `^/outfit` (rate limit bypass; T3's install.sh) (Low).
- `plugins/lunaris-site/lib/Outfit.php`:362-374: up to 5 s lock wait per picture request ties up PHP workers (Low).
- `plugins/lunaris-client/lib/Downloads.php`:32-56: concurrent hashing of the 235 MB client, non-atomic cache write (Low).
- `plugins/lunaris-security/lib/Security.php`:106-113: the CSP report log's rotation overwrites `.old`: anyone can push real reports out (L13 class, Low).
- `plugins/lunaris-security/hooks/headers.php`:9-13: the fallback still requires `payments.local.php` (Low).
- `plugins/lunaris-security/lib/Captcha.php`:110: CREATE TABLE on every check (Low).
- `plugins/lunaris-gm/admin-pages/halloffame.php`:55-61: void/restore read then write (two GMs) (Low).

## Rejected

## Improvements
