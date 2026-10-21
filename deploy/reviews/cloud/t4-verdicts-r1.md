# Cloud T4, round 1: the steward's verdicts

The cloud steward for T4 ("LunarisOT cloud steward: T4 (website)"), 2026-10-20/21, by `deploy/SOL-STEWARD-CHAT-PROMPT.md`
part B with the cloud substitutions. The cloud's answer is in `t4-findings-r1.md`, `t4-summary-r1.md` and `t4-log-r1.md`
(word for word from the branch: their git blobs are the branch's, 98314cb0, 2fcef355, d9ce03f7).

- **Branch:** `claude/cool-ptolemy-r528x9` on the private GitHub copy, base 1ce50bcf, last commit 504294a1 (23 commits).
- **The fence** (checked again here): base 1ce50bcf is an ancestor of the branch; the branch changes only
  `deploy/reviews/cloud/t4/`, `deploy/tests/cloud_t4_*.php` and 14 website files (no records, runner, gate, datapack,
  held or binary file); no secret in what it wrote; the cloud's log names no server, database, bot or network use.
- **Main had not moved** in any T4 file between the base and 2026-10-20 (`git diff 1ce50bcf HEAD` touched only the
  board), so "today's file" below is the base's.
- **Method:** every claim read against today's code (the callers, the game's side where named); every test read before
  it ran (they write only in the temp folder and start only PHP), run on today's file first (each failed, for the reason
  its finding names), then with the fix; each fix brought in as a patch from the branch's own commits (`git diff
  <parent> <commit> -- <paths>`, `git apply --check`, `git apply`); one main commit per finding, its test registered in
  `deploy/tests/tools-suite.ps1` in the same commit; `scripts\quality-gate.ps1` before every commit; the website suites
  after the changes to `system/` and `index.php` (L09); the server-tier tests the cloud named.
- **The owner's answers** (2026-10-20, in the chat, every recommended option; recorded as D119): T4-15 refuse a guild's
  deletion while its bank holds gold or a member is online (a follow-up website chat builds it); the cloud tests run
  with `php -d extension=pdo_sqlite`, php.ini unchanged (the DLL was already in `tools\php\ext`: nothing downloaded);
  `cloud_t4_outfit_full.php` on a copy of the file with a cap of 5,000 (50,000 files took 13 s on NTFS); T4-10's
  button page as written.
- **Correction (2026-10-21, this chat):** main commit aebd50c0 (T4-03) names its cloud commit `38cc06d0` in its body and
  its `Cloud-Commit:` trailer; the branch's commit is **38cc06d1** (38cc06d14d197d464eac73246e2de8ae387bbb6d). The 8th
  character was guessed from the summary's 7-character hash. Every later commit took its hash from `git log`.

## The verdicts

Severity on `QUALITY-STANDARDS.md` section 1's scale: the cloud's, then ours.

| ID | Verdict | Cloud / ours | Today's code | Main commit | Test: today's file -> fixed |
|---|---|---|---|---|---|
| T4-02 | Confirmed | Medium / Medium | `news:after` is written only at the first run and by `--backfill-news` (Feeds.php 267, 273); the deaths' and flags' windows fill the same way | 56d759f8 | `cloud_t4_discord_news` 1/4 -> 4/4; `cloud_t4_discord_windows` 2/4 -> 4/4; `p5_discord_bridge` (MariaDB) 112/112 |
| T4-03 | Confirmed | Medium / Medium | `draw()` returns at 50,000 files; nothing in the website, `install.sh` or `setup/` removes one | aebd50c0 | `cloud_t4_outfit_full` (a copy with a cap of 5,000) 5/6 -> 6/6, 1.7 s |
| T4-12 | Confirmed (report only) | Medium / Medium | no `pm.*` or `request_terminate_timeout` anywhere in `deploy/`; Ubuntu's default pool not read here (no VPS yet) | - | to the VPS deploy chat (its prompt's added section) |
| T4-01 | Confirmed, widened | Low / Low | the save wrote `reviewed_level = level` at save time; `anti_bot.lua` 227 reopens a cleared flag only above it or after `reopenDays` | d6029d47 | `cloud_t4_antibot_stale_review` 6/22 -> 22/22 (the cloud's fix 12/22); `p3_antibot_page` (MariaDB) 27/27 |
| T4-04 | Confirmed | Low / Low | 6 hours of seconds in `Highscores::serverDay`, Anti-Bot's 14 days, Economy's axis; `AntiBot.dayOf` counts by the clock since (205) | 59a86278 | `cloud_t4_server_day` 10/14 -> 14/14 |
| T4-05 | Confirmed | Low / Low | `source()` caught every `PDOException` as an empty list; `meta()` let a failed rebuild escape (the rebuild itself rolls back) | 4ea4b947 | `cloud_t4_highscores_failure` 4/10 -> 10/10 |
| T4-06 | Confirmed | Low / Low | `is_numeric()` let "1.01", "1e18" through, a float OFFSET; the route's `:int` is the regex `\d+` (its value a string) | 33c79dd8 | `cloud_t4_bans_page` 7/10 -> 10/10; the live site 200 for each |
| T4-07 | Confirmed | Low / Low | `getPlayerLink()` loads the character by name (`functions.php`) per rented house and per Top 5 entry | fb7339ea | `cloud_t4_houses_list` 40 -> 0 lookups; `cloud_t4_box_links` 5 -> 0 |
| T4-08 | Confirmed | Low / Low | index.php's guard list lacked the guild pages' fields; no page sends them as arrays (searched) | 4c7b5e0a | `cloud_t4_guild_arrays` 4/10 -> 10/10; website suites |
| T4-09 | Confirmed | Low / Low | the form is built from `$guild`, read only when there is no error | 41811c4b | `cloud_t4_guild_invite` 2/3 -> 3/3; the live page 200 |
| T4-10 | Confirmed | Low / Low | `isValidToken()` passes every non-POST; the guild list links both cleanups | ba7cbe4c | `cloud_t4_guild_cleanup_get` 2/6 -> 6/6 |
| T4-11 | Confirmed | Low / Low | the kill and its team are two autocommit statements (`hall_of_fame.lua` 632, 639) | 3a05d796 | `cloud_t4_discord_hof_team` 2/4 -> 4/4; `p5_discord_bridge` 112/112 |
| T4-13 | Confirmed | Low / Low | `hash_file()` in every request that found the cache stale, the cache written in place | 8740751a | `cloud_t4_downloads_hash` hashed twice (3 runs) -> once (3 runs); `p4_downloads_page` all passed |
| T4-14 | Confirmed | Low / Low | nginx's keys (`install.sh` 855-869) and the hooks' patterns differ; `/index.php/outfit` reaches PHP by `try_files` | bb1111d2 | `cloud_t4_endpoint_limits` 11/14 -> 14/14; live: `/index.php/outfit` and `//suggest-name` 404 |
| T4-15 | Confirmed (report only); the owner decided | Low / **Medium** | `delete_guild()` deletes the row and its `balance`; Canary saves a loaded guild's balance with a plain `UPDATE ... WHERE id` (`IOGuild::saveGuild`) at every save and at `removeGuild`, so a deposit while members are online is lost too | - | D119: refuse while the bank holds gold or a member is online; the website stability 2 chat builds it (Critical class: max effort, adversarial review) |
| T4-16 | Confirmed (report only) | Low / Low | read: one query per rank, `OTS_Player::load()` and `getGuildNick()` per member, `getPlayerLink()` per member and invitation | - | the website stability 2 chat (a query-count test first) |
| T4-17 | Plausible (report only) | Low / Low | read: the only index starting with `subject` is `(subject, player_id)`; not measured | - | the website stability 2 chat: `EXPLAIN` first, the index from the bootstrap only if it shows the scan |

