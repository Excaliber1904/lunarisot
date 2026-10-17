# Cloud T4 log: the website's other pages and our plugins

- Base: `main` as cloned, 1ce50bcf (`1ce50bc docs(records): chat G's finding (1) fixed by the Lua fixes chat (285afb03)`), as expected.
- Branch: `claude/cool-ptolemy-r528x9`. Started 2026-10-17 23:14 UTC.
- Brief: `deploy/SOL-STABILITY-PROMPT.md` below its `---`, track T4 (section 7), with the cloud substitutions of the session's task.
- Tools: PHP 8.3.6 CLI (mbstring, xml, curl, intl, pdo_mysql present); shellcheck not installed (T4 changes no shell script); git.
- `.cloud-scratch/` added to `.git/info/exclude`.

## Phases

- 23:14 Read: the brief (whole, T4), CLAUDE.md, QUALITY-STANDARDS.md 1-2.3, 3.4, 3.8, the LESSONS index, the PATCHES website rows (807-949), the tracker's Phase 5 findings rows (668-689, 708), the Astra 03 verdicts r1-r3, review-pack prompt 10.
- Survey: characters.php, index.php's array guard, exception handling (prod: no Whoops; `env` 'prod' from the bootstrap), guilds.php routing, bans.php, online.php, the GM pages (Gm.php, antibot.php, halloffame.php, economy.php head), Cache/File.php, the theme's boxes (events, highscores, founder), Today.php, Highscores.php. Five read-only reviewer subagents started on: the guild pages; lunaris-site/-security/-client; lunaris-discord; lunaris-rankings/-events and the theme; the other system pages.
- T4-01 (the Anti-Bot review of a level the GM never saw): `deploy/tests/cloud_t4_lib.php` (SQLite stand-in, the game's own DDL) and `deploy/tests/cloud_t4_antibot_stale_review.php`. Base copy (`git show 1ce50bcf:...antibot.php`): exit 1, "6 passed, 4 failed" (first FAIL: "a review from a page shown before the flag was raised is not saved (status cleared, reviewed at level 2)"). Fixed: exit 0, "10 passed, 0 failed". `php -l` clean on antibot.php and both tests. `git diff --stat`: 1 file, 17+/3- (LF kept).
- The five reviewer subagents reported (guilds; lunaris-site/-security/-client; lunaris-discord; rankings/events/theme; other system pages): their candidates are listed in FINDINGS.md "Candidates" and each is checked by hand before it becomes a finding.
- T4-02 (Discord feeds' LIMIT windows): `cloud_t4_discord_news.php` base exit 1 "1 passed, 3 failed", fixed exit 0 "4 passed"; `cloud_t4_discord_windows.php` base exit 1 "2 passed, 2 failed", fixed "4 passed". `php -l` Feeds.php clean. Commits 2df6573, 8fa246f.
- T4-03 (outfit folder full): `cloud_t4_outfit_full.php` base exit 1 "4 passed, 1 failed", fixed exit 0 "5 passed" (2.3 s). Commit 38cc06d.
- T4-04 (server day, DST): `cloud_t4_server_day.php` base exit 1 "10 passed, 4 failed", fixed "14 passed". `php -l` functions_custom.php, Highscores.php, antibot.php, economy.php clean. Commit 5a24e61.
- T4-05 (highscores rebuild failure): `cloud_t4_highscores_failure.php` base exit 1 "4 passed, 5 failed", fixed exit 0 "9 passed". Commit 0081214. All earlier cloud_t4 tests re-run: pass.
- Line endings: every changed file is LF (`file`), `git diff --stat` shows only the intended lines.
- T4-06 (Bans page number): `cloud_t4_bans_page.php` base exit 1 "7 passed, 3 failed", fixed exit 0 "10 passed". Commit 95c3d0c.
- T4-07 (Houses per-row query): `cloud_t4_houses_list.php` base "3 passed, 1 failed" (40 lookups), fixed "4 passed" (0). Commit f443df0. Thais: 132 of 993 houses (`otservbr-house.xml`, townid 8).
- T4-08 (guild fields as arrays): `cloud_t4_guild_arrays.php` base "4 passed, 6 failed", fixed "10 passed". Commit 5c324e5.
- T4-09 (invite page logged out): `cloud_t4_guild_invite.php` base "2 passed, 1 failed" (Error: Call to a member function getName() on null), fixed "3 passed". Commit fe14936.
- T4-10 (guild cleanups on GET): `cloud_t4_guild_cleanup_get.php` base "2 passed, 4 failed", fixed "6 passed". Commit 2fe378d.
- T4-11 (Discord HoF kill before its team): `cloud_t4_discord_hof_team.php` base "2 passed, 1 failed", fixed "3 passed". Commit 8d3f9ba.
- T4-13 (Downloads hashing): `cloud_t4_downloads_hash.php` base "3 passed, 1 failed" three runs, fixed "4 passed" three runs. Commit 0b01bd2.
- T4-14 (endpoint limits): `cloud_t4_endpoint_limits.php` base "11 passed, 3 failed", fixed "14 passed". Commit a005f71.
- Report only: T4-12 (PHP-FPM pool, install.sh: grep finds no pool settings in deploy/), T4-15 (guild bank on delete), T4-16 (guild page queries), T4-17 (Hall of Fame index). No network was used for Ubuntu's www.conf (the brief allows installs of PHP extensions only).
- Not done on purpose: `php -l` is the only static check that applies (no Lua, no shell changed; shellcheck not installed and not needed). `php -l` clean on all 14 changed website files and the 15 test files.
- An adversarial reviewer subagent (read-only) was started on `git diff 1ce50bcf..HEAD -- website/`.
- *Correction (2026-10-17, this session): three phase lines above carried times I estimated instead of reading the clock (23:40, 23:55, 00:20); they are removed. Only 23:14 (start) and 23:52 (before the summary) are readings of the container's clock (`date -u`).*
- The adversarial reviewer subagent (read-only) found no fix that breaks a normal path; every test it re-ran on its base copy fails there for the right reason (all but `cloud_t4_guild_cleanup_get` and `cloud_t4_endpoint_limits`, which take folders; I ran those on their base copies: see above). Acted on: T4-01 (also the status: a same-level reopen; prepared re-read; a vanished flag) ae6aa16, test 12 passed (base 6 passed, 6 failed); T4-05 (the fallback write guarded) ba0d4b3, test 10 passed (the previous fix fails the new check with 1205); T4-07's sweep (the Top 5 box, 5 queries a page) 9270220, `cloud_t4_box_links.php` base "2 passed, 1 failed", now 3 passed; T4-11 (a long wait logged) 66e2b1e, test 4 passed (previous fix 3 passed, 1 failed). Noted in the findings, not changed: T4-03's eviction order, T4-13's Windows rename and unbounded wait.
- 23:52 (container clock) Final runs: all 15 `deploy/tests/cloud_t4_*.php` exit 0 (antibot 12, bans 10, box 3, hof_team 4, news 4, windows 4, downloads 4, endpoints 14, guild_arrays 10, cleanup 6, invite 3, highscores 10, houses 4, outfit 5, server_day 14 passed, 0 failed each). `php -l` clean on every changed PHP file (`git diff --name-only 1ce50bcf..HEAD -- website deploy/tests`). No template (`.twig`) changed: no cache clear needed for these fixes.
