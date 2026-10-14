# Dream Warden Outfits: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: the Dream Warden Outfits Quest (this batch: Eruaran's two addons, kept for the base outfit; the base outfit itself: P0-G2, owner D-RS1) |
| Tier, batch | P0 / P0-G (Roshamuul repair), then P0-G2 |
| Chat, date | quest lane 1, 2026-10-08 |
| Static check | `tools/quest-audit`: see the commit's lines |
| Walkthrough tests | `deploy/tests/rs5_eruaran.lua` (Eruaran's outfit talk and the addons kept), `n3_roshamuul_eruaran.lua` (his CipSoft lines) (`quest-regression.ps1` row `rs`) |
| Commits | see the register row |

## The Quest in Short

The Dream Warden outfit (looks 577 male, 578 female; premium; TibiaWiki "Dream Warden Outfits", 10.30) is given by
Eruaran in Upper Roshamuul. The base outfit needs four Roshamuul Quest missions; the first addon a dream warden mask
(a Roshamuul Prison boss drop), the second a dream warden claw (an Unrealized Dream at the Dreamcatcher, or
Gaz'haragoth), and the claw only after the mask. Both addons: the achievement Dream Warden (id 347, 5 points).

## Steps

| # | Step | Needs | Gives | This batch? |
|---|---|---|---|---|
| 1 | Base outfit | A Cup of Tea, Ancient Dreams, Waters of Life (Morax), Mend What's Broken (Dream Butterfly) | the outfit | **P0-G2, done:** "base" gives both looks with the addons he kept ("Receive the base outfit, Player."); without the four "you have to prove yourself worthy" (CipSoft's); the outfit had: "You already have the dream warden outfit, Player." (ours). The marks: A Cup of Tea done, Ancient Dreams handed in once, Waters of Life told to Morax, Mend What's Broken reported once (`RS.dreamWardenWorthy`) |
| 2 | Addon 1 | a dream warden mask (20276) | the mask | yes: Eruaran takes the mask and keeps the addon for the player (below) |
| 3 | Addon 2 | addon 1 and a dream warden claw (20275) | the claw | yes, the same way |
| 4 | Achievement Dream Warden | the outfit with both addons | 5 points | **P0-G2, done:** with the base outfit and both addons, whichever comes last (`RS.checkDreamWarden`) |

**Canary and the addons before the base:** Canary keeps an outfit as one entry with its addons, and an addon given
makes the entry, so it would give the base outfit too (`Player::addOutfit`, `Player::canWear`: any entry can be worn).
The base outfit's missions are P0-G2's (owner D-RS1). So Eruaran takes the mask (or the claw) and keeps the addon on
the player (`Storage.Quest.U10_30.DreamWardenOutfits.Mask` 44411, `.Claw` 44412), and P0-G2 gives the addons with the
base outfit. In real Tibia an addon without its outfit cannot be worn either. A player who has the base outfit already
(from P0-G2, or a gamemaster) gets the addon at once too, on both looks (`RS.dreamWardenAddon`: "given"); staff, who
can wear every outfit, count only what they handed in. **The owner kept it so (2026-10-08)** (the alternative was: the first
addon gives the base outfit too).

## NPCs and Keywords

Lines are copied from CipSoft's transcript by script (`deploy/n3/src/roshamuul/Eruaran.txt`), never retyped.

| NPC | Position (ours) | Source | This batch |
|---|---|---|---|
| Eruaran | 33618,32372,5 (TibiaWiki: 131.88,126.113,5 = 33624,32369,5; our map's Dreamcatcher room) | s2ward `Roshamuul/Eruaran.txt` | "outfit", its "yes" and "no", "base", "claw", "mask" as CipSoft's ("dream warden mask" works as "mask"); ours: the claw before the mask ("The claw comes after the mask. Bring me a dream warden {mask} first.") and an addon a player has already (OTServBR's line without its "son") |

## Items

| What | Item id | From (real Tibia) |
|---|---|---|
| dream warden mask | 20276 | Gaz'haragoth, Horadron, Omrafir, Prince Drazzak, Terofar, Zavarash (TibiaWiki) |
| dream warden claw | 20275 | an Unrealized Dream (20264) used at the Dreamcatcher, or Gaz'haragoth |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| the mask's flag on storage 30043, Frosty's bright percht sleigh's (`frosty.lua`): a player who took the mask addon could never get that sleigh ("You already have this sleigh!"), and one with the sleigh was told they had the mask addon already | `npc/eruaran.lua` | the addons on keys of their own (44411, 44412) |
| each addon given at once, for the male look only (577 twice), so the outfit came with it for men, not for women | `npc/eruaran.lua` | kept for the base outfit (above) |
| the claw before the mask | `npc/eruaran.lua` | the mask first (TibiaWiki's spoiler) |
| OTServBR's lines ("To achieve the first dream addon...") | `npc/eruaran.lua` | CipSoft's |

## Open Questions

- The addons before the base outfit (above): kept as built (the owner, 2026-10-08).
- Eruaran's answers when a player has the addon already, or brings the claw before the mask: no source has them (ours,
  above).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Dream Warden Outfits Quest/Spoiler" | rev 975024, 2022-10-18 | the steps |
| TibiaWiki "Dream Warden Outfits", "Dream Warden" (achievement), "Dream Warden Mask", "Dream Warden Claw", "Unrealized Dream" | 2021-2025 (rev 1099570, 846242, 1115315, 1077951, 1077953) | looks, achievement, drops |
| TibiaWiki "Eruaran" | rev 1116825, 2025-07-26 | his place, his sounds |
| s2ward/tibia `data/npcs/text/Roshamuul/Eruaran.txt` | main, fetched 2026-10-07 | CipSoft's lines |
