# H2 - Our datapack's quest coverage (agent report, saved by the main session, 2026-10-04)

Machine-readable: `H2-coverage.json` (quests[]); per-quest tables: `H2-work\table.md`, `H2-work\table-small.md`;
our records per quest: `H2-work\docs\*.md`; upstream: `H2-work\upstream\upstream-quests.md`; tools: `H2-work\`
(harness.lua, questlog.lua, scan.php, analyze.php, mapcheck.php, extra.php, build.php, mapaudit-h2.exe, mapout\).
Read-only; the working tree had the game content chat's uncommitted Ravenous Madness work in it.

## What exists
- Quest Log: 54 quests, 462 missions, no nil storages.
- 115 quest script folders, 2,335 revscripts -> 119 quest units + 57 small storage-only ones (chest quests,
  outfit/addon NPCs).
- Guess: 86 complete* (no red flag, not playtested), 22 partial, 2 broken, 5 stub, 2 ours, 1 in progress, 1 legacy.

## Problems (strongest evidence first)
1. Kilmaresh, broken in part: Saideh's part not built (AUDIT Q2-006); 16 registered aids/uids exist on no map item,
   startup table or setter (aids 57531-57542; uids 57528, 57530, 57543, 57544).
2. Deeplings world change, broken: Q1-020 not fixed; boss teleport uids 28574-28576 on no map item.
3. Heart of Destruction (new): the final lever spawns "Spark of Destruction2", a monster type that does not exist
   (actions_final_lever.lua:30, 223-226).
4. In Service of Yalahar: 4th reward chest uid 30091 missing (Q2-027, open); demon teleport uids 4244/4245 dead (new,
   to check).
5. Quest Log gaps: 32 sizeable quests have no entry (Ferumbras' Ascension, Heart of Destruction, Soul War, Feaster of
   Souls, Rotten Blood, Kilmaresh, Hero of Rathleton...). 22 mission values would show "nil" in the client
   (data/libs/functions/quests.lua:1153 tostring(states[value])).
6. Boss-lever-only stubs: Rotten Blood, Adventures of Galthen, No Rest for the Wicked, Too Hot to Handle, Marapur.
7. Other open: Soul War (no gates, no log), Secret Library (Q3-021), Cults of Tibia (Q1-030, Q1-024), Roshamuul
   (MAP-003).
8. 11 more missing monster types in spell/creature scripts, quest-linked: Chizzoron's summon, Thalas' summon,
   Shargon's "Death Reaper".

Designed, not built: The Curse Spreads, Isle of Destiny route, Goblin Merchant, Venore Daily Tasks.
Missing, not designed: 20 Years a Cook, Shadows of Yalahar, Twenty Miles Beneath the Sea, Bakragore's Final Taint,
Scatterbrained Sorcerer, Top of the City, Glooth Bandits, Repenter tasks, Within the Tides.
Partial: Cradle of Monsters (mission 1 only); Blood Brothers (A Fading Memory not spawned); the 2020-2025 area packs
(144 NPCs with no file) are missing with their quests.
Dead ids to verify: Ferumbras' Ascension boss teleports aids 24830-24836 (likely obsolete) + Shulgrax lever 34301;
Koshei bag 40532; Oramond 35 sewer-grate aids 13400-13531 + 7 teleport uids; Kazordoon ore wagons 50245-50254;
Paradox Tower carvings 13004; First Dragon gems/plants 24891-24896; Beregar mine 50109-50199.

## Clean results
- None of 339 Canary logs has a quest-related warning or Lua error.
- No upstream quest fix that runs on 15.11 is missing (22 of 91 post-v3.6.1 commits touch quests; all taken except
  questtrack.lua's 15.25 packet format).
- The four open audit findings (MAP-003, Q2-027, Q1-030, Q1-020) are not in LAUNCH-PLAN.

## Map check
2,667 map items with aid/uid: 2,152 handled, 131 handled by item-id scripts (doors), 382 unhandled, 2 in a generic
range with no table entry. 87 aids + 20 uids registered but on no map item (28 files). 1,503 teleports to 0,0,0:
708 handled, 795 unhandled (mostly decorative boats; quest-relevant: magic forcefield 34111 x69, water vortex x46,
large crystal teleporter x24, Roshamuul ruined stairs x37, mystic flame x18, magic portal 35502 x14). 25 NPC files
never spawned (quest roles: A Frog, Menesto). 13 NPCs with a duplicate spawn outside the world (harmless).
178 unhandled objects lie near quest scripts: Soul War 71, Secret Library 36, Beregar 17, Ferumbras 8, Pits 7,
Yalahar 5, Roshamuul 5, First Dragon 5, Rotten Blood levers 54502-54505 x4. ~120 Rookgaard items aids 50058-50999 =
the removed 8.2 tutorial. Tool scripts read target ids without registering, so some "unhandled" are handled.

## Our records
AUDIT-REPORT: 112 quest findings, 102 fixed, 6 partly, 4 open (none in LAUNCH-PLAN). N4/N5 still to do. The player
changelog claims "every quest works" (contradicted). Whole-quest bot runs only for An Ancient Feud (af8_full) and
Ravenous Madness (rm7_full).

## Checks a future audit tool should automate
1. Quest Log lint (nil storages, placeholder text, values with no state, never-written storages).
2. Quest Log coverage vs quest folders and the canonical 15.11 list.
3. Recording harness: dead ids, unhandled map ids, generic-range uids without table entries, script/map mismatches.
4. Positions and teleport destinations must be walkable; 0,0,0 teleports need a handler.
5. Every createMonster / BossLever / spawn / summon name resolves to a monster type (run the monster files).
6. NPC spawn <-> file both ways (incl. script spawners, spawns outside the world).
7. Storages only read / only written / defined but unused.
8. Event wiring: names, case, duplicates.
9. Engine pitfalls (transform drops aid, and/or MsgContains precedence, os.time()+ms, counters from -1, luacheck).
10. Startup-log gate (map warnings, duplicate registrations, Lua errors).
11. End-to-end bot runs for priority quests.

## Uncertainty
A script existing, matching hooks and a clean log are not proof a quest works; grouping is heuristic; a "dead" id can
be set at runtime; fixed items are taken from the documents, not re-checked in code.
