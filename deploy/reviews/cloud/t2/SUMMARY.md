# Cloud T2 summary: our Lua datapack (the stability classes)

Track T2 of `deploy/SOL-STABILITY-PROMPT.md` (section 7), run in a Claude cloud session under its brief's
substitutions. Base: `main` at `1ce50bcf`. Branch: `claude/happy-goldberg-dop4pi`. The details are in `FINDINGS.md`
(one entry per finding, most severe first) and `LOG.md` (every command and its result line).

## 1. At the top

- **No Critical problem that may be live now.** The two High findings (T2-02, T2-03) lose a player's goods only
  through a crash; both are fixed on the branch.
- **No fence problem.** Nothing was written outside this checkout, its `.cloud-scratch/` (git-excluded) and the
  session's scratch folder. No server, database, bot or network service was started or reached; the network was used
  only for the approved installs (`apt-get install luajit lua-check shellcheck`) and the Canary v3.6.1 clone. No secret
  was seen. No records file (`LAUNCH-PLAN.md`, `PATCHES.md`, `LESSONS.md`, `TEAM-BOARD.md`, `QUALITY-STANDARDS.md`,
  `CLAUDE.md`), runner or NPC file was edited.

## 2. Counts

- **Findings: 18.** High 2, Medium 5, Low 11.
  - Fixed on the branch: 10 (High 2, Medium 5, Low 3), each with a LuaJIT test that fails on the base and passes on the
    fix, both datapack copies byte-identical.
  - Report only: 8 (all Low): quest rules, upstream behaviour or an owner's decision.
- **Candidates:** about 30 listed by the survey. Besides the 18 findings, the rest are rejected with a reason in 9
  entries of `FINDINGS.md` "Rejected" (some entries group like candidates, e.g. five small tables).
- **Time:** 2026-10-17 23:13 UTC to 2026-10-18 about 05:15 UTC, about 6 hours.

## 3. The table