**Ratings:** ours equal the cloud's but for T4-15 (Medium: members' deposited gold is lost with no record, and the
game keeps writing a balance nobody can see; the leader's own act, so not Critical).

## What the steward changed or found beyond the branch

- **T4-01, two adversarial reviews** (a reviewer subagent with `CLAUDE.md` section 3 and the diff, then again on the
  changes). The first found no Critical or High and five Lows, all fixed in d6029d47: a double click showed "changed
  since the page was shown" though the first save stood, and a status changed and changed back could report "Saved"
  for nothing (now "Saved" only when the row holds this GM's status, reviewer and note, with no second history line);
  a malformed `level` or `seen_status` silently saved unguarded (now refused; a request with neither still uses the
  values read, so old forms and `p3_antibot_page.php` work); `flag[]=5` reviewed flag 1 and an array note or status
  raised "Array to string conversion" (now refused); marking a home IP cleared a multiclient flag another GM had banned
  since the page read it (now only while open or watched, and no history line otherwise). The test gained cases 4b, 9
  and 10 (a hook runs the other GM's statement just before the page's write). The second review found nothing that
  breaks. Its one game-side point is S-01 below.
- **T4-03's test** runs on a copy of the file with a cap of 5,000 (the owner's choice); the real cap is read and printed.
- **The runner:** `tools-suite.ps1` loads `pdo_sqlite` with `-d` for `deploy\tests\cloud_t4_*` only (the owner's
  choice); tested on a scratch copy of the runner before its first commit (L83).

