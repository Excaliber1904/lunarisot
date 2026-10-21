# Cloud sessions: their stability work, and its status

On 2026-10-17 the owner pushed the repo to a private GitHub copy (`Excaliber1904/lunarisot`, base 1ce50bcf) and ran
two Claude cloud sessions on tracks T2 (our Lua datapack) and T4 (the website) of `deploy/SOL-STABILITY-PROMPT.md`,
with cloud substitutions: findings in `deploy/reviews/cloud/t<n>/` on their own branch, `Cloud-Finding:` trailers,
never main. A local steward chat per track (`deploy/SOL-STEWARD-CHAT-PROMPT.md` part B) checks the branch like an
outside reviewer's answer and brings in what holds up, the house way. Started 2026-10-20 by the cloud steward for T2.

**In this folder**, per track and round, written by the steward: `t<n>-findings-r<round>.md`, `t<n>-summary-r<round>.md`
and `t<n>-log-r<round>.md` (the cloud session's own files, word for word from its branch), `t<n>-verdicts-r<round>.md`
(our checks).

**To find everything that came from the cloud:** `git log --grep "Cloud T"` in the main checkout (each fix's subject
ends "(Cloud T<n>-NN)", and its body carries `Cloud-Finding:` and `Cloud-Commit:`), and the tracker rows "Findings
(cloud T<n>, <date>)".

| Track | What | Branch and base | Cloud done | Checked | Brought in | Handed over | Notes |
|---|---|---|---|---|---|---|---|
| T2 | Our Lua datapack | `claude/happy-goldberg-dop4pi`, base 1ce50bcf | 2026-10-18 (2c166676; 18 findings, 10 fixed on the branch) | being checked (from 2026-10-20) | | | |
| T4 | The website's other pages | `claude/cool-ptolemy-r528x9`, base 1ce50bcf | 2026-10-17 (504294a1) | being checked | | | |
