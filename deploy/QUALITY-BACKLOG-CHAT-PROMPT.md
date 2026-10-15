# Prompt: the quality backlog chat (house rent, login guards, async writes and hot paths, website warnings)

Written 2026-10-15 by the next-chat research chat ("LunarisOT next-chat research: 2 quality tasks (prompts)") at the
owner's request: two quality tasks for Opus 5.5 at high effort, in two chats that don't conflict. The other one is
`deploy/QUALITY-GATE-CHAT-PROMPT.md`. Why this chat now:

- **The quality review night of 2026-10-06 never ran**, and the findings its research left for it are still open nine
  days later. Each was checked against today's code on 2026-10-15 (a snapshot: check again):
  - the economy snapshot writes its DELETEs and INSERTs async (L01, still "economy open");
  - the VIP sync runs one query per online account every minute (L14);
  - the anti-bot tick has no `pcall`;
  - a login leaks a result handle;
  - `players_online` is written async;
  - two website pages raise PHP warnings.
- **One Critical-class fault is open since 2026-10-05:** house rent can be charged twice after a crash (engine chat J's
  (45), lesson L05 "House rent is open"). The rent is taken from the bank in SQL at once, while "paid until" lives in
  the key-value store, which reaches the database only at the hourly save. Reading the script for this prompt found a
  second fault: a failed owner lookup frees the house without a word (`tibiaot_house_upkeep.lua` 107-110).
- **A Medium class from 2026-10-14:** two login events with no guard, where a Lua error would refuse every login on the
  server (finding (121), lesson L70 "three unguarded login events").
- **The logs are clean otherwise.** A read-only audit of every Canary, website, login-server and MariaDB log from
  2026-10-08 to 2026-10-15 found no live bug of ours: 98% of the 4,230 `[error]` lines came from server 2's
  database-failure tests. Four small upstream noise items are new (part F).
- None of these files is held by a running or queued chat, except where this prompt says to agree an order first.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high**. Datapack Lua and website PHP with the code mapped below, as in the Lua fixes
  chat (engine chat M rated that chat high with the same mix). Part A moves money and houses (the Critical class): a
  fail-first test, a crash test and an adversarial review before its commit carry the quality. If the owner prefers,
  the owner can switch this chat to max for part A only, and back after its commit. Fable 5.1 is not needed.
- **Order:** it can start now. **Side by side with:**
  - the quality gate chat (`deploy/QUALITY-GATE-CHAT-PROMPT.md`): tools only, no servers. It changes `run.ps1` and
    `/test`, which your tests use, and tells you before each commit;
  - the Lua fixes chat (`deploy/LUA-FIXES-CHAT-PROMPT.md`): you stay out of its files (listed below) and agree an order
    for the two items that share its files (part D1, part D5);
  - engine chat N (C++ only; it fixes the engine's house save, (184) and (202); your part A is the Lua rent, a different
    layer: tell it what you change);
  - chats G and N2 (the NPC library and NPC files), V1 and V2, the quest lanes (P0-H2, P0-H3), chats E and F and client
    chat 4 (the client), the two-handed weapons chat (`items.xml`), the reconciliation and passwords chats (website
    payments and passwords), the VPS deploy chat.
- **Servers and bots:** prefer LuaJIT tests with stubs (no server). Use server 2 only in windows booked by message with
  its users. Part A's crash test runs on a throwaway server copy, never on server 1 or 2. Use no bot without its lane's
  OK; throwaway testers instead (`em_tester.php --name`). Never use the owner's Test Character (id 1724).
- **Owner:** a few minutes at the start (the to-dos). A 🛑 only for words players see (part A's rent messages if they
  change) and for part F's config change if anyone objects to its restart.
