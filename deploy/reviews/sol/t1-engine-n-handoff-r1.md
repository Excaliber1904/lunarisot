# Prompt: engine chat N / Sol T1 steward — validate two proposed engine fixes

Written 2026-10-16 by Sol T1 from base e8868ec0, FINDINGS.md, LOG.md and proposed patches T1-01/T1-02. These are source proofs, not installed engine fixes. Everything below the --- line is the handoff prompt.

- Model and effort: steward Opus 5.5 high for intake, max for the Critical save finding; engine chat N Opus 5.5 max for implementation and adversarial review. Save ordering and crash containment need deep reasoning; Fable is not indicated.
- Order and side by side: intake/source comparison can run beside unrelated client/datapack work without a server. Coordinate all main-tree ownership through the steward and engine N. Engine-N house-data work stays its existing priority; place T1-01 into the save-safety review, then T1-02 after its map-reachability check. One engine builder/install/test window at a time; files listed below. Never share a bot without agreement; prefer disposable characters and disposable server/DB copies.
- Owner: tell the owner whether T1-01 is still present immediately. A live-data incident has NOT been observed here. The owner is needed for any gameplay/policy change or unavailable access; these proposals change no gameplay policy. Never broaden depot-sorting candidate C03 into a policy change without clarifying it.
- Estimated work: intake 30-60 min; T1-01 engine failure-injection/COMMIT fixtures and regressions 3-6 h; T1-02 graph sweep/disposable engine proof/regressions 1-3 h. Estimates, not measured timings.

Paste-ready kickoff:

```text
Continue LunarisOT as the existing Sol T1 steward, coordinating with engine chat N. Read deploy/reviews/sol/t1/ENGINE-N-HANDOFF.md in full and follow its handoff below the --- line, then SUMMARY.md and both FINDINGS.md entries. Sol worked only in its isolated T1 copy and changed no C++. Re-check every mapped fact on current main. T1-01 is a Critical source-proven save-acknowledgement gap; T1-02 is a source-proven nonterminating teleport guard with shipped-map reachability unverified. Validate each proposal independently, prove old/new behavior in disposable engine/database fixtures, review adversarially before integration, and follow CLAUDE.md coordination, records and engine install rules. Do not treat PHP graph/transaction models as compiled engine tests. Preserve Sol's history and IDs; one finding per house fix commit. Quality over speed.
```

---

## Start and ownership

Follow your original SOL-STEWARD-CHAT-PROMPT.md / ENGINE-CHAT-N-PROMPT.md and current CLAUDE.md: session title, owner's to-dos, ListAgents, board row, affected-chat messages, decisions and lessons. The isolated Sol workspace has no server or database, and its ref sources are a snapshot. Do not infer the live state from them.

Read SUMMARY.md, both full FINDINGS entries and LOG.md before taking a verdict. Preserve those artifacts word for word when copying to main; verdict/correction text belongs in the steward's separate verdicts record. Never overwrite another chat's source or record lines. T1 creates no new engine diffs; all such work belongs to engine N.

## T1-01: acknowledge pending save components only after COMMIT

Compare current implementations of:

- src/io/iologindata.cpp: outer save transaction, final savePlayerKV, successful-commit branch;
- src/io/functions/iologindata_save_player.cpp: savePlayerStorage and its acknowledgement;
- src/creatures/players/components/player_storage.cpp/.hpp: delta/clearDirty and locking assumptions;
- src/creatures/players/components/player_forge_history.cpp/.hpp: pending insert/delete queues.

Sol proposes four source changes in patches/T1-01.diff. Numeric storage and history clear their pending work before COMMIT; later failure rolls SQL back without restoring that work. On retry the full inventory persists while the ordinary storage delta is omitted. Defer acknowledgement to outer success, for online-loaded components only. Independently check callback boundaries, PlayerLock, parallel saves and the existing toggleSaveAsync guarantee before accepting the proposal; do not assume a source model proves those guarantees.

Run the exact FINDINGS recipe on old and proposed engines: final non-wheel KV failure after storage SQL, same-player retry without re-setting the numeric keys, explicit pre-success COMMIT failure, and history failure/retry. Read SQL and relog results; Lua player:save's boolean is insufficient. A process kill does not establish an in-memory retry gap. Test earlier failure, empty deltas, a deletion, 0/INT32_MAX, offline save, two players and normal repeated saves. Use a throwaway DB/server/character; preserve expected injected-error evidence and reject unrelated new errors.

Sol's source check is deploy/tests/sol_t1_storage_commit.php <source-root-containing-src>. It reports base FAIL (21/12) and proposal PASS (21/0); it executes a source-checked model, not C++. Register it in the offline tools runner with a staged-source argument, separately from the engine fixture.

## T1-02: a downstream teleport cycle must terminate in the guard

Compare current src/game/movement/teleport.cpp and its Tile::postAddNotification caller. For A->B->C->B, the old unqualified recursive call retains A as `this`, so neither following destination equals A and the guard repeats forever before movement. Sol proposes a local iterative visited set in patches/T1-02.diff; this also removes stack growth from the guard itself, not from later movement callbacks.

First sweep the real map plus all live dynamic portal assignments for a path entering a cycle that excludes its entrance. Sol's copy has no map; a production exploit or live crash was NOT established. If absent, label operational urgency as hardening, while retaining the conditional algorithmic proof. The existing m27 send-back chain limitation is a different finding.

Use a disposable child engine with a tiny map/DB to demonstrate the old nontermination/crash and new rejection, preserving its log/dump. Never put the crafted cycle on a shared server. Cover item and creature entry, suffix cycle, suffix self-cycle, self/origin cycles, missing destination, normal terminal, unrelated cycle and long-chain guard behavior. Follow FINDINGS for exact setup/expectations.

Sol's source check is deploy/tests/sol_t1_teleport_cycle.php <teleport.cpp>, base FAIL (8/2), proposal PASS (8/0). It is a graph trace of the recognized control flow. Register it in tools-suite.ps1 with an explicit build-stage file; register the disposable-process runtime test in engine-suite.ps1.

## Review, regressions and records

For each accepted finding, reproduce the base failure first, create the smallest new engine-N diff against today's patch chain, build on Windows and Linux, and get an independent adversarial reviewer with CLAUDE section 3 and the complete call chain/diff. Use engine-suite, systems-suite, paying/rewarding quest groups and relevant em14/em15/em27 movement regressions as appropriate; inspect logs, query counts and bot/character cleanup. Announce every shared-server install/restart and retain a rollback executable.

A house integration commit carries `(Sol T1-01)` or `(Sol T1-02)`, its own real engine test, runner registration and PATCHES/tracker rows. Add the draft lesson classes only with verified prevention; assign record numbers immediately before staging and run records-check before/after. Mark nothing fixed from the PHP model alone. Record rejected/adjusted proposals with evidence in the steward verdicts.

At the end: board Finished, accurate records, verdicts to the owner, model/effort/paste-ready next prompts. A further outside review uses a fresh isolated copy from current main, numbering from T1-03 after steward replies; it must not re-audit stale ref source or duplicate known engine-N work.
