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

## 2026-10-07 (engine chat K)

- Canary main still at `04b83b51` (the GitHub API on 2026-10-07 at 17:07 UTC: no newer commit, no release since
  v3.6.1). OTClient not checked here (the client chats' area).
- Ported into our engine build (`deploy/canary/fixes/00-upstream-<number>.diff`, PATCHES "Engine chat K's fixes"):
  #4080 (the spawns' delayed steps hold a weak owner and a generation; upstream's src lines, without main's dispatcher
  lane), #4098 (the spectator cache emptied at shutdown, as it is), #4134 (nothing written to a closed socket, write
  warnings rate-limited; its diagnostics left out). With the ports of 2026-10-03/04 (#4010, #4058, #4117, #4118,
  #4120, #4133, #4143) every HIGH and medium engine fix of `canary-v3.6.1-to-main.md` is in, except the performance
  rewrite #4023/#4030 (no fix; the biggest risk; it comes with a move to main). Not ported, low: #4049 (GM speed),
  #4056 (an effect source byte for newer clients, the monk's virtue at login), #4072 (a crash only for monster spells
  with non-damage conditions: ours have none), #4073 (a protocol release retried; it matters with main's dispatcher),
  #4124 (thread names).
- The watch list on 2026-10-07: #4126, #4127, #4102 and #4142 still open (#4142 updated that day); new since the
  2026-10-01 list and not read: #4146 (the reward wall), #4147 (a Bestiary race id: our Bestiary counts per race id,
  j03, so look at it in the next round).
