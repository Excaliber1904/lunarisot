# In Service of Yalahar Quest: Truth Sheet

<!-- P0-E (known-bug sweep), 2026-10-05; P0-E2 (P0-E's open findings, Part A6), the same day. Template: TEMPLATE.md. -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-E |
| Chat, date | P0-E known-bug sweep chat, 2026-10-05 |
| Static check | `tools/quest-audit`: 0 new problems (the one new problem of that run is the C2 chat's new Hall of Phases map, not this quest) |
| Walkthrough test | `deploy/tests/isoy_palimuth.lua` (173 checks) and `deploy/tests/isoy_azerus.lua` (165 checks), both sides end to end, all pass on server 2 with Bot Tester 1 unchanged after (bot_snapshot.php; only the engine's login title stamps differ, LAUNCH-PLAN finding); with `p0e3_yalahar_room` (18) and `p0e3_yalahar_use` in `deploy/tests/quest-regression.ps1` as `isoy` |
| Commit | 4e702ec2 (the treasure room), 46a02ac7 (the walkthrough and fixes), then the NPCs' plain topics (QUEST-REGISTER row); P0-E2: the In Service of Yalahar commit (Mr. West's rule and topics, the reward on both sides from Palimuth, Tirak; `p0e2_isoy` 45 checks, `n3_in_service_of_yalahar` 114) |

## The Quest in Short

Premium. Wyrdin in Edron sends the player to Yalahar to fetch Timothy's research notes; in Yalahar, Palimuth (an
Augur at the city centre's entrance) gives two small missions, then hands the player on to Azerus (the NPC
"Yalahari"). From mission 3 on, every mission can be done Palimuth's way (good) or Azerus' way (bad); mission 9 is the
decision, mission 10 the final battle against Azerus in the inner sanctum (a team of level 100+ is advised). The
reward: the Yalaharian outfit, one chest of the treasure room (armor, leg piece, mask or footwraps), an achievement
for the way taken, and later the side's addon for a vampiric crest (Blood Brothers). Level 80 recommended (TibiaWiki).

## Missions

The questline storage (`Questline`) counts every step; each mission has its own Quest Log storage.

| # | Mission | Starts with | Done when |
|---|---|---|---|
| - | The Way to Yalahar | Wyrdin "mission" | Timothy's notes (9171) brought to Wyrdin: 500 gold |
| 1 | Something Rotten | Palimuth "mission", "yes", "mission" | a crowbar used on the four sewer controls (uids 3071-3074), then Palimuth "mission", "yes" |
| 2 | Watching the Watchmen | Palimuth "mission", "yes" | the seven gate guards' reports, **in any order**, then Palimuth "mission", "yes" |
| 3 | Death to the Deathbringer | Palimuth "mission" (his notes), Azerus "mission" (his manifesto), Azerus "mission" twice, Palimuth "mission" | the diseased trio killed and the formulas taken from their box: burnt in an oven + "no" to Azerus (good) or "yes" to Azerus (bad) |
| 4 | Good to be Kingpin | Azerus "mission", Palimuth "mission" | Mr. West reached without killing any of his men (good: Palimuth "mission"; the sewer door is the quiet way) or after killing at least one (bad: Azerus "mission"; his men line the way to the front door) |
| 5 | Food or Fight | Azerus "mission", Palimuth "mission" | Tamerin's two favours (an animal cure from Siflind, Morik the Gladiator's helmet), then "cattle" (good: Palimuth) or "warbeasts" (bad: Azerus) |
| 6 | Frightening Fuel | Azerus "mission" (a ghost charm), Palimuth "mission" | the charm on the strange carving, charged with ghost residues, handed to Palimuth (good) or Azerus (bad) |
| 7 | A Fishy Mission | Azerus "mission", Palimuth "mission" | Maritima asked about the quara (good: Palimuth) or Inky, Splasher and Sharptooth killed (bad: Azerus) |
| 8 | Dangerous Machinations | Azerus "mission", Palimuth "mission" | the food matrix crystal (good) or the weapon matrix crystal (bad) used on the factory's machine |
| 9 | Decision | Azerus "mission" after mission 8 | "yes" to Palimuth's or Azerus' "So do you want to side with me?" |
| 10 | The Final Battle | the chosen side's "mission" | Azerus killed, his forcefield taken, the final square reached; the reward from Palimuth on both sides (the Yalahari is then Tirak, Azerus' replacement) |

## NPCs and Keywords

The quest lines are CipSoft's, copied from TibiaWiki's spoiler transcripts and s2ward (sources below); the walkthrough
tests check every answer the player gets. The decisive conditions:

