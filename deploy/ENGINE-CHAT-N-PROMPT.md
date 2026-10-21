# Prompt: engine chat N (house data safety first, then the VIP flood, the Market and the other engine findings)

Written 2026-10-15 by engine chat M ("LunarisOT engine chat M: gold, items and engine findings") at the end of its task
(owner D103: every finished task names the next chats). Why this chat now:

- **Two Critical-class house data faults are open** (tracker, row "Findings (engine chat M, 2026-10-14)"): a failed
  house save commits its DELETE (finding (184)), and a failed or empty read of the house data at start-up lets the
  first save wipe every house (finding (202)). Either one loses every house's items. Engine chat M's m19 (c5a33a42)
  closed the third way in (a start that failed before its world loaded used to save). They must be fixed before live
  payments (Fri 30 Oct) and the beta (Sat 14 Nov).
- **One High upstream flood:** one VIP edit can run 255 database writes on the game loop (finding (190)).
- **Six Medium:** the Bosstiary changes a slot without the money for it (170); Store items reach another player by
  routes outside `checkMoveItemToCylinder` (173); for a whole stack the moved-item handlers get the removed original,
  so the Secret Library's turtle passage opens for free (180); VIP groups' ids drift from the database's (192); a
  Market sell offer takes the items before it knows they are all there (201); the one-bid-per-account house refusal
  never fires (216); and a failed start can hang instead of exiting (203), seen once in engine chat M's final suite.
- **About twenty Low** engine findings, listed in part D below.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. C++ in the save, money and item paths: the Critical class, where a
  wrong fix destroys houses or duplicates items. Use Fable 5.1 only for one step that stays unsolved after a real try
  at max, and only for that step (the owner switches the model picker and back; memory `chat-prompt-kickoff`).
