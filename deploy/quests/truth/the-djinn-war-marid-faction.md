# The Djinn War - Marid Faction: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-C1 (Djinn factions + Friends and Traders) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems (none of this quest's lines in the baseline) |
| Walkthrough test | `deploy/tests/dj_marid_full.lua`; the djinns' CipSoft topics `dj_marid_lines.lua`; who may talk to a djinn `dj_talk_gates.lua`; in `deploy/tests/quest-regression.ps1` as `dj` |
| Commit | see the register row |

## The Quest in Short

Melchior in Ankrahmun tells the word of greeting, "Djanni'hah". At the Marid's fortress Ashta'daramai (Kha'zeel, behind
level 30 doors) the gatekeeper Umar takes the human's pledge to Gabel; one cannot change sides afterwards. Three missions
follow: a dwarven cookbook (Maryza in Kazordoon sells it) for the cook Bo'ques; the spyreport of Rata'mari, the Marid's
spy in the Efreet's fortress Mal'ouquah, for the wizard Fa'hradin (Rata'mari wants cheese first); and for Gabel,
Fa'hradin's lamp from the Orc King in Ulderek's Rock, swapped for Malor's sleeping lamp in Malor's bedchamber. Reward:
3 small sapphires, Malor's gemmed lamp, the achievement Marid Ally, trade with Haroun and Nah'bob, the Efreet's
territory (Ankrahmun and Yalahar) to hunt in, Gabel's green djinn hunting task. Premium; level 40 required, 50+
recommended.

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| - | The word of greeting (Factions) | Melchior, "word of greeting" | told (Greeting 1, Factions 1) |
| - | The pledge (Factions) | Umar: "djanni'hah", "passage" (or CipSoft's gate words), "yes", "yes" | MaridDoor 1 (the fortress door opens) |
| 1 | The Dwarven Kitchen | Bo'ques: "mission", "yes" | Maryza's cookbook (150 gold, one per character); Bo'ques "cookbook", "yes": 3 small sapphires (2) |
| 2 | The Spyreport | Fa'hradin: "mission" (Mal'ouquah's back door opens; the password PIEDPIPER) | Rata'mari: "piedpiper", "report" (cheese wanted), "report", "yes" with cheese: the spyreport; Fa'hradin "mission", "yes" (2) |
| side | Rata'mari and the Cheese | Rata'mari's first "report" | the cheese given (the side mission leaves the Quest Log) |
| 3 | The Sleeping Lamp | Gabel: "mission", "yes" | the Orc King: "lamp", "malor" gives Fa'hradin's lamp (Malor's chamber opens); using Malor's lamp on his counter with it swaps them (2); Gabel "mission", "yes" (3) |

## NPCs and Keywords

Positions: CipSoft's NPC list in our 15.11 client. Lines: TibiaWiki's spoiler transcripts for the quest steps, CipSoft's
transcripts (s2ward, copies in `deploy/n3/src/djinn/`) for everything else.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Umar | 33102,32531,6 | "hi" (stranger) -> "Whoa! A human! This is no place for you, \<name\>. Go and play somewhere else."; "djanni'hah" -> "Whoa? You know the word! Amazing, \<name\>! ... I should go and tell Fa'hradin. ... Well. Why are you here anyway, \<name\>?" (TW); "passage" -> "If you want to enter our fortress you have to become one of us and fight the Efreet. ... So, are you willing to do so?"; "yes" -> "Are you sure? You pledge loyalty to king Gabel, ...? Yes?"; "yes" -> "Oh. Ok. Welcome then. You may pass. ..." (TW); member: "gate / pass / door / enter / follow", "gatekeeper" -> "You already have the permission to enter Ashta'daramai." (CipSoft) | MaridDoor 1 |
| Bo'ques | 33101,32520,5 | "mission" -> "My collection of recipes is almost complete. ..."; "yes" -> "Fine! ... I will reward you well."; "cookbook" -> "Do you have the cookbook of the dwarven kitchen with you? Can I have it?"; "yes" -> "The book! You have it! ..." (TW); after: "recipe(s)" -> "Thank you for helping me retrieve the recipes I was missing." (CipSoft) | 3 small sapphires (3029) |
| Maryza | 32634,31889,9 | "hi maryza"; "cookbook" -> "... Do you like one for 150 gold?"; "yes" -> "Here you are. Happy cooking!" (TW) | one per character |
| Fa'hradin | 33106,32541,5 | "mission / report / spy / work" (CipSoft's words) -> "I have heard some good things about you from Bo'ques. ... The password is PIEDPIPER. ..."; later "Did you already retrieve the spyreport?", "yes" -> "You really have made it? ..." (TW) | Mission02 1 and DoorToEfreetTerritory; the spyreport taken |
| Rata'mari | 33036,32625,7 | answers "piedpiper", not "hi" (TW); "report" -> "You have come for the report? Great! ..."; "report" -> "Ok, have you brought me the cheese, I've asked for?"; "yes" -> "Meep! Meep! Great! Here is the spyreport for you!" (TW); after: "report" -> "I already gave you the report. I'm not going to write another one!" (CipSoft) | cheese (3607) taken, spyreport (3232) given |
| Gabel | 33102,32520,1 | "mission" -> "Sooo. Fa'hradin has told me about your extraordinary exploit, ..."; "yes" -> "All right. Listen! Thanks to Rata'mari's report ..."; later "Have you found Fa'hradin's lamp and placed it in Malor's personal chambers?", "yes" -> "Daraman shall bless you and all humans! ... Know, that from now on you are considered one of us and are welcome to trade with Haroun and Nah'bob whenever you want to!" (TW; the talk goes on); "permission" (ally) -> "You are welcome to trade with Haroun and Nah'bob whenever you want to, \<name\>!" (CipSoft) | Mission03 1 / 3, Marid Ally |
| The Orc King | 32983,31728,9 | as in the Efreet sheet: the first "hi" calls 3 orc leaders, 2 orc warlords and 3 slimes; "lamp", "malor" (TW) | Fa'hradin's lamp, RecievedLamp, DoorToLamp (Marid) |
| Haroun | 33108,32525,4 | "hi" -> "Be greeted, human \<name\>. How can a humble djinn be of service?"; "trade" -> "At your service. Just browse through my wares."; "permission" (stranger) -> "I am not allowed to trade with you unless Gabel gave you the permission to trade with us." (CipSoft) | trade after Mission03 3 |
| Nah'bob | 33104,32520,2 | "hi" -> "<Sighs> Another customer! I've only just sat down! What is it, \<name\>?"; "trade" -> "Yeah, yeah. Just browse through my wares."; "permission" (stranger) as Haroun's (CipSoft) | trade after Mission03 3 |

## Quest Log

TibiaWiki quotes no Quest Log texts for this quest; the texts are OTServBR's (unchanged except Rata'mari's spelling).

| Mission | Value | Text |
|---|---|---|
| Factions: The Marid and the Efreet - Marid Faction | 1 | You have joined the Marid. These friendly, blue Djinns are honest and fair allies. You have pledged eternal loyalty to King Gabel and may enter Asha'daramai freely. Djanni'hah! |
| Marid Mission 1: The Dwarven Kitchen | 1 | Bring a cookbook of the dwarven kitchen to Bo'ques. |
| | 2 | You have delivered the cookbook. Bo'ques seemed very satisfied and told you that Fa'hradin might have another mission for you. |
| Marid Mission 2: The Spyreport | 1 | Fa'hradin asked you to sneak into the Efreet fortress Mal'ouqhah and find their undercover spy. The codeword is PIEDPIPER. |
| | 2 | You have delivered the spyreport. Fa'hradin seemed impressed and told you that Gabel himself might have another mission for you. |
| Rata'mari and the Cheese (side mission, leaves the log when done) | 1 | You have promised Rata'mari cheese. Once you deliver some to him, he will hand over his spyreport. |
| Marid Mission 3: The Sleeping Lamp | 1 | Gabel asked you to find Fa'hradin's sleeping lamp in the orc fortress at Ulderek's Rock. Then, sneak into Mal'ouqhah and exchange Malor's sleeping lamp with Fa'hradin's lamp. |
| | 2 | You successfully exchanged the lamps. Gabel will be happy to hear about this. |
| | 3 | The Marid deeply appreciate your help. King Gabel allowed you to trade with Haroun and Nah'bob. |

"Asha'daramai" and "Mal'ouqhah" are OTServBR's spellings in the Quest Log (CipSoft's Quest Log texts are unknown, so they
are left as they are).

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Cookbook | 3234 | Maryza | - | Bo'ques takes it |
| Cheese | 3607 | anywhere | - | Rata'mari takes one |
| Spyreport | 3232 | Rata'mari | - | Fa'hradin takes it |
| Fa'hradin's gemmed lamp | 3231 | the Orc King | - | needed to swap the lamps |
| Malor's sleeping lamp | 3263 on the counter, 3243 given | 33048,32630,1 (Malor's chamber) | uid 3024, aid 2001 (map) | Mission03 1 -> 2, takes 3231, gives 3243 (`quest_system2.lua`) |
| Ashta'daramai's door | quest door | 33106,32532,6 | aid = MaridDoor (40431) | the pledge |
| Malor's chamber | quest door | 33038,32632,1 | aid = Marid DoorToLamp (40439) | the Orc King's lamp |
| Mal'ouquah's back door | quest door | 33034,32620,6 (and Yalahar 32869,31105-31106,7) | aid = DoorToEfreetTerritory (40440) | Fa'hradin's mission, the end |
| Level 30 doors | 1680 | 33102-33103,32537,6 | aid 1030 | the fortress gate |