- **Estimated work:** about 11-15 h. Part A 4-5 h with its review, part B 1-2 h, part C 3-4 h, part D 1-2 h, part E 1-2
  h, part F 1 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE QUALITY BACKLOG CHAT. Read deploy/QUALITY-BACKLOG-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the messages to the chats it names, the reading list). Then do parts A to G in order: house rent first. Check every mapped fact against today's code before you build on it, prove each bug with a test that fails on the old code, commit each fix with its test before the next, both datapack copies in one commit, and get an adversarial review before part A's commit. Book every server window by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`):

- Canary v3.6.1 with our engine diffs (`deploy/canary/fixes/`);
- the OTServBR datapack (`server\data`, `server\data-otservbr-global`), with our changed files in
  `deploy\server-overrides`;
- our MyAAC website (`website\`), our Go login server, MariaDB;
- client 15.11: the Lunaris Client is the one we ship (D104).

Live payments start Fri 30 Oct, the beta Sat 14 Nov 2026, the launch Sat 12 Dec. The VPS runs `America/New_York`.

This chat, **the quality backlog chat**, closes the open findings of the 2026-10-06 quality review and the classes its
lessons left open, in our own datapack systems and the website. It adds no feature and changes no rate or D-numbered
decision.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules:**

- Every datapack change goes into `deploy/server-overrides/<path>` **and** `server/<path>` in one commit (L12), with a
  PATCHES row.
- A file written into `server\` goes live at any chat's next restart of either server: tell the chats using the servers
  when you write it (memory `tibiaot-project-basics`).
- Nil-check every lookup and free every result; never keep a Player across `addEvent`; no query on a hot path; async
  writes only for inserts or upserts that add (`CLAUDE.md` section 3).
- A test that fails on the old code first. Pure logic is tested standalone with LuaJIT and stubs
  (`deploy/tests/p5_name_rules_game.php` shows how).
- A change to a shared hot path (`login.lua`, `data/libs/systems/*`, the website's `system/`) runs that area's
  regression (L09). Book its server window.
- Run the quality gate (`scripts\quality-gate.ps1`) before each commit once the quality gate chat has committed it;
  until then, the static checks of `CLAUDE.md` section 5.
- **Only free sources**; no Firecrawl, PixelLab, Weave or other paid tool, and every subagent's prompt says so.
- **Tool traps:** git is `tools\git\cmd\git.exe`; the Grep tool rooted at `server` finds nothing (search `server\data`
  and `server\data-otservbr-global` apart, or `Select-String`); never pipe a runner; both servers stop at the 06:05
  daily save, so no long run across 06:00 (L79).

**Files you stay out of** (other chats' scope on 2026-10-15; check `git status` and the board before every edit, as
`CLAUDE.md` section 2 says):

- **the Lua fixes chat:**
  - `data/libs/functions/functions.lua` (its `GetNextOccurrence` 1000-1025);
  - `data/libs/functions/player.lua` (its `removeMoneyBank` 125-146);
  - `data/events/scripts/player.lua` (its 450, 465);
  - `tibiaot_commands.lua`, `morshabaal.lua`, `raids.lua`, `grimvale.lua`, the trade log, `refill.lua`, `potions.lua`,
    `cledwyn.lua`;
  - `data/libs/gamestore/*`, `data/libs/systems/hireling.lua`, and the loot lists of its (194);
- **chats G and N2:** `data/npclib/**` and the NPC files they list;
- **V1, V2, P0-H2, P0-H3:** their quests' files (V2 holds `child_of_destiny_events.lua`);
- **engine chat N:** `deploy/canary/fixes/**`;
- **the client chats:** `deploy/ltc/**`;
- **the reconciliation chat:** `lunaris-payments` and the payments mock;
- **the passwords chat:** `account/login.php`, `change-password.php`, `account/create.php`, the lost-account password
  resets, `admin/pages/accounts.php`, the login server;
- **the two-handed weapons chat:** `data/items/items.xml`.

## At the start

1. Title your session "LunarisOT quality backlog: house rent, login guards, async writes, website". Read out the owner's
   open to-dos briefly (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row:
   - **Owns:** the files named in parts A-F and their override copies, your tests and their runner rows, your rows in
     LAUNCH-PLAN, LESSONS and PATCHES;
   - **Uses:** server 2 in booked windows, a throwaway server copy for part A, throwaway testers.
3. Message, in `CLAUDE.md` section 2's format:
   - the Lua fixes chat, if it runs: the order for parts D1 and D5 (its files), and that you don't touch its list;
   - engine chat N, if it runs: part A changes the Lua rent, not the engine's house save;
   - the quality gate chat, if it runs: you'll use the gate once it's in; your fixes shrink its luacheck baseline;
   - playtest chat A and chat N2: part B adds a quest-audit check (chat A added five on 2026-10-15, 07423f00; N2 edits
     the audit's baseline lines);
   - V2: part B's third login event is in its `child_of_destiny_events.lua`;
   - every chat using server 2: your booked windows.
4. Read:
   - `CLAUDE.md`; `deploy/QUALITY-STANDARDS.md` (the Critical class, the race and crash tests); `deploy/LESSONS.md`'s
     index and L01-L05, L09, L14, L17, L18, L59, L60, L70;
   - memory `canary-engine-pitfalls` (KV saves at the hourly save, async writes, the day at the save),
     `tibiaot-project-basics`, `quest-bot-testing`, `outside-ai-review` (a second database connection holding a row);
   - `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` Part C and section 9.4: the research of 2026-10-06 behind most of these
     items. This chat takes Part C's items; the quality gate chat takes Part F;
   - in the tracker (rows move, so find them by title):
     - "Findings (quality review 2026-10-06)" items (1b), (1c), (4), (6), (7), (8), (10), (11), (13), (15), (17);
     - "Findings (engine chat J, 2026-10-05)" (45);
     - "Findings (P0-G2 Upper Roshamuul ...)" (121);
     - "Findings (the reward wall chat ...)" (12);
     - "Findings (P0-G Roshamuul repair ...)" (108);
     - "Findings (P0-C2 Rashid, Postman, Paw and Fur ...)" (90), (91);
     - "Findings (Astra 04 verify chat, round 3 ...)" (3);
     - "Findings (website wording review chat)" (1), (2), (4), (30);
   - the tests to build on:
     - `deploy/tests/p1_houses.lua`/`.ps1` (house rent);
     - `deploy/tests/j02_crash.ps1` and `em19_failed_start.ps1` (a crash; a throwaway server copy and database);
     - `p3_economy_snapshot.lua`, `p2_vip*.lua`, `p3_antibot*`;
     - `p2_coins_one_step_locker.php` (a second connection).

## Part A: house rent (Critical class: money and houses)

`deploy/server-overrides/data/scripts/globalevents/tibiaot_house_upkeep.lua` (150 lines; `TibiaOTHouseUpkeep.run`
runs at every start):

1. **The rent and its "paid until" split across a crash** (engine chat J's (45)):
   - `chargeBank` (61-73) takes the rent offline with `UPDATE players SET balance = balance - rent ... AND balance >= rent`
     at once;
   - the state goes to `kv.scoped("tibiaot-house-rent")` (116, 121, 128), which reaches the database only at the hourly
     save;
   - so a crash within the hour after a start that charged rent charges it again at the next start.

   Fix, as engine chat J recommended: the rent state in its own table (schema `IF NOT EXISTS`, in the bootstrap and the
   VPS install as `CLAUDE.md` section 3 says), and the charge and the new "paid until" in **one statement**, as
   `data/libs/systems/founder.lua` moves money and its flag together. Read it first.
   - Carry the state over from the KV scope once, idempotently: a second start migrates nothing twice and charges no
     one.
   - Keep the warnings and the "lost" path working as they do now.
2. **A failed owner lookup frees the house** (found for this prompt): when `ownerRow` (44-57) gets no result (a
   database error, not a deleted character), 107-110 set the owner to 0 with no log line and no notice. Tell a failed
   query from "no such character":
   - a failed read leaves the house as it is and logs it once;
   - only a character that is really gone frees it (and its items go where Canary sends them; check `setHouseOwner` in
     the engine source, read only).
3. **Two smaller money points in the same function:**
   - the online path writes an absolute balance (`setBankBalance(getBankBalance() - amount)`, 67, the L04 class);
   - the offline success is judged by a balance read after the UPDATE (71-72), which another write in between can fool
     (the L03 class).

   Both go away if the one statement of item 1 is the charge, and its answer is read back from the rent table.
4. **Tests:**
   - LuaJIT with stubs for the logic: new owner, due and paid, due and short (warnings), the last warning (lost), VIP
     inactivity, a failed owner read, the migration twice;
   - the crash test on a **throwaway server copy and database**, the em19 way: rent charged, the process killed before
     an hourly save, started again: charged once. On the old file it is charged twice;
   - the race test: a second connection holds the player's row while the charge runs (memory `outside-ai-review`);
   - `p1_houses` passes as before.
5. **Adversarial review before the commit:** a reviewer subagent gets `CLAUDE.md` section 3 and the diff and is asked to
   break it:
   - a crash between any two steps;
   - two starts at once;
   - a house sold or transferred while due;
   - an owner online at the start;
   - a balance changed on the website at the same moment;
   - a migration interrupted half-way.

   Fix or record what it finds. Message engine chat N with the commit.

## Part B: login events that can refuse every login (finding (121), lesson L70)

A Lua error inside an `onLogin` refuses the login (memory `canary-engine-pitfalls`). Two have no guard:

- `data-otservbr-global/scripts/quests/almanac/almanac_places.lua` 116-119 calls `Almanac.onLoginPlace(player)`;
- `data-otservbr-global/scripts/quests/the_way_of_the_monk/login.lua` 6-9 calls `TheWayOfTheMonk.onLogin(player)`;
- the third, `child_of_destiny_events.lua:18`, is V2's file: send it the same fix.

Fix as 9f5b457e did for P0-G2: look the library up when the event runs and call it under `pcall` with a nil guard,
logging once. Test each event with its library missing and with its library throwing: the login goes through. Then add
a quest-audit check that blocks an unguarded login event (`pitfall-login-unguarded`, in `tools/quest-audit/`, with its
test in tools-suite as chat A's five checks have). The three known cases go in its baseline until V2 fixes its own. A
change to a login path: run the systems suite and one quest group that logs in, in a booked server 2 window.

## Part C: async writes and hot paths (L01, L14)

1. **The economy snapshot's write order** (quality review (1b), L01): `data/libs/systems/economy.lua` 482-491 and
   499-501 send the day's DELETEs and INSERTs through `snap.sync and db.query or db.asyncQuery`. Async tasks have no
   order (`databasetasks.cpp`), so the day's holders and items can vanish while the daily row counts them (Admin >
   Economy stops adding up).
   - First a LuaJIT test whose stubbed `db.asyncQuery` runs the queue in reverse: it fails on today's file.
   - Then the fix: `db.query`, or one chain of callbacks (`db.asyncQuery(q, callback)`). Measure the game-thread time of
     a sync write on a seeded big snapshot: it runs once a day at the save, so a few hundred ms there is fine; write the
     number down.
   - `p3_economy_snapshot`, `p3_economy_command` and `p3_economy_page.php` pass as before.
2. **`players_online` written async** (quality review (1c)):
   `data-otservbr-global/scripts/creaturescripts/customs/tibiaot_players_online.lua` 11, 21 and 30. A quick relog's
   DELETE can land after its INSERT, and the character drops off Who is Online. Order them (one upsert, or the delete
   chained before the insert), with a reverse-order test.
3. **The VIP sync's query per online account every minute** (quality review (4), L14):
   - `data/scripts/globalevents/tibiaot_vip_sync.lua` 8-17 calls `player:syncVip` and `updateLoyalty` for every player.
     `accountData` (`data/libs/systems/vip.lua` 56-71) reads `accounts` once per account whenever its 60 s cache is
     stale, and the cache's 60 s equals the interval: about 700 queries in one burst on the game thread at launch.
   - Fix: one `WHERE id IN (...)` read of every online account before the loop, filling the cache. Count the `db` calls
     with a stub before (N) and after (1).
   - Also: a failed read must keep the account's last known entry, not write `vipUntil = 0` (today a database hiccup
     reads as "no VIP" for a minute, and the sync would take VIP outfits and mounts away). Check what `syncVip(false)`
     does on 0 before you claim it.
   - `vipCache` is keyed by account and never emptied: bound it (drop entries older than an hour in the same pass).
   - The `p2_vip*` tests pass as before.
4. **The anti-bot tick** (quality review (8)): `data/libs/systems/anti_bot.lua` 488-513 has no `pcall` per player (one
   bad player ends the minute's pass for everyone); 435 calls `party:getLeader():getId()` without a nil check. A
   `pcall` per player, logging once per error, and the nil check, with a LuaJIT test of a player whose method throws.
5. **A login's leaked result** (quality review (6)): `data/scripts/creaturescripts/player/login.lua` 77 runs
   `db.storeQuery("SELECT recruiter ...")` by `Game.getPlayerAccountId(getPlayerName(player))` and never frees it. Use
   `player:getAccountId()`, free the result, nil-check. `login.lua` is a shared hot path: the systems suite and one
   login-heavy quest group in a booked window, and the log read from the test's start.

## Part D: smaller Lua fixes (Low-Medium)

1. **The pronoun helpers** (the reward wall chat's (12), Medium, upstream):
   - `data/libs/functions/pronouns.lua` 10-40 index `pronounTable[pronoun]` unguarded (an unset pronoun, most players,
     is a Lua error);
   - the wrappers in `data/libs/functions/player.lua` 480-494 pass the arguments in the wrong order and call a function
     that doesn't exist;
   - callers: the Desert Dungeon lever (`actions_desert_dungeon_lever.lua` 60) and the marriage line of a look
     (`data/events/scripts/player.lua` 219-231, which also tests an undefined `self` and sets a global `playerSpouse`).

   **Both `player.lua` files are the Lua fixes chat's:** agree the order by message (one commits first, the other builds
   on it), or hand it the fix if it prefers. Test with LuaJIT: each pronoun value, unset, and the lever's line.
2. **Guild war kills** (quality review (7)): `data/scripts/creaturescripts/player/death.lua` 240-317 calls helpers
   declared below `handleGuildWar` (253-256 call 261, 273, 278: a nil global at call time, L18). Check it against
   today's file first. Engine chat N holds `death.lua` jointly for the reward wall chat's (17): message it, then fix
   with a LuaJIT test.
3. **A Player kept across `addEvent`** (quality review (10)): the GOD talkaction
   `data/scripts/talkactions/god/icons_functions.lua` 189-209. Pass the id, fetch it again inside. (The Dangerous Depth
   lever in the same item is P0-H3's: send it the line.)
4. **Items made with no decay started** (P0-G's (108), lesson L60): the three floor-field scripts of the finding's list
   (`actions_fire_bug.lua:102`, `actions_power_burn.lua:13`, `movement_sacrifice_skulls.lua:31`), each only if no chat
   holds it. Fix as f99c0fc4 did, with a test that the time left drops. `moonlight_crystals.lua` only if it is not a
   quest lane's.
5. **`onDeathForParty` credits party members who never hit** (P0-C2's (90)) and **`clearBossRoom` timers clear a later
   visit's boss** (P0-C2's (91), its timer part; m21 fixed the range): both in `data/libs/functions/functions.lua`
   (1128-1137 and 248-274), the Lua fixes chat's file. **Only after the Lua fixes chat's part A is committed, by
   message**, or recorded for it.
6. **Tables keyed by player and never emptied** (quality review (11)): `reportExhaust` (`anti_bot.lua` 540) and
   `TibiaOTStackHint.last` (`tibiaot_stack_hint.lua`). Empty them at logout where it's a line or two; the daily restart
   bounds the rest: record that.

## Part E: the website (Low)

Each with its suite, `page-check` at 1280 and 375 px for a page you change, and `tools\php\php.exe
setup\myaac-clear-cache.php` after a template change.

1. **PHP warnings** (quality review (13)): `website/system/pages/spells.php:34` looks up `$vocation_ids[$vocation]`
   unguarded. Read the input with `??` and type checks, and test that the request without it leaves no new warning line
   in the website's log. `account/create.php:89` is the passwords chat's file: send it the line, or fix it only if that
   chat isn't running, with the owner's OK.
2. **A failed history line ends eight pages** (Astra 04 round 3's (3)): `account/change-email.php:100`,
   `change-info.php:65`, `characters/change-name.php:98`, `change-sex.php:72`, `change-comment.php:48`, `delete.php:86`,
   `src/CreateCharacter.php:284`, lunaris-site `pages/character-privacy.php:36` call `logAction()` uncaught. Use
   `tibiaot_log_action()` (`functions_custom.php`, dbc0f0d0), as A-15 did. `create.php:221` stays the passwords
   chat's. Test with the history insert made to fail (the trigger `p5_game_logins` uses), on every exit path.
3. **The wording review's (1), (2), (4), (30)** (N-1, N-2, N-4):
   - Lost Account's two step-1 pages answer a blank 500 to a refresh or an old link (`lost/email/step-1.php`,
     `lost/recovery-key/step-1.php`). They are next to the passwords chat's resets: if it runs, agree it by message;
   - `/forum` and `/gallery` still answer though hidden;
   - `mail_send_when_generate_reckey` to false (and in the VPS install);
   - MyAAC caches `$db->hasTable()` answers for good: a "no" must not be kept.
4. Run `deploy/tests/website-suite.ps1` (the website on 8080; `-WithBots` only with Bot Tester 3's lane's OK) and the
   crawl at the end.

## Part F: the noise (L17) and the start-up

1. **The Lua API documentation at every start** (quality review (17)): about 6.4 of 11.3 s of each Canary start
   (`generateLuaApiDocs = true` in `config.lua.dist:9`, not overridden). Set it false in `deploy/config-settings.lua`,
   then `deploy\apply-config.ps1`. It applies at the next start: announce it to every chat using the servers, and tell
   the quality gate chat, whose luacheck globals may read that documentation (it keeps its own copy).
2. **New noise from the log audit**, each a fix or a finding for its owner:
   - **A lit wall lamp warns at every use:** "item with id 2910 already have action registered and cannot be use
     transformTo tag" (`actions.cpp:278`). 26 ids have both `transformOnUse` in `items.xml` and an entry in
     `data/scripts/actions/items/decay_to.lua` (upstream). Fix it in `decay_to.lua` (an override): `items.xml` is the
     two-handed chat's today. Check in the 15.11 client data which behaviour is CipSoft's first;
   - **`Bank::withdraw: only delivered N of N gold ... Refunded`** (`bank.cpp:181`) is a warning on a normal player
     action (a withdrawal into a full backpack): a finding for engine chat N (Low);
   - **the login server's `UNSUPPORTED_REQUEST_TYPE ... "getaccountcreationstatus"`:** the Standard Client's request
     (D104: no effort on its own problems). Record it as such for the next login-server chat;
   - **the n3 test helper parks Bot Tester 1 on a teleport square** (`n3_farmine_issavi_krailos`, "Blocked recursive
     teleport", 2026-10-15): a message to N2 (the N3 tests' area) and the quality gate chat.
3. **Quality review (15):** `IOLoginData::loadPlayer - Result is nullptr` after a refused Store name change. Find the
   caller by reading only: the Store is the Lua fixes chat's, so send it the finding.

## Part G: records and hand-over

1. Each finding struck where it is ("fixed by the quality backlog chat in <commit>, test <name>, <date>"). Each item
   you leave, recorded with its reason and owner.
2. Lessons:
   - L01 (the economy: closed);
   - L05 (house rent: closed, with the crash test as its check);
   - L14, L17, L70: "Seen again" or status lines naming the check that now blocks each class;
   - a new lesson for anything that slipped in this chat.
3. PATCHES rows for every override and website file; the schema line in the bootstrap and the VPS install for part A's
   table.
4. The board row to "Finished"; the next chats named (CLAUDE.md, D103) with model, effort and a prompt file.
