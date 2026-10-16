# Prompt M1: bring in the missing real areas (Norcferatu, Book World) and the unspawned creatures

Written 2026-10-04 by the quest research chat. Plan: `deploy/QUESTS-AND-CONTENT-PLAN.md` section 4.5; order of all
chats: `deploy/quest-chats/README.md`. Everything below the line is the prompt.

- **Model and effort:** Opus 5.5, **max** effort (map cuts from another server's map, item ids, seams, creature ports).
- **Order:** after Q0 (map editor, custom-map switch). Before the beta if time allows; it is not on the P0 critical
  path (the quests these areas serve, Bloody Tusks and Between the Lines, are P2/P3), but the 13 unspawned creature
  types (part B) are cheap and add hunting room for the launch.
- **Side by side:** map work is desk work; part B and the in-game checks use the server. Runs beside Track A batches
  that don't touch `items.xml` or `otservbr-monster.xml` at the same time, and beside C1/C2/W1. **One chat**.
- **Owner:** short start (the decisions); a look at the screenshots.
- **Estimated work:** about 12-18 h.

**To start the chat, paste this** (Opus 5.5, max effort):

```text
You are continuing LunarisOT (local repo C:\Users\svega\TibiaOT). Read deploy/quest-chats/M1-REAL-AREAS.md in full and follow it exactly: everything below the "---" line is your prompt. Start with its "At the start" section (my open to-dos, ListAgents, the reading list, the decision check), then do parts A, B and C in order, following deploy/quest-chats/BATCH-RULES.md. Quality over speed: every square checked in the game.
```

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). Our map is OTServBR's real map; the research chat
(2026-10-04) compared it with CipSoft's 15.11 minimap and with Crystal Server's newer real map (GPL-2.0; reference copy
in `reference/crystalserver/`, its 15.11 map extracted in `reference/crystalserver/extracted/4.1.7/`). Crystal's 15.11
map has two real areas we lack, with item ids that all exist in our 15.11 assets (its `appearances.dat` is
byte-identical to ours). **This chat brings them in as separate custom map files** (the main map is never edited) and
spawns 13 creature types we have but never place.

My words: stability, accuracy, quality, player immersion and Tibia identity. At every 🛑 ask me with AskUserQuestion:
recommended option first.

## At the start

1. Briefly list my open to-dos (memory: owner-reminders).
2. `ListAgents`; message busy chats (map files, `items.xml`, `otservbr-monster.xml`, monster files, restarts). The game
   content chat may hold uncommitted changes in `otservbr-monster.xml` and `items.xml`: agree on the order.
3. Check: Q0 done (map editor, switch on, whitelist for `world/custom/real-*.otbm`).
4. Read: `deploy/quest-chats/BATCH-RULES.md` and its memory list; `deploy/content-research/I-crystal-map.md` in full
   (and `data/out-cut.txt`, `out-diff.txt`, `out-meta.txt`), `G-mapspace.md` sections 4-5, `B-toolchain.md` sections
   1-2; the register rows of Bloody Tusks and Between the Lines.
