# Sol T1, round 1: the steward's verdicts

Written 2026-10-16 by the Sol steward chat for T1 ("LunarisOT Sol steward: T1 our engine diffs"), from Sol's branch
`sol/t1-20261016` in `C:\Users\svega\TibiaOT-sol-t1` (base e8868ec0, last commit 6ac8791a; Sol's answer word for word:
`t1-findings-r1.md`, `t1-summary-r1.md`, `t1-log-r1.md`, `t1-engine-n-handoff-r1.md`, `t1-patches/`).

**In short:** both findings are real. T1-01 is Critical (rare trigger) and its proposed fix needs one change before
it goes in; T1-02 is Low (hardening): no teleport chain in any of our maps reaches it. The independent review added
three Low findings (X-01, X-02 and the forge-history half of T1-01's fix, folded into T1-01). Track T1 changes no C++
(D65): every engine item goes to **engine chat N** (not started yet) through the tracker row "Findings (Sol T1,
2026-10-16)" in Phase 6 and a dated section of `deploy/ENGINE-CHAT-N-PROMPT.md`. Nothing was merged from Sol's branch
and no engine file changed.

## How it was checked

- **The fence:** `git log --stat e8868ec0..HEAD` in the workspace: three commits, eight new files, all under
  `deploy/reviews/sol/t1/` or `deploy/tests/sol_t1_*`; no remote; the base is an ancestor; no command from Sol's never
  list in its log or commits (only mentions of the runners it asks the steward to register); no secret. Sol's log says
  the Codex session was opened on the T3 folder and Sol asked for scoped approval to write in the T1 folder; the T3
  workspace is unchanged (its last commit f648043f, clean, no file written after 13:20).
- **Today's code:** main has moved since Sol's base, but no commit touches `deploy/canary/` or `server/src`. The steward
  built its own copy of today's engine source (`server/src`, `tests`, `cmake` with the 118 diffs applied in name order,
  as `build-canary.ps1` does) and compared it to Sol's `ref\canary-ours`: the five files of the two findings are
  byte for byte the same.
- **Sol's checks** (`t1-patches/sol_t1_storage_commit.php`, `sol_t1_teleport_cycle.php`), read before running (they
  only read the source files they are given) and run on today's source: `RESULT: FAIL (21 checks, 12 failures; ...)`
  and `RESULT: FAIL (8 graph traces, 2 failures; ...)`, as on Sol's base. They are checks of the source's shape plus a
  model, not engine tests: they fail on any other correct fix. They stay records in `t1-patches/`, not runner tests;
  the real tests are engine chat N's (failure injection on a throwaway database, a throwaway engine with a tiny map).
- **An independent adversarial review** (a reviewer subagent, read only, with `CLAUDE.md` section 3, both diffs and the
  patched source) settled the questions below; the steward checked each of its points in the source.

## The verdicts

