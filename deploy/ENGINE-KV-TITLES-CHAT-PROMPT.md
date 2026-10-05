# Prompt: engine chat J (progress saved at logout, the Cyclopedia titles, optionally the Resting Areas)

Written 2026-10-05 by the P0-E2 chat at the owner's request: "give me a detailed prompt for another chat to complete
these: Game progress can roll back after a crash ... Bestiary class titles check the wrong creature". Both are
LAUNCH-PLAN "Quests and custom content", row "Findings (P0-E2 chat, 2026-10-05)", findings **(35)** and **(36)**.
Part C (D45, the Resting Areas, finding (38)) runs only if the owner confirms it at the start. Everything below the
line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort. C++ in the save path (a mistake there loses or duplicates player
  data) and open research on what each title needs: judgement, not a plan to follow.
- **Order:** any time after P0-E2 (done 2026-10-05), **before the beta (Sat 14 Nov)**: finding (35) is a crash
  rollback that can duplicate boss loot and quest rewards. Not beside R1 (beta readiness needs the build unchanged).
- **Side by side:** research and code run beside any chat; the build is installed on **both** test servers (server 2
  copies server 1's exe when it starts): only when no chat is testing, after messages.
- **Owner:** one question round at the start (Part C yes/no; anything the title research leaves open), then the soak
  test (the side-project engine must not run).
- **Estimated work:** about 8-12 h (Part A 3-4, Part B 3-5, Part C 3-4 if confirmed, the proof and install 2).

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/ENGINE-KV-TITLES-CHAT-PROMPT.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents and messages to the other chats, the reading list, my questions), then do parts A to D in order. Research before fixing, every fix tested and committed before the next, and talk to the other chats before every restart, engine install or shared-file edit.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`): Canary v3.6.1 with our own engine diffs
(`deploy/canary/fixes/`, 71 on 2026-10-05), client 15.11, the OTServBR real map, launch Sat 12 Dec 2026 (beta Sat 14
Nov). This chat fixes two engine bugs the P0-E2 chat found and recorded, and, with my yes, a third change I decided
earlier. My words for this project: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask
me with AskUserQuestion: recommended option first, plain words.

**The rules for engine work (D65, LAUNCH-PLAN Decisions: "C++ where truly necessary", done the safe way):** one small
diff per bug in `deploy/canary/fixes/`, made with `deploy/canary/make-fix.ps1` (`-Start -Name <name> -Files ...`, edit
the work copy, then `-Name <name>`); `server\src` itself is never edited; build with `deploy/canary/build-canary.ps1`
(into `deploy\out\canary-build`, never over the running server); protocol 15.11, the Standard Client, saves and the
database stay compatible; per diff a PATCHES row (`deploy/PATCHES.md`, "Our own engine build"), a tracker line and a
test; the exe before kept as `server\canary-before-<name>.exe`. **Names:** the next free letter series after the newest
file in `deploy/canary/fixes/` (P0-E2 used i01-i08 on 2026-10-05, so probably `j01`, `j02`, ...): check with
`ListAgents` that no other chat is taking the same letter.

## At the start

1. Read out my open to-dos briefly (LAUNCH-PLAN "Owner to-do", with their sources).
2. `ListAgents`, then **message every busy chat**: who you are (engine chat J), what you will touch (the C++ diffs
   below, `deploy/PATCHES.md`, `deploy/LAUNCH-PLAN.md`, and with Part C a datapack zone file), that you will build and
   install a new canary.exe on both test servers later; ask for their test times and restart plans.
3. Read: LAUNCH-PLAN "Quests and custom content", the row "Findings (P0-E2 chat, 2026-10-05)" (findings (35)-(42));
   the "Blocked" row "Health and mana regenerate in protection zones" and D45 in Decisions; `deploy/PATCHES.md` "Our
   own engine build" (the rows a08 (the wheel's KV keys saved with the player) and i01 (titles load before the login
   check)); the memory notes `canary-engine-pitfalls` (the blocks "wheel review" on the KV store and "P0-E2"),
   `quest-bot-testing`, `owner-engine-side-project`.
4. `git log --oneline -15` and `git status`: uncommitted files belong to other chats; never stage them.
5. **🛑 One question round:**
   - **Part C, the Resting Areas (D45):** do it in this chat (recommended if I still want it as Tibia: it shares this
     chat's build and proof, so it costs about 3-4 hours more instead of a chat of its own), or leave it for later, or
     drop it (keep Canary's way).
   - Anything Part B's research cannot settle (see there): ask with the facts found.

## Part A: a player's progress is saved with the player (finding (35))

**The facts (P0-E2, read in the code on 2026-10-05):** `KVStore::set` (`src/kv/kv.hpp`, `kv.cpp`) keeps every
key-value write in memory; the database gets them only from `SaveManager::saveAll` (`src/game/scheduling/
save_manager.cpp`: the save interval, hourly in our `config.lua`, the 06:00 server save, a shutdown) or when a key
is evicted. A logout (`IOLoginData::savePlayer`, `src/io/iologindata.cpp`) saves the player's items, storages and
stats, and since a08 the wheel's keys (`saveKVModGrades`, `saveKVScrolls`), but **no other key**. So after a crash up
to an hour of KV writes is gone even for players who had logged out, while their items stay: a boss's loot kept and
its cooldown (`boss.cooldown.*`) gone (fight again, loot again), a quest chest's "completed" flag gone (claim again),
the daily-reward streak, Soul War taints, title and badge unlocks, weapon proficiency and our own KV (VIP/loyalty, the
Ancient Tombs' marks, the Store inbox allowance) rolled back.

**The goal:** a player's own keys (`player.<guid>.*`) and its account's (`account.<id>.*`) reach the database with the
player's save (logout, the save interval, `/save`), in the same transaction as the player's rows where the code
allows (as a08 does for the wheel), so items and progress can never disagree after a crash. The global save still
writes everything else.

**Work it out in the code first, then write it down in the PATCHES row:** how to find the keys to write (the store's
in-memory entries with the player's prefix, or a dirty set); tombstones (`KV::remove` stores `ValueWrapper::deleted()`:
the save must delete the row); eviction; account keys shared by several characters; the threads (`schedulePlayer` runs
`doSavePlayer` on the thread pool under `Player::PlayerLock`; the store has its own mutex: no lock-order inversion);
the cost of a logout with a few hundred keys.

**Tests (each committed):** (1) a bot sets a key and logs out: its `kv_store` row is in the database at once, with no
server save in between; a removed key's row is gone. (2) **The crash test, on server 2 only** (announce it): a bot
gets a boss cooldown and an item, logs out, `canary.exe` of server 2 is killed (`Stop-Process -Force` by its path,
never the owner's side-project engine), server 2 starts again: both are there. Also kill it with the bot online and
write down what is lost: items and keys since the last save, the same way (consistent). (3) `bot_snapshot.php compare`
sees KV changes right after a logout (today only after a restart). (4) Logout and save times before and after.

## Part B: the Cyclopedia titles that look at the wrong thing (finding (36))

**The facts:** `Game::m_titles` (`src/game/game.cpp`, about lines 477-546) declares the titles. **Titles 34-53** (the
20 Bestiary class titles: Bipedantic, Blood Moon Hunter, Coldblooded, Death from Below, Demonator, Dragonslayer,
Elementalist, Exterminator, Fey Swatter, Ghosthunter, Handyman, Huntsman, Interdimensional Destroyer, Manhunter, Master
of Illusion, Ooze Blues, Sea Bane, Snake Charmer, Tumbler, Weedkiller) pass the Bestiary class number (`BestiaryType_t`,
1-21) as `race`, and `PlayerTitle::checkBestiary` (`src/creatures/players/components/player_title.cpp`, about lines
246-260) uses it as a creature's race id: `isCreatureUnlockedOnTaskHunting(getMonsterTypeByRaceId(race))`, so each
title follows one unrelated creature. **Title 54 Executioner and 59 Boss Executioner** (`race == 0`) are a "todo" and
can never be earned. **The Bosstiary titles 55-64** pass the rarity (Bane, Archfoe, Nemesis) as `race`: the "10 or
more" and "40 or more" ones count the kills of the creature whose race id equals the rarity's number, the "all" ones
check one creature too.

**Research first** (TibiaWiki EN, revisions before 2025-10-14 (our version 15.11), then TibiaWiki BR; never leaked
datapacks or private-server files): what each title needs exactly: "Unlocked all Humanoid Bestiary entries" = every
entry of the class completed (all kills) or only unlocked; which creatures a class holds in **our** version (Canary's
Bestiary data, the 15.11 client's list: creatures from later versions do not count); what "unlocked" means for a boss
(the first kill?); whether these titles stay once earned (TibiaWiki "Cyclopedia", Titles: i01's note says the Bestiary
titles are not permanent) and what happens when a class gets a new creature. Write the answers with their sources in
the PATCHES row; a choice no source settles follows CipSoft's pattern, is marked "ours" and goes to my Owner to-do.

**The fix (one diff):** a real check per class (count the class's entries and the player's completed ones, with
Canary's Bestiary helpers; find the right ones), Executioner (every class), the Bosstiary titles by rarity (Canary's
Bosstiary helpers; the boss kill counts live in the storages 61305000 + race id), Boss Executioner. Keep i01's order
(load, then check). The check runs at every login for every title: count each class once per check.

**Tests:** a bot with a whole class's kill counts set gets the title at the next check (login); one creature short:
no title; a non-permanent title earned and then no longer deserved goes; a Bosstiary case of each kind; the bot put
back exactly (record its bestiary and title KV first). The Standard Client's Cyclopedia shows the title: ask me to
look (I cannot be replaced in CipSoft's client).

## Part C (only with my yes at the start): health and mana in protection zones as Tibia (D45, finding (38))

**What real Tibia does** (TibiaWiki "Protection Zone", revision 859425; "Resting Area", revision 989399 of
2023-01-13; "Daily Reward System", revision 905700): in a protection zone a character regains no health or mana
(recovery spells included) **unless** it has the daily-reward streak bonus (day 2: health, day 3: mana, day 4:
stamina, day 5 and 6: double health and mana, day 7: soul) **and** the zone is also a **Resting Area**: inside a
depot (except Krailos, Feyrist and Bounac), a temple, every rentable house and guildhall, the Adventurers' Guild. The
status bar shows "Within Resting Area" (no bonus active) or "Within Active Resting Area" (bonus active) there only.

**What Canary does:** `ConditionRegeneration::executeCondition` (`src/creatures/combat/condition.cpp`, about lines
1478-1537) gives the streak bonus in **every** protection zone (boats, shops, quest rooms), and
`Player::getClientIcons` (`src/creatures/players/player.cpp`, about lines 908-918) sends the resting status for every
protection-zone square (`ProtocolGame::sendRestingStatus`); look for the stamina and soul parts too (condition.cpp
about line 1714).

**The work:** a datapack list of the resting areas (one Lua zone file, e.g. a `Zone` named `resting-area` with
rectangles: every temple's and depot's protection zone and the Adventurers' Guild; generate the rectangles from the
map: the protection-zone squares connected to each depot locker and to each town's temple position, then check them),
house squares from the engine (`Tile` house flag), and one diff where the regeneration and the icon ask "a resting
area?" instead of "a protection zone?". Tests: a bot with streak 2/3/5 regenerates in a depot, a temple, a house, the
Adventurers' Guild, and not on a boat or in another protection zone; the icon and its text there and nowhere else; a
bot without a streak regenerates in no protection zone (as now). Players see the change only with a streak of 2 or
more; write it for the playtest guide and the GM handbook ("Helping players").

## Part D: proving and installing (D65), records

**Before building:** `deploy/canary/fixes/` may hold another chat's uncommitted diff: ask its chat whether it is final;
never ship an exe that drops or half-includes another chat's fix. **The proof, in this order:** the quest regression
on server 2 (`deploy/tests/quest-regression.ps1 -Server 2 -Restart -Full`, then `-Server 2 -Only isoy,other,
p0e2_tombs`); the client suites on server 1 (`deploy/ltc/feasibility/wheel-run.ps1`, `forge-run.ps1`,
`helper-run.ps1`) after agreeing a time with every chat that uses server 1; `p1_commands`; `tools/storage-check.php`
(arguments in its header) 0; the quest audit 0 new; the soak test `scripts/soak-test.ps1 -Minutes 10 -Bots 10` (first
check my side-project engine is not running: memory `owner-engine-side-project`; if it runs, ask me to pause it).
**Installing:** message every chat, wait until no test runs on either server, stop server 1 (Canary saved), copy the
exe keeping the old one, start it (`run.ps1 -Restart`), restart server 2 so it picks it up, check both startup logs
for 0 warnings, tell every chat it is done. Run every script through `Start-Process` with output files (never pipe
`run.ps1`, a suite or the regression); one `run.ps1` at a time per server.

**Records (shared files: stage only your own lines with `tools/git-stage-rows.php`; never `git add` a file another
chat has uncommitted lines in):** PATCHES rows; LAUNCH-PLAN: findings (35), (36) (and (38) with Part C) marked done
with commits, the Blocked row for regeneration if Part C ran, a session-log row with every commit and the proof's
results, the Owner to-do for every "ours" choice and the Cyclopedia look; `deploy/QUESTS-PLAYTEST.md` or the GM
handbook for what I should try; memory lessons (`canary-engine-pitfalls`); a short summary in plain words: what each
engine change does, what is left and whose it is.

## Done when

- (35) and (36) (and (38) with my yes) are fixed, each with its test, its PATCHES row and its tracker line.
- The proof above passes and the build is installed on both servers with the old exe kept; both startup logs show 0
  warnings.
- The records and the summary are written.
