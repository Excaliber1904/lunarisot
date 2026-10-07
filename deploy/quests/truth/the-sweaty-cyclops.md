# The Sweaty Cyclops Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P1 / P0-C1 (carried: it shares the Friends and Traders Quest Log) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems |
| Walkthrough test | `deploy/tests/ft_cyclops.lua`; his trades once friends `ft_cyclops_trades.lua`; his CipSoft topics in the generated `n3_friends_and_traders.lua`; in `deploy/tests/quest-regression.ps1` as `ft` |
| Commit | see the register row |

## The Quest in Short

Big Ben, A Sweaty Cyclops in Ab'Dendriel (a smith in the tunnels under the town), forges equipment back into steel, but
only after a favour: three bast skirts (dropped by dworc venomsnipers) for his woman. Then he trades: a crown armor for a
piece of royal steel (Uth'Kean), a dragon shield for a piece of draconian steel (Uth'Lokr), a devil helmet for a piece of
hell steel (Za'Ralator), a giant sword for a huge chunk of crude iron (Uth'Prta), soul orbs for infernal bolts (3 each).
The steels are wanted by many addon quests. Free; no level (20+ recommended).

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | The Sweaty Cyclops (Friends and Traders) | a metal ("uth'lokr"), "yes", "yes" | "bast skirt", "yes" with 3 bast skirts (2) |

## NPCs and Keywords

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| A Sweaty Cyclops | 32697,31674,3 | "uth'lokr" -> "Firy steel it is. ... Li'l one want to trade?"; "yes" -> "Wait. Me work no cheap is. Do favour for me first, yes?"; "yes" -> "Me need gift for woman. ... Bring three okay? Me wait."; "bast skirt" -> "Lil' one bring three bast skirts?"; "yes" -> "Good good! Woman happy will be. Now me happy too and help you." (TW spoiler) | 3 bast skirts (3560) taken |
| | | the trades: "uth'kean", "uth'lokr", "za'ralator", "uth'prta" (their lines: CipSoft and TW), "yes" -> "Cling clang!"; "soul orb" -> "Uh. Me can make some nasty lil' bolt from soul orbs. Lil' one want to trade all?", "yes" -> "Cling clang!" or "No can do. Make some room in your inventory first." (TW spoiler); "no" -> "Silly li'l one you are." (TW transcript) | crown armor 3381 -> 5887; dragon shield 3416 -> 5889; devil helmet 3356 -> 5888; giant sword 3281 -> 5892; soul orb 5944 -> 3 infernal bolts 6528 |
| | | greeting "Hum Humm! Welcume here li'l \<name\>.", goodbye "Good bye li'l one.", his topics (steel, forge, ancient steel, the ancient metals, races, places, the swords) (CipSoft) | |

## Quest Log

| Mission | Value | Text |
|---|---|---|
| Friends and Traders: The Sweaty Cyclops | 1 | Big Ben, the cyclops in Ab'Dendriel sends you to bring him 3 bast skirts for his woman. After this he will help you to forge different steel. |
| | 2 | Big Ben, the cyclops in Ab'Dendriel will help you to forge different steel now. Just ask him if you need something. |

OTServBR's texts (TibiaWiki quotes none). "Friends and Traders" is never marked completed (`QuestLogNeverCompleted`).

## Items and Positions

Bast skirt 3560, crown armor 3381, dragon shield 3416, devil helmet 3356, giant sword 3281, soul orb 5944; pieces of
royal 5887, hell 5888 and draconian 5889 steel, huge chunk of crude iron 5892, infernal bolt 6528 (0.90 oz; soul orb
0.20 oz). No map items.

## Creatures and Bosses

Dworc venomsnipers drop the bast skirts. None at his place.

## Rewards

The forging trades. No item for the favour itself.

## Gates and Timers

