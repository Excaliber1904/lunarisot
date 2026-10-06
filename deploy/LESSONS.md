# Lessons learned: what went wrong, why it got through, and what stops it now

The owner (2026-10-06): "We also need to take note of lessons learned and how to improve after issues are found
especially if we created them. We need a way to track them so we don't repeat the same issues." This is that register.
`CLAUDE.md` section 6 says when to add a lesson. `deploy/QUALITY-STANDARDS.md` holds the rules and tests that came from
the lessons.

What goes where:

- mistakes in how we built, tested, reviewed or shipped something go **here**;
- how Canary itself behaves goes in memory `canary-engine-pitfalls`;
- open work goes in the tracker `deploy/LAUNCH-PLAN.md`.

## How to use it

- **Before a task:** read the index below, and the lessons for your area.
- **After a problem:** add a lesson with the next free number. Use the template, and keep it short and concrete, with
  file:line and commits.
- **When a class comes back:** add a "Seen again" line with the date and the case. Then make the prevention stronger
  and say how.
- **How strong a prevention is**, strongest first:
  1. a check that blocks the mistake (a test in a runner, the quality gate, a luacheck rule);
  2. a rule in `CLAUDE.md` or `QUALITY-STANDARDS.md`;
  3. a memory note.

  Aim for the strongest one that's practical.
