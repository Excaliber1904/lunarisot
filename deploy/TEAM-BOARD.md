# The team board: who is working on what

Every chat keeps its own row here (`CLAUDE.md` section 2, owner decision D85). It saves messages: read the board
before you start, and message only the chats whose area touches yours.

- **Your row only:**
  - add it at the start, keep it current, and move it to "Finished" at the end;
  - stage it with `tools\php\php.exe tools\git-stage-rows.php` (this file is shared);
  - never edit another chat's row.
- **A row that looks stale** (its chat offline in `ListAgents`, no commit for a day): tell the owner, and don't delete
  it.
- **The review nights** (`deploy/QUALITY-REVIEW-CHAT-PROMPT.md`) remove "Finished" rows older than 7 days. The
  tracker's session log keeps the history.
- **The columns:**
  - **Owns:** the files and areas you change;
  - **Uses:** the servers, bots and ports you use, with times when you know them;
  - **Status:** what you're doing now and when you expect to finish.

## Active

| Chat (session title) | Since | Task (prompt file) | Owns: files and areas | Uses: servers, bots, times | Status |
|---|---|---|---|---|---|
| LunarisOT C4 Phase Regalia quest (C4) | 2026-10-06 | The Phase Regalia: numbers, perk engine, drop roll, items, tests (`deploy/quest-chats/C4-PHASE-REGALIA.md`) | new `data-otservbr-global/lib/systems/phase_regalia.lua` and its scripts, our ledger table, tests `deploy/tests/pr*`; one hook line each in `data/scripts/systems/reward_chest.lua` and the Look callbacks (`on_look.lua`, `on_look_in_trade.lua`); later Suhayla's "regalia" lines, our achievement and Hall of Fame entries, the 26 `items.xml` entries (when S2 gives ids); `deploy/content-research/phase-regalia-research.md` section 5, `deploy/quests/phase-regalia.md` as-built notes | server 1 (down now; I start it when I first need it and say so), Bot Tester 1 later for the bot tests; never server 2 (quest lane 2) | Step 1 (the numbers, desk work) from 2026-10-06 23:40; then the perk engine with stand-in ids |
| LunarisOT quest lane 1: P0-C1 Djinn + Friends and Traders (quest lane 1) | 2026-10-07 | Quest batch P0-C1: both Djinn factions and the three Friends and Traders missions (Sweaty Cyclops, Mermaid Marina, Blessed Stake), verify and fix (`deploy/quest-chats/batches/P0-C1.md`) | the Djinn NPCs (`npc/malor, alesar, alesar_functions, yaman, baa_leal, ubaid, gabel, bo_ques, fa_hradin, umar, haroun, nah_bob`), the Friends and Traders NPCs (`a_sweaty_cyclops`, `marina`, the Blessed Stake's blessing NPCs as found), `scripts/quests/the_djinn_war_quest/`, Quest Log catalogs 007, 008, 019, 020, their storage blocks (`DjinnWar`, `FriendsAndTraders`), new tests `deploy/tests/dj*`/`ft*`, truth sheets in `deploy/quests/truth/`; my own rows in the register, PATCHES, LAUNCH-PLAN, QUESTS-PLAYTEST | server 1 (restarts announced first), Bot Tester 1 for the walkthroughs (agreed with C4 by message); never server 2 | Research and truth sheets (desk work) from 2026-10-07 00:00; server tests later, announced |
| Website accounts review round 2 (the Astra 03 verify chat) | 2026-10-05 | Astra 03 rounds 2-3 (finished); then the owner's requests of 2026-10-06: the quality review night's prompt, the rules for every chat (D85) | `CLAUDE.md`, `deploy/QUALITY-STANDARDS.md`, `deploy/LESSONS.md`, `deploy/TEAM-BOARD.md`, `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` | none (no server, no bot) | Its tasks are done (2026-10-06, with the D85 commit). It stays open for the owner's follow-ups. |

## Finished (the last 7 days)

| Chat | Ended | What it left (report, tracker row) |
|---|---|---|
| LunarisOT client: login typing fix and deep check (the client chat) | 2026-10-06 | Parts A-D done: the typing fix and the character list (1e1666aa, 14efeeb1, 85a9397f, 32388c89, fa38bacc); the deep check's fixes 46c2db84, f24f7956, 0f46d7cd, c50d3c51 (c8), 5c32d19f, 4e7bb160, f7fbbdfb, 4454ee1d, c42d89c7, 5e828ea0, eb1ca48e and the test fix 2908c78d; report `deploy/CLIENT-DEEP-DIVE.md`; the tracker's Phase 4 rows (the chat's row and its findings), an owner to-do and the session-log row (the records commit of 2026-10-06); lessons L26-L30 and L19's "Seen again"; four upstream texts in `deploy/upstream/`; the owner's copy rebuilt (build 2026-10-06 eb1ca48e, test channel) and on the local downloads page; the suite test builds `deploy\out\wheel`, `forge` and `helper2` rebuilt from 2908c78d (game key checked); this chat's own test builds `deep`, `deep-notes` and `keys` are older: rebuild before use |
| LunarisOT quest lane 2: P0-B The Way of the Monk | 2026-10-06 | P0-B done: e406f387 (the quest, its tests and the PATCHES rows), the records f854b038 and 27180962 (the lesson renumbered L24); board row 3d0b2ac3; the register's P0-B row; `deploy/LAUNCH-PLAN.md` D-WM, an owner to-do, findings (53)-(56), the session-log row; lessons L24 (new) and L06, L16, L18 (seen again); `deploy/QUESTS-PLAYTEST.md` section 12; truth sheet `deploy/quests/truth/the-way-of-the-monk.md`. Server 2 handed back to engine chat J at 01:11 (no bot online). Lane 2's next batch: P0-C2 |
| LunarisOT engine chat J | 2026-10-06 | j01-j04 built, proven and installed on both servers (exe 3EF2001F; the old one kept as `server\canary-before-j01.exe`); the tracker's session-log row of 2026-10-06 "Engine chat J"; PATCHES "Engine chat J's fixes"; findings (43)-(48) and (58)-(66) (for the next engine chat: (60), (62), (63), (58)); lessons L21-L22; the Owner to-do row "Engine chat J" |
| LunarisOT C3 Almanac build | 2026-10-06 | The Almanac of the Dark Orders built and tested (10 steps, last 5c1ab393); `deploy/ALMANAC-PLAYTEST.md`; the tracker's C1-C3 row, the owner to-do "Playtest The Almanac", the row "Findings (C3 Almanac build chat)", the session-log row; lessons L01, L06, L08, L18 updated and L23; `deploy/quest-chats/README.md` "From C3". Server 1 handed on (no bot online) |
| LunarisOT quest lane 1: P0-A2 Dawnport (records) | 2026-10-06 | P0-A2 done: 8be46d71, be57e3bc and the records commit (`docs(records): P0-A2 Dawnport start`); the register's P0-A2 row; `deploy/LAUNCH-PLAN.md` D-DP, an owner to-do, findings (49)-(52), the session-log row; lesson L20; `deploy/QUESTS-PLAYTEST.md` section 11; truth sheet `deploy/quests/truth/dawnport-quest.md`. Server 1 handed on (no restart pending, no bot online). Lane 1's next batch: P0-C1 |