None. The infernal bolts: he wants room for the bolts and does not count the orbs he takes (TibiaWiki: 2,900 oz for
1,000 orbs; "just assume each bolt weighs exactly 1 oz").

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Sweaty Cyclops Quest/Spoiler" | 1063464, 2024-06-06 | the favour, the trades, the soul orbs and the capacity rule |
| TibiaWiki "Infernal Bolt", "Soul Orb" | 1195109 (2026-07-09), 2025 | 3 infernal bolts per soul orb |
| TibiaWiki "A Sweaty Cyclops/Transcripts" | 1055363, 2024-03-11 | his topics, "no" |
| CipSoft transcript (s2ward, `deploy/n3/src/friends_traders/A_Sweaty_Cyclops.txt`) | 2024-10 | his topics, greeting, goodbye (the same as TW's transcript) |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| **Each soul orb made 100 infernal bolts (1 in 100: 200)**: TibiaWiki gives 3; no capacity check (orbs taken, bolts dropped) | `npc/a_sweaty_cyclops.lua` | fixed: 3 each, CipSoft's capacity rule and line |
| No "bast skirt" keyword: TibiaWiki's walkthrough (say "bast skirt") got no answer; only "uth'lokr" again worked | `npc/a_sweaty_cyclops.lua` | fixed |
| Only Uth'Lokr asked for the favour; the other metals were silent before it | `npc/a_sweaty_cyclops.lua` | fixed: every metal answers and asks for the favour on "yes" (CipSoft's pattern) |
| "no" to his questions got no answer | `npc/a_sweaty_cyclops.lua` | fixed: "Silly li'l one you are." (TW) |
| His topics: Uth'Amon and Uth'Maer swapped, "steel" answered with the ancient steels, forge/ancient steel/Uth'Morc/races missing, "lil'" for CipSoft's "li'l" | `npc/a_sweaty_cyclops.lua` | fixed by N3 (`deploy/n3/p0c1_build.php friends`) |
| His weapon questions ("Do li'l one want to trade a dragon shield?", six more; our N3 lines) left the trade he asked about before open: "uth'kean", "dragon shield", "yes" took the crown armor; a "yes" without the item left his question open too (the batch's adversarial review, M2) | `npc/a_sweaty_cyclops.lua` | fixed: each weapon question replaces the trade question and takes nothing (TibiaWiki: "he will not accept these items"), "no" answers as to his other questions, a failed "yes" ends the question; test `ft_cyclops_trades` |
| He forged the helmet (armor, shield, sword) the player wore before a spare in the backpack (review M3) | `npc/a_sweaty_cyclops.lua` | fixed: the backpack first; test `ft_cyclops_trades` |
| Soul orbs: bolts could fall on the floor (capacity checked, free slots not); from 21,846 orbs his capacity rule read the bolts' count as 16 bits (review M1) | `npc/a_sweaty_cyclops.lua` | fixed: a free slot for every stack of 100 bolts, the weight per bolt times the bolts; test `ft_cyclops_trades` |
| "bast skirts" and "soul orbs" (the plurals of his own questions) got no answer (review L9) | `npc/a_sweaty_cyclops.lua` | fixed; test `ft_cyclops_trades` |
| "gear whell" (typo) for the gear wheel trade, which belongs to The Hidden City of Beregar ("Going Down", 3 iron ores) | `npc/a_sweaty_cyclops.lua` | left for that quest's batch (LAUNCH-PLAN finding): fixing the word alone would open an ungated trade |

## Open Questions

- What he says to a metal word while the favour is taken but the skirts not brought: ours asks for the skirts ("Lil'
  one bring three bast skirts?", TibiaWiki's line for "bast skirt").
- His reply to "yes" without the skirts ("Lil' one bring three bast skirts.") and without the item for a trade (none) are
  OTServBR's; no source records them.
- His answer to "yes" after a weapon question: TibiaWiki only says "he will not accept these items saying that they are
  not what he is looking for" (no exact line); ours says nothing.
- With soul orbs but no room his line is CipSoft's capacity line for both (capacity, slots).
