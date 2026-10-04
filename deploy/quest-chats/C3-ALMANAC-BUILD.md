# Prompt C3: build and test "The Almanac of the Dark Orders"

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 5; order of all chats:
`deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort (plan-driven: the design and map exist; switch to max for the boss
  mechanics if you like).
- **Order:** after C2 (the crypt is mapped) and Q0 (runner, audit, storage block). Ready before the beta (Sat 14 Nov),
  ideally by Sun 1 Nov so the owner can playtest and W1 can show it.
- **Side by side:** uses the local server heavily (tests): beside **one** Track A batch chat, or two if the Q0 chat's
  second test server exists; beside desk chats (W1). **One chat** for the whole build (it can continue in a second chat
  with the same prompt if it runs long: the tracker says where it stopped).
- **Owner:** short start; the playtest at the end.
- **Estimated work:** about 25-35 h (likely two long sessions).

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/C3-ALMANAC-BUILD.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the prerequisite checks), then build in the order of the design's build plan, testing each mission before the next, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: nothing is done until its test passes.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The flagship questline is designed
(`deploy/quests/almanac-of-the-dark-orders.md`, approved, decisions D-AL) and its crypt is mapped
(`world/custom/lunaris-hall-of-phases.otbm`, C2). **This chat builds the quest in the game and proves it with tests**:
NPCs, Quest Log, items, creatures, the boss, the mechanics, rewards, the Moon Hunts entry, the Hall of Fame firsts, the
playtest guide. Model: An Ancient Feud (`lib/quests/ancient_feud.lua`, `scripts/quests/grimvale/`, `deploy/tests/af*`).

My words: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion:
recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message busy chats (your files, your restarts, which test server you use).
3. Check: the design approved (D-AL row), C2 done (the map file loads, its notes list exact ids and positions), Q0 done
   (`tools/quest-audit`, `deploy/tests/quest-regression.ps1`, the LunarisOT storage block in `storages.lua`). If not,
   stop and tell me.
4. Read: `deploy/quest-chats/BATCH-RULES.md` and the memory files it lists; the design in full; C2's notes; the An
   Ancient Feud code and tests; `deploy/TASK-SYSTEM.md` (Moon Hunts list entries); the Hall of Fame code.

## The work (the design's build plan, in its order)

For each part: code in `server/` and `deploy/server-overrides/`, a PATCHES row, its test, a commit. Typical order:

1. Storages (the LunarisOT block), the Quest Log catalog module, the lib file (stages, items, positions, messages).
2. Items (items.xml entries or per-item attributes, custom names on base objects with no Market entry), books.
3. NPCs: new files with full dialogue (N3 style; our lines marked as ours), new topics for existing NPCs (Domizian,
   Heliodor...) without breaking their An Ancient Feud lines (re-run `af8_full` and the NPC regression afterwards).
4. Creatures and the boss (monster files inside the design's numbers; no new Bestiary/Bosstiary race ids), then the
   spawns in the crypt's `-monster.xml` (now that the creatures exist).
5. Mechanics, mission by mission: zones, the mirrors and moonlight (the signature moment), night and full-moon checks
   (mind the Tibian clock's drift), doors, the BossLever room, the reward chest, the shortcut, the startup portal from
   Drefia (unless C2 did it).
6. Rewards: the achievement(s) in `register_achievements.lua` (free ids: the memory/plan list), the title only if
   D-QC10 is confirmed (an engine diff with `deploy/canary/make-fix.ps1` under D65: one small diff, its test, the
   rollback; message the chat that owns engine builds first), the bound decoration, Moon Marks, the Hall of Fame firsts,
   the Moon Hunts list entry for the crypt.
7. Tests: the step tests and `al_full` (af_lib / rm_lib patterns; the boss without a permanent Bosstiary/Hall of Fame
   record; Bot Tester 1 snapshot and restore); add them to `quest-regression.ps1`; `tools/quest-audit` shows nothing
   new; a clean restart.
8. Re-read the whole quest with fresh eyes (dialogue gaps, a keyword swallowed at a later step, an old line repeated:
   the Lion Sanctum lesson). An independent read-only review agent against the design is welcome.
9. `deploy/ALMANAC-PLAYTEST.md` (shape of `deploy/LION-SANCTUM-PLAYTEST.md`): how I try it with my GOD and a test
   character, what I should see, how to reset. 🛑 Ask me to playtest; fix what I find.

## Rules

`deploy/quest-chats/BATCH-RULES.md` applies in full. The map file is C2's: change it only for small fixes the tests
find, and say so in the commit.

## At the end

- The tracker: the C1-C3 row (built, tests and their pass counts), D-AL answers, the Owner to-do (the playtest, our
  lines to confirm), findings, a session-log row; `deploy/quest-chats/README.md` (C3 done).
- W1 needs: the final screenshots list and the website blurb from the design (check it is still true).
- Memory: quest-bot-testing (new test lessons), canary-engine-pitfalls.
- A short summary in plain words: what works, how to try it, what is left.
