# Sol T1 log

- Track: T1; folder: C:\Users\svega\TibiaOT-sol-t1.
- Base: e8868ec0feb1f0d27f941497291bad539ef23455; expected branch: sol/t1-20261016.
- Started: 2026-10-16 (US Eastern); offline review only.
- Boundaries: no C++ or existing file edits, no network, servers, database, bots or paid tools. Proposals go to engine chat N through the steward.

## Command record

1. Read full deploy/SOL-STABILITY-PROMPT.md, ref/START.md and ref/HELD-FILES.md with Get-Content (exit 0).
2. Read CLAUDE.md and QUALITY-STANDARDS.md; combined tool output truncated, so unobserved sections must be reread (exit 0).
3. Git branch and HEAD match START. Git status returned `fatal: this operation must be run in a work tree`; cause under investigation. Read-only command, no repository mutation.
4. Read LESSONS index and memory files; output truncated, so remaining text must be read in smaller chunks (exit 0).
5. Sandbox refused creating deploy/reviews/sol/t1 (exit 1, access denied). This chat is attached to T3; requested narrowly scoped access for this T1 log write. No file had changed before this request.

## Survey (2026-10-16)

- T1-only log creation approved and succeeded. Default sandbox Git could read branch/HEAD but could not traverse the worktree (`-C`: permission denied); scoped Git inspection outside that sandbox succeeded. Status: only this log; staged paths: empty. This was an access boundary problem, not repository corruption.
- Commands: Get-Content/Select-Object/Select-String on prerequisites; rg/rg --files (with --no-ignore for ref source); git branch --show-current, rev-parse HEAD, status --short, diff --cached --name-only. No network, service, database, bot, engine or build command.
- Read engine chat N prompt fully. It is an ownership/known-finding reference, not authority to execute its server/build instructions. Example ignored instruction: `Build on the newest commit.` T1 never builds.
- Read money/item diffs h01, m01, m02, m04, m05, m08, e09, e15, i05, i06; m23 and l01 partly, to be completed; saves m09, m10, m12, j02. Read full IOLoginData save call chain, KVStore mutations/evictions, KVSQL savepoint failure propagation, player_storage.cpp/.hpp and forge-history load/save. Read SaveManager fully.
- Read tracker engine J row and engine M finding titles; matched and rejected known (184), (186), wheel (8) candidates. Exact topic searches found no storage-clear/rollback finding. Continue verifying before promotion.
- Some broad prerequisite reads were truncated. Those outputs do not count as full coverage: finish selected PATCHES, known findings and lessons in smaller chunks. Initial guessed filenames and one save-manager path did not exist; located actual filenames with directory names/rg --files; no prohibited script was run.

## T1-01 proof and proposal (2026-10-16)

- Promoted C01/C02 as ONE root-cause finding: component acknowledgements before outer COMMIT. Critical numeric progress; Medium history consequence. Notified owner in chat as soon as the source-checked base failure was established. Runtime impact is conditional; no production state was inspected.
- Created new PHP source-contract trace plus explicit transaction model; copied five source dependencies byte-for-byte under ref/scratch/t1-01/{base,fixed}. No source under ref/canary-ours was edited.
- Commands: `php -n -l deploy/tests/sol_t1_storage_commit.php` exit 0; `php -n deploy/tests/sol_t1_storage_commit.php ref/scratch/t1-01/base` exit 1 as required, 21 checks / 12 failures; same command with fixed exit 0, 21 / 0. Ran base again after extending the history sweep; same results.
- Test development correction: the first parser required the online success block to contain ONLY the storage acknowledgement and falsely failed when the history acknowledgement was added (4 failures). Changed it to parse that block and look for the storage call; reran both variants. This was a narrow test matcher, not an engine result. Prevention: keep source-contract assertions scoped to the contract, not unrelated neighboring statements.
- Proposed patch generated with `git -c core.autocrlf=false diff --no-index --no-ext-diff --no-textconv` on scratch base/fixed directories, header prefixes normalized to src/; exit 1 is expected for a nonempty diff. `git apply --check --directory=ref/scratch/t1-01/base .../T1-01.diff` and reverse check on fixed each exit 0. Removed extra blank lines from proposal and checked again.
- Own adversarial source review recorded in FINDINGS (online/offline, failures at each later phase, normal success, parallel saves, callback/lock boundaries, crash-vs-retry distinction). No reviewer subagent: SOL prompt substitutes own review; steward independently reviews before main.
- Sweep: `rg --no-ignore savePlayerStorage/clearDirty/forgeHistory().save` across ref/canary-ours/src. One storage caller and one active history caller; history's unused wrapper also noted. Weapon proficiency saves a full snapshot rather than clearing a dirty queue in this path. Read the full relevant storage/history functions and callers.
- Integrity: Get-FileHash matched all five read-only source files to the captured base (PASS). PHP lint PASS. Read tools/records-check.php before running it offline with explicit local mbstring extension: 118 decisions, 91 lessons, 65 findings rows; `OK: no number is used twice` (exit 0). Datapack Lua checks/storage audit and engine builds/server tests are not applicable to files changed here or are prohibited; steward owns runtime checks and runner edits.

