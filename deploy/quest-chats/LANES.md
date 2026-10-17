# The Two Quest Lanes (Track A)

Written 2026-10-05 by the C2 map chat at the owner's request (one prompt per lane, so the owner never has to work out
which batch is next). Board: `deploy/quest-chats/README.md` (sections 2 and 6); shared rules: `BATCH-RULES.md`.

A lane is a queue of real-quest batches that one chat works through **one batch per chat**: the chat takes the first
batch of its queue that is not done yet, finishes it (verified, tested, committed, recorded), and stops. The owner then
opens a new chat and pastes **the same kickoff again**; the next chat takes the next batch. Fresh context for every
batch keeps the quality up.

| | Lane 1 | Lane 2 |
|---|---|---|
| Test server | **server 1** (`server\`; shared with C3 and the other chats: announce restarts) | **server 2** (`server2\`; `run.ps1 -Server 2`, `quest-regression.ps1 -Server 2`, `bot_snapshot.php --server=2`) |
| Wave 3 (now) | 1. P0-A2 Dawnport start (extra, ~8 h) 2. P0-C1 Djinn factions + Friends and Traders (extra, ~11 h) 3. P0-D Travel and access gates II (extra, ~9 h) 4. P0-G Roshamuul repair (**max**, ~5 h) 5. P0-G2 Upper Roshamuul (**max**, ~16 h; added 2026-10-08 by quest lane 1, owner D-RS1) | 1. P0-B Monk path (**max**, ~4 h; done 2026-10-06) 2. P0-C2 Rashid, Postman, Paw and Fur (extra, ~12 h; done 2026-10-07) 3. P0-F Kilmaresh repair + Grave Danger (**max**, ~16 h; done 2026-10-14) |
| Wave 4 (then) | 6. P0-H1 Gnome chain verify (extra, ~9 h) 7. P0-J1 Soul War (extra, ~11 h) 7b. P0-H3 Dangerous Depths' boss fights and Morgathla (**max**, ~10 h; added 2026-10-14 by quest lane 1 at the end of P0-H1, the owner's decision there) 8. P0-L1 The Secret Library (**max**, ~10 h) 9. P0-A1 Rookgaard start (extra, ~13 h) 10. P0-K Ferumbras' Ascension (extra, ~11 h) | 4. P0-H2 Forgotten Knowledge + Heart of Destruction (extra, ~14 h) 5. P0-J2 Feaster of Souls (extra, ~11 h) 6. P0-L2 Cults of Tibia (**max**, ~10 h) 7. P0-M Feyrist (extra, ~15 h) 8. P0-N Primal Ordeal + Rotten Blood levers (extra, ~5 h) |

**Effort:** the one the next batch's file names on its "Model and effort" line (Opus 5.5; **extra** for verify-and-fix
batches, **max** for batches with map or porting unknowns); the table above copies them. Wave 4 starts in a lane when
its wave 3 queue is done; P0-A1 needed the Isle of Destiny build first (done by the game content chat, 2026-10-04).
The hours are the research's guesses.

**Which batch is next:** the first one in the lane's queue whose row in the register's batch table
(`deploy/quests/QUEST-REGISTER.md`) is not "done". If that batch's "Shared files" line overlaps the batch the other lane
is working on right now (the same NPCs, Quest Log catalog, storage block or startup table), take the next one in the
queue and say so.

## Lane 1: paste this in a new chat (Opus 5.5; effort = the next batch's: P0-J1 extra, since 2026-10-14)

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as QUEST LANE 1 (test server 1). Read deploy/quest-chats/LANES.md in full: it tells you which batch is yours (the first batch of lane 1's queue that is not done in the register's batch table). Then read that batch's file in deploy/quest-chats/batches/ in full and follow it exactly: everything below its "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions). Use server 1 only for your tests, and message the chats that share it (C3 and the others) before every Canary restart. Do ONE batch in this chat: when it is verified, tested, committed and recorded, stop and tell me which batch of lane 1 comes next and its effort. Quality over speed: each quest tested and committed before the next.
```

## Lane 2: paste this in a new chat (Opus 5.5; effort = the next batch's: P0-H2 extra, since 2026-10-14)

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT) as QUEST LANE 2 (test server 2). Read deploy/quest-chats/LANES.md in full: it tells you which batch is yours (the first batch of lane 2's queue that is not done in the register's batch table). Then read that batch's file in deploy/quest-chats/batches/ in full and follow it exactly: everything below its "---" line is your prompt, and it tells you to read deploy/quest-chats/BATCH-RULES.md in full too. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, any open decisions). Use server 2 only for your tests (run.ps1 -Server 2, quest-regression.ps1 -Server 2, bot_snapshot.php --server=2), and message the chats that use it before every restart of server 2. Do ONE batch in this chat: when it is verified, tested, committed and recorded, stop and tell me which batch of lane 2 comes next and its effort. Quality over speed: each quest tested and committed before the next.
```

## What every lane chat does at the end (besides its batch file's "At the end")

- The batch's row in the register's batch table: "done <date>: <commits>" (that is how the next lane chat knows where
  to start), and `deploy/quest-chats/README.md` section 7 if it keeps a line for it.
- Its last message to the owner names the lane's next batch and its effort, in one line, so the owner can open the next
  chat without looking anything up.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings to address later (Phase 3 chat 4)` (2): Nimmersatt's Breeding Ground opens only through 20 Years a Cook.
