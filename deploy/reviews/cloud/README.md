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
| T2 | Our Lua datapack | `claude/happy-goldberg-dop4pi`, base 1ce50bcf | 2026-10-18 (2c166676; 18 findings, 10 fixed on the branch) | 2026-10-21: all 18 confirmed, ratings as the cloud's (`t2-verdicts-r1.md`); T2-02, T2-03, T2-04 changed after two adversarial reviews each | T2-01 a39093e9, T2-02 da259c22, T2-03 9e311ba5, T2-04 9a626b0e, T2-05 73024c65, T2-06 bbbd3038, T2-07 743922c9, T2-08 92862c98, T2-09 b64fd72c, T2-10 ff298cc3 | T2-11 to T2-18 and the reviews' leftovers: the tracker's Phase 6 row "Findings (cloud T2, 2026-10-21)", with owners | The owner's answers of 2026-10-20 (T2-11, T2-06, T2-01's question 3) recorded; the server tests on server 2 (2026-10-21): nothing from the fixes failed, T2-04's crash test c77334b0 |
| T4 | The website's other pages | `claude/cool-ptolemy-r528x9`, base 1ce50bcf | 2026-10-17 (504294a1; 17 findings, 13 fixed on the branch) | 2026-10-21: 16 confirmed, T4-17 plausible (`t4-verdicts-r1.md`); ratings as the cloud's but T4-15 (Medium); T4-01 widened after two adversarial reviews | T4-01 d6029d47, T4-02 56d759f8, T4-03 aebd50c0, T4-04 59a86278, T4-05 4ea4b947, T4-06 33c79dd8, T4-07 fb7339ea, T4-08 4c7b5e0a, T4-09 41811c4b, T4-10 ba7cbe4c, T4-11 3a05d796, T4-13 8740751a, T4-14 bb1111d2 | T4-12, T4-15 to T4-17, the steward's S-01 to S-05 and the cloud's improvements: the tracker's Phase 5 row "Findings (cloud T4, 2026-10-21)", with owners | The owner's answers of 2026-10-20 are D119; aebd50c0's message names 38cc06d0 for the cloud's 38cc06d1 (the verdicts' correction) |
