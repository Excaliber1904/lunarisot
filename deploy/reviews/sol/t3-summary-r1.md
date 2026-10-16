# Sol T3 handover

No fence incident or Critical issue known to be live was observed. This is an isolated snapshot, not production inspection: the steward must verify today's code and deployment state. Two findings are Critical under the repository's data-loss scale; neither is a claim that an actual loss occurred.

## Counts and scope

- Branch: `sol/t3-20261015` in `C:\Users\svega\TibiaOT-sol-t3`.
- Base: `d41e201fb5881c732c7b39d08f52b49eb35271af`.
- **3 proven findings, all fixed on this branch:** 2 Critical, 0 High, 1 Medium, 0 Low. Main integration remains the steward's work.
- Survey: 12 leads; 3 promoted, 4 rejected, 5 unproven/deferred. No held-file patches or report-only proven findings.
- Time: about 20 minutes, 2026-10-15 US Eastern. LOG.md was created at 23:31:55; initial instruction reads preceded it; handover prepared around 23:52. Times are a session snapshot, not test-performance measurements.
- Work stayed in this project. No network, paid tool, server, database, bot, port or real installer/build operation was used. Git Bash runtime initialization and writing this repository's git index required command-scoped sandbox exceptions. No automatic approval rejection occurred.

## Findings and commits

| ID | Severity / status | Source | Fix commit | Offline proof |
|---|---|---|---|---|
| T3-01 | Critical / fixed on branch | `deploy/linux/restore.sh` + restore instructions in DEPLOY.md | `15489ded` | `deploy/tests/sol_t3_restore_services.sh`: base 31 checks / 26 failed; fixed 31 / 0 failed |
| T3-03 | Critical / fixed on branch | `deploy/linux/backup.sh` + backup contents in DEPLOY.md | `63343751` | `deploy/tests/sol_t3_backup_uploads.sh`: base 18 checks / 9 failed; fixed 18 / 0 failed |
| T3-02 | Medium / fixed on branch | `deploy/linux/install.sh` website functions | `2144b170` | `deploy/tests/sol_t3_website_hashes.sh`: base 29 checks / 22 failed; fixed 29 / 0 failed |

T3-01: a failed service stop could still lead to database replacement beside a live writer; failed starts could report success. The helper now aborts. Four stop failures, four start failures, safety-dump failure/recovery and the normal sequence are covered. **PHP-FPM unit discovery and concurrent restores are not covered or fixed.**

T3-02: failed or partial hash/scan output looked like end-of-input, causing installed website files to be removed or overwritten without their old copies. Both inventories are now checked before any mutation. Empty successful inventories and existing synchronization behavior remain covered.

T3-03: daily/local/off-site backups omitted uploaded guild, editor and gallery images. Those three roots are now in the existing private archive. Real local archive extraction and encrypted-copy decryption reproduce every test byte. This Critical rating means permanent website-content loss under the stated scale; no money/account/player-save loss was demonstrated.

Detailed triggers, exact failing/passing lines, own adversarial passes, proposed record text and limits are in FINDINGS.md. The handover commit also corrects only two documentation line endings introduced by T3-01; there is no additional behavioral change.

## Verification delivered

- New behavioral tests: **78 checks, 0 failed** across the three fixed scripts; all three fail their named cases against files extracted from d41e201f.
- Existing backup/restore regression: **53 PASS / 0 FAIL** with the changed backup and restore.
- Existing website regression: **37/37**; installer hardening: **48/48**; release-file replay: **10/10**.
- Settings replay exits 0 and all **55** tracked settings match its generated output.
- nginx writer replay exits 0. This validates generation only; nginx -t/HTTP behavior was not run.
- Shellcheck: all 3 changed production scripts and 3 new harnesses, exit 0 with no diagnostics. Test-file suppressions document expressions intentionally evaluated by check().
- Static storage scan: **2,783 known paths, 0 missing references**. No Lua changed.
- Records check: **113 decisions, 82 lessons, 60 findings rows**, no duplicate number; run before/after each fix commit. Shared records were not edited.
- Whole-branch whitespace check against d41e201f passes after correcting the two inserted document line endings. Original surrounding mixed line endings retained; core.autocrlf=false.

Existing harnesses were read before use, copied to ignored scratch LF files and run with project-only PATH/TMPDIR. The backup harness's /dev/urandom reads were replaced with synthetic local inputs, including a distinct wrong-key input, and OPENSSL_CONF pointed to an empty scratch config. This adapted run initially caught my identical-key fixture mistake; corrected run passes. Original tracked harnesses are unchanged. Raw scratch transcripts are referenced in LOG.md and are not committed or part of the handover contract.

