# Upstream research notes (2026-10-01)

Deliverables: `canary-v3.6.1-to-main.md`, `otclient-4.1-to-main.md`.

Last reviewed upstream commits (start the next review from these):
- Canary main `04b83b512114bfd888000d6e1433ed8ecaec7c5b` (2026-09-27, #4133)
- OTClient main `396f0b39` (2026-10-01, #1839)

Re-run (all read-only toward the repo). Work folder: `$env:LUNARIS_UPSTREAM_WORK`, else `%TEMP%\lunaris-upstream`; the first time make blobless clones there (`git clone --filter=blob:none --no-checkout https://github.com/opentibiabr/canary <work>\canary`, same for `otclient`); the raw files below are written there, the scripts and tables stay in `deploy/upstream/`:
1. `git -C <work>\canary fetch` / `git -C <work>\otclient fetch` (portable git: tools\git\cmd\git.exe).
2. `git log --reverse --no-renames --name-status --format='=== %h|%ad|%an|%s' --date=short <last>..origin/main`
   into `*-log-files.txt`; `summarize.ps1` for a readable per-commit summary.
3. Canary: `filestate.ps1` (ours vs v3.6.1 vs main), `mergecheck.ps1` (3-way merge per file), `conflictcheck.ps1`
   (upstream lines still missing), `showmerge.ps1 -Paths <file>` (what a merge would change).
4. Annotate in `canary-annotations.ps1` / `otc-annotations.ps1`, render with `gen-table.ps1`.

GitHub API use this session: about 8 unauthenticated calls (compare x2, rate_limit, advisories, releases x2,
milestones, PR search).

Raw files: `canary-compare.json`, `otc-compare.json`, `canary-log-files.txt`, `otc-log-files.txt`,
`canary-summary.txt`, `otc-summary.txt`, `canary-filestate.txt`, `canary-mergecheck.txt`,
`canary-conflictcheck.txt`, `canary-overlaps.txt`, `our-overrides.txt`, `diffs-*.txt`, `bodies-cpp.txt`,
`otc-diffs-small.txt`.
