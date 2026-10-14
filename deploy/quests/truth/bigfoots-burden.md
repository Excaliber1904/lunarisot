# Bigfoot's Burden Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED (2026-10-14) |
| Tier, batch | P0 / P0-H1 |
| Chat, date | quest lane 1, 2026-10-14 |
| Static check | `tools/quest-audit`: 0 new problems before the batch; this quest's known lines: the Quest Log gaps 7/12/20/23 (gone: the batch gave the completed missions their texts), aid 35443 on three crystal squares around the warzone 3 teleporter (decoration beside a scripted teleporter: kept) |
| Walkthrough test | `deploy/tests/bb1_recruitment.lua` (the recruitment), `bb2_tasks.lua` (tasks, ranks, Gnomally), `bb3_warzones.lua` (Gnomission and warzones 1-3), `n3_bigfoots_burden.lua` (the gnomes' topics), regression row `bb` |
| Commit | 0172bbb7 (the quest), 50e13910 (the test harness it needed) |

## The Quest in Short

Xelvar in Kazordoon sends adventurers of level 80 or more to the gnomes and gives them four teleport crystals for the
Gnomish Crystal Teleport System (GCTS). In Gnomegate, Gnomerik's recruitment office runs a five-part recruitment
(aptitude test, g-ray, ear examination, shooting, endurance, soul melody); then the recruit earns renown with daily
tasks (Commander Stone; Gnomeral in Gnomebase Alpha from rank II) and minor tokens (Gnomally), rising through four ranks
(30/120/480/1440). Rank IV opens Gnomission's three warzones with their bosses Deathstrike, Gnomevil and Abyssador,
reward chests, the war hero trades for free entry, and Some Golden Fruits after all three. Level 80 required, 120
recommended; rank II content needs a Premium Account (our `freePremium` makes every account premium).

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | Looking for Gnomerik | Xelvar: adventures, recruiting, partners, gnomes, help, join (level 80+): four teleport crystals | greeting Gnomerik |
| 2 | Recruitment: A Test in Gnomology | Gnomerik: recruitment, yes, test | 16 questions (A C B D D D B D A A C C D A A D), "test" before each; result 100+ of 112; a fail needs a fresh mushroom beer (Gnominus, 10 gp, stale after 20 s) to retry |
| 3 | Medical Examination | Gnomespector: recruit | walking through the g-ray apparatus south of him (a moment as a skeleton) |
| 4 | Ear Examination | walking up to Doctor Gnomedix's platform | eight server messages, a Strange Slime appears; "Your questlog has been updated." |
| 5 | Shooting | Gnomaticus: shooting | five target dummies in a row from a cannon platform (an innocent target resets); "You have hit enough targets. Report back!"; report |
| 6 | Endurance Test | Gnomewart: endurance | the hallway: tiles push back 20 times ("<gasp>" at the 10th), slow tiles at the very end, the teleporter; endurance again |
| 7 | Soul Melody | Gnomelvis: musical | 4 large crystals (blue N, red E, green S, cyan W), a 7-note personal melody, a red note restarts; musical again: achievement Becoming a Bigfoot, the map marked at Commander Stone |
| 8 | Tasks and ranks | Commander Stone: mission (all ranks: keeper, spark; rank I+: extermination, digging); Gnomeral (rank II+: matchmaker, repair; rank III+: spore, grindstone) | each task repeatable 20 h after its last report ("You can undertake each mission, but you can turn in a specific mission only once every 20 hours."); ranks given automatically with their achievements |
| 9 | The warzones | Gnomission: warzones, mission (rank IV) | warzone 1, then 2, then 3 (each needs the one before beaten); each entry needs a red teleport crystal (Gnomally, 10 minor tokens) unless the boss's spoil was traded; the boss room once every 20 hours |

The tasks (TibiaWiki spoiler, rank table and task table):

| Task | NPC, word | Rank | Item | Goal | Reward |
|---|---|---|---|---|---|
| Crystal Keeper | Commander Stone, keeper | 0+ | gnomish repair crystal 15703 | repair 5 damaged crystals in the Crystal Grounds | 5 renown, 1 minor token, supply package, achievement Crystal Keeper |
| Raiders of the Lost Spark | Commander Stone, spark | 0+ | gnomish extraction crystal 15696 | 7 crystal crusher corpses | 5, 1, package, Call Me Sparky |
| Exterminators | Commander Stone, extermination | I (30) | none | 10 wigglers | 5, 1, package, One Foot Vs. Many |
| Mushroom Digger | Commander Stone, digging | I | little pig 15828 (1 hour) | feed it 3 truffles a mushroom sniffer digs up; return the pig | 5, 1, package, The Picky Pig |
| The Tinker's Bell | Gnomeral, repair | II (120) | bell 15832 | 4 damaged crystal golems | 5, 2, package, Substitute Tinker |
| Matchmaker | Gnomeral, matchmaker | II | gnomish crystal package 15802 -> one of 7 lonely crystals (15801, 15803-15808) | use it on its own red large crystal (15809-15815; each lonely crystal has one fixed partner) | 10, 2, package, Crystals in Love |
| Spore Gathering | Gnomeral, spore | III (480) | gnomish spore gatherer 15817 | red, green, blue, yellow spores in that order from puffballs (wrong colour ruins it; a puffball rests 2 minutes); "The game only cares that you have the complete spore package" | 10, 2, package, Spore Hunter |
| Grindstone Hunt | Gnomeral, grindstone | III | none | a whetstone (15826, "crumbles within one hour") from the strange stones in the Hot Spot | 10, 2, package, Grinding Again; late (over one hour): 5 renown and no package |

Ranks: I 30 (Gnome Little Helper), II 120 (Gnome Friend; Gnomebase Alpha), III 480 (Gnomelike), IV 1440 (Honorary
Gnome; the warzones). Gnomally trades minor tokens for renown, 5 each ("relations").

## NPCs and Keywords

| NPC | Position (ours; TibiaWiki) | Keywords (source) | Conditions / effects |
|---|---|---|---|
| Xelvar | 32621,31860,11; 32622,31861,11 | adventures/job, recruiting, partners, gnomes, existence, help, join, lost, slavers, no, old, bigfoot, alliance, spike, partner, trade, bye (CipSoft's transcript `Xelvar.txt`; TibiaWiki "Xelvar/Transcripts" for the highlights and the level line) | join: level 80+, four teleport crystals once; below 80: "Sorry you are too inexperienced ..."; after joining: "I already gave you instructions ..." |
| Gnomerik | 32775,31745,10; 32776,31746,10 | recruitment, yes, test, A-D, result (spoiler) | the test, the score, the beer |
| Gnominus | 32804,31758,10; 32803,31759,10 | tavern, beer, yes (spoiler) | 10 gp, fresh mushroom beer 15794 |
| Gnomespector | 32766,31755,10; 32764,31754,10 | recruit, apparatus (spoiler) | |
| Doctor Gnomedix | 32768,31771,10; 32766,31770,10 | greeting "Stand still on the examination platform |PLAYERNAME|." (spoiler) | the platform's eight messages (spoiler, server log) |
| Gnomaticus | 32764,31789,10; 32766,31790,10 | shooting, report (spoiler) | |
| Gnomewart | 32759,31807,10; 32757,31809,10 | endurance (spoiler) | |
| Gnomelvis | 32774,31808,10; 32774,31805,10 | looking, musical (spoiler) | |
| Gnomally | 32795,31746,10; 32794,31746,10 | equipment, minor, major, items, relations, statues (TibiaWiki BR "Bigfoot's Burden Quest" and "Gnomally") | tokens for items and renown; reassembles boss statues |
| Commander Stone | 32805,31798,10; 32804,31797,10 | mission, keeper, spark, extermination, digging, report (spoiler) | |
| Gnomeral | 32963,31875,9; 32964,31878,9 | mission, matchmaker, repair, spore, grindstone, report (spoiler) | |
| Gnomission | 33007,31891,9; 33007,31892,9 | warzones, mission, job, heroes/hero, snippet, hat, lash, gnomes, crystals, mushrooms (spoiler; TibiaWiki BR "Gnomission") | rank IV; trades with 20 warzone boss kills |

## Quest Log

Real Tibia has the entry "Bigfoot's Burden" (TibiaWiki "Quest Log"), never shown as completed. No source on hand
records CipSoft's mission texts (TibiaWiki EN and BR spoilers have none; the research of 2026-10-14 found none either);
our catalog's texts are OTServBR's (source unknown, kept). The texts this batch adds are ours, for the owner to confirm:

| Mission | Value | Our text |
|---|---|---|
| Recruitment: A Test in Gnomology | 7 (done) | You have passed the gnomish psychology test. |
| Recruitment: Ear Examination | 12 (done) | You passed the ear examination. Well, at least most of you did. |
| Recruitment: Endurance Test | 20 (done) | You passed the endurance test. |
| Recruitment: Soul Melody | 23 (done) | You found your very own soul melody and are now a true recruit of the Bigfoot company. |
| Daily Major: Matchmaker | 1 (found) | The crystals seem to have fallen in love. Report back to Gnomeral. (was "You have finished this quest for now.") |
| Daily Major Advanced: Yet Another Grinding | 0 / 1 | Gather a grindstone from the lava area and report back. / You found a whetstone. Report back to Gnomeral before it crumbles within the hour. (one text "... en report back." with an end value nothing set) |

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| GCTS city teleporters | 15320 | Kazordoon 32628,31863,11 and five cities | by square (`movements_gnomebase_teleport.lua`) | to the GCTS, one teleport crystal each way |
| g-ray apparatus | floor | 32764-32767,31758-31763,10 | by square | the skeleton look; QuestLine 10 at the end line |
| ear platform | floor | 32767,31771,10 | by square | eight messages 4 s apart, the Strange Slime |
| cannons | 15709 | platforms 32751/32753/32755,31789,10 | item id | targets 15710 (dummy) / 15711 (innocent) 5 north |
| endurance hallway | push 7816, finish 7817, entrance 7818 | x 32748-32752, y 31774-31794, z 11 (105 squares); finish 32750,31775,11 | aid | |
| harmonic crystals | 15713-15716 | 32776,31804 / 32781,31807 / 32777,31812 / 32771,31810, z 10 | by square (blocking objects) | the melody |
| damaged crystals | 15796, 15712 | the Crystal Grounds (34) | item id | the repair crystal |
| red large crystals | 15809-15815 | 33002,31823,13; 33035,31837,13; 33040,31858,13; 32994,31786,13; 32992,31800,14; 32986,31841,14; 32989,31854,14 | item id | the lonely crystals' partners |
| warzone teleporters | 15320 | 33013,31880,9 / 33019,31886,9 / 33022,31902,9 | by square | warzones 1/2/3 |
| warzone 1 statue | | 33101,31908,10 | uid 3143 | the fungus raid; teleport 45700 3 squares east |
| warzone 2 wall | 16169-16171 | 33098,31976-31979,11 | | three parasite kills break it |
| warzone 3 mound | 16173 | 33075,31878,12 | item id | Versperoth |
| reward chests | | 33016,31872,9 / 33024,31884,9 / 33028,31900,9 | | after each boss |
| golden fruits | 3020 | chest 32822,31744,10 behind the door 32822,31745,10 | uid 3147, door DoorGoldenFruits | after all three warzones |

## Creatures and Bosses

Wyverns, earth elementals, crystal crushers, wigglers, mushroom sniffers, damaged and enraged crystal golems, vulcongras,
massive fire elementals; warzone 1 humongous and hideous fungi (the raid: 10 waves every 20 s, the teleporter open
about a minute, the boss after), warzone 2 lava golems, magma crawlers, weepers, infected weepers and their parasites,
warzone 3 orewalkers, cliff striders, ironblights, Versperoth (20 s up, 10 s down, minions); bosses Deathstrike, Gnomevil,
Abyssador (30 minutes; the boss room once every 20 hours, "even if your team fails").

## Rewards

Access to the GCTS, Gnomegate, Gnomebase Alpha and their hunts and the warzones; 24 achievements; minor and major
tokens; supply packages; reward chests (5 of 9 items, at most one statue piece, a Miniature House rarely); Gnomish War
Hero (free entry per warzone for its boss's spoil; Gnomish Art Of War for all three); Dungeon Cleaner and Some Golden
Fruits after all three warzones; Gnomally reassembles the bosses' statues from their three pieces.

## Gates and Timers

Level 80 (Xelvar's join); recruitment before any task; ranks by renown; the tasks 20 h after their last report; rank II
premium; rank IV for the warzones; warzone 2 after 1, 3 after 2; the boss rooms 20 h.

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Bigfoot's Burden Quest/Spoiler" | rev 1131838, 2025-10-06 | everything above; the transcripts |
| TibiaWiki "Xelvar/Transcripts" | rev 446378, 2012-07-01 | Xelvar's highlights, the level 80 line |
| CipSoft's transcript `Xelvar.txt` (s2ward) | fetched 2026-10-14 | Xelvar's every topic |
| TibiaWiki BR "Bigfoot's Burden Quest", "Gnomally", "Gnomission" | revs 416182, 385661, 393426 | Gnomally's statues and mission crystal lines, Gnomission's topics |
| TibiaWiki NPC, item and achievement pages (Gnomerik ... Gnomission, Teleport Crystal, Red Teleport Crystal, Little Pig, Whetstone, Lonely Crystal, Some Golden Fruits, Warzone 1-3, Becoming a Bigfoot, Dungeon Cleaner, Quest Log) | as current on 2026-10-14 (all before 15.11's cut-off unless noted) | positions, ids, prices, flavour texts |

The sources are kept byte-exact in `deploy/n3/src/gnomes/` (SOURCES.txt has their hashes).

## Our Code Compared

Five read-only reviews (recruitment, tasks and ranks, warzones 1-3; 2026-10-14), each finding checked in the code
before it was listed. "Done" is filled in by the commit that settles it.

| Difference | Where | Done |
|---|---|---|
| Gnomerik never answers his highlighted "recruitment" (our NPC matching is whole-word; his code waited for "recruit"): the quest stopped at QuestLine 3 | `npc/gnomerik.lua` | fixed (P0-H1), `bb1_recruitment` |
| The test's "{results}" never matched his "result"; CipSoft's line says "{result}" | `npc/gnomerik.lua` | fixed (P0-H1), `bb1_recruitment` |
| Gnominus held a copy of Gnomespector's lines: "recruitment", "apparatus" set QuestLine 4, a dead end | `npc/gnominus.lua` | fixed (P0-H1), `bb1_recruitment` |
| Xelvar: no level 80 check; "adventures" made the player join; his topics answered only right after joining; ten CipSoft topics missing; his replies after joining invented | `npc/xelvar.lua` | fixed (P0-H1), `bb1_recruitment`, `n3_bigfoots_burden` |
| The endurance hallway pushed back at random (60% a step), "<gasp>" at random; no slow tiles | `movements_task_endurance.lua` | fixed (P0-H1): exactly 20 push-backs a run, "<gasp>" at the 10th; the slow end squares are the map's own floor (16174, ground speed 850), the scripted paralyze is gone; `bb1_recruitment` |
| "You have hit enough targets. Report back!" only on a sixth cannon use; Gnomaticus' report made the counter 6 ("6 / 5" in the log) | `actions_shooting.lua`, `npc/gnomaticus.lua` | fixed (P0-H1), `bb1_recruitment` |
| Gnomelvis says he marked the map and does not; sets renown without a value | `npc/gnomelvis.lua` | fixed (P0-H1), `bb1_recruitment` |
| Doctor Gnomedix greets with the default line | `npc/doctor_gnomedix.lua` | fixed (P0-H1), `bb1_recruitment`, `n3_roshamuul_gnomegate_percht` |
| The completed recruitment missions keep their last step's text ("You should talk to Gnomelvis about it!") | `catalog/005_bigfoot_s_burden.lua` | fixed (P0-H1; the texts are ours, listed above), `bb1_recruitment` |
| Commander Stone refused crystal keeper and spark from rank I (an open one could never be turned in) | `npc/commander_stone.lua` | fixed (P0-H1), `bb2_tasks` |
| Tasks could be taken before the recruitment; the first rank-up then overwrote the recruitment step for good; the first report gave 4 renown (from -1) | `npc/commander_stone.lua`, `npc/gnomeral.lua`, `lib/functions/players.lua` | fixed (P0-H1), `bb2_tasks` |
| The 20-hour wait blocked taking a task, not turning it in | both task NPCs | fixed (P0-H1), `bb2_tasks` |
| Spore Gathering paid for four red spores on four gatherers (a per-player counter); bulk filling impossible; any target "ruined" the collection | `actions_spores.lua`, `npc/gnomeral.lua` | fixed (P0-H1): the gatherer holds its own stage, a target that is no spores is ignored; `bb2_tasks` |
| Matchmaker: always lonely crystal 15801, a random partner per player, the crystal destroyed; a range check that never held | `actions_package.lua`, `actions_matchmaker.lua`, `npc/gnomeral.lua` | fixed (P0-H1): seven lonely crystals with fixed partners, the crystal kept; `bb2_tasks` |
| Grindstone: no one-hour rule; Mushroom Digger: the pig not needed at the report; neither item ever decays (given by `addItem`) | `actions_stone.lua`, both task NPCs | fixed (P0-H1): both decay from the hand-out, the fed pig is handed in, a late whetstone pays 5 renown and no package; `bb2_tasks` |
| The bell errs on a use without a target | `actions_repair.lua` | fixed (P0-H1), `bb2_tasks` |
| Gnomally: two lines said at once (the first lost), the renown number in braces, "no" unanswered, no statues | `npc/gnomally.lua` | fixed (P0-H1): her lines as CipSoft's, the statues from their three pieces; `bb2_tasks` |
| Warzones 2 and 3 open without beating 1 and 2 | `movements_warzone_teleport.lua` | fixed (P0-H1), `bb3_warzones` |
| A failed Versperoth fight locks warzone 3 for everyone until a restart | `movements_versperoth_spawn.lua` | fixed (P0-H1): the fight ends when nobody is in his room at a turn, or after 30 minutes (ours), and the mound comes back; `bb3_warzones` |
| Parasites killed in the minute after the wall breaks start a second Gnomevil | `creaturescripts_parasite.lua` | fixed (P0-H1), `bb3_warzones` |
| The 20-hour boss rule only after a kill (real: entering the room) | warzone boss rooms | fixed (P0-H1), `bb3_warzones` |
| The warzone 2 wall never regrows; the reward chests always give the same five items; statues cannot be assembled; Dungeon Cleaner and Gnomish Art Of War never given; "hero" not understood; 21 boss kills for the trade | warzone files, `npc/gnomission.lua`, `npc/gnomally.lua` | fixed (P0-H1): the wall regrows a stage at a time (every 2 minutes, ours); the chest gives five of its nine items with at most one statue piece; Gnomally assembles statues; both achievements; "hero"; kills from 0; `bb2_tasks`, `bb3_warzones` |
| Versperoth (a reward boss) removed at every "down" phase: stale entries pile up in the reward chest's boss list | `movements_versperoth_spawn.lua` | fixed (P0-H1): his participants pass to his next appearance; `bb3_warzones` |
| Gnomission: OTServBR's older lines ("The masters is well protected", "best the first"), the war hero refusals naming the wrong warzone | `npc/gnomission.lua` | fixed (P0-H1): CipSoft's lines (s2ward), the refusals fixed; `bb3_warzones`, `n3_bigfoots_burden` |
| Lows: texts and highlights (lists in the reviews' notes), small Lua slips | various | the texts are CipSoft's now (BigfootsBurdenLines, built by `deploy/n3/p0h1_build.php`); the slips fixed where the files were touched (an undefined `item` in the parasite script, a global `blood` in Versperoth's kill); the rest are recorded in the tracker's P0-H1 findings |

## Open Questions

The research for the batch's open points (CipSoft's Quest Log texts, missing NPC lines, mechanics details) runs on
2026-10-14; its answers go here and into the code. Lines no source has are written in CipSoft's voice, marked ours and
listed for the owner.
