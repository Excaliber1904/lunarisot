# Prompt: the Lua fixes chat (the daily-save clock before 1 November, then the datapack's money and item findings)

Written 2026-10-15 by engine chat M ("LunarisOT engine chat M: gold, items and engine findings") at the end of its task
(owner D103). Why this chat now:

- **A deadline: Sunday 1 November 2026**, when the clocks go back. Engine m20 (d4f61dd3) makes the engine's daily save
  run at 06:00 local time on the days the clocks change, but the datapack's Lua copies of the old arithmetic do not:
  `!serversave`'s time, Morshabaal's and the raids' schedules would say 05:00 on 1 November and 07:00 on 14 March, and
  Grimvale's moon day is a day off for an hour on 15 March 2027 (tracker, row "Findings (engine chat M, 2026-10-14)":
  "The Lua copies of the daily-save arithmetic", finding (205)).
- **The datapack's own money and item findings** that engine chat M's reviews found and left for "a Lua chat": an
  absolute bank write (172), batch adds that stop part-way (177), the trade log written before the outcome (182), the
  worn "active" items handed out unworn (194), a report's target name in a file path ((213), from part G's look
  at upstream #4102), and engine chat K's (2): the potion's key-value read on every potion (a hot path, L14).
- **One High datapack finding, once the owner has answered:** the Store takes the coins in SQL and delivers in memory,
  so a failed save after a purchase loses the goods with the coins gone (187); the owner's to-do "Confirm two engine
  points" (1) recommends that a Lua chat make the Store save the player right after a delivery.

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high** effort. Datapack Lua with a clear map below, money paths among it (the bank
  write, the Store): high is enough with fail-first tests; the Critical-class steps ((172), (187)) get an adversarial
  review.
- **Order:** start now; finish part A before Sun 1 November. **Side by side with** engine chat N
  (`deploy/ENGINE-CHAT-N-PROMPT.md`; C++ only: message it before you touch `data/libs/functions/player.lua`'s money
  functions, the trade scripts or the Store's (`data/libs/gamestore/`), which its parts C and D read), playtest chat A
  (it owns NPC and quest files today: `cledwyn.lua` is an NPC, ask A first), chat D (it owns
  `data/modules/scripts/daily_reward/daily_reward.lua`, which calls `GetScheduledNextServerSave` from
  `data/libs/systems/daily_reward.lua`: part A copies that function's way and changes neither file; tell D before you
  change one).
- **Owner:** a few minutes at the start (the to-dos); a 🛑 for (187) if the to-do "Confirm two engine points" is still
  open; otherwise a 🛑 only where a change shows players other words or other items than real Tibia (TibiaWiki first).
- **Estimated work:** about 7-11 h: part A 2-3 h, part B 4-6 h (with (187)), part C 1-2 h.

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE LUA FIXES CHAT. Read deploy/LUA-FIXES-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats whose files you touch, the reading list). Part A has a deadline: Sunday 1 November. Then parts B and C. Prove each bug with a test that fails on the old code first, commit each fix with its test before the next, both datapack copies in one commit. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
real map and datapack (`server\data`, `server\data-otservbr-global`, with our changed files in
`deploy\server-overrides`), our MyAAC website, client 15.11 (the Lunaris Client). Live payments from Fri 30 Oct, the
beta on Sat 14 Nov 2026, the launch on Sat 12 Dec. The VPS runs `America/New_York` (`install.sh`).

My words for this project: stability, accuracy, quality, player immersion and Tibia identity. The rules for every chat
are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask me with AskUserQuestion: recommended option
first, plain words.

