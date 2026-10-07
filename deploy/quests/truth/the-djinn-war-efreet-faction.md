# The Djinn War - Efreet Faction: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-C1 (Djinn factions + Friends and Traders) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems (none of this quest's lines in the baseline) |
| Walkthrough test | `deploy/tests/dj_efreet_full.lua`; the djinns' CipSoft topics `dj_efreet_lines.lua`; Melchior `n3_djinn_war_efreet.lua`; who may talk to a djinn `dj_talk_gates.lua`; in `deploy/tests/quest-regression.ps1` as `dj` |
| Commit | see the register row |

## The Quest in Short

Melchior, a blind beggar in Ankrahmun, tells the human the djinns' word of greeting, "Djanni'hah". At the Efreet's
fortress Mal'ouquah (Kha'zeel mountains, behind level 30 doors) the gate guard Ubaid takes the human's pledge to King
Malor; one cannot change sides afterwards. Three missions follow: find the supply thief (Partos in Thais' prison) for
general Baa'leal, steal a Tear of Daraman from the Marid's fortress Ashta'daramai for the smith Alesar, and for Malor
fetch Fa'hradin's lamp from the Orc King in Ulderek's Rock and swap it for Gabel's sleeping lamp in Gabel's bedchamber.
Reward: 600 gold, Gabel's gemmed lamp, the achievement Efreet Ally, trade with Yaman and Alesar, the Marid's territory
(Ankrahmun and Yalahar) to hunt in, Malor's blue djinn hunting task. Premium; level 40 required, 50+ recommended.

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| - | The word of greeting (Factions) | Melchior, "word of greeting" | told (Greeting 1, Factions 1) |
| - | The pledge (Factions) | Ubaid: "djanni'hah", "passage", "no", "yes", "yes" | EfreetDoor 1 (the fortress door opens) |
| 1 | The Supply Thief | Baa'leal: "mission", "yes" (Thais) | Partos "supplies" (2); Baa'leal "mission", "yes", "partos": 600 gold (3) |
| 2 | The Tear of Daraman | Alesar: "mission", "yes" (Ashta'daramai's back door opens) | the northern fountain on Ashta'daramai's 4th floor gives the tear (2); Alesar "mission", "yes" takes it (3) |
| 3 | The Sleeping Lamp | Malor: "mission", "yes" | the Orc King: "lamp", "malor" gives Fa'hradin's lamp (Gabel's chamber opens); using Gabel's lamp on his counter with it swaps them (2); Malor "mission", "yes" (3) |

## NPCs and Keywords

Positions: CipSoft's NPC list in our 15.11 client (map-*.dat). Lines: TibiaWiki's spoiler transcripts for the quest
steps, CipSoft's transcripts (s2ward, copies in `deploy/n3/src/djinn/`) for everything else.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Melchior | 33192,32820,7 | "word of greeting" -> "The djinns have an ancient code of honour. ..." 4 messages (TW) | Greeting 1, Factions 1 |
| Ubaid | 33046,32622,6 | "hi" -> "Shove off, little one! Humans are not welcome here, \<name\>!" (CipSoft); "djanni'hah" -> "What? You know the word, \<name\>? All right then - I won't kill you. At least, not now. What brings you here?" (CipSoft); "passage"/"here" -> "Only the mighty Efreet ... Am I right?"; "no" -> "Of cour... Huh!? No!? ..."; "yes" -> "So you pledge loyalty to king Malor ...? Yes?"; "yes" -> "Well then - welcome to Mal'ouquah. ..." (TW) | EfreetDoor 1 |
| Baa'leal | 33048,32620,4 | "djanni'hah" -> "You know the code human! Very well then... What do you want, \<name\>?"; "mission" -> "Each mission and operation is a crucial step ..."; "yes" -> "... the thief fled to the human settlement called Thais ..."; later "mission" -> "Did you find the thief of our supplies?", "yes" -> "Finally! What is his name then?", "partos" -> "You found the thief! ..." (TW) | soulfire for a greeting without the word (TW: 150 times, 1500 damage, 12.5 minutes) |
| Partos | 32323,32280,8 | "supplies" -> "What!? I bet, Baa'leal sent you! ... I won't tell you anything! Shove off!" (TW) | Mission01 2 |
| Alesar | 33048,32621,5 | "mission" -> "So Baa'leal thinks you are up to do a mission for us? ..."; "yes" -> "All right then, human. Have you ever heard of the 'Tears of Daraman'? ..."; later "mission" -> "Did you find the tear of Daraman?", "yes" -> "So you have made it? ..." (TW); "permission / trade" (stranger) -> "I won't sell you anything, human. Malor doesn't want me to trade with strangers." (CipSoft) | Mission02 1 and DoorToMaridTerritory; the tear taken |
| Malor | 33044,32621,1 | "mission" -> "I guess this is the first time I entrust a human with a mission. ..."; "yes" -> "Well, listen. We are trying to acquire the ultimate weapon to defeat Gabel: Fa'hradin's lamp! ..."; later "mission" -> "Have you found Fa'hradin's lamp and placed it in Gabel's personal chambers?", "yes" -> "Well, well, human. So you really made it - ..." (TW); after: "mission" -> "We're done with missions, but if you still want to work for us, I might have a task for you." (CipSoft) | Mission03 1 / 3, Efreet Ally |
| The Orc King | 32983,31728,9 | first "hi" -> "Arrrrgh! A dirty paleskin! To me my children! Kill them my guards!" (3 orc leaders, 2 orc warlords, 3 slimes); "hi" -> "Harrrrk! You think you are strong now? ..."; "lamp" -> "I can sense your evil intentions to imprison a djinn! ..."; "malor" -> "I was waiting for this day! Take the lamp and let Malor feel my wrath!" (TW) | Fa'hradin's lamp (3231), RecievedLamp, DoorToLamp |
| Yaman | 33045,32620,2 | "hi" -> "Well, if it isn't a human. Greetings, \<name\>! Are you here for shopping?"; "trade" -> "At your service. Just browse through my wares."; "permission" (stranger) -> "I am not allowed to buy anything from you unless Malor gave you the permission to trade with us." (CipSoft) | trade after Mission03 3 |
| Shauna | 32384,31778,7 | "waterpipe / pipe" and "prisoner": plain topics (CipSoft, TW) | none any more (see below) |

The word of greeting (TibiaWiki, both spoilers): before joining, a djinn answers only "djanni'hah"; "From thereon you
no longer have to greet them using DJANNI'HAH, Hi works, too."

## Quest Log

TibiaWiki quotes no Quest Log texts for this quest; the texts are OTServBR's (unchanged), in CipSoft's plain style.

| Mission | Value | Text |
|---|---|---|
| Factions: The Marid and the Efreet - Djinn Greeting | 1 | Melchior told you the word "Djanni'hah" which can be used to talk to Djinns. Be aware that once you become an ally of one Djinn race, you cannot switch sides anymore. |
| Factions: The Marid and the Efreet - Efreet Faction | 1 | You have joined the Efreet. These evil, green Djinns are always up to mischievous pranks. You have pledged eternal loyalty to King Malor and may enter Mal'ouquah freely. Djanni'hah! |
| Efreet Mission 1: The Supply Thief | 1 | Travel to Thais and keep your eyes open for something that might give you a clue on the supply thief. |
| | 2 | You have found the potential supply thief - Partos in Thais seemed very suspicious. Baa'leal might be interested in this matter. |
| | 3 | You have reported the case to Baa'leal. He seemed very satisfied and told you that Alesar might have another mission for you. |
| Efreet Mission 2: The Tear of Daraman | 1 | Sneak into Ashta'daramai and steal a "Tear of Daraman". For more information about these gems visit the Efreet library. |
| | 2 | You have successfully managed to steal a Tear of Daraman from Ashta'daramai. Bring it to Alesar. |
| | 3 | You have delivered Daraman's Tear. Alesar seemed very satisfied and told you that Malor himself might have another mission for you. |
| Efreet Mission 3: The Sleeping Lamp | 1 | Malor asked you to find Fa'hradin's sleeping lamp in the orc fortress at Ulderek's Rock. Then, sneak into Ashta'daramai and exchange Gabel's sleeping lamp with Fa'hradin's lamp. |
| | 2 | You successfully exchanged the lamps. Malor will be happy to hear about this. |
| | 3 | The Efreet are very satisfied with your help. King Malor allowed you to trade with Yaman and Alesar. |

"Factions" and "The Djinn War - Efreet Faction" are never marked completed (`QuestLogNeverCompleted`, TibiaWiki's list).

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Tear of Daraman | 3233 | from the fountain | - | Alesar takes it (TW item page: actualname "tear of daraman") |
| The northern fountain | 1928 | 33109,32530,3 (Ashta'daramai) | aid 12105 (startup table) | Mission02 1 -> 2, the tear at the player's feet |
| Fa'hradin's gemmed lamp | 3231 | from the Orc King | - | needed to swap the lamps |
| Gabel's sleeping lamp | 3263 on the counter, 3243 given | 33094,32524,1 (Gabel's chamber) | uid 2285, aid 2001 (map) | Mission03 1 -> 2, takes 3231, gives 3243 (`quest_system2.lua`) |
| Mal'ouquah's door | quest door | 33047,32626,6 | aid = EfreetDoor (40432) | the pledge |
| Gabel's chamber | quest door | 33097,32531,1 | aid = Efreet DoorToLamp (40445) | the Orc King's lamp |
| Ashta'daramai's back door | quest door | 33100,32518,7 (and Yalahar 32821/32822,31112,7) | aid = DoorToMaridTerritory (40446) | Alesar's mission, the end |
| Level 30 doors | 1678 | 33050,32622-32623,6 | aid 1030 | the fortress gate |

## Creatures and Bosses

Green djinns, efreets, gargoyles and stalkers in Mal'ouquah; blue djinns, marids, fire elementals and scarabs in
Ashta'daramai (both on our map); orcs at Ulderek's Rock. The Orc King's first greeting calls 3 orc leaders, 2 orc
warlords and 3 slimes (TW's NPC page; ours the same). No boss.

## Rewards

600 gold (Baa'leal), Gabel's gemmed lamp 3243 (the swap), the achievement Efreet Ally (grade 1, 3 points, TW), trade
with Yaman and Alesar; Malor's "task" (blue djinns and marids, Killing in the Name of: batch P0-C2). Once per character.

## Gates and Timers

Premium (everyone is premium here, D5). Level 30 doors at the fortress gate. TibiaWiki's infobox says level 40 (the Marid
spoiler: "To enter the chamber a min. level 40 is required" at the Orc King): our map has no level door before his
throne room (Open Questions). One side only: Marid NPCs laugh at an Efreet ally and the Marid door stays sealed.

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Djinn War - Efreet Faction/Spoiler" | 999894, 2023-04-26 | the method and every quest step's lines |
| TibiaWiki spoiler history | revision 580463, 2014-12-08: "The quest has changed and the player is now directly send to thais instead of to Carlin" | Thais, not Carlin; Shauna's clue gone |
| TibiaWiki "The Djinn War - Efreet Faction", "Efreet Ally", item pages (Tear of Daraman, Gemmed Lamp, Gemmed Lamp (Fa'hradin's)), "The Orc King", NPC pages | 2019-2025 | rewards, ids, names (actualname "Baa'leal") |
| CipSoft transcripts (github.com/s2ward/tibia, last commit 14c60a20, 2024-10-20) | copies in `deploy/n3/src/djinn/` | Ubaid, Baa'leal, Alesar, Malor, Yaman, Melchior, Shauna, Partos: plain topics, greetings, goodbyes, the trade refusals |
| CipSoft's NPC list in our 15.11 client (map-*.dat) | 15.11 | NPC positions and names |
| Our map (quest-audit's map index) | 2026-10-07 | the fountain, the counter lamp, the doors |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Baa'leal sent the human to Carlin (the pre-2014 route) | `npc/baa_leal.lua` | fixed: Thais (TW) |
| Shauna's "water pipe" and "prisoner" answered only on that step and set Mission 1 done: talked to after Partos, Baa'leal's 600 gold were lost | `npc/shauna.lua` | fixed: plain topics as CipSoft's transcript, no quest effect |
| Malor asked about "Malor's personal chambers"; his report text differed from TW's; after the quest he said OTServBR's own line | `npc/malor.lua` | fixed: "Gabel's personal chambers", TW's report, CipSoft's "We're done with missions ..." |
| Every djinn accepted a plain "hi" from anyone who had met Melchior, and a joined human's "hi" ended in the handler's generic greeting (the NPC's own line was cancelled by a second say) | all djinn NPCs | fixed: `lib/quests/the_djinn_war.lua` (the word until joined, then "hi"; the NPC's own greeting only) |
| Baa'leal's soulfire was built but never cast | `npc/baa_leal.lua` | fixed: cast on a greeting without the word (TW's numbers) |
| Yaman greeted with Haroun's line; Alesar's and Yaman's trade refusals were OTServBR's | `npc/yaman.lua`, `npc/alesar.lua` | fixed: CipSoft's lines |
| The tear was created on the fountain's square | `scripts/quests/the_djinn_war_quest/action_water_fountain.lua` | fixed: at the player's feet, with ripples |
| Factions' third mission was named "The Efreet and the Efreet - Efreet Faction" (upstream typo) | `catalog/007_factions.lua` | fixed: "The Marid and the Efreet - Efreet Faction" (the other two's pattern; CipSoft's exact name unknown) |
| The djinns had none of their CipSoft topics (only the quest's) | Melchior, Ubaid, Baa'leal, Alesar, Malor, Yaman | added by N3 (`deploy/n3/p0c1_build.php efreet`) |
| Ubaid's greeting had a double space; Baa'leal was shown as "Baa'Leal" | `npc/ubaid.lua`, `npc/baa_leal.lua` | fixed (CipSoft: "Baa'leal") |
| A refused greeting still started the talk for a second (the handler's greet starts it whatever the NPC's callback decides): a human Ubaid sent away could say "here", "no", "yes", "yes" at once and be sworn in (the batch's adversarial review, H1; older than this batch) | `lib/quests/the_djinn_war.lua`, every djinn | fixed: a djinn's greet runs only its own callback; a refusal starts no talk (`DjinnWar.refuse`, ids across its event: review L5); test `dj_talk_gates` |
| Alesar's question about Haroun (our N3 line) stayed open: after it, the tear's "yes" got "Treacherous liar!" (review L1) | `npc/alesar.lua` | fixed: a message no keyword answers ends it; test `dj_talk_gates` |
| Yaman's "permission" refusal (our N3 line) was said to allies too (review L3) | `npc/yaman.lua` | fixed: only to whom Malor has not allowed the trade; test `dj_talk_gates` |
| An answer with Ubaid's own word in it ("no, I want passage") asked his question again (review L2) | `npc/ubaid.lua` | fixed: an answer to his question comes first; test `dj_talk_gates` |
| Ubaid read the door storage as exactly 1 (with the free-quests value 2 he asked a joined human to pledge again); Malor's release after the quest kept the npc and player objects across its timer (the second review of the fixes) | `npc/ubaid.lua`, `npc/malor.lua` | fixed: `DjinnWar.joined` in his checks (test `dj_talk_gates`); Malor's timer passes ids (no behaviour change to test; `dj_efreet_full` runs it) |
| The free-quests door value (2) did not count as joined (review L7) | `lib/quests/the_djinn_war.lua` | fixed: `>= 1`, as the quest doors read it; test `dj_talk_gates` |
| Malor's task (Killing in the Name of) lines are not CipSoft's | `npc/malor.lua` | left for P0-C2 (its quest), LAUNCH-PLAN finding |

## Open Questions

- The level 40 the infobox names (the Orc King's chamber): our map has no level door there; CipSoft's map cannot be
  read for door types from the client. Left as it is (a map question).
- The Factions log hides "Djinn Greeting" once the human joins (the join sets Greeting 0, OTServBR's design). Whether
  CipSoft's log keeps it is not recorded anywhere; left as it is.
- Alesar's two "Ashta'daramai" answers: CipSoft's transcript records both; the back-door hint is read as the answer
  during the Tear of Daraman mission (ours), the other as his usual one.
- Losing Fa'hradin's lamp before the swap: the Orc King gives one per character; Black Bert sells another (TW), as in
  real Tibia.
- Yaman's and Alesar's answer to "permission" from an ally: CipSoft's recording is a stranger's; ours says nothing.
- Baa'leal's soulfire now burns any human who greets him without the word (TibiaWiki's numbers: 1,500 fire damage over
  12.5 minutes): it can kill a low level. As TibiaWiki describes; the owner is told (LAUNCH-PLAN owner to-do).