For reproducibility, every new test accepts the production script's path. From Git Bash in the checked-out project, for example:

```bash
mkdir -p ref/scratch
export TMPDIR="$PWD/ref/scratch"
tools/git/cmd/git.exe show d41e201f:deploy/linux/restore.sh > ref/scratch/base-restore.sh
bash deploy/tests/sol_t3_restore_services.sh ref/scratch/base-restore.sh # 26 failed
bash deploy/tests/sol_t3_restore_services.sh deploy/linux/restore.sh   # 0 failed
```

Use the corresponding install.sh/backup.sh base file and test for T3-02/T3-03. The new tests put their own temp directories under the checkout's ref/scratch, normalize the script's CRLF like bundle packaging, and use no live database/service/network calls. Do not use PowerShell redirection to produce byte-exact base files; use Git Bash or a binary stream as LOG.md records.

## Steward work before main

1. Recheck file ownership and today's main. Verify each finding, reproduce the old-code failure and fixed-code pass. Obtain independent adversarial review for T3-01/T3-03; Sol's own reviews are not a substitute. Keep one finding per house commit and Sol provenance. No held-file patch was needed in this snapshot; later ownership changes are the steward's responsibility.
2. Register all three new offline tests in the quality gate chat's held `deploy/tests/tools-suite.ps1` (headers name it), coordinating with that chat. Sol was forbidden to edit runners. Run the relevant existing ops regressions again on main.
3. **Disposable Ubuntu, synthetic data only:** T3-01, force each systemctl stop/start failure; ensure no DROP/CREATE/import follows a failed stop, no success follows a failed start, and normal Canary shutdown's last save reaches the safety dump. Test safety-dump failure and failed recovery start. Validate actual service dependency/order and timeout behavior. Real service/save/DB crash/race tests could not be run here.
4. **Disposable website trees:** T3-02, inject hash/scan failures (including partial output), verify the installed tree is untouched, then run normal/idempotent sync. Run nginx -t separately under the deploy protocol; this fix does not change nginx rules.
5. **Disposable Ubuntu recovery:** T3-03, create one image in each upload root as www-data, back up, extract locally and from an encrypted copied archive, compare bytes and ownership/modes. Exercise missing dirs and files changed during tar. Measure archive size with representative uploads. Real rclone/R2 authentication, retention and permissions were not tested here.
6. Add PATCHES rows, a Sol findings tracker row and numbered lessons using the proposed text/classes in FINDINGS.md. Classes: preserving prerequisite errors in destructive recovery; checking complete inventories before reconciliation; restoring sentinels from every persistent writable directory. L10/L31 inform the proof method; L11 caught my two inserted CRLFs at final whole-branch checking. The steward takes all numbers and updates the team board to Finished.
7. The existing VPS deploy chat waits for steward acceptance/integration before using these scripts. Use the detailed paste-ready `STEWARD-KICKOFF.md` for model/effort and sequencing. No new chat was created or messaged.

Not run, as required by the fence: healthcheck-check (serves ports), restore-drill.ps1 (live DB), any suite/regression runner, quest-audit (missing map), shared quality gate/scripts, builders, real installer/release operations. Canary/DB saves, Linux file metadata and real remote storage remain unverified.

## Questions / unproven leads

1. Can the steward prove C05 on a disposable Ubuntu fixture: failed/empty unit discovery or multiple installed PHP-FPM units? A missing relevant writer stop would matter before destructive restore; T3-01 intentionally covers only calls actually made.
2. Can a deterministic two-process harness prove or reject C04 (overlapping backups sharing temporary/status names), including different-minute runs? No concurrency claim is covered by the fixes.
3. What is the intended first-run monitoring behavior for absent backup/drill artifacts (C07), and can a fully stubbed test prove or reject the pending-report/status interaction (C08)? The existing healthcheck harness was not run because it serves ports.
4. Should weekly drill history be retained (C09) while keeping healthcheck's last-result contract? Prove a useful history-loss case before changing it; no logging design change was made here.

## Last commit

Last fix commit before this handover: **633437510ad45138913b16091cf11b42ce1a9f8e**. This SUMMARY.md is committed last with final log/findings/kickoff records and the two documentation-ending corrections. Its own hash cannot be embedded in its contents; the final chat message reports that exact handover commit. Read `git log -1` after checkout to identify it.
