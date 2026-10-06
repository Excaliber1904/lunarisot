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

## Finished (the last 7 days)

| Chat | Ended | What it left (report, tracker row) |
|---|---|---|
