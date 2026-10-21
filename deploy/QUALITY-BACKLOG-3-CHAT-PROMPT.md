# Prompt: the third quality backlog chat (items that never decay, and the small leftovers)

Written 2026-10-16 by the second quality backlog chat at its end (`deploy/QUALITY-BACKLOG-2-CHAT-PROMPT.md`, D103). Why
this chat:

- **Twenty item types with a duration never decay** ("Findings (the second quality backlog chat, 2026-10-15)" (1),
  lesson L86): items.xml gives them a duration and no `decayTo`, which Canary reads as -1, so `Item::canDecay` refuses
  them and nothing, not even a script's `item:decay()`, starts their time. Each must be checked against real Tibia
  first: some may be meant to last (a ring that runs only while worn), others to vanish or become something else.
- **Two small items.xml slips against CipSoft's data** (the same row's (7)).
- **Small leftovers** of the second chat: Rottin Wood's trap script (6), Chayenne's reward (8), the Hall of Fame's
  advance event (12).

None of these files is held by a running chat on 2026-10-16 (a snapshot: check `git status` and the board).

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra**: the work is mapped (ids, files, the method), and it changes which items
  vanish, so each change gets its adversarial review; nothing in C++. Fable 5.1 is not needed.
- **Order:** any time; side by side with engine chat N, chat N2 and the quest lanes, staying out of their files.
- **Servers and bots:** LuaJIT and PHP checks first (`deploy/tests/qb_lib.php`, `qb2_items_decay_to.php`). Server 2
  only in windows booked by message, for one on-server decay check (`deploy/tests/qb2_decay_server.lua` shows how);
  no bot needed.
- **Owner:** none at the start; a 🛑 only if a fix would change words players see.
- **Estimated work:** about 4-6 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE THIRD QUALITY BACKLOG CHAT. Read deploy/QUALITY-BACKLOG-3-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section. Check every mapped fact against today's code and real Tibia before you build on it, prove each bug with a test that fails on the old code, commit each fix with its test before the next, both datapack copies in one commit. Book every server window by message. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
datapack (`server\data`, `server\data-otservbr-global`, our changed files in `deploy\server-overrides`), our MyAAC
website, MariaDB; the Lunaris Client (D104). The rules for every chat are in `CLAUDE.md` (D85): read it first and
follow it.

