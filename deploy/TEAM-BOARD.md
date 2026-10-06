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
| LunarisOT client: login typing fix and deep check (the client chat) | 2026-10-05 | `deploy/CLIENT-LOGIN-INPUT-CHAT-PROMPT.md`: the login typing fix (done), then the deep check of the whole Lunaris Client with real input (part C) and the records (part D) | `deploy/ltc/client/modules/client_lunaris_screen/`, `client_launch/launch.lua`, `game_lunaris_helpers/engine.lua`, `settings.lua` and `window.lua`, `deploy/ltc/fixes/party-channel-close.diff` and `window-key-repeat.diff`, `deploy/ltc/cxx/c8-connect-lifetime.diff`, `deploy/ltc/feasibility/` (keys-run, deep-run, real-input, `deep_test/`, options-game-run, `preset_name_test.lua`), `deploy/tests/ltc_deep_party.lua`, `deploy/tests/p3_login_screen.php`, `deploy/login-server-overrides/src/database/client_services*.go`, `deploy/CLIENT-DEEP-DIVE.md`, `deploy/upstream/report-otclient-*.md` (4); the owner's copy `deploy\out\LunarisClient` and the test builds `deploy\out\deep`, `deep-notes`, `keys`, `wheel`, `forge`, `helper2` | Server 1 by agreement (in-game checks 00:50-01:30 on 2026-10-06; next after the C3 Almanac chat's slot from about 02:30, about 20 minutes); the database for `p3_login_screen.php` (a throwaway staff account `@p3staff` and its character for a moment, removed at once); the login server 8088 (restarted 00:51 for the Players Online fix); account 120 `@keys` (made and removed by each run), Bot Tester 7, Bot Tester 9 (Helper and options suites), GOD for `/test ltc_deep_party` | Committed: the Enter, preview and preset fixes (4454ee1d) and the held-Enter window fix (c42d89c7). Next: the in-game check on server 1 for the Helper's Change Key fix (after C3), the login server's Players Online commit with its live test, then the records and the owner's copy rebuilt and released on the test channel |

## Finished (the last 7 days)

| Chat | Ended | What it left (report, tracker row) |
|---|---|---|
| LunarisOT quest lane 2: P0-B The Way of the Monk | 2026-10-06 | P0-B done: e406f387 (the quest, its tests and the PATCHES rows), the records f854b038 and 27180962 (the lesson renumbered L24); board row 3d0b2ac3; the register's P0-B row; `deploy/LAUNCH-PLAN.md` D-WM, an owner to-do, findings (53)-(56), the session-log row; lessons L24 (new) and L06, L16, L18 (seen again); `deploy/QUESTS-PLAYTEST.md` section 12; truth sheet `deploy/quests/truth/the-way-of-the-monk.md`. Server 2 handed back to engine chat J at 01:11 (no bot online). Lane 2's next batch: P0-C2 |
| LunarisOT engine chat J | 2026-10-06 | j01-j04 built, proven and installed on both servers (exe 3EF2001F; the old one kept as `server\canary-before-j01.exe`); the tracker's session-log row of 2026-10-06 "Engine chat J"; PATCHES "Engine chat J's fixes"; findings (43)-(48) and (58)-(66) (for the next engine chat: (60), (62), (63), (58)); lessons L21-L22; the Owner to-do row "Engine chat J" |
| LunarisOT C3 Almanac build | 2026-10-06 | The Almanac of the Dark Orders built and tested (10 steps, last 5c1ab393); `deploy/ALMANAC-PLAYTEST.md`; the tracker's C1-C3 row, the owner to-do "Playtest The Almanac", the row "Findings (C3 Almanac build chat)", the session-log row; lessons L01, L06, L08, L18 updated and L23; `deploy/quest-chats/README.md` "From C3". Server 1 handed on (no bot online) |
| LunarisOT quest lane 1: P0-A2 Dawnport (records) | 2026-10-06 | P0-A2 done: 8be46d71, be57e3bc and the records commit (`docs(records): P0-A2 Dawnport start`); the register's P0-A2 row; `deploy/LAUNCH-PLAN.md` D-DP, an owner to-do, findings (49)-(52), the session-log row; lesson L20; `deploy/QUESTS-PLAYTEST.md` section 11; truth sheet `deploy/quests/truth/dawnport-quest.md`. Server 1 handed on (no restart pending, no bot online). Lane 1's next batch: P0-C1 |
