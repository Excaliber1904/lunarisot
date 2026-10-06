# The Way of the Monk Quest: Truth Sheet

<!-- P0-B, quest lane 2 (2026-10-05/06). Template: TEMPLATE.md. Facts are the game at client 15.11 (builds up to
14 Oct 2025): the quest came with the Monk Vocation Update (15.00, 8 Apr 2025); 15.24 (Mar 2026) moved the first shrine
to Targuna and 15.25 (Jun 2026) added a melee damage reduction per shrine: neither is ours. -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED (see the row for the date of the walkthrough run) |
| Tier, batch | P0 / P0-B (Monk path: The Way of the Monk + Blue Valley) |
| Chat, date | Quest lane 2 (P0-B), 2026-10-05/06 |
| Static check | `tools/quest-audit`: 0 new problems (458 known, none about this quest); `tools/storage-check.php`: 0 missing |
| Walkthrough test | `deploy/tests/wotm_full.lua` (the whole quest, a monk and a knight), `wotm_map.lua` (the repaired ways, walked), `wotm_lines.lua` (every CipSoft line against its source), `n3_blue_valley.lua` (the Blue Valley NPCs' topics), `p4_wheel_shrines.lua` (the shrine script with a stand-in knight); in `deploy/tests/quest-regression.ps1` as `wotm` |
| Commit | see the register row |

## The Quest in Short

A pilgrimage to the ten shrines of the Merudri (the "Three-Fold Path"), each with a minimum level, in a fixed order,
from level 6 to 275, ending with a report to Enpa-Deia Pema in the Blue Valley. Every vocation may walk it: everyone gets
the experience (847,800 in all), the achievement Hope of the Merudri, the title Pensive Wanderer and 10 Wheel of Destiny
promotion points; monks also get the Enlightenment items, three spells and +5% basic-attack damage at five shrines (+25% in
all, doubled while Serene). A monk starts on Dawnport with Ambassador Manop (at least one of the four Dawnport shrines,
level 8, then he sends the monk to the Blue Valley); everyone else starts with Enpa-Deia Pema ("pilgrimage"). Premium.
The Quest Log counts the shrines as "x/11": the Dawnport shrines are the first step.

## Missions

One mission in the Quest Log, "The Three-Fold Path" (its storage `Missions.TreeFoldPath`):

| Value | Stage | Starts with | Done when |
|---|---|---|---|
| 1 | Dawnport (monks) | Ambassador Manop: hi, invitation, yes | a Dawnport shrine honoured, level 8, Manop: seeker, yes (sent to the Blue Valley) |
| 2 | On the path | Manop's send-off (monks), or Enpa-Deia Pema's "pilgrimage" / the first shrine (everyone) | the tenth shrine (Eternity) honoured |
| 3 | All eleven honoured | Eternity | the report to Enpa-Deia Pema ("pilgrimage"): the 10 Wheel of Destiny points |
| 4 | Done | the report | - |

The shrines (TibiaWiki spoiler, revision 1129708 of 2025-09-23; TibiaWiki BR, revid 424059; positions: the shrine objects
on our map, as Crystal Server's 15.11 map has them):

| # | Shrine | Level | Place (shrine object) | Monk | Everyone |
|---|---|---|---|---|---|
| 1 | Guidance | 6 | Thais Peninsula, 32454,32292,7 (beside the guarded crystal sphere to the Blue Valley) | Boots of Enlightenment | 300 XP |
| 2 | Tranquility | 20 | south of Thais, 32323,32380,6 (levitate or parcels) | Fists of Enlightenment | 2,500 XP |
| 3 | Respect | 30 | Tyrsung, 32410,31272,3 (levitate up the snow steps) | Mystic Repulse, +5% basic attack | 5,000 XP |
| 4 | Legacy | 40 | Elvenbane (Ab'Dendriel), 32610,31634,7 | Legs of Enlightenment, +5% | 10,000 XP |
| 5 | Empathy | 50 | Maze of the Lost Souls, 32532,31569,13 | Nunchaku of Enlightenment, +5% | 15,000 XP |
| 6 | Harmony | 70 | the Waterfall Quest's cave near Port Hope, 32966,32649,8 | Coned Hat of Enlightenment, +5% | 30,000 XP |
| 7 | Power | 100 | Pits of Inferno (lever 4), 32890,32352,15 | Sai of Enlightenment, +5% | 60,000 XP |
| 8 | Knowledge | 110 | Black Serpent Dungeon below the Corruption Hole (Zao), 33369,31155,8 | Forceful Uppercut | 75,000 XP |
| 9 | Serenity | 150 | the Barkless trial grounds (Ab'Dendriel), 32778,31525,9 | Robe of Enlightenment | 150,000 XP |
| 10 | Eternity | 275 | Kilmaresh Mountains, 33842,31622,3 (levitate) | Focus Harmony | 500,000 XP, Hope of the Merudri, Pensive Wanderer |

Monks get the experience too (TibiaWiki EN infobox: "It will also reward 847.8k Experience Points in total"; tibiopedia:
"300 experience and the boots" at the first). The four Dawnport shrines give 50 experience each, once (TibiaWiki BR).

## NPCs and Keywords

Lines copied by script from the sources in `deploy/n3/src/blue_valley/` (SOURCES.txt there); `wotm_lines.lua` checks
the quest's lines against those files, `n3_blue_valley.lua` the plain topics.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Ambassador Manop | 32057,31898,4 (Dawnport, upstairs in the outpost) | hi (not invited): "I welcome you, traveller of fate's unsearchable roads. ..."; invitation -> "Your path has led you to an ambassador of the Merudri. ... Shall I continue?"; yes -> "I am glad to make your acquaintance, seeker. ..." (BR revid 424059 and the "Ambassador Manop" page) | yes: QuestLine 1, mission 1 (monks) |
| | | hi (invited): "Welcome, fortunate seeker. Let me help you on your path to become a true warrior monk." (BR revid 424059) | |
| | | seeker -> "Like an orphan, fate has put your soul gently on the doorstep of a new world. You will view this reality with different eyes. ..." + 2 more (one list); yes -> "You are now a pilgrim on the Three-Fold Path. Welcome to the Blue Valley, seeker. ..." (BR revid 424059) | a Dawnport shrine honoured and level 8: the Dawnport items taken, the monk's first items (harmony amulet, jo staff, plain monk robe; leather legs and boots), town Thais, to the Blue Valley (33614,31494,7), mission 2, 1/11 |
| | | seeker below level 8 -> "Once you have reached level 8, talk to me again and we will see if you are ready to join us on our pilgrimage." (BR "Ambassador Manop") | |
| | | Merudri, monks, serenity, Blue Valley, pilgrimage, Three-Fold Path: as the BR page (unchanged) | |
| Enpa-Deia Pema | 33603,31468,7 | pilgrimage, not started -> "Every warrior monk is taking on the Three-Fold Path at least once. It is difficult and full of deprivation but has to be undergone. Everyone can visit the shrines to honour the legacy of the Merudri." (BR revid 424059) | starts the quest: QuestLine 1, mission 2, 1/11 |
| | | pilgrimage, on the path -> "You are an initiate of the Merudri, inducted and on the Three-Fold Path. You have visited the <first..tenth> of the shrines and embraced '<shrine>'. ..." + "The next step, embracing '<next>', <the way>." (BR revid 424059: the second, 'guidance' -> 'tranquillity' "will lead you to the south of Thais, away from the city."; tibiopedia: the first, 'darkness' -> 'guidance' "will lead you near the bustling city of Thais. Travel there by using one of the guardian statues dotting the valley, like the ones just over there.") | the ways to shrines 3-10 are ours (see Open Questions) |
| | | pilgrimage, all honoured or done -> a monk: "You are a monk of the Merudri, enlightened and beyond the Three-Fold Path. You have visited all of our ancestral shrines and embraced eternity. The Enpa will see you now."; anyone else: "You have honoured our legacy and the ways of our ancestors. On behalf of all Merudri I want to express my respect and thank you, venerable traveller." (BR revid 424059) | the report: ShrinesCount 11 (the engine's 10 Wheel of Destiny points), mission 4 |
| | | healing -> "You do not need any healing right now." (BR "Enpa-Deia Pema"); hurt: heals to 65 health and cures harmful conditions (TibiaWiki EN), her line ours | |
| | | equipment -> "Certainly." and her trade window (BR); Blue Valley, valley, name, job, Enpa-Deia, Enpa, Kan, Three-Fold Path, King, Queen: N3 (BR revid 435644) | |
| Enpa Rudra | 33604,31447,6 (the temple; monks only past the gate) | greeting, seek, Three-Fold Path ("... Enpa-Deia Pema will answer all your questions concerning our sacred pilgrimage."), King, Hierarchies, Legacy, Enpa-Deia, Sempi-Enpa, Yng, Dhar-Enpa: N3 (BR revid 424117) | no "pilgrimage" of his own |
| Bodh the Kan, Dajcho the Monk | 33573,31453,7; 33652,31454,7 | their topics: N3 (BR revids 433462, 433458) | |
| Dahr-Enpa Rahng | 33544,31447,5 | monks only: Blue Valley, pilgrimage, Merudri (BR revid 423731) | |
| Chesa / Saih the Guardian | 33606,31459,6; 33601,31459,6 | no transcript anywhere: left as they are | the gate to the temple: monks pass, others are sent back (our script; TibiaLatina: only monks have full access to the temple) |

## Quest Log

Real Tibia has an entry, "The Way of the Monk", one mission "The Three-Fold Path" with the counter "x/11" (TibiaWiki BR:
"Seu questlog deve constar (2/11)"); no source records CipSoft's texts. Ours (`TheWayOfTheMonk.logText`, to confirm):

| Mission | Value | Text |
|---|---|---|
| The Three-Fold Path | 1 | Ambassador Manop on Dawnport has told you about the Three-Fold Path of the Merudri. Honour at least one of the four Merudri shrines on Dawnport. Once you have reached level 8, return to Manop. / Shrines honoured on Dawnport: n/4 |
| | 2 | You are a pilgrim on the Three-Fold Path. Honour the eleven shrines of the Merudri, one after another; each asks for more experience than the one before. Enpa-Deia Pema in the Blue Valley can tell you where the next shrine lies. / Shrines honoured: x/11 |
| | 3 | You have honoured all eleven shrines of the Merudri. Return to Enpa-Deia Pema in the Blue Valley and tell her about your pilgrimage. / Shrines honoured: 11/11 |
| | 4 | You have walked the Three-Fold Path and honoured all eleven shrines of the Merudri. (completed) |

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The ten ancient shrines | 50242 (unlit), 50244 (lit, 30 s after a use); tops 50243/50245 on the floor above | the table above | position action (`scripts/quests/the_way_of_the_monk/shrines.lua`) | honour the shrine |
| The four Dawnport shrines | 50242/50244 | 32046,31861,5; 32082,31879,5; 32048,31888,6; 32067,31915,6 | position action (`shrines_dawnport.lua`) | "the shrine of Darkness", 50 XP once each |
| Guarded crystal sphere (Thais Peninsula) | 50227 | 32456,32290,7 | position action (`blue_valley_teleport.lua`) | to the Blue Valley (33614,31494,7) |
| Enchanted guarded crystal sphere (Adventurers' Guild, beside the Reward Shrine) | 50310 | 32203,32303,6 | placed at startup (`map_fixes.lua`; Crystal Server's 15.11 map, TibiaWiki BR) | to the Blue Valley |
| Guarded crystal spheres (Blue Valley) | 49948 | 33601,31468,7; 33605,31468,7 (and 33615,31491,7 on our map) | position actions | back to where the pilgrim came from (Thais Peninsula or the Adventurers' Guild; TibiaWiki BR) |
| Respect's climb | wall pieces 6720/6723/6724 removed at startup | 11 squares at 32412-32414, 31276-31280, floors 6-4 | `map_fixes.lua` | CipSoft's 15.11 minimap shows walkable snow on all eleven (Canary #4057) |
| Eternity's ledge | wall pieces 6719, 6723 removed at startup | 33843,31623,4 and 33843,31624,4 | `map_fixes.lua` | the levitate square and the way to it (CipSoft's minimap: snow); from 33843,31623,4 a levitate **west** lands on 33842,31623,3, below the shrine (33843,31622,3 has no ground; `wotm_map` walks it) |
| Serenity's door | locked key door 5124 -> quest door 5131/5132, action id 45676 | 32767,31525,9 | `map_fixes.lua` | opens after the Barkless purification (D-WM2) |
| The waterfall to Harmony | aid 50022 step-ins, "stairs" 469 under the falls | 32966,32626,5 -> 32968,32626,5; 32968,32630,5-7; 32968,32629,7 -> 32968,32631,8 | `scripts/quests/waterfall/movements_waterfall.lua` | unchanged; reachability proven with them |

Item names (items.xml had none: "You see an item of type 50244."): ancient shrine (50242-50245), guarded crystal sphere
(49948, 50227) and enchanted guarded crystal sphere (50310), with TibiaWiki EN's look texts for the spheres.

## Creatures and Bosses

None in the quest; the routes cross hunting grounds (Tyrsung's frost giants, the Maze of the Lost Souls, the Pits of
Inferno, the Barkless trial grounds, the Kilmaresh Mountains). No spawns in the Blue Valley or by Manop.

## Rewards

- Each shrine once, in order, at its level: the experience in the table (all vocations); a monk's item or spell; the
  basic-attack bonus at Respect, Legacy, Empathy, Harmony and Power (the key `monk-basic-atk-bonus`, combat.cpp:
  +5% each, +10% when Serene). Message: "You honour the ways of the Merudri at the shrine of <Name>."
- Eternity: the achievement Hope of the Merudri (id 559, grade 1, 2 points) and the permanent title Pensive Wanderer
  ("You have honoured the Merudri by visiting all of their shrines and completing the ancient Three-Fold Path.",
  TibiaWiki "Cyclopedia" oldid 1120647; our engine's title 95, engine chat J's j03).
- The report to Enpa-Deia Pema: 10 Wheel of Destiny promotion points, every vocation (tibiopedia, 2025-04-09: "after the
  final report to the NPC you get 10 promotion points"; the engine's c09).
- Monks leaving Dawnport: harmony amulet, jo staff, plain monk robe (TibiaWiki BR), with leather legs and boots.

## Gates and Timers

Premium. Levels per shrine (6-275); the order is strict. Tyrsung needs the Ice Islands Quest's "Nibelor 2" started;
Power the Pits of Inferno's lever room (the four vocations or the shortcut); Knowledge eight Tomes of Knowledge handed in
(Corruption Hole); Serenity the Barkless purification (Cults of Tibia); levitate (or parcels), rope, shovel and machete on
the way. Monks: one Dawnport shrine and level 8 before Manop sends them. No timers.

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Way of the Monk Quest/Spoiler" | rev 1129708, 2025-09-23 (the last before 14 Oct 2025); the current one (1203780, 2026-08-28) shows the post-15.11 changes | shrines, levels, places, rewards, the report |
| TibiaWiki "The Way of the Monk Quest" | rev 1101871, 2025-05-05 | infobox: rewards for all, 847.8k XP |
| TibiaWiki BR "The Way of the Monk Quest" | revid 424059, 2025-04-13 | the Dawnport start, Manop's and Pema's quest lines, the x/11 counter, routes, Eternity on floor 3 |
| TibiaWiki BR NPC pages | Pema 435644, Rudra 424117, Bodh 433462, Dajcho 433458, Dahr-Enpa Rahng 423731, Manop 423708 | the NPC topics (N3) |
| tibiopedia.pl "The Way of the Monk Quest" | read 2026-10-05 | Pema's first-step line, the report gives the points |
| TibiaLatina "The Way of the Monk Quest" | rev 55546, 2025-04-24 | routes; only monks enter the temple |
| tibiaduality.com "Tutorial Monk: Dawnport" | 2025-02-25 (test server) | "You honour the ways of the Merudri at the shrine of Darkness." (screenshots) |
| TibiaWiki "Cyclopedia" | oldid 1120647, 2025-08-10 | the title Pensive Wanderer |
| TibiaWiki "Hope of the Merudri", BR "(Achievement)" | 2025-04-11 / 2025-04-08 | id 559, grade 1, 2 points |
| TibiaWiki "Guarded Crystal Sphere", "Enchanted Guarded Crystal Sphere" | revs 1098676 / 1098675, 2025-04-11 | names, look texts |
| TibiaWiki BR "Guarded Crystal Sphere", "Enhanced Guarded Crystal Sphere", "Ancient Shrine" | 2025-04-08 | the way back, the Adventurers' Guild sphere at 32203,32303,6, the shrine's name |
| TibiaWiki "Cults of Tibia Quest/Spoiler" | rev 1096994, 2025-03-31 | the Barkless purification and its sealed doors |
| CipSoft's minimap in our 15.11 client (`client/assets/minimap-*`) | 15.11 | the Respect and Eternity squares are walkable snow (colour 215; the wall pieces are 86) |
| Crystal Server 4.1.7 (GPL-2.0) map and items.xml | `reference/crystalserver` (SOURCES.txt) | shrines unlit until used, the sphere at the Adventurers' Guild, object names; its map still has 6 of Respect's 11 wall pieces and a plain door at Serenity |
| Canary issue #4057, PR #4063 | 2026-08 | the three cut-off shrines; Manop's counter key |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Every monk got the basic-attack bonus of ten shrines at login (+50%, +100% Serene), the shrines adding up to +75% | `data/scripts/creaturescripts/player/login.lua` (stock Canary, PR #3794) | fixed (D-WM1): the bonus is the attack shrines honoured, set at login and at each shrine |
| Respect (Tyrsung) unreachable: 11 mountain wall pieces on the snow steps | the main map | fixed: removed at startup (`map_fixes.lua`) |
| Eternity's CipSoft way blocked: 2 wall pieces (our map also has a way in from the east) | the main map | fixed: removed at startup |
| Serenity unreachable: a locked key door no key opens | the main map | fixed (D-WM2): the Barkless quest door, open after the purification |
| The Adventurers' Guild sphere to the Blue Valley missing | the main map | fixed: placed at startup |
| The ten mainland shrines lit on the map; after a first use the script left them unlit for good | the main map, `shrines.lua` | fixed: unlit at startup, lit 30 s after each use |
| The 10 Wheel of Destiny points came at the tenth shrine | `shrines.lua` (ShrinesCount 11 at once) | fixed (D-WM3): the tenth leaves 10, Pema's report sets 11 |
| No achievement and no title at Eternity | `shrines.lua` | fixed: Hope of the Merudri and title 95 (engine j03) |
| Monks got no experience at Guidance | `shrines.lua` | fixed: 300 for everyone |
| Pema's progress line named the wrong shrines and always pointed south of Thais | `npc/enpa-deia_pema.lua` | fixed: CipSoft's lines, the shrine embraced and the next one's way |
| Pema never healed, had no topics but two, "equipment" did nothing | `npc/enpa-deia_pema.lua` | fixed: healing (65, conditions), N3 topics, the trade window |
| Rudra's "sempi-enpa" and "dhar-enpa" texts invented, "valley" answered "BLUE VALLEY", a copy of Pema's pilgrimage | `npc/enpa_rudra.lua` | fixed: CipSoft's lines (N3), the placeholder and the copy removed |
| Dahr-Enpa Rahng's "blue valley" gave Bodh's line, to anyone | `npc/dahr-enpa_rahng.lua` | fixed |
| Manop: one greeting for all; his "seeker" sent three lines that cancelled each other (only the last arrived) | `npc/ambassador_manop.lua` | fixed: the seeker's greeting; the three lines as one list |
| Manop's send-off lost a first item whose slot was still taken (`if not ret` on addItemEx, which answers a number: the backpack fallback never ran) | `npc/ambassador_manop.lua` (`addMainItems`) | fixed: into the backpack, or at the player's feet without room |
| Manop's level gate held only for an invited seeker: a monk who skipped "invitation" could leave Dawnport at level 2 (the adversarial review before the commit) | `npc/ambassador_manop.lua` | fixed: level 8, then a Dawnport shrine, for every seeker |
| Manop's invitation set the four Dawnport shrines back to 0: a shrine honoured before it gave its 50 experience again (the review) | `npc/ambassador_manop.lua` | fixed: the shrines are left as they are |
| A "yes" to Manop with nothing to do (an invitation already taken, not a monk) left his talk on the question: "seeker" went unanswered until a new greeting (the review) | `npc/ambassador_manop.lua` | fixed: any "yes" or "no" answers the question |
| Pilgrims who finished under the old script (ShrinesCount 11 at the tenth shrine) never got the achievement or the title; a title given by an exe without j03 was lost for good (the review) | `lib/quests/the_way_of_the_monk.lua` (`onLogin`) | fixed: the login gives both to a pilgrim past the tenth shrine (nothing when held) |
| The quest's 11 and config.lua's `monkQuestTotalShrines` (what the engine reads) could differ unnoticed (the review) | `scripts/quests/the_way_of_the_monk/map_fixes.lua` | an error line at startup when they differ |
| Bodh, Dajcho: topics missing | NPC files | added (N3) |
| A refused shrine also said "You cannot use this object." | `shrines.lua` (returned false) | fixed |
| The spheres and shrines had no names | `data/items/items.xml` | fixed |
| Hope of the Merudri worth 3 points | `data/scripts/lib/register_achievements.lua` | fixed: 2 |
| The Quest Log texts had typos ("Tree-Fold", "Enpa-Dela") and no report step | catalog 051 | rewritten (ours) |

## Open Questions

- **Ours, to confirm** (no source has them; CipSoft's voice): Pema's way to shrines 3-10 (Respect "far to the north,
  onto the icy island of Tyrsung", Legacy "to the elves of Ab'Dendriel, near the castle of Elvenbane", Empathy "deep below
  the land north of Carlin, into the Maze of the Lost Souls", Harmony "into the jungle near Port Hope, behind a great
  waterfall", Power "down into the fiery Pits of Inferno", Knowledge "to Zao, deep below the Corruption Hole", Serenity
  "beneath Ab'Dendriel, into the trial grounds of the Barkless", Eternity "to the mountains of Kilmaresh, up to their very
  peak"); her healing line "You are hurt, friend. Let me heal your wounds."; her answer to a pilgrim who did not come from
  Dawnport asking again (her welcome, then the way to Guidance); the four Quest Log texts.
- **Serenity's door** (D-WM2): TibiaWiki says the purification opens it; Canary's issue and Crystal's map have a plain
  door. We follow TibiaWiki.
- **Unverified, kept as they were**: Manop's "If you want to join our pilgrimage ... visit at least one of our shrines"
  (level 8 without a shrine), the shrines' refusal line, Rudra's name and job, the guardians' lines, Dahr-Enpa Rahng's
  answer to others ("<The metaphysical essence of the Dhar-Enpa does not react.>"), the temple gate sending non-monks back,
  the monks' town (Thais).
- **Dajcho's farewell**: TibiaWiki BR writes "Save passage, friend!" (a typo of CipSoft's or of the transcriber?); ours
  stays "Safe passage, friend!".
- **The Blue Valley map** (G-mapspace's "67%, floor 6 missing"): floor 7 matches CipSoft's minimap square for square;
  what we lack on floors 6 and 5 is the outer mountain ring (unwalkable rock), a grass ledge of about 45 squares at
  33627-33637, 31413-31420, 6, and two stair spots that stand one or two squares off CipSoft's (33575,31425 - 33580,31430
  on 6; 33565-33568, 31413-31421 on 5). Nothing a pilgrim needs: a finding for a map chat (LAUNCH-PLAN).
- **257 Blue Valley objects without a name** in items.xml (15.00 grounds, walls, decoration; Crystal's items.xml names 189):
  a finding for an items chat (LAUNCH-PLAN).