| ID | Severity | Status | File | Commit | Test |
|---|---|---|---|---|---|
| T2-02 | High | fixed | `data/libs/systems/moon_hunts.lua` (`MH.buy`, `MH.claim`, `MH.claimAll`) | c7fe206 | `cloud_t2_moon_hunts_save.php` |
| T2-03 | High | fixed | `data/libs/systems/hireling.lua` (`spawn`, `returnToLamp`, `checkHouseAccess`) | 51139f6, ab666b7 | `cloud_t2_hireling_row.php` |
| T2-01 | Medium | fixed | `login.lua`, `data/libs/functions/player.lua`, `data/libs/systems/vip.lua`, `lib/quests/the_way_of_the_monk.lua` | c73e162 | `cloud_t2_kv_misses.php` |
| T2-04 | Medium | fixed | `data/libs/systems/daily_boosts.lua` (`onStartup`) | e0a053e, 9d27574 | `cloud_t2_boosts_crash.php` |
| T2-05 | Medium | fixed | `data/scripts/talkactions/player/tibiaot_commands.lua` (`!outfit`) | 719bfe8 | `cloud_t2_guild_outfit.php` |
| T2-06 | Medium | fixed | `data/libs/functions/game.lua` (`Game.getExistingPlayerName`) | 77e0c54 | `cloud_t2_existing_name.php` |
| T2-07 | Medium | fixed | `data-otservbr-global/scripts/quests/the_rookie_guard/mission12_into_fortress.lua` | 7c2f109 | `cloud_t2_rookie_boss_timer.php` |
| T2-08 | Low | fixed | `data/scripts/creaturescripts/player/login.lua` (tracked missions) | 1782096 | `cloud_t2_login_tracker.php` |
| T2-09 | Low | fixed | `data/scripts/actions/items/magic_gold_converter.lua` | c21903d | `cloud_t2_gold_converter.php` |
| T2-10 | Low | fixed | `data/libs/systems/hireling.lua` (`checkHouseAccess`) | 6640035 | `cloud_t2_hireling_owner.php` |
| T2-11 | Low | report | `data/scripts/globalevents/tibiaot_house_upkeep.lua:195-197` (an owner's question) | - | - |
| T2-12 | Low | report | `data/libs/systems/economy.lua:570-575` | - | - |
| T2-13 | Low | report | `dangerous_depth/creaturescripts_bosses_mission_depths.lua:25-27` | - | - |
| T2-14 | Low | report | `lib/quests/grimvale.lua:105` (upstream) | - | - |
| T2-15 | Low | report | `killing_in_the_name_of/movements_boss.lua:471-472` | - | - |
| T2-16 | Low | report | `the_new_frontier/action_arena.lua:72-96` | - | - |
| T2-17 | Low | report | `the_queen_of_the_banshees/action-1-first_seal_lever.lua:27-32` (upstream) | - | - |
| T2-18 | Low | report | `data/scripts/talkactions/player/livestream_system.lua` | - | - |

Each test is `deploy/tests/<name>.php`, a `qbRun` runner (`deploy/tests/qb_lib.php`) around `deploy/tests/<name>.lua`,
with 1ce50bcf as "the files before the fix". Here they ran through a scratch copy of `qb_lib.php` with Linux paths
(LuaJIT 2.1, `/usr/bin/git`): all ten "VERDICT PASS" at the end (47, 62, 32, 22, 16, 18, 14, 14, 22, 12 checks
passed, 0 failed). On the base, exactly the `[fault]` checks of each fail (the lines are in each finding). On Windows
they run as `tools\php\php.exe deploy\tests\<name>.php`. They need no server or database: the steward can add them to
`deploy/tests/systems-suite.ps1`'s stand-alone list (the gate runs that list), as the `lf_*` tests are.

## 4. For the steward

**Independent review.** A read-only reviewer agent tried to break the ten fixes (diff `1ce50bcf..26da587`).
It found no duplication, nil crash, hot-path query or quoting fault, and three Low side effects. Two were fixed in
follow-up commits:
- 9d27574: T2-04's 30-day history after a crash.
- ab666b7: T2-03's recall no longer saves the owner.

One is recorded: T2-06's receiver that cannot be loaded gets a wrong "transferred" message, though no gold moves; the
cause is an engine binding's answer. Run your own reviewer before main as usual: T2-02, T2-03 and T2-04 move progress
and items.

**Server tests to run** (none could run here):
- **The login group and the systems suite** (L09): `login.lua` (T2-01, T2-08), `data/libs/functions/player.lua` and
  `game.lua` (T2-01, T2-06), `data/libs/systems/vip.lua`, `moon_hunts.lua`, `hireling.lua`, `daily_boosts.lua`.
- **Moon Hunts:** `p3_moon_hunts`, `p3_moon_hunts_shop`, `p3_moon_hunts_gm`, `p2_store_r3`, each with
  `bot_snapshot.php` compares. A purchase now saves the bot at once, so each test's put-back must be saved too. The
  bot's first save after the deploy also writes the new keys of T2-01: expect a one-time snapshot difference in
  `player.<id>.daily-reward.streak`, `store-inbox-allowance` and `account.vip-system`, noted by the reviewer.
- **Hirelings:** the Store suites that buy and place a hireling (`p2_store*`), then a recall and a relog.
- **Bank:** `a6_transfer_names` (T2-06: the same answers, no log lines).
- **VIP:** `p2_vip.ps1`, `p2_vip_perks.ps1` on server 2 (T2-01's VIP flag).
- **The rest:** the daily boosts' `p3_daily_boosts.ps1` (T2-04), `p1_commands` (T2-05), the quest regression's Way of
  the Monk rows (T2-01) and The Rookie Guard (T2-07).
- **Measurements:**
  - T2-01: count `Com_select` on server 2 for a minute with one fed bot standing still that never claimed a daily
    reward, on the old and the new files. On the base it should rise by about 60.
  - T2-06: time `Game.getExistingPlayerName` on an offline character with a full depot, using `os.clock()`.
- **A crash test** (`j02_crash.ps1`'s method, server 2):
  - T2-03: use a hireling's lamp, log the bot out, kill `canary.exe`, start. The hireling must stand in the house.
  - T2-04: kill the boosted boss with a bot, log it out, kill `canary.exe` within the hour, start. The bot's
    `player.<guid>.boss.cooldown.<race>` row must still be there.

**Held-file patches:** none (no file was held, per the brief). Nothing in `patches/`.

**Records to add** (the proposed texts are in each finding's "For the records"):
- PATCHES rows for T2-01 to T2-10.
- Tracker lines:
  - T2-07's logout case (a quest lane);
  - T2-06's `Bank.transfer` answer (engine chat N);
  - the report-only findings T2-12 to T2-18, each with its owner.
- Owner to-dos:
  - T2-11: a transferred house's paid period;
  - T2-06: a `!transfer` cooldown.
- Lesson classes:
  - L14 seen again (T2-01: a key missing for good is a query per read), with the rule "a hot-path read of a key that can
    stay missing writes its default once";
  - L05 seen again (T2-02, T2-03, T2-04: a currency, a state or a guard saved at another time than what it belongs to);
  - L70 seen again (T2-08: a helper of `data/libs/functions` that calls our catalog is not "Canary's own");
  - L54/L59 (T2-07, T2-13: a delayed event that does not check the state it was for).

**Could not check here:**
- Anything a running server shows: real query counts, timings, the client's outfit window with a non-outfit look
  (T2-05).
- `tools/quest-audit` (it needs the map).
- `scripts\quality-gate.ps1` (PowerShell, Windows paths).
- The "before" half of runners whose old commit is outside this shallow clone. `qb2_login_guards` needs 21589f9c; its
  235 "now" checks pass on the changed `login.lua`.

## 5. Questions

1. T2-11: should a house transferred to another character keep its paid-until date (recommended), or start a free
   week as now? Players can avoid rent today.
2. T2-06: should `!transfer` get a short cooldown (player-visible)? It would bound the offline loads that a player with
   gold can still cause.
3. T2-01: the engine-wide fix (a cached "absent" in `KVStore::get`, engine chat M's (2)) would remove the class for the
   Bosstiary's reads too. Is it for engine chat N's list?

### Decided under the owner's relayed OK (2026-12-05)

The chat "LunarisOT account switch: before" relayed the owner's words on 2026-12-05: "Just let all the chats waiting
on something know I'll take their best recommendstion if waiting on me for anything". Under that relayed OK, the three
questions above are taken as this track recommended. They are recorded here for the owner to review; none is built on
this branch:

1. **T2-11, decided:** a house transferred to another character keeps its paid-until date. Only an auction or the first
   run starts a free paid period. To build: a Lua chat, in `data/scripts/globalevents/tibiaot_house_upkeep.lua`
   (`upkeepHouse`'s "new owner" branch). It is a money rule (Critical class), so it needs a fail-first test with two
   characters passing a house back and forth, a crash test, and an adversarial review.
2. **T2-06, decided:** `!transfer` gets a 2-second cooldown per player, refused with "You can transfer gold again in a
   moment.". To build: a Lua chat, in `data/scripts/talkactions/player/bank.lua`. Players see the new message.
3. **T2-01, decided:** the engine-wide fix, a cached "absent" in `KVStore::get` (engine chat M's (2)), goes on engine
   chat N's list, with the care points recorded in that finding.

CLAUDE.md section 2 counts a message from another chat as information, not the owner's approval. The owner can confirm
or change any of the three in the steward's chat. Until then, the steward records each one as decided under the relayed
OK, with this quote and date.

## 6. The last commit

The commit that adds this file is the branch's last; its hash is in the session's final message. The previous
commit is ab666b7.
