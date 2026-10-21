# Prompt: the checks chat (the lessons' rules that become checks: the gate's and the quest audit's)

Written 2026-10-16 by the improvement loop chat (`deploy/IMPROVEMENT-LOOP-2026-10.md` part A.4, the ranked list "rules
that should become checks"). That chat built items 1, 2, 4, 8 (the offline tests and the orphans in the gate, the test
map and `-Suggest`, the Grep hook: be869d55) and gave item 3 to R2. This chat builds the rest that hold no other
chat's files. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high** effort. Static checks with seeded failing cases, in our own tools (the gate,
  the quest audit, `tools-suite.ps1` tests): careful pattern work and proofs, no engine, no money path.
- **Order:** it can start now, side by side with any chat that does not hold `tools/quality-gate/`,
  `tools/quest-audit/` or `deploy/tests/tools-suite.ps1` (read their board rows; R2 holds `systems-suite.ps1` and the
  bot tools, not these). Every gate change is made in a scratch copy and written back at its commit (L83).
- **Owner:** a few minutes at the start (the to-dos); a 🛑 only if a check would block a whole class of existing code
  (then its baseline lists today's cases, and you ask before turning it on).
- **Estimated work:** about 6-9 h, about 1 h a check.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE CHECKS CHAT. Read deploy/CHECKS-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the board and your row, the reading list). Then build the checks in its order, each in a scratch copy, each proven by a seeded case that fails and a copy of the check broken on purpose (the mutation check), each with a baseline of today's cases. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack with our overrides, our MyAAC website, our Go login server, the Lunaris Client (D104). This chat turns the
lessons' rules into checks the gate runs before every commit, because a check that blocks holds and a rule read at a
chat's start does not (`deploy/IMPROVEMENT-LOOP-2026-10.md` part A: of 86 lessons, the ones whose class became a gate
check have not come back; the ones that came back had a rule, a memory note or a by-hand runner).

**The rules:**

- `CLAUDE.md` first. No server, no bot, no client.
- **Every check:** what it scans; a seeded case that makes it fail first (in its test), then passes once removed; a mutation in
  `tools/quality-gate/mutation-check.php` (a copy of the check broken on purpose, which the test must catch); a
  baseline of today's cases (they only shrink), so it blocks only new ones; its line in the gate's header comment.
- **Shared tools in scratch copies** (L83): change `gate.php`, `lib.php`, the quest audit and their tests in a copy,
  run them through `QUALITY_GATE_DIR`, `QUALITY_GATE_ROOT`, `QG_MUTATION_SOURCE`, `QG_MUTATION_TEST`, and write them back
  only at the commit. Message the busy chats before that commit.
- **Free sources only;** every subagent's prompt says so, and "never print a secret, start no server".

## At the start