| ID | Title | Sol | Ours | Verdict | Evidence | Action |
|---|---|---|---|---|---|---|
| T1-01 | A player's save forgets its storage changes (and forge history) before the commit | Critical | **Critical** (rare trigger: a database failure; no player can cause it) | **Confirmed**; the fix **Partly** (its history half needs an idempotent insert) | below | Tracker (1), engine chat N, first |
| T1-02 | The teleport loop check never returns for A->B->C->B | High | **Low** (hardening; a crash if ever reached) | **Confirmed** in the code; **not reachable** in our maps today | below | Tracker (2), engine chat N |
| X-01 | (the review) An item thrown on a teleport can recurse through a hole or ramp back to it | - | **Low** (hardening; a crash if ever reached) | Confirmed by reading | below | Tracker (3), engine chat N |
| X-02 | (the review) `players.onlinetime` counts the session again at every save | - | **Low** (nothing reads it) | Confirmed by reading | below | Tracker (4), engine chat N |
| C03 | (Sol's candidate) A depot already over its limit refuses a move between its own boxes | question | **Low** | Partly: true in the code; how a depot gets over its limit today is not shown | below | Tracker (5), engine chat N |
| Rejected (Sol's 7) | KV eviction (known (186)); `savePlayer`'s false callback (known (184) is the house one); account keys (known (186)); `removeItemCountById` (known, the wheel review's (8)); C04 stack merges; C05 nested transactions; the login map lookup | - | - | **Agreed** with each reason | Sol's "Rejected" section | none |

### T1-01: Confirmed, Critical (rare trigger)

- **The fault, on today's code:** `IOLoginDataSave::savePlayerStorage` (`src/io/functions/iologindata_save_player.cpp`
  851-873) writes the storage delta and then calls `storage.clearDirty()` (871) inside the player's save transaction
  (`IOLoginData::savePlayer`, `src/io/iologindata.cpp` 234-270). The next step, `savePlayerKV` (252, our j02), throws
  on any database error that is not a refused row (`KVSQL::writeBehindSavepoint`, `src/kv/kv_sql.cpp` 154-177: a lost
  connection, a deadlock, a full disk), and the commit can fail (`database.hpp` 270, `database.cpp` 227-240). Either
  rolls the storage SQL back, but `PlayerStorage::delta()` (`player_storage.cpp` 125-132) lists only the dirty keys, now
  empty: the next save that commits writes the items and not those storages. A reward kept with its quest flag back to
  "not done" can be taken again. Our m12 comment says "a save is tried again whole at the next one"
  (`database.cpp` 253-254): for storages and forge history it was not. `PlayerForgeHistory::save`
  (`player_forge_history.cpp` 92, 114) clears its queues the same way, before the Bosstiary, wheel, proficiency,
  storage and key steps (Low on its own: a list players read).
- **Rating:** Critical on `QUALITY-STANDARDS.md` section 1 (progress lost while items stay: a duplication of rewards).
  The trigger is rare: a database failure inside one save between the storage step and the commit, and the player
  staying online until a later save commits. During a server save of many players, one database outage hits some saves
  in that window.
- **The sweep (the review, checked):** nothing else in the save path acknowledges before the commit. Everything else is
  written whole from memory each save (stash, spells, kills, bestiary, items, depot, rewards, inbox, Bosstiary: delete
  and insert; prey and hunting tasks: upserts; the player row: absolute values but X-02); the wheel's `m_kvChanged`
  (`player_wheel.cpp` 2089) clears early but its keys stay in the key-value store's change list until `markSaved` after
  the commit.
- **Sol's fix, reviewed:**
  - storages acknowledged after the commit: **right**. Nothing changes storage between `delta()` and the commit (no
    save step calls `PlayerStorage::add`, the only place that fires storage events; saves are synchronous with
    `toggleSaveAsync = false`, our setting: `config.lua.dist` 355, not overridden in `deploy/config-settings.lua`).
    `isOffline()` gives the same answer at both points (the id is never reset to 0). The upsert is idempotent (the
    primary key and `ON DUPLICATE KEY UPDATE`), the deletion too.
  - forge history acknowledged after the commit: **needs a change (the review's P1, Critical class, checked):**
    `forge_history` has `UNIQUE KEY unique_player_done_at (player_id, done_at)` (`server/schema.sql` 327). When a
    commit's reply is lost but the commit happened, the kept rows are inserted again at every later save, error 1062 is
    not a recoverable error (`retryQuery`), `save()` returns false, the whole save rolls back: that player's every save
    fails until logout, and an item handed meanwhile to someone whose save commits exists twice after the relog. Today
    this cannot happen (the queue is cleared before the commit). The fix: make the history insert idempotent (an upsert
    on its columns, or `INSERT IGNORE`), with a test that saves the same queue twice.
  - a precondition to write into its PATCHES row: `toggleSaveAsync` stays false (with async saves a change made between
    `delta()` and the commit would be cleared unwritten; the review's P3, Low).
- **Proof still owed (engine chat N, not here):** Sol's recipe in `t1-findings-r1.md` (a trigger on a throwaway
  database makes the final key write fail with a non-row error; the same in-memory player saved again without touching
  its storages; the old build keeps the item and loses the flag, the new keeps both), plus the commit failure, the
  history's repeated queue (P1) and the controls Sol lists.

### T1-02: Confirmed in the code, Low (not reachable in our maps)

- **The fault:** `Teleport::checkInfinityLoop` (`src/game/movement/teleport.cpp` 51-64) recurses with the first
  teleport's `this` and compares each next destination to its position only, so A->B->C->B and A->B->B never return
  (a stack overflow or a hang of the game loop). Upstream code, beside our m27 change of `addThing` (L18: read what the
  function you change calls).
- **Reachability, checked by the steward:** the quest audit's map export of today (`logs\quality-gate-20261016-135039\
  quest-audit\map\teleports.tsv`): 2,766 teleports (2,341 live, 21 runtime, 404 on disabled custom maps); only 3 chains
  where a destination holds another teleport (32854,32737,10; 32858,32766,10; 32886,32772,9: each two steps, each ends),
  **no cycle**. Lua makes or moves teleports in 20 files (25 `setDestination` calls; not traced one by one), and a GM's
  `teleport_set_destination.lua` can point any teleport anywhere: a GM's mistake could build the cycle. Hence Low
  (hardening) with a crash as its consequence, not High.
- **Sol's fix, reviewed:** right. The only caller passes the tile's top teleport, so pointer identity gives the old
  answer in every case that ends or loops through the entrance (a teleport onto its own square, A->B->A, a missing
  tile, (0,0,0)) and true for the two that hung. The pointers are only compared, on one thread, with no Lua or map
  change during the walk. Optional (P5, Low): a small vector instead of an `unordered_set` allocated per entry.

### X-01: (the review's P2) an item can recurse through a floor change, Low

`checkInfinityLoop` follows `map.getTile(destPos)` only, but an item moved by `Teleport::addThing` (teleport.cpp 115,
`Game::internalMoveItem`) falls through holes and goes up ramps (`Tile::queryDestination`, `tile.cpp` 903-977). Teleport
A to a hole H, a teleport H' below H back to A: each check says false, and the item bounces until the stack overflows.
Creatures do not follow floor changes in `Map::moveCreature`; script teleports have `Game::internalTeleport`'s guard.
Not swept against the map (the export does not mark floor-change squares). Fix proposed by the review: a nesting depth
guard in `Teleport::addThing` (a thread-local counter; refuse and warn above about 32 hops), which covers holes, ramps
and scripts.

### X-02: (the review's P4) `onlinetime` counted again at every save, Low

`iologindata_save_player.cpp` 372-376 adds `now - lastLoginSaved` to `players.onlinetime` at every save, and
`lastLoginSaved` is set only at login (`protocolgame.cpp` 722, 774): a session saved n times is counted about n times.
Nothing in `website/`, the datapack or the login server reads `onlinetime` today (searched). Upstream code. Fix it before
anything reads it, or record it.

### C03: a depot over its limit refuses a move between its own boxes, Low (question)

`DepotChest::queryAdd` (`depotchest.cpp` 81-86): a move between the depot's own boxes adds 0, but `stored + 0 > limit`
still refuses when the depot is already over. How a depot gets over its limit today is not shown (the inbox and the
Market deliver to the inbox; depots counted wrongly before i05, 2026-10-06). Engine chat N decides with i05's rule ("what
is stored stays, nothing new enters"); a change of what players may do is the owner's.

## What came to main

- Sol's answer word for word and its two patches and two checks (`t1-patches/`): this records commit.
- No engine change, no test registered (Sol's checks are source-shape checks; the real tests are engine chat N's).
- The tracker row "Findings (Sol T1, 2026-10-16)" (Phase 6), a dated section in `deploy/ENGINE-CHAT-N-PROMPT.md`,
  lesson L92 (T1-01's class) and an L18 "seen again" (T1-02), a rule in `QUALITY-STANDARDS.md` 2.6, the README's row,
  the session-log row.

## For a round 2 (optional)

Sol's pass was focused (two findings in about 17 minutes of its own log); it says it is not a review of all 118 diffs.
A round 2 is worth it after engine chat N has taken T1-01 (a fresh workspace from that main), aimed at what this round
did not cover: the logins and sessions (`f01`-`f06`, `g05`, `m16`, `m24`), the values from client packets (`e03`,
`e05`, `e13`, `e14`), the Forge's take-and-give paths (`e09`, `e15`) and the `00-upstream-*` diffs.
