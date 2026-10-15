# Grimvale Quest (The Curse Spreads): Truth Sheet

<!-- Written 2026-10-15 for playtest chat A (part A4) from the template deploy/quests/truth/TEMPLATE.md: the research by a
subagent of the chat (its draft), then the chat's own checks and the fixes (the "Done" column of Our Code Compared).
Scope: the mission "The Curse Spreads" only; the Grimvale Quest's other missions (The Curse of the Full Moon, An Ancient
Feud, Paradise Lost) are named where they touch it. Every NPC line quoted below was copied by script from the downloaded
sources (kept in the chat's scratchpad; their revisions and hashes in Sources); lines read from screenshots are marked
"(screenshot)". Facts are real Tibia at 15.11 (builds up to 14 Oct 2025): every TibiaWiki EN page used is a revision
from before that date unless marked, and TibiaWiki BR's quest page is used at rev 423388 (2025-03-28); its later
revisions change only one map floor in this mission. Where this sheet says "verified" it was checked against a source
or our map by a tool; "inferred" marks a conclusion the sources do not state. -->

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md` "Grimvale Quest (top-40 #28)": PARTIAL, with The Curse Spreads VERIFIED (2026-10-15: `cs8_full` passed, 51 checks); An Ancient Feud still to verify the lane way, Paradise Lost not built |
| Tier, batch | P1 / PAR (effort L) |
| Chat, date | playtest chat A (part A4; the research by its subagent), 2026-10-15 |
| Static check | `tools/quest-audit`: before, one problem for this mission (`logs/quest-audit-20261014/problems.tsv`:117, `pitfall-use-target` on the golden symbol of Suon 27499, tracker finding (117)); after A4 (2026-10-15, `logs/quest-audit-20261015/report.md`): that line gone; one line accepted in the baseline, `pitfall-handin-kept` on Milos' notes (they stay: D-CS8, the owner) |
| Walkthrough test | `deploy/tests/cs8_full.lua` (the whole mission, the Quest Log and its message at every step: 51 checks, passed 2026-10-15 07:45, `logs/quest-regression-20261015-072913`), with the step tests `cs1_start`, `cs2_notes`, `cs3_brew`, `cs4_cormaya`, `cs5_alphas`, `cs6_alpha_kill`, `cs7_startup`, the real-client tests `cs9_symbol_setup` / `_middle` / `_check` (the symbol and the tablet used by a client), the N3 test `n3_curse_spreads`; in `deploy/tests/quest-regression.ps1` as `cs`; the rules in LuaJIT: `pa4_cs_logic` (tools-suite) |
| Commit | built in fa4a17f9 (2026-10-04, game content chat); verified and fixed in playtest chat A's A4 commit (the register row names it) |

## The Quest in Short

The Curse Spreads is one of the Grimvale Quest's missions; TibiaWiki's spoiler says the missions are "independent from
each other" and The Curse Spreads "can be started at any time" (rev 1103828). The were-sickness has reached Edron and
Cormaya. Daniel Steelsoul (Edron castle) sends the player to the Magic Academy, where Milos asks the player to find his
four old notes; with them he hands over crimson nightshade blossoms and a stone tablet with ley lines. Gold and
silver nuggets mined in the Corym mines under the Venore swamps, ground two floors below Milos, and shadow bite berries
from a plant under Edron go with the blossoms into the north alchemical apparatus of Sinclair's laboratory: the nightshade
distillate, which Daniel takes ("potion"). In Cormaya Yoem suspects the ground water; the lever riddle of the Moonshadow
Temple (Grimvale dungeon) opens the mystic flame of the Last Sanctum, whose basin shows where the water is tainted. Milos
gives his golden symbol of Suon; used beside the dark stone totems at the three ley lines' sources (Krailos, Banuta,
Vengoth) it lifts the curse, and the basin turns clean. Daniel then asks for the five alpha leaders (Bloodback, Darkfang,
Sharpclaw under Edron; Shadowpelt, Black Vixen in the Last Sanctum; each fought alone, every 20 hours) and rewards them with
the Foxtail Amulet; from then on the two death portals link the caves. The achievement Over the Moon needs this mission and
The Curse of the Full Moon (TibiaWiki EN and BR). Premium. Level: none required (TibiaWiki EN infobox `lvl = 0`,
`lvlrec = 100`; TibiaWiki BR's infobox `lvl = 0`, `lvlreq = 200`). TibiaWiki BR starts the mission at Maeryn on Grimvale ("Hi - The Curse
Spreads - Yes"), TibiaWiki EN at Daniel; CipSoft's transcripts (s2ward) hold both NPCs' lines.

## Missions

The Grimvale Quest's missions (TibiaWiki EN, rev 1103828): The Curse of the Full Moon (Grimvale, monthly; not tracked on
our server, design finding 1), **The Curse Spreads** (this sheet), An Ancient Feud (built 2026-10-02), Paradise Lost (13.20;
not built). The Curse Spreads, step by step (TibiaWiki EN "Grimvale Quest/Spoiler" rev 1103828 = EN; TibiaWiki BR
"Grimvale Quest" rev 423388 = BR; CipSoft's transcripts, s2ward commit 8824eb38 = C):

| # | Step | Starts with | Done when |
|---|---|---|---|
| 0 | (BR only) Maeryn, Grimvale (33331,31687,7 BR) | "The Curse Spreads" (C's keyword: "spread") | "yes": she sends the player to Daniel Steelsoul (C, BR). EN does not have this step |
| 1 | Daniel Steelsoul, Edron castle | "curse" (EN; C: "Curse / Moon / Were"; BR: "The Curse Spreads") | "yes" to his question: visit the Magic Academy (C, EN, BR) |
| 2 | Milos, academy north-west tower, 4 floors up | "curse" (EN; BR: "The Curse Spreads", then "Ley") | he asks for his old notes (EN, BR) |
| 3 | The four notes | the bookcases of the central tower (+4: gold parchment; +3: silver and shadow bite parchments) and a box near Puffels (south tower, floor -1) | each found: "You have found a piece of parchment." (screenshots EN and BR) / "You have found hastily scribbled note." (screenshot BR) |
| 4 | Milos | "notes" (EN) / "The Curse Spreads" (BR), then "Ingredients", "Crimson" (BR) | crimson nightshade blossoms and the stone tablet with ley lines given (EN, BR). No source says he takes the notes (owner D-CS8, 2026-10-14: the player keeps them) |
| 5 | Ingredients | Corym mines (Hidden Threats access): a pick on gold nuggets (floor -5) and silver nuggets (floor -6); the wooden grinder two floors below Milos; a shadow bite plant (Edron lycanthrope cave floor -2, or Edron Earth Elemental cave floor -2) | gold and silver dust, shadow bite berries (EN, BR). BR: mining only during this mission; mining gold shows "Your questlog has been updated." (screenshot BR) |
| 5a | (BR only) Milos | "Curse" after grinding | his brewing instructions (BR line below) |
| 6 | The north alchemical apparatus in Sinclair's lab (central tower) | crimson blossoms, silver dust, gold dust, berries, in this order (EN, BR, Milos' "brew" C) | the nightshade distillate, with four messages (screenshots EN, BR) |
| 7 | Daniel | "potion" (EN, BR) | he takes the distillate and sends the player to Yoem (EN, BR) |
| 8 | Yoem, Cormaya village | "curse" (EN, BR; C: "lycanthropy / were / curse") | investigate the tunnels in the east (C, EN, BR) |
| 9 | The Moonshadow Temple, Grimvale dungeon floor -4 (z11) | five levers: the white tiles into a V (rows 1,2,3,2,1), then any lever | "*click*" (sound), a light from the roof, the tiles back on the top row (EN, picture EN); BR counts this task under The Curse of the Full Moon ("Moonshadow") and says it can be done on any day |
| 10 | The Last Sanctum (Cormaya, east tunnels, z9) | the mystic flame among the mirrors (only after step 9) | "In the Moonshadow Temple you proved to be worthy. ..." (TibiaWiki "Last Sanctum"); down the ramp to the basin (z10): "The clean water changes ..." (EN); BR: "seu quest log será atualizado" |
| 11 | Yoem | "curse" | ask at the Magic Academy (C, EN, BR) |
| 12 | Milos | "curse" | the golden symbol of Suon given (EN, BR) |
| 13 | The three dark stone totems | the symbol *used next to* each totem (EN: "after using the Suon Symbol next to a totem"; BR: "usar o Golden Symbol of Suon próxima a eles"; the item has no "use with" in the client) | "You remove the curse that was put on this statue." each (EN, screenshot EN); BR: a holy cross effect on the player. The stone tablet used there: "This location is the source of a ley line." (screenshots BR) |
| 14 | The basin again | entering it with the three totems done | "The water that flows into the basin stays fresh and clean now. ..." (EN, screenshot EN); BR: quest log updated |
| 15 | Yoem | "curse" | tell Daniel (C, EN, BR) |
| 16 | Daniel | "curse" (C, BR) | kill the five alpha leaders (C, BR) |
| 17 | The alpha leaders | earth portals in both caves | each killed, alone, every 20 hours (EN; boss pages) |
| 18 | Daniel | "curse" (C, BR) | the Foxtail Amulet ("Please take this pendant in return"); the death portals usable (EN, BR); afterwards "curse/moon/were": his thanks (C) |

## NPCs and Keywords

Positions: CipSoft's own data in our 15.11 client (`client/assets/map-6f8e295d….dat`, NPC list) first, then TibiaWiki EN
(`posx/posy`, 129.167 = 129*256+167) and BR, then our spawn (`world/otservbr-npc.xml`). Line references: C = s2ward file
and line, EN = spoiler line, BR = quest page rev 423388 line. Highlights: the words TibiaWiki EN's transcripts bold in
these lines (its mark for an NPC keyword highlight) are listed; s2ward strips them; BR's transcripts of this mission mark
none.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Maeryn | CipSoft's client NPC list has no Maeryn (searched by name and over the village box 33300-33380 x 31650-31720: only Cornell and Gladys; Owin is missing too); BR 33331,31687,7; ours 33331,31686,7 | "spread" (C, Maeryn.txt:71-73): "We tried to prevent this really hard. Cornell won't ferry anyone affected by the curse back to Edron. But somehow one or more cursed people must have slipped through the cracks. Now the curse reached Edron, maybe even Cormaya! ..." / "This is a catastrophe. Please talk to Daniel Steelsoul in Edron."; "spread" (C :84-86): the same first part, then "This is a catastrophe. I'm sure they need help in Edron but I can't leave Grimvale. The curse is very strong here and my people need me. Would you be willing to travel to Edron and aid them there?"; "no" (C :87-88): "I'm sad to hear that. Come back, if you change opinions."; "yes" (C :89-90): "Thank you so much! Please travel to Edron and talk to Daniel Steelsoul. I'm sure he can tell you more about the spreading of the curse.". BR quotes the question version for the player's "The Curse Spreads" (BR :245-252) | which version comes when is not recorded (C has both; see Open Questions). Ours since A4 (`CurseSpreads.onMaeryn`, "spread" or "spreads"): the question before the mission, "yes" / "no" to it (any other word drops it), the short pointer once the mission runs; her "yes" starts nothing (Daniel's question does, as on TibiaWiki EN). Before A4 she had no "spread", and her callback answered players who had not greeted her |
| Daniel Steelsoul | CipSoft 33191,31795,7; EN 33191,31795,7; BR 33190,31796,7; ours 33192,31796,7 (radius 1) | "Curse / Moon / Were" -> DQ (C :94-98 = EN :438-442 = BR :262-266), highlights {Grimvale}, {Maeryn} (EN :440); "yes" -> DY (C :100-102 = EN :444-446); "potion" with the distillate -> DP (EN :472-473 = BR :406-407), highlights {Cormaya}, {Yoem} (EN :473); after Cormaya "Curse" -> DA (C :104-105 = BR :482-483); with the five leaders "Curse" -> DR (C :107-109 = BR :580-582); after the quest "Curse / Moon / Were" -> DT (C :111-113); "Lion" (An Ancient Feud, C :115) | DP takes the distillate (EN: "Deliver the potion"); DR gives the Foxtail Amulet. No source records his answers between the steps, a "no" to his question, or "potion" without a distillate. BR's NPC page lists DT "before update 12.40" and leaves "after 12.40" empty; C's file holds DT next to "Lion" (12.40), so DT most likely still comes after 12.40 (inferred) |
| Milos | CipSoft 33259,31826,3 = EN; BR 33259,31825,3; ours 33259,31826,3 | before the mission, "curse / moon / werewolf" -> "We scholars call it the were-sickness or the Curse of the Full Moon, but whether it is a disease or a curse is still unclear. Some claim it is similar to a contagious malady, others take the view that it is a curse in the classical magical sense." (TibiaWiki BR "Milos" rev 391930); on Daniel's word "curse" -> M1 (EN :453-456 = BR :283-286; BR has "on a ley line, spells" with a comma, EN none), highlight {ley}; with the four notes "notes" (EN :463-465) or "The Curse Spreads" (BR :310-312) -> M2, highlights {ingredients}, {crimson}; "Ingredients" -> "Just have a look at my notes. The required components are listed there." (BR :313-314; C has this answer for "enhanced / potion", Milos.txt:48-49); after grinding "Curse" -> "Now you can brew a potion that might cure the ley line enhanced form of the curse. You have to distil the crimson nightshade first. You can use the alchemical devices in Sinclair's laboratory, here in the Academy. ..." / "Then you have to add the silver and gold powder, in this order! At last you add the Shadow Bite Berries." (BR :383-385); after Yoem's second answer "curse" -> M3 (EN :497-500); "curse / moon / werewolf" in an unrecorded later state -> "Well done! I hope this will assuage the impact of the curse on Edron and Cormaya." (C :46-47); plain topics "dust / powder", "gold / silver", "brew", "crimson", "ley", "yalahar", "yalahari", "zathroth" (C :36-56) | M2 gives 27465 and 27464; M3 gives 27499. "crimson": C and BR's NPC page end "'solanum coccinea'", BR's quest page "'solanacea coccinea'" (BR :317) |
| Yoem | CipSoft 33305,31966,7; EN 33305,31966,7; BR 33304,31965,7; ours 33304,31965,7 | "lycanthropy / were / curse" before Daniel sends the player -> "I guess, Daniel Steelsoul in Edron has a graver problem. Please visit him first." (C :11-12); then Y1 (C :16-18 = EN :481-483 = BR :418-420); after the basin Y2 (C :20 = EN :490 = BR :441); after the totems Y3 (C :22 = EN :507 = BR :472); also "news" -> "Yes, there is something very disturbing lately. I don't know whether you have ever heard something about the curse of lycanthropy.", "Daniel Steelsoul", "name", "job", "time", "offer / goods / ... / furniture / equipment" (C :3-24); greeting "Hello Player! Do you need some equipment for your house?", farewell "Good bye, Player." (C) | no highlights in EN's Yoem lines; his shop stays (C, BR's NPC page) |
| Sinclair | CipSoft 33268,31835,2 = EN; ours 33268,31835,2 (BR's quest page links his lab at z3: a slip) | "cure / distracted / potion" -> "So, Milos said that you may use my alchemical devices? Well, if Master Milos says so ... It's not that he asked me beforehand. But I don't want to be awkward. Feel free to use any alchemical apparatus you need. Just ... don't break something!" (C :45-46); "curse / moon / were" -> "I'm a scientist in the field of ecto-magical research and development. But curses are not my subject. Talk to Thomas, he might know something." (C :12-13) | flavour only. Ours since A4: both (N3, `deploy/n3/curse_spreads.json`); before, neither |
| Puffels | CipSoft 33269,31850,8 = EN; BR 33270,31848,8; ours 33267,31848,8 | "curse / moon / were" -> "I don't know. You could ask the oh-so-mighty Zoltan, though." (C :7-8) | the note's box stands in his room. Ours since A4: the same (N3, `deploy/n3/curse_spreads.json`); before, no such keyword |
| Cornell | CipSoft 33305,31720,7 (Edron), 33342,31692,7 (Grimvale); ours 33304,31720,7 and 33342,31691,7 | "passage" to Grimvale (EN, BR) | the way to the Moonshadow Temple |
| Black Bert | CipSoft 32339,32206,6; ours 32340,32206,6 | trade | CipSoft's 15.11 trade data (client `appearances-070306bc….dat`): sells 27370 3,000, 27371/27372/27443 1,500 each, 27444 10,000, 27445 7,000, 27461 15,000, 27464 8,000, 27465 7,000, 27499 10,000 gold; dusts, berries and the amulet: no NPC. Our `npc/black_bert.lua` matches. (TibiaWiki EN's "Nightshade Distillate" page says no NPC sells it: CipSoft's data wins) |

## Quest Log

No source records CipSoft's Quest Log texts for this mission (TibiaWiki EN infobox `log = yes`, no texts; TibiaWiki BR none;
searched both wikis). Known about the updates:

| When | "Your questlog has been updated." | Source |
|---|---|---|
| A pick on the gold nuggets in the Corym mines | yes | TibiaWiki BR screenshot "Goldennuggets.png" (2017-12-06): the message right after the pick |
| A pick on the silver nuggets | not visible (the screenshot shows only "You quarry some silver nuggets.") | TibiaWiki BR "Silvernuggets.png" |
| Reaching the tainted basin | yes ("seu quest log será atualizado") | BR rev 423388 :426 |
| Reaching the clean basin | yes | BR rev 423388 :457 |
| Every other step | not recorded | - |

The mission's name "The Curse Spreads" and the quest's "Grimvale Quest" are both wikis' names; whether CipSoft's log titles
the quest "Grimvale Quest" or "Grimvale" is not recorded. Ours: quest "Grimvale Quest" (catalog
`054_grimvale_quest.lua`:5), start key `GrimvaleQuest.Started` (45163) = 1, mission [3] "The Curse Spreads", key 45164,
values 1-12, texts `CurseSpreads.questLog`, all ours (D-CS17). Every stage change sends the message in our code (a quest
storage), after the NPC's answer since part A3. Before A4 the flags, bits and items (`CS.refresh`) rewrote the same value
and sent none, so the notes, the ingredients, the ritual, the totems and the leaders moved the Quest Log's text without
it. Since A4 `CS.refresh` sends it when the mission's text changed (`CS.logNow` before the change), and the brewing
step's text lists the four ingredients (no / yes / added), so the pick on the gold sends it as in real Tibia; the
silver (no source shows its message), the plant and the device's steps by the same rule (ours). The basin's line now
comes before its stage, so the message follows the line.

## Items and Positions

Ids from our `server/data/items/items.xml` and the client flags (`logs/quest-audit-20261014/map/appearances.tsv`, from the
15.11 client); positions on our map read with `tools/mapaudit` (FIND, DUMP, DUMPBOX, BOX on `otservbr.otbm`, 2026-10-15).
The active custom maps (lunaris-hall-of-phases near 33038-33102,33041-33094,11; real-roshamuul near 33670,32217,15, from
their spawn files) cover none of these places (inferred from their spawn areas).

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Piece of parchment (gold) | 27372 | a bookcase of the central tower, z3: the finder stands at 33267,31837,3 (TibiaWiki BR screenshot "The Curse Spreads Quest 1-3.png" matched to our bookcase layout; TibiaMaps marker 33267,31837,3), so one of the bookcases 33266-33268,31836 or 33266-33268,31838 | position Action on all 25 z3 bookcases (`curse_spreads.lua`:59-63) | "You have found a piece of parchment." (screenshots) |
| Piece of parchment (silver) | 27371 | z4: the finder at 33270,31834,4 (BR "1-1.png" + TibiaMaps 33270,31834,4): a bookcase 33269-33271,31833,4 | any of 28 z4 bookcases, the silver first | same message |
| Piece of parchment (shadow bite) | 27443 | z4: the finder at 33268,31831,4 (BR "1-2.png", TibiaWiki EN "Grimvale Nightshade Parchment.png" + TibiaMaps 33268,31831,4): a bookcase 33267-33269,31830,4 | any z4 bookcase, after the silver | same message |
| Hastily scribbled note | 27370 | inside a box near Puffels, south tower floor -1 (EN); the box at **33269,31844,8**: TibiaWiki BR "4 nota.png" (2017-11-10) matched to our room (big table 33267-33269 x 31846-31847, octagonal room, the box in the top row's east square); TibiaMaps marks the wall beside it, 33270,31844,8 | our box 2469, uid 45170, created at startup (our map has no box: white marble floor only); at 33270,31849,8 until A4, since on CipSoft's square 33269,31844,8 (`CS.POS.box`; the room's corner, no passage blocked: `tools/mapaudit` BOX 2026-10-15) | "You have found hastily scribbled note." (screenshot BR); its text = TibiaWiki's book page and s2ward's book (same words; s2ward has no blank lines) |
| Gold nugget (map) | 27488 | 33051,32084,12 and 33051,32085,12 (ours; EN 33052,32085,12; BR 33050,32086,12; TibiaMaps 33051,32085,12) | pick hook `onUsePick` | real message for gold not seen (the questlog message covered it); silver: "You quarry some silver nuggets." (screenshot BR) |
| Silver nugget (map) | 27489 | 33039,32036,13 and 33040,32036,13 (ours; EN and BR 33040,32036,13; TibiaMaps 33040,32037,13) | same | decoys in front of the Corym Ratter: ours three silver piles at 32997-32998,32019-32020,12 and no gold pile; EN names gold and silver nuggets there |
| Gold / silver nuggets | 27444 / 27445 (multiuse) | | | used on the grinder |
| Wooden grinder | 21573 (multiuse) | two floors below Milos (EN, BR); BR "Shimmeringdust.png" shows it inside the fenced gravel room, about two squares south-east of the player | created at 33259,31826,5 (`curse_spreads.lua`:65; our map has grinders only at 33689,32189,7 and 32012,32908,7) | "You grind the silver nuggets into fine, shimmering dust." (screenshot BR) |
| Gold / silver dust | 27446 / 27447 (multiuse) | | | ingredients |
| Shadow bite plant | 27459 (not walkable) | see the plant check below | Action by id (`curse_spreads_items.lua`:51-58) | "You pluck a tuft of shadow bite." (screenshot EN) |
| Shadow bite berries | 27460 (multiuse) | | | ingredient |
| Crimson nightshade blossoms | 27465 (multiuse) | from Milos | | first ingredient |
| Alchemical apparatus | (TibiaWiki "Alchemical Apparatus": 8995/8996, generic page) | the north one in Sinclair's lab (EN); the screenshots (EN 1-4, BR montage) show the player south of the north counter using the device on it | weird machine 8993 at 33268,31830,2 (`curse_spreads.lua`:66); our lab has no 8995/8996 | the four messages (screenshots EN and BR, identical to `CS.T` S:alchemy1-4); look "You see nightshade distillate. It weighs 3.00 oz." (screenshot BR) |
| Nightshade distillate | 27461 | | | to Daniel ("potion") |
| Stone tablet with ley lines | 27464 (no multiuse: a plain use) | from Milos | no Action until A4; since, by id (`CurseSpreads.onTablet`): its line within 4 squares of a totem, elsewhere the engine's refusal (ours) | used at each ley line's source: "This location is the source of a ley line." (screenshots BR at Krailos, Banuta, Vengoth; BR's text: near the dark stone piles it tells whether something is near) |
| Levers / grid | 9125-9126; white stone tile 463, stone tile 429 | levers 33446-33450,31573,11, grid 33446-33450 x 31574-31578 (ours; EN centre 33448,31577,11; BR 33448,31576,11) | position Actions | the V (picture EN "Grimvale Puzzle Configuration.png": rows 1,2,3,2,1) |
| Mystic flame | 1959 | 33399,32025,9 among the mirrors (ours; BR "rodeado por espelhos") | step-in, destination cleared at startup | open only after the riddle |
| Basin | water 10113 with three dark stone piles 27329 at 33346/33349/33352,32073,10; were-statues 27330-27338 | 33342-33356 x 32069-32077,10 (ours); the ley lines' meeting point 33349,32073,10 (TibiaWiki "Ley Line") | Zone `curse_spreads_basin` | real look changes: before, murky water with three dark totems on the pedestals (BR "Fonte e Estátuas.png", 2017-11-12); after, clear water with dark stone piles (EN "Grimvale Last Sanctum Clean.png", 2017-11-10). Our map shows the second look always |
| Dark stone totem | 27323 / 27324 ("Nothing is written on it.", not walkable) | Krailos: TibiaMaps 33675,31627,7 ("use golden symbol of Suon"), TibiaWiki "Ley Line" 33674,31626,7, spoiler 33680,31630,7 ("around"); Banuta 32809,32583,7 (spoiler = "Ley Line"), in the cross-shaped pool (screenshots EN, BR); Vengoth 32949,31489,6 (spoiler; "Ley Line" 32948,31488,6), west of the castle gate (screenshot BR) | created at startup at 32809,32583,7, 32949,31489,6 and, since A4, 33675,31627,7 (TibiaMaps' square, free dry floor, no passage blocked: `tools/mapaudit` BOX 2026-10-15; 33680,31630,7 before); none on our map otherwise, also not the Fields of Glory one (32277,31736,7, "Ley Line": purpose unknown) | the symbol used beside it |
| Golden symbol of Suon | 27499 (no multiuse) | from Milos | Action by id; until A4 it needed a target the client never sends, since A4 by the player's square (`CurseSpreads.onSymbol`: 2 squares or fewer from a totem on its floor, ours; the holy effect on the player) | used next to a totem (EN, BR) |
| Dark stone piles | 27325-27329 | 16 places along the three lines (TibiaWiki "Ley Line") | our map: only the basin's three and one 27328 at 33451,31032,13 | markers of the lines; the tablet near them (BR) |
| Earth portals (leaders) | 25049, between two were-statues | Bloodback 33167,31977,8; Darkfang 33055,31910,9; Sharpclaw 33128,31971,9; Shadowpelt 33402,32097,9; Black Vixen 33442,32051,9 (ours, each centred between its statue pair; the sources' marks lie within one square) | `actions_portal_minis_grimvale.lua` | one player, 10 minutes, 20 h |
| Death portals | 25047 / 25048 | 33064,31977,9 and 33429,32083,9 (ours = the spoiler's links, exact) | step-ins, destinations cleared at startup | after the quest only (EN, BR) |
| Foxtail amulet | 27565 | | | the reward |

### The shadow bite plant check (square by square)

FIND 27459 over our main map (2026-10-15) finds exactly three plants: 33070,31924,9; 33069,31986,9; 33122,31955,9.

| Square | Sources | Our map | Verdict |
|---|---|---|---|
| 33070,31924,9 (ours) | TibiaWiki "Shadow Bite Plant" (rev 1115815, unchanged since rev 737364 of 2018-07-09) 33071,31925,9; TibiaMaps "Shadow bite berries" 33069,31925,9 | 27459 on earth with leaves; both marked squares are walkable floor, each a diagonal neighbour of the plant | present; the same plant (the marks a square off). Verified |
| 33069,31986,9 (ours) | TibiaWiki 33068,31984,9; TibiaMaps 33067,31985,9 | 27459 on earth with leaves; 33068,31984 walkable earth; 33067,31985 a mountain border (blocked); no other plant nearby | present; most likely the same plant, standing 1-2 squares south-east of both marks; its exact square is not settled |
| 33122,31955,9 (ours) | none: not on TibiaWiki's page (any revision), not marked on TibiaMaps; TibiaWiki BR's item page (rev 326379) says there is "apenas um" (only one) in the Edron werebeasts cave | 27459 in the north wall line of a room (33121,31955 mountain border, 33123,31955 floor) | on OTServBR's main map (we never edit it) but recorded by no source: inferred to be OTServBR's own placement; harmless (same berries) |
| 33156,31715,9 (Edron Earth Elemental cave, floor -2) | TibiaWiki object page 33156,31715,9; the spoiler's link 33157,31715,9; TibiaWiki BR rev 423388 :360 33156,31715,9 and its screenshot "Sbb earth elemental cave.png" (2018-07-04): the plant at the south-east corner of a rock mass, ferns on the rock above it | dirt floor 351 + debris 6485, walkable; west (33155,31715) and north (33156,31714) blocked earth, "plants" 1052 at 33156,31714 and 33157,31714: the screenshot's setting exactly; no 27459 anywhere near | missing until A4; since, created at startup there (`CS.POS.plant`; it blocks no passage: 33157,31715 and 33156,31716 stay open, `tools/mapaudit` BOX 2026-10-15). Verified |

## Creatures and Bosses

Both caves (the Lycanthrope Grounds: Edron's, entrance 33179,31922,7 EN / 33186,31916,7 TibiaMaps; Cormaya's, pitfall
33351,32004,7) hold werefoxes, werebadgers, werewolves, wereboars and werebears (TibiaWiki "Lycanthrope Grounds" rev
1117084: knights 120, paladins and mages 100). The fourth plant lies among Earth Elementals and Bog Raiders (TibiaWiki
"Edron Earth Elemental Cave" rev 843069); the nuggets among Corym and Stonerefiners (BR). The five alpha leaders (TibiaWiki
revisions from before 14 Oct 2025: Bloodback 1116473, Darkfang 1128908, Sharpclaw 1116475, Shadowpelt 1120279, Black Vixen
1116476): Bloodback 5,200 hp / 4,000 exp / race 1560; Darkfang 4,800 / 4,000 / 1558; Sharpclaw 3,300 / 3,000 / 1562;
Shadowpelt 6,000 / 4,600 / 1561; Black Vixen 3,200 / 3,200 / 1559; all Archfoe, cooldown 20 hours, behind earth portals
("These bosses must be fought alone", spoiler). Ours (`monster/quests/the_curse_spreads/*.lua`): the same numbers, race
ids and class (checked); slab rooms one player, 10 minutes, 20 h (`actions_portal_minis_grimvale.lua`, owner 2026-10-02).
TibiaWiki "Lycanthrope Grounds": the mission "is required to access the boss rooms"; ours lets anyone in.

## Rewards

- The Foxtail Amulet (27565): neck, armour 2, physical +5%, 5.00 oz, level 100 (TibiaWiki "Foxtail Amulet"; our items.xml
  the same), from Daniel with DR ("Please take this pendant in return, it may be of use for you."); once.
- The two death portals between the Edron cave and the Last Sanctum, from the report on (EN, BR: "só é possível usá-los ao
  reportar a missão").
- The achievement Over the Moon (id 437, grade 2, 5 points, premium; TibiaWiki "Over the Moon" rev 849138): "Obtained by
  finishing the missions The Curse of the Full Moon and The Curse Spreads" (BR the same); our
  `register_achievements.lua`:438 has the same name, grade, points and description.
- No experience in any source. Milos' items are quest tools (Black Bert sells them).

## Gates and Timers

Premium (both wikis). No level required (EN `lvl = 0`). Vengoth: Blood Brothers Quest "complete up to mission 3" (EN) /
mission 4 "The Dark Lands" started (BR). The Corym mines: the Hidden Threats Quest's access (EN, BR). The Last Sanctum's
flame: the Moonshadow riddle done, on any day (EN, BR; BR adds that killing Feroxa makes the Full Moon tasks, the
Moonshadow one included, needed again: for Feroxa's portal; whether for the flame too is not said). Nuggets: only while on
this mission (BR). The alpha leaders: alone, every 20 hours (spoiler, boss pages); their rooms need the mission (TibiaWiki
"Lycanthrope Grounds"; no source says from which step). The death portals: after the reward (EN, BR). An Ancient Feud
after The Curse Spreads: BR yes (its requirements), EN no ("independent").

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Grimvale Quest/Spoiler" | rev 1103828 (2025-06-01T15:34:32Z), the current revision = the 15.11 text; sha256 37225215…, the same as `deploy/n3/src/tibiawiki/Grimvale_Quest__Spoiler.wiki` | every step, positions, messages, the transcripts (EN line numbers above) |
| TibiaWiki "Grimvale Quest" | rev 1097792 (2025-04-04) | reward, premium, level, missions' history (The Curse Spreads: Winter Update 2017, 11.50.6055) |
| TibiaWiki "Daniel Steelsoul", "/Transcripts"; "Milos", "/Transcripts"; "Yoem" ("Yoem/Transcripts" missing); "Puffels"; "Sinclair" | revs 1114033 (2025-07-26), 999133 (2023-04-14); 1116713 (2025-07-26), 886756 (2021-09-30); 908751 (2022-03-07); 1206731 (2026-09-24, position only); 1116749 (2025-07-26) | positions; the transcripts have no quest lines |
| TibiaWiki "Shadow Bite Plant" (+ history), "Edron Lycanthropes Cave", "Edron Earth Elemental Cave", "Lycanthrope Grounds", "Last Sanctum", "Ley Line" | revs 1115815 (2025-07-26; locations unchanged since 737364, 2018-07-09), 1117782 (2025-07-27), 843069 (2021-05-26), 1117084 (2025-07-26), 1117071 (2025-07-26), 1119702 (2025-08-05) | plant places, caves, the boss rooms' gate, the Last Sanctum's message, the ley lines' ends and piles |
| TibiaWiki item and object pages: "Dark Stone Totem", "Dark Stone Pile", "Golden Symbol of Suon", "Stone Tablet with Ley Lines", "Crimson Nightshade Blossoms", "Nightshade Distillate", "Hastily Scribbled Note", "Piece of Parchment (Gold/Silver/Shadow Bite)", "Wooden Grinder", "Alchemical Apparatus", "Gold Nugget (Immobile)", "Silver Nugget", "Gold Nuggets", "Silver Nuggets", "Gold Dust", "Silver Dust", "Shadow Bite Berries", "Mystic Flame", "Death Portal", "Foxtail Amulet", "Over the Moon" | revs 1115797, 1115798, 1115787, 1115773, 1115790, 1115772, 1115788, 1115770/1115769/1115771, 1115467, 1115482, 1011921, 1016021, 1115785, 1115786, 1115768, 1115767, 1115774, 1014032, 1115650 (2023-07 to 2025-07); "Foxtail Amulet" 1194188 (2026-07-04, after 15.11; stats as ours); "Over the Moon" 849138 (2021-05-27) | ids, looks, weights, uses, Black Bert |
| TibiaWiki "Bloodback", "Darkfang", "Sharpclaw", "Shadowpelt", "Black Vixen" | the revisions from before 14 Oct 2025: 1116473, 1128908, 1116475, 1120279, 1116476 (current ones 2025-11 to 2026-05 also fetched) | hp, exp, race, Archfoe, 20 h, places |
| TibiaWiki "How to Increase the Potency of Herbal Substances (Book)", "The Moonshadow Temple (Book)", "Venore Corym Cave", "Grimvale", "Updates/11.50.6055", "Edron Libraries", "Access Quests", "Black Bert" | revs 1116985, 1022713, 850094, 1117030, 1208887 (2026-10-13; history only), 907746, 1175402 (2026-04-18; a list only), 1114599 | the note's text, the books, the mines, history |
| TibiaWiki screenshots "Grimvale Nightshade Parchment.png", "Grimvale Tuft of Shadow Bite.png", "Grimvale Nightshade Distillate 1-4.png", "Grimvale Last Sanctum Clean.png" (2017-11-10), "Grimvale Puzzle Configuration.png" (2015-06-27), "Grimvale Dark Stone Totem.png" (2018-09-13) | SHA-1 as the wiki's imageinfo | messages, the device, the V, the clean basin, the totem message |
| TibiaWiki BR "Grimvale Quest" | rev 423388 (2025-03-28T23:06:50Z) = 15.11 text; later 429400 (2025-10-24: the silver nuggets' floor 12 -> 13), 440767 (2026-07-23), 445949 (2026-10-12): the mission's section otherwise identical (word diff); "The Curse Spreads Quest" redirects here | Maeryn's step, BR's words ("The Curse Spreads", "Ingredients", "Curse" after grinding), Milos' brewing line, the Earth Elemental cave plant, the tablet, the symbol "near", the quest log updates at the basin |
| TibiaWiki BR "Daniel Steelsoul", "Milos", "Yoem", "Shadow Bite Plant", "Dark Stone Totem", "Golden Symbol of Suon", "Foxtail Amulet", "Shadow Bite Berries", "Piece of Parchment (Shadow Bite)" | revs 352786 (2022-06-24), 391930 (2023-05-01), 392090 (2023-05-03), 326379 (2021-08-29), 385596, 380592, 395446, 382162, 381721 | Milos' line before the mission, DT before/after 12.40, positions |
| TibiaWiki BR screenshots "The Curse Spreads Quest 1-1/1-2/1-3.png" (2023-07-02), "4 nota.png" (2017-11-10), "Montagem Nightshade Destillate.png" (2017-11-11), "Fonte e Estátuas.png" (2017-11-12), "Silvernuggets.png", "Goldennuggets.png", "Shimmeringdust.png", "Caminhodasfontes.png", "Krailos/Banuta/Vengoth Ley Line.png" (2017-12-06), "Sbb earth elemental cave.png" (2018-07-04) | SHA-1 as the wiki's imageinfo | the bookcases' and the box's squares, the note's, mining, grinding and tablet messages, the gold questlog update, the basin's two looks, the fourth plant |
| CipSoft's transcripts (github.com/s2ward/tibia) | commit 8824eb38 (2024-10-20): `Edron/Daniel_Steelsoul.txt` sha256 C892A91E…, `Edron/Milos.txt` 18CCE7F5…, `Edron/Cormaya/Yoem.txt` 018D4CB9… (exists: the design's "404" was a wrong path), `Edron/Grimvale/Maeryn.txt` CC7A263D…, `Edron/Sinclair.txt` 47B0020B…, `Edron/Puffels.txt` DB136BE6…, Cornell, Black Bert, Corym Ratter, Owin, Gladys; books `…/Noodles_Academy_of_Modern_Magic/How_to_Increase_the_Potency_of_Herbal_Substances.txt` AF2B1E54…, `…/Grimvale/Dungeon/May_the_Mirror_Guide_You.txt` E0A4238A…, `…/Grimvale/Maeryns_Hut/The_Moonshadow_Temple.txt` 0CD058A5… | Daniel's, Milos', Yoem's, Maeryn's, Sinclair's, Puffels' lines; the note's text |
| CipSoft's 15.11 client data | `client/assets/map-6f8e295d….dat` (NPC list), `client/assets/appearances-070306bc….dat` (NPC trade data), item flags via `logs/quest-audit-20261014/map/appearances.tsv` | NPC positions, Black Bert's offers, which items are "use with" |
| TibiaMaps markers | `reference/tibiamaps/markers.json` (tibia-map-data b42d7352, 2026-10-01; the live game, leads only) | the parchments' squares, the box's wall, the plants, the Krailos totem, the boss portals, the nuggets |
| Our map and code | `otservbr.otbm` via `tools/mapaudit` (2026-10-15); the files named in Our Code Compared | everything "ours" |
| Not used | Firecrawl and every paid tool; leaked or private-server files; videos (none needed) | |

Disagreements between the sources: Maeryn's step (BR and C yes, EN silent); Milos' word with the notes (EN "notes", BR
"The Curse Spreads"); "solanum" (C, BR NPC page) against "solanacea" (BR quest page); M1 part 2 "on a ley line spells"
(EN) against "on a ley line, spells" (BR); the plant places (EN three, BR item page one, BR quest page the Earth Elemental
cave one); Sinclair's lab floor (BR z3, CipSoft and EN z2); the Krailos totem's square (spoiler 33680,31630; "Ley Line"
33674,31626; TibiaMaps 33675,31627); Black Bert and the distillate (EN no, CipSoft's data yes); An Ancient Feud's
requirement (BR: The Curse Spreads first; EN: independent); the Moonshadow riddle (EN: part of The Curse Spreads; BR: a
task of The Curse of the Full Moon); Daniel's greeting ("Greetings and Banor be with you" in the EN and BR quest
transcripts, "Greetings and Banor with you" in C and both wikis' NPC pages, ours).

## Our Code Compared

Most important first, as the research found them (2026-10-15). Row 1 was High (the mission could not be finished in
the game); the other bold rows Medium (a real line, object or message missing or different); the plain rows Low,
recorded decisions, or checks that found no difference. "Done" says what part A4 did (the tests named) or where the
rest is recorded.

| Difference | Where (before A4) | Source | Done |
|---|---|---|---|
| **The totems could not be cleansed with a real client:** the symbol 27499 has no "use with" (client flags), so a player can only use it and the handler got no target; real Tibia uses it *next to* a totem, the effect on the player | `curse_spreads_items.lua` (the symbol's Action), `CurseSpreads.onTotem` (a target check, the effect on the totem); `cs4_cormaya` passed a target | EN rev 1103828 :146 ("after using the Suon Symbol next to a totem"); BR rev 423388 :447 ("usar ... próxima a eles", "uma cruz sagrada ... em você"); client flags; tracker finding (117) | fixed (A4): `CurseSpreads.onSymbol`, by the player's square (2 squares or fewer from a totem on its floor: ours; the Banuta totem stands in water), the holy effect on the player; `cs4_cormaya` (a plain use beside each totem, one square too far, the wrong stage, a second use), `cs8_full` |
| **Milos with all four notes answered BR's word "curse" with "find my notes"** (M1 part 4) instead of M2 (the owner's playtest of 2026-10-14) | `CurseSpreads.onMilos` | BR rev 423388 :309-312 ("The Curse Spreads" -> M2); EN :462-465 ("notes") | fixed (A4): on stage 2 with the four notes "curse" / "moon" / "werewolf" and "notes" both give M2; the notes stay (D-CS8, the owner 2026-10-14); `cs2_notes` ("curse"), `cs8_full` ("notes") |
| **The fourth shadow bite plant was missing** (the owner's playtest: "shadow bite plant not in elemental cave") | `CS.startup` (no plant); `cs3_brew` tested one plant | TibiaWiki "Shadow Bite Plant" rev 1115815; BR rev 423388 :360 + "Sbb earth elemental cave.png"; our map (plant check) | fixed (A4): created at startup at 33156,31715,9 (`CS.POS.plant`); `cs3_brew` (each of the four), `cs7_startup`, `cs8_full` |
| **Yoem said nothing before Daniel sends the player**; CipSoft: "I guess, Daniel Steelsoul in Edron has a graver problem. Please visit him first." | `CurseSpreads.onYoem`; `cs1_start` asserted silence | C `Yoem.txt`:11-12 | fixed (A4): stages 0-3 that line; `cs1_start` |
| **Yoem heard only "curse"**; CipSoft: "lycanthropy / were / curse" | `CurseSpreads.onYoem` | C `Yoem.txt`:11, 15, 19, 21 | fixed (A4): all three words; `cs1_start` |
| **Milos said nothing to "curse" before the mission**; BR: "We scholars call it the were-sickness ..." | `CurseSpreads.onMilos`; `cs1_start` asserted silence | BR "Milos" rev 391930 :85-86 | fixed (A4): stage 0 that line; `cs1_start` |
| **Milos' stage-3 "curse" was s2ward's "enhanced/potion" line**; BR records "Now you can brew a potion that might cure the ley line enhanced form of the curse. ..." (2 parts) | `CurseSpreads.onMilos` (`MNotes`) | BR rev 423388 :383-385 | fixed (A4): stage 3 "curse" BR's two parts (`CS.LINES.MBrew`); `cs2_notes` |
| **Milos did not answer "ingredients"** (marked in M2 by TibiaWiki EN; BR: "Just have a look at my notes. ...") | `npc/milos.lua` (N3 "enhanced", "potion" only); `deploy/n3/curse_spreads.json` | BR rev 423388 :313-314; EN :463 (marked) | fixed (A4): "ingredients" on that keyword (N3 spec); `cs1_start`, `cs2_notes` |
| **Maeryn had no "spread"** (CipSoft's two versions; BR's start of the mission) | `npc/maeryn.lua` | C `Maeryn.txt`:71-73, 84-90; BR rev 423388 :241-252 | fixed (A4): `CurseSpreads.onMaeryn` (both versions; which comes when is ours: Open Questions); her "yes" starts nothing, Daniel's question does (EN); `cs1_start`, `cs8_full` |
| **Mining message ours**: "You mine some silver nuggets." / "...gold nuggets." | `CS.OURS` | screenshot BR "Silvernuggets.png": "You quarry some silver nuggets." | fixed (A4): CipSoft's silver line (`CS.T["S:quarrySilver"]`); gold "You quarry some gold nuggets." by analogy (ours, not seen); `cs3_brew` |
| **Grinding message ours**: "You grind the silver nuggets into fine silver dust." | `CS.OURS` | screenshot BR "Shimmeringdust.png": "You grind the silver nuggets into fine, shimmering dust." | fixed (A4): CipSoft's silver line; gold "You grind the gold nuggets into fine, shimmering dust." by analogy (ours); `cs3_brew` |
| Note box message: ours "You have found a hastily scribbled note." | `CS.OURS.hasty` | screenshot BR "4 nota.png": "You have found hastily scribbled note." (no "a") | kept: CipSoft's typos are not copied (D-CS14's rule) |
| **Mining sent no quest log update**; real Tibia does for the gold | `CurseSpreads.onMine` (no storage change); `CS.refresh` sent none | screenshot BR "Goldennuggets.png" | fixed (A4): the brewing step's Quest Log lists the four ingredients (no / yes / added) and `CS.refresh` sends the message when the text changed; the gold as in real Tibia, the silver, the plant and the device's steps by the same rule (ours); `cs3_brew`, `cs8_full` |
| **The stone tablet did nothing** | no Action for 27464 | screenshots BR "Krailos/Banuta/Vengoth Ley Line.png": "This location is the source of a ley line."; BR :445 | fixed (A4): `CurseSpreads.onTablet`, its line within 4 squares of a totem (ours: BR's Krailos shot shows about four), elsewhere the engine's refusal (what it says there is not recorded); `cs4_cormaya`, `cs8_full` |
| **Sinclair lacked his quest line** "cure / distracted / potion" (and "curse / moon / were"); **Puffels** lacked "curse / moon / were" | `npc/sinclair.lua`; `npc/puffels.lua` | C `Sinclair.txt`:12-13, 45-46; C `Puffels.txt`:7-8 | fixed (A4): N3 keywords (`deploy/n3/curse_spreads.json`); `n3_curse_spreads` |
| Puffels never answered "job" or his greeting's {disturbing}, nor "king" or "tibianus": each pair was one keyword, and a keyword list needs all its words (`KeywordNode:checkMessage`); "beast", "time", "rumors" missing | `npc/puffels.lua` | C `Puffels.txt`:9-10, 19-24, 27-28, 35-38 | fixed (A4): one whole-word keyword each, the missing topics (N3); `n3_curse_spreads`. The class (a list meant as "or") in other NPC files: the tracker |
| Sinclair's {research} (ours, part A2's rule) is answered only on two Spirit Hunters steps; his new keywords do not drop his own questions (topics 1-6) | `npc/sinclair.lua` | the rule counts every word an NPC's code answers | not changed: the owner confirms ours; the topics class with Daniel's (the tracker) |
| Nuggets, berries and notes are refused only while held (D-CS9): a player can put them away and take more on stages 1-3 (Black Bert sells the nuggets; no NPC buys them back), now each with the questlog message on stage 3 | `CurseSpreads.onMine`, `onPluck`, `onBookcase` | none (D-CS9 is ours) | not changed (Low): the owner's call (a flag per metal and berries); the tracker |
| Maeryn's pointer is the same after the quest ("Please talk to Daniel Steelsoul in Edron.") | `CurseSpreads.onMaeryn` | not recorded (Open Questions) | not changed: the owner's call |
| **Yoem lacked his plain topics** (name, job, time, news, Daniel Steelsoul, offer / goods / do you sell / do you have / equipment) and his "furniture" listed furniture types he never answers (OTServBR's older line) | `npc/yoem.lua` | C `Yoem.txt`:3-24 | fixed (A4): N3 keywords; "furniture" CipSoft's line in his file; `n3_curse_spreads`, `cs1_start`. His trade window's text marks a "{type}" he does not answer: the tracker (Low) |
| **Maeryn answered players who had not greeted her** (her message callback had no talk check; also her helmet's enchantment) | `npc/maeryn.lua` | CipSoft's NPCs answer only in a talk | fixed (A4): the check at the top of her callback; `cs1_start` (a word before "hi": no answer) |
| **The basin's questlog message came before its line** | `CurseSpreads.onBasin` | part A3's rule: the message right after the line that moved the quest | fixed (A4): the basin's line first, then its stage; `cs8_full`. (A leader killed again or the ritual done again sends nothing: `CS.refresh` compares the Quest Log text; `onAlphaKill` and `onLever` also skip the write when nothing is new: `cs5_alphas`, `pa4_cs_logic`) |
| **The boss rooms open to anyone**; TibiaWiki: the mission is required | `actions_portal_minis_grimvale.lua`:114-164 | TibiaWiki "Lycanthrope Grounds" rev 1117084 | not changed: the owner's call (the step is not recorded; the Last Sanctum's two are gated by the flame already); the tracker's "to confirm" |
| The bookcases: any of 25 (z3) / 28 (z4) give the notes, z4 silver then shadow bite; real: one bookcase each (inferred) | `CS.POS.bookcasesGold`, `bookcasesSilver`, `CurseSpreads.onBookcase` | BR "1-1/1-2/1-3.png" + TibiaMaps markers (Items table) | not changed (only inferred); recorded here |
| The note box stood at 33270,31849,8; real 33269,31844,8 | `CS.POS.box` | BR "4 nota.png" matched to our room; TibiaMaps 33270,31844,8 (the wall beside it) | fixed (A4): 33269,31844,8; `cs7_startup`, `cs2_notes` |
| The Krailos totem stood at 33680,31630,7 (the spoiler's "around") | `CS.POS.totems` | TibiaMaps 33675,31627,7; TibiaWiki "Ley Line" 33674,31626,7 | fixed (A4): 33675,31627,7; `cs7_startup`, `cs4_cormaya` |
| The basin never changes its look (ours: always the clean look) | the map; `CurseSpreads.onBasin` | BR "Fonte e Estátuas.png", EN "Grimvale Last Sanctum Clean.png" | not changed: open (per player or timed?); the tracker (a map chat) |
| **No highlights in our quest lines** (part A2's class) | `CS.T` | EN marks: DQ part 3 {Grimvale}, {Maeryn}; DP part 2 {Cormaya}, {Yoem}; M1 part 1 {ley}; M2 parts 1-2 {ingredients}, {crimson} | fixed (A2's rule, A4): CipSoft's where TibiaWiki records them, ours elsewhere (the words the same NPC answers; listed above `CS.T` for the owner to confirm); Daniel has no "yoem" keyword in C (open) |
| Our own lines where no source has one: "That is not the next ingredient.", "The flame does not let you pass.", every between-step repeat (D-CS12), the Quest Log (D-CS17); since A4 also the gold mining and grinding lines, the brewing step's ingredient lines, the two ranges | `CS.OURS`, `CurseSpreads.questLog`, `CS.SYMBOL_RANGE`, `CS.TABLET_RANGE` | none (EN's screenshot 1 shows the engine's "You cannot use this object." in the status bar after some failed use: weak evidence for the device's refusal) | kept, marked ours (owner to confirm) |
| Over the Moon given without The Curse of the Full Moon | `CurseSpreads.onDaniel` (D-CS3) | TibiaWiki "Over the Moon"; BR :584 | recorded decision (that mission is not tracked) |
| Daniel's question (topic 40) stays open through his N3 keywords: a word they answer does not drop it, so a later "yes" still takes it | `CurseSpreads.onDaniel` | CipSoft's NPCs drop a question at another word (the project's reading, `lib/quests/ravenous_madness.lua`:253-254) | not changed (Low; part A5's class for topics); the tracker |
| The ley lines' dark stone piles (16, TibiaWiki "Ley Line"), the Fields of Glory totem, and Grimvale's three books (The Moonshadow Temple, Were-Transformation, "May the Mirror Guide You", the riddle's hint) are not on our server | the map; no text in map or Lua (TEXTFIND, grep) | TibiaWiki "Ley Line"; C books | not changed: the tracker (a map / books chat, Low) |
| The note's text: our blank lines follow TibiaWiki; CipSoft's book has none (same words) | `CS.NOTE_TEXT` | C book; TibiaWiki book page | not changed (optional) |
| NPC spawn squares 1-2 off CipSoft's (Daniel, Yoem, Puffels) | `world/otservbr-npc.xml` | client NPC list | none needed |
| Verified the same: every NPC line in `CS.T` against its named source, word for word (script), except the two recorded choices (Daniel:101 "effect. ..." from TibiaWiki for C's "effect....", D-CS14; \|PLAYERNAME\| for "Player"); the four alchemy messages, the parchment, shadow bite, basin, totem, Last Sanctum and "*click*" texts; the brewing order and the north device; the V; the veins; the death portals; Milos' and Sinclair's squares; the leaders' numbers; the amulet; the achievement; Black Bert's shop | | | |

## Open Questions

- **Maeryn's role**: is her "spread" a required start, an optional one, or only a pointer? CipSoft's file has a short version
  ("... Please talk to Daniel Steelsoul in Edron.") and the question version; which state gives which is not recorded
  (a guess: the short one before the player has helped her, or after the mission started). Does her "yes" start the
  Quest Log entry? EN's flow (Daniel first) has no source against it, and C's Daniel has no "talk to Maeryn first" line.
- **The Quest Log**: CipSoft's texts, the quest's name in the log, and which other steps send the update message.
- **Milos**: in which states he says "Well done! I hope this will assuage ..." (C) and whether BR's brewing line needs the
  dust in hand.
- **The tablet**: what it says near a dark stone pile or elsewhere; the radius at a source (BR's Krailos shot: about four
  squares from the totem).
- **The symbol's radius** (EN's Banuta shot: the player one or two squares from the totem); the totem's two ids
  (27323/27324: two looks or two parts?).
- **The plants**: the second one's exact square (33067-33068,31984-31985 by both sources against ours 33069,31986); whether
  33122,31955,9 is CipSoft's.
- **The notes' bookcases**: the screenshots and markers show where each finder stood, not which bookcase was used; whether
  real Tibia gives each note from one bookcase only is inferred, not stated.
- **The basin's change**: per player, for everyone, or for a while.
- **The boss rooms' gate**: from which step (EN says the mission is required).
- **The Moonshadow ritual** after a Feroxa kill (BR): does the flame need it again?
- **Daniel's {Yoem} highlight** has no recorded answer; real Tibia may have a "Yoem" keyword C did not log.
- **The decoy nuggets** in front of the Corym Ratter: EN names gold and silver, our map has three silver piles; what the
  pick does on them is not recorded.
- Lines written by us (no source): the device's wrong-ingredient line, the flame's refusal, the between-step repeats, the
  Quest Log texts, the gold mining and grinding lines (by analogy to the silver ones), the tablet's line away from a source.

## Appendix A: the quest's lines, copied by script

Each block is the source's lines in order, copied by script (the research's tool, in the chat's scratchpad): wiki bold and `<br>` marks removed, each
line trimmed of trailing spaces, empty lines dropped; nothing else changed (typos kept).

CipSoft's Daniel (s2ward `Edron/Daniel_Steelsoul.txt`:93-118):

```text
Player: Curse / Moon / Were
Daniel Steelsoul: Yes, recently we have a major problem here on Edron. Strange proceedings are troubling me as well as the common citizens. With each full moon, monsters are roaming the woods - monsters that we only knew from tales until now. ...
Daniel Steelsoul: They look like badgers and foxes who are transforming into humans. Unfortunately, it's the other way round: Peaceful citizens transform into feral beasts as soon as the moon is full. ...
Daniel Steelsoul: Some hunters even claim that they have spotted monstrous humanoid boars, wolves and bears. I know what is going on on Grimvale so I sent a messenger to Maeryn. She confirmed what I already feared: Those creatures are were-beasts. ...
Daniel Steelsoul: The so-called Curse of the Full Moon is spreading and reached Edron. I asked Maeryn for help but she has plenty of trouble on Grimvale and can't leave the island. ...
Daniel Steelsoul: Do you know something about this curse and - even more important - would you be willing to help us?
Player: Yes
Daniel Steelsoul: I'm very relieved to hear that. The most important thing right now is to cure the curse of as many affected people as possible. Maeryn already told me that the purple nightshade is able to revert the effects of lycanthropy. ...
Daniel Steelsoul: We tried this but it worked only partially. Strangely, we were able to cure the people living outside the town in the more rural parts of Edron. But there are also some affected people in the town itself and the nightshade doesn't have any effect....
Daniel Steelsoul: I'm neither a sage nor a magician. But I'm the one who is supposed to find a solution for this problem. Please pay a visit to the Magic Academy of Edron. Perhaps one of the mages there can help you.
Player: Curse
Daniel Steelsoul: I'm very happy that you could help the people of Cormaya. May Banor bless you. But I have one last request: The were-beasts are led by alpha leaders. ...
Daniel Steelsoul: Please seek out the subterranean caves of the lycanthropes on Edron and Cormaya and kill the alpha leader of each kind of were-beast, five altogether. This should weaken them enough to hold them at bay for quite a while.
Player: Curse
Daniel Steelsoul: You defeated the five alpha leaders! Well done, this should weaken them enough to hold them at bay for quite a while. Please take this pendant in return, it may be of use for you. ...
Daniel Steelsoul: The were-sickness won't disappear completely but it will be easier for us now. At least I hope so! Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half lion. ...
Daniel Steelsoul: Banor grant that this is just unfounded gossip and that the curse didn't spread further. Well, I guess, we will find out soon. Edron, for the time being, is a safer place now, thanks to you.
Player: Curse / Moon / Were
Daniel Steelsoul: Thank you again for your assistance, Player! The Curse of the Full Moon still exists on Edron. But thanks to your heroic deeds we can keep it within certain bounds. At least I hope so! ...
Daniel Steelsoul: Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half lion. Banor grant that this is just unfounded gossip and that the curse didn't spread further. ...
Daniel Steelsoul: Well, I guess, we will find out soon. Edron, for the time being, is a safer place now, thanks to you.
Player: Lion
Daniel Steelsoul: Lately I heard rumours about the curse. That it has spread to the Darama Desert and that the lions there could also be were-creatures. Do you want to get to the bottom of it?
Player: Yes
Daniel Steelsoul: Then please travel to Darashia and search for a man called Domizian. He lives in a house at the harbour. I know him for many years, he's a trustworthy friend. ...
Daniel Steelsoul: I'm sure, he can tell you more about the curse in the Darama Desert.
```

CipSoft's Milos, his quest topics (s2ward `Edron/Milos.txt`:36-52):

```text
Player: dust / powder
Milos: If you have some gold or silver nuggets, grind them into dust. We have a gem grinder here in the Academy which you can use.
Player: gold / silver
Milos: The metal has to be in an unprocessed state. Coins or jewellery won't do it. The best bet is to go to a mine and dig up some of the required metal. ...
Milos: Deep underneath the Venorean swamps are tunnels where you might find what you are searching for. But beware of the Corym there and be sure to take a pick with you!
Player: brew
Milos: You have to distil the crimson nightshade first. You can use the alchemical devices in Sinclair's laboratory, here in the Academy. Then you have to add the silver and gold powder, in this order! At last you add the Shadow Bite Berries.
Player: crimson
Milos: This is a very rare subspecies of the purple nightshade. It grows exclusively on the small island Grimvale, and even there it is anything but common. In fact, it is so rare, it didn't even have a scientific name as of yet. ...
Milos: So, with becoming modesty, I called it 'solanum coccinea'.
Player: curse / moon / werewolf
Milos: Well done! I hope this will assuage the impact of the curse on Edron and Cormaya.
Player: enhanced / potion
Milos: Just have a look at my notes. The required components are listed there.
Player: ley
Milos: Most Tibian cultures have some knowledge about those straight lines that run across the landscape, connecting both, natural and sacred sites. Some also call them 'fairy paths' or 'spirit lines'. ...
Milos: As far as I know, in Zao they are called 'dragon lines'. Markers connecting the ley lines can be mounds, cairns, standing stones, stone circles, ponds, wells, shrines, temples or cross-roads.
```

CipSoft's Yoem (s2ward `Edron/Cormaya/Yoem.txt`, whole file):

```text
Player: hi
Yoem: Hello Player! Do you need some equipment for your house?
Player: name
Yoem: My name is Yoem. I sell furniture and equipment.
Player: job
Yoem: Have you moved to a new home? I'm the specialist for equipping it.
Player: time
Yoem: It is 8:25 am. Do you need a clock for your house?
Player: news
Yoem: Yes, there is something very disturbing lately. I don't know whether you have ever heard something about the curse of lycanthropy.
Player: lycanthropy / were / curse
Yoem: I guess, Daniel Steelsoul in Edron has a graver problem. Please visit him first.
Player: Daniel Steelsoul
Yoem: Yes, I know him since we were small children. He's a brave and virtuous man.
Player: lycanthropy / were / curse
Yoem: Yes, the Curse of the Full Moon has reached Cormaya, too. More and more people are affected but something is really strange: Some of them weren't bitten by were-beasts. So far we thought this is the only way to be infected. ...
Yoem: But now it's obvious that there has to be another way. If you ask me: I guess it's the ground water. Someone has to enter the caverns underneath Cormaya and investigate. ...
Yoem: In the east of the island there are tunnels where we often spot were-beasts at night. Perhaps you should start there.
Player: lycanthropy / were / curse
Yoem: So I was right, it is the ground water! Please try to reverse this contamination. Unfortunately, I don't know anything about magic or arcane matters. But you could ask somebody at the Magic Academy of Edron.
Player: lycanthropy / were / curse
Yoem: You succeeded! Thank you very much for your help, my friend. Please return to Edron and tell Daniel Steelsoul about it, he will be interested in this outcome, too.
Player: offer / goods / do you sell / do you have / furniture / equipment
Yoem: Well, as you can see, I sell furniture. Ask me for a trade if you're interested to see my wares.
Player: bye
Yoem: Good bye, Player.
```

CipSoft's Maeryn, "spread" (s2ward `Edron/Grimvale/Maeryn.txt`:71-73 and 84-90):

```text
Player: spread
Maeryn: We tried to prevent this really hard. Cornell won't ferry anyone affected by the curse back to Edron. But somehow one or more cursed people must have slipped through the cracks. Now the curse reached Edron, maybe even Cormaya! ...
Maeryn: This is a catastrophe. Please talk to Daniel Steelsoul in Edron.
Player: spread
Maeryn: We tried to prevent this really hard. Cornell won't ferry anyone affected by the curse back to Edron. But somehow one or more cursed people must have slipped through the cracks. Now the curse reached Edron, maybe even Cormaya! ...
Maeryn: This is a catastrophe. I'm sure they need help in Edron but I can't leave Grimvale. The curse is very strong here and my people need me. Would you be willing to travel to Edron and aid them there?
Player: no
Maeryn: I'm sad to hear that. Come back, if you change opinions.
Player: yes
Maeryn: Thank you so much! Please travel to Edron and talk to Daniel Steelsoul. I'm sure he can tell you more about the spreading of the curse.
```

CipSoft's Sinclair and Puffels (s2ward `Edron/Sinclair.txt`:12-13, 45-46; `Edron/Puffels.txt`:7-8):

```text
Player: curse / moon / were
Sinclair: I'm a scientist in the field of ecto-magical research and development. But curses are not my subject. Talk to Thomas, he might know something.
Player: cure / distracted / potion
Sinclair: So, Milos said that you may use my alchemical devices? Well, if Master Milos says so ... It's not that he asked me beforehand. But I don't want to be awkward. Feel free to use any alchemical apparatus you need. Just ... don't break something!
Player: curse / moon / were
Puffels: I don't know. You could ask the oh-so-mighty Zoltan, though.
```

TibiaWiki EN, the spoiler's transcripts of The Curse Spreads (rev 1103828 :434-522, bold marks removed; the bold words are
listed in the NPC table):

```text
Player: hi
Daniel Steelsoul: Greetings and Banor be with you, Player!
Player: curse
Daniel Steelsoul: Yes, recently we have a major problem here on Edron. Strange proceedings are troubling me as well as the common citizens. With each full moon, monsters are roaming the woods - monsters that we only knew from tales until now. ...
Daniel Steelsoul: They look like badgers and foxes who are transforming into humans. Unfortunately, it's the other way round: Peaceful citizens transform into feral beasts as soon as the moon is full. ...
Daniel Steelsoul: Some hunters even claim that they have spotted monstrous humanoid boars, wolves and bears. I know what is going on on Grimvale so I sent a messenger to Maeryn. She confirmed what I already feared: Those creatures are were-beasts. ...
Daniel Steelsoul: The so-called Curse of the Full Moon is spreading and reached Edron. I asked Maeryn for help but she has plenty of trouble on Grimvale and can't leave the island. ...
Daniel Steelsoul: Do you know something about this curse and - even more important - would you be willing to help us?
Player: yes
Daniel Steelsoul: I'm very relieved to hear that. The most important thing right now is to cure the curse of as many affected people as possible. Maeryn already told me that the purple nightshade is able to revert the effects of lycanthropy. ...
Daniel Steelsoul: We tried this but it worked only partially. Strangely, we were able to cure the people living outside the town in the more rural parts of Edron. But there are also some affected people in the town itself and the nightshade doesn't have any effect. ...
Daniel Steelsoul: I'm neither a sage nor a magician. But I'm the one who is supposed to find a solution for this problem. Please pay a visit to the Magic Academy of Edron. Perhaps one of the mages there can help you.
Player: hi
Milos: Oh hello. I hardly noticed you. I'm afraid I am a bit distracted at the moment.
Player: curse
Milos: I heard about this problem. It is, indeed, very strange that only the people who live inside the town cannot be healed by purple nightshade blossoms. But I have a theory: I have done some research on ley lines. ...
Milos: You could call them ancient, straight 'paths' in the landscape which have spiritual and arcane significance. This means, on a ley line spells could be enhanced or weakened, potions or artefacts might work differently than expected. ...
Milos: One of those ley lines is crossing the town of Edron and I heavily suppose that this is the reason why the purple nightshade doesn't suffice to cure the curse. You have to find a way to potentiate the purple nightshade's efficacy. ...
Milos: I once did some research on the question 'How to increase the potency of herbal substances'. If you find my old notes they might help you.
Player: hi
Milos: Oh hello. I hardly noticed you. I'm afraid I am a bit distracted at the moment.
Player: notes
Milos: You discovered my notes! Well done! If you find the recommended ingredients you can brew a potion that might cure the ley line enhanced form of the curse. ...
Milos: But as basic ingredient you need a special kind of nightshade. Not the purple but the crimson one. It is even rarer than the purple nightshade but Maeryn sent me one sample from Grimvale. Here, take it and put it to good use. ...
Milos: In addition, take this ancient inscription. It is a map of some of the known Tibian ley lines. Perhaps it can be of use for you.
Player: hi
Daniel Steelsoul: Greetings and Banor be with you, Player!
Player: potion
Daniel Steelsoul: You did a great job! I really have hope that this potion may cure the infected people here in town. At least I have trust in Master Milos' experience. But there's another problem: Cormaya. ...
Daniel Steelsoul: The curse reached Cormaya, too. Please go there and talk to Yoem.
==== Cormaya ====
Player: hi
Yoem: Hello Player! Do you need some equipment for your house?
Player: curse
Yoem: Yes, the Curse of the Full Moon has reached Cormaya, too. More and more people are affected but something is really strange: Some of them weren't bitten by were-beasts. So far we thought this is the only way to be infected. ...
Yoem: But now it's obvious that there has to be another way. If you ask me: I guess it's the ground water. Someone has to enter the caverns underneath Cormaya and investigate. ...
Yoem: In the east of the island there are tunnels where we often spot were-beasts at night. Perhaps you should start there.
Player: hi
Yoem: Hello Player! Do you need some equipment for your house?
Player: curse
Yoem: So I was right, it is the ground water! Please try to reverse this contamination. Unfortunately, I don't know anything about magic or arcane matters. But you could ask somebody at the Magic Academy of Edron.
Player: hi
Milos: Oh hello. I hardly noticed you. I'm afraid I am a bit distracted at the moment.
Player: curse
Milos: This is a very interesting discovery! Somehow, the lycanthropes created tainted statues at the terminal points of the three ley lines intersecting underneath Cormaya. But the most powerful point of a ley line is its point of origin. ...
Milos: Thus I assume that there is a second statue at the source of each ley line. Those statues cause the evil that is tainting Cormaya's ground water. You have to travel along the three ley lines to find the source of each one. ...
Milos: Use the map I gave you earlier. It shows the point of origin of each listed ley line. If you reach those points I'm sure you will discover statues there, similar to those in the temple underneath Cormaya. ...
Milos: As it is a curse related to the moon, you will need a sun artefact to reverse it. A holy symbol of Suon should serve this purpose. Here, take mine for this mission.
Player: hi
Yoem: Hello Player! Do you need some equipment for your house?
Player: curse
Yoem: You succeeded! Thank you very much for your help, my friend. Please return to Edron and tell Daniel Steelsoul about it, he will be interested in this outcome, too.
Player: hi
Daniel Steelsoul: Greetings and Banor be with you, Player!
Player: curse
Daniel Steelsoul:
Player: hi
Daniel Steelsoul: Greetings and Banor be with you, Player!
Player: curse
Daniel Steelsoul:
```

TibiaWiki BR, the quest page's transcripts (rev 423388 :245-252, 258-270, 279-289, 306-317, 380-385, 402-407, 414-420,
437-441, 468-472, 478-483, 576-582; "Jogador" = the player):

```text
Jogador: Hi
Maeryn: Greetings, visitor. I wonder what may lead you to this dangerous place.
Jogador: The Curse Spreads
Maeryn: We tried to prevent this really hard. Cornell won't ferry anyone affected by the curse back to Edron. But somehow one or more cursed people must have slipped through the cracks. Now the curse reached Edron, maybe even Cormaya! ...
Maeryn: This is a catastrophe. I'm sure they need help in Edron but I can't leave Grimvale. The curse is very strong here and my people need me. Would you be willing to travel to Edron and aid them there?
Jogador: Yes
Maeryn: Thank you so much! Please travel to Edron and talk to Daniel Steelsoul. I'm sure he can tell you more about the spreading of the curse.
Jogador: Hi
Daniel Steelsoul: Greetings and Banor be with you, Jogador!
Jogador: The Curse Spreads
Daniel Steelsoul: Yes, recently we have a major problem here on Edron. Strange proceedings are troubling me as well as the common citizens. With each full moon, monsters are roaming the woods - monsters that we only knew from tales until now. ...
Daniel Steelsoul: They look like badgers and foxes who are transforming into humans. Unfortunately, it's the other way round: Peaceful citizens transform into feral beasts as soon as the moon is full...
Daniel Steelsoul: Some hunters even claim that they have spotted monstrous humanoid boars, wolves and bears. I know what is going on on Grimvale so I sent a messenger to Maeryn. She confirmed what I already feared: Those creatures are were-beasts....
Daniel Steelsoul: The so-called Curse of the Full Moon is spreading and reached Edron. I asked Maeryn for help but she has plenty of trouble on Grimvale and can't leave the island. ...
Daniel Steelsoul: Do you know something about this curse and - even more important - would you be willing to help us?
Jogador: Yes
Daniel Steelsoul: I'm very relieved to hear that. The most important thing right now is to cure the curse of as many affected people as possible. Maeryn already told me that the purple nightshade is able to revert the effects of lycanthropy. ...
Daniel Steelsoul: We tried this but it worked only partially. Strangely, we were able to cure the people living outside the town in the more rural parts of Edron. But there are also some affected people in the town itself and the nightshade doesn't have any effect....
Daniel Steelsoul: I'm neither a sage nor a magician. But I'm the one who is supposed to find a solution for this problem. Please pay a visit to the Magic Academy of Edron. Perhaps one of the mages there can help you.
Jogador: Hi
Milos: Oh hello. I hardly noticed you. I'm afraid I am a bit distracted at the moment.
Jogador: The Curse Spreads
Milos: I heard about this problem. It is, indeed, very strange that only the people who live inside the town cannot be healed by purple nightshade blossoms. But I have a theory: I have done some research on ley lines. ...
Milos: You could call them ancient, straight 'paths' in the landscape which have spiritual and arcane significance. This means, on a ley line, spells could be enhanced or weakened, potions or artefacts might work differently than expected. ...
Milos: One of those ley lines is crossing the town of Edron and I heavily suppose that this is the reason why the purple nightshade doesn't suffice to cure the curse. You have to find a way to potentiate the purple nightshade's efficacy. ...
Milos: I once did some research on the question 'How to increase the potency of herbal substances'. If you find my old notes they might help you.
Jogador: Ley
Milos: Most Tibian cultures have some knowledge about those straight lines that run across the landscape, connecting both, natural and sacred sites. Some also call them 'fairy paths' or 'spirit lines'. ...
Milos: As far as I know, in Zao they are called 'dragon lines'. Markers connecting the ley lines can be mounds, cairns, standing stones, stone circles, ponds, wells, shrines, temples or cross-roads.
Jogador: Hi
Milos: Oh hello. I hardly noticed you. I'm afraid I am a bit distracted at the moment.
Jogador: The Curse Spreads
Milos: You discovered my notes! Well done! If you find the recommended ingredients you can brew a potion that might cure the ley line enhanced form of the curse...
Milos: But as basic ingredient you need a special kind of nightshade. Not the purple but the crimson one. It is even rarer than the purple nightshade but Maeryn sent me one sample from Grimvale. Here, take it and put it to good use. ...
Milos: In addition, take this ancient inscription. It is a map of some of the known Tibian ley lines. Perhaps it can be of use for you.
Jogador: Ingredients
Milos: Just have a look at my notes. The required components are listed there.
Jogador: Crimson
Milos: This is a very rare subspecies of the purple nightshade. It grows exclusively on the small island Grimvale, and even there it is anything but common. In fact, it is so rare, it didn't even have a scientific name as of yet. ...
Milos: So, with becoming modesty, I called it 'solanacea coccinea'.
Jogador: Hi
Milos: Milos: Oh hello. I hardly noticed you. I'm afraid I am a bit distracted at the moment.
Jogador: Curse
Milos: Now you can brew a potion that might cure the ley line enhanced form of the curse. You have to distil the crimson nightshade first. You can use the alchemical devices in Sinclair's laboratory, here in the Academy. ...
Milos: Then you have to add the silver and gold powder, in this order! At last you add the Shadow Bite Berries.
Jogador: Hi
Daniel Steelsoul: Greetings and Banor be with you, Jogador!
Jogador: Potion
Daniel Steelsoul: You did a great job! I really have hope that this potion may cure the infected people here in town. At least I have trust in Master Milos' experience. But there's another problem: Cormaya. ...
Daniel Steelsoul: The curse reached Cormaya, too. Please go there and talk to Yoem.
Jogador: Hi
Yoem: Hello Jogador! Do you need some equipment for your house?
Jogador: Curse
Yoem: Yes, the Curse of the Full Moon has reached Cormaya, too. More and more people are affected but something is really strange: Some of them weren't bitten by were-beasts. So far we thought this is the only way to be infected....
Yoem: But now it's obvious that there has to be another way. If you ask me: I guess it's the ground water. Someone has to enter the caverns underneath Cormaya and investigate....
Yoem: In the east of the island there are tunnels where we often spot were-beasts at night. Perhaps you should start there.
Jogador: Hi
Yoem: Hello Jogador! Do you need some equipment for your house?
Jogador: Curse
Yoem: So I was right, it is the ground water! Please try to reverse this contamination. Unfortunately, I don't know anything about magic or arcane matters. But you could ask somebody at the Magic Academy of Edron.
Jogador: Hi
Yoem: Hello Jogador! Do you need some equipment for your house?
Jogador: Curse
Yoem: You succeeded! Thank you very much for your help, my friend. Please return to Edron and tell Daniel Steelsoul about it, he will be interested in this outcome, too.
Jogador: Hi
Daniel Steelsoul: Greetings and Banor be with you, Jogador!
Jogador: Curse
Daniel Steelsoul: I'm very happy that you could help the people of Cormaya. May Banor bless you. But I have one last request: The were-beasts are led by alpha leaders....
Daniel Steelsoul: Please seek out the subterranean caves of the lycanthropes on Edron and Cormaya and kill the alpha leader of each kind of were-beast, five altogether. This should weaken them enough to hold them at bay for quite a while.
Jogador: Hi
Daniel Steelsoul: Greetings and Banor be with you, Jogador!
Jogador: Curse
Daniel Steelsoul: You defeated the five alpha leaders! Well done, this should weaken them enough to hold them at bay for quite a while. Please take this pendant in return, it may be of use for you....
Daniel Steelsoul: The were-sickness won't disappear completely but it will be easier for us now. At least I hope so! Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half lion. ...
Daniel Steelsoul: Banor grant that this is just unfounded gossip and that the curse didn't spread further. Well, I guess, we will find out soon. Edron, for the time being, is a safer place now, thanks to you.
```

TibiaWiki BR "Milos" (rev 391930 :85-86):

```text
Jogador: curse / moon / werewolf
Milos: We scholars call it the were-sickness or the Curse of the Full Moon, but whether it is a disease or a curse is still unclear. Some claim it is similar to a contagious malady, others take the view that it is a curse in the classical magical sense.
```

CipSoft's book, the hastily scribbled note (s2ward `…/How_to_Increase_the_Potency_of_Herbal_Substances.txt`):

```text
How to increase the potency of herbal substances - basic thoughts and notes
potentiator -  reagent (herbal or chemical) that enhances the efficacy of a substance
potentiation - must take place at any part of the distillation process
reagent -  substance or compound added to a system to cause a chemical reaction
Use the following reagents -
[Underneath the last article, you spot two hastily drawn symbols: a crescent moon and a circle with a dot in its centre. "In powder form!" is scribbled underneath the symbols. Besides those two symbols you can read the word "Shadow Bite".]
```

Server messages read from screenshots (not copyable by script; read at 2-3x zoom where small): "You have found a piece of
parchment." (EN, BR 1-1..1-3); "You have found hastily scribbled note." (BR "4 nota.png"); "You quarry some silver
nuggets." (BR "Silvernuggets.png"); "Your questlog has been updated." (BR "Goldennuggets.png"); "You grind the silver
nuggets into fine, shimmering dust." (BR "Shimmeringdust.png"); "You pluck a tuft of shadow bite." (EN); the four
alchemy messages (EN 1-4, BR montage; identical to `CS.T` S:alchemy1-4); "You see nightshade distillate. It weighs 3.00
oz." (BR montage); "This location is the source of a ley line." (BR, three totems); "You remove the curse that was put on
this statue." (EN totem shot); "The water that flows into the basin stays fresh and clean now. Obviously the curse is
lifted." (EN clean basin).
