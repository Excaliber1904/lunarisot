# Prompt R1: quest and content readiness for the beta (and again before the freeze)

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` sections 4, 6.2, 10; order of
all chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **extra** effort (checklist-driven).
- **Order:** Mon 9 - Fri 13 Nov, before the beta build (Sat 14 Nov); run again Mon 30 Nov - Thu 3 Dec before the stress
  test and the freeze (Thu 10 Dec).
- **Side by side:** run it **alone** among the game chats for its regression and the Cyclopedia export (it restarts the
  server and rebuilds client assets); desk chats can run beside it. Message the client chat and the VPS deploy chat
  first: the client packages and the bundle are theirs.
- **Owner:** short start; the go/no-go at the end.
- **Estimated work:** about 6-10 h.

**To start the chat, paste this** (Opus 5.5, extra effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/R1-BETA-READINESS.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents and the messages to the client and deploy chats, the reading list), then work through the checklist in order, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: report honestly what is ready and what is not.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). The beta opens Sat 14 Nov 14:00 (everyone in our
Discord, launch rates, GMs raise testers' levels on request: D-L9). **This chat makes sure every quest and custom
content piece that goes into the beta works, is listed for the testers, shows correctly in both clients, and that the
website claims only what is true.** It fixes small blockers; anything bigger becomes a tracker row and, if needed, a
feature switch so a half-done piece stays closed.

My words: stability, accuracy, quality. At every 🛑 ask me with AskUserQuestion: recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`. Message every busy game chat: you will run the full quest regression and restart the server; ask them
   to pause tests. Message the client chat (the Cyclopedia export changes `client/assets`, so both client packages are
   rebuilt by it) and the VPS deploy chat (the bundle must carry `world/custom/` and the new assets).
3. Read: `deploy/quest-chats/BATCH-RULES.md` and its memory list; `deploy/QUESTS-AND-CONTENT-PLAN.md` sections 4, 6,
   10; the register's totals and batch table; the tracker's "Quests and custom content" section; `deploy/LAUNCH-DAY.md`
   and `deploy/LAUNCH-TIMELINE.md` (the beta steps).

## The checklist

1. **Static:** `tools/quest-audit` shows 0 new problems; `tools/storage-check.php` = 0; `tools/mapaudit` against its
   baseline; a clean restart with 0 warnings or errors in the startup log (custom maps included).
2. **Regression:** `deploy/tests/quest-regression.ps1` (every quest walkthrough), the NPC regression
   (`npc-regression.ps1`), the Almanac's `al_full`, the hunt extension checks; every failure fixed or its quest's
   register row set back from VERIFIED with a tracker row.
3. **Register truth:** every VERIFIED row has its test and commit; the totals add up; the P0 list: what is VERIFIED,
   what is not and why (a table for me).
4. **Half-done pieces:** anything not ready is closed for the beta (a door, a gate or a feature switch), not shown
   broken; listed for me.
5. **Cyclopedia map (D-QC15):** in a scratch copy of the main map, import every custom map file at offset 0 with the map
   editor; run "Export Cyclopedia Minimap/Satellite" and "Export Static House Data" into a scratch folder; copy into
   `client/assets` (the editor keeps backups; git is the rollback); test on the real 15.11 client (the map shows our
   areas, houses still show); hand the client chat the rebuild of both client packages.
6. **Testers' guide:** `deploy/QUESTS-PLAYTEST.md` complete for the beta: which quests and pieces to test, how, what to
   report and where (`!report`, Discord channel); the hunt extension measurements (X1's plan).
7. **Website and texts:** the Real Tibia Quests page matches the register; the Exclusive pages match what is built; the
   D-QC16 wording is live; `deploy/marketing/FACTS.md` + `check-facts.php` pass.
8. **Bundle:** confirm with the VPS deploy chat that `world/custom/*.otbm` + XMLs, the new client assets and the quest
   tools reach the VPS (`deploy/build-bundle.ps1`, `install.sh`).
9. 🛑 **Go/no-go for me:** a short table: ready, closed for the beta, risks.

## At the end

- The tracker (an R1 row with the date and result, findings), a session-log row; `deploy/quest-chats/README.md`.
- A short summary in plain words: what the testers get, what is closed, what I must decide.
