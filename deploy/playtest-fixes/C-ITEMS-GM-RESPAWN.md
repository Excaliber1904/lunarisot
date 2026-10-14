# Prompt C: equipment that drops to the ground, the GM's /i, and respawn (the owner's playtest, 2026-10-14)

Written 2026-10-14 by the playtest planning chat at the owner's request ("when you try to change equipment that is
higher level than you it drops the old equipment on ground ... failing to produce strong mana potions on god character
using the /i command. may be an issue with other items too ... respawn rates too fast, check what they are in real
tibia and fix"). The planning chat traced the code and researched real Tibia first (file:line and sources below,
2026-10-14): check each fact again before you build on it. The overview of all three playtest chats is
`deploy/playtest-fixes/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. Part C1 is an engine (C++) change in how items move between a
  player's slots and the floor: the Critical class (items can be lost or copied), done under D65 with an adversarial
  review. Part C3 changes the engine's respawn and needs the owner's choice from researched numbers.
- **Order:** side by side with chats A and B (`README.md`). Its engine build waits for the livestream viewer chat's
  uncommitted engine diff (`deploy/canary/fixes/f05-livestream-known-creatures.diff`): agree the order with that chat;
  installing a new engine restarts both servers, so the quest lanes are told first.
- **Owner:** needed at the start for about 10 minutes (two decisions), and at the end to try both fixes in the game.
- **Estimated work:** about 10-14 h (C1 4-6 h, C2 1-2 h, C3 5-6 h).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/playtest-fixes/C-ITEMS-GM-RESPAWN.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, the reading list, then my two decisions while I'm here), then do parts C1, C2 and C3 in order. Check every traced fact against the code before you build on it, prove each bug with a test that fails on the old code, commit each fix with its test before the next, get an adversarial review before each engine commit, and agree the engine build and every restart with the chats that use the servers. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs
(`deploy/canary/fixes/`, built by `deploy/canary/build-canary.ps1`; `server\src` is stock v3.6.1, the patched tree is
`deploy\out\canary-build\canary\src`), the OTServBR datapack with our overrides (`deploy/server-overrides/`, mirrored in
`server/`), client 15.11: the Lunaris Client, the one client we ship and fix (owner D104, 2026-10-14), with CipSoft's
Standard Client kept only as a reference (don't break its login on purpose; spend no effort on its own problems).
Beta Sat 14 Nov, launch Sat 12 Dec 2026.
The owner's words: stability, accuracy, quality, Tibia identity, "like real tibia". The rules for every chat are in
`CLAUDE.md`: read it first and follow it. At every 🛑 ask the owner with AskUserQuestion: recommended option first,
plain words.

This chat fixes three things the owner found while playing:

- **C1.** Dragging an item the character's level is too low for onto an occupied equipment slot puts the worn item
  on the ground (or in a bag) and equips nothing.
- **C2.** A GM's `/i strong mana potion, 500` gives nothing (all stackable items, when the main backpack is full).
- **C3.** Monsters respawn too fast compared with real Tibia.

## At the start

1. Title your session "LunarisOT C: equipment, /i, respawn". Read out the owner's open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do", with their sources).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, and add your row:
   - **files:** new engine diffs in `deploy/canary/fixes/` (take the next free name the way engine chat K and the
     viewer chat did), `data/events/scripts/player.lua` (`Player:onMoveItem`, both copies), a new override of
     `data/scripts/talkactions/god/create_item.lua`, `deploy/config-settings.lua` only for a respawn key the owner
     approves, your tests and runner rows, your rows in LAUNCH-PLAN, PATCHES, LESSONS, `deploy/GM-HANDBOOK.md` (the
     `/i` line);
   - **uses:** one server window for tests, then the engine install (both servers restart), a test character of your
     own (never the owner's Test Character, id 1724: memory `owner-test-character`).
   - Message: the livestream viewer chat (it holds `f05` and `deploy/ltc/cxx/c13-*` uncommitted: agree who builds
     first, and build on its commit), quest lanes 1 and 2 (your server windows and the engine restart), chats A and B
     (`README.md`). `git status` and `git log --since="6 hours ago"` on every file before you edit it.
3. Read:
   - `CLAUDE.md`; the index of `deploy/LESSONS.md`, then L03, L06, L10, L19, L45, L51, L52, L61, L67 and the engine
     lessons in it;
   - memory `canary-engine-pitfalls` (whole: our build's diffs, moves, `addItem`/`addItemEx`, the full main backpack
     that hides its bags), `tibiaot-project-basics` (D65, the engine build, servers shut down at the 06:05 save),
     `owner-test-character`, `chat-prompt-kickoff`;
   - `deploy/PATCHES.md` "Our own engine build" and engine chat K's rows (how a diff is made, tested, installed,
     rolled back); `deploy/QUALITY-STANDARDS.md` 2.1, 2.6, 4.2.
4. **🛑 Two decisions (about 10 minutes with the owner):**
   - **C1, the level rule.** Real Tibia does NOT refuse an item below its level (research 2026-10-14, medium
     confidence: TibiaWiki `Updates/8.00`, look texts "can only be wielded properly by ...", tibiaqa answers): the
     item is worn; a weapon below its level hits weaker (players report -1 attack per level missing; a Soulshredder
     198 levels short had 0 attack), armour is worn but its attributes do not work; there is no refusal message.
     Canary refuses the equip (`movement.cpp:519-521`). Whatever the rule, **a failed equip never moves the old
     item** (that is a bug, not a choice). Ask: keep Canary's refusal with the swap fixed (smallest change), or move to
     real Tibia's soft rule (bigger: weapons and every armour attribute; research what Canary already supports, e.g.
     weapons' "wield unproperly", before you size it). Recommended: fix the swap now; if the soft rule needs more than
     a small diff, it becomes its own step after C3 with its own test plan.
   - **C3, respawn.** Present the numbers from part C3 and recommend the rule (below).

## C1. The worn item leaves its slot when the new one cannot be worn

What the planning chat traced (upstream Canary; none of our diffs touch this path; check the patched tree too):

1. `player.cpp:4637-4651` `Player::queryAdd`: an occupied slot returns `RETURNVALUE_NEEDEXCHANGE` at `:4641`, before
   the equip and level check `g_moveEvents().onPlayerEquip(..., true)` at `:4649`.
2. `game.cpp:2341-2376` `Game::internalMoveItem`, on NEEDEXCHANGE: `fromCylinder->queryAdd` / `queryMaxCount`
   (`:2344-2352`), then `toCylinder->removeThing(toItem)` and `fromCylinder->addThing(toItem)` (`:2356-2357`): **the
   worn item goes to where the new item came from**; then `toCylinder->queryAdd(index, item, ...)` again (`:2368`)
   reaches the level check, which fails (`RETURNVALUE_CANNOTBEDRESSED`), and `:2374-2376` returns **with no
   rollback**.
3. The level check: `movement.cpp:519-521` `MoveEvent::EquipItem` (only with wieldInfo; skipped for a player with
   `IgnoreWeaponCheck`); the level from items.xml's moveevent `level` attributes (`item_parse.cpp:1110-1115`, 873 of
   them).

Where the old item ends up: the new item from the **floor** -> the old one on that floor square (the owner's case);
from a bag with room -> into the bag, unequipped; from a full bag -> refused before anything moves.

Also: `data/events/scripts/player.lua:296-319` (`Player:onMoveItem`, "Check two-handed weapons") moves the other
hand's item into the dragged item's container BEFORE the engine's level check, and nothing undoes it either (the
override is identical). And: **GOD cannot show the bug** (group 6 has `ignoreweaponcheck="1"`,
`server/data/XML/groups.xml`): test with a normal character.

Do:
- Prove it first with a test that fails on the old code (a normal test character, the item from the floor, from a bag,
  a two-hander into the left hand, a shield beside a two-hander): the worn item must stay worn, the dragged item stay
  where it was, and the player get the refusal message.
- The engine fix (D65: one small diff, a PATCHES row, the test, the old exe kept): run the full equip check for the
  new item before the exchange (or undo the exchange on failure, exactly), for every slot and every source cylinder
  (floor, container, another slot, the store inbox if it can be a source), and for the "not enough room" path.
  Read the whole function, its callers and what it calls (CLAUDE.md "Upstream code we override").
- The Lua half: `Player:onMoveItem`'s two-handed block checks the dragged item can be worn before it moves anything.
- **Adversarial review before the commit:** a reviewer subagent with CLAUDE.md section 3 and the diff, asked to break
  it (a duplicated item, an item lost, a stackable split, an item left in a virtual cylinder, a relog or a crash mid-
  move, two clients moving the same item, capacity at the limit, a container that is itself the item).
- If the owner chose the soft rule, plan it as its own step after C3.

## C2. /i makes nothing for a stackable item

What the planning chat traced (`server/data/scripts/talkactions/god/create_item.lua`, upstream, no override):

- The name lookup works: `strong mana potion` is id 237, once in items.xml (both copies identical) and once in the
  client's data; "great mana potion", "ultimate health potion" and "strong health potion" behave the same way.
- Stackables take their own branch (`:25-52`) that puts items only into the main backpack or a NEW backpack: when the
  main backpack has at most one free slot it makes backpack 2854 and calls `player:addItemEx(mainContainer)` without
  checking the result (`:36-39`); with a full main backpack `Player::queryDestination` skips it without looking into
  its bags (`player.cpp:4809-4811`), so the new backpack stays virtual; `mainContainer:addItem` then fails
  (`VirtualCylinder::queryAdd`, `cylinder.hpp:183-184`), the script only logs a warning and stops (`:42-48`), and the
  green effect plays anyway (`:51`) with no message. Even with room, one call adds at most one new backpack.
  (Correction, playtest chat C, 2026-10-14: the adds into the never-placed backpack succeed, since an unplaced
  container is its own top parent and nothing refuses them; so the potions were made, and lost with the backpack when
  the command ended, and no "Failed to add item" warning came: none in the server log of `gi_create_item`'s run on
  Canary's script, which found nothing in GOD's bags and nothing on his square. Fixed in 8e6caccb.)
- The owner's attempts are in `server/data/logs/GOD commands.log` (about lines 516-530: `/i strong mana potion, 1000`
  and smaller counts, right after `/i strong health potion, 1000` and `/i Ghost Backpack`).
- Non-stackables use `player:addItem` (`:78`), which drops on the floor when there is no room: that is why they "work".
- Without the comma (`/i strong mana potion 500`) the whole text is the name: "There is no item with that id or name."
  (`deploy/GM-HANDBOOK.md:18,110` documents the comma).

Do: an override of the script that puts the whole count somewhere real (stacks and bags inside the main backpack, new
backpacks checked by their return value, the rest at the GM's feet like non-stackables, or a clear refusal), says how
many it made and where, and plays the effect only when something was made. Accept "name count" without the comma if
it is safe (no item name ends in a number: check). Tests: a full main backpack with room in its bags, a full
everything, a count over 100, a non-stackable. Then **sweep** our datapack and the stock scripts for the same pattern
(a new container given with `addItemEx` whose result is not checked, then filled), and record or fix each (L45's and
L67's class: memory `canary-engine-pitfalls`, the full main backpack).

## C3. Respawn as in real Tibia

What the planning chat traced:

- **Our numbers are stock:** `rateSpawn = 1` (`deploy/config-settings.lua:37`; read as a whole number,
  `configmanager.cpp:332`, so it can only make respawn faster); the map's spawn file has 58,613 entries at 90 s and
  24,239 at 60 s (99.4%); `defaultRespawnTime` 60, `deSpawnRange` 2 floors, `deSpawnRadius` 50 squares (config.lua's
  defaults). The Hall of Phases' spawns (`world/custom/lunaris-hall-of-phases-monster.xml`) are 90-120 s.
- **The engine:** `spawn_monster.cpp` turns spawntime into ms (`:98-112`) and divides by
  `rateSpawn x boosted (2) x the event rate` (`:359-367`; events.json `spawnrate`, `events_scheduler.hpp:98`), clamped
  to 1 s - 1 day (`:368-374`); events and the boosted creature are read once at boot. The check runs every
  gcd(30 s, intervals) (`.hpp:71`, `.cpp:375`); a death starts it (`monster.cpp:366`). Effective today: a 90 s entry
  comes back about 94-124 s after the death, a 60 s one 64-94 s, the boosted creature in about half. No player-count
  scaling anywhere.
- **The likely reason it feels fast:** a respawn waits for nearby players only for "blockable" monsters
  (`spawn_monster.cpp:293`: `mType->info.isBlockable && findPlayer(sb.pos)`; `findPlayer` = 11 x 11 squares on the
  same floor, `spectators.cpp:164`, `map_const.hpp:14-15`), and **1,655 of 1,671 monster files set
  `isBlockable = false`** (9 more default to false): only 7 are blockable. So almost every monster reappears beside the
  players who just killed it, after three teleport effects (about 4.2 s, `:304`). Lured monsters also despawn past 50
  squares or 2 floors and come back home.
- **A side bug:** `Monster:setSpawnPosition` applies the rate twice (`monster_functions.cpp:447-448`).
- **Our events:** D20 (the tracker) planned Rapid Respawn 5x and Fast Respawn 2x weekends; events.json has Double
  Bestiary 150, Rapid Respawn 500, Fast Respawn 200 (none active on 2026-10-14).

What real Tibia does (research 2026-10-14):

- CipSoft never published spawn times. TibiaWiki "Spawn": creatures respawn only when players are **at least 7 squares
  away or 2 squares off screen**; "Respawn": a player's presence blocks respawn, except for creatures that cannot be
  blocked.
- Player count (tibia.com news of 13 Feb 2013): worlds under 500 players got a considerably higher respawn; the
  maximum rate at 800+ players; TibiaWiki: the minimum is the rate at 500.
- 11 Sep 2018 (news id 4732): most monsters respawn twice as fast; bosses and minibosses excluded.
- Improved Respawn Rate: 2x in one area (33% daily chance since 12.08, plus a donated one); Rapid Respawn events 5x
  (7x in an improved area), never bosses or raids; the boosted creature 2x (since 12.00).

Do:
1. Check each fact (TibiaWiki "Spawn", "Respawn", the two news pages, through free sources only) and measure our
   respawn with a test: a monster killed with the test character in view and out of view, the time to its return.
2. **🛑 Recommend:** respawn waits while a player is within real Tibia's distance, for every monster except the ones
   real Tibia lets respawn regardless (find that list; bosses and quest spawns have their own rules), as an engine
   change at `spawn_monster.cpp:293` (one small diff) rather than editing 1,655 monster files; keep the base times
   (CipSoft's are unknown, OTServBR's are its best guess) unless the owner wants them slower, which needs a percent
   setting (an engine key, since `rateSpawn` cannot slow) or an always-on event; player-count scaling recorded only
   (it changes little at our size). Fix the side bug with it.
3. Build, test (blocked in view, back once out of view, the boosted creature, an event rate, the Hall of Phases'
   spawns, a monster that may not be blocked), the adversarial review, the install on both servers (announced; the old
   exe kept), the log clean; then the owner looks in the game.
4. Respawn is a rate the website and Server Info show (`server_info.lua:115`, `event_calendar.lua:239-245`,
   `login.lua:62-63`): keep what they say true (memory `data-pages-must-add-up`).

## Testing and the definition of done

- Every fix has a test that fails on the old code and passes on the new one (an engine fix: on the old exe and the
  new), in a runner in the same commit (`deploy/tests/systems-suite.ps1` or the right suite).
- Engine changes (D65): one small diff each with `deploy/canary/make-fix.ps1`, a PATCHES row, the Lunaris Client and
  the saves compatible (the Standard Client's login not broken, D104), the old exe kept for a rollback, the soak test (`scripts/soak-test.ps1`) after the install.
- `data/events/scripts/player.lua` is a shared hot path (CLAUDE.md 4): the quest regression and the systems suite.
- Critical class: the adversarial review before each engine commit and before the `player.lua` commit.
- Static checks: `luajit -bl` on changed Lua, the quest audit "0 new problems", `storage-check.php` 0; both datapack
  copies in each commit; the Canary log clean from your start mark (L06).
- Only free sources: TibiaWiki through its API, tibia.com in the browser pane, raw GitHub. No Firecrawl or other paid
  tool without the owner's OK on a quote (CLAUDE.md "Paid tools").
- Records: PATCHES rows; the tracker (your chat's row and "Findings (C: equipment, /i, respawn)", the decision rows
  the owner gives, an Owner to-do to try both fixes); a lesson in `deploy/LESSONS.md` (an upstream move path with no
  rollback, found only by a player: what check now covers item moves); `tools\php\php.exe tools\records-check.php`
  before and after; the session log; your board row to "Finished".
- **The next chats** (CLAUDE.md section 2, owner 2026-10-14): end by telling the owner which chats should follow (the
  soft level rule if it was split off, anything left), each with its model (Opus 5.5 or Fable 5.1), effort, a prompt
  file and a kickoff, and what can run side by side.
