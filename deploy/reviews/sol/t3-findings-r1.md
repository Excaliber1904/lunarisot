# Sol T3 findings

Base: `d41e201fb5881c732c7b39d08f52b49eb35271af`. Isolated offline review, 2026-10-15.

## Findings

### T3-01 · Critical · Restore replaces the database after a failed service stop

- Status: fixed on the branch, commit `15489ded`.
- File: `deploy/linux/restore.sh:142-143` (`systemctl_do`, all stop/start callers); `deploy/DEPLOY.md:289`.
- Class: CLAUDE.md section 3, scripts stop on errors; section 4 failure paths; new lesson draft: failure wrappers must preserve failure on recovery paths too.
- Problem: `systemctl_do` replaced a failed systemctl exit with a successful `echo`. A failed stop therefore reached the safety dump, DROP/CREATE and import while the relevant writer could still be running. Failed starts also ended in `Done.` with exit 0.
- Trigger: run the documented `restore.sh --yes <valid dump>` while `systemctl stop cron`, Canary, login or PHP-FPM returns nonzero. Each is exercised individually in the harness.
- Impact: restore races live game/account/website writes and may lose saved state. Rated Critical for the concrete data-loss path, not for a claim that this happened in production. Workspace snapshot says real installation is still pending.
- Proof: `deploy/tests/sol_t3_restore_services.sh <restore.sh>`; extracted base d41e201f: `FAIL failed stop tibiaot-canary never dumps or replaces the database` and `31 checks, 26 failed`; fixed: `PASS failed stop tibiaot-canary never dumps or replaces the database` and `31 checks, 0 failed`. Controls reach import/restart on both versions; failures are injected at the actual service call, not before validation.
- Fix: one helper now calls `die` on a failed stop or start. Abort before touching the DB when stopping fails; abort without a success claim when starting fails. The runbook says to inspect services before retrying. No automatic restart after a failed stop, so partially stopped services stay as they are for the operator.
- Tried to break: all four stops and all four starts fail separately; truncated/failed safety dump still leaves DB untouched and restarts services; failed recovery restart reports that operation instead of claiming every service started; normal ordering still passes. No real stop/save/crash, DB race or parallel restore was run. PHP-FPM discovery and concurrent restores remain separate survey candidates, not claimed covered by this fix.
- Held by: - (free in ref/HELD-FILES.md).
- For the records: PATCHES text: `restore.sh aborts on failed service stops/starts before destructive restore or false success; Sol T3-01, offline 31 checks`. Tracker: `Critical, Sol T3-01, fixed on Sol branch; steward verifies before import`. Draft lesson: assert destructive operations never follow an unsuccessful prerequisite; inject each failure and inspect the command trace. Sweep of `deploy/linux` error wrappers found this helper on the restore path; install.sh fail2ban warning is deliberately nonfatal and is not a destructive prerequisite.
- Steward test: on a disposable Ubuntu instance, make each service stop fail; verify no safety dump or SQL replacement; restore successfully once and verify final Canary save is in the safety dump, sessions/tokens cleared and services start in order. Never induce this against the live database. Register the offline harness in the quality gate chat's `deploy/tests/tools-suite.ps1`.
- Confidence: High for command control flow; Windows stand-ins do not validate systemd/Canary shutdown semantics.


### T3-03 · Critical · Backups omit uploaded website images