- **The review nights** (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md`) check recent commits against these classes and
  update the statuses.

Template:

```text
### Lnn: <the mistake in a few words> (<date>, <area>)
- What happened:
- Why it got through: (no test of that kind / a missing rule / a wrong idea of how something behaves / a process gap)
- Fixed: <commits, tests> (or: open, tracker row and item)
- Prevention: <the rule (CLAUDE.md section), the check, the memory note>
- Sweep: <what was searched for the same pattern, and what was found>
- Seen again: <date: case; what was strengthened>
```

## Index

| # | Date | Area | Lesson | Prevention | Status |
|---|---|---|---|---|---|
| L01 | 2026-10-06 | Lua, database | Async writes landed out of order (Moon Hunts totals, the economy snapshot) | Rule (CLAUDE.md 3); reverse-order stand-in test; memory | Moon Hunts fixed by C3; economy open |
| L02 | 2026-10-05 | Website | A page wrote a whole row back: old bank gold returned | Write only changed columns; row fingerprint; race test | Closed |
| L03 | 2026-10-05 | Website | Read, check, then write in separate steps: five races | Rule; conditional UPDATE or `GET_LOCK`; race tests | Closed |
| L04 | 2026-10-05 | Engine, money | Coins written as an absolute value read earlier | Relative SQL rule; h01 | Closed |
| L05 | 2026-10-05 | Lua, money | Rent paid in SQL, "paid until" in the hourly-saved store | Money and flags together (rule) | Open (house rent) |
| L06 | 2026-10-06 | Tests | Tests changed the shared server (globals, registrations, bots) | Hygiene rules; log check after tests; bot snapshot | Open (old tests) |
| L07 | 2026-10-05 | Tests, tooling | `Select-Object -First` killed a test's cleanup: bot left Super Admin | Rule; cleanup in shutdown functions | Closed |
| L08 | 2026-10-03 | Git | Commits swept in other chats' staged work and rows | `git-stage-rows.php`; index check before staging | Closed, seen 3 times |
| L09 | 2026-10-01 | NPC lib | A shared-lib change broke every long NPC answer; only a wide test caught it | Shared hot paths run the area's regression | Closed |
| L10 | 2026-10-05 | Diagnosis | A "bug" read from the code was wrong (config reload) | Prove a bug with a test before fixing it | Closed |
| L11 | 2026-10-02 | Tooling | Editing flattened mixed line endings: whole-file diff | Check `git diff --stat` | Closed |
| L12 | 2026-10-05 | Datapack | Datapack changes committed without their `server/` copies | Both copies in one commit; a gate check proposed | Closed; check proposed |
| L13 | 2026-10-06 | Ops | Start-up overwrote three logs: the outage's database side lost | Logs are kept (rule) | Open (start-all.ps1) |
| L14 | 2026-10-06 | Lua, performance | One query per online account every minute (VIP sync) | Hot-path rule; query-count tests | Open |
| L15 | 2026-09-30 | Tests, data | A test's made-up day pruned today's real rows | Prune from the real day (rule) | Closed |
| L16 | 2026-10-04 | Lua | `a and b() or c()` ran `c()` when `b()` returned false | Rule (a luacheck rule proposed 2026-10-06) | Closed; seen again 2026-10-06 (a test's setup; sweep: finding (55)) |
| L17 | 2026-10-06 | Logs | `[error]` lines on normal actions hide real errors | Rule: `[error]` only for real errors | Open |
| L18 | 2026-10-06 | Upstream code | Bugs in upstream files we override (guild war, reward chest, Store) | Read the whole function; fix in your path or record | Open |
| L19 | 2026-10-06 | Process | The same tool traps cost time in chat after chat | Memory notes; `git commit -F`; the traps listed in rules | Closed (keep adding) |
| L20 | 2026-10-06 | Quest research | TibiaWiki's "deprecated" (today's status) left a quest live at 15.11 out of the register | Check the removal update against 15.11; memory; correction in H1 | Closed (sweep: 2 others gone before 15.11, 1 with no date) |
| L21 | 2026-10-06 | Lua, game rules | A new bonus doubled one the datapack already gave (the streak's soul and stamina) | Search config, datapack and engine for the effect first; test the real start path; memory | Closed (cacb8341) |
| L22 | 2026-10-05 | Records | A records edit merged two tracker rows into one line | Read your own records diff; keep the next row's `\n| ` | Closed (repaired with the j-series records) |
| L23 | 2026-10-06 | Git tooling | A split commit put code inside another function (`git-stage-hunks.php` offsets) | The tool fixed; compare a split commit with the working file | Closed |
| L24 | 2026-10-06 | Tests, Canary | A walk test went through walls: `Creature:move(direction)` moves with FLAG_NOLIMIT | Ask `Tile:queryAdd` before each step; memory | Closed (sweep: 5 other tests, none wrong; finding (56)) |
| L25 | 2026-10-06 | Records | Two chats took the same lesson or finding number (three times in one night) | `tools/records-check.php`; rule in CLAUDE.md 2; the quality gate | Closed |

## The lessons

### L01: Async writes landed out of order (2026-10-06, Lua and database)

- **What happened:**
  - **Moon Hunts:** `MH.flush` and `MH.savePlayer` (`data/libs/systems/moon_hunts.lua`) wrote absolute totals with
    `db.asyncQuery`. A claim could write three times back to back. If an older write landed last, the next login
    loaded stale Marks (lost, or spent ones back) and a "kills complete" row (a hunt claimable twice).
  - **The economy snapshot** (`economy.lua:482-491`) runs `DELETE` for the day, then the day's INSERTs, all async. If
    an INSERT lands first, the DELETE removes the fresh rows.
- **Why it got through:** we assumed `db.asyncQuery` runs in call order. Canary runs each async query as its own
  thread-pool task (`server/src/database/databasetasks.cpp:25`), so the order isn't kept. No test ever ran the writes in
  another order.
- **Fixed:** Moon Hunts by the C3 Almanac chat (`db.query`), in its step 10 commit; name it here. The economy is open:
  Phase 6 row "Findings (quality review 2026-10-06)" (1b).
- **Fixed (Moon Hunts and the Hall of Fame, 2026-10-06):** 5c1ab393 (C3's step 10). Moon Hunts writes a character's
  totals and hunt progress with `db.query`, and a batch the database refuses stays to be written; the Hall of Fame's
  next kill id never goes back at a reload, and its marks, kills and teams are written at once. Test
  `deploy/tests/qs_scan_fixes.php` (LuaJIT with stubs): every check passes on the new files, and each fix's own check
  fails on the files from before (dbddddc7).
- **Prevention:**
  - `CLAUDE.md` section 3: async only for insert-only rows or an upsert that adds;
  - the reverse-order stand-in test (`QUALITY-STANDARDS.md` 3.2);
  - memory `canary-engine-pitfalls`.
- **Sweep (2026-10-06):** all 10 `db.asyncQuery` calls in our overrides.
  - Unsafe: Moon Hunts and the economy.
  - Low: the online list (`tibiaot_players_online.lua`).
  - Safe: `anti_bot.lua` (an upsert that adds), and the insert-only logs.
  - Same family: the Hall of Fame's kill-id counter reset from the database while an insert was still pending (told to
    C3).

### L02: A page wrote a whole row back (2026-10-05, website)

- **What happened:** MyAAC's `OTS_Player::save()` wrote the whole `players` row back. Accepting a guild invite on the
  website while the character logged out wrote the old bank balance over the new one: the withdrawn gold came back
  (gold duplication; Astra 03 round 2, A-07). Round 3 found the admin account editor did the same with Lunari.
- **Why it got through:** upstream's classes save every column, and no test ran a second writer at the same time.
- **Fixed:** ab9ae2ed (only changed columns), c369ae3f (admin editors refuse a save from a page older than the row).
- **Prevention:** the rule "write only what changed"; the race-test method (`QUALITY-STANDARDS.md` 3.4).
- **Sweep:** Astra 03 rounds 2 and 3, over every account and character page.

### L03: Read, check, then write in separate steps (2026-10-05, website)

- **What happened:** five races, found in Astra 03's three rounds, where two requests could both pass a check:
  - the character limit (dc68b0d1);
  - reset e-mails, one per interval (79db3e1a);
  - an e-mail change confirmed only as it was read (b1e23dc2);
  - a reset code used once (7e695144);
  - a recovery key made once (`system/pages/account/register.php`: `... WHERE id = ? AND key = ''`).
- **Why it got through:** the code read, checked, then wrote in separate statements, and no test sent two requests at
  once.
- **Fixed:** the commits above, each with a race test (`deploy/tests/p5_astra03_r2.php`, `_r3.php`).
- **Prevention:** a conditional UPDATE and its row count, or `GET_LOCK` (`CLAUDE.md` section 3).

### L04: A balance written as an absolute value (2026-10-05, engine and money)

- **What happened:** Canary's own `Account::addCoins` and `removeCoins` read the balance, then wrote the new total. A
  website purchase committed in between was lost.
- **Why it got through:** upstream code, and no test ran the game and the website at the same time.
- **Fixed:** engine diff h01 (relative UPDATE; removal with `FOR UPDATE`), test `p2_coins_one_step`.
- **Prevention:** balances change with relative SQL. `vip.lua` caches `vip_until` for 60 s: never write back the cached
  value plus a delta.

### L05: Money and its flag split across a crash (2026-10-05, Lua and money)

- **What happened:** `tibiaot_house_upkeep.lua` takes the rent from the bank in SQL at once, but the "paid until" date
  lives in the global key-value store, which reaches the database only at the hourly save. A crash in between charges
  the rent again. Per-player keys had the same gap until j02 (finding (35)).
- **Why it got through:** we didn't know the key-value store saves only hourly, and no test crashed the server between
  the two steps.
- **Fixed:** per-player keys by j02 (`j02_crash.ps1`). House rent is open: "Findings (engine chat J)" (45).
- **Prevention:** money and its flag change together (`CLAUDE.md` section 3); the crash test
  (`QUALITY-STANDARDS.md` 3.6).

### L06: Tests changed the shared server (2026-10-06, tests)

- **What happened** (logs of 3-6 Oct):
  - tests replaced `math.random` and didn't put it back: 11 Lua errors in real global events (`soul_war_mechanics`,
    `demon_oak_voices`, raids);
  - `p4_helper_suite.lua:136` ran an event file again with `dofile`: a duplicate registration;
  - the Almanac regression left Bot Tester 1's storage 45159 changed;
  - `n3_lib` parks the bot among monsters;
  - three tests keep the skill tries they give.
- **Why it got through:** tests run on the live shared server; no rule said "put every global back", and nobody read
  the server log after a test.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (16).
- **Prevention:** the test-hygiene rules and the log check (`CLAUDE.md` section 4); `bot_snapshot.php compare`.
- **Seen again** (2026-10-06, quest lane 2, P0-B): two more ways a test changes the bot. Walking it over snow counts
  toward its secret achievement Snowbunny (`data/scripts/movements/snow.lua`: 46 steps over three `wotm_map` runs),
  and a key the test sets and then fails to remove (L16's case). The regression's own before-and-after compare missed
  the stray key, because an earlier run of the same session had left it. Strengthened: compare with a snapshot taken
  before the session's first run as well. Fixed: `wotm_map` puts the counter back, and the bot's value was restored
  through the game (8; its fingerprint matches the first snapshot).
- **Fixed (one case, 2026-10-06):** the Almanac regression's change to Bot Tester 1's storage 45159: 5c1ab393 (C3).
  Rhargu, moved beside the bot in `al3n_npcs`, heard its words to a Skull and started her food demand; `al_lib` now
  sets An Ancient Feud's finished demand (2) and restores it, and the stray value was put back. Test: the quest
  regression's "al" row with its bot snapshot.
- **Seen again (2026-10-06):** `al4_hills` gave Bot Tester 1's steel axe the kills' weapon proficiency. A monster
  finished by nobody (`doTargetCombatHealth(0, ...)`) keeps the bot's earlier hit as its last hit (only a hit with
  an attacker updates it), so "scratch, then finish by nobody" does not prevent proficiency. Fixed in 5c1ab393: the bot is
  credited through a wrapped `MoonHunts.creditedPlayers`, with no hit; memory `quest-bot-testing` corrected. Sweep:
  the tests that finish a monster with `doTargetCombatHealth(0, ...)` after a bot's hit may leak the same way
  (`rm_lib.lua`'s kill/finish, `af8_full`, `gm5_kills`, `vdt4_sabotage`, `p0e2_omrafir`, `p0e1_creatures`): their
  owners check (tracker row "Findings (C3 Almanac build chat)" (9)).

### L07: A pipe killed a test's cleanup (2026-10-05, tests and tooling)

- **What happened:** a website test was piped into `Select-Object -First N`. That kills the PHP process once N lines
  arrive, so its shutdown cleanup never ran: a test bot account was left with Super Admin rights and a changed password
  (Astra 03 chat).
- **Why it got through:** we didn't know the pipe ends the process early.
- **Fixed:** the account was restored at once; cleanups run in shutdown functions.
- **Prevention:** `CLAUDE.md` section 4 and memory `tibiaot-project-basics`: never pipe a test into
  `Select-Object -First`; capture the whole output, then filter.

### L08: Commits swept in other chats' work (2026-10-03, git)

- **What happened:**
  - a plain commit took another chat's staged `git rm` of 102 images (863775fd, launch kit chat);
  - `git commit --only` took four Forge rows another chat hadn't saved (7e278a18, overnight chat);
  - a row insert merged two tracker rows (1c42e0b5).
- **Why it got through:** every chat shares one git index and one working tree.
- **Fixed:** each repaired; `tools/git-stage-rows.php` stages only your own lines on top of HEAD.
- **Prevention:**
  - `CLAUDE.md` section 2: check the index before staging and before committing;
  - `git-stage-rows.php` for the shared files;
  - a row insert keeps the next row's line start.
- **Seen again:** three times, before the tool existed. The prevention went from a memory note to a tool.
- **Seen again (2026-10-05/06):** the C3 Almanac chat's step 8 commit (e8bd0e8c) took the whole Almanac design file
  with the plan chat's uncommitted Phase Regalia rows in it (a whole-file `git add` of a shared document). No harm:
  the plan chat's later edits replaced those lines. Strengthened: before a whole-file `git add` of a shared document,
  compare its numstat with your own edits (memory `quest-bot-testing`).

### L09: A shared-lib change broke every long NPC answer (2026-10-01, NPC lib)

- **What happened:** a change in `StdModule.say` treated a list of texts as one string. Every long NPC answer across
  the server broke. The audit's NPC tests (npc0xx) passed; only the N3 city tests caught it.
- **Why it got through:** the change was tested with a narrow test, not the area's whole regression.
- **Fixed:** the same day.
- **Prevention:** a change to a shared hot path runs its area's regression (`CLAUDE.md` section 4;
  `deploy/tests/npc-regression.ps1` runs every N3 city test).

### L10: A bug read from the code turned out wrong (2026-10-05, diagnosis)

- **What happened:** a first reading said Canary's config reload empties the start-up-only settings. Tested on the
  running server (`deploy/tests/p6_config_reload.ps1`, 27/27, af4eed8d), it doesn't.
- **Why it got through:** the code was read in one place, not where the values really live.
- **Fixed:** nothing needed fixing; the finding was corrected.
- **Prevention:** prove a bug with a test before fixing it. The failing-first rule works both ways (`CLAUDE.md`
  section 4).

### L11: Editing flattened mixed line endings (2026-10-02, tooling)

- **What happened:** the Edit tool rewrote a file with mixed line endings to LF only: the diff showed the whole file
  (`deploy/upstream/canary-v3.6.1-to-main.md`).
- **Fixed:** the endings were restored from HEAD.
- **Prevention:** check `git diff --stat` after editing (`CLAUDE.md` section 5).

### L12: Datapack changes without their `server/` copies (2026-10-05, datapack)

- **What happened:** the Astra 02 round-2 fixes went into `deploy/server-overrides/`, but the `server/` copies were
  left out of the commit.
- **Why it got through:** a manual step with no check.
- **Fixed:** the copies were committed.
- **Prevention:** both copies in one commit (`CLAUDE.md` section 3). `p5_name_rules_game.php` checks both copies of
  its own files.
- **Proposed:** the quality gate checks that every override equals its `server/` copy. They were byte-identical on
  2026-10-06.

### L13: Start-up overwrote the evidence (2026-10-06, ops)

- **What happened:** `scripts/start-all.ps1` overwrites `logs\mariadb.log`, `login-server.out.log` and `website.log`
  at every start (lines 27, 48, 60). The database side of the 5 Oct 09:33 outage is gone. It also starts Canary without
  waiting for MariaDB: Canary failed to load, then spent 70 s saving a world it never loaded.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (14).
- **Prevention:** logs are kept, never overwritten; services wait for what they need (`CLAUDE.md` section 3).

### L14: A query per player every minute (2026-10-06, Lua and performance)

- **What happened:** `tibiaot_vip_sync.lua` reads each online account with its own query every minute. The cache time
  equals the interval, so the cache never helps. At launch scale that's 700 queries in one burst on the game thread.
- **Why it got through:** nothing measures query counts on ticks.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (4).
- **Prevention:** the hot-path rule; query-count tests with stand-ins (`QUALITY-STANDARDS.md` 3.2).

### L15: A test's made-up day pruned real rows (2026-09-30, tests and data)

- **What happened:** a test ran the economy snapshot for a made-up future day. Its cleanup ("delete rows older than N
  days") counted from that day and deleted today's real rows.
- **Fixed:** the cleanup counts from the real current day (`economy.lua:497-500` says why).
- **Prevention:** `CLAUDE.md` section 4 and memory `canary-engine-pitfalls`.

### L16: `a and b() or c()` ran the wrong branch (2026-10-04, Lua)

- **What happened:**
  - a check written `cond and f() or g()` called `g()` whenever `f()` returned false: it reported good texts as bad;
  - a stock NPC line, `topic == 2 and A or B or C` (`inigo.lua:573`), fired on B or C alone.
- **Fixed:** both, when they were found (Inigo in the game content chat).
- **Prevention:** `CLAUDE.md` section 3. Grep for `and MsgContains(.*) or MsgContains` when touching dialogue.
- **Seen again** (2026-10-06, quest lane 2, P0-B): the setup of `deploy/tests/wotm_full.lua` kept a key's old value as
  `value == nil and false or value`, which is always nil when the key is unset, so the end of the test skipped the key
  and Bot Tester 1 kept `monk-basic-atk-bonus` = 5. Found by `bot_snapshot.php compare` against a snapshot taken
  before the session, proven with a debug run, fixed with an if/else (`wotm_full` 81/81, the bot the same again).
  Sweep: `and false or` and `and nil or` in the datapack, the tests and the client: six more (`foods.lua:155`,
  `potions.lua:123`, `sound.lua:21` and `:33`, `raids.lua:56`, the client's `wheel_view.lua:814`), recorded as
  LAUNCH-PLAN finding (55). Stronger next: a luacheck rule for `and false or` / `and nil or` (proposed for the
  quality gate).

### L17: `[error]` lines on normal actions (2026-10-06, logs)

- **What happened:** from the logs of 3-6 Oct:
  - every character-name check logs `Monsters::getMonsterType ... not exist`;
  - a refused Store name change logs `IOLoginData::loadPlayer - Result is nullptr`.
  - On a live server these would bury the real errors.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (15).
- **Prevention:** `[error]` only for real errors (`CLAUDE.md` section 3); the log check after tests.

### L18: Bugs in upstream files we override (2026-10-06, upstream code)

- **What happened:**
  - `death.lua`'s guild war code calls helpers declared below it (nil at call time) and quotes a value twice;
  - `reward_chest.lua:95` doesn't nil-check `Game.getOfflinePlayer`: one character that can't be loaded stops the boss
    loot for the rest;
  - `parsers.lua:161` tests an undefined `category`.
- **Why it got through:** we override these files for our own lines, and never read the rest of the function.
- **Fixed:** open, Phase 6 row "Findings (quality review 2026-10-06)" (3), (7), (9).
- **Fixed (the reward chest, 2026-10-06):** 5c1ab393 (C3). A participant who cannot be loaded is left out of the loot and
  of the Hall of Fame (a warning in the log), the others get theirs, and the boss's unique items' roll goes to the
  first participant actually rewarded. Test `deploy/tests/qs_scan_fixes.php` (fails on the old file).
- **Prevention:** when you override an upstream file, read the whole function, its callers and what it calls. Fix
  what's in your path, with a test, and record the rest (`CLAUDE.md` section 3). A luacheck setup will flag undefined
  globals like these.
- **Seen again** (2026-10-06, quest lane 2, P0-B): Ambassador Manop's `addMainItems` (OTServBR) tested `if not ret`
  on `player:addItemEx`, which answers a ReturnValue number (0 when it worked), so its backpack fallback never ran and a
  monk's first item was lost when its slot was taken. Fixed in our path with a test (`wotm_full`: the first items 0/3
  with the old file loaded, 3/3 after). Sweep: every `addItemEx` result in the datapack (17 uses); the only other one,
  `dawnport_vocation_trial.lua`, was fixed by quest lane 1 the same day. The adversarial review before the commit then
  found three more old bugs in the same NPC's dialogue (the level gate skipped for a seeker never invited, the
  Dawnport shrines set back to 0 by the invitation, a "yes" with nothing to do leaving the talk stuck), each fixed with
  a check in `wotm_full`: reading the whole callback, not only the lines we changed, would have found them first.

### L19: The same tool traps cost time in chat after chat (2026-10-06, process)

- **What happened:** chats lost time, again and again, to the same traps:
  - `run.ps1` hangs when piped;
  - `powershell -File` passes `a,b` as one word;
  - `git commit -m` breaks on quotes;
  - a backslash-u escape in tool input becomes the character itself;
  - Canary's log dates have day and month swapped.
- **Fixed:** each trap is in memory (`tibiaot-project-basics`, `canary-engine-pitfalls`, `quest-bot-testing`).
- **Prevention:** read those memory notes before scripting. Add a new trap the day it costs you time (`CLAUDE.md`
  section 6, "After a task").

### L20: The research's "deprecated" left a live quest out of the register (2026-10-06, quest research)

- **What happened:** the H1 research (`deploy/content-research/H1-quest-list.md`, its "removed/deprecated" list)
  read TibiaWiki's "deprecated" as "not in 15.11" and left four quests out of the register. One of them, the
  Sanctuary of the Lizard God Quest, is live in our version: it is deprecated only because Dawnport left the game in
  15.12. Its teleport bug had been fixed (Q1-005), but no batch owned the quest.
- **Why it got through:** a wrong idea of what the wiki's status means: "deprecated" is today's status, not the
  status at our version. Nobody checked the update that removed each quest against our 15.11 cutoff.
- **Fixed:** quest lane 1 (P0-A2) added the row to `deploy/quests/QUEST-REGISTER.md` and verified the quest
  (`dp3_sanctuary`, `q1005_lizard_god`), and added a dated correction to the research list.
- **Prevention:** before content is dropped as removed, find the update that removed it and compare it with 15.11
  (memory `quests-and-content-plan`).
- **Sweep:** the list's three other quests, checked on TibiaWiki on 2026-10-06:
  - The Beginning Quest: gone since the Summer Update 2008;
  - the Torch Quest: gone since the Summer Update 2011;
  - the Magic Sword Quest: an early Mintwallin quest (before 5.1). TibiaWiki gives no removal date; its entrance now
    holds a monument to the quest. Taken as gone long before 15.11, but not proven by a date.

### L21: A new bonus doubled one the datapack already gave (2026-10-06, Lua and game rules)

- **What happened:** engine chat J built the daily reward streak's day-4 stamina and day-7 soul on Resting Areas
  (`data/scripts/eventcallbacks/player/tibiaot_resting_bonuses.lua`, 61d5a280, D83 (3)) believing Canary never gave
  them. Canary does, with Lua timers started at every login and claim (`Player.loadDailyRewardBonuses` in
  `data/libs/functions/player.lua`; `RegenStamina`, `RegenSoul` in `data/libs/systems/daily_reward.lua`), on every
  protection-zone square. On a resting area a day-7 player would have gained soul twice as fast. The stamina would
  also have stacked with our own `staminaPz` refill. Found while writing the records, before the install.
- **Why it got through:** the search for an existing implementation covered the engine (C++) and the tooltip, not
  the datapack's libs; the test called the new script's tick directly, with a bot whose streak was 0 at login, so
  Canary's timers never started in it.
- **Fixed:** cacb8341: with the Resting Areas the script overrides `Player.loadDailyRewardBonuses` (no timer starts,
  a running one stops), the stamina waits while `staminaPz` is on (to confirm with the owner). Test
  `j04_resting_bonuses`: the script before 19/20 (Canary's timer started), after 20/20.
- **Prevention:** before adding a game effect (regeneration, rates, rewards, bonuses), search `deploy/config-settings.lua`,
  `deploy/PATCHES.md` "Launch changes", the datapack (libs, scripts, modules: the effect's constants, e.g.
  `DAILY_REWARD_SOUL_REGENERATION`) and the engine for one that already gives it; test through the real start path
  (here the login's `loadDailyRewardBonuses`), not only the new function. Memory `canary-engine-pitfalls`.
- **Sweep:** the other effects of the same work: health and mana in protection zones come only from the engine's
  `ConditionRegeneration` (no Lua source found); stamina online also comes from `staminaPz` (`data/global.lua`
  `addStamina`, premium), now not stacked; soul outside kills only from the timers above (`addSoul` callers checked).

### L22: A records edit merged two tracker rows into one line (2026-10-05, records)

- **What happened:** engine chat J's records commit 1c42e0b5 added the row "Findings (engine chat J, 2026-10-05)" to
  `deploy/LAUNCH-PLAN.md` with `tools/git-stage-rows.php`; the replacement text ended without the line break and the
  next row's leading `| `, so that row and "Findings (C1 Almanac design chat, ...)" became one line (one row with
  ten cells) for a day.
- **Why it got through:** nobody read the staged records diff line by line; the tool checks that each old text occurs
  once, not that a table stays a table.
- **Fixed:** split again with the j-series records (same chat).
- **Prevention:** read your own records diff (`git diff --cached`) before the commit (CLAUDE.md section 5); when a
  replacement inserts a table row before another, end it with `|`, a line break and the next row's `| `. A table check
  in the quality gate (every row of a table has its header's column count) would block it.
- **Sweep (2026-10-06):** a cell-count check of every table row against its header (a scratch script) over
  `deploy/LAUNCH-PLAN.md`, `PATCHES.md`, `TEAM-BOARD.md` and `LESSONS.md`: this row (10 cells, header 5) and 8 rows of
  other chats with another count (LAUNCH-PLAN D56, D57 and lines 336, 578; PATCHES lines 36, 571, 572, 784). Each looked
  at: a missing or extra cell, or a `|` or backtick inside a cell; none is a merged row. Left to their chats and the
  review night.

### L23: A split commit put code inside another function (2026-10-06, git tooling)

- **What happened:** the C3 Almanac chat committed step 8 (e8bd0e8c) with `tools/git-stage-hunks.php`, staging only
  step 8's hunks of `data/libs/systems/moon_hunts.lua` while step 9's stayed unstaged. The committed file had
  `MoonHunts.addMarks` inside `MH.lookText` (both copies); the working files, and so the server and every test, were
  right.
- **Why it got through:** the tool hands git zero-context hunks (`git apply --unidiff-zero`), which places a pure
  insertion by its new-side line number. That number counted the skipped hunks' lines, so a kept insertion after a
  skipped one landed that many lines too far. Nobody compared the committed file with the working file.
- **Fixed:** dbddddc7 (the right file, and the tool now moves each kept hunk back by the lines the skipped hunks
  add), tested in a scratch repository (the old tool put both insertions 3 lines late, the new one in place).
- **Prevention:** after any split commit, compare `git show HEAD:<file>` with the working file (only the expected
  hunks may differ); memory `quest-bot-testing`.
- **Sweep:** the C3 chat's split commits (e8bd0e8c, dbddddc7, 5c1ab393) checked file by file: only `moon_hunts.lua` in
  e8bd0e8c was wrong. Other chats' split commits made with the old tool were not checked: their owners compare the
  files they split (tracker row "Findings (C3 Almanac build chat)" (6)).

### L24: A walk test went through walls: `Creature:move(direction)` skips the square's checks (2026-10-06, tests)

- **What happened:** the first `deploy/tests/wotm_map.lua` walked Bot Tester 1 along the two repaired ways to The Way of
  the Monk's shrines with `bot:move(direction)`, to prove them open. Canary's binding moves with `FLAG_NOLIMIT`
  (`creature_functions.cpp:1057`), and `Tile::queryAdd` answers "possible" at once for that flag (`tile.cpp:598`): the
  walk would have passed a wall that still stood, so it proved nothing about the way.
- **Why it got through:** a wrong idea of how Canary behaves: the name says "move", but it isn't a player's step (a
  player walks through `internalMoveCreature(direction, FLAG_IGNOREFIELDDAMAGE)`, which asks the square).
- **Fixed:** in P0-B's quest commit: each step first asks the square `Tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE)` and
  stops on a refusal, then moves with that flag (`walkRoute`; `wotm_map` 16/16). The levitates were already the spell's
  own code, and they caught two route mistakes of the first version.
- **Prevention:** memory `canary-engine-pitfalls` (what `Creature:move(direction)` skips); a test that must prove a way
  open asks the square first.
- **Sweep:** `:move(DIRECTION...)` and `:move(direction)` in `deploy/tests`: five other tests (`al0_map.lua:317-320`,
  `al5c_inner_hall.lua:175`, `iod4_gate_seer.lua:29`, `iod6_cellars.lua:121`, `vdt4_sabotage.lua:66`) use it to set off
  stairs and step-in events, not to prove a square open, so none reports a wrong result; recorded as LAUNCH-PLAN
  finding (56) for their chats.

### L25: Two chats took the same record number (2026-10-06, records)

- **What happened:** three clashes between 01:28 and 02:29:
  - **Lessons:** engine chat J took L21 and L22 at 01:28 while the C3 chat was writing its lesson as L21. C3 moved its
    lesson to L23 (6a9837c4).
  - **Findings in the Quests section's shared series:** quest lane 1 took (49)-(52) at 01:06 (dcacb9f7). J used
    (49)-(55) at 01:28 (9f156b48) and (56)-(57) at 02:28 (6e9bbc75). Quest lane 2 used (53)-(56) at 02:29 (f854b038).
    So "(51)" meant two different findings, and (53)-(56) did too.
  - **Lesson L21 again:** quest lane 2 wrote its lesson as L21 at 02:29, though J's L21 had been in HEAD since 01:28.
  - **The chat that found it made it worse for a few minutes:** it proposed new numbers twice, each time from a read a
    few minutes old. Both proposals were already taken when they arrived, and the messages crossed.
- **Why it got through:**
  - each chat took "the next number" from its own earlier read of a shared file, and nothing checked at commit time;
  - the Quests section numbers its findings as one series across several rows, so each chat continued from its own
    row's last number;
  - the team rules (D85) had no rule for numbers.
- **Fixed:**
  - C3: 6a9837c4 (L23);
  - J: 52f9af59 (its findings moved to (58)-(66), with a dated note in its row; (57) left unused);
  - quest lane 2: 27180962 (its lesson moved to L24; its findings keep (53)-(56));
  - quest lane 1 kept (49)-(52), the first claim.
- **Prevention:**
  - **a check:** `tools/records-check.php` reports any D, lesson or finding number used twice. On the files as of
    02:29 it reports all ten clashes; on the files after the fixes, none;
  - **the rule:** `CLAUDE.md` section 2, "Numbered records":
    - the number comes from the file as it is right before staging, never from an earlier read;
    - the check runs before and after the commit;
    - the later chat renumbers its own lines and their references;
    - one proposal at a time, after a fresh read;
  - **the quality gate:** the review night runs the check.
- **Sweep (2026-10-06, 02:35):**
  - D1-D85: each used once;
  - L01-L24: each used once, each with its entry;
  - every section's findings rows: the Quests section's shared series uses no number twice, and the other rows count
    from (1), each as its own list.