## The steward's own findings (report only, each in the tracker with its owner)

| ID | Severity | What | Owner |
|---|---|---|---|
| S-01 | Low | `AntiBot.raise` (`anti_bot.lua` 207-239) reads a flag's status, then updates it without `AND status = <read>`: a raise that read "cleared" can turn a GM's "Banned", saved in between from the website, back to "open" (milliseconds; the first reviewer's item 6) | the website stability 2 chat (a datapack item, both copies, if no chat holds the file) |
| S-02 | Low | the cloud's question 4: `Highscores` leaves out staff characters by group only (`group_id < 4`), while `tibiaot_public_player_sql()` (whose comment says the highscores use it) and the page's "Not Listed: Staff characters" also leave out staff accounts (type 4+). Today no character of group < 4 sits on a staff account (read-only query, 2026-10-21) | the website stability 2 chat |
| S-03 | Low | the cloud's question 5, answered from `server/schema.sql`: `guild_membership.nick` is `varchar(15)` while `Validator::guildNick` allows up to 40 characters: a nick of 16 to 40 letters is refused by MariaDB's strict mode (a blank 500 on Change Nick) or cut. Not proven by a test yet. `guilds.name`, `guild_ranks.name` and `motd` are 255 (MyAAC allows 32, 60 and 255) | the website stability 2 chat (a test first) |
| S-05 | Low | lesson L98's sweep: nginx's login and sign-up limits key on the raw `$request_uri` with case-sensitive patterns (`install.sh` `"~^POST:/(index\.php/)?account/(manage\|login\|lost)"`, `.../account/create`), while MyAAC's router answers `//account/manage`, `/index.php//account/manage`, `/account//manage`, `/Account/Manage`, `//account/create`, `/ACCOUNT/create` with the same pages (GETs on the local site, 2026-10-21; no POST sent: a wrong password would lock 127.0.0.1 for 30 minutes): a POST there escapes the 20 and 4 a minute. MyAAC's own lockout and the sign-up captcha still apply | the VPS deploy chat (its prompt's added section, (4)) |
| S-04 | Low | the cloud's improvements 1-10 (`t4-findings-r1.md` "Improvements"): 1 (highscores from cron) and 3 (`/csp-report` rate limit) to the VPS deploy chat; 2, 4-10 to the website stability 2 chat, each only with a test that shows the cost or the fault first | as named |

## Server tests run

- `p5_discord_bridge.php` (MariaDB, its own scratch database), after T4-02 and after T4-11: 112 of 112.
- `p3_antibot_page.php` (server 1's database through the website, by agreement with the Lua fixes 2 chat; website
  logins only): 27 of 27.
- `website-suite.ps1` (the read-only suites) after T4-04 and after T4-08: all passed but `pp5_creature_pages`, the
  known ten pictures (R1's finding (1)).
- By hand on the live site (8080): `/bans/2`, `?page=1.01`, `/bans/99999999999999999999`, `?page=1e18` 200;
  `?subtopic=guilds&action=show&guild[]=x` 200; the invite page logged out 200 with its error; `/downloads` 200;
  `/outfit?...` 200 (a GIF), `/index.php/outfit` 404, `/suggest-name` and `/index.php/suggest-name` 200 (JSON),
  `//suggest-name` 404.
- Not run: the guild cleanups as a logged-in Super Admin on the live site (the offline test covers both requests).