- Status: fixed on the branch, commit `63343751`.
- File: `deploy/linux/backup.sh:28-36,59` (archive inventory/selection), `deploy/DEPLOY.md:250`. The three directories are `images/guilds`, `images/editor`, `images/gallery` under `/var/www/tibiaot`.
- Class: backup completeness / data loss; new lesson draft: prove disaster recovery with sentinel files in every writable, non-regenerable directory, not just with a successful SQL redump.
- Problem: only a hard-coded list of ordinary settings/key files went into the private archive; no uploaded website directory was included. SQL backups hold image references/names, not the image bytes. Both local and encrypted off-site archives could report success while those bytes were absent.
- Trigger: upload a guild logo or editor/gallery image on the VPS, run the daily backup, lose the VPS disk and follow DEPLOY.md's fresh-host SQL/secrets restore. The image cannot be recovered from those backups or the release bundle.
- Impact: permanent loss of VPS-only uploaded content on a disaster restore. Critical follows this repository's explicit data-loss category; this is limited to website images, with no demonstrated money, account or player-save loss. No production incident is claimed.
- Trace: `website/common.php:87-89` defines all three upload roots; `website/system/pages/guilds/change_logo.php:46,85,111` saves the file and keeps only its name in guild data; `website/admin/tools/upload_image.php:19,70` uses the editor directory; `website/system/pages/gallery.php:18` reads gallery files. install.sh explicitly preserves these upload directories on updates. No known tracker finding covers their backup omission.
- Proof: `deploy/tests/sol_t3_backup_uploads.sh <backup.sh>`; extracted d41e201f base: `FAIL local archive includes images/guilds/Moon Guard.png`, `18 checks, 9 failed`; fixed: `PASS local archive includes images/guilds/Moon Guard.png`, `18 checks, 0 failed`. Real local tar/gzip/OpenSSL are used; only DB dump and off-site transfer are synthetic. Local and decrypted off-site extraction compare every sentinel byte, including a nested filename, spaces and binary bytes.
- Fix: add exactly the three upload directories to the existing private archive and permit directory entries in its selector. Existing archive names, retention, mode, encryption and restore procedure remain applicable. Document the expanded contents; no new backup format or service is introduced.
- Tried to break: missing upload directories (new install) still succeed; all three filled directories restore byte for byte locally and off-site; caches/generated outfits remain excluded; a tar failure after a partial archive removes the temp, sets failure, uploads nothing and retains the previous archive. Existing backup/restore regression 53/53 passes with this backup and T3-01's restore. Linux ownership/mode preservation and uploads modified during tar still need the steward's Ubuntu check; tar failure is explicitly fatal. Concurrent backups remain a separate, unproven survey candidate.
- Held by: - (free in ref/HELD-FILES.md).
- For the records: PATCHES text: `backup.sh includes guild/editor/gallery uploads in the existing private and encrypted off-site archive (Sol T3-03); byte-for-byte restore proof`. Tracker: `Critical (website-content loss), Sol T3-03, fixed on Sol branch; steward checks permissions and disaster restore`. Draft lesson above; sweep of install.sh's writable website directories found these three non-regenerable image roots, with cache/log/session/outfit directories deliberately excluded from this change. Register the offline harness in the quality gate chat's `deploy/tests/tools-suite.ps1`.
- Steward test: on disposable Ubuntu fixtures, upload one image per directory as www-data; run backup, extract into a new tree and compare bytes/owners/modes; repeat with decryption of a copied encrypted archive. Re-run the documented fresh-host restore with synthetic data, never a live database. Measure archive size with representative uploads before enabling off-site retention.
- Confidence: High for missing content and byte recovery; real R2/rclone permissions, Linux metadata and live uploads not tested.
### T3-02 · Medium · A failed website inventory removes installed code

