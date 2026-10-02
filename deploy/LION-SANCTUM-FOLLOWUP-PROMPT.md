# Prompt for the Lion Sanctum follow-up chat (An Ancient Feud, the last 5%)

Written 2026-10-02 after the Lion Sanctum chat (owner: "lets keep these things in mind, craft a prompt we can complete
or fix the next steps with"). The quest is built, tested and confirmed (D40); this chat closes what was left open. It
comes next in line, before the client, Duelling Arenas and Narai chats. Everything below the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The Lion Sanctum chat (2026-10-02) built the real
Tibia quest **An Ancient Feud** end to end; I confirmed all its decisions (D40, D-AF1..D-AF20) and lines. This chat
finishes the remaining ~5% and fixes what the last chat found. Read first: `deploy/LION-SANCTUM-DESIGN.md` (design,
decisions, our lines, Quest Log texts), the "Lion Sanctum chat" section of `deploy/LAUNCH-PLAN.md` (rows and findings
(1)-(6)), the An Ancient Feud rows in `deploy/PATCHES.md`, and the memory notes quest-bot-testing,
canary-engine-pitfalls, n3-dialogue-workflow, npc-audit-sources. The code: `data-otservbr-global/lib/quests/
ancient_feud.lua` (`AncientFeud`), `scripts/quests/grimvale/ancient_feud_*.lua`, the NPCs domizian/rhargu/heliodor/
a_skull, tests `deploy/tests/af1`-`af9` with `af_lib.lua`.

Work like the previous chats: show me the plan first, ask me at every 🛑 with AskUserQuestion (recommended option first,
plain words), one commit per change, every change tested with bots, quality over speed. Do the parts in this order; if
the chat runs long, stop after a finished part and leave the rest as tracker rows.

**Part 1 - Bot Tester 2 drift (finding (6), test fix).** Every `p3_moon_hunts` run leaves Bot Tester 2 (level 8
paladin) +5 health, +10 mana, +10 capacity: its claim lifts it to level 9, and Canary's `Player::removeExperience`
takes off only the no-vocation gains when the level drops to 8 (the death path is uneven too, from 8 to 7). Fix the
test so both bots end exactly as they started (record health/mana/capacity before; `getMaxHealth`/`getCapacity`
include equipment, wheel and bonus values while `setMaxHealth`/`setCapacity` set the base, so restore by the
difference, or keep Bot Tester 2 from levelling). Check the bots' rows in the database before and after (the query
pattern is in the 2026-10-02 chat: `mariadb.exe -h 127.0.0.1 -P 3306 -u canary canary`, password read from
`server/config.lua`, never printed; quote SQL with single quotes in PowerShell, backticks are its escape character).
Then 🛑 the engine side for real players: a Lua guard (e.g. an advance/login check that resets health/mana/capacity to
the vocation formula for levels <= 9) or wait for the next engine. Show me what a level 8/9 player gains or loses now.

**Part 2 - the four beasts' fight timer (finding (2)).** `scripts/quests/grimvale/actions_portal_minis_ancient_feud.lua`
uses `timeToFightAgain = 10` hours for Katex Blood Tongue, Srezz Yellow Eyes, Utua Stone Sting and Yirkas Blue Scales;
TibiaWiki BR says 20 hours. Check TibiaWiki EN (each boss page's cooldown) and BR, then 🛑 with the sources. If it
changes: the slab's message, a PATCHES row, a test.

**Part 3 - one real boss kill (what the last chat only unit-tested).** Prove the D-AF5 rule end to end: one of the four
beasts killed for real by Bot Tester 1 through its slab and room, the item in the reward chest, the statue taking it.
Keep the bot alive: create and kill the boss from Lua in the same tick (reward-boss participants come from the
target list: `monster:addTarget(bot)` first, memory canary-engine-pitfalls), never leave the bot in the boss room.
Record and restore everything the kill changes: its bosstiary/boss kill count, the boss cooldown, the reward chest,
experience, Hall of Fame firsts (`HallOfFame`, a test kill must not become a "first": check how earlier tests avoided
it). If a clean restore is not possible, 🛑 before killing.

**Part 4 - the talking skulls at real night.** The tests forced `AncientFeud.isNight`. Run `af2_investigation` (or a
small skull-only test) once inside the real window, real xx:45 to xx:15 (Tibian 18:00-06:00), without forcing the clock,
and once outside it.

**Part 5 - Domizian's look (finding (4)) and the stump (D-AF15, finding (3)).** Look again for Domizian's real outfit
(TibiaWiki EN/BR picture and infobox, outfit-images.ots.me renders, the client's appearance data) and show me the 2-3
closest outfits as pictures; 🛑 pick. The stump that gives 5 lion's manes (TibiaWiki spoiler: on top of the Lion's Rock
entrance, about 33136,32353,5; our map has dry grass there; no "Stump" page): search once more (TibiaWiki BR, item
pages, transcripts, Crystal Server). If nothing says what it does, 🛑 build it our way (a stump created from Lua at
startup, 5 lion's manes once per character during Rhargu's demand, a short message of ours) or leave it out.

**Part 6 - a playtest guide for me.** Write `deploy/LION-SANCTUM-PLAYTEST.md`: how I play the whole quest with my own
character, step by step (where to go, what to say, what to bring), plus GM shortcuts to jump to any step
(`/setstorage <key or path>, <value>[, <name>]` with the `AncientFeud` keys, items with `/i`), what I should see at each
step, and how to reset my character afterwards. Check every command in the game before writing it down. In plain
words, short lines.

**Only if time is left:** Daniel Steelsoul's plain CipSoft topics (name, job, castle, enemy, Excalibug, Maeryn,
Grimvale... - finding (1)) as an N3 block from the CipSoft transcript, without The Curse Spreads missions (those stay
N4).

**Checks before you finish:** startup 0 warnings; `tools/storage-check.php` 0 missing; every new or changed test green;
`af1`-`af9`, `af4_phrase_*`, `n3_ancient_feud` and `p3_moon_hunts` green on the final build; `deploy/tests/npc-regression.ps1`
(whole set, about 2h45; run it while you write the docs) green if any NPC file changed; the bots exactly as recorded at
the start (check the database). Finish with PATCHES rows, the tracker (close or update findings (1)-(6), a session-log
row), memory notes, and a short plain summary: done and tested, open and why, what I need to decide.

Hard rules (as always): datapack changes in both `server/` and `deploy/server-overrides/` (`tools\copy-to-overrides.ps1`)
with a PATCHES.md row; no engine C++, no `.otbm` edits (a missing map object is created from Lua at startup), no 15.13+
packets; 🛑 before any download. Test accounts in `setup/` (never print passwords); bot tests one per `run.ps1` call;
never pipe or redirect `run.ps1` or anything that starts canary.exe (Start-Process with output files); pick our
canary.exe by path; finish bot tests before the 06:00 server save. Commit with `git commit -F` and a BOM-less UTF-8 message
file, staging only your own files (several rows in one file: stage an in-between version with `git update-index
--cacheinfo`); after editing a file with mixed line endings check `git diff --stat`. In-game texts: headings, blank
lines, at most 30 letters a line, plain words. Anything not fixed on the spot goes into the tracker as a finding.