5. 🛑 if still open: D-QC3, D-QC4, D-QC5 (cut areas from Crystal's map where complete and compatible).

## Part A: the two areas

For **Norcferatu Fortress with its dungeons and the Vengoth parts** (about 21,300 walkable tiles, floors 0-15) and the
**Book World inkborn hunts** under Port Hope/Meriana (about 11,100, floors 8-11):
1. Confirm against TibiaWiki (area pages, creature pages, screenshots) that Crystal's version matches real Tibia 15.11;
   note anything that looks like Crystal's own edit.
2. Prepare `items.xml` (both copies): floor-change entries for the stairs 50547, 50551, 50555; the 7 corpse and
   decoration entries Norcferatu needs (list in `I-crystal-map.md`).
3. Port the 24 creatures (Norcferatu and inkborn) from Crystal 4.1.7's monster files, checked line by line against
   TibiaWiki (health, experience, speed, attacks, elements, loot by id, bestiary data: these are real CipSoft races, so
   their race ids exist in our client), our monster file format, PATCHES rows with credit. NPCs of these areas
   (Anaztassja Moroia, an orchish ancestor spirit) from Crystal's files, verified with TibiaWiki transcripts.
4. Cut each area in the map editor into `world/custom/real-norcferatu.otbm` and `world/custom/real-book-world.otbm`
   (+ `-monster.xml`, `-npc.xml`, `-zones.xml`): **only the tiles that are missing or differ from ours, plus a 1-2
   tile margin**, so every seam falls on identical ground (a custom map's tiles replace ours but cannot delete ours).
   Check the one unique id in the Book World area that our map also uses. No houses (none in these areas: confirm).
5. Spawns from Crystal's spawn file for these areas, checked against TibiaWiki's spawn information.
6. Restart (announced); `tools/mapaudit` and `tools/quest-audit` clean; walk every square with a GM in both clients;
   screenshots to `deploy/marketing/screens/real-areas/`.
7. Register rows: Bloody Tusks and Between the Lines now have their area (the quests stay MISSING until their batches);
   Moon Hunts: propose list entries for the new hunts (🛑 owner) but don't add them unless approved.

## Part B: the 13 unspawned creature types

The research found 13 creature types with files and tiles but no spawn (Oskayaat werecreatures, about 340 spawns in
Crystal; Bulltaurs, 392; Iks Yapunac, 307; and others: list in `I-crystal-map.md`). For each: where real Tibia spawns
it (TibiaWiki), Crystal's spawn positions as a lead, our tiles there; add the spawns (to `otservbr-monster.xml`, both
copies, after the game content chat has committed its copy, staging only your hunks), restart, check in game, mind the
balance (F-balance: a big new spawn changes hunting income at that level). Full-moon-only creatures stay full-moon-only.

## Part C (only if time is left): the newer pieces

Crystal main's `summer-update-2025.otbm` (15.11 item ids) has an Edron inkborn hunt and small Liberty Bay and Carlin
underground parts. Check them against TibiaWiki; if they are real 15.11 content and complete, cut them the same way.
Never import Crystal's own content: its `data-crystal` world, Newhaven, Targuna, its winter 2025 map, its "Blue Valley"
town entry.

## At the end

- The tracker's M1 row, findings (anything left, e.g. the Temple of Light and Blue Valley, which no Crystal map has),
  a session-log row; `deploy/quest-chats/README.md` (M1 done); PATCHES rows with credit.
- Memory: map-and-content-tooling (the cut method, pitfalls).
- A short summary in plain words with screenshots.

## Added 2026-10-16 by the improvement loop chat (the owner's D116)

The owner gave this chat these tracker findings, which had no living owner (`deploy/IMPROVEMENT-LOOP-2026-10.md` part
B.3; the subagent's reasons in `deploy/IMPROVEMENT-LOOP-2026-10-UNOWNED.md`). Check each against today's code first (it
may be fixed or moved since it was written), then fix it with a test that fails on the old code, or record why not;
mark it where it stands (`CLAUDE.md` section 2):

- `Findings (P0-B The Way of the Monk, quest lane 2, 2026-10-06)` (53): the Blue Valley's floors 6 and 5 lack CipSoft's parts (low).
- `Findings (P0-C1 Djinn factions + Friends and Traders, quest lane 1, 2026-10-07)` (71): no level 40 door at the Orc King (Low).
- `Findings (P0-D Travel and access gates II, quest lane 1, 2026-10-07)` (84): Nargor's floor 6 (and 5) lacks the western rim (Low).
- `Findings (P0-G Roshamuul repair, quest lane 1, 2026-10-07/08)` (99): the Roshamuul Cistern's rooms our map lacks (Low).
- `Findings (P0-G2 Upper Roshamuul, quest lane 1, 2026-10-08 to 2026-10-14)` (129): Upper Roshamuul's floor-6 gap (Low).
- `Findings (P0-G2 Upper Roshamuul, quest lane 1, 2026-10-08 to 2026-10-14)` (130): the bookcase room's west stairs are a one-square pocket (Low).
- `Findings (P0-F Kilmaresh + Grave Danger, quest lane 2, 2026-10-08 to 2026-10-14)` (135): the Nykri River's boats and bridges are not protection zones (Low).
- `Findings (A: NPC talk, Quest Log, Curse Spreads)` (18): The Curse Spreads' basin look, stone piles, three books (Low).
