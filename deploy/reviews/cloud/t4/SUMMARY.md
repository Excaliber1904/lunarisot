# Cloud T4 summary: the website's other pages and our plugins

Base 1ce50bcf (`main` as cloned, as expected). Branch `claude/cool-ptolemy-r528x9`. Brief: `deploy/SOL-STABILITY-PROMPT.md`
track T4, with the cloud substitutions. Details: `FINDINGS.md` (each finding, its proof and its records text) and
`LOG.md` (every run and its result line).

## 1. At the top

- **No Critical problem, nothing on money, items or accounts found live** in T4's scope. The account pages, payments
  and passwords were left alone as the brief says (the only touch: T4-08's guard also drops an array `nick`, which
  the lost-account pages read as text).
- **Live today, Medium, players will notice:** the Discord bridge's #announcements stops for good after its 50th news
  (T4-02), and the outfit pictures stop being drawn for good once their folder reaches 50,000 (T4-03). Both fixed on
  the branch.
- **For the VPS deploy (Medium, report only):** `install.sh` never sizes PHP-FPM's pool, so Ubuntu's default of 5
  workers serves the whole website (T4-12).
- **Fence:** no problem. Nothing outside this checkout was read or written; no server, database, web server or bot was
  started; no network used (no package installed); no records file, runner, gate or held file edited; no datapack
  file touched. Temporary files only in `.cloud-scratch/` (git-excluded) and the system temp folder (removed by each
  test).

## 2. Counts

- **Findings: 17.** Medium 3 (fixed 2, report only 1); Low 14 (fixed 11, report only 3).
- **Fixed on the branch: 13 findings, 18 commits** (four findings got a second commit after the adversarial review,
  T4-02 one for its second and third feed), each with a test that fails on the base copy and passes on the fix.
- **Report only: 4** (T4-12 install.sh, T4-15 an owner decision, T4-16 and T4-17 proposals that need MariaDB or Twig).
- **Rejected: 14** leads (FINDINGS.md "Rejected"). **Improvements: 10**.
- **Method:** I read the GM pages, the characters, bans, online, guilds routing, the cache and the highscores code
  myself; five read-only reviewer subagents surveyed the guild pages, lunaris-site/-security/-client, lunaris-discord,
  rankings/events plus the theme, and the other public pages. Every lead was checked by hand before it became a
  finding. An adversarial reviewer subagent then tried to break all fixes: no break of a normal path; its four useful
  gaps are fixed (see the table's second commits).
- **Time:** the container clock read 23:14 at the start and 23:52 before this summary (LOG.md has a correction: three
  earlier times were estimates).

## 3. The table

| ID | Sev. | Status | File | Commit(s) | Test (base -> fix) |
|---|---|---|---|---|---|
| T4-02 | Medium | fixed | `plugins/lunaris-discord/lib/Feeds.php` (news, deaths, review flags) | 2df6573, 8fa246f | `cloud_t4_discord_news.php` 1/4 -> 4/4; `cloud_t4_discord_windows.php` 2/4 -> 4/4 |
| T4-03 | Medium | fixed | `plugins/lunaris-site/lib/Outfit.php` | 38cc06d | `cloud_t4_outfit_full.php` 4/5 -> 5/5 |
| T4-12 | Medium | report only (VPS chat) | `deploy/linux/install.sh` (PHP-FPM pool) | - | the check to run on the VPS is in the finding |
| T4-01 | Low | fixed | `plugins/lunaris-gm/admin-pages/antibot.php` | b3e2420, ae6aa16 | `cloud_t4_antibot_stale_review.php` 6/12 -> 12/12 |
| T4-04 | Low | fixed | `system/functions_custom.php`, `lunaris-rankings/lib/Highscores.php`, GM `antibot.php`, `economy.php` | 5a24e61 | `cloud_t4_server_day.php` 10/14 -> 14/14 |
| T4-05 | Low | fixed | `plugins/lunaris-rankings/lib/Highscores.php` | 0081214, ba0d4b3 | `cloud_t4_highscores_failure.php` 4/10 -> 10/10 |
| T4-06 | Low | fixed | `system/pages/bans.php` | 95c3d0c | `cloud_t4_bans_page.php` 7/10 -> 10/10 |
| T4-07 | Low | fixed | `system/pages/houses.php`; `Highscores::box()` | f443df0, 9270220 | `cloud_t4_houses_list.php` 3/4 -> 4/4; `cloud_t4_box_links.php` 2/3 -> 3/3 |
| T4-08 | Low | fixed | `index.php` (the guard of text fields) | 5c324e5 | `cloud_t4_guild_arrays.php` 4/10 -> 10/10 |
| T4-09 | Low | fixed | `system/pages/guilds/invite.php` | fe14936 | `cloud_t4_guild_invite.php` 2/3 -> 3/3 |
| T4-10 | Low | fixed | `system/pages/guilds/cleanup_guilds.php`, `cleanup_players.php` | 2fe378d | `cloud_t4_guild_cleanup_get.php` 2/6 -> 6/6 |
| T4-11 | Low | fixed | `plugins/lunaris-discord/lib/Feeds.php` (Hall of Fame) | 8d3f9ba, 66e2b1e | `cloud_t4_discord_hof_team.php` -> 4/4 (base fails "the next run posts the first kill ... (0 posted)") |
| T4-13 | Low | fixed | `plugins/lunaris-client/lib/Downloads.php` | 0b01bd2 | `cloud_t4_downloads_hash.php` 3/4 -> 4/4 (three runs each) |
| T4-14 | Low | fixed | `plugins/lunaris-site/hooks/outfit.php`, `suggest-name.php` | a005f71 | `cloud_t4_endpoint_limits.php` 11/14 -> 14/14 |
| T4-15 | Low | report only (owner) | `system/functions.php` `delete_guild()` | - | - |
| T4-16 | Low | report only (proposal) | `system/pages/guilds/show.php`, `guilds.view.html.twig` | - | - |
| T4-17 | Low | report only (proposal) | `plugins/lunaris-rankings/lib/HallOfFame.php` + an index | - | the EXPLAIN to run is in the finding |

All tests are in `deploy/tests/cloud_t4_*.php`, share `deploy/tests/cloud_t4_lib.php` (a SQLite stand-in built from
the game's and the website's own CREATE TABLEs), take the file to test as their first argument (or an environment
variable), need no server, database or network, and clean up their temp files.

## 4. For the steward

1. **Register the 15 tests** in `deploy/tests/tools-suite.ps1` (offline, so the gate runs them; QUALITY-STANDARDS
   section 5). They need PHP's **pdo_sqlite** (all but `outfit_full`, `downloads_hash`, `endpoint_limits`,
   `guild_arrays`, `guild_cleanup_get`, `server_day`), see question 1. `cloud_t4_outfit_full.php` makes and removes 50,000 small files (2 s
   on Linux; longer on NTFS). `cloud_t4_downloads_hash.php` starts two PHP processes.
