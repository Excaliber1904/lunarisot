# Sol: the outside model's work, and its status

Sol is ChatGPT 6.1 in Codex, working on stability in its own copy of the repo (`deploy/SOL-STABILITY-PROMPT.md`). A
Claude chat, the steward (`deploy/SOL-STEWARD-CHAT-PROMPT.md`), sets each track up and checks and brings in Sol's work.
Started 2026-10-15 by the Sol prompt chat.

**In this folder:**

- `new-sol-workspace.ps1`: makes a track's workspace (a clone of main's last commit beside the repo, no remote, its own
  branch, the offline tools, read-only references) and checks the fence. Run again, it only repeats the checks.
- Per track and round, written by the steward: `t<n>-findings-r<round>.md`, `t<n>-summary-r<round>.md` and
  `t<n>-log-r<round>.md` (Sol's own files, word for word), `t<n>-verdicts-r<round>.md` (our checks),
  `t<n>-reply-r<round>.md` (our answer for the next round), `t<n>-patches/` (Sol's patches for files other chats hold).

**To find everything that came from Sol:** `git log --grep "Sol T"` in the main checkout (each fix's subject ends
"(Sol T<n>-NN)", and its body carries `Sol-Finding:` and `Sol-Commit:`), and the tracker rows "Findings (Sol T<n>,
<date>)".

| Track | What | Workspace and base | Sol done | Checked | Brought in | Handed over | Notes |
|---|---|---|---|---|---|---|---|
| T1 | Our engine diffs (C++) | `C:\Users\svega\TibiaOT-sol-t1`, branch `sol/t1-20261016`, base e8868ec0 (2026-10-16) | 2026-10-16 (6ac8791a; 2 findings) | 2026-10-16: both confirmed; T1-01 Critical (its fix needs an idempotent history insert), T1-02 Low; plus X-01, X-02, C03, Low (`t1-verdicts-r1.md`) | none (report only) | all five to engine chat N (Phase 6 row "Findings (Sol T1, 2026-10-16)", its prompt's added section) | Report only: engine chat N changes the C++. The owner, 2026-10-16: T1-01 in engine chat N's part A; the workspace stays until engine chat N is done. A round 2 is optional after it (the verdicts' last part) |
| T2 | Our Lua datapack | | | | | | After the quality backlog chat and the Lua fixes chat |
| T3 | Hosting and operations | `C:\Users\svega\TibiaOT-sol-t3`, branch `sol/t3-20261015`, base d41e201f (2026-10-15) | 2026-10-15 (f648043f; 3 findings) | 2026-10-16: all 3 confirmed, all 3 changed (`t3-verdicts-r1.md`) | T3-01 c9215f76, T3-03 abe74c3e, T3-02 b7757fcb | none (no held file) | The real-Ubuntu checks to the VPS deploy chat. The owner, 2026-10-16: the workspace stays until after the VPS week (Sol's original commits are only there), and a round 2 (C07-C09) is considered then |
| T4 | The website's other pages | | | | | | After the passwords and reconciliation chats, or beside them |