| NPC | Position (ours) | Keywords | Conditions / effects |
|---|---|---|---|
| Wyrdin | 33266,31835,6 (Edron) | mission, yes | Explorer Society joined; 500 gold for the notes |
| Timothy | 32787,31226,7 | research notes, yes | the notes with his first words (TheWayToYalahar 2) |
| Palimuth | 32801,31223,7 | job, mission, yes, addon | missions 1-2, his opinion on 3-8, decision, mission 10 and the reward; the crest for the addon |
| Yalahari (Azerus) | 32801,31188,7 | mission, yes, no | missions 3-8, decision; "So do you want to side with me \|PLAYERNAME\|?" |
| Reed, Bruce, Barry, Hal, Oliver, Tony, Peter | at the seven quarter gates | report | once each, any order (`InServiceOfYalahar.guardReport`) |
| Mr. West | 32771,31357,6 | mission; plain topics (P0-E2: CipSoft's transcript) | on mission 4 his greeting and answer by whether the player killed one of his men (MrWestDoor 2: a smuggler, bandit, gang member or gladiator in the Trade Quarter, `InServiceOfYalahar.MR_WEST`); otherwise "Hello. What brings you here?" |
| Tamerin | 32659,31211,8 | mission, yes, animal cure, morik, cattle, warbeasts | the cure and the helmet taken |
| Siflind | 32360,31030,6 (Nibelor) | animal cure, yes | 400 gold |
| Maritima | 32902,31167,13 (Sunken Quarter) | quara | only while mission 7 is open and no quara leader is dead |

## Quest Log

Our catalog `lib/core/quests/catalog/010_in_service_of_yalahar.lua`: the quest "In Service of Yalahar" (questline
storage) with ten missions: Mission 01: Something Rotten (1-6), Mission 02: Watching the Watchmen (1-8), Mission 03:
Death to the Deathbringer (1-6), Mission 04: Good to be Kingpin (1-6), Mission 05: Food or Fight (1-8), Mission 06:
Frightening Fuel (1-5), Mission 07: A Fishy Mission (1-5), Mission 08: Dangerous Machinations (1-4), Mission 09:
Decision (1-2), Mission 10: The Final Battle (1-5). The mission names are CipSoft's (TibiaWiki); TibiaWiki has no
Quest Log state texts for this quest, so the state texts are OTServBR's. One is ours (P0-E): Mission 02 value 1, "Find
the seven guards at the gates between the city quarters and ask each of them for his report." (the old text told the
player to follow an order that no longer exists). Both walkthroughs end with all ten missions completed.

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Sewer controls | | 32823,31161,8; 32842,31250,8; 32795,31152,8; 32796,31191,8 | uid 3071-3074 | crowbar: mission 1 (the second calls rats) |
| Palimuth's notes chest | 2469 | 32796,31226,7 | uid 14037, aid 2001 | a bag with "History of the Augur" I and II (NotesPalimuth 1 -> 2) |
| Azerus' manifesto chest | 2469 | 32795,31185,7 | uid 14038, aid 2001 | a bag with "Manifest of the Yalahari" I and II (NotesAzerus 1 -> 2) |
| The alchemists' formulas | box | 32701,31082,8 | uid 14039 | The Alchemists' Formulas (8818) |
| Oven beside it | 2535 | 32696,31082,8 | | the formulas burnt (GoodSide) |
| Mr. West's sewer door | 5287 | 32786,31286,8 | uid 3081 | a way in from mission 4 on (decides nothing since P0-E2) |
| Mr. West's front door | 6260 | 32771,31355,5 | uid 3082 | a way in from mission 4 on (decides nothing since P0-E2) |
| Mr. West's men | Smuggler, Bandit, Gang Member, Gladiator | the Trade Quarter, 32755-32850, 31270-31375, floors 3-7 | death event `InServiceOfYalaharMrWestMenDeath` (`mr_west_men_kills.lua`, registered at startup) | killed while Questline is 24: MrWestDoor 2 for the credited players |
| Morik's lever | | 32682,31242,6 | uid 1015 | calls Morik the Gladiator (his helmet 8820 is a 100% drop) |
| Strange carving | 596 | 32776,31062,7 | aid 100 | the ghost charm (8822) placed; ghost residues (8826) charge it to 8827 |
| Food matrix crystal chest | | 32869,31264,10 | uid 3084 | 8829 (MatrixReward) |
| Weapon matrix crystal chest | 2469 | 32940,31246,9 | uid 3085 | 8828 (MatrixReward, shared: one crystal per character) |
| The factory's machine | 842 | 32884,31248,8 | | the crystal used on it: MatrixState 1 food, 2 weapons |
| Last fight teleport | | 32784,31177,9 | uid 7809 | to 32783,31174,10 while mission 10 is open |
| The apparatus (globe) | | 32783,31166,10 | uid 3086 | starts the fight |
| Azerus' forcefield | 1949 | where he dies | | to the rift, 32780,31168,14 |
| Final square | | 32781,31162,14 | uid 3087 | mission 10 step 3 |
| Treasure room chests | 2472 | in a row at x 32776, floor 7 (the mask at y 31208, the footwraps at 31210; the room as 15.00 lengthened it, a startup map fix) | uid 3088 armor 8862, 3090 leg piece 8863, 3089 mask 8864, 30091 footwraps 50289 | one prize per character |