2. **Server-tier runs** (I could not run them):
   - `deploy/tests/p5_discord_bridge.php` (MariaDB, its own scratch database) on the branch: T4-02 and T4-11 change
     the queries of the news, deaths, flags and Hall of Fame feeds. Expected: as on main.
   - `deploy/tests/p3_antibot_page.php` (T4-01): its review POST sends no `level`/`seen_status`, so it still saves; the
     test may also post the form's two fields.
   - `deploy/tests/website-suite.ps1` (the read-only suites and the crawl): the Bans, Houses, guild, highscores and
     Downloads pages and the right column's Top 5 box. Expected: same words and links (T4-07 builds the same address).
   - By hand once: `/bans?page=1.01` and `/bans/99999999999999999999` (page 1, no 500); `/?subtopic=guilds&action=show&
     guild[]=x` (an error box, no 500); `/?subtopic=guilds&action=invite&guild=Test` logged out (the
     error box, no 500); `/?subtopic=guilds&action=cleanup_guilds` as the owner (a button, nothing deleted until
     pressed); `logs/website.log` gains no line.
3. **No template changed**: `setup/myaac-clear-cache.php` is not needed for these fixes.
4. **Records to add** (the text is in each finding's "For the records"): 13 PATCHES rows (website section); tracker
   lines for T4-12 (the VPS deploy chat), T4-15 (Owner to-do: a guild with gold in its bank), T4-16 and T4-17 (a
   website chat); lessons: T4-02 (a LIMIT window read before the ledger drops what is done) and T4-14 (a rate limit
   keyed on an address the application reads differently) as new lessons; "seen again" for finding (205)'s lesson
   (T4-04, the server day), Astra 03 B-04 (T4-07), the Phase 5 "arrays never crash a public page" row (T4-08), and
   A-05/A-09's "no state change from a GET" (T4-10).
5. **Held files:** none (nobody held a file on 2026-10-17). The hosting file `deploy/linux/install.sh` was not edited:
   T4-12 is a proposal for the VPS deploy chat.

## 5. Questions

1. Does `tools\php\php.exe` load **pdo_sqlite**? If not, `extension=pdo_sqlite` in its php.ini (the tests say so and
   exit 2 without it).
2. **Ubuntu's PHP-FPM pool on the VPS** (T4-12): `grep -E '^(pm|pm\.max_children)' /etc/php/8.3/fpm/pool.d/www.conf`.
   I wrote the default (dynamic, 5) from Debian's packaging, not from the file.
3. **A guild with gold in its bank** (T4-15, owner): may a leader delete it (the gold is lost), or must the bank be
   empty first? The engine side (a deleted guild still loaded in game) is not in this checkout: an engine chat should
   read `IOGuild`'s save.
4. **Staff accounts in the rankings:** `Highscores` filters `group_id < 4` only, while `tibiaot_public_player_sql()`
   (its comment says "used by highscores") also leaves out accounts of type 4+, and the page says "Not Listed: Staff
   characters". A group-1 character on the owner's account would be listed. Intended (it matches the client's
   Cyclopedia for its nine lists) or not?
5. **Canary's column lengths** for `guilds.name`, `guild_membership.nick` and `guild_ranks.name`: MyAAC's Validator
   patterns are not anchored, so the website sends any length (strict SQL mode: a 500; otherwise cut). The schema is
   not in this checkout.

## 6. Last commit

The last code commit: 66e2b1e; the last log and findings commit: 96fd969. This summary is committed last, on top of it (its hash is in the final
message to the owner).
