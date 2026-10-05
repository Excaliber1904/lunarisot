# The Ancient Tombs Quest: Truth Sheet

<!-- P0-E (known-bug sweep, carried P1 quest), 2026-10-05; P0-E2 (P0-E's open findings), the same day. Template: TEMPLATE.md. -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED (P0-E), mechanics as the sources (P0-E2) |
| Tier, batch | P1 / P0-E (carried: it shares the monster and spell files of P0-E's first item); P0-E2 Part A |
| Chat, date | P0-E known-bug sweep chat, 2026-10-05; P0-E2 open-findings chat, 2026-10-05 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/tombs_full.lua` (166 checks, all pass on server 1 after P0-E2; Bot Tester 1 unchanged after), in `deploy/tests/quest-regression.ps1` as `tombs`; the P0-E2 rules in `deploy/tests/p0e2_tombs.lua` (43 checks: startup map fixes, the riddle walked, Poet Laureate, the cobra's mark, Rahemos' door, the mazes, the helmet's enchanting, the Quest Log texts, Dipthrah's levers and their fall-back); Thalas' slime summons in `p0e1_creatures` |
| Commit | the P0-E Ancient Tombs commit; the P0-E2 Ancient Tombs commit (QUEST-REGISTER row) |

## The Quest in Short

Premium, level 75 (a level 75 experience gate in each deeper tomb), 120+ recommended; also called the Helmet of the
Ancients Quest. Seven pharaohs rest in seven tombs below the Ankrahmun desert. Each tomb's deeper part opens for a
Scarab Coin placed on its coal basin while standing on the mystic flame; each has its own riddle before the pharaoh.
Every pharaoh except Ashmunrah drops a pass item each time he dies; with it, the forcefield in his room leads to his
treasure room, where his sarcophagus gives one helmet piece, once per character. With all seven pieces the player
fights through Ashmunrah's tomb, pulls his six switches and puts the pieces on the small stone table: the Helmet of
the Ancients. Used on a small ruby (or a ruby on it) it is enchanted for 30 minutes (achievement Hidden Powers).
Dipthrah's door riddle also gives Poet Laureate to a player who read the poem "Ancient Tombs" in the Great Pyramid and
finished Kissing a Pig's mission 3.

## Missions

The Quest Log has one mission per pharaoh; the order does not matter, Ashmunrah comes last.

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | Omruc's Treasure | the teleport to his invisible maze | his sarcophagus gives the helmet adornment |
| 2 | Thalas' Treasure | through his teleport (all eight levers on) | his sarcophagus gives the gem holder |
| 3 | Dipthrah's Treasure | his coal basin; the levers (step 2) | his sarcophagus gives the damaged helmet |
| 4 | Mahrdis' Treasure | his coal basin | his sarcophagus gives the helmet ornament |
| 5 | Vashresamun's Treasure | the teleport to his instruments; the instruments (step 2) | his sarcophagus gives the left horn |
| 6 | Morguthis' Treasure | his arena | his sarcophagus gives the right horn |
| 7 | Rahemos' Treasure | the teleport to his hats | his sarcophagus gives the helmet piece |

## NPCs and Keywords

Only the Cobra (Thalas' tomb, 33366,32855,14): "hi" while poisoned by the stone tile 33362,32811,14 -> "Venture the
path of decay!" and a teleport to Thalas (33396,32836,14); without the poison: "Begone! Hissssss! You bear not the mark
of the cobra!" (TibiaWiki spoiler). Only the tile's poison is the mark (P0-E2; OTServBR took any poison): it lasts as
long as that poison (5 minutes, ours) and the Cobra uses it up; a cured player has no mark.

## Quest Log

Our catalog `lib/core/quests/catalog/016_the_ancient_tombs.lua`: "The Ancient Tombs" (storage DefaultStart, set by any
coal basin or sarcophagus) with the seven missions above. TibiaWiki says the quest has a log but gives no state
texts, so they are OTServBR's ("You defeated Omruc and received a helmet adornment.", ...). Their last steps are now set
by the sarcophagi (see below); both walkthrough ends have all seven missions completed. P0-E2 searched again (TibiaWiki
EN/BR/ES/PL, TibiaML, videos): no source shows the state texts, so they stay OTServBR's, except four that were wrong
(ours, in the other missions' manner): Dipthrah's mission name ("Diphtrah's Treasure"; TibiaWiki's spoiler headings
follow the Quest Log, "probably the others too" for Vashresamun's), its step 2 (it described OTServBR's signs: now "Now
you need to walk through the right doors before accessing Dipthrah's room."), its step 3 ("Congratulations, this step
has been completed.": now "You defeated Dipthrah and received a Damaged Helmet.") and Morguthis' step 1 ("blue
fireworks": now "Now you need to step into each of the seven blue flames in the maze.").

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Coal basins | 2114 | 33098,32816,13; 33293,32741,13; 33073,32589,13 (Dipthrah); 33240,32855,13 (Mahrdis); 33276,32552,14; 33233,32692,13; 33135,32682,12; 33161,32831,10 (Ashmunrah) | uid 9033-9040 | a scarab coin (3042), the player on the flame beside it: on into the tomb |
| Thalas' levers | 2772/2773 | 8 levers on floor 14 (33320,32682 ... 33382,32786) | aid 12121 | shared: all eight on, the teleport opens for 4 minutes |
| Thalas' teleport | 1949 | 33393,32802,14 | uid 50135 | to 33367,32805,14 |
| Thalas' poison tile | 419 | 33362,32811,14 | uid 50136 | poisons and marks (the mark of the cobra); back to 419 when left (`special_tiles.lua`) |
| Dipthrah's levers | 2772/2773 | 11 levers on floor 13 | aid 12122 | shared: all eleven facing right open the teleport; all fall back 20 minutes after the last pull |
| Dipthrah's teleport | 1949 | 33083,32569,13 | uid 50137 | to 33083,32568,14 |
| Dipthrah's riddle doors | 1654 (the right ones were locked 1653: opened at startup) | 8 walls of 3 doors, x 33070/33073/33076, y 32637 (first) to 32609 (last) step 4, floor 15 | position move events | walked: the right door of the next wall counts (Diprath_sign1-8), any other door starts over; right doors left, middle, left, right, right, left, right, left |
| Dipthrah's door signs | 2023 | one east of each door (24) | aid 40032-40039 on the right ones (startup; no action any more) | each has its word: the poem's beside the right doors (SignTable), ours beside the wrong ones (startup, see Open Questions) |
| Dipthrah's room | 1949 | 33073,32603,15 | uid 40083 (startup) | levers and riddle done: his room |
| The poem "Ancient Tombs" | book 2816 in bookcase 2438 | 33155,32840,6 (the Great Pyramid's first floor, first bookcase) | aid 12126 (startup) | reading it is one step of Poet Laureate |
| Mahrdis' room | 1949 | 33183,32757,15 | uid 40084 (startup) | after his coal basin |
| Morguthis' arena | 1949 | 33238,32644,14 | uid 40085 (startup) | to 33259,32707,13 |
| Morguthis' blue flames | 1959 | 7 flames, floors 14-15 | uid 50139-50145 | each once; the last teleport (uid 50146, 33263,32668,13) needs all seven |
| Omruc's maze / rooms | 1949, ground | 33109,33009,14 (uid 40086); the maze (aid 12101, also on Ashmunrah's floor 11); 33206,32982,14 (uid 40087) | | the maze's walls refuse the step ("Sorry, not possible.", no effect) and any item thrown on them |
| Vashresamun's instruments | 8 instruments | 33188-33191, 32660/32669, 15 | aid 12106 (startup) | the five in order (3255, 3261, 3258, 3260, 3257) open his door |
| Vashresamun's rooms | 1949 | 33117,32627,15 (uid 40090); 33178,32664,15 (uid 40091) | | |
| Rahemos' hats | 2772 levers + door 1662 | 33118,32761-32763,14; door 33122,32765,14 | hats aid 12107; the door aid 40447 = RahemosHatsDoor (startup) | the carrot under one of three hats (1 in 3) is its finder's key to the door (a quest door); wrong: 200 damage |
| Rahemos' rooms | 1949 | 33130,32736,14 (uid 40088); 33120,32811,15 (uid 40089) | | |
| Forcefields in the pharaohs' rooms | 1949 | Omruc 33195,33002,14; Thalas 33396,32852,14; Dipthrah 33103,32590,15; Mahrdis 33191,32959,15; Vashresamun 33116,32656,15; Morguthis 33174,32694,14; Rahemos 33073,32781,14 | uid 3953, 3951, 3955 (startup), 3952, 3956, 3950, 3954 | with the pass item (taken): the own treasure room; without: out to the tomb's entrance |
| Sarcophagi | 1994 | Omruc 33186,33010,14; Thalas 33349,32825,14; Dipthrah 33126,32589,15; Mahrdis 33174,32932,15; Vashresamun 33145,32663,15; Morguthis 33182,32712,14; Rahemos 33041,32772,14 | aid 2000, uid 50953, 50951, 50952, 50950, 50949, 50954, 50955 | the pharaoh's piece once (quest_system1; the unique id is the storage) |
| Treasure room exits | 1949 | beside each sarcophagus | map teleports | to the own tomb's entrance (Omruc's 33187,33015,14 set at startup to 33025,32868,8, where his own exit forcefield leads) |
| Ashmunrah's switches | 2772/2773 | 6 levers, 33175-33183, 32880-32889, 11 | aid 12123 | shared: all six right let one player through, then they go back for the next |
| Ashmunrah's teleport | 1949 | 33179,32890,11 | uid 50138 | to the treasure room 33198,32885,11 |
| The small stone table | 2344 | 33198,32876,11 | aid 40040 (startup) | the seven pieces -> Helmet of the Ancients (3229) |
| The Helmet of the Ancients | 3229 / 3230 | | `actions_helmet_enchant.lua` (3229 on a ruby), `gems.lua` (a ruby on 3229) | enchanted (3230, 30 minutes) with one small ruby, Hidden Powers |

## Creatures and Bosses

Omruc (with stalkers and throwers), Thalas (plaguethrowers, necromancers, slimes he summons; `p0e1_creatures`), Dipthrah
(magicthrowers, bonelords, priestesses; immune to physical and death), Mahrdis (flamethrowers, dragons, a dragon lord),
Vashresamun (banshees, throwers), Morguthis (his arena's deathslicers, which cannot be killed), Rahemos (demongoblins,
a demon, a warlock), Ashmunrah (throwers, a behemoth, ghosts, green djinns, ancient scarabs). Each pharaoh drops his
pass item every time (100%, checked).

## Rewards

The seven helmet pieces, one each per character (helmet adornment 3228, gem holder 3223, damaged helmet 3226, helmet
ornament 3222, left horn 3225, right horn 3224, helmet piece 3227), "You have found a helmet adornment." and so on; the
Helmet of the Ancients (3229) from the table; enchanted with a small ruby (3230) for 30 minutes. Achievements: Hidden
Powers (enchanting it), Poet Laureate (secret: the poem, Kissing a Pig's mission 3, then the first "endless" door).

## Gates and Timers

Premium; level 75 experience gates; a scarab coin per coal basin (per entry); Thalas' levers open for about 4 minutes;
Dipthrah's levers all fall back 20 minutes after the last pull (ours: TibiaWiki says "without a time limit"); the
cobra's mark lasts as long as the tile's poison (5 minutes, ours); the pass items drop on every kill; the pieces once
per character; the carrot's key to Rahemos' door stays (a quest door).

## Sources

All revisions are older than 14 Oct 2025, so they describe the game at 15.11.

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Ancient Tombs Quest" | rev 756365, 2019-03-06 | premium, level, reward, the log |
| TibiaWiki "The Ancient Tombs Quest/Spoiler" | rev 1086995, 2024-12-28 | every tomb's way, the pass items and pieces, Thalas' levers and Cobra, Dipthrah's levers and doors, the instruments, the flames, the hats, Ashmunrah's switches and the table, Vashresamun's treasure room (33144,32665,15) and its exit |
| TibiaWiki "Helmet Adornment", "Gem Holder", "Damaged Helmet", "Helmet Ornament", "Left Horn", "Right Horn", "Helmet Piece" | revs 1113901-1114546 (2025-07) | which pass item and pharaoh give which piece |
| Our map and Crystal Server 4.1.7's (reference copy) | | the same ids, forcefields, sarcophagi and exits |
| TibiaWiki BR "The Ancient Tombs Quest" | rev 417247, 2024-10-04 | Dipthrah: all eleven levers, any order, no time limit; "beside each door is its name on a small sign"; Thalas: "say hi to the statue, still poisoned"; Ashmunrah: "repeat until all members have passed"; Rahemos: each error 200 hp |
| TibiaWiki "Helmet of the Ancients", "Helmet of the Ancients (Enchanted)" | rev 1113846 (2025-07-26) and the one before 2025-10-14 | used on a small ruby, +3 armor for 30 minutes, Hidden Powers |
| TibiaWiki "Poet Laureate", "Ancient Tombs (Book)", "Ankrahmun Libraries" | revs before 2025-10-14 | how the achievement is earned; the poem's text; the first bookcase of the Great Pyramid's first floor |
| Crystal Server main (reference copy, `data-global/startup/tables/container_quest.lua`) | 96d13eff | the poem book's bookcase at 33155,32840,6 (our map has the same book there) |
| TibiaML guide (Wayback 2009-12-16), tibiopedia.pl | | "a labyrinth of doors, each door has a sign next to it"; the right doors left/middle/right |
| Five walkthrough videos (YouTube descriptions in the P0-E2 notes) | | Dipthrah: all eleven levers; a wrong door can be walked through, then his teleport refuses |

Not used: a research helper found CipSoft's own 7.7 server files (leaked) in a GitHub repository; they were left out
(the project's rule: never leaked datapacks or private-server files) and are not cited anywhere.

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
| P0-E2: Dipthrah's teleport opened with seven of his eleven levers (P0-E's reading of the spoiler's map); all sources say all eleven, and the levers fell back 20 minutes after EACH pull (one timer per lever) | `lib/quests/the_ancient_tombs.lua` | fixed: all eleven; one fall-back 20 minutes after the last pull |
| P0-E2: Ashmunrah's six levers were counted per player (P0-E) | the lib, `movements_enter_ashmunrah_teleport_switche_done.lua` | fixed: shared; the teleport takes one player and turns them back |
| P0-E2: the door riddle was eight signs to USE (aid 40032-40039) while the right doors were locked; only the right doors' signs had words | `actions_dipthrah_signs_doors.lua` (now empty), `movements_dipthrah_riddle_doors.lua`, `tibiaot_map_fixes.lua` | fixed: walked through the doors; the right doors open; every sign has a word |
| P0-E2: the Cobra let anyone poisoned through (a spider's poison too) | `npc/cobra.lua`, `movements_enter_thalas_poison_tile.lua` | fixed: only the tile's poison (the mark) |
| P0-E2: the carrot opened Rahemos' door for everyone, then the closing door sent everyone back (its key was the hats' action id 12107): nobody could pass | `actions_oasis_lever_door.lua`, `tibiaot_map_fixes.lua`, `storages.lua` (RahemosHatsDoor 40447) | fixed: a quest door, the carrot is its finder's key |
| P0-E2: the mazes' walls sent the player back with a teleport effect (drawing the walls) and took thrown items | `movements_peninsula_tomb_maze.lua` | fixed: "Sorry, not possible.", no effect, no items |
| P0-E2: any registered gem used on the helmet enchanted it while a ruby was in the backpack (and that gem was eaten); a ruby laid on the table enchanted a helmet there; the helmet could not be used on a ruby; no Hidden Powers | `scripts/actions/other/gems.lua`, `movements_craft_helmet.lua`, `actions_helmet_enchant.lua` | fixed |
| P0-E2: Omruc's treasure room exit led to the Shadow Tomb (finding (34)) | `tibiaot_map_fixes.lua` | fixed: to his own tomb's entrance, where his own exit forcefield leads |
| P0-E2: Poet Laureate could not be earned | `actions_poem_book.lua`, the lib | built: the poem marks its reader; the first right door gives it once Kissing a Pig (P2-B3) answers `kissingAPigPoemDone` |

## Open Questions

- Ours, for the owner to confirm (LAUNCH-PLAN "Owner to-do"): the sixteen words on the wrong doors' signs (no source
  names them: boundless/eternal, silvery/crescent, departed/forgotten, eerie/mournful, anguished/desperate,
  noble/valiant, gleaming/trusty, deepest/nameless, west door first), Dipthrah's levers falling back 20 minutes after
  the last pull, the cobra's mark lasting 5 minutes, Rahemos' key staying after the first carrot, and the four Quest Log
  texts above.
- Poet Laureate waits for Kissing a Pig (register: MISSING, batch P2-B3): that batch makes
  `TheAncientTombs.kissingAPigPoemDone` answer its mission 3.
- Vashresamun's instruments: the order in the spoiler's picture was compared in P0-E2 (A3): ours is right, nothing
  changed. Mahrdis' purple fire, Morguthis' trapdoors and deathslicers are checked as far as their scripts go; the
  owner's playtest walks them (`deploy/QUESTS-PLAYTEST.md`).
- The other Quest Log state texts are OTServBR's (no source has them).