- `Findings to address later (Phase 3 chat 4)` (4): Lower Ingol's access storage is never set.
- `Findings to address later (Phase 3 chat 4)` (5): several hunts' entrances are easier than real Tibia (Azzilon, Marapur, Feaster, Soul War, Falcon Bastion).
- `Findings: engine and client items left for later (forge and engine audit, 2026-10-03)` (8): Gnomprona's four lone exaltation forge pieces open the forge.
- `Findings (the quality gate chat, 2026-10-15)` (12): `quest-regression.ps1`, `npc-regression.ps1` take the lease per call (Low).
- `Findings (quest research chat, 2026-10-04)` (9): about 100 real items with no source.
- `Findings (P0-A2 Dawnport, quest lane 1, 2026-10-06)` (50): the ship's creature product rule is not built.
- `Findings (P0-A2 Dawnport, quest lane 1, 2026-10-06)` (52): Dawnport leftovers (second "key" answers, chests, texts).
- `Findings (P0-D Travel and access gates II, quest lane 1, 2026-10-07)` (85): no N3 topics for six Shattered Isles NPCs (Low); N2 takes a part (the tracker says which).
- `Findings (P0-D Travel and access gates II, quest lane 1, 2026-10-07)` (86): the mammoth goes after one drink (TibiaWiki: three) (Low).
- `Findings (P0-D Travel and access gates II, quest lane 1, 2026-10-07)` (87): methods called on a plain Use's target in 7 Action scripts (Medium); the Lua fixes chat takes a part (the tracker says which).
- `Findings (P0-C2 Rashid, Postman, Paw and Fur, quest lane 2, 2026-10-07)` (92): Killing in the Name of... leftovers; Grizzly lacks ~38 topics (Low); N2 takes a part (the tracker says which).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (113): actions registered on walkable squares block potions there (Low).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (115): kill credit by `mostDamageKiller` in 70 files (Medium); the Lua fixes chat takes a part (the tracker says which).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (119): Timira's and the Magma Bubble's rooms never send players out (Low).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (143): the Cobra Bastion's basement gates are not real Tibia's (Medium).
- `Findings (P0-H1 Gnome chain, quest lane 1, 2026-10-14)` (160): Warzone 1's raid restarts after 30 minutes (TibiaWiki: 10) (Low).
- `Findings (A: NPC talk, Quest Log, Curse Spreads)` (16): Menesto has no spawn on our map (Low).

## Added 2026-10-16 by chat G (NPC talk at once): lesson L82's sweep

- **(6) B21, contradicted:** `deploy/quests/truth/roshamuul-quest.md` (the Dream Butterfly's tasks) counts kills in the
  Soul Pit (`creaturescripts_lower_roshamuul.lua`); TibiaWiki's Soulpit page says its creatures "do not count towards
  kill counters or kill statistics". The Roshamuul lane: check and fix, with a test. The sweep's other results:
  `deploy/L82-SWEEP-2026-10.md`.
