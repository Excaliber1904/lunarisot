# Sol T1 handover

**Critical T1-01: numeric quest-storage changes can be forgotten after a failed save, so a later save can persist the reward with rolled-back progress.** The same early acknowledgement loses forge-history work. The source proof is established; no live corruption was inspected or claimed. Give this to the steward/engine chat N first.

**High T1-02 is conditional on map content:** A -> B -> C -> B (or A -> B -> B) makes the teleport loop guard recurse forever. No such chain was established in the shipped map; Sol's copy has no map. Do not call it a confirmed live incident or player-crafted exploit.

- Folder: `C:\Users\svega\TibiaOT-sol-t1`.
- Branch: `sol/t1-20261016`.
- Base: `e8868ec0feb1f0d27f941497291bad539ef23455`.
- Last finding commit before this handover: `1fd000ab0ed6291174a63e7f1c2547a4d10ccaed`.
- The handover commit's hash is returned in the final chat message; this file cannot contain its own commit hash without changing that hash.
- Fence: no network, paid tool, server, database, bot, client or engine build used. Only T1's own review files/new offline PHP tests were changed. Existing source and records were not edited. No fence incident was identified. This chat was attached to T3; narrowly scoped T1 file/Git access was approved after the default sandbox denied it.

## Counts and status

| Severity | Findings |
|---|---:|
| Critical | 1 |
| High | 1 (map reachability unverified) |
| Medium / Low | 0 |

Both findings are **proposed patches for held engine files**, not installed fixes: 2 patches, 0 production fixes, 0 report-only findings. Seven candidates were rejected/not promoted (three already known, four without a new demonstrated fault). One additional candidate, over-limit depot sorting, is unproven and retained as a question rather than a finding. C01/C02 form one finding because their root cause is the same.

| ID | Severity | Status / owner | Source files | Commit / patch | Offline proof |
|---|---|---|---|---|---|
| T1-01 | Critical | Patch for engine chat N via steward | IOLoginData save; numeric storage; forge-history cpp/hpp | `46dd9aaa1b68f4bff873fca68187d91435bf15f2`; `patches/T1-01.diff` | `deploy/tests/sol_t1_storage_commit.php <root-containing-src>`: base 21 checks / 12 failures; proposal 21 / 0 |
| T1-02 | High, conditional content reachability | Patch for engine chat N via steward | `src/game/movement/teleport.cpp` | `1fd000ab0ed6291174a63e7f1c2547a4d10ccaed`; `patches/T1-02.diff` | `deploy/tests/sol_t1_teleport_cycle.php <teleport.cpp>`: base 8 graph traces / 2 failures; proposal 8 / 0 |

All offline results are **source-checked models/traces**, not C++ execution. New PHP files lint clean. A fresh replay copied the six source dependencies again from ref/canary-ours, reproduced BOTH base failures, applied the committed proposed diffs, then passed 21/21 and 8/8. Git apply checks including whitespace of the proposed additions passed; reverse checks passed. Read-only source hashes remained unchanged. records-check: 118 decisions, 91 lessons, 65 findings rows, no duplicate number. This is a focused risk-first review, **not a full sign-off of all 118 diffs**; the detailed coverage/limitations are in LOG.

## For the steward

Read `FINDINGS.md` for exact lines, complete fault traces, adversarial source-review notes, and detailed old/new engine test recipes. Do not cherry-pick the proposal file as though it changed the compiled engine: the engine sources are intentionally unchanged here. Re-check today's source, independently review, create the house engine diff(s), compile Windows and Linux, and execute the recipes before installation.

1. **T1-01 first:** in a disposable DB/server, fail a final non-wheel KV write after numeric storage SQL; retry on the same player without touching its storage again. Old: reward persists with old/returned flags. New: reward and flags persist together. Also inject a COMMIT failure before it succeeds. History needs an INSERT/late-stage failure plus retry. Distinguish retry from killing the process (a kill discards all in-memory pending sets). The proposed fix relies on the existing save/PlayerLock boundaries, not a new asynchronous-gameplay guarantee.
2. **T1-02:** sweep the actual map/dynamic portal graph for downstream cycles first. Then prove the old crash/hang in a disposable child engine process with a tiny map, never a shared server. The fixed engine rejects the cycle and stays responsive. Preserve logs/dumps; run item and creature controls and the movement/send-back regressions.
3. Register the two source checks in `tools-suite.ps1` with explicit patched build-stage source paths, and the engine regressions in `engine-suite.ps1`. Sol is forbidden to edit those runners. Run engine/systems and the paying/rewarding quest groups after independent review. Check query counts for T1-01 (the proposal adds no SQL), logs and rollback engines.
4. Add the proposed PATCHES/tracker/lesson text given in each finding, assigning numbers from current main. L05/L18 apply. Draft new lessons: acknowledge deltas only after the outermost COMMIT; detect repeated nodes throughout a reachable graph. Never mark these fixed based on the source models alone.

## Next chats and order

The detailed paste-ready kickoff is `ENGINE-N-HANDOFF.md` in this folder.

- **Sol T1 steward — Opus 5.5, high; max for T1-01 validation/integration.** The existing steward owns main coordination and verdicts. It can read/check this handover beside unrelated datapack/client work; no server/bot is needed for the source check. It must coordinate shared engine files with engine chat N before integration.
- **Engine chat N — Opus 5.5, max.** C++ save ordering/data safety and the crash guard require the deepest review. Build on its current house-data work; serialize engine diff creation, builds, installs and engine-suite server windows. T1-01 and T1-02 touch different sources, but their integration uses the same engine/build/test resources. Use only announced disposable/server-2 windows and agreed bots; Sol's recipe prefers throwaway characters.
- **A fresh Sol T1 follow-up, only after steward verdicts/current code are supplied:** use the original SOL prompt's extra-high effort and continue numbering at T1-03. It must use a fresh isolated copy and cannot edit engine C++; no live tools. The remaining 118-diff inventory has not been certified by this focused pass. Do not rerun against stale ref source or duplicate the existing engine-N backlog.

## Questions (not blockers to the two source proofs)

1. Does the actual shipped map or a legitimate dynamic portal state contain a path into a cycle that excludes its entrance? Reason: the map is absent here; it determines T1-02's operational urgency.
2. Can ordinary current delivery produce an already-over-limit depot, and should zero-growth box-to-box sorting be allowed then? Reason: candidate C03 has a source observation but no established production trigger/policy; no patch or finding is proposed for it.

## Time and limits

First durable log: 2026-10-16 13:30:25 US Eastern. Handover written: 2026-10-16 13:46:54 US Eastern. Measured interval: 16.5 minutes; prerequisite reading before log creation is additional and was not timed.

No compiler, server, failure-injection DB, real packet/client, crash process or map audit was run. No claim of full six-path engine validation, live query/timing measurements, or all-118-diff coverage is made. The steward/engine N must close those verification gaps before main.