**The rules:** both datapack copies and a PATCHES row in one commit (L12); a test that fails on the old code first, in a
runner in the same commit (`systems-suite.ps1`'s no-server list takes standalone checks); `scripts\quality-gate.ps1`
before each commit; an adversarial review (a subagent with CLAUDE.md section 3 and the diff) before every commit that
changes which items vanish or what players get; only free sources, no Firecrawl, PixelLab, Weave or any paid tool, and
every subagent's prompt says so; the Grep tool rooted at `server` finds nothing (search `server\data` and
`server\data-otservbr-global` apart); a shared tool is changed in a scratch copy (L83); files written into `server\` are
live at the next restart of either server (server 2's data is a junction to server 1's): write them at your booked
window, after telling the chats that use the servers.

**Files you stay out of:** the Lua fixes chat's list (`deploy/LUA-FIXES-CHAT-PROMPT.md`); `deploy/canary/fixes/**`
(engine chat N); `data/npclib/**` and the NPC files (chat N2's and chat G's); the quest lanes' quest files (Rottin Wood
only if no lane holds it); `deploy/ltc/**`.

## At the start

1. Title your session "LunarisOT quality backlog 3: items that never decay". Read out the owner's open to-dos briefly
   (`deploy/LAUNCH-PLAN.md` "Owner to-do").
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (owns: the item entries and scripts below, your tests and
   runner rows, your rows in LAUNCH-PLAN, LESSONS, PATCHES; uses: server 2 in booked windows).
3. Read: `CLAUDE.md`; `deploy/LESSONS.md`'s index and L31, L60, L86; memory `canary-engine-pitfalls` (its section "The
   second quality backlog chat (2026-10-15)": decay, equip transforms, the client's appearances flags); in the tracker
   "Findings (the second quality backlog chat, 2026-10-15)"; the second chat's tests to copy from:
   `deploy/tests/qb2_decay_starts.*`, `qb2_decay_server.lua`, `qb2_items_decay_to.php`.

## Part A: the twenty types (finding (1), lesson L86)

The list is `KNOWN` in `deploy/tests/qb2_items_decay_to.php`: the shapeshifter rings 907/908, the witches' cap spot
4829, the ice cream cones 7372-7377, the crystal pedestals 9063-9066, the spectral bolt 25758, the golden idol of Tukh
29299, the ectoplasm buckets 29307-29309, the strangely ornamented key 29351, the icicle 30277. For each:

1. **Real Tibia:** TibiaWiki (its API: `https://tibia.fandom.com/api.php?action=query&prop=revisions&rvprop=content&rvslots=main&format=json&titles=<Title>`,
   with a User-Agent header, from PowerShell; and its `Updates/` pages, L82) and the client's appearances
   (`deploy\out\LunarisClient\data\things\1511\appearances-*.dat`: the protobuf fields of `AppearanceFlags`,
   `server/src/protobuf/appearances.proto`: 54 clockexpire, 55 expire, 56 expirestop, 41 changedtoexpire; the second
   chat read them with a small read-only PHP walker). Note what it becomes when its time ends.
2. **Who makes it, and how:** every script that makes or uses it (`Game.createItem`, `addItem`, `transform`, an
   action's or a field's id); a type the engine transforms into (equip, use, decay of another item) starts its decay
   by the transform, a type a script makes needs `item:decay()` too (L60).
3. **The fix:** a `decayTo` in items.xml (0: it vanishes; or its next form) and, where a script makes it,
   `item:decay()`; take its line out of `KNOWN`. A type real Tibia keeps (no expiry): its line stays with the reason.
   Mind the items players already hold: a type that starts to vanish takes theirs too (say so in the PATCHES row and
   the tracker).
4. **Tests:** a LuaJIT check per script (the stub's `decay()` follows `Item::canDecay`, as `qb2_decay_starts.lua`'s
   does), `qb2_items_decay_to.php` green, and for one id an on-server check that its time drops.

## Part B: the small ones

1. **items.xml (finding (7)):** 21395-21397's name against CipSoft's ("some broken shells" for 21395, the
   appearances' name field); the enchanted dracoyle statue's 7 days against TibiaWiki's 8 (and the emerald's own
   script, if it sets a time).
2. **Rottin Wood's trap (6):** `rottin_wood_and_married_men/actions_trap.lua` 35, `setPlayerStorageValue(cid, ...)`
   with an undefined `cid` in `removeTrap()`: only if no quest lane holds Rottin Wood (the register, the board);
   otherwise send it to that lane. Check the quest's real steps first (TibiaWiki "Rottin Wood and the Married Men
   Quest").
3. **Chayenne's reward (8):** nil-check the beach backpack (`chayenne_realm/actions_reward.lua` 4) without new words
   for players (keep the storage unset so the reward can be taken again).
4. **The Hall of Fame's advance event (12):** `tibiaot_hall_of_fame.lua`'s `HallOfFame.onAdvance` under the same
   guard as its login and logout (779a8de1), with a test.

## Part C: records and hand-over

Each finding struck where it is ("fixed by the third quality backlog chat in <commit>, test <name>, <date>"); a lesson
for anything that slipped; L60 and L86's status lines; PATCHES rows; the board row to "Finished"; the next chats named
(CLAUDE.md, D103) with model, effort and a prompt file.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (P0-B The Way of the Monk, quest lane 2, 2026-10-06)` (54): 257 Blue Valley objects have no name (low).
- `Findings (P0-G Roshamuul repair, quest lane 1, 2026-10-07/08)` (108): items scripts make with no decay: calls with an id in a variable (Medium).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (136): junk can cover a small boat's middle parts (typed `teleport`) (Low).

## Added 2026-10-21 by the cloud steward for T2

From the cloud T2 session's findings (`deploy/reviews/cloud/t2-verdicts-r1.md`) and the steward's adversarial reviews;
the tracker's Phase 6 row "Findings (cloud T2, 2026-10-21)" numbers them. Check each against today's code first, fix it
with a test that fails on the old code (`deploy/tests/cloud_t2_*.lua` show the stand-ins), or record why not:

- **(1) The owner's decision (2026-10-20): a house passed to another character keeps its paid-until date** (cloud T2-11).
  `tibiaot_house_upkeep.lua` 195-197 (`upkeepHouse`: any new owner gets `now + period`, so two characters passing a house
  back and forth never pay rent). Only an auction or a first run starts a paid period: a house whose rent row still
  exists (it was never freed: `removeState` runs when a house is freed) keeps `paid_until` and its warnings with the
  new owner. Extend `qb_house_rent.php`; players see nothing new.
- **(2) The owner's decision (2026-10-20): `!transfer` gets a 2-second cooldown**, the words "You can transfer gold
  again in a moment." (`data/scripts/talkactions/player/bank.lua`; not the bank NPCs). Cloud T2-06's rest: each
  transfer of gold to an offline character still loads and saves that character.
- **(3) `Player.transferMoneyTo` reads a missing answer as success** (`data/libs/functions/player.lua` 109; the Lua fixes
  chat 2 had uncommitted lines in that file on 2026-10-21: after its commit): when the receiver cannot be loaded (its
  vocation or group gone), `Bank.transfer` logs a Lua error and pushes nothing, so the amount argument is read as its
  answer: "You have transferred N gold coins" and an `Economy.logTransfer` row, no gold moved. Check the answer is
  `true`. (The engine's binding pushing `false` is engine chat N's.) Low.
- **(4) Two economy snapshots can interleave their writes** (cloud T2-12): `economy.lua` clears `running` when the reads
  end (572-573), before the async write chain (512-526) has landed; clear it in the last write's callback and on a
  failed write. Admin data only. Low.
- **(5) Killing in the Name of...: the boss chance is spent before an unchecked teleport** (cloud T2-15):
  `killing_in_the_name_of/movements_boss.lua` 471-472: teleport first, check its answer, then the storage (as
  `kilmaresh.lua`'s `sendTo`). Low.
- **(6) The New Frontier's arena lever and a creature that is no player** (cloud T2-16): `the_new_frontier/action_arena.lua`
  72-78, 91-96: `getStorageValue` is registered for Player only, so a summon or a monster on a lever square is a Lua
  error; check `creature:isPlayer()`. Low.
- **(7) The Queen of the Banshees' first seal: `stopEvent` is given a function** (cloud T2-17, upstream):
  `the_queen_of_the_banshees/action-1-first_seal_lever.lua` 27, 32: keep the event id per wall and stop that. Low.
- **(8) `!livestream` writes at every say** (cloud T2-18): `livestream_system.lua` 118-140, 201-304: skip the upsert
  when nothing changed (no new words); a cooldown is player-visible: ask the owner first. Low.
- **(9) A spare hireling lamp after a crash places a second NPC** (the steward's reviews of cloud T2-03): upstream's
  `data/scripts/actions/items/hireling_lamp.lua` (not an override) does not refuse a lamp whose hireling stands; after a
  crash a lamp and an active row can both exist, and the spare lamp places a second NPC (the first one orphaned until a
  restart; nothing of value: the lamp cannot be moved or traded). Remove the old NPC in `Hireling:spawn`, or refuse
  and remove the spare lamp (an override then: a PATCHES row). Low.
- **(10) Moon Hunts: a purchase whose Marks write the database refuses still gives the goods** (the steward's review of
  T2-02, da259c22): the next flush writes the Marks again, so only a crash inside that minute keeps both. Refusing the
  purchase needs words players see: ask the owner. And pin `toggleSaveAsync = false` in `deploy/config-settings.lua`
  with a comment: `MH.buy`, `MH.claim`, the Store (ed43cd55) and `SaveHirelings` rely on a synchronous save that
  answers. Low.
- **(11) The daily boosts' "kept" path can keep a pair a second day** (the steward's review of T2-04, older):
  `daily_boosts.lua` `prepareStart` 207-217 re-dates the last save's pair with today's day of the month; a start that
  then misses the next server save finds the rows "dated today" and keeps that pair another day (against D97's "a
  missed save picks again"). Take "today" only when `planned`'s day is the server day. Low.
- **(12) The house upkeep's notice read at every login** (cloud's Improvements 3): `tibiaot_house_upkeep.lua` 322-331
  reads a key that is missing for nearly everyone: one `kv_store` query per login. Write `false` once, as cloud T2-01
  did for four hot keys (a39093e9). Low.
- **(13) The Rookie Guard: a rookie who logs out in Kraknaknork's room passes the treasure teleport without a kill**
  (cloud T2-07's rest): `mission12_into_fortress.lua` 614-641 checks only that no Kraknaknork stands in the room; a
  kill flag set by `KraknaknorkDeath` would close it. Check TibiaWiki's mission 12 first. Low.
- **(24) The server checks the steward did not run** (the verdicts' "Server tests"): a crash test of cloud T2-03 on
  server 2 (a hireling placed in a bot's house from its lamp, the bot logged out, `canary.exe` killed, a start: the
  hireling stands; `p2_store_r3.lua` shows how to make a hireling, `cloud_t2_boosts_crash_server.ps1` how to kill and
  start server 2), and the cloud's measurements: T2-01's `Com_select` count with a fed bot standing still for a minute
  (HEAD against 1ce50bcf's four files), T2-06's `Game.getExistingPlayerName` timed with `os.clock()` on an offline
  character with a full depot. Low (tests).
