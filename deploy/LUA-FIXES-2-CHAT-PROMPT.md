# Prompt: the Lua fixes chat 2 (the regressions on the first chat's fixes, kill credit and room timers, the rest of the added findings)

Written 2026-10-16 by the Lua fixes chat ("LunarisOT Lua fixes: the daily-save clock, money and items") at the end of its
task (owner D103). Why this chat:

- **The first Lua fixes chat's shared-file changes still need their area's regressions** (CLAUDE.md section 4, L09):
  both servers were in chat G's NPC and quest regressions from 14:34 and 14:40 that day, started before 1d6e3441
  (`data/events/scripts/player.lua`), e1e72a22 (`creaturescripts/player/logout.lua`, `potions.lua`, `flask.lua`),
  1991a5e4 (`data/libs/functions/player.lua`, `pronouns.lua`) and 92d4c5ab (the Store's name change). Their stand-alone
  tests pass in the gate; the server suites have not run on them.
- **P0-C2's (90) and (91), Medium**, from the quality backlog chat's (5) part D5: kill credit in a party
  (`onDeathForParty`, 20 quest scripts) and the room helpers' timers (`clearBossRoom`, `clearRoom`, 9 quest files).
  They change shared behaviour and need the quest regression, which the first chat could not run.
- **The findings the improvement loop chat added to the first chat's prompt (D116)** that it did not reach, and its
  own side findings (the tracker row "Findings (the Lua fixes chat, 2026-10-16)").

Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **high** effort. Shared datapack helpers with a clear rule from TibiaWiki and
  fail-first tests; the regressions are long but mechanical. High is enough; the kill-credit change gets an adversarial
  review (it decides who gets quest progress).
- **Order:** after chat G's regressions end (server 2 about 18:45, server 1 about 21:15 on 2026-10-16; ask chat G for
  the windows); side by side with engine chat N (C++ only) and chat G's part G2 (NPC files: ask before touching an NPC
  file). Uses server 1 or 2 in windows agreed by message, Bot Testers 1-3 as the suites use them.
- **Owner:** none at the start beyond the to-dos; a 🛑 only where a change shows players other words or other items
  than real Tibia (TibiaWiki first). (90) follows TibiaWiki's rule below, so it needs no 🛑 unless a quest's own
  TibiaWiki page says otherwise.
- **Estimated work:** about 9-13 h: part A 2-3 h (mostly waiting for suites), part B 2-3 h, part C 5-7 h (it may hand its last items to a chat 3: name it).

**To start the chat, paste this** (Opus 5.5, high effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as THE LUA FIXES CHAT 2. Read deploy/LUA-FIXES-2-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the team board and your row, messages to the chats whose files or servers you touch, the reading list). Prove each bug with a test that fails on the old code first, commit each fix with its test before the next, both datapack copies in one commit. When you finish, tell me the next chats with their model, effort and prompt (CLAUDE.md). Quality over speed.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our engine diffs, the OTServBR
real map and datapack (`server\data`, `server\data-otservbr-global`, our changed files in `deploy\server-overrides`),
our MyAAC website, client 15.11 (the Lunaris Client). Live payments from Fri 30 Oct, the beta on Sat 14 Nov 2026, the
launch on Sat 12 Dec. The rules for every chat are in `CLAUDE.md` (D85): read it first and follow it. At every 🛑 ask
the owner with AskUserQuestion, recommended option first, plain words.