- Status: fixed on the branch, commit `2144b170`.
- File: `deploy/linux/install.sh:589-644` (`sync_website`, `website_hashes`).
- Class: CLAUDE.md section 3, scripts stop on errors; L31 (test failures after partial output); new lesson draft: validate a complete inventory before treating missing entries as deletions.
- Problem: both website hash scans fed while loops through process substitutions. A failed `find` or `sha1sum` producer was invisible to the loop and to `set -euo pipefail`. An empty/partial release scan moved otherwise valid PHP files into the removal backup; a failed installed scan overwrote files without keeping their previous copies.
- Trigger: an unreadable file/directory or I/O failure while hashing either installed or incoming website during a re-run. The harness returns 74/75 from stand-ins for the actual producer, including after one valid hash, then checks the installed file bytes and backup folder.
- Impact: website entry points/plugins disappear or old copies are lost, breaking sign-up and site pages until the operator recovers them. Medium under the repository scale: visible, recoverable malfunction; no demonstrated player-state loss, exploit or privacy leak.
- Proof: `deploy/tests/sol_t3_website_hashes.sh <install.sh>`; extracted d41e201f base: `FAIL source hash failure leaves installed files byte-identical`, `29 checks, 22 failed`; fixed: `PASS source hash failure leaves installed files byte-identical`, `29 checks, 0 failed`. The 7 original passing controls include normal update, idempotence, empty inventories, and two cases where no backup was made even by base.
- Fix: collect and check both hash outputs before changing any file, then read those complete outputs. Skip blank here-string lines so successful empty inventories retain their previous meaning. Eight added lines/two changed loop inputs, without restructuring synchronization or changing owner-link/upload preservation.
- Review: read every changed line and producer pipeline. Explicit `|| die` works even inside command substitutions where errexit is disabled. Existing 37-check website harness, 48-check hardening harness and 10-check release harness all pass; settings application output matches every tracked setting; nginx generator exits 0 (no nginx runtime validation). No build/game-key test was needed for this isolated website-function change.
- Held by: - (free in ref/HELD-FILES.md).
- For the records: PATCHES text: `install.sh checks both website inventories before any sync mutation; failed/partial hash or directory scans preserve the installed tree (Sol T3-02)`. Tracker: `Medium, Sol T3-02, fixed on Sol branch; offline producer-failure tests`. Lesson draft: process-substitution producer errors are not consumer exit codes; preflight destructive reconciliation and test both zero and partial output failures. Register the new offline harness in the quality gate chat's `deploy/tests/tools-suite.ps1`.
- Steward test: disposable Ubuntu website trees, make an incoming file unreadable to the installer test user or inject a sha1sum failure; verify nonzero and identical installed tree; run existing install-website-check too. No shared server is needed.
- Confidence: High for the shell pipeline/control flow and scratch behavior; filesystem permission-specific triggers not exercised on Linux.

## Candidates

Twelve leads were recorded before proof. C01/C02/C03 became T3-01/T3-02/T3-03. The following five are **unproven leads**, retained for the steward to prioritize; no defect, severity or coverage claim is made for them:

- C04 `deploy/linux/backup.sh:41-49`: check whether overlapping runs sharing stamp/temp/status paths can damage a retained backup. Needs a controlled two-process interleaving, including real Linux locking behavior.
- C05 `deploy/linux/restore.sh:144`: check whether failed/empty PHP-FPM discovery or multiple installed FPM services can bypass stopping the relevant writer. T3-01 covers failed stop/start calls, not unit discovery.
- C07 `deploy/linux/healthcheck.sh:168-191`: establish first-run policy and prove behavior when backup/drill artifacts are absent, including after failed initial backup.
- C08 `deploy/linux/healthcheck.sh:232-233`: check `--status` beside an active run with pending report state. Requires fully stubbed checks or the steward's isolated port-capable harness.
- C09 `deploy/linux/install.sh:1049`: establish whether weekly drill-log replacement should be replaced by an append/history scheme while retaining healthcheck's last-result contract (L13). No change proposed without failure/history proof.

## Rejected

- C06 `restore.sh`'s diagnostic `diff | head` exits nonzero under pipefail on an already-failed redump comparison; the cleanup trap still drops the drill DB. No distinct stability consequence beyond the intended failing drill was established, so this was not promoted.
- C10 the official-engine fallback after a failed first build is deliberately documented in install.sh and DEPLOY.md. No design change: report to the owner/steward if that policy should change.
- C11 unlimited `maxPlayers` before load testing is already in the Phase 6/launch-kit findings. No duplicate finding, no decision-valued config edit.
- C12 generic dotfile/case-sensitive nginx concerns had no concrete private file/request demonstrated in the reviewed scope. No exposure claim and no speculative nginx patch.

## Improvements

No additional implementation recommendations beyond the proven fixes. The five remaining leads are candidates, not requested deployments or claims of completeness.