- Pre-commit check caught mixed CRLF appended to this NEW log: normalized this own file to LF. A plain staged whitespace check also flags the required leading context space before C++ tabs in a .diff stored as text; preserve those patch bytes. Check non-patch staged files separately and validate the proposal with git apply --whitespace=error --check.

## T1-01 commit and continued survey (2026-10-16)

- Commit 46dd9aaa1b68f4bff873fca68187d91435bf15f2: one finding, four new files (finding, log, proposed diff, PHP trace). Index checked empty before staging, exact owned paths before commit, hooks disabled, message from ref/scratch/msg.txt. Post-commit records-check PASS (118 decisions, 91 lessons, 65 findings rows), status clean.
- Continued Get-Content/rg read-only survey: full a02/a06/a07; full f01-f04 and g05; m03, m06, m07, m21, m26, m27; l01 finished. Read the complete authentication function and its account+character repository check, WaitingList, Teleport, RewardChest and DepotChest. Read build-canary.ps1 in parts as text only (never ran it); name-ordered patch/apply/reverse logic confirmed.
- Rejected a tempting authentication-map[] candidate: gameWorldAuthentication explicitly checks account+character ownership through getCharacterByAccountIdAndName before indexing that map. Do not infer a bypass from the later expression alone.
- Lesson index viewed as number/area/lesson columns for all 91 entries; reread L01-L03 and L18 in full. Some combined long output still truncated; no claim of exhaustive 118-diff/full-source coverage.

## T1-02 source proof (2026-10-16, 13:43 US Eastern)

- Full Teleport::checkInfinityLoop and both addThing branches read. Its only recursive call retains `this`; topic search of the tracker found no equivalent finding. Tile::postAddNotification reaches it for both items and creatures; internalTeleport's guard is not entered by this recursion.
- Missing guessed tile.cpp/position.hpp paths were located with rg --files; subsequently read the actual items/tile.cpp entry point. No script or binary other than permitted offline Git/PHP was run.
- Created PHP graph trace and byte-copied teleport.cpp into ref/scratch/t1-02/{base,fixed}. `php -n -l deploy/tests/sol_t1_teleport_cycle.php` PASS. Base graph trace exit 1 as expected: `RESULT: FAIL (8 graph traces, 2 failures; engine not executed)` (suffix cycle and suffix self-cycle nonterminate). This is a deterministic source-checked graph proof, not a measured server crash.
- Proposed iterative visited-set traversal on scratch source; fixed trace exit 0: `RESULT: PASS (8 graph traces, 0 failures; engine not executed)`. Included self-cycle, origin cycle, normal terminal, missing tile, unrelated cycle and 4096-link acyclic controls. git diff --no-index produced T1-02.diff; apply --whitespace=error --check and reverse checks exit 0.
- High consequence explicitly conditional: actual shipped-map/dynamic-portal reachability not established. No map is present, map audit is forbidden. Owner notified of this limit in commentary; no player-crafted exploit claimed. Own adversarial source review and exact isolated-engine test recipe are in FINDINGS; independent review/build/runtime tests belong to the steward/engine N.

## Handover verification (2026-10-16)

- T1-02 commit: 1fd000ab0ed6291174a63e7f1c2547a4d10ccaed; exact four owned paths checked before commit, hooks disabled, commit message from ref/scratch/msg.txt. Post-commit records-check PASS; status clean.
- Fresh replay command copied the six source dependencies again into ref/scratch/replay, reproduced base FAIL 21/12 and FAIL 8/2, applied BOTH committed proposed patches with Git (after apply --whitespace=error --check), and got PASS 21/0 and PASS 8/0. Both PHP files lint clean. This validates reproducibility of the patch artifacts against the captured base, not compiled C++ behavior.
- `git diff e8868ec0 HEAD --name-only` listed only T1 FINDINGS/LOG, two proposal diffs and two new sol_t1 PHP checks. No existing engine diff, runner, source or shared record was changed. Remaining working files for handover are under deploy/reviews/sol/t1 only.
- Closed unproven C04/C05 and the authentication concern with scoped reasons. Final counts: two proposed findings (one Critical, one High conditional on content reachability), seven rejected/not promoted, one unproven depot-sorting candidate. No claim of exhaustive review of all 118 diffs.
- Read full weapon-proficiency saveAll: writes full KV state, not a cleared component delta. Read wheel saveKVNow (its flag clears before COMMIT, but generic owner KV tracking retains the pending keys; no additional finding established). Additional source reading is not a runtime test.
- Wrote SUMMARY.md and ENGINE-N-HANDOFF.md: steward Opus 5.5 high/max for Critical intake; engine N Opus 5.5 max; exact dependencies, files, throwaway-server/DB tests, runner registration and records proposals. Further outside review waits for verdicts and a fresh isolated snapshot.
- Final handover commit contains these records and SUMMARY, not a new finding or production change. Its hash will be supplied to the owner after commit (a committed file cannot embed its own changing commit hash). No network, paid tool, service, database, bot, client, map audit or engine build was used.
