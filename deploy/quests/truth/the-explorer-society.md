# The Explorer Society Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: LIKELY OK -> VERIFIED |
| Tier, batch | P0 / P0-D (Travel and access gates II) |
| Chat, date | quest lane 1, 2026-10-07 |
| Static check | `tools/quest-audit`: 0 new problems; the three "unhandled" strange carvings of the baseline are the portal squares (`startup/tables/tile.lua` gives them uids 25018-25021) |
| Walkthrough test | `deploy/tests/es_full.lua` (the whole quest), `es_gates.lua` (what must not happen), `n3_explorer_society.lua` (the NPCs' plain topics); in `deploy/tests/quest-regression.ps1` as `es` |
| Commit | see the register row |

## The Quest in Short

The Tibian Explorer Society takes members at its bases in Port Hope (Angus) and Northport (Mortimer). To join, the
player brings a dwarven pickaxe (from Uzgod in Kazordoon, who first wants his family brooch back from the Dwacatra
prison, or found in a dwarven mine). Then four ranks of missions: novice (ice delivery, butterfly hunt, plant
collection), journeyman (lizard urn, bonelord secret, orc powder), relic hunter (elven poetry, memory stone, rune
writings) in any order within the rank, several at once; explorer (ectoplasm, spectral dress, spectral stone, astral
portals) one after another. Side missions: The Undersea Kingdom (Berenice, Liberty Bay, relic hunter and above), Lurik's
The Frozen Trench, The Island of Dragons and The Ice Music (Svargrond, after The Ice Islands Quest's "Formorgar Mines
3"), and the society's buy-backs (skull of Ratha, giant smithhammer, explorer brooch). Premium; level 0, 110+
recommended.

## Missions

| # | Mission | Starts with | Done when |
|---|---|---|---|
| 1 | Joining the Explorers | Angus or Mortimer: "join", "yes", "yes" | the pickaxe handed in at either base ("pickaxe", "yes") |
| 2-4 | The Ice Delivery, The Butterfly Hunt, The Plant Collection (novice; any order, several at once) | "ice delivery" / "butterfly hunt" / "plant collection", "yes" | the icicle (melts in 10 minutes; "no", "yes": another chance); three butterflies, purple, blue, red; three plant samples, jungle bells, witches cauldron, giant jungle rose |
| 5-7 | The Lizard Urn, The Bonelord Secret, The Orc Powder (journeyman; any order) | "lizard urn" / "bonelord secrets" / "orc powder", "yes" | the urn (Chor), the wrinkled parchment (the dark pyramid), the strange powder (Ulderek's Rock), each behind its sealed door |
| 8-10 | The Elven Poetry, The Memory Stone, The Rune Writings (relic hunter; any order) | "elven poetry" / "memory stone" / "rune writings", "yes" | 'Songs of the Forest' (Hellgate), the memory stone (Edron), the traced runes (Banuta's atypical structure) |
| 11 | The Ectoplasm (explorer) | "mission", "yes", "yes" | the ectoplasm container used on a freshly slain ghost, handed in |
| 12 | The Spectral Dress | "mission", "yes" | the Queen of the Banshees' permission ("spectral dress"), the dress from the box south of her; handed in: the achievement Explorer |
| 13 | The Spectral Stone | "mission": the other base's reports; the other base "mission"; back, "mission", "yes" | the spectral stone used on this base's carving, then the other base's |
| 14 | The Astral Portals | "mission" (or "spectral portals") | at once: 6 orichalcum pearls, a crown backpack (and 50 platinum coins: Open Questions); the Port Hope - Northport portal |
| 15 | The Island of Dragons (Lurik) | "mission", "yes" | the frozen dragon lord in Okolnir used (the scale); Lurik: 5000 gold with the scale, nothing without it |
| 16 | The Ice Music (Lurik, after 15) | "mission" (no question) | the resonance crystal used on the stalagmites north of Krimhorn; Lurik: the Liberty Bay - Svargrond portal |
| 17 | The Undersea Kingdom (Berenice) | "mission", "calassa", "yes", "yes" | the damaged logbook from the shipwreck at Calassa (Captain Max sails there, the helmet of the deep), "mission"/"calassa", "yes" |
| 18 | The Frozen Trench (Lurik, after 17; offered before 15) | "mission", "yes" | standing in front of the frozen human in the trench (a dive from the Venorean ship at Tyrsung); Lurik: the sea scout badge, the achievement Sea Scout |

## NPCs and Keywords

Lines: TibiaWiki's spoiler transcripts for the quest steps, CipSoft's transcripts (s2ward; copies in
`deploy/n3/src/explorer_society/`) for the topics around them.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Angus | 32670,32730,7 | "hi" -> "Greetings, what can I do for you?"; "join" -> "Do you want to join the explorer society?" ... ; every mission's offer, acceptance, question and thanks (TW, 2025-02-11 revision); member: "join" -> "But you are already a member, Player."; after the quest: "missions" -> "There are no new missions available right now.", "portals" -> "The portals should be ready to be used now. ..."; "ratha" (returned) -> "Ratha was a great explorer ... Thank you for returning his remains."; "giant smith hammer" (returned) -> "... until you brought us one. Thank you again."; "bye" -> "Good bye."; vanish -> "How rude!" (CipSoft) | base 1 of the spectral stone |
| Mortimer | 32500,31627,7 | the same quest lines (TW: his "mission" for the spectral stone, "skull of ratha", "giant smithhammer"); his other topics: none recorded (Angus' generic lines used) | base 2 |
| Uzgod | 32664,31894,9 | "pickaxe" -> "True dwarven pickaxes having to be maked by true weaponsmith! You wanting to get pickaxe for explorer society?" ... the brooch story (4 messages), "brooch" -> "You got me brooch?" ... "Here you have it." (TW); otherwise "pickaxe" -> "... Me order book full though." (CipSoft) | JoiningTheExplorers 1 -> 2 (Dwacatra door), 3 -> 4 (the pickaxe) |
| The Queen of the Banshees | 32260,31866,14 | "spectral dress" -> "Your wish for a spectral dress is silly. ..." (TW) | BansheeDoor 1 |
| Berenice | 32359,32812,7 | "hi" -> "Greetings, what can I do for you? If you're interested in the explorer society, just ask me." (CipSoft); "mission" -> "The most important mission we currently have is an expedition to Calassa."; "calassa" -> the question, the 8-message explanation, "Excellent! ..."; later "calassa" -> "Captain Max will bring you ..."; back: "OH! So you have safely returned ..." (TW); after: "mission" -> "There are no more missions available right now.", "calassa" -> "An astonishing place. ...", "rank" -> "You are a relic hunter of the explorer society." (CipSoft) | relic hunter and above |
| Captain Max | 32298,32895,6 and 31915,32710,6 | "calassa" -> "Should I bring you to Calassa for 200 gold?"; at Calassa "passage"/"liberty bay" back (ours as before) | CalassaQuest >= 1; the helmet of the deep rented for 5000 (relic hunter, TW) |
| Lurik | 32318,31135,7 | "hi" -> "Welcome to the explorer society headquarter of Svargrond, Player!"; the three missions' lines (TW); "mission" with nothing to give -> "Sorry, I have no mission available." (TW); after The Ice Music -> "I currently have no further missions for you, my friend. ..." (CipSoft); "rank" -> "You are a novice / an explorer of the explorer's society."; "badge" -> "You have no special badge earned yet." / "You have been awarded the sea scout badge." (CipSoft, TW) | the Ice Islands' own "mission" steps (The Contact) come first |
| Elvith | 32670,31607,7 | "songs of the forest" -> where the book went (TW); a new copy for 500 gold (TW item page) | the book taken from the Hellgate box |

## Quest Log

TibiaWiki quotes no Quest Log texts for this quest; the texts are OTServBR's (unchanged), in CipSoft's plain style.
TibiaWiki BR: the side missions are part of the entry ("Para que essa quest fique como completada no Quest Log, você
deverá fazer as missões secundárias"). Mission 18, The Frozen Trench, had no entry: its texts are ours (Open Questions).

| Mission | Value | Text |
|---|---|---|
| The Frozen Trench (ours) | 1 | Lurik fears for an explorer who went down into the Frozen Trench and never came back. Ask Buddel for a passage to Tyrsung, find the Venorean hunters' ship on the southern coast and dive into the trench to look for him. |
| | 2 | You found the explorer frozen in the ice of the trench. Report to Lurik in Svargrond. |
| | 3 | You told Lurik about the frozen explorer and were granted the sea scout badge. |

The other 17 missions keep their texts (`lib/core/quests/catalog/028_the_explorer_society.lua`).

## Items and Positions

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| dwarven pickaxe / family brooch | 4845 / 4834 | brooch box 32598,31934,15 (Dwacatra) | uid 14029, door aid DwacatraDoor | joining |
| ice pick / icicle | 4872 / 4837 | sharp icicles 4994 at 32133,31688,9 (Folda) | - | the icicle melts in 10 minutes (decay started by the script) |
| butterfly kits | 4863 empty; purple 4865, blue 4866, red 4864 (TW) | corpses 4992 purple, 4993 blue, 4991 red | - | the kit on a fresh corpse |
| botanist's containers | 4867 empty; bells 4868, cauldron 4870, rose 4869 (TW) | jungle bells 3874 (e.g. 32577,32815,7), witches cauldron 3885 (32764,32710,7), giant jungle rose 3878 (32771,32743,7) | - | the container on the plant |
| funeral urn | 4847 | 32957,32834,8 (Chor) | uid 40041, door ChorurnDoor | |
| wrinkled parchment | 4846 (TW; Black Bert) | box 33308,32279,12 (the dark pyramid) | uid 14030, door BonelordsDoor | |
| strange powder | 4838 (TW; Black Bert) | box 32967,31719,2 (Ulderek's Rock) | uid 14031, door OrcDoor | |
| elven poetry book | 4844 | chest 32704,31605,14 (Hellgate) | uid 14032, door ElvenDoor | |
| memory stone | 4841 | box 33152,31640,11 (Edron) | uid 14033, door MemoryStoneDoor | a bought one is refused before the box |
| tracing paper / traced runes | 4842 / 4843 | obelisk 2199 at 32754,32559,9 (Banuta) | uid 3010 | |
| ectoplasm container | 4852 / 4853 | a ghost's remains 4094 | - | |
| spectral dress | 4836 | box 32259,31949,14 (Ghostlands) | uid 14034, door BansheeDoor | |
| spectral stone | 4840 | strange carvings 32665,32736,6 (Port Hope), 32497,31622,6 (Northport) | uids 25018, 25019 (`startup/tables/tile.lua`) | the portal squares too |
| orichalcum pearl / crown backpack | 5021 / 9605 | | | the portals take one pearl |
| Liberty Bay / Svargrond portals | | 32358,32807,6 / 32321,31137,6 | uids 25020 / 25021, doors IceMusicDoor | after The Ice Music |
| damaged logbook | 6124 (TW; Black Bert) | box 31937,32771,13 (Calassa) | uid 14035, door CalassaDoor | |
| Calassa dive | 470 | 31914-31915,32716,6 | aid 2070 | helmet of the deep or depth galea |
| scale from a frozen dragon | 7314 | frozen dragon 7295 at 32321,31455,9 (Okolnir) | uid 40042 | |
| resonance crystal | 7242 / 7315 | icicles 6966 at 32078,31217,7 (Hrodmir) | uid 40043 | "You recorded the ice music." |
| Frozen Trench dive | 470 | 32365-32366,31372,6 (the Venorean ship at Tyrsung) | position MoveEvent (ours) | after The Undersea Kingdom, with a diving helmet; lands 32366,31372,11; back by the map's teleport (uid 14434) |
| the frozen human | 7303 | 32358,31392,12; the square in front 32358,31393,12 | uid 15032 | on Lurik's mission: found |
| skull of Ratha / giant smithhammer / explorer brooch | 3207 / 3208 / 4871 | Amazon camp 32845,31917,6; Plains of Havoc 32776,32253,8; a dead human 32636,31873,10 | chests 6083, 6078, 6019 | 250, 250 (once each), 50 gold |

## Creatures and Bosses

On the way: dwarves (Dwacatra), minotaurs (Folda, the dark pyramid), lizards (Chor), orcs (Ulderek's Rock), elves
(Hellgate), Edron's hero cave, apes (Banuta), ghosts and banshees (Ghostlands), quara (Calassa, the Frozen Trench),
frost dragons (Okolnir). Butterflies (purple, blue, red) for the hunt. No boss.

## Rewards

The ice pick, the spectral stone (used up), 6 orichalcum pearls, a crown backpack, 5000 gold (Lurik's scale), 250 + 250
+ 50 (buy-backs); the achievements Just in Time (with The Travelling Trader Quest's Wednesday mission), Explorer (at The
Spectral Dress) and Sea Scout (The Frozen Trench); the right to buy atlases (relic hunter), orichalcum pearls and crown
backpacks (after The Astral Portals); the portals Port Hope - Northport and Liberty Bay - Svargrond; Calassa and the
Frozen Trench. Once per character. Gold the NPCs pay goes into the bags, and what does not fit into the bank, as an NPC's
sale does (Canary's `npc.cpp`).

## Gates and Timers

Premium (everyone is premium here, D5); the portals check it too. The icicle melts in 10 minutes. The ranks: each needs
the three missions of the rank below. Berenice: relic hunter. Lurik: a member who finished The Ice Islands Quest up to
"Formorgar Mines 3" (its questline 39).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "The Explorer Society Quest/Spoiler" | 1090719, 2025-02-11 (before 15.11's cutoff) | the method, the order rules, every quest line |
| TibiaWiki spoiler history | 274694 (2009-12-23): "If you've done Calassa right Lurik will give you The Frozen Trench. Then you will be able to ask for this one"; 472881 (2012) and later: "any order" | Lurik's order; the rank rules |
| TibiaWiki "The Explorer Society Quest", "Explorer", "Sea Scout", "Just in Time", "Frozen Trench", item pages (Ice Pick, Icicle, Orichalcum Pearl, Crown Backpack, Helmet of the Deep, Depth Galea, Damaged Logbook, Wrinkled Parchment, Strange Powder, Giant Smithhammer, Skull of Ratha, Explorer Brooch, Elven Poetry Book, the kits and containers), NPC pages, "Lurik/Transcripts", "Uzgod/Transcripts" | 2021-2025 | rewards, achievements, item ids and prices, Lurik's and Uzgod's lines |
| TibiaWiki BR "The Explorer Society Quest" | published 2026-05-27 (the parts used describe 2010-era content) | "the first three ranks: started and handed in at once"; the Explorer achievement at the dress; 50 platinum coins at The Astral Portals; the side missions in the Quest Log |
| CipSoft transcripts (github.com/s2ward/tibia, HEAD 8824eb38) | copies in `deploy/n3/src/explorer_society/` | Angus, Lurik, Berenice, Uzgod: plain topics and the answers after the quest |
| CipSoft's trade data in our 15.11 client (`tools/npc-shops.php`) | 15.11 | the trade lists kept (the skull and the smithhammer stay sellable) |
| Our map (quest-audit's map index, mapaudit) | 2026-10-07 | every box, door, plant, carving, dive square and the frozen human |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| The missions of ranks I-III came one after another (the questline read as exact values): no "any order", nothing taken together | Angus, Mortimer, every item script | fixed: one shared dialogue `lib/quests/the_explorer_society.lua` (the ranks from the missions' own storages; the questline kept at each rank's floor for the other quests that read it) |
| The Elven Poetry was handed in with "elven book" | Angus, Mortimer | fixed: "elven poetry" (TW) |
| Mortimer's "farmine" (The New Frontier) used the spectral dress's topic: "farmine", "yes" put any player on the dress mission (questline 48); Angus' "farmine" used the joining's topic | Mortimer, Angus | fixed: the society's questions have their own numbers; test `es_gates` |
| Mortimer refused every trade before The Astral Portals (no kit or container could be replaced); his buy questions led nowhere | `npc/mortimer.lua` | fixed: trade open; the atlas from relic hunter, pearls and crown backpack after The Astral Portals (Angus, Mortimer, Berenice, Lurik) |
| Wrong item ids: the wrinkled parchment 173 ("parchment"), the strange powder 13974 (another quest's), the damaged logbook 21378 ("torn log book"), the giant smithhammer 12510 ("hammer of mighty cheating"), Angus' "old parchment" 5956 (a lottery ticket); the kits and plant samples in the wrong colour order | boxes, chest 6078, Angus, the item scripts | fixed (TW item pages) |
| The ectoplasm's two lines and Uzgod's brooch story were separate says: only the last reached the player | Angus, Mortimer, Uzgod | fixed: one message table each |
| Uzgod took the brooch, then asked about the pickaxe: a talk cut short there (a goodbye, a step away) left the player with neither, and the brooch box was spent | `npc/uzgod.lua` | fixed: "pickaxe" or "brooch" asks again (`BroochReturned`); test `es_gates` |
| The ectoplasm container used on no item (a creature, nothing) stopped with a Lua error | `actions_ectoplasm_container.lua` | fixed |
| The icicle never melted (an item a script adds starts no decay) | `actions_icicle.lua` | fixed: its decay is started |
| The achievements Explorer, Sea Scout and Just in Time were never given | | fixed |
| Lurik never offered The Island of Dragons (his check needed its own result first), so The Ice Music and the Liberty Bay portal were closed; without the scale he refused the report | `npc/lurik.lua` | fixed: TW's order and lines, the report without the scale (no gold) |
| The Frozen Trench did not exist: no mission, no way down from Tyrsung, nothing at the frozen human | | built: Lurik's lines (TW), the dive squares, the frozen human square, the Quest Log mission (ours) |
| Berenice asked for an explorer's step (the rune writings), not relic hunter; her greeting and her answers after Calassa were OTServBR's | `npc/berenice.lua` | fixed |
| The Calassa-side Captain Max asked "Do you want me to do it?" with no answer to "yes" | `npc/captain_max_calassa.lua` | fixed |
| The skull of Ratha and the explorer brooch paid nothing in the talk ("here is your reward"); the brooch talk could never start (its storage was never set) | Angus, Mortimer | fixed: 250 once (skull), 250 once (smithhammer), 50 each (brooch), as TW |
| The Calassa dive did not take the depth galea's second id 14258 | `movements_calassa.lua` | fixed |
| A lost elven poetry book could not be replaced | `npc/elvith.lua` | fixed: 500 gold (TW) |
| The quest NPCs had none of their CipSoft topics; Uzgod's goodbye lacked the name, Mortimer greeted with the default line | Angus, Mortimer, Lurik, Berenice, Uzgod | added by N3 (`deploy/n3/p0d_build.php explorer`) and their greetings/goodbyes |

## Open Questions

- **50 platinum coins at The Astral Portals:** TibiaWiki BR lists them with the pearls and the backpack; TibiaWiki EN's
  infobox names only 5250 gold for the whole quest (Lurik's 5000 + the skull's 250). Kept as upstream had it.
- **Lurik's missions need a member** (ours): the sources name The Ice Islands Quest only; Lurik asks for "an
  experienced explorer". The Ice Music after The Island of Dragons follows his lines ("I might have another mission for
  you later"); TibiaWiki's table says "none".
- **Lines no source has (ours, CipSoft's style, for the owner to confirm):** the frozen human's message "You have found
  a frozen human. You should report back to Lurik."; the three Quest Log texts of The Frozen Trench.
- **Silence where no source records a line:** a mission asked again while under way, a "yes" without the item, a
  non-member's "mission".
- **Lost items with no second source** (as far as the sources say): the spectral stone, the resonance crystal; the ice
  pick (a lost one: unknown). Recorded in the tracker.
- **The Frozen Trench without The Undersea Kingdom:** the dive is refused silently (no source records a message).
