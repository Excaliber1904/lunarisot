# Prompt: engine chat M (gold and items first, then every engine finding waiting for "the next engine chat")

Written 2026-10-14 by the engine prompt chat ("LunarisOT next engine chat: prompt file") at the owner's request: the
prompt for "the next engine chat", finding (110) first, and the owner's words of the same day, "work together properly
to make sure proper coordination and no conflicting work". Quest lane 2 had drafted a prompt for the same chat at the
end of P0-F; the owner chose one prompt, this one, and its parts on (110), (101), (120) and (145) are carried in here
("found by quest lane 2 (P0-F)"). Why this chat now:

- **A Critical gold duplication has been open since 2026-10-08** (tracker finding (110)): the engine pays a payment's
  change twice when part of it does not fit. Every NPC shop, the bank, the Forge, imbuements, prey, charms, the wheel,
  Market fees, house rent and `player:removeMoney` go through it. It must be fixed before the beta (Sat 14 Nov) and
  before live payments (Fri 30 Oct).
- **About 30 more engine items wait in the tracker for "the next engine chat"** (or "an engine chat"), and playtest
  chat C handed over eight more on 2026-10-14, (146)-(154) without (152). One of them is High: (153), the spawn checks
  at a 150% spawn-rate event. The engine prompt chat collected them on 2026-10-14 and checked each against
  `server\src` and the diffs in `deploy\canary\fixes` (C's eight excepted: C traced those). All are still open,
  and none is fixed by our diffs (three of engine chat J's (66) log lines even come from our own `a01`). Their
  `file:line` references are below; an independent review checked them the same day. Read the tracker's own text of
  each before you build on it.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. This is C++ in the money, item and save paths: the Critical class,
  where a wrong fix duplicates or destroys gold and items. It also needs judgement on what real Tibia does. Use
  Fable 5.1 only for one step that stays unsolved after a real try at max (a cause nobody can find, a race), and only
  for that step: the owner switches the model picker and back (memory `chat-prompt-kickoff`).
- **Order:** after playtest chat C's engine work. Its `l02` (respawn) is committed (814a8d2d, 2026-10-14 17:17; 89
  diffs, exe 79C7FE86). It is installed on server 2; server 1 was to follow after quest lane 1's tests at about 17:30
  (a snapshot of 2026-10-14, 17:20). C sends "installed" for both servers. Your diffs build on 814a8d2d or later. Build
  nothing while another chat's diff sits uncommitted in `deploy\canary\fixes`: `build-canary.ps1` would build it into
  yours (the livestream viewer chat's finding (8)).
  - **Side by side with:** the two quest lanes (lane 1 on server 1, lane 2 on server 2), playtest chats A (datapack)
    and B (client), client chat 4, the passwords chat (no engine change: its prompt leaves the engine alone), the
    two-handed weapons chat (datapack only) and the VPS deploy chat.
  - Message the chats that use servers 1 and 2 before every engine install: both servers restart.
- **Owner:** about 5 minutes at the start: one question, the reflection cap. Later, only these:
  - a 🛑 where part A's research leaves a choice: change that does not fit, if real Tibia differs from Canary; a full
    backpack's inner bags, if the sources disagree or say nothing;
  - a 🛑 before any change to words players see (part D8);
  - pausing my side project before each soak test (checkpoint 1, part H);
  - an OK for anything this file says needs one (a PageHeap test, an upstream port larger than a few lines).
- **Estimated work:** about 24-32 h:
  - Parts A-C, the before-the-beta set: 16-21 h. It ends at checkpoint 1, an install on both servers.
  - Parts D-G: 6-9 h.
  - Part H, the regressions and records: 2 h.

  If the chat must stop at checkpoint 1 (its context grows long, or the owner says so), it hands over as part H says,
  and a continuation chat starts at part D with the second kickoff below.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as ENGINE CHAT M. Read deploy/ENGINE-NEXT-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats that use the servers, the reading list, then my one question). Build nothing until playtest chat C's l02 is committed and installed. Then do parts A to H in order, with the install at checkpoint 1. Find the cause before fixing, prove each bug with a test that fails on the old engine, commit each fix with its test before the next, get an adversarial review before every engine commit, and agree every server window, engine install and restart with the chats that use the servers. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

**Only if engine chat M stopped at checkpoint 1**, a continuation chat (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as ENGINE CHAT M, from part D. Read deploy/ENGINE-NEXT-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section, then read the tracker's session-log row of engine chat M for what is done and what it handed on. Do parts D to H in order with the same rules: a test that fails on the old engine first, one commit per fix with its test, an adversarial review before every engine commit, every install and restart agreed with the chats that use the servers. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`):

- Canary v3.6.1 with our own engine diffs: `deploy/canary/fixes/` (89 on 2026-10-14, the last playtest chat C's `l02`
  in 814a8d2d), built by `deploy/canary/build-canary.ps1`. `server\src` is the stock source; the patched tree is
  `deploy\out\canary-build\canary\src` after a build;
- client 15.11: the Lunaris Client is the one client we ship and fix (owner D104); CipSoft's Standard Client is a
  reference only (don't break its login on purpose; no effort on its own problems);
- the OTServBR real map, our MyAAC website, our Go login server, MariaDB;
- live payments from Fri 30 Oct, the beta on Sat 14 Nov 2026, the launch on Sat 12 Dec.

This chat, **engine chat M**, fixes the engine bugs that lose or duplicate gold and items. Then it fixes the saves, then
every other engine finding the tracker holds for "the next engine chat", in order of severity.

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules for engine work** (D65: C++ only where Lua, the datapack or config can't do it properly, done the safe way;
`CLAUDE.md` section 3):

- One small diff per fix in `deploy/canary/fixes/`, made with `deploy/canary/make-fix.ps1`: `-Start -Name <name>
  -Files ...`, edit the work copy, then `-Name <name>`. Never edit `server\src` itself.
- Build with `deploy/canary/build-canary.ps1` into `deploy\out\canary-build`, never over a running server.
- **Before every build:** `git status -- deploy/canary/fixes` lists only your own uncommitted diffs. The build applies
  every `.diff` there. Another chat's uncommitted diff is moved out only after you agree it by message; never delete
  one.
- Protocol 15.11, the saves and the database stay compatible; the Lunaris Client keeps working (the Standard Client:
  its login only, D104).
- Per diff:
  - a PATCHES row (`deploy/PATCHES.md`, "Our own engine build": a new paragraph "Engine chat M's fixes" after playtest
    chat C's);
  - the tracker's finding struck through where it is, with "fixed by engine chat M in <commit>, test <name>, <date>"
    (the owner's standing OK, CLAUDE.md section 2);
  - a test in a runner.
- Keep the exe before as `server\canary-before-<name>.exe` (the rollback).
- **Names:** the letter is `m`: `m01`, `m02`, ... (2026-10-14: `l` is playtest chat C's, `f` the livestream viewer
  chat's; no `m*.diff` exists). Check the board and `ListAgents` that nobody else takes `m`. An `m` diff sorts after
  `l02` and before `rw01`; a fix of lines another fix changes must sort after it. Upstream ports are
  `00-upstream-<number>.diff`.
- **Every diff must build on Linux too.** The VPS's `install.sh` builds every diff in name order
  (`deploy/linux/build-canary.sh`; engine chat K's prompt `deploy/ENGINE-BETA-LINUX-CHAT-PROMPT.md` part C shows how it
  was checked). Keep to portable C++, and tell the VPS deploy chat which diffs are new.
- Never touch my side project's `canary.exe` (memory `owner-engine-side-project`). Pick our processes by their full
  path.
- **Only free sources:** TibiaWiki through its API, tibia.com in the browser pane, raw GitHub. No Firecrawl or other
  paid tool without my OK on a quote (CLAUDE.md "Paid tools"), and every subagent's prompt says so.
- **The line numbers below are `server\src`'s** (v3.6.1 as released, checked 2026-10-14). Our diffs move some of them:
  find each function in the patched tree before you edit, and read the diffs that touch its file
  (`Select-String '^\+\+\+ b/' deploy\canary\fixes\*.diff`).

## At the start

1. Title your session "LunarisOT engine chat M: gold, items and engine findings". Read out my open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** `deploy/canary/fixes/m*.diff`; the upstream ports of part G; `deploy/canary/build-canary.ps1` and,
     for its test, `make-fix.ps1` (part E); your tests and their runner rows; your rows in PATCHES, LAUNCH-PLAN and
     LESSONS; `deploy/upstream/NOTES.md` (part G);
   - **uses:** server 2 for test builds, in windows agreed with quest lane 2 (it holds server 2's slot); both servers
     for the installs (restarts announced); a throwaway test character of your own (the pattern of
     `deploy/tests/eq_tester.php`, playtest chat C's: made and removed with all its rows); Bot Tester 1, 2 or 3 only
     with its lane's OK; never my Test Character (id 1724, memory `owner-test-character`).
3. Message the chats your work touches (CLAUDE.md section 2's format):
   - **Playtest chat C** ("LunarisOT C: equipment, /i, respawn"): wait for its message that `l02` is committed and
     installed, then build on that commit. Its `l01` changed `Player::queryAdd`, `Game::internalMoveItem` and
     `Game::playerEquipItem`: read `l01-failed-equip-moves-nothing.diff` before you touch `game.cpp` or `player.cpp`,
     and `l02-respawn-waits-for-players.diff` before `spawn_monster.cpp`. Its new engine findings are yours (parts A2,
     A5 and D11).
   - **Both quest lanes:** your server-2 windows, and every install, since both servers restart. Server 2 copies server
     1's exe at a `run.ps1 -Restart`: start server 2 on your exe without it (memory `quest-bot-testing`, "Server 2
     engine tests").
   - **The VPS deploy chat, if it runs:** its bundle takes the engine diffs from the working folder, uncommitted ones
     too (the release build chat's finding (12), Medium, its own). Agree that it builds a bundle only when
     `git status -- deploy/canary/fixes` is clean.
   - **Every other chat on the board that uses server 1 or 2.**
   - Run `git status` and `git log --since="6 hours ago"` on every file before you edit it.
4. Read:
   - `CLAUDE.md`. The index of `deploy/LESSONS.md`, then:
     - L01-L06 (the database, money, tests that changed the shared server);
     - L10 (prove a bug before fixing it), L17 (`[error]` only for real errors), L19 (tool traps);
     - L31 (tests that pass for the wrong reason), L32 (engine data produced by the engine);
     - L45 (`addMoney` adds only the coins that fit), L51 (two engine fixes unsafe in their first version);
     - L58 (build scripts into a scratch `-Out`), L61 (Lua bindings), L67 (an exchange that gave items back where they
       did not fit), L68 and L71 (the livestream);
   - memory:
     - `canary-engine-pitfalls`, whole: our build's diffs, moves, `addItem`/`addItemEx`, the full main backpack, money,
       the KV store and saves;
     - `tibiaot-project-basics` (the servers stop at the 06:05 save: never plan a suite across it), `quest-bot-testing`,
       `owner-engine-side-project`, `owner-test-character`, `no-implicit-downloads`, `track-unfixed-findings`,
       `vps-deploy-ops` (the Linux build);
   - `deploy/QUALITY-STANDARDS.md` 2.1, 2.6, 3.1, 3.5-3.7, 4.2; `deploy/quest-chats/BATCH-RULES.md` (bot tests);
   - `deploy/PATCHES.md` "Our own engine build": engine chat K's paragraph and playtest chat C's (how a diff is made,
     tested, installed and rolled back).
5. **🛑 One question for me (about 5 minutes):**
   - **Canary's 1% reflection cap** (my Owner to-do since 2026-10-07; engine chat K's research in Phase 6 "Findings
     (engine chat K, 2026-10-07)" (4)-(6)). Canary caps what a creature reflects at 1% of the attacker's maximum health.
     Two creatures rely on that cap: the Sand Vortex, and The Scourge of Oblivion for its whole fight. Fourteen reflect
     far less than their files say because of it. Real Tibia's reflection "can be much greater than 100%" (TibiaWiki).
     Ask:
     - **keep it for now, and fix its hole** (K's (5): a hit's second element skips the cap; part F). Recommended: no
       balance change before the beta, and the hole is a bug either way;
     - **or lift it as real Tibia:** a balance change that needs K's list done at once (the Sand Vortex's and Zarcorix's
       double reflection, the Scourge's stages, Leiden's figure). This chat records it as its own chat's plan (part F).
   - Anything your reading leaves open.

## Part A: gold, items, spawn checks (Critical, High, Medium): `game.cpp`, `player.cpp`, `spawn_monster.cpp`

### A1. The change paid twice (110), Critical, and the stack that loses its rest (101), Medium

**What we know.** Checked by the engine prompt chat in `server\src` on 2026-10-14. No diff of ours touches these
functions; `l01` changes other functions of `game.cpp`.

- **(110)**, found by quest lane 2 (P0-F), from the adversarial review of Fafnar's Wrath:
  - In `deliverChange` (`game.cpp`:2984-3010), when the first `addMoney` cannot place all the change for lack of room or
    capacity, a second `addMoney` with `FLAG_DROPONMAP` pays **the whole change again** (`:2997`). The coins the first
    call placed stay with the player.
  - Reproduced on server 2 on 2026-10-08 at 03:42:56 (the probe in the appendix). Bot Tester 1 carried one crystal coin
    and had 10.00 oz free capacity. It paid 950 gold with `player:removeMoney(950, 0, false)` and got 18,050 gold of
    change instead of 9,050: 90 platinum coins in the bag, 9,050 more on the floor.
  - Canary's log was silent.
- **(101)**, traced by quest lane 1 (P0-G) and again by playtest chat C (its C2), never run:
  - In `Game::internalAddItem` (`game.cpp`:2546-2630), into a Player, the answer of `queryMaxCount` is ignored when the
    cylinder is not an item (`:2573-2578`). The function merges or adds at most `maxQueryCount` of the stack and returns
    `RETURNVALUE_NOERROR`.
  - The rest is never added and never reported in `remainderCount` (`:2584-2614`): it is destroyed.
- **They meet** (read by the engine prompt chat, not run). With a full backpack that holds a partial stack of a change
  coin, part of the change is destroyed and counted as delivered. The player loses part of the change, or, when a later
  coin does not fit, gets part of it twice. The chain:
  - `addItemToCylinder` counts `placed = count - remainder` (`:3077`), and `addCoinStack` adds that up (`:3093`);
  - `Player::queryMaxCount` (`player.cpp`:4657-4728) adds up each container's room;
  - `Container::queryMaxCount` (`container.cpp`:637-664) counts only the room in partial stacks of a full container;
  - `Container::queryAdd` at a stack's index checks only the holder's capacity (`:590-622`).
- **Three more half-done states in `Game::removeMoney`** (read, not run):
  - the change is given before the coin is taken (`:3041`, then `:3045`), so a removal that fails after it leaves the
    player both;
  - a stack that fails after earlier stacks were taken returns "not paid" with that money gone (`:3167-3174`);
  - `deliverChange`'s failure path (`:3000-3007`, "INCONSISTENT STATE") keeps the coins it already placed.
- **Playtest chat C's (148):** past 65,535 items on a square, `Tile::addThing` drops an item silently, yet
  `internalAddItem` answers `RETURNVALUE_NOERROR` (its row; check whether it is the same lines).
- **Who calls it:** every payment with change goes through `Game::removeMoney`:
  - NPC shops (`npc_functions.cpp`), the bank (`bank_functions.cpp`, `bank.cpp`);
  - imbuements, the Forge, prey and hunting-task rerolls, charms;
  - the wheel (our `a06`, `a07` call it), Market fees, house rent;
  - `player:removeMoney` in scripts (Faloriel's flask).

**Do:**

1. **Prove it first on the engine the servers run, before your diffs:**
   - the probe's case (rebuild the appendix as a test in a runner);
   - the full-backpack cases (a partial platinum stack with room for 5, then a payment whose change is 90 platinum and
     50 gold; the same with a partial gold stack too);
   - (101) alone: a full backpack with a partial stack, then `player:addItem` of 100 gold coins. Check what arrives,
     what the call answers and what the log says.
2. **Find what real Tibia does with change that does not fit** (TibiaWiki, TibiaQA; free sources only, no Firecrawl or
   other paid tool): dropped at the player's feet (Canary's design, `FLAG_DROPONMAP`) or credited to the bank (what
   `npc.cpp` does with a sale's gold, and our Lua `pay` helpers, L45). If real Tibia differs from Canary, 🛑 ask me with
   your recommendation.
3. **Fix it as two diffs, in this order, each with its tests:**
   - **`m01` (101):** `Game::internalAddItem` never destroys part of a stack. It reports the part it did not place, or
     refuses the whole add before anything moves. Read every caller of both forms (`Select-String internalAddItem` in
     the patched tree; our `e09` and `e11` call it too) and check each against the new answer.
   - **`m02` (110):** `Game::removeMoney` settles the whole payment before it changes anything: the coins to take, the
     change, and where the change goes. Then it takes, then gives the change once. What the first `addMoney` placed
     counts; only the rest goes to the floor (or the bank, if I choose so in step 2). Never "change given, coin kept";
     never "not paid" with money gone.
   - Read the whole functions, their callers and what they call (CLAUDE.md "Upstream code we override").
4. **Tests** (CLAUDE.md section 4's six paths). Count the total gold before and after (carried, on the player's square
   and in the bank): never more, never less. Cover:
   - the probe's case;
   - nothing fits (all on the floor), all fits, exactly enough capacity;
   - a full backpack with a partial stack of each coin;
   - a full backpack and no stack; a change of more than 100 coins of one kind;
   - the floor square at its item limit;
   - a relog after;
   - at least two real paths: an NPC shop purchase through the engine's buy path and a bank deposit or transfer. The
     buy path is `Game::playerBuyItem`, the client's 0x7A. None of our test tools sends it yet: C4b's scripted client
     `deploy/tests/pr_client.php` sends the Market's 0xF6 for "buy". Add an NPC-buy request there (tell playtest chat C,
     which added `equip`), or drive a real Lunaris Client as `eq_moves` does;
   - the log clean.

   `Game::removeMoney` runs on the dispatcher and the bank balance lives with the online player, so no second database
   connection is needed. Say so in the test's header.
5. **An adversarial review before each of the two commits:** a reviewer subagent gets CLAUDE.md section 3 and the diff,
   and is asked to break it. Free sources only: say so in its prompt. Ask it to try:
   - other coin mixes, two payments in one tick;
   - a container as the paying cylinder (not a player);
   - capacity at the limit, a stackable split, a relog, a crash between taking and giving.

   Fix or record what it finds.

### A2. The spawn checks at an event's spawn rate (playtest chat C's (153), High, with its (154))

- **What we know** (playtest chat C, 2026-10-14, read in the code; the numbers as C gave them, the text in its row):
  - **(153), High, upstream:** at an event with a 150% spawn rate (`events.json`'s Double Bestiary, first on
    2027-01-01), `SpawnMonster::addMonster`'s greatest common divisor of the spawn intervals (`spawn_monster.cpp`,
    `this->interval = gcd(...)`, with no minimum) drops to 1-6 ms for 111 spawn elements. Those checks then run every
    few milliseconds for hours, and since `l02` each one also searches for players.
  - **(154):** a spawntime of 54,784 s overflows `scheduleInterval * 100` (one Dryad at 33176,32049,10).
- **Do:**
  1. Prove (153) first on the engine before your diff: a test at rate 150 that reads a spawn element's interval, or
     counts its checks in a minute.
  2. Fix: a minimum check interval (C suggests 1 s), as its own diff after `l02`. Then (154): its own diff, or the
     same one if it is the same lines.
  3. Test every rate our events use (`events.json`: 150, 200, 500) and the boosted creature's 2x. `up4080_respawn` and
     C's respawn tests stay green.
  4. It must be installed before 2027-01-01, and before any event with such a rate is turned on.

### A3. A full main backpack hides its inner bags (120), Medium

- **What we know** (found by quest lane 2, P0-F; read in the code, met by the Phase Regalia's review):
  - For a non-stackable item given "anywhere", `Player::queryDestination` (`player.cpp`:4809-4811) skips a full
    container with `continue` before it adds that container's bags to the search (`:4822-4826`). Stackables do search
    inner bags (`:4831-4860`).
  - So `player:addItemEx(item, false)` answers "not enough room" while inner bags have room, and `player:addItem`
    (OTServBR's NPC rewards) drops the item on the floor.
  - It is the root of playtest chat C's `/i` bug, worked around in Lua (8e6caccb: `create_item.lua` places stacks
    itself).
- **Do:**
  1. First find what real Tibia does when an item is given or bought while the main backpack is full but holds a bag
     with room (TibiaWiki, the TibiaQA archive, players' accounts; free sources). If real Tibia fills the inner bag, fix
     it (one diff). If it does not, change nothing and record what you found. If the sources disagree or say nothing,
     🛑 ask me with your recommendation.
  2. Tests: a full main backpack holding a bag with room, through `addItemEx`, `addItem`, an NPC purchase and a quest
     reward; bags inside bags; everything full (refused or dropped as before). Playtest chat C's `gi_create_item` must
     stay green. Our quest exchanges that give first and take after (L67) stay right either way.

### A4. Store items dropped outside a house (the reward wall chat's (11)), Medium, to confirm

- **What we know** (read from the code by the reward wall chat, not tried in the game):
  - `Game::checkMoveItemToCylinder`'s branch for a square (`game.cpp`:2258-2279) checks a Store item only when it comes
    from a container (`:2261`).
  - A Store item can move into any slot (the player is neither a container nor a square). From a hand or a slot it can
    then be dropped on any square outside a house, and another player can pick it up: "cannot be traded" is bypassed.
- **Do:**
  1. Prove it with a test: a Store item from the Store inbox to a hand, then onto a square outside a house.
  2. Check real Tibia's rule for Store items in hands, on the floor and in houses.
  3. Fix: one small diff that checks moves from the player's slots too. Read `l01`'s changes to
     `Game::internalMoveItem` first: the same file, the next function.

### A5. Playtest chat C's other engine findings (2026-10-14)

- C's items, with the numbers C gave them (read each in its row "Findings (C: equipment, /i, respawn)" first):
  - (146): the `onItemMoved` event fires after a move that failed. `Game::playerMoveItem` runs the event and the
    callback whatever `internalMoveItem` answered (`game.cpp`:2141-2142). The Secret Library's turtle handler reacts to
    it;
  - (147): a trade's second move is not checked: nobody reads the answer of the second `internalMoveItem`
    (`game.cpp`:5789; C's `:5858` is the patched tree's); test-adds guard it;
  - (148): the 65,535-item square (A1);
  - (149): an equip exchange onto a teleport or a trash square as the source (Low);
  - (150), suspected, not run: `Monster:setSpawnPosition` does not attach the monster it was called on, so the spawn
    makes a second one at its first check;
  - (151): the equip hotkey refuses a bow while a shield is worn. It is my call: leave it unless I decide.
- Take the ones that can lose or copy items here, with their own diffs and tests. The others go to part D11.

## Part B: saves (Medium): `iologindata*.cpp`, `save_manager.cpp`, `kv*`, `database.cpp`

### B1. An offline save resets a player's Exiva settings (C4's (15))

- **What we know:**
  - `loadOnlyDataForOnlinePlayer` (`iologindata.cpp`:187-193) loads the Exiva restrictions only for an online load
    (`:172-175`), while `savePlayerFirst` saves them at every save (`iologindata_save_player.cpp`:203).
  - So any offline save writes the defaults over the player's own: the reward chest's offline participants, a Market
    sale to an offline seller, `Game.getOfflinePlayer` with a save. Five flags go back to "allowed" and both lists are
    emptied.
  - Found by `pr8_drop` (Bot Tester 2's flags went from 3000 to 3001).
  - `j02` changes the function after it: read `j02` first.
- **Do:**
  - Save them only where they were loaded (one diff).
  - Check the same class for the other online-only data (the forge history, the Bosstiary, what `loadPlayerUpdateSystem`
    sets): does an offline save write their defaults too? Fix it in the same diff if it is the same rule, or record it.
  - Test: an offline save keeps flags that differ from the defaults; an online save still writes them.

### B2. The server save writes the keys of a player whose own save failed (engine chat K's (1), with J's (48))

- **What we know:**
  - `SaveManager::saveAll` (`save_manager.cpp`:28-97) saves the players, logging a failure (`:40-67`). Then `saveKV`
    (`:208-218`) writes every key in memory, whatever its owner.
  - So the next server save writes a failed save's keys without that save's items. After a failed logout save the split
    stays: a wheel gem written, its gold not.
  - J's (48): the hourly save also rewrites the keys a player's own save already wrote (`j02`).
- **Read first:** our KV diffs own these paths now: `j02` (a player's keys saved with the player), `k01`, `k02` (the
  savepoint), `k04` (removed keys) and `a08` (the wheel's keys). The save path (`saveOwnerKeys`, `snapshotAll`,
  `KVSQL::saveAll`) is theirs, not stock.
- **Do:**
  - The server save leaves out the owners whose last save failed until their next good one (K's idea; one diff).
  - Measure (48) and say whether skipping clean player keys is safe.
  - Read L51 first: before taking anything out of memory, find who reads it.
  - Tests: a failed player save (`k02`'s test trigger answers 1114, "the table is full") then a server save: the
    player's keys are not written without its items. The next good save writes both. A crash between them
    (`j02_crash`'s pattern).

### B3. A reconnect inside a transaction (engine chat J's (46))

- **What we know:**
  - Canary sets `MYSQL_OPT_RECONNECT` (`database.cpp`:63). After a reconnect in the middle of a save the rest runs in
    autocommit, and the rollback undoes nothing.
  - `k02` made the keys' part fail the save (`RELEASE SAVEPOINT` checked); elsewhere in a save it still happens. Very
    rare (the database is on the same machine).
- **Do:**
  - No reconnect while a transaction is open: the save fails and is retried at the next one (one diff).
  - Test: `k02_lost_connection`'s pattern (a second connection's `KILL CONNECTION` while a trigger sleeps), at another
    statement of the save.

### B4. Low, the same files (only if small)

- J's (47): `KVSQL::loadPrefix` uses `LIKE` without escaping `_` and `%` (`kv_sql.cpp`:45-48). No scope of ours has one
  today.
- K's (2): a key never set is read from the database every time (`kv.cpp`:89, in `KVStore::get`; `k01` adds lines
  inside it and `j02` changes the lines after it). Only after the check K asked for: a write to `kv_store` from the
  website or a script must still be seen (L51).

## Part C: send-back gates and the teleport guard ((145), Medium by reading)

Found by quest lane 2 (P0-F, GD3's adversarial review). Upstream Canary's teleport guard (`shouldBlockTeleportRate`,
`game.cpp`:190-225, called from `Game::internalTeleport` at `:3409`) refuses a creature's teleports past a burst or a
sustained limit, and every one for a while after: `teleportTo` answers false. 187 calls in 120 movement scripts send a
player back with `teleportTo(fromPosition)` and ignore the answer (searched 2026-10-14 in
`server\data-otservbr-global\scripts` and `server\data\scripts`). A player who steps onto such a gate about three
times a second might stay on it and walk on.

1. **Measure first:** can a real player reach the limit on a send-back gate (walking speed, haste, the step delay after
   a teleport)? Test with real steps on a test server, not by reading. If not, record that with the numbers and stop.
2. If yes, recommend one way, with its test:
   - a guard that never refuses a teleport back to the square the creature just left (one diff);
   - or a shared Lua helper (teleport, else a step with `Creature:move`, which the guard never refuses) and a sweep of
     the gates that guard progress. Grave Danger's fire walls show the pattern
     (`scripts/quests/grave_danger_quest/movements_cobra_mini_bosses.lua`, `leave`, 864c153b).

## Checkpoint 1 (after parts A to C)

The money, item, save and gate fixes reach the servers together:

- Build, then install on both servers: announced, the exe before kept.
- Run `deploy/tests/engine-suite.ps1 -WithRestarts` (announced: it stops, kills and restarts server 2), so the save
  crash tests `j02_crash` and `k02_crash` run after part B. Then `systems-suite.ps1`; their bot snapshots must say SAME.
- Run the quest regression's groups that pay, sell or reward: `quest-regression.ps1 -Server 2 -List` shows them; at
  least `km`, `gd`, `tt` and `pm`.
- Run the soak test (`scripts/soak-test.ps1`, D65). It uses server 1, Bot Testers 1-10 and GOD, who spawns monsters
  and saves the world. Agree a window with quest lane 1 and the bots' lanes first, and ask me to pause my side project
  first (memory `owner-engine-side-project`).
- Read the Canary log from each run's start: any new `[error]` fails the run.
- Commit the records of parts A-C, and give me a three-line note on what changed.
- If the chat must stop here, it hands over as part H says (board, tracker, the next chats), and the continuation
  kickoff at the top of this file starts part D.

## Part D: the Low engine findings (in this order, one small diff each unless they share lines)

1. **Logs that say `[error]` for normal actions (L17):**
   - X-07 (Astra 04 round 3's (1)): a game login whose session ended or expired. That is normal after Log Out
     Everywhere, a password change or 24 hours on the character list. The lines are `f03`'s line in `iologindata.cpp`
     (stock `:29`, rewritten by `f03`) and `account.cpp`:295-296. Make them a warning, or no line.
   - S2's (9): the Market's refusals for an item without a ware id. A browse answers nothing (`game.cpp`:9981-9983); a
     new offer logs an error and tells the player nothing (`:10375-10377`, `:10410`). Make it a warning and a message
     to the player.
   - The quality review's (15): `WeaponProficiency ... Invalid weapon ID: 0` (`weapon_proficiency.cpp`: `:591`,
     `:648`, `:666`, `:684`, `:719`, `:827`, `:1237`; find which ones a normal action reaches).
   - J's (66): the wheel suite's six refused actions (routed to the review night), if small. Three of them come from
     our own `a01` (`a01-workshop-mod-id.diff`: an invalid fragment type, a mod id that is not the player's), which a
     normal client never sends, so a warning may be right there; a diff that changes them sorts after `a01`.
   - One diff per area; each test reads the log.
2. **The livestream viewer chat's (1) and (3)**, and its (4) as a read-through:
   - (1): `castViewerLogin` (`protocolgame.cpp`:10827-10840) lacks the `isConnectionExpired()` check that `connect()`
     has (`:748`).
   - (3): `Tile::getClientIndexOfCreature` (`tile.cpp`:1386-1413) counts a creature at 0 health that the login map
     leaves out.
   - One diff. Its tests: `livestream-run.ps1` and `ls2_viewer_ping` in the engine suite; (1) has no timing test (a
     review).
3. **C3's (5): `Game.getSpectators` with a small range returns creatures outside it.**
   - Cause, read by the engine prompt chat: for an all-creature query `Spectators::checkCache` (`spectators.cpp`:61-69)
     takes every cached creature. The `|| (!onlyPlayers && !onlyMonsters && !onlyNpcs)` skips the range check.
   - Wide: every C++ and Lua all-creature query with a smaller range than the cached one (boss rooms' clean-ups, P0-C2's
     (91)). Fix the grouping.
   - Test: C3's case, a range-1 search beside a creature 5 squares away. Then the full quest regression.
4. **The reward wall chat's (23):** a familiar made with extended placement can land in a room it may not enter.
   `Game::internalPlaceCreature` checks the centre square's zones (`game.cpp`:1368-1373); `Map::placeCreature` may go 2
   squares further.
5. **The reward wall chat's (10):** `luaItemGetContainer` (`item_functions.cpp`:127-144) pushes the container without a
   metatable: no methods, no `__gc`. Fix with `setItemMetatable`.
6. **The reward wall chat's (1): the daily save on the days the clocks change.**
   - The code: `luaGlobalEventTime` (`global_event_functions.cpp`:186-198) builds the time once from `localtime()`, and
     `globalevent.cpp`:106-111 adds 86,400 s after each run.
   - The VPS runs `America/New_York` (`install.sh`:30). On Sun 1 Nov 2026, when the clocks go back, a server started the
     day before saves at 05:00 and again at 06:00: two restarts. On Sun 14 Mar 2027 the save comes at 07:00.
   - Fix it before 1 Nov; test with a stubbed clock.
7. **P0-D's (79): NPC shop entries gated by a storage are only hidden.** `protocolgame.cpp`:9254 hides them; the buy
   (`Game::playerBuyItem`, `game.cpp`:5967-6021, `Player::hasShopItemForSale`) never checks the storage, so a changed
   client can buy them.
8. **The reward wall chat's (6):** the resting-area tooltip's words (`protocolgame.cpp`:7098-7105: "Soul Points
   Regeneration", "Stamina Points ...", "Double Mana Points ...") against real Tibia's, and the Reward Wall's "Soul
   Point Regeneration" (the reward wall chat's own words, e465a1de). Read `j04` first: it changes the same function
   (`sendRestingStatus`). These are words players see, and built texts stay as they are unless I agree (CLAUDE.md
   section 2): 🛑 show me real Tibia's words with your recommendation before changing either text.
9. **The reward wall chat's (17) and (18):**
   - (17): the last hitter after an ownerless field or condition (`Creature::addDamagePoints`,
     `creature.cpp`:1093-1112).
   - (18): the Cyclopedia's Recent Deaths for summons (`player_cyclopedia.cpp`:61-79, "(soloed)" at `:77`).
   - Check real Tibia; fix, or record why not.
10. **Engine chat K's (9): `Game::shutdown` clears only the main map's spawn lists** (`game.cpp`:9187-9188). The custom
    maps' lists die in `~Game` after the dispatcher.
    - Fix as K proposed.
    - A checked-heap test only with an ASan build of our own. Not PageHeap: it is set by exe name and would hit my side
      project's `canary.exe`, so my OK first. No new downloads without my OK.
11. **Playtest chat C's other engine items** (part A5's leftovers).
12. **A start without the database ends with a full save against it:** about 90 s of `[error]` lines before the exit, so
    a Canary started before MariaDB takes 90 s to stop. Engine chat K's (7) recorded it as upstream's. The quality
    review's (14) routed its engine half to engine chat J, which did not take it. Fix it if small (no world save when
    the world never loaded), or record why not.
13. **Findings other chats hand to "the next engine chat" while you run.** Read the tracker for them at each checkpoint.
    One is announced: the two-handed weapons chat (`deploy/TWO-HANDED-WEAPONS-PROMPT.md`, its "engine quirk") measures
    `items.cpp`:214-215, where `1 << (slot - 1)` with a slot of 0 is undefined in C++, and records it for the next
    engine chat.

## Part E: the build script (Low, process)

- The livestream viewer chat's (8): `build-canary.ps1` applies every `.diff` in `fixes` (`:56`), uncommitted ones too.
  It should name the uncommitted diffs it applies, or refuse them unless asked (`-WithUncommitted`).
- Engine chat K's (8): its robocopy keeps a file's own time (`:38`), so a file going back to the release's text may not
  be rebuilt. Copy with a new time, as `deploy/linux/build-canary.sh` does.
- **Keep `make-fix.ps1` working:** it runs `build-canary.ps1 -StageOnly` with its own new diff still uncommitted
  (`make-fix.ps1`:47-49, :94). It must name that diff, or the refusal must leave it alone. Test `make-fix.ps1` too, and
  name it in your board row.
- One change, with a test of both, and announced: every chat that builds uses it.
- The bundle's side, `build-bundle.ps1` (the release build chat's (12)), stays the VPS deploy chat's.

## Part F: the reflection cap (per my answer at the start)

- **"Keep":** fix K's (5) (one diff): a hit's second element skips the cap when the creature reflects both elements
  (stock `game.cpp`:7741-7743, in `Game::combatBlockHit`'s reflection, `:7664-7748`; imbuements split a physical hit).
  Prove it first with an imbued bot. K's two Low notes go with it: the percent applied to the physical part (stock
  `:7729`) and condition ticks reflected each tick (stock `condition.cpp`:2010). K's row gives its patched tree's
  numbers (7734, 7746-7748, 2020).
- **"Lift":** change nothing now. Write the plan (K's list, each with its test) as a follow-up chat's prompt (part H).

## Part G: Canary's upstream since our last look (D39; research first, then only small security and crash fixes)

- Canary `main` was last reviewed at 04b83b51 (`deploy/upstream/NOTES.md`; still the newest on 2026-10-07 at 17:07
  UTC). Read what it fixed since, only for security, crashes, the network, exploits and item or gold duplication.
- Port a fix of a few lines as `00-upstream-<number>.diff` with a test where one can be made. Ask me first for anything
  larger.
- Record it in `NOTES.md` and the Phase 6 row "Upstream sync".

## Part H: install, regressions, records, and the next chats

- **The final install** after part G, as at checkpoint 1: both servers, announced, the exe before kept. Then the engine
  suite with `-WithRestarts`, the systems suite, the quest groups, the soak test (its window agreed and my side project
  paused, as at checkpoint 1) and the log, from each run's start.
- **The records:**
  - `deploy/PATCHES.md`: a row per diff in "Engine chat M's fixes".
  - The tracker: every finding you fixed struck through where it is ("fixed by engine chat M in <commit>, test <name>,
    <date>"); new findings with their owner and severity; an Owner to-do if I must do something; your session-log row.
    Take numbers right before you stage, and run `tools\php\php.exe tools\records-check.php` before and after.
  - `deploy/LESSONS.md` for what went wrong or slowed you down. A likely one: an upstream money path that nobody tested
    with a full backpack. What check now covers gold delivery?
  - Memory `canary-engine-pitfalls`.
  - Stage only your lines in shared files (`tools\git-stage-rows.php`), with `git diff --cached --name-only` empty
    before you stage. Commit messages come from a file. Check `$LASTEXITCODE` after every native command in a line that
    stages or commits (L19).
- **At the end:**
  - Move your board row to "Finished".
  - Tell playtest chat C, both quest lanes, the VPS deploy chat and every chat whose finding you fixed (with the
    commit).
  - Give me a short plain summary: what was wrong, what changed, and what I can try in the game.
  - **The next chats** (CLAUDE.md section 2, D103): name every follow-up chat the work needs, each with its model (Opus
    5.5 or Fable 5.1) and effort, a prompt file with a paste-ready kickoff, and what can run side by side. Examples: the
    reflection cap's lift if I chose it, part D's leftovers, a sweep of the datapack's own gold paths (L45's finding
    (77) is Lua).

**Not for this chat** (each has its owner in the tracker):

- C4's (16), the two-handed weapons: `deploy/TWO-HANDED-WEAPONS-PROMPT.md` (datapack only).
- Real Tibia's equipment rule: the Phase 8 roadmap row (owner D105, 6ac04447).
- Engine chat K's (10): upstream's, recorded. (K's (7) and the quality review's (14) are part D12.)
- K's (13): the bot tools. J's (43), (44): data batches. J's (45): the house rent, Lua (L05). J's (61): characters made
  before `j03`, which the launch wipe clears. J's (65): the server-2 tooling.
- The livestream viewer chat's (2) (the Standard Client, D104), (5) and (7) (test tools), (6) (the client rebuild).
- P0-F's (115), `mostDamageKiller` across the datapack: a review night or the quest chats.
- The reward wall chat's other items: their owners are in its row.

## Done when

- (110) and (101) are fixed, tested (they fail on the old engine and pass on the new), reviewed adversarially and
  installed on both servers, their tests in a runner.
- (153) is fixed and tested at the rates our events use (with (154)), and installed before any event with such a rate.
- (120), the reward wall chat's (11) and playtest chat C's item findings are fixed, or decided with me and recorded.
- C4's (15), K's (1) with J's (48), and J's (46) are fixed with tests; B4's two are fixed or recorded.
- (145) is measured, and fixed or recorded with its numbers.
- Part D's items are fixed, or recorded with a reason, including what other chats handed over while this one ran
  (D13). Part E is done and `make-fix.ps1` still works. Part F is done as I answered. Part G is recorded.
- The engine suite, the systems suite, the quest groups and the soak test are green, and the logs are clean.
- The records are complete, and the next chats are named.

## Appendix: quest lane 2's probe for (110) (2026-10-08)

Copied on 2026-10-14 from quest lane 2's scratch folder (not in the repository; no runner calls it). It ran through
`deploy\tests\run.ps1` with `km_lib.lua` on server 2, on the engine before any fix. Its result: "PASS
removeMoney(950, 0, false) returns true (true)", then "FAIL the change is 9050: carried 9000 + on the floor 9050 = 18050
(platinum carried 90, gold carried 0)"; DONE 13 passed, 1 failed. Make it a real test in a runner, with the cases of
part A1:

```lua
-- A probe, not a test for a runner (quest lane 2, 2026-10-08; copied into deploy\tests only to run, then deleted):
-- Game::removeMoney pays the change twice when a later coin stack of the change does not fit (game.cpp deliverChange:
-- the second addMoney call, with FLAG_DROPONMAP, pays the whole change again instead of the part not yet given).
-- Bot Tester 1 carries one crystal coin and 10.00 oz free capacity, then pays 950 gold: the change is 9,050
-- (90 platinum coins, 9.00 oz, which fit; 50 gold coins, 5.00 oz, which do not).
-- Everything is put back in the same tick (the coins carried and on the floor, the capacity, the position).
local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")
local COINS = { [3031] = 1, [3035] = 100, [3043] = 10000 }

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	if not t.check(bot:getMoney() == 0, "the bot carries no coins (" .. bot:getMoney() .. ")") then
		return t.done()
	end
	local start = bot:getPosition()
	local spot = KM.quietSpot(Position(32369, 32241, 7))
	if not t.check(spot ~= nil, "a quiet square") then
		return t.done()
	end
	local function floorMoney()
		local sum, tile = 0, Tile(spot)
		for _, item in ipairs(tile and tile:getItems() or {}) do
			local worth = COINS[item:getId()]
			if worth then
				sum = sum + worth * item:getCount()
			end
		end
		return sum
	end
	if not t.check(floorMoney() == 0, "no coins on the square") then
		return t.done()
	end

	local total = bot:getCapacity()
	bot:setCapacity(0)
	local base = total - bot:getCapacity()
	bot:setCapacity(base)
	t.check(bot:getCapacity() == total, "capacity read back (" .. bot:getCapacity() .. " = " .. total .. ")")

	local ok, err = pcall(function()
		bot:teleportTo(spot)
		t.check(bot:getPosition() == spot, "on the quiet square")
		local coin = bot:addItem(3043, 1)
		t.check(coin ~= nil and bot:getMoney() == 10000, "one crystal coin carried (" .. bot:getMoney() .. ")")
		local free = bot:getFreeCapacity()
		bot:setCapacity(base - (free - 1000))
		t.check(bot:getFreeCapacity() == 1000, "free capacity 10.00 oz (" .. bot:getFreeCapacity() .. ")")
		local paid = bot:removeMoney(950, 0, false)
		local carried = bot:getMoney()
		local dropped = floorMoney()
		t.check(paid == true, "removeMoney(950, 0, false) returns true (" .. tostring(paid) .. ")")
		t.check(carried + dropped == 9050, string.format("the change is 9050: carried %d + on the floor %d = %d (platinum carried %d, gold carried %d)",
			carried, dropped, carried + dropped, bot:getItemCount(3035), bot:getItemCount(3031)))
	end)
	t.check(ok, "the probe ran (" .. tostring(err) .. ")")

	-- put back: every coin carried and on the square, the capacity, the position
	for id in pairs(COINS) do
		local n = bot:getItemCount(id)
		if n > 0 then
			bot:removeItem(id, n)
		end
	end
	local tile = Tile(spot)
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if COINS[item:getId()] then
			item:remove()
		end
	end
	bot:setCapacity(base)
	bot:teleportTo(start)
	t.check(bot:getMoney() == 0 and floorMoney() == 0, "no coins left (carried " .. bot:getMoney() .. ", on the square " .. floorMoney() .. ")")
	t.check(bot:getCapacity() == total, "capacity put back (" .. bot:getCapacity() .. ")")
	t.check(bot:getPosition() == start, "back at the start")
	t.done()
end
```
