# Cloud T2 log: our Lua datapack (the stability classes)

- Track: T2 of `deploy/SOL-STABILITY-PROMPT.md` (section 7), run in a Claude cloud session with the substitutions of
  its brief (folder = this checkout, scratch = `.cloud-scratch/`, files under `deploy/reviews/cloud/t2/`).
- Base: `main` as cloned, `1ce50bcf` (`1ce50bc docs(records): chat G's finding (1) fixed by the Lua fixes chat (285afb03)`).
  Branch: `claude/happy-goldberg-dop4pi`.
- Started: 2026-10-17 23:13 UTC.

## Phases

- 23:13 setup: `.cloud-scratch/` added to `.git/info/exclude`. `apt-get install luajit lua-check shellcheck`: exit 0
  (LuaJIT 2.1.0+git20231223, luacheck, shellcheck). PHP 8 was present.
- 23:15 Canary: `git clone --depth 1 --branch v3.6.1` into `.cloud-scratch/canary-ours` (fe0f932), then
  `git apply` of the 118 `deploy/canary/fixes/*.diff` in name order: 118 applied, 0 refused.
- 23:16-23:40 read: `CLAUDE.md`; the T2 brief; `QUALITY-STANDARDS.md` 1-3; `LESSONS.md` index; the tracker rows
  "Findings (quality review 2026-10-06)", "(the quality backlog chat, 2026-10-15)", "(the second quality backlog
  chat, 2026-10-15)", "(the Lua fixes chat, 2026-10-16)"; `LUA-FIXES-2-CHAT-PROMPT.md` (its parts B and C are known
  items, not reported again).
- Scope note: `phase_regalia.lua` and everything of the Phase Regalia (D93), the Almanac and our custom quests,
  creatures and bosses (D102), NPC files and the NPC library are out of scope. Moon Hunts (D27, our task system) and
  the Hall of Fame are in scope.
- 23:45 both copies: every one of the 2,647 files in `deploy/server-overrides/` has a byte-identical `server/` twin
  (`cmp`): 0 problems.
- 23:46 test harness: `deploy/tests/qb_lib.php` has Windows paths, so a scratch copy `.cloud-scratch/qb_lib.php` with
  `/usr/bin/luajit`, `/usr/bin/git` and the repo root; the runners themselves untouched. `lf_trade_log` through it:
  "26 passed, 0 failed / VERDICT PASS"; `lf_remove_money_bank`: "34 passed, 0 failed / VERDICT PASS".
