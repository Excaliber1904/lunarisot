# Roshamuul Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: PARTIAL -> PARTIAL (P0-G: the cistern's stairs, the Lower Roshamuul tasks, Eruaran; P0-G2: the Upper Roshamuul missions, Morax's dream, the Quest Log and The First Mate, D-RS1) |
| Tier, batch | P0 / P0-G (Roshamuul repair), then P0-G2 (Upper Roshamuul) |
| Chat, date | quest lane 1, 2026-10-07 (P0-G); quest lane 1, 2026-10-08 (P0-G2) |
| Static check | `tools/quest-audit`: see the commits' lines |
| Walkthrough tests | `deploy/tests/rs1_cistern_stairs.lua` (the cistern), `rs2_giant_traverse.lua` (the mortar, the troughs, the cave ramps), `rs4_walls.lua` (the box, the bones, the horns, the shrines, the excretions, the chambers and the raid, the Sights), `mon010_roshamuul_kills.lua` (the kills Sandomo pays for), `rs3_sandomo.lua` (Sandomo's tallies, book and clusters; Maun's trade words), `q2025_sandomo_record.lua` (the book adds to the record), `n3_roshamuul_camp.lua` (the camp's CipSoft lines), `rs5_eruaran.lua` (Eruaran's Umbral creation and the Dream Warden addons), `n3_roshamuul_eruaran.lua` (his CipSoft lines); P0-G2: `rs6_morax.lua` (Morax's Not Afraid of the Dark and Ancient Dreams), `rs7_mines.lua` (the mines' box, lanterns and nebuliser; the kill count), `n3_roshamuul_upper.lua` (Morax's and the Dream Butterfly's CipSoft lines), `rs8_tea.lua` (A Cup of Tea: the pottery, the brew, the bed, the way out), `rs9_dream.lua` (Morax's dream: the map, the tea, the trade, his lines) (`quest-regression.ps1` row `rs`) |
| Commits | see the register row |

## The Quest in Short

A server-wide world change on the island of Roshamuul (10.30, December 2013), reached by Captain Chelop's ship from
Thais. In real Tibia a new world starts at stage 1 (only Lower Roshamuul open); the players' tasks rebuild the bridge
(stage 2: Guzzlemaw Valley), breach the wall (stage 3: Upper Roshamuul, Gaz'haragoth on the central mountain) and kill
Gaz'haragoth (stage 4: the Upper Roshamuul NPCs, Umbral creation). **LunarisOT: open from day one (owner D-RS2)**: our
map is the stage-4 island (the bridge built, the wall open), and the tasks pay their rewards without opening anything.
Premium; no level gate (200 recommended). Rewards: inquisition gold (100 = one cluster of solace at Sandomo), essences
of dread and of wishful thinking (Upper Roshamuul), achievements, the Dream Warden outfits (own sheet:
`dream-warden-outfits.md`) and Umbral items at Eruaran.

## Missions

The Spoiler groups the tasks; all repeatable, none gated by another.

| # | Task (Spoiler section) | Starts with | Done when | This batch? |
|---|---|---|---|---|
| 1 | Lower: The Giant Traverse, Delivering Mortar | gravel (pick on a stone) + chalk (the "twisted" caves) + water | a bucket full of mortar poured into a trough by Mortis: 100 inquisition gold | yes |
| 2 | Lower: The Giant Traverse, Killing Monsters | killing frazzlemaws and silencers | each: 1 inquisition gold | yes |
| 3 | Lower: The Walls, Blowing Horns | a mouthpiece (camp box, every 24 h) + a crude horn of bone (bone piles) | the horn used on the wall: 100 gold | yes |
| 4 | Lower: The Walls, Desecrating Shrines | a silencer excretion | used on a maw shrine (each shrine 10 min soiled, a guzzlemaw): 10 gold | yes |
| 5 | Lower: The Walls, Luring Silencers | silencer resonating chambers on the Silencer Plateau | each success 50 gold; five successes light five lava holes and bring four silencer waves and 3-5 Sights of Surrender; achievement Luring Silence; again after 25 min | yes |
| 6 | Lower: The Walls, Killing Sights of Surrender | killing them | each 10 gold; 100 = achievement Never Surrender | yes |
| 7 | Upper: Ancient Dreams (Morax; repeatable) | "ancient" at Morax, or simply bringing dreams | three ancient dreams from the mines given to Morax: 1 essence of dread; again 3 hours after | P0-G2 |
| 8 | Upper: A Cup of Tea (Morax; Quest Log "Private Investeagator") | "tea" at Morax, or finding a tea item | the tea brewed and given to Morax in his dream ("parched"): 1 cluster of solace; from then on his dream trades essences for clusters | P0-G2 |
| 9 | Upper: Not Afraid of the Dark (Morax; repeatable) | "terrors" at Morax | 100 terrorsleeps killed (kills before the task count): 2 essences of dread | P0-G2 |
| 10 | Upper: Waters of Life (Morax) | "waters" at Morax: the pendulum | the three cistern levers pulled, the Shiversleep chamber's three guardians hypnotised, the reward room's essence of wishful thinking taken, Morax told | P0-G2 |
| 11 | Upper: A Retched Beginning (Dream Butterfly; repeatable) | "horrors" at the Dream Butterfly | 100 retching horrors killed: 3 essences of dread (and the achievement Ending the Horror); again 3 hours after | P0-G2 |
| 12 | Upper: Face Your Fears (Dream Butterfly; repeatable) | "fears" at the Dream Butterfly | 500 choking fears killed: 12 essences of dread; again 3 hours after | P0-G2 |
| 13 | Upper: Mend What's Broken (Dream Butterfly; repeatable) | "mend" at the Dream Butterfly | three shimmying butterflies set free at the half-buried faces' mouths with broken dreams, reported, the stony pond's room: 2 essences of wishful thinking; again 2 hours after; 100 butterflies = the achievement Dream Wright | P0-G2 |
| 14 | Upper: Soothing Bad Dreams (Dream Butterfly; repeatable) | "soothe" at the Dream Butterfly: a delicate pan | dream sand from the river, the sneeze blossoms' song, five bad dreams soothed, reported, the tar yard's reward room: 3 essences of dread; again 3 hours after | P0-G2 |
| 15 | The First Mate (11 messages in bottles, a dig spot, Han's papers, achievement Nevermending Story) | fishing a bottle | the skeleton in the first mate's cave | P0-G2 |

## NPCs and Keywords

Lines are copied from the sources by script (`deploy/n3/src/roshamuul/`), never retyped.

| NPC | Position (ours) | Source | This batch |
|---|---|---|---|
| Sandomo | 33506,32553,7 | s2ward `Lower_Roshamuul/Sandomo.txt`; TibiaWiki BR (newer "mortar" and the post-breach "wall") | the whole talk: mission, bridge, mortar, wall, gratitude, repairs, destroying, books, trade, record and the lore topics. No source has his answers to the book's "yes", to "record" or to a cluster trade (its result and refusals): ours, worded as OTServBR's script had them. TibiaWiki: patch 10.31 (2013-12-18) reworded his "book" answer and greeting; s2ward's recording cannot be dated against it and is used |
| Mortis | 33536,32503,5 | s2ward `Lower_Roshamuul/Mortis.txt` | his CipSoft lines (N3; the N3 batch 15 missed s2ward's sub-folders) |
| Maun | camp (33523,32563,7 per TibiaWiki 130.243,127.51) | s2ward `Lower_Roshamuul/Maun.txt`; TibiaWiki "Maun" (the list can be filtered by tools, potions, runes, ammunition; ammunition shows his distance weapons too) | his lines; his list matches CipSoft's trade data (`tools/npc-shops.php`: 0 differences); "trade", "supplies", "ammunition" and "runes" open the list or its part with the transcript's line ("tools" and "potions" have no recorded line: N4) |
| Gederas | camp | s2ward `Lower_Roshamuul/Gederas.txt` | his lines |
| Eruaran | 33618,32372,5 (TibiaWiki: 131.88,126.113,5 = 33624,32369,5) | s2ward `Eruaran.txt` (post-forge, pre-monk: katars added by TibiaWiki "Umbral Creation") | the whole talk: his topics (N3, `deploy/n3/roshamuul_eruaran.json`), the Umbral creation and the Dream Warden addons as CipSoft's lines; ours: the katar in his lists, a step's result (OTServBR's words, what a failure took added), the forge's refusal, no room, the claw before the mask, an addon he has already |
| Morax (awake, sleepwalking) | 33628,32344,6 (CipSoft's client data: 33631,32343,6) | s2ward `Upper_Roshamuul/Morax.txt` (his topics); TibiaWiki's spoiler (the terror task) and TibiaWiki BR (the ancient dreams, the waters, the terror task) | P0-G2: his topics and four tasks (below) |
| Morax (dreaming) | CipSoft: 33670,32217,15; **nothing there on our map** (nor on Crystal Server's): his dream built as a separate map file (owner D-RS3) | s2ward `Upper_Roshamuul/Morax_Dream.txt` (his topics and the essence trade); TibiaWiki BR (the tea: "parched") | P0-G2 |
| Dream Butterfly | 33716,32376,6 (CipSoft: 33715,32378,6) | s2ward `Upper_Roshamuul/Dream_Butterfly.txt`; TibiaWiki's spoiler (the four tasks' transcripts) and TibiaWiki BR (the starts) | P0-G2 |

## Quest Log

Real Tibia lists two entries (TibiaWiki "Quest Log", rev 1114335, 2025-07-26): **"Roshamuul"** and **"Roshamuul (Lower
Roshamuul)"**, both among the questlines that never read "completed". Known from the sources:

- "Roshamuul (Lower Roshamuul)" > "The Walls of Roshamuul" shows the Never Surrender count (TibiaWiki "Never Surrender");
  "Roshamuul (Lower Roshamuul)" > "The First Mate" shows how many bottles were found (TibiaWiki BR: "Para saber quantas
  garrafas já pegou, basta ir no Quest log, em Roshamuul (Lower Roshamuul) e depois The First Mate").
- A Cup of Tea is listed as **"Private Investeagator"** when started at Morax (TibiaWiki BR).
- No source records a single mission text, nor the other missions' names: the names are TibiaWiki's spoiler headings
  (CipSoft's for the two above and the tea), the texts ours (short, present tense, what to do next; owner to confirm).

Ours (P0-G2): catalog modules `060_roshamuul.lua` ("Roshamuul": Morax's and the Dream Butterfly's eight tasks, mission ids
59101-59108) and `061_roshamuul_lower.lua` ("Roshamuul (Lower Roshamuul)": The Giant Traverse, The Walls of Roshamuul,
The First Mate, 59201-59203). Mission texts: the quest library's `questLog` functions (each state's text in one place).

## Upper Roshamuul: the Tasks in Detail (P0-G2)

Sources: TibiaWiki "Roshamuul Quest/Spoiler" (rev 1104388, 2025-06-03: the current revision too), TibiaWiki BR "Roshamuul
Quest" (rev 428136, 2025-07-23), CipSoft's transcripts (s2ward `Upper_Roshamuul/`), the item and creature pages, and the
two wikis' screenshots (2014-2023; the in-game messages read from them). Lines are copied by script from
`deploy/n3/src/roshamuul/`, never retyped.

### Ancient Dreams (Morax)

- **Talk** (BR): "ancient" -> "In the mines... sleep the crude dreams of the ancients ..." / "We need the dreams to rebuild
  the city... will you bring me the ancient dreams...?" -> "yes" -> "Take a dream nebuliser from the box at the mine
  entrance... Use it to detach the ancient dreams from the rock. ..." / "Veil yourself with fog from the lanterns first
  ... Only when veiled are you a little protected against the dreams' evil and can detach them. ..." / "Be careful. They
  crumble easily and are guarded by terror sleeps. Farewell." Handing in: "ancient" (or "dream") -> "You were there...
  the dreams you found, give them to me." -> "give" -> "Ah... they are... small. I will give you this for three of
  them." (three ancient dreams for one essence of dread); fewer than three: "Too small an amount. We require ...more,
  brother." (s2ward). BR: the task can be done without asking Morax first.
- **The mines** (the Roshamuul Mines, stairs 33690,32348,7 -> z8): a box at the entrance gives a dream nebuliser (20049)
  every 3 hours; fog lanterns (20095, 20097; lit 20096, 20098) on the walls veil the user for 10 seconds (BR's pictures:
  the player turns invisible) and replenish after 2.5 minutes; traces of an ancient dream (20051, "It is embedded in
  stone and must be carefully removed.") take the nebuliser only while veiled and regrow in 5 minutes (20128, "It grows
  new crystal spikes at a slow pace."). Outcomes: "You blasted the dream to pieces." (remains of a crude dream), "The
  nebuliser accidentally liberated hostile living energy." (a feversleep or a terrorsleep), "You successfully removed an
  Ancient Dream from the rock." (20047). A nebuliser takes nine dreams; used once more it breaks and leaves a dream sand
  (BR).
- **Repeat:** Morax takes dreams again 3 hours after a hand-in (TibiaWiki, 2021).

### A Cup of Tea (Morax; Quest Log "Private Investeagator")

- **The items** (TibiaWiki: "3 flasks for each"; BR: one of each per character): broken pottery (20186) gives a tea cup
  (20094: 33682,32264,9; 33674,32280,11; 33693,32362,9), a bowl of tea leaves (20190: 33737,32296,6; 33673,32359,6;
  33601,32390,7) or a tea spoon (20189: 33729,32380,7; 33712,32418,7; 33663,32421,7). All nine on our map. A lost item:
  tell Morax its name and the pottery gives it again (BR).
- **The brew:** leaves on the cup -> a filled cup (20210); the filled cup on the Dream Sand River (flowing water 20137:
  50 squares at 33723-33737,32281-32294,6 on our map; some hold stones): "The water reacts with the leaves into a sort of
  tea glue."; the spoon on the cup: "That's quite a strong brew stirred up. The spoon stuck solid." (BR's screenshots).
- **Sleepwalking** (achievement 346, TibiaWiki BR): A Cup of Tea is one of its three tasks (with Ancient Dreams and
  Waters of Life).
- **The dream:** Morax's bed (20091 "bed chamber", 33580,32367,5) takes the player into his dream (TibiaWiki: with an
  essence of dread or of wishful thinking in the backpack; BR: also to hear where the ingredients are); there the
  dreaming Morax greets "Hello, child. I believe you are late for your duties. I'm {parched}." -> "parched" -> "Ah, the
  tea. Very good! You may continue your work. Here, take this item and catalogue it." (1 cluster of solace).
- **Afterwards** his dream trades 3 essences of dread or 2 essences of wishful thinking for a cluster of solace
  (TibiaWiki "Essence of Dread", "Essence of Wishful Thinking"); his lines for it (s2ward `Morax_Dream.txt`): greeting
  "Ah, it's you again. I take it you have something I should see?", "yes" -> "This is capital! Catalogue this, please.
  Anything else I should see?", not enough -> "Ah... well. Not bad. But those are rather small samples, aren't they? ..."
  / "Try to find some more for my experiments. - I meant files! Er, you can keep those to tinker with if you like.",
  "no" -> "Oh, well. Forget I asked. Go file those samples over there, please."

### Not Afraid of the Dark (Morax)

"terrors" -> "Can't... sleep... can't  wake... torment... terror... must be... {killed}..." -> "yes"/"killed" -> "Must...
sleep... Kill... the terror sleep... Yes?" -> "yes" -> "Yes. Good. Go.  I... will try.. to.. chrzzz"; "no" -> "Oh no...
no... must not sleep. <mumble>". Report: "terrors" -> "You have killed... <mumble> terror?" -> "yes" -> "Ah, ah! ... I can
sleep easier again! ...Thank you. Take this." (2 essences of dread). 100 terrorsleeps (feversleeps do not count); kills
before the task count, 100 are taken at the hand-in (BR). Repeatable (BR: "after some time (5 hours?)"; no other source).

### Waters of Life (Morax)

- **Talk** (BR): "waters" -> "The waters of the city <mumble> polluted, cut off. Terror sleeps in the deep cistern. We
  need water... will you help?" -> "yes" -> "Good... Three levers for central flows... pull them. Transform the guardian
  dreams and take the essence they guard ..." / "It's dangerous to go alone...Take this. Use it to entrance... poison
  thorns... shiversleep. <mumble>" (a pendulum, 20141). Report: "waters" -> "guardian" (BR; no recorded answer: ours);
  "He will tell you to keep the essence." (TibiaWiki). Once (BR: the mission cannot be taken again).
- **The cistern:** the pendulum clears poison spines (20191-20197) in the way; three levers by the water wheels:
  33677,32276,8 (on our map), 33676,32281,8 and 33699,32262,8 (TibiaWiki's marks; **not on our map**). A pulled lever:
  "The water wheel powers up again." (TibiaWiki's screenshots); it can be pulled again after about 2 minutes. Only a
  player who pulled all three enters the Shiversleep chamber, one at a time ("$": 33675,32274,11 -> 33693,32266,10).
- **The chamber:** three shiversleeps ambush the player ("Quickly now! Hypnotise the guardians before they throw you
  out."); the pendulum on one: "The shiversleep believes itself to be a butterfly." (it becomes a shimmying butterfly).
  Then the instable vortex on the west side leads to the reward room: a pile of bones with an essence of wishful
  thinking ("You have found essence of wishful thinking."), "<cough> What a foul stench! Best get out quickly." (BR's
  screenshot), and stairs out to 33675,32304,7. Too long in the chamber or the reward room: thrown out to the "safe
  zone" (33673,32279,11).
- **Our map:** the chamber is the pool at 33678-33695,32261-32277,10 (the wikis' 2014 floor map shows it unexplored;
  ours lacks the screenshots' statues and the vortex), the reward room the pipe pocket at 33682,32271-32273,11 (pipes, a
  boiler and water as in BR's screenshot; ours is two squares). The cistern's two stairs no source names lie exactly
  there: 33683,32274,10 at the chamber's west side (the vortex's place) and 33682,32273,11 in the pocket (its stairs out).
  *P0-G2 (2026-10-08), measured: the squares walked from the arrival (248 on the live server, in eight directions) lie
  in 33678-33694,32253-32277,10 (the pool and a part north of it), closed (nothing leads out on foot, no floor change or
  teleport), no spawn and no other stair in it; the reward room is three squares (the bones, the arrival, the stairs
  out).*
- **Built (P0-G2, 2026-10-08;** `lib/quests/roshamuul_waters.lua`, `scripts/quests/roshamuul_quest/actions_waters.lua`,
  `npc/morax.lua`, test `rs10_waters`): Morax's talk as above ("water" too); "yes" gives the pendulum only with room for
  it; "pendulum" while the task runs gives a lost one back (his line "...but you hold it"). Levers 2 and 3 are placed at
  startup on the ruined foundations beside TibiaWiki's marks (33677,32280,8 and 33698,32262,8: the marks' squares are a
  room's floor and a stair's approach); each player pulls each lever once (storage 44421: 1, 2, 4), and a pulled lever
  turns back after 2 minutes. The pendulum cuts a poison spine to its stump (20191->20194, 20192->20195, 20193->20197;
  the stumps let players pass), grown back after 5 minutes. "$" (action id 41206) takes a player with the task and the
  three levers into the chamber, one visit at a time: three shiversleeps at 33688,32268, 33686,32272 and 33690,32274; the
  pendulum on one of the visit's own makes a shimmying butterfly. The ruined stair at 33683,32274,10 becomes the instable
  vortex (20122, action id 41207): with no guardian left, into the reward room; a pile of bones (4285, a quest container
  that does not rot, unique id 41208) gives the essence once ("The pile of bones is empty." after); the stairs out
  (action id 41209) lead to 33675,32304,7 and end the visit. Thrown out to the safe zone after 3 minutes in the chamber
  or 1 minute in the reward room; a login there after the visit (a relog, a restart) goes to the safe zone too.
- **The shimmying butterfly** (TibiaWiki rev 907073; `monster/quests/roshamuul/shimmying_butterfly.lua`, new): 20 health,
  no experience, no loot, no attacks ("Follows its target around but does not harm them."), immune to earth, its two
  sounds; its look is the Dream Butterfly's sprite, frame for frame (outfit 589, matched on the client's own sprites for
  the NPC). The Dream Butterfly curses a player who killed one (Mend What's Broken, later in P0-G2).

### A Retched Beginning and Face Your Fears (Dream Butterfly)

"horrors" -> "You know what they do; so do to them as they did to us - kill, kill, bye, bye!" (100 retching horrors);
"fears" -> "The land gasps for air, there, in dark dreams, screams! Kill the choking fears and let it breathe deeply,
freely!" (500 choking fears). Report: "horrors" -> "You went to kill the horrors, horrors? Let's see, let's see, hee,
hee!" -> "yes"/"kill" -> "Oh, we are thrilled, they are chilled, many killed! You can have their distilled quintessence as
our thanks, many thanks!" (3 essences of dread, the achievement Ending the Horror), too few -> "The balance is still
off, love; we need more horrors stilled, more horrors killed!", "no" -> "Oh, no. Then go, go.", anything else -> "You
mumble so, so, so... yes or no?"; "fears" -> "You killed the fierce fear, I hear?" -> "yes" -> "Ah, ah! The land can
breathe easier. See their essence now restored - take it from us as reward, build a hoard, never grow bored!" (12
essences of dread). Again: "You killed many fierce a fear, my dear. Want to face it again, again?" -> "again" -> "Yes,
the land must breathe again, be easy again! Go now, go kill at will many a fear, my dear!", "no" -> "For shame, for
shame, so lame, so lame. You are to blame!"; resting: "You killed many a fear, dear, many a fear. Rest now, don't be
queasy, be easy." Kills before a task count; 100 or 500 are taken at the hand-in; again 3 hours after (TibiaWiki, 2021).

*Built (P0-G2, 2026-10-08;* `lib/quests/roshamuul_butterfly.lua`, `npc/dream_butterfly.lua`, test `rs11_butterfly_kills`):
"horrors" or "fears" takes the task at once (BR: "Hi - Horrors", "Hi - Fears"); asked again, its question; "kill" or "yes"
hands A Retched Beginning in, "yes" Face Your Fears; "no" gets its answer and anything else its mumbling, and the question
stays open (s2ward's transcript: "no", then "yes" still answers). After a hand-in, "fears" offers the task again once the
3 hours are over: only "again" takes it ("no" ends the offer), and a "yes" after it hands it in at once (as s2ward
recorded). Kills in the Soul Pit count too (the same creature types carry the death event); no source says whether
real Tibia counts them. *2026-10-16 (chat G, L82's sweep B21): contradicted: TibiaWiki's Soulpit says its creatures "do not count towards kill counters or kill statistics". Chat G's finding (6): the quest lanes.* Each retching horror or choking fear counts for
each player who hurt it (the death event, as the terrorsleeps); the Quest Log's "A Retched Beginning" and "Face Your
Fears" (59105, 59106) show the count; Ending the Horror (345) with the first hand-in of A Retched Beginning. "mission" ->
"Oh! You are here to help, help, help?", "help" -> the list of its four tasks (BR).

### Mend What's Broken (Dream Butterfly)

- **Talk:** "mend" -> "The dreams, they are broken. Broken, broken! Will you find them, mend them, set my brethren free,
  free?" -> "free" -> "Broken dreams, hidden in the landscape, everywhere! Half-buried dreamers, not dreaming whole, not
  finishing a dream, not setting us free! ..." / "Make the broken dreams whole at the dreamers' mouths, set free three of
  my kind, kind, kind!" (BR); again: "Ah, my friend, you want to mend broken dreams again, again?" -> "yes" -> "Mend the
  broken dreams, set free three, three, three of us!"; not yet: "Still alone, alone... Broken dreams must mend to set my
  kin free, see? Caught in plants and monster dreams, not everything is as lifeless as it seems!"; three freed: "Some
  brethren free, I thank thee! Nightmares, too, oh phoo, oh phoo. Oh well. Go to the southernmost here pond ..." / "Use it
  to look beyond... take from the chest the essence and be blest!"
- **Broken dreams** (20029): retching horror loot, or the glimmering objects (20099 and 20100 sleepless twine, 20101
  and 20102 the tall cypresses, 20103 ether captor, 20104 rooted evil, 20105 pester maws, 20106 crimson fin, 20107
  cormo dementi, 20108 blister egg plant), each back after 5 minutes: "Nothing happens.", "You found a broken dream.",
  rubbish ("You poke into the thing, but there's only some rubbish inside.", "A twig dropped out of the cypress. It's
  rubbish.", "You shook some leaves off the cypress. They're rubbish.", "You shake out the glowing contents, but it's
  only dew and rubbish.", "You cut open the eggs, but there's only rubbish inside.").
- **The faces' mouths** (TibiaWiki's five; ours: 20032 at 33585,32348,7 and 33653,32400,7, 20044 at 33593,32374,7, 20041
  at 33659,32387,7, 20036 at 33651,32439,7): "The Broken Dream crumbles in your hands.", "Uh-oh. You mended a
  nightmare." (a nightmare), "A dream butterfly emerges and flits, flits, flits away. Hurray!" (a shimmying butterfly);
  after a creature the face rests 3 minutes. At most three per task (10.36).
- **The reward:** the stony pond (20316-20319, 33719-33720,32397-32398,7) leads to a room with a chest (2472 at
  33718,32400,8; its stairs out 33720,32399,8): 2 essences of wishful thinking. Again 2 hours after. 100 butterflies
  (34 tasks) = Dream Wright. A killed shimmying butterfly: the Dream Butterfly curses at the next talk (TibiaWiki).
- *BR's screenshots, read 2026-10-08 (P0-G2): a face used again within its 3 minutes: "The huge face seems tranquil, now.
  Its dreams are whole... for a while."; a plant's rubbish: "You poke into the thing, but there's only some rubbish
  inside."; the pond room's kick-out: "You took too long. You find yourself outside again." (the player beside the
  pond). BR: the task "Hi - Mend - Free", again every 2 hours "Mend" -> "Yes"; the reward room is the floating aqueduct
  on floor 8 below the pond (ours: 30 squares, 33716-33721,32395-32401,8, closed, the stairs its only way out).*
- *Built (P0-G2, 2026-10-08;* `lib/quests/roshamuul_mend.lua`, `scripts/quests/roshamuul_quest/actions_mend.lua`,
  `npc/dream_butterfly.lua`, test `rs12_mend`): the ten glimmering plants (20099-20108, 140 on our map) each turn plain
  for 5 minutes after a use (20099->20118, 20100->20119, 20101->20116, 20102->20117, 20103->20111, 20104->20112,
  20105->20109, 20106->20113, 20107->20114, 20108->20115: paired by the client's pictures; 20104-20106 and 20108 do not
  glimmer, as BR says of the rooted evil); a broken dream used on the mouth of one of the five faces (TibiaWiki's and
  BR's: 33585,32348; 33593,32374; 33659,32387; 33653,32400; 33651,32439; the sixth face of our map, 33680,32363, takes
  none) crumbles, mends a nightmare or frees a shimmying butterfly (counted, at most three a task); "mend" with three
  reports it; the pond (action id 41212, our four pieces only) leads into the room, the chest (unique id 41213) gives
  the essences once a task, the stairs (action id 41214) lead beside the pond (33719,32396,7), and after a minute the
  player is put there too; a login inside after it as well. Dream Wright at the report that brings the 100th butterfly;
  the curse at the greeting after a shimmying butterfly was killed (either kind: the chamber's or a face's).

### Soothing Bad Dreams (Dream Butterfly)

- **Talk:** "soothe" -> "Bad dreams, stirring, stirring! Talking in their sleep, calling up the evils to come, come! ..." /
  "Will you {soothe} them?" (BR; again: "Bad dreams, astir, awhirr; they need your song, your song again. Will you
  {soothe} them?") -> "yes" -> "First take this and go to the river up high, up high in the mountains, wash out the
  sand, the dream sand ..." / "Then go find a sneeze blossom that sings, sings a tune.  ..." / "Learn it to soothe a
  handful of bad dreams, dreams, and blow, blow the dream sand in their eyes!" (a delicate pan, 20048). Help: "Did you not
  find what you seek? Use the pan! ..."; "blossoms", "pan" ("It's too exhausting for us to purl another dream sand pan
  this fast, this fast. Only later, a little later."), a lost pan replaced ("It melted, wilted, was lost, lost, lost?
  ..."). No source records the hand-in answer (ours).
- **Dream sand:** the pan on the Dream Sand River: "You sieve the water, but without luck.", "You found some useless
  pebbles and crystals." (remains of a crude dream), "You find some dream sand nuggets in your pan." (dream sand, 20030),
  "You accidentally drop the pan in the whirling water." (the pan lost).
- **The song:** three sneeze blossoms that hum (20132: the coast 33712,32274,7, the aqueduct 33682,32375,6, the waterfall
  33633,32386,7), each hinting at the next; the third used again teaches the song: strange good night songs (20050; BR:
  or an eerie song book, 20140, whose reward room is another).
- **Soothing:** the book in the shield hand, dream sand used on a bad dream (the junkyard's six): "<humming a disturbing
  grating tune> - The dream settles down a little."; the bad dream vanishes for about 5 minutes (BR). Five.
- **The reward:** the stairs among the tar (33686,32417,7) into the bookcase room (2435 at 33686,32414,7; exits 33684 and
  33688,32414,7): "You have found essence of dread." (3 essences of dread; TibiaWiki's screenshot); out after 30 seconds
  (BR). Eerie song book: up at 33687,32404,7 (a room on floor 6 our map has without a container). Again 3 hours after.

### The First Mate

Eleven messages in bottles (20168 floating) along the shores of Lower Roshamuul and Guzzlemaw Valley, fished with a rod:
"You cast your fishing rod to see if you can catch the bottle." then, on success, "You find a letter inside the bottle. It
says: '<word>'"; the eleventh: "You have found all messages in this puzzle, now you can piece together all the clues."
The words: Three, green, you, will, show, where, in, to, bedded, stones, dig. ("Three stones bedded in green will show you
where to dig."). Digging between the three stones on mossy ground (33677,32511,7; BR: with a pick, only after all eleven)
takes the player into the first mate's cave: Han's chained skeleton ("use": the achievement Nevermending Story) and two
papers ("<page 1 of some scribblings>" and "<page 2 ...>", TibiaWiki's spoiler has their full text). Our map: three of the
bottles (33497,32567,7 "Three"; 33616,32539,7 "stones"; 33676,32533,7 "bedded"), no cave: built (owner D-RS4).
P0-G2 (2026-10-14, `lib/quests/roshamuul_firstmate.lua`): the other eight placed at startup on the open water nearest to
TibiaWiki BR's marks (green 33490,32542; you 33493,32531; will 33498,32468; show 33519,32439; where 33729,32462; in
33699,32508; to 33685,32526; dig. 33575,32564; all z7); the cave under the dig spot (33673-33686,32506-32514,8, in
`world/custom/real-roshamuul.otbm`, after TibiaWiki BR's "Cavernarosha.jpg": Roshamuul's earth, its brown mountain, Han's
skeleton 28517 at the east rock (unique id 41220), his parchments and the quill, a ladder up); his two pages are
parchments (9171) read by their action ids (41221, 41222). Ours: a catch one in three, all eleven floating at once
(TibiaWiki: one after each server save), the cave's shape and ladder, the Quest Log's texts.

## Items and Positions

### The Roshamuul Cistern (MAP-003)

TibiaWiki "Roshamuul Cistern" (rev 1117021, 2025-07-26): a destinations table for 31 stairs (A-Z, @, #, $, %, &) and
four marked floor maps (2014; top = z8, main = z9, bottom = z10, gateway = z11). Each letter was located by reading the
pictures' pixels (letters are 18 px black shapes centred on their squares) and lining each picture up with our stairs
(z8, z11: every letter exactly on our stairs; z10 is stitched from two screenshots one row apart: every letter within
one row of exactly one of our stairs). TibiaWiki BR's "Mapa_Deep_Cisterns.png" (a minimap-based map with "N i"/"N o"
numbers) confirms the table independently (BR 1 = A -> beside L; BR 10 = N -> beside C; BR 2 = L -> beside Z; BR 17o
beside @ = I's arrival) and shows the stairs D, E, T, U that our map lacks.

| Letter | Stair (ours) | Item | Destination (TibiaWiki) | Ours |
|---|---|---|---|---|
| A | 33669,32268,8 | 20142 | 33668,32274,10 | set |
| B | 33672,32257,8 | 20143 | 33665,32298,10 | set |
| C | 33680,32257,8 | 20142 | 33669,32274,9 | set |
| D | 33700,32257,8 (no square on our map) | - | 33709,32274,9 | added at 33700,32260,8 (the room's nearest square) |
| E | 33706,32257,8 (no square on our map) | - | 33671,32292,8 | added at 33706,32260,8 |
| F | 33703,32288,8 | 20143 | 33666,32279,8 | set |
| G | 33698,32284,8 | 20142 | 33680,32258,8 | set |
| H | 33671,32291,8 | 20142 | 33664,32285,10 | set |
| I | 33665,32279,8 | 20143 | 33670,32279,11 | set |
| J | 33666,32275,8 | 20143 | 33666,32281,11 | set |
| K | 33669,32273,9 | 20142 | 33710,32270,10 | set |
| L | 33668,32273,10 | 20143 | 33666,32281,11 | set |
| M | 33663,32285,10 | 20143 | 33709,32270,10 | set |
| N | 33676,32279,10 | 20142 | 33679,32257,8 | set |
| O | 33724,32267,10 | 20142 | 33673,32282,11 | set |
| P | 33708,32270,10 | 20143 | 33672,32303,10 | set |
| Q | 33700,32292,10 | 20143 | 33676,32280,10 | set |
| R | 33692,32288,10 | 20142 | 33673,32277,11 | set |
| S | 33672,32295,10 | 20142 | 33698,32285,8 | set |
| T | 33671,32303,10 (a ruined foundation on ours) | - | 33666,32276,11 | added (the foundation piece removed) |
| U | 33664,32298,10 (bare floor on ours) | - | 33666,32279,8 | added |
| V | 33721,32277,10 | 20142 | 33666,32276,11 | set |
| W | 33724,32277,10 | 20142 | 33691,32290,10 | set |
| X | 33666,32274,11 | 20142 | 33721,32279,10 (no square on ours) | set to 33722,32277,10 (the pocket's nearest square) |
| Y | 33665,32276,11 | 20143 | 33701,32292,10 | set |
| Z | 33665,32281,11 | 20143 | 33690,32287,8 | set |
| @ | 33670,32278,11 | 20142 | 33669,32270,8 (TibiaMaps: "Towards exit") | set |
| # | 33671,32276,11 | 20143 | 33697,32257,8 (no square on ours) | set to 33698,32260,8 |
| $ | 33675,32274,11 | 20142 | 33693,32266,10, the Shiversleep chamber | **shut** until P0-G2: only players who pulled the three Waters of Life levers enter, and the chamber's only ways out are the vortex to the reward room or a timed kick-out (none built yet: it would be a trap). *P0-G2 (2026-10-08): open, by its step event (action id 41206; "Waters of Life" above), with both ways out built* |
| % | 33672,32277,11 | 20143 | 33723,32268,10 | set |
| & | 33672,32282,11 | 20143 | 33680,32258,8 | set |
| - | 33659,32287,9 | 20143 | no source names it | left without a destination (P0-G2: Waters of Life research) |
| - | 33683,32274,10 (inside the Shiversleep cave) | 20143 | no source names it | left (P0-G2). *P0-G2 (2026-10-08): the chamber's instable vortex (20122 at startup, action id 41207)* |
| - | 33682,32273,11 | 20143 | no source names it (BR shows a stair there, unnumbered) | left (P0-G2). *P0-G2 (2026-10-08): the reward room's stairs out (action id 41209), to 33675,32304,7* |

The cistern's entrance is the staircase at 33666,32271-32272,7 (TibiaWiki BR; TibiaMaps "Roshamuul Cistern"). Our map
lacks the top three rows of the north-east z8 room (33694-33707,32256-32259: D, E and #'s arrival; the third Waters of
Life lever, 33699,32262,8, is in this room), the south rows of the V/W room (33720-33724,32278-32280, X's arrival) and
has a foundation piece on T's square: the stairs go on the nearest squares of the same rooms, so every connection is
the real one; the missing rows are a finding for a map chat. Lever 1 (33677,32276,8, item 9110) exists; levers 2
(33676,32281,8) and 3 are not on our map (P0-G2). *P0-G2 (2026-10-08): placed at startup beside the marks, at
33677,32280,8 and 33698,32262,8 ("Waters of Life").*

### The six tar-yard stairs (counted in MAP-003's 36)

33687,32397,6; 33687,32404,7; 33684,32414,7; 33688,32414,7; 33686,32417,7; 33720,32399,8 (all 20142/20143, no
destination). TibiaWiki ("Soothing Bad Dreams") and TibiaWiki BR: the reward rooms of Soothing Bad Dreams, by song book
(Strange Good Night Songs: 33686,32417,7; Eerie Song Book: up at 33687,32404,7; a third book), a cabinet or skeleton
with three essences of dread, thrown out after 30 seconds: **P0-G2** (they need the mission).

MAP-003's 36 are the cistern's 30 and these six. The map's other 18 ruined stairs belong to the Nightmare Isles dungeon
(33416-33484,32579-32645, z8-z11; `world_changes/nightmare_isles.lua`, action ids 64103-64128), not to this quest; one
of them, 33428,32601,11, has no action id (no stair carries the script's 64120): a finding.

### The Roshamuul Mines

Reached by ordinary stairs at 33690-33691,32348,7 (z8-z10, about 2,600 squares); no ruined stair; reachable today.

### Lower Roshamuul objects

| What | Item id | Position (ours) | Our id | Does (real Tibia) |
|---|---|---|---|---|
| gravel stone ("stone") | 20135 | 9: 33509,32515,6; 33527,32525,6; 33550,32524,6; 33560,32521,6; 33569,32542,7; 33538,32551,7; 33564,32554,7; 33576,32549,7; 33548,32560,7 (TibiaWiki marks 12: 33547,32543; 33552,32533; 33557,32537 missing on ours) | - | pick: 50% "Crushing the stone produces some fine gravel." (fine gravel 20133 on the square), else a frazzlemaw and "Crushing the stone yields nothing but slightly finer, yet still unusable rubble." (crushed stone 20134); back after 1 minute |
| fine gravel | 20133 | on a crushed stone's square | - | use with an empty bucket carried: ten times = bucket filled with gravel 20053 (TibiaWiki; BR says 11) |
| chalk | 20125 | 58 squares in the caves (z8, 33549-33564,32535-32566) | - | use with a bucket: ten spots = bucket filled with chalk 20054; a spot used recently does not count; back after 2 minutes |
| cave ramps | (ground) | 33560,32525,7; 33554,32545,7; 33573,32547,7; 33543,32562,7; 33579,32567,7 | aid 55000 (startup table) | each ramp leads into a cave; its destination changes every 2 minutes |
| troughs for mortar | 20216 | **none on our map**: two placed at startup, 33536,32499,5 and 33538,32499,5 (ours: TibiaWiki BR's two 2013 screenshots show two troughs in one row, one square apart, on the bridge then being built, a few rows north of Mortis; our finished bridge is three squares wide, so its two outer lanes, the middle one free) | - | "You fill the trough with the mortar from your bucket." (BR screenshot); 100 gold |
| mouthpiece box | 2469 (box) | 33502,32545,7 (TibiaMaps "Mouthpiece supply") | uid 9307 | a mouthpiece for a horn (20057) every 24 hours |
| large pile of various bones | 20179 | 19 in Guzzlemaw Valley | - | a crude horn of bone (20055, 24 h) or a guzzlemaw; 2 minutes unusable |
| the great wall | strange walls 19447, 19498 | the line at 33605-33654,32448-32449,7 | - | the crude horn with mouthpiece used on any part of it: 100 gold, the horn used up |
| silencer excretion | 20165 | 89 on our map (floors 6 and 7, 33508-33706,32327-32547), taken away at start-up (`RS.MAP_EXCRETIONS`: they never decayed there, Canary turns decay off for map items of a type with a decayTo, and the map brought them back at every start) | - | silencers make them at random while they have a target; they decay after 60 minutes |
| maw shrine | skull 5015 | TibiaWiki's 12 marks, each a skull on ours: 33536,32469; 33568,32453; 33596,32462; 33584,32493; 33626,32493; 33652,32469; 33651,32489; 33630,32509; 33653,32509; 33681,32522; 33687,32499; 33676,32479 (all z7; two more skulls at 33697-33699,32454,7 are no marked shrine) | - | the excretion used on the skull: 10 gold, a guzzlemaw, the shrine soiled for 10 minutes |
| silencer resonating chamber | 20201 | silencer loot (8.41%) | - | used on the Silencer Plateau (33648,32527,5; ours: 33636-33666,32514-32539,5, every square of floor 5 its lava holes connect to) |
| lava holes | 20238 (out), 20237 (lit) | the plateau's west end: 33638,32525; 33636,32528; 33639,32531; 33638,32533; 33639,32534 (z5) | - | one lights at each chamber that works (BR) |

## Creatures and Bosses

Lower Roshamuul: frazzlemaws, silencers, shock heads; the cistern: feversleeps and terrorsleeps (z8-z10: 65 on our map,
37 and 28; more live in the caves south of it), three Shiversleeps by script in the chamber; the Sights of Surrender of
the plateau's raid. Bosses (Roshamuul Prison, Gaz'haragoth, Mawhawk, Omrafir) are outside this batch.

## Rewards

Inquisition gold (Sandomo's book): mortar 100, frazzlemaw 1, silencer 1, horn 100, shrine 10, chamber 50, Sight of
Surrender 10; 100 gold = 1 cluster of solace (20062). Achievements: Luring Silence (id 342, five chambers on the
plateau), Never Surrender (id 343, 100 Sights of Surrender, every participant counts). P0-G2: Sleepwalking (id 346;
TibiaWiki BR: Ancient Dreams, A Cup of Tea and Waters of Life done; whichever is done last awards it), Ending the Horror
(345, A Retched Beginning), Dream Warden (347), Dream Wright (100 butterflies), Nevermending Story (The First Mate).

## Gates and Timers

Premium. Mouthpiece box 24 h; bones 2 min; shrines 10 min each; gravel 1 min; chalk 2 min; the plateau 25 min after a
raid. The world change's stages: none here (D-RS2).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Roshamuul Quest/Spoiler" | rev 1104388, 2025-06-03 (before 15.11's cut-off) | the tasks, messages, numbers |
| TibiaWiki "Roshamuul Cistern" + its four marked maps | rev 1117021, 2025-07-26 (maps 2014) | the stairs and destinations |
| TibiaWiki BR "Roshamuul Quest" | 2025-07-23 | the newer Sandomo lines, the trough message, the tar-yard stairs, the plateau's lava holes, timers; `Mapa_Deep_Cisterns.png` |
| TibiaWiki item and achievement pages | 2021-2026 (each page's revision in the fetch log) | item ids, achievement ids |
| TibiaWiki "Template:Roshamuul State" | rev 802453, 2020-05-15 | new worlds start at stage 1 (D-RS2) |
| TibiaWiki "Umbral Creation", "/Statistics" | 2025-04-08, 2021-08-03 | Eruaran's numbers |
| s2ward/tibia `data/npcs/text/Roshamuul/` | main, fetched 2026-10-07 | CipSoft's transcripts |
| s2ward/tibia `data/npcs/text/Roshamuul/Upper_Roshamuul/` (`Morax.txt` blob 40538d97, `Morax_Dream.txt` 63e5500d, `Dream_Butterfly.txt` eb012fed) | main, fetched 2026-10-08 | Morax's, the dreaming Morax's and the Dream Butterfly's topics (P0-G2) |
| TibiaWiki BR "Roshamuul Quest" | rev 428136, 2025-07-23 (before 15.11's cut-off) | the Upper tasks' starts (Morax, the Dream Butterfly), the Quest Log names, the tea's places, the bottles' places, the reward rooms |
| TibiaWiki "Quest Log", "Never Surrender", the Upper items' and creatures' pages | 2021-2025 (each page's revision in the fetch log) | the two Quest Log entries, item ids, messages |
| The 15.11 client's own NPC list (`client/assets/map-*.dat`) | client 15.11 | the dreaming Morax at 33670,32217,15 |
| TibiaWiki's and TibiaWiki BR's screenshots of the tasks (2014-2023), read for their in-game messages | the files' upload dates | the lever, chamber, reward room, tea and pond messages and places (research copies only, not in the repository) |
| TibiaMaps `markers.json` (MIT) | `reference/tibiamaps/` | spot checks |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| 30 cistern stairs with destination 0,0,0 (MAP-003) | the map | the destinations set at startup (`lib/quests/roshamuul.lua`, `scripts/quests/roshamuul_quest/startup_cistern.lua`); D, E, T, U added |
| no troughs on the bridge | the map | two placed at startup (`RS.TROUGHS`, `startup_troughs.lua`) |
| gravel stones never come back (fine gravel and crushed stone have no decay); "rubber" | `scripts/lib/register_actions.lua:826-836` | back a minute after the pick (waiting while a creature stands on the fine gravel), "rubble" (`RS.crushStone`, `RS.stoneBack`); ours: a stone brings no more frazzlemaws while three of its own live (they have no spawn and stay until killed) |
| any chalk on the map counted for Roshamuul (the Falcon patch's other four squares, 48 near 34060,31497,11) | `actions_chalk.lua` | only Lower Roshamuul's caves (`RS.CHALK_CAVES`); elsewhere no use |
| ramps: a random cave at every step, the event twice a step (the startup table's aid 55000 on each ramp's ground and stairs) | `movements_lower_roshamuul.lua`, `startup/tables/item.lua` | each ramp keeps its cave for 2 minutes (`RS.rampDestination`), the map's own aid 1500 |
| eleven gravels or chalk spots fill a bucket (TibiaWiki: ten); the counts in an in-memory table never emptied; a chalk spot back after 30 s (TibiaWiki: 2 minutes); the Falcon's chalk squares counted toward Roshamuul too | `actions_gravel.lua`, `actions_chalk.lua` | ten, storages 44405/44406, that residue's own 2 minutes; the Falcon's squares as before and counting nothing |
| trough gives no message | `actions_trough.lua` | CipSoft's message |
| Sandomo: no lore topics, older mortar and wall lines; "bridge" only after "mission", "mortar" only after "bridge"; the tally refused when it was 0 and "trade" when the book held under 100 (lines of OTServBR's, not CipSoft's); clusters added without a room check (they fell on the floor) | `npc/sandomo.lua` | his topics from the transcripts (N3), the tally and "trade" as CipSoft's (zeros too), "books" banks everything earned (as the transcript, after other topics), clusters only with capacity and a free slot per stack, the gold taken after them (`RS.tradeClusters`); "destroying" (the Walls commit): CipSoft's tally of horns, shrines, lured silencers and Sights, its gold booked and traded with the repairs' |
| Maun: no trade words; Mortis and Gederas silent (the N3 batch 15 missed their transcripts) | `npc/maun.lua`, `mortis.lua`, `gederas.lua` | their CipSoft lines (N3); Maun's trade words |
| horn + mouthpiece, horn on the wall, shrines, chamber gold, Sights gold, both achievements: missing; the plateau raid starts at the first success | scripts | `actions_walls.lua` (the horn's two parts either way round, the horn at the great wall, the excretion on a shrine's skull), `RS.useChamber` (half the chambers break; each one that works lights the next lava hole, the fifth brings the four waves and the Sights, then 25 minutes' rest), the silencer's think event (`RS.silencerThink`: excretions) and the Sight's death event (`RS.sightKilled`: everyone in its damage map, a summon's hits for its player, each player once), four counters (storages 44407-44410), Luring Silence and Never Surrender; the plateau rests until its own timer has run (a rest measured in whole seconds let a chamber in its last second start a second raid: the adversarial review) |
| the horns and the excretion never expire | `items.xml` | 24 hours and 60 minutes (decayTo 0); their time starts when they are made (`item:decay()`: Game.createItem and player:addItem start none) |
| 89 silencer excretions on the map (free gold at every start) | the map | taken away at start-up (`startup_excretions.lua`) |
| the bone pile's message misses a word ("you find  large"), and every use ended in "You cannot use this object." (the script answered nothing) | `actions_bone.lua` | TibiaWiki's "you find a large"; the use answers true |
| mouthpiece box: the boss cooldown (about 20 h), not 24 h | `bigfoot_burden/actions_mouthpiece.lua` | 24 hours |
| Eruaran: "or ... and" precedence (L16 class: "blade" and "axe" answered at any time), the mask flag on Percht1's key (30043), no base outfit, rates 70/55/45% against TibiaWiki's measured 63/39/8%, no forge check, a failed creation took the dream matter and kept the clusters (the other way round), OTServBR's lines, no "one handed or two handed", a greeting that said "Welcome" the first time | `npc/eruaran.lua` | `RS.umbralStep` (TibiaWiki's materials, the statistics' chances, a failed creation takes the 20 clusters and keeps the dream matter, a failure's two outcomes half each, unfused pieces only, a created piece only with room for it: nothing taken otherwise), CipSoft's talk (one greeting: in the lore he met you in your dreams), the addons on their own keys (44411, 44412) and kept for the base outfit (`dream-warden-outfits.md`) |
| P0-G2: Morax and the Dream Butterfly silent (their voices only); none of Upper Roshamuul's tasks could be done: no box in the mines, no script for the fog lanterns, the nebuliser or the traces, no terrorsleep count | `npc/morax.lua`, `npc/dream_butterfly.lua`, the mines | their CipSoft topics (N3, `deploy/n3/roshamuul_upper.json`); Not Afraid of the Dark and Ancient Dreams (`lib/quests/roshamuul_morax.lua`, `actions_mines.lua`; the box placed at startup, uid 41200); the Quest Log's "Roshamuul" (catalog 060); the other tasks follow in the batch |
| the counted kills (frazzlemaws, silencers; P0-G2: terrorsleeps) went to a shared-experience party's members who did not fight (`onDeathForParty`, tracker finding (90)), and without a party only to the most-damage killer | `creaturescripts_lower_roshamuul.lua` | each player who hurt the creature, once (`Roshamuul.hitters`, the damage map, as the Sights already were; a summon's hits count for its player); a tracked Not Afraid of the Dark shows each new count |
| P0-G2: A Cup of Tea could not be done: the pottery, the tea items, the river and Morax's bed did nothing, and his dream was on no map | the pottery, `npc/morax.lua`, the map | `lib/quests/roshamuul_tea.lua` and `actions_tea.lua`: the nine pottery pieces (each kind once per character, again after its name is said to Morax), the brew (the filled cup's custom attribute: watered, stirred; the river by its square's ground), the bed with an essence carried; the dream as its own map file (owner D-RS3: `world/custom/real-roshamuul.otbm`, by `deploy/maps/roshamuul/rs_maps.php`), the dreaming Morax (`npc/morax_dream.lua`): the tea for a cluster of solace, then 3 essences of dread or 2 of wishful thinking for one; the Quest Log's "Private Investeagator" |
| P0-G2: Waters of Life could not be done: Morax had no "waters", the pendulum did nothing, two of the three levers were missing, "$" was shut, the chamber had no guardians, vortex or reward, and no shimmying butterfly existed | `npc/morax.lua`, the map, the monsters | `lib/quests/roshamuul_waters.lua`, `actions_waters.lua` and `shimmying_butterfly.lua` ("Waters of Life" above); the Quest Log's "Waters of Life" (catalog 060, 59104) |
| P0-G2: the Dream Butterfly's A Retched Beginning and Face Your Fears could not be done: it had no task words and no kill of a retching horror or a choking fear was counted | `npc/dream_butterfly.lua`, the two monster files | `lib/quests/roshamuul_butterfly.lua` (the two tasks), the death event on both creatures (`creaturescripts_lower_roshamuul.lua`: each player who hurt it), the Quest Log's two missions (59105, 59106) |
| P0-G2: Mend What's Broken could not be done: the glimmering plants, the faces, the pond and its room's chest did nothing, and the Dream Butterfly had no "mend" | the map's objects, `npc/dream_butterfly.lua` | `lib/quests/roshamuul_mend.lua`, `actions_mend.lua` ("Mend What's Broken" above); the pond's, the chest's and the stairs' ids at startup (41212-41214); the Quest Log's "Mend What's Broken" (59107) |

## Open Questions

- The three cistern stairs no source names (above) and the Shiversleep chamber: P0-G2 (Waters of Life). *P0-G2: two of
  them are the chamber's way to the reward room and the reward room's way out (above, "Waters of Life").*
- P0-G2: no source records any Quest Log text, the Dream Butterfly's hand-in answers for the soothing or a curse, Morax's
  answer to "guardian", the blossoms' hints or the lanterns' message: ours, marked in the code and listed for the owner.
- P0-G2: repeat waits no source gives: Not Afraid of the Dark (BR guesses 5 hours; ours: 3, as the island's other tasks).
  A Cup of Tea is done once (TibiaWiki says nothing of a repeat; BR guesses "1-3 hours?").
- P0-G2: the nebuliser's chances are in no source (BR: the chance of a dream is "extremamente pequena", extremely small):
  ours, 5 in 100 a dream, 15 a creature, 80 the dream blasted; a trace liberates one creature at a time (they have no
  spawn and stay until killed). The box's square (33691,32346,8) is ours, read from BR's picture.
- P0-G2, A Cup of Tea, ours where no source tells: the dream's island beyond the screenshot's view (closed off; the
  floating spines, briars and cypresses there give it light), its way in (33662,32222,15) and its way out (a strange
  vortex at 33663,32224,15, back beside the bed at 33579,32367,5); the words of the hint on waking (BR: the dream "gives
  hints" where the things lie); the bed's line without an essence and its refusal while PvP-locked (the dream is a
  protection zone); the dreaming Morax's "parched" without the tea and after it; the awake Morax's "spoon" (his
  transcript has "cup" and "leaves" only); the pottery's messages (a quest container's: "You have found ...", "The
  broken pottery is empty."); the filled cup's look once watered and once stirred; a wrong step loses nothing (BR: tell
  Morax the item's name); the tea once per character.
  TibiaWiki: "Go down and find him" (the dream has more than one floor): ours has one, the screenshot's.
- P0-G2: Morax's dream and the first mate's cave are on no map we have; built after the screenshots (owner D-RS3, D-RS4),
  their exact shape is ours.
- P0-G2, Waters of Life, ours where no source tells: the times (a lever 2 minutes, as TibiaWiki's screenshots suggest;
  a spine 5 minutes; the chamber 3 minutes, the reward room 1 minute); the guardians' squares; levers 2 and 3 on the
  foundations beside the marks; one visit at a time and its line when someone is inside ("Someone is already facing
  the guardians. Try again later."); the lines when "$" refuses without the levers or the vortex refuses with a
  guardian standing, and when a player is thrown out (the guardians from the chamber, the stench from the reward room);
  a spine waiting while someone stands on its stump; a login there after the visit going to the safe zone;
  Morax's answer to "guardian" (TibiaWiki: "He will tell you to keep the essence.") and to "waters" once done; the
  pendulum given back while the task runs; the Quest Log's text; the task once per character (BR: it cannot be taken
  again). A guardian killed instead of hypnotised clears the way too (the shiversleeps keep their experience and loot);
  no source says whether real Tibia allows it.
- P0-G2, the Dream Butterfly's kill tasks, ours where no source tells: its answer to "horrors" during the 3-hour wait
  (the transcript has one for "fears" only), to too few choking fears (one for too few horrors only), and to "yes" after
  "mission" (the sources go on with "help"); "horrors" after the wait takes the task again at once, as the first time
  (the transcript records "again" for the fears only); a task word said during its question answered as such (as its
  plain topics are; the transcript's mumbling answers other words); Soul Pit kills counted; the Quest Log's texts.
- P0-G2, Mend What's Broken, ours where no source tells: the chances (a plant: a broken dream 10 in 100, rubbish 30;
  TibiaWiki: "fairly low"; a face: a butterfly 30, a nightmare 20, else the dream crumbles), which rubbish each plant
  gives (TibiaWiki lists five messages without saying which plant gives which), the faces working only for a player
  with the task and fewer than three freed, a freed butterfly flitting away after 30 seconds, at most three nightmares
  of a face alive at once, the reward room's minute, the curse's damage (5 times 5 hit points) and its moment (the
  greeting, every time; TibiaWiki: "when you next speak to it"; BR: "a chance" at the report, which must then be made
  again), the curse for either kind of shimmying butterfly (BR's Waters of Life guide has players kill the hypnotised
  ones: they are cursed too), "yes" taking the task as "free" does, "mend" while the chest waits (the second
  half of its report) and during the wait, the chest's message ("You have found 2 essences of wishful thinking."), the
  pond doing nothing without a reward waiting, the Quest Log's text.
- The stairs and arrivals moved into the nearest squares of our truncated rooms (D, E, #, X): exact once a map chat adds
  the missing rows (finding).
- The trough squares (33536,32499,5 and 33538,32499,5) are ours: the only sources are TibiaWiki BR's 2013 screenshots of
  the bridge then being built (two troughs one square apart; measured from the pictures' scale, Mortis's sprite 50 px
  for 64), CipSoft's satellite map is too coarse (2 px a square) and no other map has troughs. To confirm in a playtest.
- Sandomo "will mark some of the spots" on the map (BR): which spots and texts is unknown; no marks added (N4).
- Maun's "tools" and "potions" (TibiaWiki: filter words) have no recorded line (N4).
- The chance of a horn from a bone pile (ours 20%) and of a resonating chamber breaking (BR: 50%) are not in CipSoft's
  data; the plateau's waves follow TibiaWiki (8, 11, 11, 15 silencers; 3-5 Sights).
- The Walls' details no source gives, all ours: how often a silencer leaves an excretion (1 in 100 a think, about one in
  a fight of a minute and a half), a raid wave a minute, the breaking chamber's line ("PRRRR...*crackle*", OTServBR's),
  the raid's creatures still alive after the 25 minutes leaving (they have no spawn), and a desecrated shrine shown by
  the skull's name ("a desecrated skull": BR's screenshots show it soiled, and no object of ours looks so).
- The horns' 24 hours and the excretion's 60 minutes: Canary counts an item's decay only while it lies on the map or
  its owner is online (it stops at logout and goes on at login: `player.cpp`, `iologindata_load_player.cpp`); whether
  CipSoft's count offline time too is not in the sources. Each horn's 24 hours start when it is made: the horn with
  mouthpiece starts its own (so a horn can last up to 48 hours from the bone pile).
- A failed creation keeps the dream matter: TibiaWiki's statistics name only "Losing Clusters of Solace", its "Dream
  Matter" page needs more only when a piece breaks, and its averages for a master piece (12.7 dream matter, 2100
  clusters) fit only that (with a lost dream matter the same chances would give about 1340 clusters to 12.7). No source
  says it in words.
- A piece Eruaran transforms keeps its own attributes (Canary's transform changes the same item): an umbral piece with
  an imbuement that falls back to a crude one keeps the imbuement hidden, and it shows again after the next
  improvement. Whether CipSoft's does the same is not known (no gain either way).
- A Sight of Surrender pays every player who hurt it, with no least share of the damage (TibiaWiki's "anyone
  participating" is the achievement's rule): several characters that each hit a Sight once each earn 10 gold. To
  confirm with the owner (a finding). A summon's hits count for its player only while the summon lives (the damage map
  holds the summon's own id; one gone before the Sight has no master to find).
