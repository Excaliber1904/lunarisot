# Cloud T2, round 1: the steward's verdicts

A Claude cloud session worked on track T2 (our Lua datapack, the stability classes) of `deploy/SOL-STABILITY-PROMPT.md`
on the private GitHub copy, branch `claude/happy-goldberg-dop4pi`, from main at 1ce50bcf, on 2026-10-17/18 (23:13 to
about 05:15 UTC by its log). Its answer, word for word: `t2-findings-r1.md`, `t2-summary-r1.md`, `t2-log-r1.md`. Its
commits: 15d3fed4 and 26da587b (log and findings), c73e1629 (T2-01), c7fe206b (T2-02), 51139f6e and ab666b77 (T2-03),
e0a053eb and 9d27574e (T2-04), 719bfe8d (T2-05), 77e0c543 (T2-06), 7c2f109d (T2-07), 1782096c (T2-08), c21903d7
(T2-09), 66400356 (T2-10), 2c166676 (the summary). Checked by the cloud steward for T2 ("LunarisOT cloud steward: T2
(Lua datapack)") on 2026-10-20/21 against main from 19d378ce on: no file the branch changed had changed on main since
its base, so each fix was proven on today's file, which was the base's.

## The fence

Kept. The cloud setup chat fence-checked the branch first; checked again here: `git diff --name-only 1ce50bcf
2c166676` names only `deploy/reviews/cloud/t2/`, `deploy/tests/cloud_t2_*` and datapack files in both copies
(`deploy/server-overrides/`, `server/`); no binary (`--numstat`), no record, runner or NPC file; the base is an
ancestor. Its log names no command on the never list (searched: `run.ps1`, `-suite`, `ssh`, `scp`, `curl`,
`Invoke-WebRequest`, `mysql`, `mariadb`, `php -S`, `canary.exe`, `bot.php`, the main folder's path); its network use
was the installs its brief allowed (`apt-get install luajit lua-check shellcheck`) and the Canary v3.6.1 clone; no
secret-like string in its diff. Its tests ran through a scratch copy of `qb_lib.php` with Linux paths; the runners
themselves were untouched, and all ten run unchanged on Windows.

## The verdicts

Ratings on `deploy/QUALITY-STANDARDS.md` section 1, ours beside the cloud's. Every test was run on today's file first
(it must fail), then on the fix. The ten fixes are on main, each in its own commit with its test in
`deploy/tests/systems-suite.ps1`'s stand-alone list (the quality gate runs that list before every commit). The three
Critical-class fixes (T2-02, T2-03, T2-04) had two independent adversarial reviews each (one per fix, then one of the
steward's changes): both rounds found no duplication and no Critical, High or Medium fault in the cloud's fixes, but
real Medium and Low edges next to them, fixed before the commits or recorded.

| ID | Cloud | Ours | Verdict | Main commit | Test: on today's file / with the fix |
|---|---|---|---|---|---|
| T2-02 | High | **High** | **Confirmed; fixed wider** (two reviews) | da259c22 | `cloud_t2_moon_hunts_save`: 11 [fault] checks fail / 86 passed, 0 failed |
| T2-03 | High | **High** | **Confirmed; fixed wider** (two reviews) | 9e311ba5 | `cloud_t2_hireling_row`: 10 fail / 44 passed |
| T2-04 | Medium | **Medium** | **Confirmed; fixed wider** (two reviews) | 9a626b0e | `cloud_t2_boosts_crash`: 5 fail / 32 passed |
| T2-01 | Medium | **Medium** | **Confirmed** | a39093e9 | `cloud_t2_kv_misses`: 4 fail (60, 30, 10, 100 reads) / 20 checks pass (0, 1, 1, 0) |
| T2-05 | Medium | **Medium** | **Confirmed** | 73024c65 | `cloud_t2_guild_outfit`: 2 fail / 16 passed |
| T2-06 | Medium | **Medium** | **Confirmed** | bbbd3038 | `cloud_t2_existing_name`: 1 fails (25 full loads) / 18 passed |
| T2-07 | Medium | **Medium** | **Confirmed** | 743922c9 | `cloud_t2_rookie_boss_timer`: 1 fails / 14 passed |
| T2-08 | Low | **Low** | **Confirmed** | 92862c98 | `cloud_t2_login_tracker`: 2 fail / 14 passed |
| T2-09 | Low | **Low** | **Confirmed** | b64fd72c | `cloud_t2_gold_converter`: 2 fail (8 loops, 80 searches) / 22 passed |
| T2-10 | Low | **Low** | **Confirmed** | ff298cc3 | `cloud_t2_hireling_owner`: 2 fail / 12 passed |
| T2-11 | Low | **Low** | **Confirmed; the owner decided** (report only) | - | read: `tibiaot_house_upkeep.lua` 195-197 |
| T2-12 | Low | **Low** | **Confirmed** (report only) | - | read: `economy.lua` 512-526, 572-573 |
| T2-13 | Low | **Low** | **Confirmed** (report only) | - | read: `creaturescripts_bosses_mission_depths.lua` 25-27 |
| T2-14 | Low | **Low** | **Confirmed** (report only; upstream) | - | read: `grimvale.lua` 105, `teleportPlayer`'s parameters |
| T2-15 | Low | **Low** | **Confirmed** (report only; trigger unlikely) | - | read: `movements_boss.lua` 471-472 |
| T2-16 | Low | **Low** | **Confirmed** (report only) | - | read: `action_arena.lua` 72-78; `getStorageValue` is registered for Player only |
| T2-17 | Low | **Low** | **Confirmed** (report only; upstream) | - | read: `action-1-first_seal_lever.lua` 27, 32 |
| T2-18 | Low | **Low** | **Confirmed** (report only) | - | read: `livestream_system.lua` 118-140 |

Our ratings agree with the cloud's on all 18 (unlike the Astra and Sol rounds, nothing was inflated). Its rejected
candidates were spot-checked (the `HOF.sweep` cursor, `rescueLogin`'s town, the daily reward's grace key): agreed.

## Each finding

### T2-02 · Moon Hunts' Marks and goods split across a crash (Confirmed; High; da259c22)

- **True on today's code:** `MH.buy` wrote the Marks at once (`MH.savePlayer`, a synchronous upsert) while the mount,
  outfit, addon, wildcards or backpack waited in memory for the player's next save; `MH.claim` the same for its
  experience. The test's 7 cloud [fault] checks failed on today's file with the unsaved goods listed.
- **High, as engine chat M's (187) for the Store:** progress currency and what it bought lost for good, through a
  crash; nothing duplicated.
- **The cloud's fix** (`player:save()` after the last grant, as ed43cd55) holds: Canary's save is synchronous here
  (`toggleSaveAsync` false), one transaction for experience, mounts, outfits, prey cards, the Store inbox.
- **Review 1** (the cloud's fix): no duplication, no save a player can repeat at will. Found: (1) Medium, older: a
  Marks write the database refuses was never written again, and with the goods now saved at once the next login would
  bring the Marks back with the goods kept; (2) Low: a claim whose hunt reset the database refused could be claimed
  again after a crash in the next minute (now with its experience); (3) the Almanac's last reading writes 25 Marks
  before its stage (D102, not launched: recorded); (4) the test did not pin the order Marks-then-save; (5) `claimAll`
  saved once after its loop, so an error in a later claim's rank-up left the earlier ones unsaved; (6) `toggleSaveAsync`
  is not pinned in `config-settings.lua`.
- **Ours:** `MH.savePlayer` answers whether the database took the Marks; a refused write is kept (`marksUnsaved`),
  logged and written again by the next flush (the minute's tick, the logout); `MH.claim` saves on every call (the
  cloud's `noSave` taken out); the test checks the order (a mutation moving the save first fails all five purchases),
  claim all with two hunts, a refused Marks write.
- **Review 2** (our changes): holds. Found, fixed: the tick still dropped a state whose hunt reset was unwritten (the
  claim twice after a relog): now kept while `dirty` is not empty, with a test. Recorded: a purchase whose Marks write
  is refused still gives the goods (the retry covers it unless a crash comes within the minute; refusing it needs new
  player words).

### T2-03 · A hireling's row written only at a clean shutdown (Confirmed; High; 9e311ba5)

- **True on today's code:** the row (`active`, its square) was written only by `SaveHirelings`, the lamp with the
  owner's save; the five cloud [fault] checks failed on today's file (row 0 at 0,0,0; 2 lamps).
- **High:** a Store-bought hireling lost for good by a crash, or a lamp given again at every start.
- **The cloud's fix:** `Hireling:spawn` writes the row; the house check writes it after the owner's save; the recall
  writes nothing (its first version saved the owner at every recall, taken out by its own review).
- **Review 1:** (1) Medium: the shutdown runs `SaveHirelings` from its stop event **before** the players are kicked and
  saved (`Game::setGameState`, read in the engine), so after a recall a stop that died in between, or an owner's save
  that failed, still lost the hireling; (2) Low: after a crash a spare lamp can place a second NPC (upstream's
  `hireling_lamp.lua` does not refuse a lamp whose hireling stands): nothing of value, the lamp cannot be moved or
  traded; (3) Low: the house check ignored the owner's save answer.
- **Ours:** a recall marks the hireling (`lampUnsaved`); `SaveHirelings` saves an online owner first (once) and writes
  the row inactive only when that save worked; the house check changes nothing when the owner's save fails (logged).
- **Review 2:** holds. Found, fixed: at `/save` and `/reload` an online player's save is only scheduled and answers
  true, so the row is also written only with the lamp in the owner's inbox (`findHirelingLamp`), with a test. Recorded:
  the spare lamp (2). Its other point, that a refused row write "logs nothing", does not hold: Canary logs a refused
  query itself (`Database::retryQuery`: the query and the MySQL error).

### T2-04 · The boosted boss's daily reset ran again after a crash in its first hour (Confirmed; Medium; 9a626b0e)

- **True on today's code:** the reset's guard is a global key, which reaches the database only at `saveAll` (the
  hourly save); the cloud's two [fault] checks failed on today's file ("2 resets, 4 slot updates").
- **Medium:** boss loot twice for everyone who killed the boosted boss in that hour; needs a crash in it.
- **The cloud's fix:** the pair also in `global_storage` by SQL right after the reset, read when the key-value store has
  none; that path gives the 30-day history today's pair back (its own review's follow-up).
- **Review 1:** holds (a two-layer crash harness of eight sequences, two crashes in a row, a GM's second pair, a start
  after midnight). Found: (1) Low: a refused DELETE was recorded as done, now for good; (2) Low: `p3_daily_boosts.lua`
  left the row with its made-up day's pair; (5) older, recorded: `prepareStart`'s "kept" path can keep a pair a second
  day after a missed save.
- **Ours:** a refused cooldown reset is not recorded and the history waits for it (the next start does it); the test
  puts the row back.
- **Review 2:** holds. Found, fixed: a refused slot update after the cooldowns' reset made the next start reset again
  (deleting the kills since): now the day counts as done once the cooldowns are reset, and a slot left is logged.
- **Checked:** other code reads `global_storage` with an unquoted number (`WHERE key = 14110`, `daily_reward.lua`,
  `game.lua`): the new row makes those SELECTs warn "Truncated incorrect DOUBLE value"; no UPDATE or DELETE compares
  that way (the datapack, the website, the engine, the tests searched). Servers 1 and 2 have their own databases.

### T2-01 · Keys left missing in the key-value store, read on hot paths (Confirmed; Medium; a39093e9)

- **True:** `KVStore::get` (our engine stage, `src/kv/kv.cpp`) keeps only a value it found; the readers are where the
  cloud says (`condition.cpp` 1484 every second per fed player, `combat.cpp` 750, `protocolgame.cpp` 7169,
  `player_title.cpp` 339). Every Lua reader treats the written value as the missing key (`getStreakLevel() or 0`,
  `get(...) or false`, `tonumber(...) or 0`); the daily reward module treats a streak of 0 as none. The test on today's
  four files: 60, 30, 10 and 100 database reads; fixed 0, 1, 1, 0.
- **Not measured on a server** (the Com_select count): see "Server tests" below.
- **The owner (2026-10-20):** the engine-wide fix (a cached "absent" in `KVStore::get`, the Bosstiary's keys too) goes
  on engine chat N's list.

### T2-05 to T2-10 (Confirmed, as the cloud rated them)

- **T2-05** (73024c65): the engine's `getOutfit` pushes `getCurrentOutfit()` and `setOutfit` sets `defaultOutfit`
  (read in `creature_functions.cpp`); `hasOutfit` is `canWear`. The test failed on today's file (the demon's look 35,
  the item's 0).
- **T2-06** (bbbd3038): `Game.getNormalizedPlayerName` runs `getPlayerByName(name, true)`, a full
  `IOLoginData::loadPlayerByName` for an offline name (read). Its one behaviour change (the cloud's review: an
  unloadable receiver passes the name check, and `Bank.transfer`'s missing answer reads as "transferred", no gold moved)
  is recorded. **The owner (2026-10-20): a 2-second `!transfer` cooldown**, recorded for a later chat.
- **T2-07** (743922c9): read; the room's box is the entry's spectator box. The logout case recorded for a quest lane.
- **T2-08** (92862c98): read; the delayed load (`login.lua` 223) tries again. Lesson L70 seen again.
- **T2-09** (b64fd72c), **T2-10** (ff298cc3): read; the tests failed on today's file as the cloud wrote.

### T2-11 to T2-18 (report only)

- **T2-11:** true (`upkeepHouse`: any new owner starts a paid period). **The owner (2026-10-20): a transferred house
  keeps its paid-until date** (only an auction or a first run starts a paid period), recorded for a later chat.
- **T2-12 to T2-18:** each read against today's file and true as written; each in the tracker with its owner.

## Server tests

Server 2, 2026-10-21 08:49 to 10:02, on HEAD (`server\` held HEAD's datapack: the Lua fixes chat 2's work was only in
`deploy/server-overrides`), in a window announced to the Lua fixes chat 2 and the cloud steward for T4. Both servers
had stopped at 01:31:43 (the PC shut down); MariaDB was started again by the Lua fixes chat 2 at about 08:50, so the
first start at 08:49 failed for want of a database and loaded nothing.

- **The first start on HEAD** (08:59): the day's reset ran with T2-04's code and recorded `20261021|Terror
  Bird|Plagirath` in `global_storage`; no warning or error in the start's log.
- **`systems-suite.ps1 -WithRestarts`** (09:10-09:57, `logs\server2\systems-suite-20261021-091043`): VERDICT FAIL
  (13), none of them from the cloud T2 fixes:
  - the cloud T2 stand-alone tests: nine pass; `cloud_t2_kv_misses` fails only its check that both copies of
    `data/libs/functions/player.lua` match (the Lua fixes chat 2's uncommitted lines in the override; its other 46
    checks pass); the seven `lf_*` failures are the same copy checks;
  - in the fixes' areas, all pass: `p1_commands` 39/0 (T2-05's `!outfit`), `a6_transfer_names` 16/0 and
    `cmd2_bank_answers` 14/0 (T2-06), `p2_store_r3` 20/0 (the hirelings' house check in the server, T2-03) and
    `lf_store_save` 16/0, `p3_moon_hunts_gm` 10/0 (T2-02), `p2_vip` and the VIP checks of `p2_vip_perks` (T2-01's VIP
    flag), `p3_daily_boosts` 5 of 5 parts (T2-04, with `p3_daily_boosts.lua`'s new put-back), `rw_claim_crash` and
    `rw_grace_crash` (the login's daily reward, T2-01's streak), `p1_houses`, `p1_premium`, `p1_stamina`,
    `p1_blessings`, `p3_events_active`;
  - known, older: `p4_npc_screen_text` 10/15, `p4_helper_data` 32/1, `p4_wheel_data` 31/1 (R1's findings (10) and
    (11); the same counts in the suite of 2026-10-16 02:28); Bot Tester 4's premium days (R1's (9): a login's
    free-premium top-up);
  - **new, not from these fixes:** `p2_vip_perks` 19/1: Henricus quotes 30800 gold and takes 30801. Since 1f5d17e8
    (2026-10-16) `Player.removeMoneyBank` takes `math.ceil` of the amount, and `blessing.lua` 261 builds the price as
    5600 * 5 * 1.1 (30800.000000000004); the check passed on 2026-10-15. The Lua fixes chat 2 took it (the tracker
    row's (23)); lesson L09 seen again;
  - every error line in the Canary logs from 08:59 on is one the suite expects (`lf_store_save`'s refused save,
    `p2_store_r3`'s give-backs and lamp); the snapshot compare: Bot Testers 1-3 and 5-10 the same. T2-01's new keys
    (`account.vip-system`, `store-inbox-allowance`), which the cloud expected as one-time differences, show as
    `info` lines, not as differences.
- **`quest-regression.ps1 -Only login -Server 2`** (09:59): `first_login_order` 66/66, `p1_welcome` 28/28; Bot
  Tester 1 unchanged.
- **T2-04's crash test**, `cloud_t2_boosts_crash_server.ps1` (new, c77334b0, in the suite's scripts with
  `-WithRestarts`): on HEAD 6 passed, 0 failed (10:00); on 1ce50bcf's `daily_boosts.lua` (put into `server\` for 40
  seconds, then HEAD's back by its blob hash and server 2 restarted on it) it fails "the kill's cooldown stays" and
  "recorded its pair in `global_storage`" (10:01).
- **Not run** (recorded for the third quality backlog chat, the tracker row's (24)): a crash test of T2-03 with a
  hireling in a house (the lamp used, the owner logged out, a kill, a start) and the cloud's measurements (T2-01's
  `Com_select` count with a fed bot standing still, T2-06's `os.clock()` timing); `p3_moon_hunts` and
  `p3_moon_hunts_shop` stay held out of the suite until they put Bot Tester 1 back (R1's finding (5)).
- Server 2 handed back at 10:02, running HEAD with `/test`; server 1 not used.

## The cloud's questions, answered

1. T2-11: the owner chose "keep its paid-until" (2026-10-20).
2. T2-06: the owner chose a 2-second `!transfer` cooldown, "You can transfer gold again in a moment." (2026-10-20).
3. T2-01: the owner put the engine-wide "absent" cache on engine chat N's list (2026-10-20).