1. Title the session "LunarisOT checks chat". Read out the owner's to-dos (`tools\php\php.exe
   tools\improvement\records-view.php --owner-todo`).
2. `ListAgents`; `deploy/TEAM-BOARD.md`; your row (owns: `tools/quality-gate/`, `tools/quest-audit/checks.php`, their
   tests, the new tests in `tools-suite.ps1`; uses: no server). Message any chat that holds one of them.
3. Read: `CLAUDE.md`; `deploy/IMPROVEMENT-LOOP-2026-10.md` parts A.2-A.4; the lessons named below; `tools/quality-gate/
   gate.php`, `lib.php` (`qgLuaRules`), `mutation-check.php`; `deploy/tests/tools_quality_gate.php`;
   `tools/quest-audit/README.md`, `checks.php`, `deploy/tests/pa6_audit_checks.php`; memory `tibiaot-project-basics`
   (the gate's paragraph), `canary-engine-pitfalls` (the lessons' engine facts).
4. Check every fact below against today's code first: the list was written on 2026-10-16.

## The checks, in this order

1. **Byte hygiene on staged text files** (L11, L19): fail on line-ending churn (the staged diff much smaller with
   `--ignore-cr-at-eol`), a lost final newline, a control character in an added line (`\x00-\x08\x0b\x0c\x0e-\x1f`).
   Seeds: a CRLF file rewritten as LF, a lost final newline, a backspace, in a scratch repository.
2. **L16's rule over tests and the client:** `qgLuaRules` on the added lines of `deploy/tests/*.lua` and
   `deploy/ltc/client/**/*.lua` too, and the `cond and A or B` form whose middle can be false (`and MsgContains(...)
   or`). Seed: `x == nil and false or x` in a scratch test.
3. **No log overwritten at a start** (L13): a `tools-suite.ps1` test that scans tracked `.ps1` for a redirect to a fixed
   `*.log` name with no `Save-OldLog` in the same script, against today's baseline. Today's case to list (its fix is
   R2's): `deploy/tests/server2/setup-server2.ps1:126-127`.
4. **The quest audit's new pitfalls** (each with a seeded case in `pa6_audit_checks.php`, and today's cases in
   `tools/quest-audit/baseline.tsv`):
   - `pitfall-addmoney-no-bank` (L45): an `addMoney(` that does not credit the rest to the bank (22 calls today);
   - `pitfall-target-method` (L48): `target:` before `type(target) == "userdata"` in an Action handler;
   - `pitfall-timer-no-token` (L54): an `addEvent` that clears a room or teleports its players with no token;
   - `pitfall-topic-kept` (L40): an NPC's own `getTopic(...) == N` branch that acts and never resets the topic;
   - `pitfall-decay-not-started` (L60): a script that makes a decaying item and never calls `decay()`;
   - `pitfall-take-then-give` (L67): `removeItem` before an `addItem` whose failure gives the removed ones back;
   - `pitfall-login-unguarded`'s two gaps (L70, `checks.php:1308-1309`): methods our libs add to Canary's classes, and a
     global taken into a local;
   - `pitfall-damage-sign` (L32): every `onHealthChange` form, not only `function X.onHealthChange(`.
5. **The Go tests when a Go file is staged** (L03, L33, L34, L36): the gate turns `-Go` on by itself for staged files
   under `deploy/login-server-overrides/` or `tools/boss-sprites/` (about 21 s). Seed: `--go-module` with a failing
   scratch test and a staged Go file.
6. **"No source" lines name what was searched** (L82): an added line matching `no source (gives|says|records|shows)`
   with no "searched" or `Updates/` in its paragraph. Seed: the A1 comment "No source gives CipSoft's pause".

## At the end

- The gate `-All` on the last commit; `mutation-check.php` all caught; each lesson the check serves gets a dated line
  ("a check the gate runs since <commit>", `CLAUDE.md` section 6).
- The records: the session-log row; findings for what you leave; the board row to Finished.
- The next chats (`CLAUDE.md` section 2, D103): model, effort, a prompt file each.

## Added 2026-10-16 by the Lua fixes chat

Two checks proposed by lesson L93 and its fixes (each a proposal until it exists; QUALITY-STANDARDS 4.1):

- **Fixed-second day arithmetic:** a gate check over both datapacks and the overrides for `os.date` of `time - 24 * 60 *
  60`, `+ 86400` or `+ 24 * 60 * 60` meant as "tomorrow", and `time - seconds - 1`: each was an hour off on the two
  daylight-saving Sundays (finding (205): 1c7ffa96 fixed three; `lf_daily_clock` tests them).
- **Undefined globals in the datapack files that are not overrides:** the gate's luacheck reads the overrides only, so
  `JeanPierreMelee` and five other names Lua does not have (d105e494: every buff of the potions and Jean Pierre's dishes
  had sub-id 0) and the candy ball's `condition_i` stayed unseen until those files became overrides. A report-only pass
  of luacheck's undefined-global warning over all of `server\data` and `server\data-otservbr-global`, its baseline
  kept, would show the next one.

## Added 2026-10-21 by the cloud steward for T2

Three checks proposed by the cloud T2 round (`deploy/reviews/cloud/t2-verdicts-r1.md`; the tracker's Phase 6 row
"Findings (cloud T2, 2026-10-21)" (14)-(16)); each one a lesson's prevention that is only "proposed" until it blocks:

- **(14) L96: a value written by SQL beside a grant left in memory.** A function in `data/libs/systems` or
  `data/scripts` that writes a value table with `db.query` (`INSERT`/`UPDATE`; Moon Marks, a reset's guard) and gives
  something in memory (`addItem`, `addItemStoreInboxEx`, `addMount`, `addOutfit`, `addOutfitAddon`, `addExperience`,
  `addPreyCards`) with no `:save()` after it, or whose `db.query` answer is never read: a warning with file:line.
  Seen in Moon Hunts (da259c22), the hirelings (9e311ba5) and the boosted boss's reset (9a626b0e). Test it on their
  files before the fixes (1ce50bcf).
- **(15) L14 seen again: a hot-path read of a key that can stay missing.** Canary keeps no "missing" (`KVStore::get`), so
  each read of a key never set is a query. Flag a `kv():get`/`scoped(...):get` of a key read on a hot path (a global
  event's `onThink`, a `playerOnThink` callback, the keys the engine reads: `daily-reward.streak`,
  `monk-basic-atk-bonus`, ...) when no code path writes it before it is read (the cloud's Improvements 1). Test it on
  a39093e9's four files before the fix.
- **(16) L70 seen again: `pitfall-login-unguarded` and methods of ours.** The quest audit's check cannot see a method
  call on `player` whose method our files define (cloud T2-08: `player:loadTrackedMissions` builds text from our Quest
  Log catalog): count a method defined in `data/libs/functions` or `data/libs/systems` files we changed.