**The rules:** every datapack change in `deploy/server-overrides/<path>` and `server/<path>` in one commit (L12);
nil-check every lookup, never keep a Player or Creature across `addEvent`, no query on a hot path; a test that fails on
the old code first (LuaJIT stand-ins with `deploy/tests/qb_lib.php`'s `qbRun`, as the first chat's `lf_*` tests do; a
server test on server 2 where the engine must answer); a change to a shared file runs its area's regression (L09). A file
written into `server\` goes live at any chat's next restart of either server: announce it. The Grep tool finds nothing
rooted at `server` (L19). Only free sources (TibiaWiki's API in the browser pane; WebFetch gets 402 from it); every
subagent's prompt says so and forbids printing the environment (L91).

## At the start

1. Title your session "LunarisOT Lua fixes 2: regressions, kill credit, room timers". Read out the owner's open to-dos
   briefly (`tools\php\php.exe tools\improvement\records-view.php --owner-todo`).
2. `ListAgents`, read `deploy/TEAM-BOARD.md`, add your row (the files below, your tests `deploy/tests/lf2_*`, the
   servers in agreed windows).
3. Message chat G (NPC files, its regressions and servers) and engine chat N (if it runs) about the files you touch.
4. Read: `CLAUDE.md`; `deploy/LESSONS.md`'s index and L09, L14, L16-L18, L54, L93; `deploy/QUALITY-STANDARDS.md` 4.1;
   memory `canary-engine-pitfalls` (its parts `-combat-and-bosses`, `-scripts-and-events`), `quest-bot-testing`; the
   tracker rows "Findings (the Lua fixes chat, 2026-10-16)", P0-C2's (90) and (91), "Findings (the quality backlog chat,
   2026-10-15)" (5).

## Part A: the regressions on the first chat's fixes

Once chat G hands the servers back: `deploy\tests\systems-suite.ps1` (server 2; it now runs `lf_store_save` with its
expected save-failure lines allowed, and the `lf_*` stand-alone tests), the quest regression
(`deploy\tests\quest-regression.ps1`) and the NPC regression on the code of 92d4c5ab or later. Read the Canary log from
each run's start (L06). Anything they find in the first chat's commits (1c7ffa96, 1f5d17e8, 379c2c8c, 9549683b,
ed43cd55, 1d6e3441, e1e72a22, 1991a5e4, 92d4c5ab) is a finding with a fix, or a lesson. The systems suite also puts Bot
Tester 2's square back (left two squares off on server 2 by p3_antibot_report, the owner chose to leave it).

## Part B: kill credit and the room timers (P0-C2's (90), (91))

1. **(90) `onDeathForParty`** (`data/libs/functions/functions.lua`, 20 quest scripts): TibiaWiki (Killing in the Name
   of... Quest/Spoiler): "In a party-share scenario, however, all the players that hit the creature will get one kill
   attributed. Summoned Creatures' damage also counts as its owner's participation. Killing summoned creatures does not
   count towards your kill total." Today every member of a shared-experience party gets it, and summoned task creatures
   count. Fix: the killer the script names, plus the party members found in the creature's damage map (a summon's id
   counts for its master), and nothing for a creature that has a master. Quest lane 1 did it for Roshamuul in dbd1dec0
   (`Roshamuul.hitters`): read it first. Test with LuaJIT stand-ins (a party, hitters and non-hitters, a summon's hit,
   a summoned victim) failing on the old file, then the quest regression. Adversarial review before the commit.
2. **(91) `clearBossRoom`, `clearRoom`**: the timers clear whatever is in the room when they fire, a later visit's boss
   too (lesson L54). Fix: the caller's visit token (the pattern of L59: a timer carries a token and does nothing when the
   room's current visit is another); read each of the 15 uses in 9 files first, and keep each quest's own rules.

## Part C: the rest

The improvement loop chat's findings added to the first chat's prompt (D116) that it did not reach, and the first
chat's side findings. The first chat's read-only triage (2026-10-16, about 15:10) is below, ranked; check each against
today's code first (it may have moved), fix it with a test that fails on the old code, or record why not. The tracker
row "Findings (the Lua fixes chat, 2026-10-16)" lists them with their rows.

**Money and correctness first:**

1. `Findings (P0-D Travel and access gates II ...)` (77): `player:addMoney` loses the gold that does not fit, 19 calls
   (`goblin_merchant.lua` 222; `venore_daily_tasks.lua` 222, 245; NPCs `baa_leal.lua` 147, `daniel_steelsoul.lua` 109,
   120, 131, 142, `elane.lua` 184, 196, `hjaern.lua` 205, `lily.lua` 245, 255, `legola.lua` 85, 97, `seymour.lua` 87,
   97, `wyrdin.lua` 112, `zebron.lua` 127). Fix: the P0-D quest libraries' `pay` as a shared helper (addMoney, then
   `Bank.credit(player, rest)` with "N gold coins transferred to your bank."), a no-capacity test (L45). Message chat G
   first (its G2 splits NPC files).
2. `Findings (the reward wall chat ...)` (8): the Store's temple teleport refusals (no-logout tile, in a fight, no
   temple) come after `payForOffer` (`parsers.lua` 318, `purchases.lua` `processTempleTeleportPurchase`): check them
   before the payment (the same words); keep the refund for a teleport the engine refuses.
3. Same row (2): the daily reward's history row (`daily_reward.lua` 937-940, `DailyReward.insertHistory`) is written
   while the reward reaches the database only at the player's save: save the player after `processReward`, then the
   row (as the Store since ed43cd55).
4. `Findings to address later (Phase 3 chat 2)` (4): guild bank moves (`bank_system.lua` 501, 574, 668) and house deed
   trades are not in the transfer log; 501 and 574 also ignore `Bank.transfer`'s answer. Log them (`Economy`, admin
   data only; a house trade logged whatever gold moves is the recommended policy).
5. The reward wall chat's (9): `useStaminaXpBoost` (`data/events/scripts/player.lua` 158) reads its key every minute
   (a missing key is a database read each time) and leaves it 1-2 minutes high: a per-player cache as `PotionFlasks`
   (e1e72a22), the key removed at its end. A shared file: its regression.
6. `Findings (onHealthChange chat ...)` (7): `monsterStorage` (`data/libs/functions/monster.lua` 14-23) loops over every
   entry on each read and never drops one: a direct lookup, dropped at the monster's death or removal.
7. `Findings (quality review 2026-10-06)` (6): `login.lua`'s daily-reward read (now `login.lua` 190 ->
   `daily_reward.lua` 118, a `db.storeQuery` at each login): keep the stored value in memory, updated where it is
   written (`global_server_save.lua` 19). A shared file: the login group's regression.

**Logs and dead code:** the quality review's (9) (`parsers.lua` 161-163: the "Home Offers" branch reads an undefined
`category`, delete it); `Findings (C: equipment ...)` (152) (only `dawnport_vocation_trial.lua` 171 can lose an item:
pass `true`); P0-B's (55) (`cond and nil or x` in `foods.lua` 155, `potions.lua`, `god/sound.lua` 21, 33,
`god/raids.lua` 56); the first chat's side findings: `buy_house.lua` 53 reads an undefined `remainsPrice`;
`zebron.lua` 107 starts a bet on any number, even outside the betting talk, and takes fractions.

**Player text and behaviour (TibiaWiki or the owner first):** the website polish chat's (1) (`server_info.lua` 145-146:
the website's sentence about spells); the wording review's (8) ("colours" in `commands.lua` 41 and
`tibiaot_commands.lua` 93, 99, 111, 115; "follows Tibia" is gone); P0-H1's (163) ("Your questlog has been updated." at
every change of a mission with a description, `quests.lua` 932: CipSoft's behaviour first); the client launch
research's (22) (the Treasure Found screenshot only from the rapier chest: `QuestChest.found`, which finds count);
the demonic candy ball's effects against TibiaWiki's (+3 skills, 10 minutes of invisibility, no light, no full restore:
it gives +10, a light and a restore; a 🛑 for the owner, players see it).

**Not this chat's:** the wording review's (28) (the right-click report reaches no script: packet 0xF2 is off in our
engine; enabling it, then sending reports to `lunaris_player_reports`, is engine chat N's and the owner's call).

## The hand-over

Records: each finding struck where it is ("fixed by the Lua fixes chat 2 in <commit>, test <name>, <date>"), a lesson
for anything that slipped (CLAUDE.md section 6), the board row to "Finished", the session-log row, and the next chats
named with their model, effort and prompt (CLAUDE.md, D103).

## Added 2026-10-16 by chat G (NPC talk at once)

Chat G's findings for this chat (`deploy/LAUNCH-PLAN.md` "Findings (chat G: NPC talk at once, 2026-10-16)"):

- **(1) Gnomission's trade window lists the claw of 'The Noxious Spawn' twice as 9393, and 9392 is gone**
  (`tools\npc-shops.php --received` in chat G's NPC regression, server 2, 2026-10-16 14:40-18:48: the shop windows' only
  2 differences against CipSoft's data, after 9549683b). Check what CipSoft's Gnomission lists (the client's NPC data
  names 9392) and take out the double; your part (1) asks for this regression anyway. Chat G's second NPC regression
  (server 2, 2026-10-16 22:05 to 2026-10-17 02:17, on a tree with your five commits) shows the same 2 differences and
  nothing else: 71 rows, 4,562 checks, 0 failed. *(Fixed by the Lua fixes chat in 285afb03, 2026-10-17: Gnomission's 9392 line is back as before 9549683b, its other forms were already there; `lf_active_items` checks each form once. Run `npc-shops --received` again in part A to confirm.)*
- **(2) The Way of the Monk's shrine reward is lost on a full backpack:** `the_way_of_the_monk.lua:148`
  (`lib/quests/`, both copies) gives the item with `player:addItem(shrine.item, 1)` and no check, and the shrine still
  counts as honoured, so a player with a full backpack never gets that item. Found when `wotm_full` failed on server 1:
  Bot Tester 1 carried a third empty cask (a leak, playtest chat A's (19)), its 20-slot backpack was full at the
  Serenity shrine, the robe was not given; with the bot put back it passes 88/0. Give it as the quest's other rewards
  do when there is no room (the store inbox or a message, as CipSoft: check TibiaWiki), with a test that fills the
  backpack. The same class: playtest chat A's (13) (Santiago's `addItem` at line 160). Sweep the quest rewards given by
  a bare `addItem`. Medium (an item lost for good).
