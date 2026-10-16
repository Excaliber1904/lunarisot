# Sol T3, round 1: the steward's verdicts

Sol (ChatGPT 6.1 in Codex) worked on track T3 (hosting and operations) in `C:\Users\svega\TibiaOT-sol-t3`, branch
`sol/t3-20261015`, from main at d41e201f, on 2026-10-15 (23:31-23:52 by its log). Its answer, word for word:
`t3-findings-r1.md`, `t3-summary-r1.md`, `t3-log-r1.md`, `t3-kickoff-r1.md`. Sol's commits: 15489ded (T3-01), 2144b170
(T3-02), 63343751 (T3-03), f648043f (the hand-over). Checked by the Sol steward chat for T3 on 2026-10-16 against main
at 23849c1c (no T3 file had changed on main since Sol's base).

## The fence

Kept. `git log --stat d41e201f..f648043f`: only `deploy/linux/{restore,backup,install}.sh`, `deploy/DEPLOY.md`, three
new `deploy/tests/sol_t3_*.sh` and Sol's own `deploy/reviews/sol/t3/`; no binary, no held file, no record, no runner;
the base is an ancestor; no remote. Its log and diff name no command on the never list (searched: `run.ps1`, `-suite`,
`ssh`, `scp`, `curl`, `Invoke-WebRequest`, `mysql`, `mariadb` (only as stand-in names), `php -S`, `canary.exe`,
`bot.php`, the main folder's path) and no secret. Two sandbox exceptions were asked in Codex and given by the owner:
Git bash's start-up and the workspace's own `.git/index.lock`; Sol committed with hooks off (the workspace has none).

## The verdicts

Ratings on `deploy/QUALITY-STANDARDS.md` section 1. Every test was run on today's file first (it must fail), then on
Sol's fix, then on ours. All three findings are real; each fix needed changes before it could go to main.

| ID | Sol | Ours | Verdict | Main commit | Test: old code / Sol's fix / ours |
|---|---|---|---|---|---|
| T3-01 | Critical | **Medium** | **Confirmed; fixed wider** (four adversarial reviews) | c9215f76 | `sol_t3_restore_services.sh`: 66 checks, 55 failed / 30 failed / 0 failed |
| T3-03 | Critical | **Medium** | **Confirmed; fixed another way** (the pictures in their own archive; two adversarial reviews) | abe74c3e | `sol_t3_backup_uploads.sh`: 27 checks, 20 failed / 21 failed / 0 failed |
| T3-02 | Medium | **Low** | **Confirmed; Sol's fix had a regression, fixed** | b7757fcb | `sol_t3_website_hashes.sh`: 30 checks, 22 failed / 1 failed / 0 failed |

All three tests run in `deploy/tests/sol-t3-ops-check.ps1`, which `tools-suite.ps1` runs (so the quality gate does).
Sol's tests needed one change to run in main: their temp folder was the workspace's `ref\scratch`, now `$TMPDIR`.

### T3-01 · restore.sh carried on beside a writer (Confirmed; ours Medium; c9215f76)

- **True on today's code:** `systemctl_do() { systemctl "$@" || echo "WARNING ..."; }` (restore.sh 142) turned a failed
  `systemctl stop` into a warning, and the restore went on to the safety dump, `DROP DATABASE` and the import while the
  service might still write; a failed start still ended in "Done.". Sol's test failed 26 of its 31 checks on it.
- **Our rating, Medium:** the consequence would be Critical (the restored database written over by a game or a website
  still running), but a failing `systemctl stop` is rare: both units are always installed (`install.sh` 503-555), the
  restore runs as root, and Canary's stop ends in a SIGKILL after `TimeoutStopSec=180` rather than a refusal.
- **Sol's fix** (`|| die` for every call) closed the stop, but ended the restore at the first **start** that failed:
  the website's PHP, started first, not starting left the login server, the game and cron down.
- **The four adversarial reviews** found the same class where `systemctl` says 0, and, twice, a High or Medium in the
  steward's own additions (`QUALITY-STANDARDS.md` 4.2):
  1. (review 1) Ubuntu's `cron.service` has `KillMode=process`: its stop leaves MyAAC's cron job and the Discord bridge
     running, and both write to the database; the PHP-FPM lookup read a failed unit's status mark ("●", or "*" in a C
     locale, which `systemctl stop` takes for every unit; Sol's `die` turned it into a restore that could not run) and
     took only the first PHP version; a stopped service started again from another terminal or by a package update;
     two restores at once; a restore whose way back ran into a failed safety dump started the game on a half-restored
     database; Canary's stop killed at its timeout;
  2. (review 2) the steward's mark for a restore that did not finish: aborts before the database step still said
     "start everything", the way back named a dump of the half-restored database first, and an interrupt during the
     new cron wait left cron stopped with nothing said;
  3. (review 3, a High) "Done" after a retry named the retry's own dump (of the half-restored database) as the way
     back, the copy `LAUNCH-DAY.md` F3 would restore; the exit trap stopped at a dead terminal or a second Ctrl-C; a
     Ctrl-C during the game server's stop left the game down; a stale mark;
  4. (review 4) a stale mark could still name an old dump in "Done", the way back could be lost during step 5, and a
     second signal at once (a dropped SSH session sends two) skipped the exit trap entirely.
- **Ours:** a failed stop, cron's jobs still running after 3 minutes, or a stopped service (or a PHP-FPM) that runs
  again ends the restore before the database is touched; every running PHP-FPM unit by its name (`--plain`); one
  restore or drill at a time (`backups/.backup-restore.lock`; the drill waits); every start tried and each one systemd
  refuses named, no "Done"; `backups/restore-unfinished` keeps the first safety dump of a restore that did not finish,
  every message ("Done" too) names it as the way back, nothing starts the game on the half-restored database, and a
  restore refuses while it exists and the game server runs (the mark may be stale); Ctrl-C, a dropped session or a
  storm of signals before the database step starts again what was stopped (the game whose stop was under way too) and
  removes a cut-short safety dump; during step 5 it starts them all and names the way back; a warning when Canary's
  stop did not end in success. DEPLOY.md's Restore steps 3-4 say so.
- **Tests:** 66 checks (Sol's 31 and 35 of ours, real signals included: TERM and HUP during the cron wait, the game
  server's stop, the safety dump, the import and step 5; a closed terminal). Each review's new checks fail on the
  version it reviewed and pass now; stable over five runs. `backup-restore-check.ps1`: 53 passed; the six installer
  harnesses pass. shellcheck: no warning. The quality gate: no new failure.
- **Left for a real Ubuntu (the VPS deploy chat):** `systemctl show -p Result --value tibiaot-canary` reads `success`
  after a normal stop (Canary saves and returns on SIGINT: `server/src/server/signals.cpp` 67, 140-144); cron's control
  group at `/sys/fs/cgroup/system.slice/cron.service`; a normal restore, a Ctrl-C during the game's stop, a second
  restore refused, the Monday drill waiting.

### T3-03 · the daily backup left out the uploaded pictures (Confirmed; ours Medium; fixed another way; abe74c3e)

- **True on today's code:** `backup.sh`'s archive took only listed files (`SECRET_FILES`, `-f` only); the website's
  upload folders `images/guilds` (guild logos players upload, `website/system/pages/guilds/change_logo.php` 46-99),
  `images/editor` (the news and pages editor's pictures, `website/admin/tools/upload_image.php` 19) and
  `images/gallery` (`website/common.php` 87-89) exist only on the VPS (`install.sh` 563-636 never overwrites or removes
  them), and the database keeps only their names. Losing the VPS lost them for good. Sol's test failed 9 of 18.
- **Our rating, Medium:** data loss, but only of pictures and only when the VPS itself is lost; no money, item,
  account or player save. Players would notice (guild logos gone, news pictures broken).
- **Sol's fix** put the three folders into the secrets archive. **The adversarial review** showed why not: a copy of
  the pictures (one logo back, a move, a helper) would carry `offsite.key`, `key.pem` and the payment keys; and the
  steward's first addition (GNU tar's exit 1 accepted) would also have accepted a settings file cut short while read,
  kept padded with zeros.
- **Ours:** `uploads-<stamp>.tar.gz`, apart from the secrets (chmod 600, 14 days here, encrypted off-site like the
  others); the secrets archive is as strict as before; tar's exit 1 (a picture changed or went while read) is kept for
  the pictures only, noted in the status, the day ok; a pictures archive that fails makes the day `failed`, and the
  database and the secrets still go off-site; one backup, restore or drill at a time (the same lock; a backup refuses
  at once, so it never waits inside cron's control group, which a restore waits to empty); no backup while
  `backups/restore-unfinished` exists (a half-restored database must not become the newest backup). DEPLOY.md's
  Backups, Restore 3-5 say so, with an estimate of the pictures' size (a guild logo is at most 80 KB,
  `website/system/settings.php` 995-998: 1,000 guilds about 80 MB a day).
- **The adversarial review of this version** (all Low): a failed pictures archive still pruned the older ones (here and
  off-site), a backup refused by the lock left no trace (the health check saw it 26 hours later), the status named files
  the run never wrote, the weekly drill waiting for the lock inside cron's control group made a restore give up after 3
  minutes, and three texts (DEPLOY.md's VPS-lost steps: step (d) backs up the new, empty database, so a repeat must
  keep the backup's time). All fixed in the same commit: a failing day prunes no pictures archive and nothing off-site;
  a refused backup writes `result=failed` with the reason; the status names only what the run kept; the drill gives the
  lock up when it sees cron stopped; the texts.
- **Tests:** 27 checks (Sol's 18, changed for the own archive, and 9 of ours); the review's 4 new checks fail on the
  version it reviewed (one first passed for the wrong reason: the test's off-site setting never pruned, L31; fixed).
  `backup-restore-check.ps1`: 53 passed; the restore test 66 (the drill's lock).
- **Left for a real Ubuntu:** owners and modes after a real unpack; the archive's size with real uploads.

### T3-02 · install.sh's website update could not see a failed scan (Confirmed; ours Low; Sol's fix had a regression; b7757fcb)

- **True on today's code:** `sync_website` read both file lists through `done < <(website_hashes ...)`; a `find` or
  `sha1sum` that failed was invisible to the loop and to `set -e`. A cut-short list of the bundle moved good files into
  the "removed" backup; a cut-short list of the installed site overwrote files without keeping their old copies. Sol's
  test failed 22 of 29.
- **Our rating, Low, not Medium:** the trigger is an I/O failure while root reads the bundle or the site, and
  everything moved is kept in `backups/website-<time>/`: recoverable by hand, no player state touched.
- **Sol's fix had a regression, found by the steward:** it stopped the install on a failed scan, but the installed
  site's scan also read the folders the live site writes while `install.sh` runs: Twig writes each compiled template to
  a temp file and renames it (`website/vendor/twig/twig/src/Cache/FilesystemCache.php` 60-61), so a file found by
  `find` and gone before `sha1sum` read it would stop the re-run at the website step. **Ours:** Sol's checks kept, and
  `website_hashes` leaves out the folders `website_server_only` names (`files`, `images/outfits`, `system/cache`,
  `system/logs`, `system/php_sessions`), which the sync skipped anyway.
- **Tests:** 30 checks (Sol's 29 and one of ours: a cache file gone during the scan; it passes on the old code, fails
  on Sol's). The installer harnesses (website 37, hardening 48, settings, nginx, build 32, game key 12, release) pass.

## Sol's candidates and the reviews' other points

| Item | Verdict | Where now |
|---|---|---|
| C04 overlapping backups (Sol, unproven) | Real (review: two runs share `.tmp` names) | Closed by T3-03's lock |
| C05 PHP-FPM discovery (Sol, unproven) | Real (review: the status mark; the first version only) | Closed by T3-01 |
| C06, C10-C12 | Rejected by Sol; agreed | - |
| C07, C08 the health check's first run and `--status` beside a run | Not proven | Tracker, the VPS deploy chat or a later Sol round |
| C09 the weekly drill log is replaced each week | Not proven to lose evidence (the health check reads its last line) | Tracker, Low |
| A reboot (or `tibiaot start`) after a failed restore starts the game on the half-restored database | Real, older | Tracker, Medium: the VPS deploy chat (proposal: `ConditionPathExists=!.../restore-unfinished` in the two units, `tibiaot status` showing the mark) |
| A symlinked upload folder is archived as a link | Real if an operator moves a folder | Tracker, Low |
| A failing secrets archive skips the off-site copy of a good database dump | Real, older | Tracker, Low |
| The template's owner links (`config.ini`) set on the VPS are in no backup | Real, older | Tracker, Low |
| `build-canary.sh` 147: a failed `find` on the fresh source would leave old files in the build's stage | Seen in the sweep, not proven | Tracker, Low (engine chat N or the VPS deploy chat) |
| A restore started from a cron line would wait for itself | Not a real use | Note only |

## For the owner

- A reviewer subagent printed this session's environment, `PIXELLAB_API_TOKEN` among it, into its own tool output (a
  PowerShell quoting mistake in a probe); it reached no file in the repo and nothing was sent anywhere. Rotating that
  token is recommended. Every reviewer prompt since forbids printing the environment.
