# Makeshift Warrior Outfits Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> (this batch) |
| Tier, batch | P0 / P0-H1 |
| Chat, date | quest lane 1, 2026-10-14 |
| Static check | `tools/quest-audit`: 0 new problems; no known lines for this quest |
| Walkthrough test | `deploy/tests/mw1_makeshift.lua` (regression row `dd`) |
| Commit | none needed: the code matches the sources (the test is in this batch's Dangerous Depths commit) |

## The Quest in Short

Three items dropped by Dangerous Depths' warzone bosses make the outfit and its two addons when used (TibiaWiki's
spoiler): the plan for a makeshift armour (The Baron from Below, Warzone 4) the outfit, the crude wood planks (The
Duke of the Depths, Warzone 6) the first addon (shield and weapon), the tinged pot (The Count of the Core, Warzone 5)
the second addon (the pot as a helmet); the Ancient Spawn of Morgathla drops all three. The full outfit gives the
achievement Cobbled and Patched. No NPC and no Quest Log entry (none in real Tibia either).

## Items, Lines and Rewards

| Item | Id | Dropped by (our loot) | Use | Server message (TibiaWiki, word for word) |
|---|---|---|---|---|
| plan for a makeshift armour | 27655 | The Baron from Below (1%), Ancient Spawn of Morgathla | the outfit (male 1042, female 1043) | By using the plan you knock together a makeshift armour out of wooden planks, rusty nails and leather rags. |
| crude wood planks | 27657 | The Duke of the Depths (1%), Ancient Spawn of Morgathla | addon 1 | You use the wooden planks to knock up a makeshift shield and weapon. |
| tinged pot | 27656 | The Count of the Core (1.69%), Ancient Spawn of Morgathla | addon 2 | You use the tinged pot as a makeshift helmet. |

An addon item before the outfit: "You need the outfit for this part." (kept); an addon already owned: "You already own
this outfit part." (kept); a free account: refused (the outfit is premium; our `freePremium` makes every account
premium). The item is used up. Both addons: Cobbled and Patched (grade 2, 6 points).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Makeshift Warrior Outfits Quest/Spoiler" | as of 2026-10-14 (copy `deploy/n3/src/gnomes/Makeshift_Warrior_Outfits_Quest_Spoiler_EN.wiki`) | the items, the bosses, the messages, the achievement |

## Our Code Compared

`data/scripts/actions/items/usable_outfit_items.lua` (Canary's shared outfit items) and the bosses' loot: as the
source says; nothing changed. The drop chances are OTServBR's (no source on hand gives them).

## Open Questions

- A Baron killed while hungry (The Hungry Baron from Below) drops nothing: that form's loot is empty (tracker finding,
  with Dangerous Depths' boss fights).
- The Ancient Spawn of Morgathla's fight is not built (its own batch): until then the three items come from the three
  warzone bosses only.
