# The Ancient Tombs Quest: Truth Sheet

<!-- P0-E (known-bug sweep, carried P1 quest), 2026-10-05. Template: TEMPLATE.md. -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P1 / P0-E (carried: it shares the monster and spell files of P0-E's first item) |
| Chat, date | P0-E known-bug sweep chat, 2026-10-05 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/tombs_full.lua` (161 checks, all pass on server 2; Bot Tester 1 unchanged after), in `deploy/tests/quest-regression.ps1` as `tombs`; Thalas' slime summons in `p0e1_creatures` |
| Commit | the P0-E Ancient Tombs commit (QUEST-REGISTER row) |

## The Quest in Short

Premium, level 75 (a level 75 experience gate in each deeper tomb), 120+ recommended; also called the Helmet of the
Ancients Quest. Seven pharaohs rest in seven tombs below the Ankrahmun desert. Each tomb's deeper part opens for a
Scarab Coin placed on its coal basin while standing on the mystic flame; each has its own riddle before the pharaoh.
Every pharaoh except Ashmunrah drops a pass item each time he dies; with it, the forcefield in his room leads to his
treasure room, where his sarcophagus gives one helmet piece, once per character. With all seven pieces the player
fights through Ashmunrah's tomb, pulls his six switches and puts the pieces on the small stone table: the Helmet of
the Ancients. A small ruby enchants it for 30 minutes.

## Missions

The Quest Log has one mission per pharaoh; the order does not matter, Ashmunrah comes last.

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | Omruc's Treasure | the teleport to his invisible maze | his sarcophagus gives the helmet adornment |
| 2 | Thalas' Treasure | through his teleport (all eight levers on) | his sarcophagus gives the gem holder |
| 3 | Diphtrah's Treasure | his coal basin; the levers (step 2) | his sarcophagus gives the damaged helmet |
| 4 | Mahrdis' Treasure | his coal basin | his sarcophagus gives the helmet ornament |
| 5 | Vashresamun's Treasure | the teleport to his instruments; the instruments (step 2) | his sarcophagus gives the left horn |
| 6 | Morguthis' Treasure | his arena | his sarcophagus gives the right horn |
| 7 | Rahemos' Treasure | the teleport to his hats | his sarcophagus gives the helmet piece |

## NPCs and Keywords

Only the Cobra (Thalas' tomb, 33366,32855,14): "hi" while poisoned by the stone tile 33362,32811,14 -> "Venture the
path of decay!" and a teleport to Thalas (33396,32836,14); without the poison: "Begone! Hissssss! You bear not the mark
of the cobra!" (TibiaWiki spoiler).

## Quest Log

Our catalog `lib/core/quests/catalog/016_the_ancient_tombs.lua`: "The Ancient Tombs" (storage DefaultStart, set by any
coal basin or sarcophagus) with the seven missions above. TibiaWiki says the quest has a log but gives no state
texts, so they are OTServBR's ("You defeated Omruc and received a helmet adornment.", ...). Their last steps are now set
by the sarcophagi (see below); both walkthrough ends have all seven missions completed.

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Coal basins | 2114 | 33098,32816,13; 33293,32741,13; 33073,32589,13 (Dipthrah); 33240,32855,13 (Mahrdis); 33276,32552,14; 33233,32692,13; 33135,32682,12; 33161,32831,10 (Ashmunrah) | uid 9033-9040 | a scarab coin (3042), the player on the flame beside it: on into the tomb |
| Thalas' levers | 2772/2773 | 8 levers on floor 14 (33320,32682 ... 33382,32786) | aid 12121 | shared: all eight on, the teleport opens for 4 minutes |
| Thalas' teleport | 1949 | 33393,32802,14 | uid 50135 | to 33367,32805,14 |
| Thalas' poison tile | 419 | 33362,32811,14 | uid 50136 | poisons (the mark of the cobra) |
| Dipthrah's levers | 2772/2773 | 11 levers on floor 13 | aid 12122 | shared: seven facing right open the teleport |
| Dipthrah's teleport | 1949 | 33083,32569,13 | uid 50137 | to 33083,32568,14 |
| Dipthrah's door signs | 2023 | 8 signs, 33071-33077, 32609-32637, 15 | aid 40032-40039 (startup) | the door riddle, in order |
| Dipthrah's room | 1949 | 33073,32603,15 | uid 40083 (startup) | levers and riddle done: his room |
| Mahrdis' room | 1949 | 33183,32757,15 | uid 40084 (startup) | after his coal basin |
| Morguthis' arena | 1949 | 33238,32644,14 | uid 40085 (startup) | to 33259,32707,13 |
| Morguthis' blue flames | 1959 | 7 flames, floors 14-15 | uid 50139-50145 | each once; the last teleport (uid 50146, 33263,32668,13) needs all seven |
| Omruc's maze / rooms | 1949, ground | 33109,33009,14 (uid 40086); the maze (aid 12101); 33206,32982,14 (uid 40087) | | the maze's wrong squares send back |
| Vashresamun's instruments | 8 instruments | 33188-33191, 32660/32669, 15 | aid 12106 (startup) | the five in order (3255, 3261, 3258, 3260, 3257) open his door |
| Vashresamun's rooms | 1949 | 33117,32627,15 (uid 40090); 33178,32664,15 (uid 40091) | | |
| Rahemos' hats | 2772 levers + door 1662 | 33118,32761-32763,14; door 33122,32765,14 | aid 12107 | the carrot under one of three hats (1 in 3); wrong: 200 damage |
| Rahemos' rooms | 1949 | 33130,32736,14 (uid 40088); 33120,32811,15 (uid 40089) | | |
| Forcefields in the pharaohs' rooms | 1949 | Omruc 33195,33002,14; Thalas 33396,32852,14; Dipthrah 33103,32590,15; Mahrdis 33191,32959,15; Vashresamun 33116,32656,15; Morguthis 33174,32694,14; Rahemos 33073,32781,14 | uid 3953, 3951, 3955 (startup), 3952, 3956, 3950, 3954 | with the pass item (taken): the own treasure room; without: out to the tomb's entrance |
| Sarcophagi | 1994 | Omruc 33186,33010,14; Thalas 33349,32825,14; Dipthrah 33126,32589,15; Mahrdis 33174,32932,15; Vashresamun 33145,32663,15; Morguthis 33182,32712,14; Rahemos 33041,32772,14 | aid 2000, uid 50953, 50951, 50952, 50950, 50949, 50954, 50955 | the pharaoh's piece once (quest_system1; the unique id is the storage) |
| Treasure room exits | 1949 | beside each sarcophagus | map teleports | to the own tomb's entrance (Omruc's: see Open Questions) |
| Ashmunrah's switches | 2772/2773 | 6 levers, 33175-33183, 32880-32889, 11 | aid 12123 | each player pulls all six once |
| Ashmunrah's teleport | 1949 | 33179,32890,11 | uid 50138 | to the treasure room 33198,32885,11 |
| The small stone table | 2344 | 33198,32876,11 | aid 40040 (startup) | the seven pieces -> Helmet of the Ancients (3229); a small ruby -> enchanted (3230, 30 minutes) |

## Creatures and Bosses

Omruc (with stalkers and throwers), Thalas (plaguethrowers, necromancers, slimes he summons; `p0e1_creatures`), Dipthrah
(magicthrowers, bonelords, priestesses; immune to physical and death), Mahrdis (flamethrowers, dragons, a dragon lord),
Vashresamun (banshees, throwers), Morguthis (his arena's deathslicers, which cannot be killed), Rahemos (demongoblins,
a demon, a warlock), Ashmunrah (throwers, a behemoth, ghosts, green djinns, ancient scarabs). Each pharaoh drops his
pass item every time (100%, checked).

## Rewards

The seven helmet pieces, one each per character (helmet adornment 3228, gem holder 3223, damaged helmet 3226, helmet
ornament 3222, left horn 3225, right horn 3224, helmet piece 3227), "You have found a helmet adornment." and so on; the
Helmet of the Ancients (3229) from the table; enchanted with a small ruby (3230) for 30 minutes.

## Gates and Timers

Premium; level 75 experience gates; a scarab coin per coal basin (per entry); Thalas' levers open for about 4 minutes;
Dipthrah's levers fall back 20 minutes after they were turned; the pass items drop on every kill; the pieces once per
character.

## Sources

All revisions are older than 14 Oct 2025, so they describe the game at 15.11.

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Ancient Tombs Quest" | rev 756365, 2019-03-06 | premium, level, reward, the log |
| TibiaWiki "The Ancient Tombs Quest/Spoiler" | rev 1086995, 2024-12-28 | every tomb's way, the pass items and pieces, Thalas' levers and Cobra, Dipthrah's levers and doors, the instruments, the flames, the hats, Ashmunrah's switches and the table, Vashresamun's treasure room (33144,32665,15) and its exit |
| TibiaWiki "Helmet Adornment", "Gem Holder", "Damaged Helmet", "Helmet Ornament", "Left Horn", "Right Horn", "Helmet Piece" | revs 1113901-1114546 (2025-07) | which pass item and pharaoh give which piece |
| Our map and Crystal Server 4.1.7's (reference copy) | | the same ids, forcefields, sarcophagi and exits |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Five pharaohs' forcefields led to another pharaoh's treasure room (Omruc's to Vashresamun's, Vashresamun's to Omruc's, Thalas' to Mahrdis', Mahrdis' to Dipthrah's, Dipthrah's to Thalas'), and five sarcophagi held that other pharaoh's piece; each room's exit leads to the tomb it lies in, and TibiaWiki puts Vashresamun's Left Horn in the room beside his tomb | `movements_tomb_teleport.lua`; the map's sarcophagi | fixed: each forcefield to the treasure room beside its own tomb, each sarcophagus with its own pharaoh's piece (`tibiaot_map_fixes.lua`, at startup, only a sarcophagus holding exactly one piece) |
| The helmet table took the seven pass items, not the seven pieces | `movements_craft_helmet.lua` | fixed (the pass items alone make nothing, tested) |
| Thalas' levers counted one player's own pulls (one player pulled all eight) | `actions_active_teleport_switches.lua`, `movements_enter_thalas_teleport_switches_done.lua` | fixed: shared, all eight on, about 4 minutes after the first (`lib/quests/the_ancient_tombs.lua`) |
| Dipthrah's and Ashmunrah's levers counted one player's pulls and a pulled lever stayed locked 20 minutes, so a team's second player could not pass; Ashmunrah's needed only five of six | the same, `movements_enter_diprath_teleport_switche_done.lua`, `movements_enter_ashmunrah_teleport_switche_done.lua` | fixed: Dipthrah's shared (seven facing right, toggled), Ashmunrah's each player all six (the levers flip for the next one) |
| Dipthrah's room let a player in with the levers or the door riddle ("and" for "or") | `movements_enter_diprath_room.lua` | fixed: both |
| The Quest Log's last step ("You defeated ... and received ...") came on the way to the pharaoh, before any fight | the room scripts, `npc/cobra.lua` | fixed: set by the sarcophagus with the piece, after "You have found ..." |
| Thalas' first step ("you have pulled all 8 levers") came with any one lever; Dipthrah's second step when a lever fell back | `actions_active_teleport_switches.lua` | fixed: when the teleports let the player through |
| Vashresamun's sarcophagus (uid 50949) was missing from the tomb list | `quest_system1.lua` | fixed |
| Thalas summoned "Slime Summon", a monster type that does not exist | `thalas_summon.lua` | fixed earlier in P0-E (ee3272b6) |

## Open Questions

- Omruc's treasure room's exit teleport (33187,33015,14) leads to the Shadow Tomb's entrance (33250,32832,8), not the
  Peninsula Tomb's; it is a map teleport on our map and on Crystal Server's, TibiaWiki does not say. Left as it is
  (LAUNCH-PLAN Quests finding (34)).
- Which seven of Dipthrah's eleven levers must face right (the spoiler's map marks them; we count any seven), his door
  riddle (OTServBR: the eight signs used in order; TibiaWiki: walk through the right doors), the instruments' order,
  Mahrdis' purple fire, Morguthis' trapdoors and deathslicers and Omruc's invisible maze are checked as far as their
  scripts go; the owner's playtest walks them (`deploy/QUESTS-PLAYTEST.md`, finding (34)).
- The Quest Log state texts are OTServBR's (TibiaWiki has none).
