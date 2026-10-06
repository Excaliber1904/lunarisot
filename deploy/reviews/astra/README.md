# Astra reviews: status board

Answers from the outside AI review (how it works: `deploy/review-pack/README.md`). Files per zip:
`<zip>-r<round>.md` (Astra's answer, verbatim), `<zip>-verdicts.md` (our checks), `<zip>-reply-r<round>.md` (our reply
for the next round). The checking chat updates this table.

| Zip | Built from | Sent to Astra | Round 1 checked | Round 2 | Notes |
|---|---|---|---|---|---|
| 01-vps-ops | 526f66df | 2026-10-05 | | | |
| 02-payments | 526f66df | 2026-10-05 | 2026-10-05: all 11 real (A-04, A-07 partly), plus X-01 (the engine's coin writes); all fixed and tested (D79; 36c3c0d3, 06694d5d, e7361eb0, f81135bd, 1303c179, 38ccd0dc, debccb03) | 2026-10-05: 13 problems, 11 real and 2 in part (A-17, A-18), none Critical or High (ours: 2 Medium, 11 Low), plus X-02 (ours: the engine's BEGIN before its mutex); all fixed and tested (D82; 77104b10, f272336a), B-08 too. Round 3 (2026-10-05): 9 problems, all real, all Low; all fixed and tested (b91bc747, 76afbeea), B-10 too. **Finished with Astra** (two follow-up rounds) | `02-payments-verdicts.md`, `-r2.md`, `-r3.md`. Left (tracker, Phase 2): B-01 (its own chat before 30 Oct), A-07's failure events, B-05, B-06's side finding, question 4; round 2: X-02 (engine), B-07, B-09 |
| 03-website-accounts | 46a02ac7 | 2026-10-05 | 2026-10-05: all 6 real (A-06 partly; A-01 and A-03 wider), plus X-01 (the log viewer opened any file); all fixed and tested (D-A03; c097c7f9, e29969ed, f92c6338, 9d4fce9f, b46d6383, d76ee62a, cb6daf19, c471854f; Part B 275a95db, d5e7c831, a94e06b6, 5ebfa4f2, 3f04be50, b4a7136e) | 2026-10-05: 4 problems, all real; A-07 much wider than reported (Critical: MyAAC's character object wrote the whole row back, bank included, so the guild-invite page could duplicate gold), A-08 Medium, A-04 (a correction) and A-09 Low, plus X-02 (ours, Low: the login lock counts parallel tries as one); all fixed and tested (ab9ae2ed, 35c4c158, 4d061738, bd054429), B-10 too (2ea56214), B-09 no. Round 3 (2026-10-05): 6 problems, all real, none Critical or High (ours: 4 Medium, 2 Low; the A-07 correction wider: the admin account editor wrote Lunari from a page left open), plus X-03 (ours: no unique key on the e-mail address); all fixed and tested (c369ae3f, dc68b0d1, 09fa989f, 79db3e1a, b1e23dc2, 7e695144), B-10, B-11 and B-12 too (4411dd47, 4431f753, 1d4204a3). **Finished with Astra** (two follow-up rounds) | `03-website-accounts-verdicts.md`, `-verdicts-r2.md`, `-verdicts-r3.md`. Left (tracker, Phase 5): B-08 (password storage, with zip 04), the game's report file names; round 2: X-02, stale suite checks of other areas; round 3: X-03. Round 1 opened files outside its zip (owner: zips by upload only); rounds 2 and 3 kept to their attachments |
| 04-login | 85d61dde | | | | Rebuilt 2026-10-05 (the Astra 03 chat): its prompt also asks for a safe way off SHA-1 password hashes (zip 03's B-08) |
| 05-client | 526f66df | | | | |
| 06-engine | 526f66df | | | | |
| 07-economy | 526f66df | | | | |
| 08-rates-competitiveness | 526f66df | | | | |
| 09-quests | 526f66df | | | | |
| 10-website-features | 85d61dde | | | | Rebuilt 2026-10-05 (the Astra 03 chat): the GM tools' security is zip 03 round 2's, so zip 10's prompt skips it (if zip 03 round 2 is never run, put that line back before sending zip 10) |
| 11-features-growth | 46a02ac7 | | | | |