## Creatures and Bosses

Blue djinns, marids, fire elementals and scarabs in Ashta'daramai; green djinns, efreets and gargoyles in Mal'ouquah, with
lions, hyaenas, cobras, scorpions and a wyvern on the way to its back door; orcs at Ulderek's Rock. No boss.

## Rewards

3 small sapphires (Bo'ques), Malor's gemmed lamp 3243 (the swap), the achievement Marid Ally (grade 1, 3 points, TW),
trade with Haroun and Nah'bob; Gabel's "task" (green djinns and efreets, Killing in the Name of: batch P0-C2). Once per
character.

## Gates and Timers

As the Efreet sheet: premium, level 30 doors, TibiaWiki's level 40 at the Orc King's chamber (no level door on our map),
one side only (the Efreet laugh at a Marid ally; Ubaid: "Who do you think you are? A Marid? Shove off you worm!").

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Djinn War - Marid Faction/Spoiler" | 1065585, 2024-06-28 | the method and every quest step's lines |
| TibiaWiki "The Djinn War - Marid Faction", "Marid Ally", item pages (Cookbook, Spyreport, Gemmed Lamp), NPC pages | 2019-2026 | rewards, ids, names (actualname "Bo'ques", "Fa'hradin", "Nah'bob", "Rata'mari") |
| CipSoft transcripts (github.com/s2ward/tibia, last commit 14c60a20, 2024-10-20) | copies in `deploy/n3/src/djinn/` | Umar, Bo'ques, Fa'hradin, Gabel, Haroun, Nah'bob, Rata'mari: plain topics, greetings, goodbyes, the trade lines, the words for the quest topics |
| CipSoft's NPC list in our 15.11 client (map-*.dat) | 15.11 | NPC positions and names |
| TibiaWiki "Quest Log" | 1114335, 2025-07-26 | side missions leave the log once done |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Every djinn accepted "hi" from anyone who had met Melchior; Haroun and Nah'bob never checked it (only "djanni'hah" did); a joined human's "hi" ended in the handler's generic greeting | Umar, Bo'ques, Fa'hradin, Gabel, Haroun, Nah'bob | fixed: `lib/quests/the_djinn_war.lua` |
| Umar answered only "passage" (CipSoft: "gate / pass / door / enter / follow", "gatekeeper") | `npc/umar.lua` | fixed |
| Bo'ques: "I'll reward you well" (TW: "I will reward you well"); after the cookbook "recipe" repeated the request | `npc/bo_ques.lua` | fixed: TW's line, CipSoft's thanks |
| Fa'hradin answered only "spy report" and "mission" (CipSoft: "mission / report / spy / work") | `npc/fa_hradin.lua` | fixed |
| Rata'mari greeted anyone with the password and a "hi" from anyone on the mission; "report" (CipSoft's word) got no answer | `npc/rata_mari.lua` | fixed: the password only, from someone Fa'hradin gave it to; "report" |
| Gabel's report ended with his farewell, though the talk goes on (TW) | `npc/gabel.lua` | fixed |
| Haroun's and Nah'bob's trade refusals were OTServBR's; Nah'bob's farewell said "Neutrala"; Gabel's farewell "minds and your hearts" (CipSoft: "mind and your heart") | `npc/haroun.lua`, `nah_bob.lua`, `gabel.lua` | fixed: CipSoft's lines |
| The djinns had none of their CipSoft topics | Umar, Bo'ques, Fa'hradin, Gabel, Haroun, Nah'bob, Rata'mari | added by N3 (`deploy/n3/p0c1_build.php marid`) |
| Names shown as "Bo'Ques", "Fa'Hradin", "Nah'Bob", "Rata'Mari"; the Quest Log said "Rata'Mari" | the four NPC files, `catalog/020_the_djinn_war_marid_faction.lua` | fixed (CipSoft's spelling) |
| Rata'mari's cheese stayed in the Quest Log as a finished mission | `catalog/020_the_djinn_war_marid_faction.lua` | fixed: `hideWhenCompleted` (TibiaWiki: side missions leave) |
| A refused greeting still started the talk for a second (the handler's greet starts it whatever the NPC's callback decides): an Efreet ally Bo'ques sent away could say "mission", "yes" at once and take his mission, then the next steps the same way: both sides (the batch's adversarial review, H1; older than this batch) | `lib/quests/the_djinn_war.lua`, every djinn | fixed: a djinn's greet runs only its own callback; a refusal starts no talk; test `dj_talk_gates` |
| Nah'bob's question about Melchior (our N3 line) stayed open: after it, the cookie's "yes" got his Melchior answer (review L1) | `npc/nah_bob.lua` | fixed: a message no keyword answers ends it; test `dj_talk_gates` |
| Haroun's and Nah'bob's "permission" refusal (our N3 lines) was said to allies too; Gabel's welcome to anyone (review L3) | `npc/haroun.lua`, `nah_bob.lua`, `gabel.lua` | fixed: the refusal only to whom Gabel has not allowed the trade, the welcome only to an ally; test `dj_talk_gates` |
| Answers with the djinn's own words in them were not answers (review L2): Umar asked again for "yes, let me pass"; Fa'hradin gave his Rata'mari topic for "Rata'mari's report" and asked again for "yes, here's the report" | `npc/umar.lua`, `npc/fa_hradin.lua` | fixed: an answer to the question comes first, and Fa'hradin's quest words come before his topics; test `dj_talk_gates` |
| After the report, Fa'hradin's question stayed open (every later "yes" got his reminder), and "bye, I have work to do" gave his work instead of a goodbye; Umar and Bo'ques read the door storage as exactly 1 (with the free-quests value 2, Umar asked a joined human to pledge again and Bo'ques said nothing) (the second review of the fixes) | `npc/fa_hradin.lua`, `npc/umar.lua`, `npc/bo_ques.lua` | fixed: his question ends once answered, a goodbye ends the talk, `DjinnWar.joined` in their checks; test `dj_talk_gates` |
| "hi piedpiper" from someone without the password greeted Rata'mari (review L8) | `npc/rata_mari.lua` | fixed: the password counts only for whom Fa'hradin gave it to; test `dj_talk_gates` |
| Gabel's task (Killing in the Name of) lines | `npc/gabel.lua` | left for P0-C2, LAUNCH-PLAN finding |

## Open Questions

- As the Efreet sheet: the level 40 door, the Factions log's "Djinn Greeting" after joining.
- Gabel's line after the missions ("There's no mission left for you, friend of the Marid. However, I have a task for
  you.") is OTServBR's: CipSoft's recording has none (Malor's equivalent is known and used).
- Nah'bob's CipSoft "job" answer calls the recorder "lady"; it is left out (his own code has no "job" answer).
- "permission": CipSoft's recordings give Haroun's and Nah'bob's refusal (a stranger's) and Gabel's welcome (an ally's);
  ours says nothing in the other case.