- **Order:** engine chat M finished its fixes on 2026-10-15. Its last build, 54293390 (m01-m27 and the upstream
  ports), runs on both servers: server 2 from 07:51, server 1 from 12:05 (2026-10-15). Build on the newest commit.
  - **Side by side with:** playtest chat A (datapack: NPC talk and quests; its quest regression on both servers on
    2026-10-15), chat D (the Lunaris Client's CipSoft-modelled windows, and `daily_reward.lua`), the Lua chat
    (`deploy/LUA-FIXES-CHAT-PROMPT.md`, datapack only), the VPS deploy chat if it runs.
  - Message the chats that use servers 1 and 2 before every engine install: both servers restart.
- **Owner:** a few minutes at the start (the to-dos), then only:
  - a 🛑 for words players see (the Market's offer-limit message, (198): real Tibia's words first);
  - a 🛑 for finding (197) (may a character waiting for deletion still play?), before you change it;
  - pausing the owner's side project before a soak test (part E);
  - an OK for anything this file says needs one (an AddressSanitizer build of our own, part D).
- **Estimated work:** about 16-24 h: part A 5-7 h, part B 3-4 h, part C 5-7 h, part D 3-5 h, part E 1-2 h. If the chat
  must stop after part C (its context grows long, or the owner says so), it hands over as part E says.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as ENGINE CHAT N. Read deploy/ENGINE-CHAT-N-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats that use the servers, the reading list). Then do parts A to E in order: the house data first. Find the cause before fixing, prove each bug with a test that fails on the old engine, commit each fix with its test before the next, get an adversarial review before every engine commit, and agree every server window, engine install and restart with the chats that use the servers. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`):

- Canary v3.6.1 with our own engine diffs: `deploy/canary/fixes/` (118 on 2026-10-15, the last engine chat M's
  `m27-teleport-item-send-back.diff` in 5ef7133f), built by `deploy/canary/build-canary.ps1`. `server\src` is the stock
  source; the patched tree is `deploy\out\canary-build\canary\src` after a build;
- client 15.11: the Lunaris Client is the one client we ship and fix (owner D104); CipSoft's Standard Client is a
  reference only (don't break its login on purpose; no effort on its own problems);
- the OTServBR real map, our MyAAC website, our Go login server, MariaDB;
- live payments from Fri 30 Oct, the beta on Sat 14 Nov 2026, the launch on Sat 12 Dec.

This chat, **engine chat N**, makes the house data safe first, then fixes the VIP flood, the Medium money and item
findings, then the Low engine findings the tracker holds for "the next engine chat".

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules for engine work** (D65: C++ only where Lua, the datapack or config can't do it properly; `CLAUDE.md`
section 3; engine chat M's prompt `deploy/ENGINE-NEXT-CHAT-PROMPT.md` has the same rules at length):

- One small diff per fix in `deploy/canary/fixes/`, made with `deploy/canary/make-fix.ps1` (`-Start -Name <name>
  -Files ...`, edit the work copy, then `-Name <name>`). Never edit `server\src` itself. The letter is `n`: `n01`,
  `n02`, ... (no `n*.diff` exists on 2026-10-15; check the board and `ListAgents` that nobody else takes `n`). An `n`
  diff sorts after `m27` and before `rw01`; a fix of lines another fix changes must sort after it.
- **Builds take the committed diffs only** (engine chat M's part E, 617f2c0d): a diff that is not committed stops the
  build; a test build of a fix under work uses `-WithUncommitted`, which names it (`make-fix.ps1` does), and `-Install`
  refuses it. The build keeps the time of every file whose text it left as it was, so only what changed compiles; your
  first full build compiles everything once (part E's self-heal gave the main stage's 536 untouched files new times on
  2026-10-15).
- Per diff: a PATCHES row (`deploy/PATCHES.md`, "Our own engine build": a new paragraph "Engine chat N's fixes" after
  engine chat M's last row); the tracker's finding struck where it is ("fixed by engine chat N in <commit>, test
  <name>, <date>"); a test in a runner (the same commit).
- Keep the exe before (`deploy\out\<your folder>\canary-<build>.exe` with its `.pdb`) and install with a stop that
  saves (Ctrl+C: `scripts\send-ctrl-c.ps1`), as engine chat M did. **Server 2 and its exe** (memory
  `quest-bot-testing`): `run.ps1 -Server 2` runs `setup-server2.ps1 -Sync` whenever it STARTS server 2 (with
  `-Restart`, or when it finds server 2 stopped), and the sync copies server 1's exe over server 2's. To run a test
  build on server 2, stop it (`setup-server2.ps1 -Stop`), put your exe in `server2\canary.exe`, start its login server
  (`-StartLogin`) and start `server2\canary.exe` yourself with `TIBIAOT_TEST_DIR` set and log files (as
  `deploy/tests/em03_spawn.ps1` does), wait for "server online", and only then use `run.ps1` without `-Restart`.
- **Every diff must build on Linux too** (the VPS's `install.sh` builds every diff in name order: portable C++).
- Never touch the owner's side project's `canary.exe` (memory `owner-engine-side-project`). Pick our processes by their
  full path.
- **Only free sources:** TibiaWiki through its API, tibia.com in the browser pane, raw GitHub. No Firecrawl or other
  paid tool without the owner's OK on a quote (CLAUDE.md "Paid tools"), and every subagent's prompt says so.
- **Search traps** (lesson L19, seen again 2026-10-15): the Grep tool rooted at `server` finds NOTHING (the root
  `.gitignore`); search `server\data`, `server\data-otservbr-global` and `deploy\out\canary-build\canary\src` apart, or
  use PowerShell `Select-String`. In PowerShell, `$t` and `$T` are one variable.
- **The daily save:** both local servers stop at 06:05 (`globalServerSaveShutdown`) and nothing starts them again on
  this PC: no long run across 06:00 (L79).

## At the start

1. Title your session "LunarisOT engine chat N: house data, VIP, Market and engine findings". Read out the owner's open
   to-dos briefly (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row: files `deploy/canary/fixes/n*.diff`, your tests and
   their runner rows, your rows in PATCHES, LAUNCH-PLAN and LESSONS; uses: server 2 in windows agreed with the chats
   on the board, both servers for installs (restarts announced), throwaway databases and exe copies for the save tests
   (part A), Bot Tester 1-3 only with their lanes' OK, never the owner's Test Character (id 1724).
3. Message the chats your work touches (CLAUDE.md section 2's format): every chat using server 1 or 2 (playtest chat
   A ran its quest regression on both on 2026-10-15); the Lua chat if it runs (it changes the datapack's money and
   trade scripts: your (170), (172) and the Store routes touch the same paths); the VPS deploy chat if it runs (its
   bundle copies every `.diff` in the folder, uncommitted ones too: the release build chat's finding (12)).
4. Read:
   - `CLAUDE.md`; `deploy/LESSONS.md`'s index and L01-L05, L17, L19, L58, L71, L75, L77, L78 and L79;
     `deploy/QUALITY-STANDARDS.md` (the Critical class, the race tests);
   - memory `canary-engine-pitfalls` (its last block: engine chat M's part D), `quest-bot-testing`,
     `tibiaot-project-basics`, `outside-ai-review` (race tests with a second database connection);
   - the tracker rows "Findings (engine chat M, 2026-10-14)" (every item named below), "Findings (engine chat K,
     2026-10-07)", "Findings (the livestream viewer chat ...)", "Findings (the reward wall chat ...)" and the
     "House bid rules" row; engine chat M's session-log row (2026-10-14), its part H: the last runs on 54293390;
   - `deploy/PATCHES.md`, engine chat M's rows (m01-m27): what each changed and how its test works;
   - engine chat M's tests as patterns: `deploy/tests/em19_failed_start.ps1` (a copy of the exe in a folder of its own,
     a throwaway database per run, failure cases A-D), `em_gold.ps1` (a real client, "Gold Tester", and the server
     tests it runs), `em16_login_logs.php` (a PHP game client), `deploy/tests/pr_client.php` (the client's requests),
     `p2_coins_one_step_locker.php` and `p5_astra03_r3.php` (a second database connection holding a row).

## Part A: the house data (Critical class)

1. **(184) A failed house save commits its DELETE:** `IOMapSerialize`'s house items save runs `DELETE FROM
   tile_store`, then returns false when an INSERT fails for any reason but a lost connection, and
   `DBTransaction::executeWithinTransaction` commits whatever its callback returns. Fix as the finding proposes
   (`executeWithinTransactionRollbackOnFailure` for the house items and house info saves) after reading every caller.
   Test it the em19 way: a throwaway database, an INSERT made to fail (a trigger or a constraint on the copy), the save
   run, the rows still there; on the build before they are gone.
2. **(202) A failed or empty read of the house data at start-up:** `IOMapSerialize::loadHouseItems` takes a failed
   `SELECT` (or a NULL result) for an empty table, and `Map::loadMap` ignores `loadHouseInfo`'s false; the first save
   then rewrites `tile_store`, `house_lists` and the owners from empty houses. Decide with a review what a failed read
   must do (stop the start, as m19 does for a missing main map, is the likely answer) and how an EMPTY table (a new
   server) stays allowed.
3. **(195) `Database::storeQuery` gives no word when a SELECT that ran has no result set**, so callers read a failure
   as "no rows" (the base of (202)). A shared hot path: its own change, its own regression (every engine suite test and
   the systems suite), and a count of the `[error]` lines it adds on the normal runs (L17).
4. **(203) A failed start can hang instead of exiting** (Medium, upstream's race that m19 made reachable for a missing
   main map; seen once in four runs of `em19_failed_start`'s case C): `Dispatcher::shutdown` wakes the dispatcher's
   loop before `ThreadPool::shutdown` marks the pool stopped, and the loop can wait again with no time limit
   (`timeUntilNextScheduledTask`), so `pool.reset()` never returns. Make the race certain in a test first (a script
   scheduling a far timer, then a failed start), then wake the loop after the pool is stopped or bound its wait.
5. The adversarial review of part A covers them together: a crash between the DELETE and the INSERTs, a lost
   connection mid-save, a save during a failed start, two saves at once, a failed start that must exit.

## Part B: the VIP code (upstream's, found by the review of 00-upstream-4149)

1. **(190) High: one VIP edit can run 255 database writes on the game loop:** at most as many ids as a player may have
   groups, no duplicates, no ids already set, one `INSERT IGNORE`. Test: a crafted 0xDE packet (pr_client.php has a
   VIP group rename request from part G: add an edit request) with 255 copies of one id: one write, no `[error]`.
2. **(191)** lengths cut to the columns' sizes; **(193)** default groups not editable, free accounts' group limit;
   **(192)** the ids' drift: test a relog with VIP groups first (the finding says it is read from the code, not checked
   in the database).

## Part C: money and items (Medium)

In order: (170) the Bosstiary slot without the money (check the coins and the bank first; L78: the check reads what the
charge takes); (201) a Market sell offer takes the items before it knows they are all there (count first, refuse
before removing any; "Fee is greater than player money" gets a word), and with it the rest of (171): the Market's fees
ignore `removeMoney`'s answer (stock `game.cpp` 10463 and 10473; a funds check just before, so nothing is free today:
make the answer count); (180) the moved-item handlers get the removed
original for a whole stack (pass the moved item; the Secret Library's turtle; read both handlers of `player.lua` and
quest lane 2's `moved_items.lua`, and tell playtest chat A, who owns quest scripts today); (173) the Store routes
(a)-(e) (one diff per route that can be tested); (216) the one-bid-per-account refusal (by reading: load or compute the
account's bid; fix the GM check's queries in `deploy/GM-HANDBOOK.md` 47 and `deploy/LAUNCH-DAY.md` 301 with their
owners' OK, or record it); (176) the stackable search's index; (175) the equip hotkey and Store items; (179) the
`[error]` when a player cannot pay an NPC (a warning, L17); (207) the two sale prices and the gold pouch; (208)
`ProtocolGame::AddShopItem` with `Npc::isShopEntryShown`; (200) a browse opens the Market away from a depot; (198) the
offer limit's message (🛑 real Tibia's words first).

## Part D: the Low engine findings

(188) a key holding a NUL byte; (196) the session key in a failed query's log; (204) a stop during start-up; (209) a
joined viewer that stays when the dispatcher is late; (214) the login of the streamer's own account during a viewer's
join (from the read-through of the livestream viewer chat's (4)); the livestream viewer chat's (3) (with a client
test); (210) the reflection cap before the reflected hit's own buffs, and K's condition-tick note (owner D110: the cap
stays); (211) `Zone:subtractArea` at run time; (212) a creature placed on a floor change; (215) the build scripts'
shared folders and partial installs; (181), (185), (186); engine chat K's (9) (an AddressSanitizer build of our own: 🛑
OK first; the MSVC one is installed); the reward wall chat's (17) (with death.lua's owner) and J's (66) (a wheel-ready
character). Record what you do not fix, with the reason, where the finding is.

## Part E: install, regressions, records, hand-over

1. The final build on both servers (agreed windows; announce every restart), the engine suite (`engine-suite.ps1
   -WithRestarts`), the systems suite, and the quest groups that pay, sell or reward (`quest-regression.ps1 -Only
   km,gd,tt,pm`), each log read for new `[error]` lines.
2. The soak test (`scripts/soak-test.ps1`) once the owner has paused the side project.
3. Records: the tracker's findings struck or recorded, the session log, lessons for anything that slipped, memory
   `canary-engine-pitfalls` for engine behaviour learned, the board row to "Finished".
4. Name the next chats with model, effort and prompt (CLAUDE.md, D103).

## Added 2026-10-15 by the quality backlog chat

For you, in `deploy/LAUNCH-PLAN.md` "Findings (the quality backlog chat, 2026-10-15)": (2) the bank's full-backpack refund
logs a warning on a normal action (`bank.cpp:181`); (8) `House::transferToDepot` makes a fresh offline copy of another
owner per item and saves each (`house.cpp:339`); (6) house rent is now Lua's own table and one statement (04cdba1e),
and a start that frees a house saves before it ends (Canary's inline `Map::save` pattern); your (184) and (202) stay the
engine's: the rent pass skips its save when `tile_store` has rows and no house holds an item. `death.lua`'s guild war
block changed in 28d5f89c, outside the reward wall chat's (17).

## Added 2026-10-16 by the second quality backlog chat

The second quality backlog chat could not reach you (you were not running) and left these for you in
`deploy/LAUNCH-PLAN.md` "Findings (the second quality backlog chat, 2026-10-15)":

- (2): **a worn timed item that expires may take its skill off twice** (read from the code, not run):
  `Decay::internalDecayItem` (`decay.cpp` 175-210) subtracts the item's skills and stats from whoever holds it when its
  `decayTo` is not 0, then `transformItem`'s de-equip (`movement.cpp` `DeEquipItem`) subtracts them again; for one in a
  backpack it subtracts a skill never given. Prove it first on server 2: wear the resting enchanted werewolf helmet
  22115 (it becomes 22130), read `getEffectiveSkillLevel(SKILL_AXE)`, let it expire (a short duration), compare; then
  the same with it in the backpack. `deploy/tests/qb2_decay_server.lua` shows how to put it on GOD's empty head slot.
- (3): **`item:decay(id)` with an argument rewrites the item type's `decayTo`** for every item of that type
  (`item_functions.cpp`, `luaItemDecay`); sweep the datapack's callers that pass one (or leave them to the Lua fixes
  chat).

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (6): forge history loaded whole at login; a failed history save aborts the player save; results lose attributes.
- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (15): the server takes a convergence fusion's core options from a modified client.
- `Findings: left for later from the wheel review (2026-10-04)` (7): a gem row edited in the database indexes arrays unchecked.
- `Findings: left for later from the wheel review (2026-10-04)` (8): `removeItemCountById` can take fragments in part before failing (a07 refund misses them).
- `Findings: left for later from the wheel review (2026-10-04)` (15): a character at 0 maximum health stays dead but online.
- `Findings (the quality gate chat, 2026-10-15)` (9): the generated globals need a rerun after an engine update (Low).
- `Findings (engine chat M, 2026-10-14)` (174): a house square that changes floor may let a Store item out (Low).

## Added 2026-10-16 by the Sol steward chat for T1

The outside model Sol read our engine diffs (track T1, report only). The evidence is in
`deploy/reviews/sol/t1-verdicts-r1.md`, Sol's traces and recipes in `t1-findings-r1.md`, and its proposed diffs in
`t1-patches/`. The items are in `deploy/LAUNCH-PLAN.md`, Phase 6, "Findings (Sol T1, 2026-10-16)":

- **(1) Critical, in your part A beside (184)** (the owner, 2026-10-16). A player's save clears its storage dirty sets
  (`savePlayerStorage`'s `clearDirty`) and its forge-history queues before the commit. A failure in `savePlayerKV` or
  in the commit rolls them back, and no later save writes them again, while the items are written: a quest's reward can
  stay while its flag returns.
  - Sol's `t1-patches/T1-01.diff` (acknowledge after the commit, online players only) is right for the storages.
  - Before you use it, make the forge-history insert idempotent. Because of `unique_player_done_at`, a commit whose
    reply is lost would otherwise fail every later save of that player.
  - Write in its PATCHES row that `toggleSaveAsync` stays false.
  - Test it as (184), on a throwaway database:
    1. a trigger makes the final key write fail with an error that is not a refused row;
    2. the same in-memory player is saved again, and the rows are read (old build: the item without the flag; new:
       both);
    3. then a failed commit, and the same history queue saved twice.
- **(2) Low (hardening), part D:** `Teleport::checkInfinityLoop` never returns for A->B->C->B. Our maps have no such
  cycle today (2,766 teleports checked); a map edit or a GM's destination command could make one. Sol's `T1-02.diff`
  is right.
- **(3) Low (hardening), part D:** an item can bounce through a hole or a ramp between two teleports
  (`Tile::queryDestination`), which the loop check doesn't follow. A depth guard in `Teleport::addThing` covers it.
- **(4) Low, part D:** `players.onlinetime` counts the session again at every save (nothing reads it today).
- **(5) Low, part D:** a depot over its limit refuses moves between its own boxes. Decide with i05's rule; a change of
  what players may do is the owner's.

Sol's two PHP checks only test the source's shape: they fail on any other correct fix, so they are records, not tests
for a runner. Sol's original commits are in `C:\Users\svega\TibiaOT-sol-t1` (branch `sol/t1-20261016`), kept until you
are done (the owner, 2026-10-16).

## Added 2026-10-16 by the Lua fixes chat

- **The client's own report window reaches no script** (the wording review's (28), corrected 2026-10-16): our engine never
  reads packet 0xF2 (`protocolgame.cpp`:1539 is commented out, no diff of ours reads it), so a right-click "Report
  Character Name" is dropped. The Lua side is safe since 1d6e3441 (`Player:onReportRuleViolation` takes only a name of
  letters and spaces). Ask the owner: read 0xF2 (a small diff) and let the Lua side send the report to
  `lunaris_player_reports` (the `!report` list), or leave it off (the Server Rules point to `!report`).

## Added 2026-10-21 by the cloud steward for T2

From the cloud T2 round (`deploy/reviews/cloud/t2-verdicts-r1.md`; the tracker's Phase 6 row "Findings (cloud T2,
2026-10-21)" (17), (18)):

- **(17) A cached "absent" in `KVStore::get`** (the owner's choice, 2026-10-20; engine chat M's (2), struck for the
  potion only). `src/kv/kv.cpp` keeps only a value it found, so every read of a key never set is a synchronous `SELECT`
  on the game thread. Cloud T2-01 (a39093e9) seeded the four keys of ours read on hot paths (the daily reward streak,
  read every second per fed player by `ConditionRegeneration::executeCondition`; the Store inbox allowance; the VIP flag;
  the monk's attack bonus), but no script can seed every key the engine reads (the Bosstiary's `boss.cooldown.<race>`,
  `protocolgame.cpp` 10231). Its care points: k04's removals, j02's evictions, m10's changed keys, a key another
  thread sets meanwhile (j02). Medium (cost at launch scale).
- **(18) `Bank.transfer` pushes nothing for a receiver that cannot be loaded** (`bank_functions.cpp` 89-93: a Lua script
  error logged, no value pushed): push `false`. The Lua side (`Player.transferMoneyTo` checking the answer) is the
  third quality backlog chat's (3). Low.

## Added 2026-10-21 by the website stability 2 chat (a guild deleted on the website while the game holds it)

From the tracker's Phase 5 row "Findings (cloud T4, 2026-10-21)" (12) and the adversarial review of 9f4893bc. Since D119
the website deletes a guild only with an empty bank and no member in `players_online` (one conditional `DELETE`); a
death no longer takes a character off that table (f965260a). The engine still has moments when a member plays or the
guild is loaded with no row saying so, and then a deposit is lost at the guild's save (`IOGuild::saveGuild` writes
`UPDATE guilds SET balance = ... WHERE id = ...` and ignores that no row matched):

- **The logout:** `ProtocolGame::logout` runs the logout events first (`tibiaot_players_online.lua`'s async `DELETE`),
  then `removeCreature` -> `Player::onRemoveCreature` -> `guild->removeMember` -> `Game::removeGuild` -> `saveGuild`,
  synchronously: the async delete can commit before the guild's save (milliseconds).
- **The login:** `iologindata_load_player.cpp` (about 415-418) loads the guild and `addGuild`s it before the login
  event's async `INSERT` lands (milliseconds).
- **A transfer into a guild nobody plays in:** `Game::getGuild(id, true)` loads it, the bank credits it, `Bank::~Bank`
  saves it: a website delete in between loses the transfer.
- **Proposed:** `saveGuild` logs an `[error]` with the guild id and the balance when its `UPDATE` matches no row (the
  evidence of every case above survives); the lasting fix is the deletion done by the engine (the website queues a
  request; the engine deletes a guild only when `Game.getGuild(id)` is nil, on the dispatcher, where logins and bank
  moves also run). Low (narrow windows; the money case's main path is closed on the website).
