# The Curse Spreads (Grimvale Quest) - Edron, Cormaya and the five alpha leaders

Design for a game chat that builds the whole mission in one sitting (written 2026-10-04 while the owner slept,
decisions delegated: every choice no source settles is marked **(D-CSn)** and listed under "Decisions made for the
owner"; each is *decided for the owner (delegated 2026-10-04), to confirm*). Shape and rules as
`deploy/LION-SANCTUM-DESIGN.md` (An Ancient Feud, already built). Tracker rows: `deploy/LAUNCH-PLAN.md` "Findings
(Lion Sanctum chat)" item (1) and "N4 Missing NPCs".

**Scope (D-CS1).** CipSoft's own transcript has Daniel ask for the five alpha leaders only *after* "you could help
the people of Cormaya", so the leaders and the Foxtail Amulet cannot be built alone: this design covers the whole
mission as TibiaWiki describes it - Edron (Milos, his notes, the cure), Cormaya (Yoem, the Moonshadow Temple riddle,
the Last Sanctum, three ley-line totems), the five leaders, Daniel's reward.

## Built (game content chat, 2026-10-04)

Built as designed (PATCHES row "The Curse Spreads"; owner: the Last Sanctum's flame and both death portals open only
through the quest (D-CS5, D-CS6); the rest to confirm), with these differences, all from the tests:
- **The tests greet again after every visit.** A check that walks the bot onto the flame or a death portal takes it
  out of Yoem's or Daniel's range, so the NPC ends the talk (walkaway); cs4 and cs5 say "hi" again before the next
  line (their first run had Yoem and Daniel silent).
- `cs8_full` (the whole mission in one run) was not written: cs1-cs6 cover every step, cs6 with a real alpha leader
  kill, and the An Ancient Feud set ran again (af1, af7, af8, af11, gv1, af4 through GOD's client).
- **af8_full** (An Ancient Feud) now puts back its three real kills' Bestiary counts and gives the bot no weapon
  proficiency (a small hit for the credit, the killing blow by no one): found by Bot Tester 1's database compare.
- The An Ancient Feud tests reset the new `GrimvaleQuest.Started` key (`AF.setStage` sets it).
- A build-script slip duplicated `onUsePick`'s first line in `register_actions.lua`; the LuaJIT syntax check of every
  touched file caught it before the restart.

## Sources

- **CipSoft transcripts** (github.com/s2ward/tibia, branch main): `Edron/Daniel_Steelsoul.txt` has every Daniel
  line of the mission ("Curse / Moon / Were" question and "Yes", the alpha-leader request, the reward, the
  thanks); `Edron/Milos.txt` has his quest topics (dust/powder, gold/silver, brew, crimson, ley, enhanced/potion,
  curse/moon/werewolf "Well done!..."). `Cormaya/Yoem.txt` does not exist (404).
- **TibiaWiki EN** (MediaWiki API): "Grimvale Quest" (infobox: rewards Foxtail Amulet + achievement Over the Moon;
  dangers list the five leaders), "Grimvale Quest/Spoiler" (all steps, coordinates, and the Transcripts section:
  Daniel's "potion", Milos' two "curse" speeches and "notes", Yoem's three "curse" answers; Daniel's last two
  answers are empty there - CipSoft's file has them), "Daniel Steelsoul/Transcripts", "Milos/Transcripts",
  "Last Sanctum" (the entering message), "Ley Line" (the three lines and their ends), item pages (ids, weights,
  Black Bert sells the notes, nuggets, crimson blossoms, symbol, tablet and distillate), the five creature pages
  (race ids, 20 h cooldown, "must be fought alone"), "Over the Moon" (id 437), "Foxtail Amulet" (27565),
  "How to Increase the Potency of Herbal Substances (Book)" (the hastily scribbled note's text).
- **TibiaWiki screenshots** (downloaded to scratch, read): the parchment message, the four alchemy messages, the
  shadow bite message, the totem message, the clean-basin message, the 5x5 puzzle's solution (a V).
- **Our datapack**: the five bosses and their slabs (`scripts/quests/grimvale/actions_portal_minis_grimvale.lua`,
  20 h, owner 2026-10-02), `reward_chest.lua` (participants = the boss's target list), `MoonHunts.creditedPlayers`,
  An Ancient Feud's lib and tests, Black Bert's shop, items.xml.
- **Our map**: `tools/mapaudit` (FIND, DUMPBOX, BOX, NEAR) plus a read-only PHP teleport reader (scratch
  `otbm_tp.php`: every teleport's source and destination) and a same-floor walk check (scratch `bfs.php`).
- **Database** (read-only SELECT): nobody holds any storage 45150-45200; Bot Tester 1 = id 14, level 48 knight,
  1,035/1,035 hp, 475 mana, cap 1,845, soul 158, at 32367,32230,7.
- Not reachable: TibiaWiki BR (Cloudflare challenge on its API); Crystal Server has no Curse Spreads code (its
  Daniel, Milos and Yoem files were checked); firecrawl not used.

## What the map holds (checked)

| Place | Our map |
|---|---|
| Daniel Steelsoul | spawn 33192,31796,7 (Edron castle, safe) |
| Milos | spawn 33259,31826,3 (academy north-west tower, 4 up) |
| Notes, gold (floor +4) | central tower z3: 25 bookcases (2435-2440): 33263,31834-31836; 33265-33266,31831; 33267-33269,31830; 33264,31832-31833; 33266-33270,31833; 33264,31837-31838; 33266-33268,31836; 33266-33268,31838; 33269-33270,31836 |
| Notes, silver + shadow bite (floor +3) | central tower z4: the same 25 plus 33271,31833, 33269,31838 and 33270,31838 (28) |
| Hastily scribbled note | Puffels' room, south tower cellar (Puffels 33267,31848,8): **no box** (a big table 33267-33269,31846-31847,8 only); free square 33270,31849,8 |
| Wooden grinder ("two floors below Milos") | z5 below Milos: an empty fenced gravel room 33256-33262,31824-31827,5 (gate 33260,31823,5): **no grinder** (21573 exists only at 33689,32189,7 and 32012,32908,7); free square 33259,31826,5 |
| Alchemical devices (Sinclair's lab, "the one in the north") | z2 lab (Sinclair 33268,31835,2): the north counter 33267-33269,31830 carries **weird machine 8993 at 33268,31830,2** (the screenshots' device); others: 8994 33267,31837; strange apparatus 8975 33270,31837, 8974 33271,31836; 8993 33269,31840 |
| Shadow bite plants (27459) | 33070,31924,9; 33069,31986,9; 33122,31955,9 (Edron lycanthrope cave, monsters). TibiaWiki's fourth (Earth Elemental cave 33156,31715,9) is missing |
| Gold nuggets (27488, immobile) | 33051,32084,12 and 33051,32085,12 (Corym mines) |
| Silver nuggets (27489, immobile) | 33039,32036,13 and 33040,32036,13; decoys "in front of the Corym Ratter": 32997-32998,32019-32020,12 |
| Edron lycanthrope cave | entrance 33179,31922,7 (TibiaWiki); slabs (earth portals) Bloodback 33167,31977,8, Darkfang 33055,31910,9, Sharpclaw 33128,31971,9 |
| Moonshadow Temple riddle (Grimvale dungeon, z11) | **complete**: levers 9125 at 33446-33450,31573,11 (one per column), grid 33446-33450 x 31574-31578: white stone tile 463 on the top row, stone tile 429 below; the player stands at 33446-33450,31572 |
| Cormaya entrance | pitfall 21972 at 33351,32004,7 (warning sign 33351,32002) -> z8 cave -> pitfall 1080 at 33364,32008,8 -> z9 pocket (182 squares, 33362-33400 x 32006-32031) |
| Last Sanctum gate | **mystic flame 1959 at 33399,32025,9 -> 33407,32020,9** (map teleport: open for everyone today); the mirror room 33397-33400,32022-32028,9 (wall mirrors 8667/8689/8753/8754) is on the pocket side; the way back: flame 1959 at 33405,32020,9 -> 33399,32023,9 |
| Last Sanctum | z9 region of 1,724 squares (33349-33444 x 32014-32100): Shadowpelt's slab 33402,32097, Black Vixen's 33442,32051, the Cormaya death portal, the ramp 33352,32093,9 down to the basin room. Same-floor walk check + floor-change search (z8-z10): its only ways in are the flame and the Edron death portal |
| The basin (z10) | room 33340-33358 x 32068-32080: water 33344-33354 x 32071-32075 with three dark stone piles 27329 at 33346/33349/33352,32073 (33349,32073 = TibiaWiki's ley-line point); statues 27337 werebadger 33343,32073, 27332 werewolf 33345,32070, 27330 werebear 33349,32070, 27334 wereboar 33353,32070, 27338 werefox 33355,32073; reached only by the ramp |
| Death portals | Edron 25047 at 33064,31977,9 -> 33429,32082,9; Cormaya 25048 at 33429,32083,9 -> 33065,31977,9: **map teleports, open for everyone today** |
| Ley-line ends (totems 27323/27324) | **all three missing**. Krailos 33680,31630,7 dry floor, free (TibiaWiki "Ley Line" gives 33674,31626, also free); Banuta 32809,32583,7 = centre of the cross-shaped shallow pool in the southernmost building (exactly TibiaWiki's screenshot; water, so "blocked"); Vengoth 32949,31489,6 rock floor, free |
| Yoem | spawn 33304,31965,7 (Cormaya village) |

## What real Tibia does (step by step) and what we have today

| Real Tibia (TibiaWiki spoiler, CipSoft) | Today |
|---|---|
| Daniel "curse": the curse reached Edron; "yes": visit the Magic Academy | Daniel has no "curse"/"moon"/"were"/"potion" (N4) |
| Milos "curse": ley lines; find my old notes | Milos: N2 topics only |
| Four notes: gold parchment (central tower +4), silver and shadow bite parchments (+3), hastily scribbled note (box near Puffels, south tower -1) | items exist (Black Bert sells all four); no script, no box |
| Milos "notes": crimson nightshade blossoms + stone tablet with ley lines | - |
| Shadow bite berries from the plant in the Edron lycanthrope cave; gold and silver nuggets mined with a pick in the Corym mines (Hidden Threats access); ground at the wooden grinder two floors below Milos | plants and nuggets on the map, no scripts; grinder missing |
| The north alchemical device in Sinclair's lab: crimson, silver dust, gold dust, berries, in this order -> nightshade distillate | device on the map, no script (Black Bert sells the distillate) |
| Daniel "potion": takes it, sends to Yoem | - |
| Yoem "curse": the ground water; investigate the eastern tunnels | Yoem: shop only |
| The Moonshadow Temple (Grimvale dungeon): 5 levers, form a V, pull any lever: "*click*", light, tiles reset; then the Last Sanctum's mystic flame lets you in ("In the Moonshadow Temple you proved to be worthy...") | puzzle on the map, no script; the flame lets everyone in |
| Near the basin: "The clean water changes..." -> Yoem -> Milos "curse": golden symbol of Suon | basin on the map, no script |
| Symbol used on the dark stone totems at Krailos, Banuta, Vengoth: "You remove the curse that was put on this statue." | totems missing (Black Bert sells the symbol) |
| Basin again: "The water that flows into the basin stays fresh and clean now..." -> Yoem -> Daniel "curse": kill the five alpha leaders | - |
| Bloodback, Darkfang, Sharpclaw (Edron cave), Shadowpelt, Black Vixen (Last Sanctum), alone, every 20 hours | the five reward bosses and slabs work (20 h, owner 2026-10-02); no quest credit |
| Daniel "curse": the Foxtail Amulet; achievement Over the Moon (TibiaWiki: needs The Curse of the Full Moon too); the death portals now link the two caves | amulet has no source in the game; achievement never given; portals open for all |

## The steps

Stage = `GrimvaleQuest.CurseSpreads.Questline` (45164). "Source" = whose words. Keys: C = CipSoft (s2ward),
W = TibiaWiki EN spoiler transcripts, S = TibiaWiki screenshot, *ours* = written for LunarisOT.

| Stage | Trigger | Says / shows (source) | Changes |
|---|---|---|---|
| 0 -> 1 | Daniel "curse"/"moon"/"were" -> question (C); "yes" (C) | DQ, then DY (below) | stage 1; `Started` 1 |
| 1 -> 2 | Milos "curse"/"moon"/"werewolf" | M1 (W) | stage 2 |
| (2) | a central-tower bookcase on z3 (gold) or z4 (silver, then shadow bite), the box at 33270,31849,8 (hastily note), only on stage 2 and only when the player holds none of that note (D-CS8) | "You have found a piece of parchment." (S) / "You have found a hastily scribbled note." (*ours*) | +27372 / 27371 / 27443 / 27370 |
| 2 -> 3 | Milos "notes" holding 27370, 27371, 27372, 27443 (kept by the player) | M2 (W) | +27465 crimson blossoms, +27464 stone tablet; stage 3 |
| (1-3) | pick on 27488 / 27489 (only stages 1-3, only without nuggets or dust of that metal, D-CS9) | *ours*: "You mine some gold nuggets." / "You mine some silver nuggets." | +27444 / +27445 |
| (any) | 27444 / 27445 on any wooden grinder 21573 | *ours*: "You grind the gold nuggets into fine gold dust." / "...silver nuggets into fine silver dust." | -nuggets, +27446 / 27447 |
| (1-3) | the shadow bite plant 27459 (only stages 1-3, only without berries) | "You pluck a tuft of shadow bite." (S) | +27460 |
| (1-3) | on the weird machine at 33268,31830,2: 27465, then 27447, then 27446, then 27460 | the four messages (S, below); wrong order: *ours* "That is not the next ingredient." | each takes its item; `Distillate` 1, 2, 3; the fourth gives 27461 and sets `Distillate` 0 |
| 1-3 -> 4 | Daniel "potion" holding 27461 (a bought one too, D-CS10) | DP (W) | -27461; stage 4 |
| 4 -> 5 | Yoem "curse" | Y1 (W) | stage 5 |
| (any) | a lever at 33446-33450,31573,11 | not V: its column's white tile moves one row south (bottom -> top); V (rows 1,2,3,2,1) standing: "*click*" (W, sound) + light on the five tiles, all back to the top row (D-CS11) | `Ritual` 1 (the puller) |
| (any) | stepping on the flame 33399,32025,9 | `Ritual` 1: to 33407,32020,9 + "In the Moonshadow Temple you proved to be worthy. As you enter each wall mirror shows the reflection of a different were-beast." (W "Last Sanctum"); else pushed back + *ours* "The flame does not let you pass." | - |
| 5 -> 6 | entering the basin zone 33342-33356 x 32069-32077, z10 | "The clean water changes as soon as it flows into the basin. Obviously this is the spot where Cormaya's water gets tainted." (W) | stage 6 |
| 6 -> 7 | Yoem "curse" | Y2 (W) | stage 7 |
| 7 -> 8 | Milos "curse" | M3 (W) | +27499 golden symbol of Suon; stage 8 |
| (8) | 27499 used on a created totem 27323 (stage 8, not yet cleansed by this player) | "You remove the curse that was put on this statue." (W, S) | `Totems` bit 1 Krailos / 2 Banuta / 4 Vengoth; the symbol stays |
| 8 -> 9 | the basin zone with all three bits | "The water that flows into the basin stays fresh and clean now. Obviously the curse is lifted." (W, S) | stage 9 |
| 9 -> 10 | Yoem "curse" | Y3 (W) | stage 10 |
| 10 -> 11 | Daniel "curse"/"moon"/"were" | DA (C) | stage 11 |
| (11) | a leader dies; every reward participant on stage 11 (D-CS2) | (Quest Log refresh, no message) | `Alphas` bit 1 Bloodback / 2 Darkfang / 4 Sharpclaw / 8 Shadowpelt / 16 Black Vixen |
| 11 -> 12 | Daniel "curse"/"moon"/"were" with all five bits | DR (C) | +27565 Foxtail Amulet, achievement "Over the Moon" (D-CS3); stage 12 |
| 12 | the death portals | to the other end (map destinations); before stage 12 pushed back + "You don't have the permission to use this portal." (the datapack's Forgotten Knowledge line, D-CS6) | - |

Between steps the NPCs repeat one part of the current step's line (D-CS12, as D-AF4).

2026-10-15 (playtest chat A, A4; the truth sheet `deploy/quests/truth/grimvale-quest.md`), the rows above that changed:
the box stands at 33269,31844,8 (row (2)); 2 -> 3 also on Milos' "curse"/"moon"/"werewolf" with the four notes; the
mining and grinding lines are CipSoft's for silver ("You quarry some silver nuggets.", "You grind the silver nuggets
into fine, shimmering dust."), ours by analogy for gold; row (8): the symbol is used where the player stands (no "use
with" in the client), 2 squares or fewer from a totem, the holy effect on the player; the stone tablet says "This
location is the source of a ley line." within 4 squares of a totem; row (11) and every other flag, bit or item that
changes the mission's Quest Log text sends "Your questlog has been updated." (after its line); the fourth shadow bite
plant (33156,31715,9) is created at startup.

## NPCs

### Daniel Steelsoul (`npc/daniel_steelsoul.lua`, branches before "mission"; topic 40 for the question)

| Stage | Words | Answer (source) |
|---|---|---|
| 0 | curse / moon / were | **DQ** (C): "Yes, recently we have a major problem here on Edron. Strange proceedings are troubling me as well as the common citizens. With each full moon, monsters are roaming the woods - monsters that we only knew from tales until now. ..." / "They look like badgers and foxes who are transforming into humans. Unfortunately, it's the other way round: Peaceful citizens transform into feral beasts as soon as the moon is full. ..." / "Some hunters even claim that they have spotted monstrous humanoid boars, wolves and bears. I know what is going on on Grimvale so I sent a messenger to Maeryn. She confirmed what I already feared: Those creatures are were-beasts. ..." / "The so-called Curse of the Full Moon is spreading and reached Edron. I asked Maeryn for help but she has plenty of trouble on Grimvale and can't leave the island. ..." / "Do you know something about this curse and - even more important - would you be willing to help us?" |
| 0, topic 40 | yes | **DY** (C; part 2 with W's "effect. ..." for C's "effect....", D-CS14): "I'm very relieved to hear that. The most important thing right now is to cure the curse of as many affected people as possible. Maeryn already told me that the purple nightshade is able to revert the effects of lycanthropy. ..." / "We tried this but it worked only partially. Strangely, we were able to cure the people living outside the town in the more rural parts of Edron. But there are also some affected people in the town itself and the nightshade doesn't have any effect. ..." / "I'm neither a sage nor a magician. But I'm the one who is supposed to find a solution for this problem. Please pay a visit to the Magic Academy of Edron. Perhaps one of the mages there can help you." |
| 0, topic 40 | no | nothing (topic reset; no source has a line, as "lion" -> "no") |
| 1-3 | curse / moon / were | DY part 3 |
| 1-3, holding 27461 | potion | **DP** (W): "You did a great job! I really have hope that this potion may cure the infected people here in town. At least I have trust in Master Milos' experience. But there's another problem: Cormaya. ..." / "The curse reached Cormaya, too. Please go there and talk to Yoem." ("potion" otherwise: no answer) |
| 4-9 | curse / moon / were | DP part 2 |
| 10 | curse / moon / were | **DA** (C): "I'm very happy that you could help the people of Cormaya. May Banor bless you. But I have one last request: The were-beasts are led by alpha leaders. ..." / "Please seek out the subterranean caves of the lycanthropes on Edron and Cormaya and kill the alpha leader of each kind of were-beast, five altogether. This should weaken them enough to hold them at bay for quite a while." |
| 11, fewer than five | curse / moon / were | DA part 2 |
| 11, all five | curse / moon / were | **DR** (C): "You defeated the five alpha leaders! Well done, this should weaken them enough to hold them at bay for quite a while. Please take this pendant in return, it may be of use for you. ..." / "The were-sickness won't disappear completely but it will be easier for us now. At least I hope so! Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half lion. ..." / "Banor grant that this is just unfounded gossip and that the curse didn't spread further. Well, I guess, we will find out soon. Edron, for the time being, is a safer place now, thanks to you." |
| 12 | curse / moon / were | **DT** (C): "Thank you again for your assistance, \|PLAYERNAME\|! The Curse of the Full Moon still exists on Edron. But thanks to your heroic deeds we can keep it within certain bounds. At least I hope so! ..." / "Yesterday a travelling salesman told me that he spotted a feral creature in the Darama desert that looked like half man and half lion. Banor grant that this is just unfounded gossip and that the curse didn't spread further. ..." / "Well, I guess, we will find out soon. Edron, for the time being, is a safer place now, thanks to you." |

"lion" (An Ancient Feud) stays as built and independent (TibiaWiki: the missions are independent). The N3 header
comment "curse/moon/were stay N4" lives in `deploy/n3/ancient_feud.json`: update it there and re-run n3-apply.

### Milos (`npc/milos.lua`: a CALLBACK_MESSAGE_DEFAULT for the quest words; plain topics through N3, D-CS16)

| Stage | Words | Answer (source) |
|---|---|---|
| 0 | curse / moon / werewolf, notes | nothing |
| 1 | curse / moon / werewolf | **M1** (W): "I heard about this problem. It is, indeed, very strange that only the people who live inside the town cannot be healed by purple nightshade blossoms. But I have a theory: I have done some research on ley lines. ..." / "You could call them ancient, straight 'paths' in the landscape which have spiritual and arcane significance. This means, on a ley line spells could be enhanced or weakened, potions or artefacts might work differently than expected. ..." / "One of those ley lines is crossing the town of Edron and I heavily suppose that this is the reason why the purple nightshade doesn't suffice to cure the curse. You have to find a way to potentiate the purple nightshade's efficacy. ..." / "I once did some research on the question 'How to increase the potency of herbal substances'. If you find my old notes they might help you." |
| 2 | curse / moon / werewolf; notes without all four | M1 part 4 |
| 2, all four notes | notes | **M2** (W): "You discovered my notes! Well done! If you find the recommended ingredients you can brew a potion that might cure the ley line enhanced form of the curse. ..." / "But as basic ingredient you need a special kind of nightshade. Not the purple but the crimson one. It is even rarer than the purple nightshade but Maeryn sent me one sample from Grimvale. Here, take it and put it to good use. ..." / "In addition, take this ancient inscription. It is a map of some of the known Tibian ley lines. Perhaps it can be of use for you." |
| 3 | curse / moon / werewolf | C "enhanced / potion": "Just have a look at my notes. The required components are listed there." |
| 4-6, 9-12 | curse / moon / werewolf | C: "Well done! I hope this will assuage the impact of the curse on Edron and Cormaya." |
| 7 | curse / moon / werewolf | **M3** (W): "This is a very interesting discovery! Somehow, the lycanthropes created tainted statues at the terminal points of the three ley lines intersecting underneath Cormaya. But the most powerful point of a ley line is its point of origin. ..." / "Thus I assume that there is a second statue at the source of each ley line. Those statues cause the evil that is tainting Cormaya's ground water. You have to travel along the three ley lines to find the source of each one. ..." / "Use the map I gave you earlier. It shows the point of origin of each listed ley line. If you reach those points I'm sure you will discover statues there, similar to those in the temple underneath Cormaya. ..." / "As it is a curse related to the moon, you will need a sun artefact to reverse it. A holy symbol of Suon should serve this purpose. Here, take mine for this mission." |
| 8 | curse / moon / werewolf | M3 part 3 |

2026-10-15 (A4): stage 0 "curse"/"moon"/"werewolf" -> "We scholars call it the were-sickness ..." (TibiaWiki BR's
Milos); stage 2 with all four notes, "curse"/"moon"/"werewolf" -> M2 too; stage 3 -> TibiaWiki BR's brewing line ("Now
you can brew a potion ...", two parts); "notes" answers only on stage 2; "ingredients" (N3) -> "Just have a look at my
notes. ...". The lines' highlights: part A2's rule (`curse_spreads.lua` lists ours).

Plain topics, any stage (C, `deploy/n3/curse_spreads.json`): "dust"/"powder": "If you have some gold or silver
nuggets, grind them into dust. We have a gem grinder here in the Academy which you can use." - "gold"/"silver":
"The metal has to be in an unprocessed state. Coins or jewellery won't do it. The best bet is to go to a mine and dig
up some of the required metal. ..." / "Deep underneath the Venorean swamps are tunnels where you might find what you
are searching for. But beware of the Corym there and be sure to take a pick with you!" - "brew": "You have to distil
the crimson nightshade first. You can use the alchemical devices in Sinclair's laboratory, here in the Academy. Then
you have to add the silver and gold powder, in this order! At last you add the Shadow Bite Berries." - "crimson":
"This is a very rare subspecies of the purple nightshade. It grows exclusively on the small island Grimvale, and even
there it is anything but common. In fact, it is so rare, it didn't even have a scientific name as of yet. ..." / "So,
with becoming modesty, I called it 'solanum coccinea'." - "ley": "Most Tibian cultures have some knowledge about
those straight lines that run across the landscape, connecting both, natural and sacred sites. Some also call them
'fairy paths' or 'spirit lines'. ..." / "As far as I know, in Zao they are called 'dragon lines'. Markers connecting
the ley lines can be mounds, cairns, standing stones, stone circles, ponds, wells, shrines, temples or cross-roads." -
"enhanced"/"potion": "Just have a look at my notes. The required components are listed there." - "yalahar": "I am
still waiting for a good book about Yalahar. Preferably with some drawings. That would be so interesting." -
"yalahari": "I have read some reports about the Yalahari and they sound extremely interesting. Sadly, information
about the Yalahari is rather rare due to the fact that they are so elusive." - "zathroth": "Zathroth is represents the
quest for knowledge in order to gain power. He stands for those who seek to gain knowledge regardless of its cost, and
for progress for the sake of progress alone." (CipSoft's "is represents" kept). "curse" and "notes" must NOT be N3
keywords (keywords are matched before the callback).

### Yoem (`npc/yoem.lua`: a CALLBACK_MESSAGE_DEFAULT; shop and greeting unchanged)

| Stage | Words | Answer (W) |
|---|---|---|
| 0-3 | curse | nothing |
| 4 | curse | **Y1**: "Yes, the Curse of the Full Moon has reached Cormaya, too. More and more people are affected but something is really strange: Some of them weren't bitten by were-beasts. So far we thought this is the only way to be infected. ..." / "But now it's obvious that there has to be another way. If you ask me: I guess it's the ground water. Someone has to enter the caverns underneath Cormaya and investigate. ..." / "In the east of the island there are tunnels where we often spot were-beasts at night. Perhaps you should start there." |
| 5 | curse | Y1 part 3 |
| 6, 7, 8 | curse | **Y2**: "So I was right, it is the ground water! Please try to reverse this contamination. Unfortunately, I don't know anything about magic or arcane matters. But you could ask somebody at the Magic Academy of Edron." (6 -> 7) |
| 9-12 | curse | **Y3**: "You succeeded! Thank you very much for your help, my friend. Please return to Edron and tell Daniel Steelsoul about it, he will be interested in this outcome, too." (9 -> 10) |

No other NPC changes; no new NPC; no spawn change.

2026-10-15 (A4): Yoem hears "lycanthropy" / "were" / "curse" (CipSoft) and on stages 0-3 says CipSoft's "I guess,
Daniel Steelsoul in Edron has a graver problem. Please visit him first."; his plain topics (N3) and CipSoft's
"furniture" line. Changed NPCs besides: Maeryn ("spread": her question before the mission, her pointer once it runs;
her callback answers only in a talk), Sinclair and Puffels (their lines of the mission, N3; Puffels' "job",
"disturbing", "king", "tibianus" one keyword each). Still no new NPC, no spawn change.

## Storages (free range 45163-45179)

| Key | Number | Meaning |
|---|---|---|
| `Storage.Quest.U10_80.GrimvaleQuest.Started` | 45163 | 1 = the "Grimvale Quest" shows in the Quest Log (set by either mission's start; D-CS4) |
| `GrimvaleQuest.CurseSpreads.Questline` | 45164 | stage 1-12 |
| `GrimvaleQuest.CurseSpreads.Distillate` | 45165 | 0-3 ingredients in the device |
| `GrimvaleQuest.CurseSpreads.Ritual` | 45166 | 1 = Moonshadow riddle solved (the flame lets the player pass) |
| `GrimvaleQuest.CurseSpreads.Totems` | 45167 | bits 1 Krailos, 2 Banuta, 4 Vengoth |
| `GrimvaleQuest.CurseSpreads.Alphas` | 45168 | bits 1 Bloodback, 2 Darkfang, 4 Sharpclaw, 8 Shadowpelt, 16 Black Vixen |

45169-45179 stay free (10 left for Paradise Lost). Proof (2026-10-04): `Select-String '\b451(6[3-9]|7\d)\b'` over
every .lua/.xml/.json/.php under `server\` and `deploy\server-overrides\`: 0 hits; `tools/storage-check.php` with
`DUMP_PATHS=1`: 45150-45162 and 45180-45183 defined, nothing between; the DB holds no key 45150-45200; the map
has no unique id 45163-45179. Bits are read with arithmetic (`math.floor(v / bit) % 2`), no bit library.
No character has An Ancient Feud progress (DB), so moving the Quest Log start key needs no migration.

## Items and creatures (ids in our data)

| Id | Name (weight) | Use |
|---|---|---|
| 27372 / 27371 / 27443 | piece of parchment: gold / silver / shadow bite (2 oz; look texts already in items.xml) | notes |
| 27370 | hastily scribbled note (2 oz) | note; used: the text dialog with TibiaWiki's book text ("How to increase the potency of herbal substances - basic thoughts and notes" ... "[Underneath the last article, you spot two hastily drawn symbols: a crescent moon and a circle with a dot in its centre. "In powder form!" is scribbled underneath the symbols. Besides those two symbols you can read the word "Shadow Bite".]", full text on the TibiaWiki book page) |
| 27465 | crimson nightshade blossoms (1 oz) | Milos; first ingredient |
| 27464 | stone tablet with ley lines (40 oz) | Milos; no use known |
| 27488 / 27489 | gold nugget / silver nugget (map objects) | picked |
| 27444 / 27445 | gold nuggets / silver nuggets (20 oz) | ground |
| 27446 / 27447 | gold dust (20 oz) / silver dust (17 oz) | ingredients |
| 27459 / 27460 | shadow bite plant / shadow bite berries (1.2 oz) | ingredient |
| 27461 | nightshade distillate (3 oz) | to Daniel |
| 21573 | wooden grinder | created 33259,31826,5 |
| 8993 | weird machine (north device, 33268,31830,2) | alchemy |
| 2469 | box | created 33270,31849,8, unique id 45170 (immovable) |
| 9125/9126, 463, 429 | lever, white stone tile, stone tile | riddle |
| 1959 | mystic flame | gate 33399,32025,9 |
| 27329, 27330-27338 | dark stone piles, were statues | basin (look only) |
| 27323 | dark stone totem (27324 = its other id) | created at the three ends |
| 27499 | golden symbol of Suon (20 oz) | Milos; on the totems |
| 25047 / 25048 | death portal | gated |
| 27565 | foxtail amulet: neck, armor 2, physical +5%, 5 oz, level 100 (matches TibiaWiki) | reward |

2026-10-15 (A4): the box is created at 33269,31844,8; the Krailos totem at 33675,31627,7; 27459, the Earth Elemental
cave's shadow bite plant, at 33156,31715,9; 27464 (the tablet) is used beside a totem; 27499 is used beside one (no
target).
| achievement 437 | Over the Moon (grade 2, 5 points; `register_achievements.lua`) | reward |

Leaders (all `monster/quests/the_curse_spreads/`, reward bosses, archfoe, slab-only, 20 h): Bloodback race 1560,
5,200 hp, 4,000 exp; Darkfang 1558, 4,800, 4,000; Sharpclaw 1562, 3,300, 3,000; Shadowpelt 1561, 6,000, 4,600;
Black Vixen 1559, 3,200, 3,200 (race ids = TibiaWiki). Black Bert sells 27370-27372, 27443, 27444 (10,000), 27445
(7,000), 27461 (15,000), 27464, 27465, 27499 (real Tibia does too): the quest accepts bought items.

## Quest Log (`lib/core/quests/catalog/054_grimvale_quest.lua`)

`startStorageId = GrimvaleQuest.Started`, `startStorageValue = 1`; missions 1 and 2 unchanged; new `[3]`
"The Curse Spreads", `storageId = CurseSpreads.Questline`, `missionId = 54003`, `startValue = 1`, `endValue = 12`,
`description = CurseSpreads.questLog(player)`. Our words (D-CS17; "/" = new paragraph, as AF's D-AF9):

| Stage | Text |
|---|---|
| 1 | Daniel Steelsoul told you that the Curse of the Full Moon has reached Edron. Purple nightshade heals the people outside the town, but not those in it. / Ask the mages of the Magic Academy of Edron for help. Milos, high up in the north-west tower, studies such things. |
| 2 | Milos thinks that a ley line under the town weakens the nightshade. His old notes tell how to make herbs stronger. They lie in bookcases of the central tower, three and four floors up, and in a box in the cellar of the south tower. / Parchment (gold): yes/no; Parchment (silver): yes/no; Parchment (shadow bite): yes/no; Hastily scribbled note: yes/no / (all four:) Bring them to Milos. |
| 3 | Brew a cure with the alchemical devices in Sinclair's laboratory in the central tower: first the crimson nightshade blossoms, then silver dust, then gold dust and at last shadow bite berries. / Mine gold and silver nuggets in the Corym mines under the Venore swamps and grind them into dust at the wooden grinder two floors below Milos. Shadow bite grows in the lycanthrope cave under Edron. / Ingredients added: n of 4 / Bring the nightshade distillate to Daniel Steelsoul. |
| 4 | Daniel Steelsoul has the cure for Edron. But the curse has reached Cormaya too. / Talk to Yoem in Cormaya. |
| 5 | Yoem thinks that the ground water spreads the curse. Investigate the tunnels in the east of Cormaya. / A mystic flame deep down lets only those pass who solved the riddle of the Moonshadow Temple, under Grimvale. / Moonshadow Temple: solved / not yet |
| 6 | The clean water turns bad where it flows into the basin in the Last Sanctum. / Tell Yoem. |
| 7 | Yoem knows nothing about magic. Ask Milos at the Magic Academy of Edron. |
| 8 | Tainted statues at the start of three ley lines spoil Cormaya's water. Use the golden symbol of Suon on each of them: / Krailos (north-east of the village): done / not yet; Banuta (the southernmost building): ...; Vengoth (west of the castle gate): ... / (all three:) Look at the water in the Last Sanctum again. |
| 9 | The water in the Last Sanctum stays clean now. / Tell Yoem. |
| 10 | Cormaya's water is clean again. / Tell Daniel Steelsoul in Edron. |
| 11 | Kill the alpha leader of each kind of were-beast. Their portals are in the caves under Edron and in the Last Sanctum. Each one is fought alone, once every 20 hours. / Bloodback (wereboars): yes/no; Darkfang (werewolves); Sharpclaw (werebadgers); Shadowpelt (werebears); Black Vixen (werefoxes) / (all five:) Tell Daniel Steelsoul. |
| 12 | Edron and Cormaya are safer now. Daniel Steelsoul gave you a foxtail amulet. / The death portals link the Last Sanctum with the lycanthrope cave under Edron. |

Flags and bits are no quest keys: after changing them call `CurseSpreads.refresh(player)` (sets the stage again:
the tracker updates without "questlog updated", as `AncientFeud.refresh`).

2026-10-15 (A4): `CurseSpreads.refresh(player, before)` sends "Your questlog has been updated." when the mission's text
changed from `before` (`CurseSpreads.logNow` before the change; part A3's rule), none for the same text; stage 3's
text also lists the four ingredients (no / yes / added) instead of "Ingredients added: n of 4".

## Rewards

Foxtail Amulet 27565 (dropped at the feet when the player cannot carry it: `Player:addItem`), achievement Over the
Moon (D-CS3), the death portals (stage 12), the Last Sanctum through the riddle (any time). No experience (no source
names any). Milos' items (crimson blossoms, tablet, symbol) are quest tools, not rewards.

## Code

Every file in **both** `server\` and `deploy\server-overrides\` (same relative path; all touched existing files are
identical in both today), one `deploy/PATCHES.md` row per step.

- `data-otservbr-global/lib/quests/curse_spreads.lua` (new, global `CurseSpreads`): `STORAGE`, `STAGE` (1 MILOS,
  2 NOTES, 3 BREW, 4 YOEM, 5 SANCTUM, 6 TAINTED, 7 ASK_MILOS, 8 TOTEMS, 9 CLEANSED, 10 REPORT, 11 ALPHAS, 12 DONE),
  `ITEM`, `POS` (all coordinates above), `MSG` (every message above), `LINES` (the NPC tables above, so NPC files
  and tests share one copy), `stage/setStage` (setStage also sets `Started` 1), `hasBit/addBit`, `refresh`,
  `onBookcase(player, floorZ)`, `onNoteBox`, `readNote`, `onMine(player, target, toPosition)`, `onGrind`,
  `onPluck`, `onAlchemy(player, item, target, toPosition)`, `onLever(player, lever)` (+ `whiteRow`, `isV`,
  `resetGrid`), `onFlame(player, fromPosition)`, `onPortal(player, portalPos, fromPosition)`, `onBasin(player)`,
  `onTotem(player, target, toPosition)`, `onAlphaKill(monsterType, player)`, `questLog(player)`.
- `lib/quests/quest.lua`: `dofile(DATA_DIRECTORY .. "/lib/quests/curse_spreads.lua")` after ancient_feud.lua.
- `lib/quests/ancient_feud.lua`: `AF.setStage` also sets `GrimvaleQuest.Started` to 1 when stage >= 1.
- `lib/core/storages.lua`: `Started = 45163` and `CurseSpreads = { Questline = 45164, Distillate = 45165,
  Ritual = 45166, Totems = 45167, Alphas = 45168 }` inside `GrimvaleQuest`, comment "45169-45179 stay free".
- `lib/core/quests/catalog/054_grimvale_quest.lua`: start key and mission 3 (above).
- `npc/daniel_steelsoul.lua`, `npc/milos.lua`, `npc/yoem.lua`: the dialogue above (Daniel's new branches go before
  `MsgContains(message, "mission")`, with "yes"/"no" on topic 40 checked before the generic "yes" block).
- `deploy/n3/curse_spreads.json` -> `tools/npc-audit/n3-apply.php`: Milos' plain topics (writes both copies and
  `deploy/tests/n3_curse_spreads.lua`).
- `scripts/quests/grimvale/curse_spreads_items.lua` (new, Actions only, safe for `t.capture`): bookcases (53
  positions: z3 -> gold; z4 -> silver then shadow bite), the box (position), 27370 (read), 27444/27445 (grinder
  target 21573), 27459 (plant), 27465/27447/27446/27460 (device target at 33268,31830,2), 27499 (totem targets),
  the five levers (positions).
- 2026-10-15 (A4): `onTotem` became `onSymbol(player)` (the player's square), with `onTablet(player)` (a new Action on
  27464), `onMaeryn` (`npc/maeryn.lua`), `logNow`; Yoem's, Sinclair's and Puffels' plain topics in
  `deploy/n3/curse_spreads.json`.
- `scripts/quests/grimvale/curse_spreads_places.lua` (new): the basin Zone (`afterEnter` -> `onBasin`), MoveEvents
  `stepin` on 33399,32025,9 and 33064,31977,9 / 33429,32083,9, and a startup GlobalEvent: create the grinder, the
  box (`setAttribute(ITEM_ATTRIBUTE_UNIQUEID, 45170)`; Canary refuses to move an item with a unique id, game.cpp
  2124) and the three totems when missing (a warning when a tile is missing); set the three teleports' destination
  to `Position(0, 0, 0)` (Canary skips a 0,0,0 teleport, so the MoveEvent decides; the engine runs the teleport
  BEFORE onStepIn, tile.cpp, which is why the destination must go).
- `scripts/lib/register_actions.lua`: first line of `onUsePick`: `if CurseSpreads and CurseSpreads.onMine(player,
  target, toPosition) then return true end`.
- `data/scripts/systems/reward_chest.lua`: after AF's line, `if CurseSpreads then pcall(CurseSpreads.onAlphaKill,
  monsterType, player) end` (the same participants that get loot and the Hall of Fame; `player` may be an offline
  player: storages set before the loop's `player:save()` persist).
- Tests in `deploy/tests/` (below); `af_lib.lua` `AFT.KEYS` gets `GrimvaleQuest.Started`.

Why not the Moon Hunts rule for the leaders: a party member waiting outside the room shares experience and would
count without fighting; the reward participants (the boss's target list) are the ones who fought, and the slab lets
one player in.

## Tests (Bot Tester 1; modelled on af_lib, af5_kills, af11_boss_kill, gv1_minis_timer)

The bot never stands in a hunting area: Daniel, Milos (academy) and Yoem (Cormaya village) are safe, talk with
`n3_lib`; quest objects among monsters (plants, nuggets, riddle, totems) are used by calling the captured handlers
(`AFT.handlers` / `t.capture` on `curse_spreads_items.lua`) with the real map items (`Tile(pos):getItemById`) while
the bot stays home; the flame, the basin and the portals are one-tick visits (`AFT.visit`: teleport to the square in
front, `bot:move(dir)` onto the flame/portal (a teleport onto it is a "recursive teleport"), check, home). Record and
restore storages, items (`AFT.snapshot`), experience, skill tries, kv (`weapon-proficiency.*`, boss cooldowns,
quest tracker via `AFT.forgetTracker`), achievement (`hasAchievement`/`removeAchievement`).

| Test | Covers |
|---|---|
| `cs_lib.lua` | KEYS (45163-45168), ITEMS (all ids above), reset/snapshot/restore, `capture` helpers (reuses af_lib) |
| `cs1_start` | Daniel: DQ, "no", DQ, "yes" -> DY, stage 1, `Started` 1, Quest Log mission 3; "moon"/"were" synonyms; DY part 3 on stage 1; Milos/Yoem silent on stage 0; "lion" unchanged; `n3_curse_spreads` for Milos' plain topics |
| `cs2_notes` | Milos M1 -> stage 2; bookcase handlers z3/z4 (one of each floor + an unrelated bookcase elsewhere does nothing), second use gives nothing, nothing on stage 1; the box exists, is immovable, gives the note; the note's text dialog; "notes" with three -> M1 part 4; with four -> M2, +27465, +27464, stage 3 |
| `cs3_brew` | `onUsePick` with the real nuggets (gold, silver, refused with nuggets held / stage 0 / decoy); grinding (academy grinder created at startup, and 33689,32189,7); plant; device: wrong order message, the four messages, `Distillate` 1-2-3-0, 27461; Daniel "potion" without/with the distillate (DP, -27461, stage 4) |
| `cs4_cormaya` | Yoem Y1 -> 5; riddle: pulls moving tiles (wrap), V by pulls, the click, the light, reset to the top row, `Ritual` 1; the flame refused (pushed back, message) / passed (33407,32020,9, message), the way back always; basin on stage 5 -> 6 (message), Yoem Y2 -> 7, Milos M3 -> 8 + symbol; the three totems (message, bits, second use nothing, wrong stage nothing); basin -> 9; Yoem Y3 -> 10 |
| `cs5_alphas` | Daniel DA -> 11; `onAlphaKill` called as the reward chest does: nothing below stage 11, each bit, a non-leader boss nothing, an offline player object; Quest Log; DA part 2 with four; DR with five: amulet, achievement, stage 12; DT; death portals refused before 12 (pushed back, message) and working at 12 both ways |
| `cs6_alpha_kill` | one real kill end to end (as af11): Sharpclaw through its slab 33128,31972 -> north, `addTarget`, one hit, the bot stays until the death task ran (t.after(100)), bit 4 set; then restore experience, bosstiary storage 61305000+1562 (first kill crosses no step), boss cooldown kv, empty the reward, Hall of Fame and boss points unchanged |
| `cs7_startup` | right after a restart: grinder, box (unique id 45170), three totems exist; the flame and both portals have destination 0,0,0; the five MonsterTypes exist |
| `cs8_full` | the whole quest in one run (optional if time is short) |

2026-10-15 (playtest chat A, A4): `cs8_full` written (the whole mission from Maeryn to the reward; the stage, the Quest
Log's text and "Your questlog has been updated." once at every step); `cs1_start` (Maeryn, Milos', Yoem's new answers,
the message after Daniel's "yes"), `cs2_notes` (the questlog message for each note, "curse" with four, the brewing
line, "ingredients"), `cs3_brew` (CipSoft's silver lines, the messages by stage, all four plants), `cs4_cormaya` (the
symbol as the real client uses it, the tablet), `cs5_alphas` (an offline player has id 0) and `cs7_startup` (the plant,
the box's and the Krailos totem's squares) changed with the fixes.

Also re-run: `af1_start`, `af7_end`, `af8_full` (AF.setStage and the Quest Log start key changed),
`af11_boss_kill` and `gv1_minis_timer` (reward chest / slabs), `n3_ancient_feud`, `npc-regression.ps1 -Only n3`.

## Decisions made for the owner

Each one: *decided for the owner (delegated 2026-10-04), to confirm.*

- **D-CS1** The whole mission is built (Edron, Cormaya, leaders), not only the leaders: CipSoft's Daniel asks for the
  leaders after Cormaya.
- **D-CS2** A leader counts for every reward participant (the players who get loot from that kill) who is on the
  leaders step; kills before Daniel's request do not count (each leader can be fought again after 20 hours).
- **D-CS3** Over the Moon is given with the Foxtail Amulet. TibiaWiki says it needs The Curse of the Full Moon too,
  but that mission is not tracked on our server, and the achievement's own text names only Edron and Cormaya.
- **D-CS4** A new key `GrimvaleQuest.Started` starts the "Grimvale Quest" in the Quest Log for either mission (the
  catalog had An Ancient Feud's stage as its start, so a player on The Curse Spreads alone would see nothing).
- **D-CS5** The Last Sanctum's mystic flame (33399,32025,9) lets only players who solved the Moonshadow riddle pass,
  as in real Tibia. This closes the Last Sanctum (Shadowpelt, Black Vixen, the basin) to everyone else, which it is
  not today. The refusal line is ours.
- **D-CS6** The two death portals work only after the quest (real Tibia); the refusal reuses the datapack's
  Forgotten Knowledge portal line "You don't have the permission to use this portal."
- **D-CS7** Missing map objects are created at startup (no .otbm edit): wooden grinder 33259,31826,5; box
  33270,31849,8 (unique id 45170); dark stone totems 27323 at Krailos 33680,31630,7 (TibiaWiki spoiler; the "Ley
  Line" page says 33674,31626), Banuta 32809,32583,7, Vengoth 32949,31489,6.
  - 2026-10-15 (playtest chat A, A4; the truth sheet `deploy/quests/truth/grimvale-quest.md`): the box stands on
    CipSoft's square 33269,31844,8 (TibiaWiki BR's "4 nota.png" matched to the room), the Krailos totem on
    33675,31627,7 (TibiaMaps' marker of the live game; the spoiler's square is "around"), and the shadow bite plant of
    the Edron Earth Elemental cave, missing from our map, is created at 33156,31715,9 (the owner's playtest of
    2026-10-14; TibiaWiki "Shadow Bite Plant", TibiaWiki BR's screenshot). Each square checked with `tools/mapaudit`.
- **D-CS8** Notes are found only while Milos asks for them (stage 2), each only when the player holds none of it:
  any bookcase of the central tower's z3 gives the gold parchment; any bookcase of z4 the silver one, then the shadow
  bite one; the box the hastily scribbled note. Milos checks the four and keeps none.
  - 2026-10-14, the owner (playtest chat A's decision on the notes): confirmed, the player keeps the notes.
    2026-10-15 (A4): with all four Milos also answers "curse" / "moon" / "werewolf" with the ingredients (TibiaWiki
    BR's word; it repeated "find my notes"), as he does "notes".
- **D-CS9** Nuggets and berries only on stages 1-3 and only when the player holds none of that kind (no farming);
  grinding works any time on any wooden grinder; the device is the north weird machine 33268,31830,2 (TibiaWiki "the
  one in the north", the screenshots), strict order, the distillate can be brewed again.
- **D-CS10** Daniel accepts any nightshade distillate on stages 1-3, also a bought one (Black Bert sells it in real
  Tibia).
- **D-CS11** Riddle: a lever moves its column's white tile one row south, from the bottom row back to the top; any
  lever pulled while the V stands (TibiaWiki's picture: rows 1,2,3,2,1) clicks, lights the tiles, puts them back on
  the top row and sets the ritual for the player who pulled; at any stage, also before the quest.
- **D-CS12** Between steps the NPCs repeat one part of the step's line (tables above).
  - 2026-10-15 (A4): where CipSoft or TibiaWiki BR record an answer, it replaces the repeat: Milos before the mission
    (BR's "We scholars call it the were-sickness ...") and while brewing (BR's two parts), Yoem before Daniel sends
    the player (CipSoft's "... Please visit him first.").
- **D-CS13** Keywords: Daniel "curse"/"moon"/"were" at every step (CipSoft lists all three at the start and the
  end), "potion" only with a distillate on stages 1-3; Milos "curse"/"moon"/"werewolf" (CipSoft) and "notes"; Yoem
  "curse".
  - 2026-10-15 (A4): Yoem "lycanthropy" / "were" / "curse" (CipSoft's three); Maeryn "spread" (CipSoft; TibiaWiki BR
    starts the mission with her): her question before the mission, her short pointer once it runs (which comes when
    is not recorded: ours), and her "yes" starts nothing (Daniel's question does, as on TibiaWiki EN); Milos
    "ingredients" (N3, TibiaWiki BR).
- **D-CS14** Daniel's second "yes" message ends "effect. ..." (TibiaWiki) instead of CipSoft's "effect....".
- **D-CS15** Each basin message once (it moves the stage); each totem once per player; the symbol stays.
  - 2026-10-15 (A4): the symbol counts where the player stands (it has no "use with" in the client, so no target ever
    came: the totems could not be cleansed), 2 squares or fewer from a totem on its floor (ours), the holy effect on
    the player (TibiaWiki BR); the stone tablet says "This location is the source of a ley line." within 4 squares of
    a totem (TibiaWiki BR's screenshots; the range ours) and is refused elsewhere.
- **D-CS16** Milos' CipSoft topics that the server lacks (dust, gold/silver, brew, crimson, ley, enhanced/potion,
  yalahar, yalahari, zathroth) are added through N3, available at any stage.
  - 2026-10-15 (A4): also "ingredients" on "enhanced"/"potion" (TibiaWiki BR), Yoem's plain topics, and Sinclair's
    and Puffels' lines of the mission (CipSoft), in the same spec; Yoem's own "furniture" says CipSoft's line.
- **D-CS17** Quest Log texts are ours (CipSoft's are not known).
  - 2026-10-15 (A4): the brewing step's text also lists the four ingredients (no / yes / added), and "Your questlog has
    been updated." comes whenever the mission's text changes (the notes, the ingredients, the ritual, the totems, the
    leaders), not only with a stage: real Tibia sends it when the pick finds the gold (TibiaWiki BR's screenshot).
- **D-CS18** No requirement is checked by script: TibiaWiki's (Blood Brothers to mission 3 for Vengoth, Hidden
  Threats for the Corym mines) are enforced by the map and those quests already.

## Lines written by us (to confirm)

| Where | Line |
|---|---|
| The box near Puffels | "You have found a hastily scribbled note." (modelled on the parchment's "You have found a piece of parchment.") |
| Pick on a gold / silver nugget | "You mine some gold nuggets." / "You mine some silver nuggets." |
| Nuggets on the grinder | "You grind the gold nuggets into fine gold dust." / "You grind the silver nuggets into fine silver dust." |
| Device, wrong ingredient | "That is not the next ingredient." |
| The flame without the ritual | "The flame does not let you pass." |
| Quest Log, stages 1-12 | the table above |

No NPC line is ours: every between-step answer is a part of a CipSoft or TibiaWiki line.

2026-10-15 (playtest chat A, A4; the truth sheet `deploy/quests/truth/grimvale-quest.md`): the silver lines are
CipSoft's now, read from TibiaWiki BR's screenshots ("You quarry some silver nuggets.", "You grind the silver nuggets
into fine, shimmering dust."), and the gold ones ours by analogy ("You quarry some gold nuggets.", "You grind the gold
nuggets into fine, shimmering dust."); the box's line stays ours ("a" kept: CipSoft's screenshot reads "You have found
hastily scribbled note.", and typos are not copied, D-CS14's way). New of ours: the brewing step's ingredient lines,
the symbol's and the tablet's ranges.

## Findings (for the tracker)

1. **The Curse of the Full Moon is not tracked** (Maeryn's nightshade delivery, the 50 were-creature kills, Feroxa's
   lair access): no storage exists, Maeryn's "nightshade" only talks. N4 row; it also decides D-CS3 later.
2. **Open today, closed by this design**: the Last Sanctum flame and both death portals let everyone through (map
   teleports).
3. **Foxtail Amulet** had no source in the game; **Over the Moon** was never given.
4. **Map gaps** (fixed from Lua): the academy's wooden grinder, the box near Puffels, the three dark stone totems;
   the Earth Elemental cave's shadow bite plant is missing too (not needed: three plants in the lycanthrope cave).
5. Daniel's TibiaWiki-only topics (news, god, how are you, leader, governor, guards, ancient, cyclops, allies,
   armor, academy) are not in CipSoft's file and were left out by N3 (optional N3 follow-up).
6. Milos lacks "research notes" (TibiaWiki; Shadows of Yalahar): not checked whether that quest needs it.
7. Unknown in every source: what the stone tablet with ley lines does when used, and what the decoy nuggets in front
   of the Corym Ratter say.

## Build plan (one game chat, about 6-7 hours)

Before any restart: check `ListAgents` and tell the other chats (tests and soaks break); ask the owner to pause his
side-project canary.exe before load tests (none planned here). Record Bot Tester 1 first (DB values above).

1. **Storages and Quest Log (20 min)**: storages.lua (both copies), catalog (start key, mission 3),
   `AF.setStage` sets `Started`; `tools\php\php.exe tools\storage-check.php "server\data-otservbr-global\lib\core\storages.lua;server\data\libs\core\global_storage.lua" server\data-otservbr-global server\data` -> 0 missing.
2. **Lib (75 min)**: `lib/quests/curse_spreads.lua` with ids, positions, messages, NPC line tables, helpers, all
   `on*` functions and `questLog`; dofile in `quest.lua`.
3. **NPCs (60 min)**: Daniel's branches, Milos' and Yoem's callbacks; `deploy/n3/curse_spreads.json` + n3-apply
   (Milos' plain topics; `--dry-run` first); update the N4 note in `deploy/n3/ancient_feud.json` and re-apply.
4. **Items and places (60 min)**: `curse_spreads_items.lua`, `curse_spreads_places.lua` (zone, three MoveEvents,
   startup objects and teleport destinations), the `onUsePick` hook, the reward-chest line.
5. **Restart and startup check (15 min)**: 0 warnings/errors in the log; `cs7_startup`.
6. **Tests (120 min)**: `cs1`-`cs6` (+ `cs8_full` if time), then `af1_start`, `af7_end`, `af8_full`,
   `af11_boss_kill`, `gv1_minis_timer`, `n3_ancient_feud`, `n3_curse_spreads`, `npc-regression.ps1 -Only n3`.
   Bot Tester 1 back to its recorded state (DB check).
7. **Checks (20 min)**: storage-check 0; `tools/npc-shops.php` 0 (Yoem's shop untouched); mapaudit Lua refs (the
   Banuta totem square and the flame/portal squares report as blocked/teleport by design: note them against the
   baseline); clean restart once more.
8. **Paperwork (20 min)**: `deploy/PATCHES.md` rows (storages + Quest Log; lib + NPCs; items, places, hooks;
   tests); the tracker: "Findings (Lion Sanctum chat)" (1) done, "N4 Missing NPCs" updated, findings 1 and 4-7
   above as new rows; the D-CS list and the six lines of ours to the owner for confirmation; one commit per step
   (stage only your own files).