## Creatures and Bosses

Diseased Dan, Diseased Bill and Diseased Fred (the plague carriers; only the player with most damage counts), Morik the
Gladiator, Inky, Splasher and Sharptooth (the quara leaders, Azerus' way), Azerus with Rift Worms, Rift Broods, Rift
Scythes and War Golems in the last fight; on the way the quarters' creatures (mutated humans and rats, gladiators,
gang members, tormented ghosts, quara, worker golems).

## Rewards

- Wyrdin: 500 gold.
- Mission 10: the Yalaharian outfit (both looks, 324/325) and one treasure chest: yalahari armor, leg piece, mask or
  footwraps.
- Mission 9: "Follower of Palimuth" (every mission his way), "Follower of Azerus" (every mission Azerus' way),
  "Turncoat" (some of each), none (all one way but the other side chosen).
- Palimuth, for a vampiric crest (Blood Brothers): the first addon on Palimuth's side ("Yalahari of Wisdom"), the
  second on Azerus' side ("Yalahari of Power"); the crest is taken.

## Gates and Timers

Premium (Yalahar). The Explorer Society joined (Wyrdin). The Ice Islands Quest far enough for Nibelor (Siflind). The
city gates' mechanisms open with each mission (`actions_mechanism.lua`). Mission 10's fight room is shared (a global
storage while a fight runs). No other timers.

## Sources

All revisions are older than 14 Oct 2025, so they describe the game at 15.11.

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "In Service of Yalahar Quest" | rev 1098467, 2025-04-08 | the quest, rewards, level |
| TibiaWiki "In Service of Yalahar Quest/Spoiler" | rev 1125146, 2025-08-31 | every mission, both sides, the transcripts (its bad-side end is marked "needs to be added") |
| TibiaWiki "Palimuth", "Yalahari (NPC)", "Maritima", "Tamerin", "Mr. West" | revs 1114687, 1116698, 1116699, 1114707, 1114690 (2025-07-26) | the NPCs, the addon trade |
| TibiaWiki "Turncoat", "Follower of Azerus", "Yalaharian Outfits Quest" | revs 844400, 844141, 843726 (2021-05-26) | the achievements, the addons |
| s2ward/tibia `data/npcs/text/Yalahar/*.txt`, `Edron/Wyrdin.txt` | commit cfa256e5488a, 2024-06-26 | Palimuth's, Azerus', Timothy's, Karith's, Maritima's, Wyrdin's plain lines; P0-E2: Mr. West's (`Yalahar_Trade_Quarter/Mr._West.txt`) and Tirak's "name" and "farewell" (`Yalahari.txt`) |
| TibiaWiki "In Service of Yalahar Quest/Spoiler" (all its revisions read) | revs 289399 (2010-03-31) to 1125146 | P0-E2: Mr. West's bad way = "killing at least 1 of Mr. West's men" ("For example, a Smuggler or a Bandit"); "Report back to Palimuth" |
| TibiaWiki BR "In Service of Yalahar Quest" | rev 424529, 2025-06-03 (the line since rev 299358, 2020-10-18) | P0-E2: Palimuth's warbeasts line ("Rumours travel fast in Yalahar. ..."); his men: gladiator, smuggler, bandit, gang member; one shared ending (Palimuth's reward) |
| tibia-wiki.net (PL) "In Service of Yalahar Quest/Spoiler" | rev 148275, 2009-09-17 (still in rev 327576, 2016) | P0-E2: Azerus' line after the weapon crystal ("I'm impressed by your support for our cause. ..."); the reward from Palimuth for both sides (rev 80559, 2009-01-24) |
| TibiaWiki "Yalahari (NPC)" | rev 213868, 2009-01-08 (and the 2025 one above) | P0-E2: "Azerus Vilus or Tirak after Azerus' death" |
| TibiaWiki "Trade Quarter" | before 2025-10-14 | P0-E2: the quarter is Mr. West's; its creatures |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| The treasure room had three chests (15.00 added the footwraps and lengthened the room) | the main map | fixed by P0-E earlier (4e702ec2: a startup map fix, `p0e3_yalahar_room`, `p0e3_yalahar_use`) |
| A second demon-cave forcefield script (dead duplicate of `yalahar_demon.lua`) | `movements_demon_teleport.lua` | emptied (4e702ec2) |
| Palimuth's and Azerus' notes chests waited for a storage value nothing set: always "empty" | `quest_system2.lua` 14037/14038, `palimuth.lua`, `yalahari.lua` | fixed: they set 1 when they send the player, the chests 1 -> 2 |
| The guards took their reports in one fixed order, two steps each (a start in the Magician Quarter was impossible) | the seven guard NPCs | fixed: `InServiceOfYalahar.guardReport`, any order, once each |
| Timothy gave the notes only on "yes" to his question | `timothy.lua` | fixed: with his first words, as his line says |
| Wyrdin did not take the notes on "mission"; several of his and Timothy's words differed from CipSoft's | `wyrdin.lua`, `timothy.lua` | fixed (transcripts) |
| Palimuth never answered "job"; the addon was offered on "job" | `palimuth.lua` | fixed |
| Palimuth's mission 9 plea for players who did more missions Azerus' way was missing | `palimuth.lua` | added (transcript) |
| The crest was only looked at, never taken; no "Yalahari of Wisdom/Power" | `palimuth.lua` | fixed |
| The side achievements were never given | `palimuth.lua`, `yalahari.lua` | fixed: `InServiceOfYalahar.sideAchievement` |
| Azerus had no answers for Palimuth's way in missions 7 and 8, and an invented weapons line | `yalahari.lua` | fixed (transcripts) |
| The weapon matrix crystal counted as the food one (one side only) | `actions_matrix.lua` | fixed: MatrixState 2 for 8828 |
| Tamerin's greetings were invented; "warbeasts" (his own word) went unanswered | `tamerin.lua` | fixed |
| Maritima put an invented line before CipSoft's two | `maritima.lua` | fixed |
| Run-together words and spellings in the quest lines ("bar tenders", "these information") | Karith, Timothy, Azerus, Palimuth | fixed (transcripts) |
| Mr. West's way is decided by the door used, not by killing his men (TibiaWiki: at least one henchman killed) | `actions_mr_west_door.lua`, `mr._west.lua` | P0-E2 fixed: a smuggler, bandit, gang member or gladiator killed in the Trade Quarter on mission 4 decides it (`InServiceOfYalahar.onMrWestManKilled`, `mr_west_men_kills.lua`); the doors are only the ways in. His greeting also stayed the LAST player's for the next one (OTServBR `setMessage` without a default): now set each time; "Murderer! ..." ends in " ..." as TibiaWiki's |
| P0-E2: Azerus gave the outfit and the treasure room on his side ("Great work, take this outfit ...", on no source) | `yalahari.lua` | removed: Palimuth rewards both sides (he already did for Questline 52 on either side) |
| P0-E2: Mr. West knew no topic of his own (his normal greeting was the library's) | `mr._west.lua` | added from CipSoft's transcript (N3 block from `deploy/n3/in_service_of_yalahar.json`, 21 more lines in `n3_in_service_of_yalahar`) |
| P0-E2: after the quest the Yalahari still said "My Name is Azerus." | `yalahari.lua` | Tirak from Questline 52 on: "name", "farewell" (transcript) |
| Karith offers no passage to Travora (newer content) | `karith.lua` | nothing to do at 15.11 |
| The quest NPCs knew only their quest words: none of CipSoft's plain topics (the city, the quarters, names, Azerus, vampires, blood crystals ...) | Palimuth, Azerus, Timothy, Karith, Wyrdin, Maritima | added from the s2ward transcripts (`deploy/n3/in_service_of_yalahar.json` -> N3 blocks, test `n3_in_service_of_yalahar`, 93 lines); Maritima's greeting and goodbye too |
| Karith's "job"/"captain" and "yalahar" answers were not CipSoft's, and "yalahar" also caught "yalahari" | `karith.lua` | fixed (transcript; whole words) |

## Open Questions

- P0-E2 found two of the three lines P0-E had on no source: Palimuth's after the warbeasts (TibiaWiki BR, since 2020; the
  OTServBR datapacks took it from there) and Azerus' after the weapon crystal (the Polish wiki, since 2009): both kept.
  The third, Azerus' reward line, is only in OT datapacks: removed, Palimuth rewards both sides.
- Mr. West's men: TibiaWiki EN once also named the Mad Scientist; they live behind the sealed door near his tower (a
  laboratory, not his guards), so the BR list of four is used. The Trade Quarter's box (32755-32850, 31270-31375, floors
  3-7) is ours, from the map; a kill of one of the four anywhere in it on mission 4 counts.
- The fights themselves (the trio, Morik, the quara leaders, Azerus' waves and timer) are reached through their death
  handlers, not fought by a bot; the owner's playtest covers them (`deploy/QUESTS-PLAYTEST.md`).
- Timothy's artefact purchase is not built (N4); Karith's Travora line is left out (no world transfer on this server).
  Tirak's "name" (P0-E2) comes from Questline 52 (Azerus' death in the last fight) on: the transcript says "after
  completing all missions".
