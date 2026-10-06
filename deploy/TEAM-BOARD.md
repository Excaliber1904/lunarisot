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
| Website accounts review round 2 (the Astra 03 verify chat) | 2026-10-05 | Astra 03 rounds 2-3 (finished); then the owner's requests of 2026-10-06: the quality review night's prompt, the rules for every chat (D85) | `CLAUDE.md`, `deploy/QUALITY-STANDARDS.md`, `deploy/LESSONS.md`, `deploy/TEAM-BOARD.md`, `deploy/QUALITY-REVIEW-CHAT-PROMPT.md` | none (no server, no bot) | Its tasks are done (2026-10-06, with the D85 commit). It stays open for the owner's follow-ups. |
| LunarisOT client: login typing fix and deep check (the client chat) | 2026-10-05 | `deploy/CLIENT-LOGIN-INPUT-CHAT-PROMPT.md`: the login typing fix (done), then the deep check of the whole Lunaris Client with real input (part C) and the records (part D) | `deploy/ltc/client/modules/client_lunaris_screen/`, `game_lunaris_helpers/engine.lua` and `settings.lua`, `deploy/ltc/fixes/party-channel-close.diff`, `deploy/ltc/cxx/c8-connect-lifetime.diff`, `deploy/ltc/feasibility/` (keys-run, deep-run, real-input, `deep_test/`, options-game-run), `deploy/tests/ltc_deep_party.lua`, `deploy/login-server-overrides/src/database/client_services*.go`, `deploy/CLIENT-DEEP-DIVE.md`, `deploy/upstream/report-otclient-cancel-freeze.md`; the owner's copy `deploy\out\LunarisClient` and the test builds `deploy\out\deep`, `deep-notes`, `wheel`, `forge`, `helper2` | Server 1 by agreement (in-game checks 00:50-01:30 on 2026-10-06, then the C3 Almanac chat, then engine chat J from 02:10); the login server 8088 (restarted 00:51 for the Players Online fix); account 120 `@keys` (made and removed by each run), Bot Tester 7, Bot Tester 9 (Helper and options suites), GOD for `/test ltc_deep_party` | The in-game check at 1280x800 and 1020x644 running; then the owner's copy rebuilt and released on the test channel, and the records |
| LunarisOT engine chat J (session "LunarisOT engine and chat coordination") | 2026-10-05 | `deploy/ENGINE-KV-TITLES-CHAT-PROMPT.md`: findings (35) KV saved with the player, (36) the Cyclopedia titles, (38) the Resting Areas (D45, D83); the j-series build, its proof and install (D65) | `deploy/canary/fixes/j01-j04*.diff`; `data/scripts/lib/tibiaot_resting_areas.lua` and `data/scripts/eventcallbacks/player/tibiaot_resting_bonuses.lua` (both copies); the Bestiary class lines of 23 monster files and `BESTY_RACE_INKBORN` in `data/libs/functions/monster.lua` (058d4603); `deploy/tests/j0*`; `setup/bot.php` (`TIBIAOT_BOT_RESTING` only); my own rows in `PATCHES.md`, `LAUNCH-PLAN.md`, `GM-HANDBOOK.md` | Server 2 on my test exe (sha 3EF2001F, started without the sync) after tibiaot-72, about 01:15-02:15 on 2026-10-06: the quest regression `-Full` and `-Only isoy,other,p0e2_tombs`, `p1_commands`, a j04 re-test (Bot Tester 1, GOD). Then the install on both servers about 02:10-02:20 (server 1 stopped with a save, the exe swapped, the old one kept as `server\canary-before-j.exe`), then server 1 alone about 02:20-03:00: the client suites (wheel, forge, Helper with the client chat's test builds), the 10-minute soak (10 bots + GOD) | Part D: waiting for server 2; an adversarial review of j01-j04 running; then the proof, the install, the records |
| LunarisOT quest lane 2: P0-B The Way of the Monk | 2026-10-05 | `deploy/quest-chats/batches/P0-B.md` (quest lane 2): The Way of the Monk as at 15.11, verified on server 2 (`quest-regression -Server 2 -Only wotm` 5/5 on 2026-10-06); now the records, the adversarial review and the commit | `data-otservbr-global/lib/quests/the_way_of_the_monk.lua` (new), `scripts/quests/the_way_of_the_monk/*`, `lib/core/quests/catalog/051_the_way_of_the_monk.lua`, `npc/ambassador_manop.lua`, `enpa-deia_pema.lua`, `enpa_rudra.lua`, `bodh_the_kan.lua`, `dajcho_the_monk.lua`, `dahr-enpa_rahng.lua`, the monk block of `data/scripts/creaturescripts/player/login.lua`, achievement 559 in `register_achievements.lua`, the sphere and shrine names in `items.xml` (both copies of each); `deploy/n3/blue_valley*`, `deploy/n3/src/blue_valley/`, `deploy/tests/wotm_*.lua`, `n3_blue_valley.lua`, `p4_wheel_shrines.lua`, the `wotm` line in `quest-regression.ps1`, `deploy/quests/truth/the-way-of-the-monk.md`, `QUESTS-PLAYTEST.md` section 12; my own rows in the register, PATCHES and LAUNCH-PLAN | none now: server 2 handed back to engine chat J at 01:11 on 2026-10-06 (no bot online) | records, review and commit; done about 02:30 on 2026-10-06 |

## Finished (the last 7 days)

| Chat | Ended | What it left (report, tracker row) |
|---|---|---|
| LunarisOT C3 Almanac build | 2026-10-06 | The Almanac of the Dark Orders built and tested (10 steps, last 5c1ab393); `deploy/ALMANAC-PLAYTEST.md`; the tracker's C1-C3 row, the owner to-do "Playtest The Almanac", the row "Findings (C3 Almanac build chat)", the session-log row; lessons L01, L06, L08, L18 updated and L21; `deploy/quest-chats/README.md` "From C3". Server 1 handed on (no bot online) |
| LunarisOT quest lane 1: P0-A2 Dawnport (records) | 2026-10-06 | P0-A2 done: 8be46d71, be57e3bc and the records commit (`docs(records): P0-A2 Dawnport start`); the register's P0-A2 row; `deploy/LAUNCH-PLAN.md` D-DP, an owner to-do, findings (49)-(52), the session-log row; lesson L20; `deploy/QUESTS-PLAYTEST.md` section 11; truth sheet `deploy/quests/truth/dawnport-quest.md`. Server 1 handed on (no restart pending, no bot online). Lane 1's next batch: P0-C1 |