- 23:47 luacheck baseline (the brief's flags, `--no-config ... --ignore 4 211 212 213 311 542`) over
  `deploy/server-overrides`: exit 1, 6 warnings, the known six (`cobra.lua:70`, `register_actions.lua:1182`,
  `actions_fire_bug.lua:124`, `actions_oldLock.lua:29`, `creaturescripts_Izcandar.lua:66`, `:69`; the line numbers
  of two have moved since the brief was written).
- 23:48 storage check (`php tools/storage-check.php "server/...storages.lua;server/...global_storage.lua"
  server/data-otservbr-global server/data`): "known storage paths: 2783", "missing references: 0".
- 23:30 survey: four read-only helper agents, one per file group (global events and their libraries;
  creature scripts, event callbacks and `data/events`; the money libraries and the Store; marked upstream lines,
  spells, talkactions, actions, movements), each told to list candidates with lines and evidence. Every candidate
  they list is checked again by hand before it becomes a finding.
- 00:20 surveys back (five helpers): about 30 candidates, listed in `FINDINGS.md`. One I checked first and rejected
  (`MH.load`'s failed read: see "Rejected").
- 00:25-00:50 T2-01 (keys left missing in the key-value store, read on hot paths): checked in
  `.cloud-scratch/canary-ours/src/kv/kv.cpp:190-236`, `kv_sql.cpp:21-24`, `condition.cpp:1484`, `combat.cpp:750`,
  `protocolgame.cpp:7169`, `player_title.cpp:339`. Fixed in `login.lua`, `data/libs/functions/player.lua`,
  `data/libs/systems/vip.lua`, `the_way_of_the_monk.lua` (both copies). Test `deploy/tests/cloud_t2_kv_misses.lua`:
  on the base (copies of `git show 1ce50bcf:server/<file>`) exactly the four `[fault]` checks fail; on the fix 20 PASS,
  0 FAIL. Its runner `cloud_t2_kv_misses.php` through the scratch `qb_lib.php`: "47 passed, 0 failed / VERDICT PASS".
  `luajit -bl` on the four files: exit 0. luacheck (the brief's flags) on the four overrides and the test: exit 0, no
  warning. `cmp` of each override against its `server/` twin: identical.
- 00:55-01:10 T2-02 (Moon Hunts' Marks and goods split across a crash): checked `save_manager.cpp:118-180`
  (`toggleSaveAsync` false: a synchronous save), `player_functions.cpp:3643` (`player:save`), the Store's fix in
  `parsers.lua:406-414`. Test `cloud_t2_moon_hunts_save.lua`: base, exactly the seven `[fault]` checks fail; fix, 29 PASS.
  Runner: "62 passed, 0 failed / VERDICT PASS". `luajit -bl`: ok; luacheck: exit 0; the two copies identical.
- 01:15-01:35 T2-03 (the hireling's row written only at a clean shutdown): checked the writers of `player_hirelings`
  (`rg` over the datapack: `Hireling:save` from `SaveHirelings`, `PersistHireling`, `saveHirelingChange`), Canary's
  `hireling_lamp.lua` and `hireling_save.lua`, `luaPlayerCreate` (a guid works). Test `cloud_t2_hireling_row.lua`:
  base, exactly the four `[fault]` checks fail; fix, 12 PASS. Runner: "28 passed, 0 failed / VERDICT PASS".
  `luajit -bl`: ok; luacheck: exit 0; the two copies identical.
- 01:40-02:00 T2-04 (the boosted boss's cooldown reset guarded by a global key): checked `kv.cpp` owners
  (`ownerOf`: only `player.`/`account.` keys are saved with a player), `kv_sql.cpp:72` (timestamps), Canary's
  `global_storage` schema. Test `cloud_t2_boosts_crash.lua`: base, exactly the two `[fault]` checks fail; fix, 8 PASS.
  Runner: "20 passed, 0 failed / VERDICT PASS". The existing `p3_daily_boosts_rules.php` (a scratch copy with Linux
  paths): "23 passed, 0 failed". `luajit -bl`: ok; luacheck: exit 0; the two copies identical.
- 02:05-02:25 T2-05 (`!outfit` saved a disguise): checked `creature_functions.cpp:717-818` (getOutfit, setOutfit,
  hasCondition), `condition.cpp:2711`, `player.cpp:6732` (`canWear`). Test `cloud_t2_guild_outfit.lua`: base, exactly
  the two `[fault]` checks fail; fix, 6 PASS. Runner: "16 passed, 0 failed / VERDICT PASS". `luajit -bl`: ok;
  luacheck: exit 0; the two copies identical. Sweep of `getOutfit()` then `setOutfit` in our files: 4 other places, fine.
- 02:30-02:45 T2-06 (`Game.getExistingPlayerName` loaded the whole offline character): checked
  `game_functions.cpp:840`, `game.cpp:1279-1302`, `iologindata.cpp:86-200`. Test `cloud_t2_existing_name.lua`: base,
  only the `[fault]` check fails; fix, 7 PASS. Runner: "18 passed, 0 failed / VERDICT PASS". `luajit -bl`: ok;
  luacheck: exit 0; the two copies identical.
- 02:50-03:05 T2-07 (the Kraknaknork timer): diffed the file against upstream (`.cloud-scratch/canary-ours`): the
  room's code is upstream's. Test `cloud_t2_rookie_boss_timer.lua`: base, only the `[fault]` check fails; fix, 5 PASS.
  Runner: "14 passed, 0 failed / VERDICT PASS". `luajit -bl`: ok; luacheck: exit 0; the two copies identical.
- 03:10-03:30 T2-08 (the tracked missions loaded outside the login's pcall): read `quests.lua:226-410, 820-840,
  1150-1170` and the 14 catalog description functions (no live trigger). Test `cloud_t2_login_tracker.lua`: base,
  exactly the two `[fault]` checks fail. Runner: "14 passed, 0 failed / VERDICT PASS". The existing
  `qb2_login_guards.php` (scratch copy): its 235 "now" checks pass; its "before" half fails only because 21589f9c is
  not in this clone (`git rev-parse --is-shallow-repository`: true). `cloud_t2_kv_misses` still "VERDICT PASS".
  `luajit -bl`: ok; luacheck: exit 0; the two copies identical. Rejected: `rescueLogin`'s town (see "Rejected").
- 03:35-03:50 T2-09 (the gold converter's loops): diffed against upstream (the loop is upstream's, the backpack walk
  ours). Test `cloud_t2_gold_converter.lua`: base, exactly the two `[fault]` checks fail ("8 loops", "80"); fix, 10 PASS.
  Runner: "22 passed, 0 failed / VERDICT PASS". `luajit -bl`: ok; luacheck: exit 0; the two copies identical.
  Corrected T2-06's and T2-08's runner counts in FINDINGS.md and LOG.md (18 and 14, as run).
- 03:55-04:10 T2-10 (`checkHouseAccess`'s unchecked owner): `game_functions.cpp:816`, `iologindata_load_player.cpp:129-151`.
  Test `cloud_t2_hireling_owner.lua`: base, exactly the two `[fault]` checks fail. Runner: "12 passed, 0 failed /
  VERDICT PASS"; T2-03's runner on the same file still "28 passed, 0 failed". `luajit -bl`: ok; luacheck: exit 0; the
  two copies identical. Rejected: `HOF.sweep`, `refreshAccounts` (see "Rejected").
- 04:15-04:30 the last candidates: re-read the lines of each (`grimvale.lua:98-107`, the Dangerous Depths boss event,
  KITN `movements_boss.lua:464-474`, `action_arena.lua:70-80`, the banshee lever, `economy.lua:505-585`, the house
  upkeep's `:186-200`): T2-11 to T2-18 written as report-only findings (quest rules, upstream behaviour or an owner's
  decision), the rest rejected with a reason. The async writes of our files swept again (`rg db.asyncQuery`): each an
  insert, an additive upsert or a chained statement. An adversarial reviewer (a helper agent, read only) is reading the
  branch's diff.
- 04:35-05:05 the independent adversarial review (a helper agent, read only, of `git diff 1ce50bcf..HEAD`): T2-01,
  T2-02, T2-05, T2-07, T2-08, T2-09, T2-10 hold; three Low side effects. Acted on: T2-04's history (follow-up commit;
  the new check fails on e0a053e's file, passes now), T2-03's recall save taken out (follow-up commit; "the recall saves
  no player" fails on 51139f6's file, passes now); T2-06's unloadable receiver recorded (an engine binding's answer).
  `p3_daily_boosts_rules` still "23 passed, 0 failed"; the three runners "VERDICT PASS"; `luajit -bl`, luacheck (exit
  0) and the copies (identical) on both files.
- 05:10 hand-over: the real commit hashes in each finding's status; `SUMMARY.md` written. Final checks (the same as
  23:45-23:48): luacheck over `deploy/server-overrides`, the same 6 warnings; the storage check, "missing references:
  0"; the 2,647 overrides against `server/`, 0 differences; the ten runners, "VERDICT PASS".
