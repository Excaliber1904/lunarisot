# Dawnport Quest (and the island around it): Truth Sheet

<!-- P0-A2 Dawnport start, quest lane 1, 2026-10-05. Template: TEMPLATE.md. The batch covered the whole island (the
vocation trial, Oressa, the doors and chests, the ship), so the sheet has a section on it after the quest. -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED (see the row for the tests' result) |
| Tier, batch | P0 / P0-A2 |
| Chat, date | Quest lane 1 (P0-A2), 2026-10-05 |
| Static check | `tools/quest-audit`: no problem about Dawnport but Menesto never placed (known, D-QC24); 0 new from this batch |
| Walkthrough tests | `deploy/tests/dp1_quest.lua` (the quest, 112 checks), `dp2_leave.lua` (the island and leaving it, 77), `dp3_sanctuary.lua` (the Sanctuary of the Lizard God, 13), `n3_dawnport.lua` (the twelve NPCs' CipSoft lines, generated, 206); all pass on server 1 (2026-10-06), with `q1005_lizard_god` 4/4, `npc025_inigo_rookgaard` 67/67, `a2_remarks` 14/14, `npc017_npc_say` 4/4; Bot Tester 1 unchanged (bot_snapshot: only a weapon-proficiency KV from another chat's earlier kills, flushed by the restart); in `deploy/tests/quest-regression.ps1` as `dp` |
| Commit | see the register row |

**Owner decision (2026-10-05, this chat):** LunarisOT's new characters start at level 8 in Thais, Carlin or Venore
(Phase 1), so no player reaches Dawnport (nor Rookgaard or the Isle of Destiny, which are reached through it). The
owner chose "fix it, offer it later": Dawnport is made to work as in 15.11 now, and a website chat adds an optional
"Start on Dawnport" choice to character creation (tracker row "Dawnport start choice").

## The Quest in Short

Mr Morris, an explorer of the Adventurers' Guild on the second floor of the Adventurer's Outpost (Dawnport), has
seven errands: three fetch missions (an amulet, a log book, rare herbs), the dorm key (through Woblin the goblin and his
fish Old Nasty), and three kill tasks (20 mountain trolls, 20 muglex clan footmen, 20 minotaur bruisers). Each pays 50
gold, 350 in all. Free account, level 2 to 20 (TibiaWiki), no NPC has to be asked first (TibiaWiki; Tibiopedia: a kill
task appears in the Quest Log as soon as one is killed). Needs a shovel, a fishing rod and a worm.

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | The Lost Amulet | Mr Morris "amulet", "yes" | a shovel on the beach square 32089,31937,7 (TibiaWiki) gives the strange amulet (21379, by chance: TibiaWiki BR "not always on the first try"); "amulet" to Mr Morris |
| 2 | The Stolen Log Book | Mr Morris "log book", "yes" | the torn log book (21378) from the trolls' chest 32059,31800,10; any other torn log book is "not readable" |
| 3 | The Rare Herb | Mr Morris "herbs", "yes" | "use" on the Dawnfire herb plant (21377, 32028,31882,7): "You harvested some of the herb's flower buds. Bring them to Morris for a reward."; "herb" to Mr Morris |
| 4 | The Dorm Key | Mr Morris "key", "yes" | Woblin's "precious"/"key", "reward"; Old Nasty (21402) fished with a worm in his pond (31982-31988, 31884-31890, 8); "old nasty", "yes": the key 0010 (21392, action id 103); "key", "yes" to Mr Morris, who takes every key 0010 (the dormitory 32067,31896,3 opens with it; its drawers 32068,31895,3 hold a second one) |
| 5-7 | A Toll on Trolls, The Goblin Slayer, Plus Minos a Few | the first kill (or "trolls"/"goblins"/"minotaur", "yes") | 20 kills, then the creature's word to Mr Morris |

## NPCs and Keywords

CipSoft's lines are kept in `deploy/n3/src/dawnport/` (the s2ward transcripts and `quest-steps.txt` for the steps);
the tests compare the NPCs' answers with those files, so the table only says where each comes from.

| NPC | Position | Lines | Conditions / effects |
|---|---|---|---|
| Mr Morris | 32071,31897,4 | greeting, mission/quest, fetch, kill and 24 more topics: s2ward; the offers and reports: TibiaWiki EN "Dawnport Quest/Spoiler" and BR (amulet and log book reports); the answers after each errand: s2ward; legion helmet before the Sanctuary of the Lizard God: BR "Mr Morris", after it: s2ward | 50 gold per errand; "no" to an offer: silence (no source has a line) |
| Woblin | 31987,31883,8 | precious/key, reward, Old Nasty (yes / no / without the fish), "Lost what? Key?" after the trade: TibiaWiki EN spoiler; fish, goblin, quest, mino, troll, cyclop, dwarf: s2ward | the key 0010 with action id 103 for Old Nasty |
| Garamond, Ser Tybald, Hamish, Richard, Coltrayne, Plunderpurse, Oressa, Inigo | the outpost | their "key" answers: TibiaWiki EN spoiler (already in our files) | none |

Ours (no source has them, in the owner's list of lines to confirm): Mr Morris' offers for the trolls and the
minotaurs (written in the voice of his goblin offer), his "Come back when you have slain 20 ..." while a task runs
(OTServBR's, kept).

## Quest Log

Real Tibia has a "Dawnport" entry (TibiaWiki infobox: log yes), but no public source records its texts (TibiaWiki,
TibiaWiki BR, Tibiopedia, searches). Ours are OTServBR's, slips fixed:

| Mission | Value | Text |
|---|---|---|
| In the Adventures Outpost | 1 | You have reached the Outpost, where young heroes are trained in combat and hunting. When you have reached level 8 at least, you can leave for the Mainland. Talk to Inigo if you have questions. (completed once Captain Dreadnought sails) |
| The Lost Amulet | 1 / 2 / 3 | Mr Morris tasked you to find an ancient amulet that was lost somewhere on Dawnport - probably next to a corpse somewhere. / Come back to Mr Morris. / Mr Morris thanks you for the help. |
| The Stolen Log Book | 1 / 2 | Mr Morris urged you to find a log book that was stolen by trolls. / Mr Morris thanks you for the help. |
| The Rare Herb | 1 / 2 / 3 | Mr Morris needs the rare Dawnfire herb harvested and brought to him. It grows on gray sand only, he said. / Come back to Mr Morris. / Mr Morris thanks you for the help. |
| The Dorm Key | 1-5 | The key to the adventurer's dormitory has disappeared. Maybe you can find it. Ask around to find out who was the last to have seen it. / Use the fishing rod in the nearby lake to fish Old Nasty. / Come back to Woblin with Old Nasty. / Come back to Mr Morris with Key 0010. / Mr Morris thanks you for the help. |
| Task: A Toll on Trolls (and the goblins', the minotaurs') | 1 / 2 | You already hunted N/20 Mountain Trolls. (Muglex Clan Footmen, Minotaur Bruisers) / Mr Morris thanks you for the help. |

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The beach where the amulet lies | sand 19401 | 32089,31937,7 (TibiaWiki Mapper 125.89\|124.193\|7) | none (the shovel handler, `scripts/lib/register_actions.lua`) | 10% the amulet, else shells or worms; only during the errand |
| Dormovo's skeleton and paper ("Hiding the Amulet") | | 32047,31914,7 area (TibiaWiki 125.47\|124.170) | map | the hint only |
| The trolls' chest | 2472 | 32059,31800,10 | uid 6007 (`startup/tables/chest.lua`) | the torn log book, once (storage TornLogBook) |
| Dawnfire herb plant | 21377 | 32028,31882,7 | uid 40027 (`startup/tables/item.lua`) | the herb buds during the errand |
| Woblin's pond | shallow water 21414 | 31982-31988, 31884-31890, 8 | (fishing.lua) | Old Nasty during the errand (4% a worm) |
| The dormitory door | 9560 (key door) | 32067,31896,3 | aid 103 (`door_quest.lua`) | opens with a key 0010 |
| The drawers | 2434 | 32068,31895,3 | uid 5027 (`chest.lua`, key chest) | a key 0010, once (storage 103) |

## Creatures and Bosses

Mountain Troll, Muglex Clan Footman (Dawnport) and Minotaur Bruiser carry the death events MorrisTrollDeath,
MorrisGoblinDeath, MorrisMinotaurDeath (their monster files). No boss.

## Rewards

50 gold coins per errand (350), once each. The amulet, log book and keys are taken by Mr Morris.

## Gates and Timers

None for the quest (the island's level gates: below).

## The Island: the Vocation Trial and Leaving Dawnport

| Part | Truth (source) | Ours |
|---|---|---|
| Pedestals | north druid, east knight, south sorcerer, west paladin, upstairs west monk (TibiaWiki "Dawnport"); a step on one changes the vocation, gives its gear and, once per vocation, its supplies | 32063,31881,5 / 32074,31889,5 / 32063,31900,5 / 32055,31889,5 / 32060,31894,4; floor arrows (44764) show the approach the trigger expects |
| Supplies | sorcerer and druid: spellbook of the novice and their wand/rod, 1 meat, 2+2 runes, 10 mana and 2 small health potions; knight: dagger, wooden shield, 1 meat, 2 mana, 10 small health; paladin: bow, 100 simple arrows, 1 meat, 5 mana, 7 small health, 1+1 runes; monk: light jo staff, 5 mana, 7 small health, 2+2 runes, no meat (TibiaWiki) | as TibiaWiki (the monk's meat removed) |
| Oressa (temple, 32064,31892,6) | heals up to 65 health and harmful conditions (TibiaWiki, BR); at level 8 the vocation is chosen with her (s2ward, a knight's log, a paladin's log) | as the sources; the monk goes to Ambassador Manop (TibiaQA; lane 2's NPC) |
| The doors | sealed until Oressa gave the vocation; the chest behind each gives the vocation's equipment, the adventurer's stone and a parchment from Rotem (TibiaWiki's bug list names some pieces) | unchanged (OTServBR's sets) |
| Level 20 | teleported to the temple 5 minutes after level 20, cannot leave it (TibiaWiki) | unchanged, the timer's table bug fixed |
| Bankers | up to level 8: 1,000 gold in the bank, from level 9: 2,000 (TibiaWiki "Plunderpurse", "Wentworth"; the "Dawnport" page says 1,500) | both use that |
| Captain Dreadnought | sails a chosen vocation to the mainland, free; recommends Venore; at most 500 gold in hand; takes the training gear (s2ward, a knight's log) | as the sources |

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Dawnport Quest" | 2016-11-28 | infobox: reward, level, dangers |
| TibiaWiki "Dawnport Quest/Spoiler" | 2023-10-09 | the steps, positions, the offers and reports, the key answers of eight NPCs, Woblin |
| TibiaWiki "Dawnport" | 2025-12-03 (describes Dawnport up to its removal in 15.12; the parts used were true at 15.11) | the pedestals, the supplies, level 20, gold |
| TibiaWiki item and NPC pages | Strange Amulet, Torn Log Book, Old Nasty, Dawnfire Herb Plant, Hiding the Amulet (Book), Key 0010, Monk Pedestal, Oressa, Inigo, Plunderpurse, Wentworth, Captain Dreadnought | ids, flavour, notes |
| TibiaWiki BR | "Dawnport Quest" oldid 404989, "Mr Morris" 417230, "Oressa" 417244, "Woblin" 356954, "Ambassador Manop" 423708 | the amulet and log book reports, the legion helmet answer, Oressa's other topics |
| s2ward/tibia `data/npcs/text/Dawnport/` | cfa256e5488a (2024-06-26) | every NPC's CipSoft lines (copies in `deploy/n3/src/dawnport`) |
| Tibiopedia "Dawnport Quest" | read 2026-10-05 | the kill tasks start with the first kill; reports by "mission, kill, trolls" |
| TibiaQA 36926, 16333 | 2025 | the monk leaves through Ambassador Manop; the free potions vanish at the doors |
| Players' logs | jogandotibiablog (a knight), tutoriais.mundotibiabr (a paladin, 2015) | Oressa's level-8 lines and Captain Dreadnought's voyage |
| CipSoft's data in our client | `client/assets/map-*.dat` | every Dawnport NPC's place (all spawned but Menesto) |

TibiaWiki and BR disagree on Mr Morris' "dawnport"/"guild"/"Plunderpurse" lines (BR has an older text); the s2ward
transcript (CipSoft's, newer) was used.

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| The amulet could be dug only at 32099,31933,7; TibiaWiki's square is 32089,31937,7 | `scripts/lib/register_actions.lua` | fixed |
| Opening the trolls' chest before asking Mr Morris made the log book errand impossible (he checked the chest's storage, not the errand's) | `npc/mr_morris.lua` | fixed; a stray torn log book is "not readable" (TibiaWiki) |
| The kill tasks counted only after asking Mr Morris; real Tibia starts them with the first kill | `scripts/quests/dawnport/creaturescripts_*_kill.lua` | fixed |
| The kill tasks' Quest Log showed "(completed)" at 20 kills, before the reward | `lib/core/quests/catalog/041_dawnport.lua` | fixed (they follow the task) |
| Mr Morris' troll and minotaur offers were copies of the goblin offer ("Mountain trolls are worse than magpies ... the Captain's rum stock") | `npc/mr_morris.lua` | ours, in his voice (to confirm) |
| Finishing the goblin task wrote 1 into the daily reward's storage 14899 (its next-reward time: a streak reset or a second reward that day); 14898 and 14900 were written too | `npc/mr_morris.lua` | removed |
| Mr Morris took one key 0010 (TibiaWiki: every one) and had no answers after the errands, no adventure/guild/stone/cult/legion/sloppy/first name topics, an older "dawnport" text | `npc/mr_morris.lua` | fixed (s2ward, BR) |
| Woblin: "key" always "Lost what? Key?" (before the trade it is his precious speech), "precious" short before Mr Morris' errand, "fish" under the word "help" with changed text, an invented "trade" line, no "no" to "Old Nasty?" | `npc/woblin.lua` | fixed |
| "Bring them Morris for a reward." | `actions_the_rare_herb.lua` | fixed |
| Oressa: "knight" said nothing; "monk" at level 8+ was a Lua error; "bow"/"spear" offered the paladin vocation at any level (a level 3 character could choose it and leave); "choosing" ignored the topic; 10 platinum coins with the choice; the same door line for every vocation; heals only below level 8 and to 40 | `npc/oressa.lua` | fixed (the paladin's and knight's lines from players' logs; the sorcerer's and druid's door lines ours, by the pattern) |
| Captain Dreadnought recommended Thais (CipSoft: Venore), Port Hope and Thais lacked their "Still,"/"But" endings, no vocation/city topics, no Charos hint, the training gear stayed with the player | `npc/captain_dreadnought.lua` | fixed |
| The monk got a meat (TibiaWiki: none) | `dawnport_vocation_trial.lua` | fixed |
| The first pedestal step did not mark that vocation as tried (back there: "your first time as a ..., extra items" and none) | `dawnport_vocation_trial.lua` | fixed |
| The level-20 timer's table: `table.remove(t, playerId)` removed nothing | `creaturescripts/others/dawnport.lua` | fixed |
| Inigo said nothing to "rookgaard" at level 10+ | `npc/inigo.lua` | CipSoft's line added |
| The bankers: Wentworth had no limit at level 9, Plunderpurse 1,500 per deposit | `npc/wentworth.lua`, `npc/plunderpurse.lua` | both: the balance up to 1,000 / 2,000 |
| The bridge lever kept the bridge's state in each player's storage | `scripts/actions/dawnport/lever.lua` | the bridge's own state |
| Voices and bubbles: Mr Morris had Inigo's "Buying all sorts of creature products!" and a banker's bubble; Oressa a ship captain's bubble and invented voices | the NPC files | TibiaWiki's sound lists, quest/normal bubbles |
| `items.xml` named 21377 "dawnfire derb plant" (TibiaWiki: Dawnfire Herb Plant) | `data/items/items.xml` | fixed (that line only) |
| The amulet's and Old Nasty's own messages came after "Your questlog has been updated." | `register_actions.lua`, `fishing.lua` | fixed (the find's message first) |
| Captain Dreadnought's "yes" and "no" matched inside words: "Dreadnought" (and "I don't know") got her "no" answer | `npc/captain_dreadnought.lua` | whole words |
| The first trial items: `if not ret` on `addItemEx`'s ReturnValue, so an item for a taken slot was lost (lane 2's note) | `dawnport_vocation_trial.lua` | fixed |
| The other Dawnport NPCs lacked CipSoft topics (Garamond 14 lines, Hamish 27, Wentworth 24, Inigo 44 ...) and kept eight older texts (Garamond's Mainland/Tibia/vocation/Rookgaard, Ser Tybald's job/Dawnport/Mainland, Richard's Dawnport/squirrels, Plunderpurse's Inigo/vocation, Hamish's Dawnport/Mainland, Wentworth's job) | their NPC files | N3 blocks (`deploy/n3/dawnport.json`) and the texts replaced by script; left: CipSoft's second "key" answers ("I told you everything ...", a memory per player), bank/shop/spell texts made by code |
| Richard had a banker's bubble | `npc/richard.lua` | the trader's |
| The Sanctuary of the Lizard God Quest had no register row (the research skipped "deprecated" quests; Dawnport was removed only in 15.12) | `deploy/quests/QUEST-REGISTER.md` | row added, VERIFIED (`dp3_sanctuary`: the cracks at 32099,31930,7, the eggs, the altar, the teleport, the dead human's legion helmet once) |

## Open Questions

- The Quest Log texts are OTServBR's (CipSoft's unknown); "In the Adventures Outpost" kept as it is.
- Oressa's speech still says "four vocations" (CipSoft's last recorded text, before the 15.00 Monk); her "monk" answer
  is OTServBR's.
- Ours, for the owner: Mr Morris' troll and minotaur offers; Oressa's door lines for the sorcerer ("the first door on
  the left") and the druid ("the first door from the right") and their farewell.
- Not built (tracker): the ship's "only 20 pieces of any creature product" rule (only in her voice line); the
  `teleportPlayerToVocationRoom` setting (on: Oressa teleports the player behind the door although her line says "go
  through the door"); the Tutorial below the island (Menesto, D-QC24).