**The rules:** every datapack change goes into `deploy/server-overrides/<path>` and `server/<path>` in one commit (L12);
nil-check every lookup, never keep a Player or Creature across `addEvent`, no query on a hot path (CLAUDE.md section 3);
a test that fails on the old code first; pure logic tested standalone with LuaJIT and stubs
(`deploy/tests/p5_name_rules_game.php` shows how). A file written into `server\` goes live at any chat's next restart of
either server: announce it to the chats using the servers first (memory `tibiaot-project-basics`). The Grep tool finds
nothing when rooted at `server` (lesson L19): search `server\data` and `server\data-otservbr-global` apart. Only free
sources (TibiaWiki's API, tibia.com in the browser pane); every subagent's prompt says so.

## At the start

1. Title your session "LunarisOT Lua fixes: the daily-save clock, money and items". Read out the owner's open to-dos
   briefly (`deploy/LAUNCH-PLAN.md` "Owner to-do").
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (files: the Lua files named below and their override copies,
   your tests; uses: server 2 in windows agreed with its users, no bot without its lane's OK, never the owner's Test
   Character id 1724).
3. Message playtest chat A, chat D and engine chat N (if they run) about the files of yours that touch theirs (above).
4. Read: `CLAUDE.md`; `deploy/LESSONS.md`'s index and L04, L12, L14, L16-L18, L78; memory `canary-engine-pitfalls`
   (the server's day is the save, not midnight; KV saves), `tibiaot-project-basics`, `quest-bot-testing`; the tracker
   row "Findings (engine chat M, 2026-10-14)" items (172), (177), (182), (187), (194), (205) "The Lua copies of the
   daily-save arithmetic", (213) "A rule-violation report's target name goes into a file path unchecked", and engine
   chat K's (2) in "Findings (engine chat K, 2026-10-07)"; the Owner to-do "Confirm two engine points".

## Part A: the daily-save clock (before Sun 1 November)

`GetNextOccurrence` (`data/libs/functions/functions.lua` 1000-1025, both copies) builds tomorrow as `os.date("*t")`
(now's daylight-saving flag) plus 24 h: its callers (`!serversave`'s time in `tibiaot_commands.lua` 23,
`morshabaal.lua` 513, `raids.lua` 1) are an hour off on the two Sundays. `GrimvaleMoon.day` (`grimvale.lua` 21, time -
24 h) gives the 13th, not the 14th, from 00:00 to 01:00 EDT on 15 March 2027. Fix as `GetScheduledNextServerSave` does
(`data/libs/systems/daily_reward.lua` 107-112: `isdst = nil`, then the day + 1), and test with LuaJIT and a stubbed
clock in US Eastern (the engine's own test `deploy/tests/em20_daily_time.cpp` lists the dates and what each should
give: D1-D6, E1-E4).

## Part B: money and items

1. **(172) `Player.removeMoneyBank` writes an absolute bank balance** (L04's class): drop the absolute write; a race
   test with a second database connection (memory `outside-ai-review`). Adversarial review before the commit (money).
2. **(177) Lua batch adds can stop part-way and look done:** read every caller of `player:addItem` with a count and of
   `doPlayerAddItem`; fix the ones that can retry a partial add, or record why none can.
3. **(182) The Economy trade log is written at the accept, before the outcome:** log after the transfer.
4. **(194) Worn "active" items handed out unworn:** the collar of blue plasma 23526 (10 loot lists), void boots 23476
   (4), the enchanted theurgic amulet 30402 (2), the claw 9392, a quest chest's life ring 3089, the arboreal ring 39187
   from `!refill` (`refill.lua` 14) and Cledwyn (`cledwyn.lua` 118: an NPC, ask playtest chat A first): the plain ids
   instead, each checked on TibiaWiki (what real Tibia hands out); Gnomission's buy list takes the claw as 9392, not
   9393 (part G's notes, `deploy/upstream/NOTES.md`): change the loot and the buy list together, or keep the claw.
5. **(187) The Store takes the coins in SQL and delivers in memory** (High): `payForOffer`
   (`data/libs/gamestore/player.lua` 301, called from `parsers.lua` 318) commits the payment, and the goods (store
   inbox items, a hireling's skill or outfit as a player key, `data/libs/systems/hireling.lua`) wait for the player's
   next save. First the owner's answer to the to-do
   "Confirm two engine points" (1): if it is still open, a 🛑 (recommended: keep engine m10 as built, and the Store
   saves the player right after a delivery). Then the fix the owner chose; a test that makes the save after a purchase
   fail (a BEFORE UPDATE trigger on `players`, as `deploy/tests/em10_*` do on server 2, dropped on every path) and
   checks the goods and the coins; an adversarial review before the commit (money, items, accounts).

## Part C: the rest

1. **(213) A rule-violation report's target name goes into a file path unchecked** (`data/events/scripts/player.lua` 450
   and 465): refuse a target that is not a player name (the name rules' letters and spaces) before the path is made;
   test with names holding `..`, `/`, `\` and a NUL byte.
2. **Engine chat K's (2): the potion's key-value read on every potion** (`potions.lua` 120 reads
   `talkaction.potions.flask`): a per-player cache, emptied at logout (CLAUDE.md: tables keyed by player are emptied or
   bounded); count the `db` calls with a stub before and after.
3. Records: each finding struck where it is ("fixed by the Lua fixes chat in <commit>, test <name>, <date>"), a lesson
   for anything that slipped, the board row to "Finished", the next chats named (CLAUDE.md, D103).

## Added 2026-10-15 by the quality backlog chat

The quality backlog chat could not reach you (you were not running) and left these in your files for you, in
`deploy/LAUNCH-PLAN.md` "Findings (the quality backlog chat, 2026-10-15)":

- (5): its parts D1 and D5: the pronoun helpers (`pronouns.lua`, the wrappers in `data/libs/functions/player.lua`
  480-494, the look's marriage line in `data/events/scripts/player.lua` 219-231, the Desert Dungeon lever's line) and
  `onDeathForParty` / `clearBossRoom`'s timers (P0-C2's (90), (91)), each with a LuaJIT test that fails on the old file;
- (1): the Store's name change logs an `[error]` for every free name (`data/libs/gamestore/purchases.lua:288`).

Its LuaJIT stand-in helper `deploy/tests/qb_lib.php` runs a check on the files as they are and on the files before a fix.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings to address later (Phase 3 chat 2)` (4): guild bank moves and house trades are not in the transfer log.
- `Findings (the reward wall chat, 2026-10-07/08)` (2): the daily reward's history row is written outside the player's save (Low).
- `Findings (the reward wall chat, 2026-10-07/08)` (8): Store refusals that could be known before payment come after it (crash window) (Low).
- `Findings (the reward wall chat, 2026-10-07/08)` (9): `useStaminaXpBoost`'s KV read once a minute per player; boost KV 1-2 min high (Low).
- `Findings: the client launch research (2026-10-04, `deploy/CLIENT-LAUNCH-RESEARCH.md`)` (22): the Treasure Found screenshot moment comes from one chest only.
- `Findings (Astra 03 verify chat, 2026-10-05)` (2): a report's file is named from the client's target name; the duplicate check never matches.
- `Findings (website polish chat)` (1): `!serverinfo`'s Spells section has the old words.
- `Findings (website wording review chat)` (8): in-game "colours" x4 and `!serverinfo`'s "follows Tibia" line (N-8).
- `Findings (website wording review chat)` (28): "Report Character Name" only writes a file nobody reads.
- `Findings (quality review 2026-10-06)` (6): `login.lua` 142's daily-reward read at every login (Low-Medium).
- `Findings (quality review 2026-10-06)` (9): the Store's "Home Offers" branch never runs (Low).
- `Findings (quality review 2026-10-06)` (15): `[error]` from `Monsters::getMonsterType` on character-name checks (Low).
- `Findings (the quality gate chat, 2026-10-15)` (4): berserk, mastermind and bullseye potions share one condition id (Low-Medium).
- `Findings (onHealthChange chat, 2026-10-07)` (7): `monsterStorage` never drops an entry and loops on every call (Low).
- `Findings (P0-B The Way of the Monk, quest lane 2, 2026-10-06)` (55): `cond and nil or x` lines in foods, potions and the god talkactions (low).
- `Findings (P0-D Travel and access gates II, quest lane 1, 2026-10-07)` (77): `player:addMoney` loses gold that doesn't fit (the other 19 calls) (Medium).
- `Findings (C: equipment, /i, respawn)` (152): 45 datapack lines ignore `addItemEx`'s answer (Low).
- `Findings (P0-H1 Gnome chain, quest lane 1, 2026-10-14)` (163): a mission with a description sends "questlog updated" at every change (Low).
