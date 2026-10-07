# The Postman Missions Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-C2 |
| Chat, date | quest lane 2, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/pm_full.lua` (Bot Tester 1, the ten missions, real passages), with `p0e2_postman.lua` (mission 7's measurements, P0-E2); in `deploy/tests/quest-regression.ps1` as `pm` |
| Commit | see the register row |

## The Quest in Short

Kevin Postner (the Postmaster's Guild headquarters, 32568,32018,6) gives ten missions across Tibia. The
player rises from guild member to Assistant Postman, Postman, Grand Postman, Grand Postman for Special Operations and
Archpostman. Rewards: letters for 5 and parcels for 10 gold at every post officer (Assistant Postman and up), 10 gold
off every boat passage (Grand Postman), the post officer's hat, the post horn, the royal mailboxes, the achievement
Archpostman. Level 0 required, 25 recommended.

## Missions (TibiaWiki "The Postman Missions Quest/Spoiler", revision 1108605)

| # | Done when |
|---|---|
| 1 | four passages, in order: Captain Bluebear Thais-Carlin, Uzon to Edron, Captain Seahorse Edron-Venore, Brodrosch Kazordoon-Cormaya (each counted only on arrival) |
| 2 | the jammed mailbox on Folda (32013,31562,4, action id 100) fixed with a crowbar; Kevin: the title Assistant Postman |
| 3 | the bill (3216) to A Strange Fellow (Venore): four "hat"s reveal David Brassacres, "bill", "yes" |
| 4 | 20 bones (3115, "like the one in my room"), one at a time or all at once; Kevin: "advancement", the title Postman and the post officer's hat (3576) |
| 5 | the present (3218) from the chest behind Kevin's lower right door (uid 3116) to Dermot (Fibula) |
| 6 | the uniforms: Hugo, Kevin, Talphion's five answers, Queen Eloise, Noodles' sniffing (the hated smell picked at the first "Do you like that?"), Hugo; Kevin: the title Grand Postman |
| 7 | the six measurements (P0-E2: any order) |
| 8 | Waldo's posthorn (3219) from his body (uid 3118); Kevin: the title Grand Postman for Special Operations and the post horn (2957) |
| 9 | the letterbag (3217) from the chest behind the lower left door (uid 3120) into Santa Claus' mailbox (action id 101): it becomes a red bag |
| 10 | the letter (3220) to Markwin (Mintwallin), taken only when the player has it; Kevin: the title Archpostman, the achievement and the royal mailboxes' key |

## NPCs and Lines

CipSoft's transcripts (s2ward `Kazordoon/Kevin.txt`, `Venore/A_Strange_Fellow.txt`, `Thais/Mintwallin/Markwin.txt`) and
TibiaWiki's spoiler; every line in the changed files comes from them.

| NPC | Changed |
|---|---|
| Kevin | one ordered answer list (most advanced state first): no item twice, no step back; mission 2's step only after the player's "yes"; bones one at a time and "all"; the post horn; CipSoft's greeting, goodbye, "job", "guild", "member", "name", "wally", "branch", "special operations", "academy", "first dragon", "advancement" refusal, the final "mission" line |
| A Strange Fellow | CipSoft's greeting (it was the first "hat" answer), four "hat"s, the bill only after his question, his lines outside the mission |
| Noodles | the three smells in any order; the hated one picked per character (storage BonesBrought 40201 / NoodlesDislikes 40202: free keys checked in both databases) |
| Markwin | his eight bodyguards the first time (4 archers, 2 guards, 2 mages, TibiaWiki; OTServBR summoned nine of any kind), CipSoft's greetings, the letter only with the letter |
| Talphion, Hugo | "dress patterns" (TibiaWiki's plural) too; Talphion's "MACHINEHALL" |
| Captain Bluebear, Uzon, Captain Seahorse, Brodrosch | the passage counted on arrival (`ThePostmanMissions.passage`): a refused trip counted, and saying "cormaya" to Brodrosch counted without a trip |
| Karith (Yalahar) | the Grand Postman's 10 gold off his passages, in his questions too (TibiaWiki "Boat": every passage) |
| 20 post officers | `ThePostmanMissions.postOffice`: a member's window sells letters for 5 and parcels for 10 gold (8 and 15 otherwise); Nelly and Rock in a Hard Place in their post category windows; Elgar and Murim sell nothing at all (recorded) |

## Items and Positions

| What | Id | Where | Does |
|---|---|---|---|
| Kevin's doors | quest doors | 32569,32023,6 (lower right: Mission05), 32567,32023,6 (lower left: Mission09) | the keys were swapped with the chests (`startup/tables/door_quest.lua`) |
| Rascacoon's royal mailbox door | quest door | 33744,31322,7 | added to the royal mailboxes' doors (TibiaWiki "Mailbox") |
| Present / letterbag chests | 2472 | 32569,32024,6 (uid 3116) / 32567,32024,6 (uid 3120) | `quest_system2.lua` (they were swapped) |
| Post horn | 2957 | | plays the green sound (`music.lua`); 3252 is the Horn of Sundering |

## Our Code Compared

| Difference | Done |
|---|---|
| Kevin's list fell through to older missions: another bill, present, letterbag or letter at each "mission", "yes"; missions 5 and 6 went back to the start | fixed |
| Mission 2's step was set before the player's "yes" (a goodbye at that question left Kevin silent for good) | fixed |
| Every bone and big bone taken at once | fixed: 3115 only, exactly the missing ones |
| The horn of sundering given as the post horn | fixed |
| The present's and the letterbag's chests and doors swapped | fixed |
| Passages counted without a trip | fixed |
| A Strange Fellow took the bill at any "yes"; five "hat"s needed | fixed |
| Noodles only in OTServBR's order | fixed |
| Markwin took no letter; nine random bodyguards | fixed |
| Post officers' member prices never applied; Karith had no discount | fixed (also Nelly's "post stuff" and Rock in a Hard Place's "post things" windows) |
| Karith took no notice of a fight's blood stains or the three seconds between trips | fixed (StdModule.travel's checks) |
| Characters the old Kevin sent back (mission 5 given again during mission 6, mission 9 during mission 10) | put right at their next "mission" (review, 2026-10-07) |
| Kevin was silent at "mission" during a mission, and at "yes" without the bone or the posthorn | OTServBR's own lines ("First you need to complete your current mission.", "You don't have it..."): no source for CipSoft's |
| The Quest Log (catalog 024): mission 7's state 7 showed nothing, wrong period texts | fixed (texts in CipSoft's style, marked ours) |

## Open Questions

- **Decided (owner, 2026-10-07: D-C2.4):** the Hall of Fame named this quest's entry "Grand Postman" though it counts
  Rank 5, Archpostman, the last rank (Grand Postman is rank 3); renamed "Archpostman" in da6f277d
  (`server/data/libs/systems/hall_of_fame.lua`, the page's sentence in
  `website/plugins/lunaris-rankings/pages/halloffame.php`), test `pm_hall_of_fame`.
- Not checked in this batch (recorded): Wally's and Olrik's other hints, Markwin's goodbye burning the player (OTServBR's)
  and his other topics, Kevin's remaining plain topics.
- Recorded from the review (2026-10-07): Elgar's and Murim's windows sell nothing to anyone (their files have no
  `onBuyItem`; older than this batch); the new keys BonesBrought and NoodlesDislikes sit in the quest's own storage block
  (40201, 40202; free in both databases), as other quest fixes do, not in Storage.LunarisOT; the member windows of Nelly
  and Rock in a Hard Place were checked by reading, not by a bot.
- Lines of ours: the Quest Log texts of catalog 024 that changed (CipSoft's are not known), and the two OTServBR lines
  kept for Kevin: approved by the owner, 2026-10-07 (D-C2.3).
