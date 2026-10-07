# The Mermaid Marina Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P2 / P0-C1 (carried: it shares the Friends and Traders Quest Log) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/ft_marina.lua`; her CipSoft topics in the generated `n3_friends_and_traders.lua`; in `deploy/tests/quest-regression.ps1` as `ft` |
| Commit | see the register row |

## The Quest in Short

Marina, the vain mermaid on Meriana (Shattered Isles), makes a spool of yarn from 10 pieces of spider silk once the
human has flattered her twice and brought her 50 honeycombs (wasps and bears carry them). The yarn is wanted by the
Barbarian, Summoner/Mage and Assassin addons. Premium; no level (10+ recommended).

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | The Mermaid Marina (Friends and Traders) | "silk yarn" (any "yarn"), "yes", "yes" | "50 honeycombs", "yes" with 50 honeycombs (2) |

## NPCs and Keywords

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Marina | 32329,32528,7 | "silk yarn" -> "Um. You mean, you really want me to touch that gooey spider silk just because you need yarn? Well... do you think that I'm pretty?"; "yes" -> "Well, everyone would say that in your position. ...?"; "yes" -> "<giggles> It's funny how easy it is ... bring me 50 honeycombs and worship my beauty a little more, then we will see."; "50 honeycombs" -> "Did you bring me the 50 honeycombs I requested and do you absolutely admire my beauty?"; "yes" -> "Oh goodie! Thank you! ... From now on, if you bring me 10 pieces of spider silk, I will create one spool of yarn." (TW spoiler) | 50 honeycombs (5902) taken |
| | | after: "yarn" -> "Okay... a deal is a deal, would you like me to create a spool of yarn from 10 pieces of spider silk?"; "yes" -> "Ew... gooey... there you go." (TW) or "Well, if you want something, you should at least bring the required amount of ingredients." (CipSoft); "silk" -> "Spider silk? I used to make yarn from spider silk when I was young - ..."; "honeycomb" -> "Yummy. Honey is sweet, just like me. ..." (CipSoft) | 10 spider silk (5879) -> spool of yarn (5886) |
| | | greeting "Oh, hello \<name\>. A visitor, how nice!", goodbye "Bye for now, \<name\>.", her topics (CipSoft) | |

## Quest Log

| Mission | Value | Text |
|---|---|---|
| Friends and Traders: The Mermaid Marina | 1 | Marina, the mermaid north of Sabrehaven sends you to bring her 50 honeycombs. After this she will help you create spool of yarn. |
| | 2 | Marina, the mermaid north of Sabrehaven will help you to create a spool of yarn from 10 pieces of spider silk. Just ask her if you need something. |

OTServBR's texts. TibiaWiki's quest infobox names no Quest Log, but its "Friends and Traders" article lists this quest
under that log; kept as it is.

## Items and Positions

Honeycomb 5902, spider silk 5879, spool of yarn 5886. No map items.

## Creatures and Bosses

Wasps and bears (honeycombs); giant spiders and others (spider silk). None at her place that matter (a crimson frog and a
tiger nine squares away).

## Rewards

The yarn trade.

## Gates and Timers

Premium (everyone here). Meriana's own access (The Shattered Isles) is a separate quest.

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Mermaid Marina Quest/Spoiler" | 435670, 2012-04-28 | every quest line |
| TibiaWiki "Friends and Traders", "Spool of Yarn", "Honeycomb" | 2016-2025 | the log, the items |
| CipSoft transcript (s2ward, `deploy/n3/src/friends_traders/Marina.txt`) | 2024-10 | "yarn", "silk", "honeycomb", the missing-silk line, her topics and goodbye |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| "silk" alone started the quest or the deal (CipSoft: her own answer; "yarn" asks) | `npc/marina.lua` | fixed |
| "honeycomb" outside the quest's step got no answer | `npc/marina.lua` | fixed: CipSoft's line |
| "yes" without spider silk: "You don't have the required items." | `npc/marina.lua` | fixed: CipSoft's line |
| She had only one of her CipSoft topics ("mermaid comb") | `npc/marina.lua` | added by N3; the date, Striker and the turtles stay with The Shattered Isles' code |
| Her topic words (our N3 lines) caught the answers a player types: "yes, you are pretty" got her "pretty" line, "yes, I admire your beauty" her "beauty" line, her own highlighted "10 pieces of spider silk" her "spider" line (the batch's adversarial review, L2) | `npc/marina.lua` | fixed: an answer to her open question and her spider silk go to the quest first; test `ft_marina_answers` |
| An answer with her own quest words in it was not an answer either: "yes, here are the honeycombs" asked her question again, "yes, here is the spider silk" gave her silk line and dropped the deal (the second review of the fixes) | `npc/marina.lua` | fixed: a "yes" while her question is open is her quest's yes; test `ft_marina_answers` |

## Open Questions

- "You don't have enough honey." (a "yes" without the honeycombs) is OTServBR's; no source records it.
