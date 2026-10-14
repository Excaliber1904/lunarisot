# Kilmaresh Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: BROKEN -> (set per mission below; the row changes with each commit of P0-F) |
| Tier, batch | P0 / P0-F |
| Chat, date | quest lane 2 (P0-F), 2026-10-08 |
| Static check | `tools/quest-audit`: the batch's 15 dead action and unique ids of the crypt gone with The Revenge of the Ogres; First.Access, First.JamesfrancisTask (only read) stay for the NPC missions |
| Walkthrough test | `deploy/tests/km1_ogres.lua` (The Revenge of the Ogres), `km2_fafnar.lua` (Fafnar's Wrath, Gifts for Moe), `km3_rituals.lua` (Midnight Rituals), `km3b_carried_setup.lua` (a player's own items on the peeler's crates' squares, through GOD's real client), `km4_boards.lua` (The Boards that Mean the World, the net), `km5_shark.lua` (A Shark in Need), `km6_oracle.lua` (Aspiring Oracle), `km6b_wine_setup.lua` (the sacramental wine through GOD's real client), `km7_wanted.lua` (Wanted, the Citizen of Issavi addons), `km8_regalia.lua` (the Regalia of Suon, the gryphon, a gryphon rider's greetings, Sun and Sea), `km9_shortcuts.lua` (the Nykri River shortcuts: the map at startup, the rule, the four boats), `km9b_boats_setup.lua` (the boats through GOD's real client); all in `quest-regression.ps1` as `km` |
| Commit | The Revenge of the Ogres: 9c58a260; Fafnar's Wrath: 1e0a9866; Midnight Rituals: cf09f8af, the crates by unique id 6509c364; The Boards that Mean the World: a6283db6; A Shark in Need: 76f98b73; Aspiring Oracle: b7d14d11; the quest audit's `pitfall-use-target` (L66): cf22a874; the cultists' kill credit by the damage map: 65d00ffc; Wanted and the Citizen of Issavi addons: 02fb029d; the outlaws' rooms (their timer and box, with three other quests' portals): 9df31582; the Regalia of Suon, the gryphon, a gryphon rider's greetings, Sun and Sea: cd198650; the Nykri River shortcuts: this commit |

## The Quest in Short

Five citizens of Issavi on Kilmaresh each need help (TibiaWiki "Kilmaresh Quest/Spoiler": "There are 5 citizens of Kilmaresh
that require some help. Visit each one of them to receive their mission"): Eshaya (Fafnar's Wrath, ending with the
Empress), Kallimae (Midnight Rituals), the medusa Alyxo (The Boards that Mean the World), Saideh (The Revenge of the
Ogres) and Ninev (A Shark in Need); the Summer Update 2021 (12.70) added Taya's Aspiring Oracle and Eshaya's Wanted.
Each mission stands on its own. Four of them give a part of the Regalia of Suon (Sun Medal, Blue and Golden Cordon,
Sunray Emblem, Golden Bijou), which the jeweller Yonan joins; Wanted gives the Citizen of Issavi outfit, Aspiring Oracle
three parts of the Sun Mosaic, A Shark in Need the Golden Sea Horse Figurine. With every mission done, two boat shortcuts
near Issavi open. Premium; no level required, 250 recommended. Real Tibia lists it in the Quest Log.

## Missions

| # | Mission (the spoiler's heading) | Starts with | Done when |
|---|---|---|---|
| 1 | Fafnar's Wrath | Eshaya, "mission" | the Empress gives the Sun Medal (after the five Fafnar statues are blessed) |
| 1a | Gifts for Moe (a mission of its own in the Quest Log) | Moe, "ring"/"thief" | Moe hands over the charged Ring of Secret Thoughts |
| 2 | Midnight Rituals | Kallimae, "mission" | Kallimae gives the Blue and Golden Cordon |
| 3 | The Boards that Mean the World | Alyxo, "mission" | Alyxo gives the Sunray Emblem |
| 4 | The Revenge of the Ogres | Saideh, "mission", "yes" | Saideh gives the Golden Bijou and 20,000 experience (TibiaWiki BR) |
| 5 | A Shark in Need | Ninev, "shark", "yes" | Ninev gives the Golden Sea Horse Figurine |
| 6 | Aspiring Oracle (12.70) | Taya, "oracle", "yes" | Taya gives three parts of the Sun Mosaic |
| 7 | Wanted (12.70) | Eshaya, "wanted", "yes" | Eshaya gives the Citizen of Issavi outfit |

### Fafnar's Wrath and Gifts for Moe (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Kilmaresh Quest")

1. Eshaya, north of the market one floor up (33916,31498,6): "mission", "yes". She suspects the Ambassador of Rathleton.
2. The Ambassador's house on the city wall (door 33959,31501,4, a quest door open from the mission on): the pile of
   scrolls (floor 4), the half burnt scroll and the torn paper (floor 3), each with its server message (TibiaWiki), then
   the roof (floor 2): "You find nothing in the Ambassador's house. ..."
3. Eshaya, "mission": the ring's legend. Urmahlullu the Immaculate (boss, up to 5 players, 20 h): "All participating
   players will get a Ring of Secret Thoughts every time they defeat the boss until they complete this mission"
   (TibiaWiki; the ring may come from elsewhere too).
4. Eshaya, "mission" with the ring: give it to the Ambassador as a present. The Ambassador (palace, floor 3), "present".
5. Eshaya, "mission", "ring of secret thoughts back", "theft". Moe (two floors up south-west of the depot), "ring" (or
   "thief", "help"): ten sphinx feathers; "feathers": wait one hour ("Gifts for Moe", a mission of its own in the Quest
   Log); "ring": the Ring of Secret Thoughts (Charged).
6. Eshaya, "ring": ask the Librarian. The Librarian (palace, floor 5), "ring": a hallucinogen from Faloriel, drunk in the
   Temple of Bastesh with the ring worn. Faloriel (market), "ring" (or "hallucinogen"), "yes": a flask for 1000 gold, as
   many as wanted (for helpers too).
7. The Ambassador's Mind (either side; the mirror neurons join them): earworms drop a blue, a violet and a green memory
   shard; energy fields take a random shard; each shard once on the Memory Enlightener shows a memory; the exits lead
   back to the temple.
8. Eshaya, "mission": the proof; the Empress grants an audience. The Empress (palace, floor 3), greeted with the three
   shards (she takes them): the Sceptre of Sun and Sea and the favour: bless the five statues of Fafnar in the catacombs.
   Four masks open the catacombs' doors (the mirror mask in a sarcophagus under the sepulchre at 33796,31551; the ivory
   mask with a small emerald on the ankh mosaic in the library; the silver mask in a palm on the island at 33780,31664;
   the gryphon mask in the gryphon nest at 33840,31681,3). Whoever greets her without an audience is sent out of the
   palace (TibiaWiki "The Empress").
9. The Empress, greeted after the five statues: the Sun Medal.

### Midnight Rituals (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Kilmaresh Quest")

1. After Fafnar's Wrath (TibiaWiki BR: "Após terminar a missão Fafnar's Wrath, você poderá ajudar Kallimae"; TibiaQA
   14636), Kallimae (two floors above the building east of the depot, 33935,31484,5): "mission" (6 messages), "yes":
   four members of the Midnight Flame still lack the paraphernalia of their yearly ritual.
2. The tools: the Ritual Scissors in a sarcophagus in the catacombs below the library (33872,31446,8), the Bark Peeler
   in a crate of the small house by the harbour (33897,31477,7), a Hand Auger from any tool shop (Tefrit too), empty
   honey glasses from the cultists (one in a crate at 33903,31493,6 every server save, BR), the enchanted pick from Yonan.
3. Each member, "mission": the list (Yonan also the pick); "ritual", "yes": the ingredients taken.
   - Yonan (market, 33922,31513,7): 3 scorpion tails, 12 veldt flowers (scissors on veldt flowers), 10 tagralt nuggets
     (the pick on veined stones: three, then five minutes' rest).
   - Narsai (south of the market, 33913,31530,7): 10 vials of cactus milk (a hand auger on a flowering cactus), 2 pieces
     of crocodile leather, 5 jars of honey (an empty honey glass on a honey palm).
   - Shimun (Nykri Delta, 33758,31494,7): a lizard heart, 12 snake maws (scissors on snake maws), 5 vials of ink (an
     empty vial on a slain biting book under the library: "You can get Ink by using an empty liquid container on a
     dead Biting Book", TibiaWiki "Ink (Liquid)").
   - Tefrit (on the mountain south-west of Issavi, 33839,31693,5): 5 crab pincers, 20 pieces of honey palm bark (the
     bark peeler on a honey palm), 25 spiderweb clouds shreds (scissors on large spider webs: up to five per web, then
     20 minutes, BR), 15 wild desert roses (scissors on wild desert roses).
4. Kallimae, "mission", "yes": the Midnight Pilgrimage (5 messages): the omens are an owl resting in a tree, a sign of
   sun and sea in a basin of blood, a goanna bearing the symbol of Suon, a tree hit by an arrow and shedding blood.
   - The owl (by the small temple north of the Nykri Delta, 33817,31458,7): walking close to it (TibiaWiki): "You
     discover an owl resting in a tree. ..."
   - The bleeding tree (a sequoia trunk in the western Green Belt, 33862,31616,7): walking close to it (BR): "You
     discover an arrow sticking in a tree. ..."
   - The Sun-Marked Goanna (east of the Southern Steppe, TibiaWiki 33912,31679,7): its hide (always in its loot).
   - The basin filled with blood (catacombs, 33865,31442,9): with no ring worn, the Symbol of Sun and Sea into the ring
     slot ("You find a golden symbol at the bottom of the blood-filled basin."): "not required for the quest but you
     cannot take it anymore after delivering this mission" (TibiaWiki).
5. Kallimae, "mission", "yes" (the owl and the tree seen, the hide carried): she takes the hide and gives the Blue and
   Golden Cordon (2 messages).

### The Boards that Mean the World (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Kilmaresh Quest")

1. After Fafnar's Wrath (TibiaWiki BR: Midnight Rituals, The Boards that Mean the World and The Revenge of the Ogres "em
   qualquer ordem" after it; TibiaWiki "Sculptor Apprentice": "only after finishing Fafnar's Wrath"; before it Alyxo says
   Eshaya's request comes first, CipSoft's transcript), the medusa Alyxo at the Seaside Theatre, north-east of the depot
   (33941,31465,7): "mission" (10 messages), "yes": the ballads of a guest play summoned three demons into the steppe;
   kill them discreetly.
2. The demons (bosses): Mozradek in a tomb east of Alyxo (33955,31467,7), down and through the crack at 33943,31450,8;
   Bragrumol in a cave on the Central Steppe under an Ancient Sepulchre (33793,31597,7); Xogixath in a tomb on the Nykri
   Delta under an Ancient Sepulchre (33796,31478,8), with two crypt wardens and a sphinx.
3. Alyxo, "mission", "yes": she thanks and asks three favours (3 messages), reported one by one at their words
   (TibiaWiki: "fafnar cultists", "small tortoise", "lyre", then "mission"):
   - **300 Fafnar cultists**: only Priestesses of the Wild Sun and Burning Gladiators count (TibiaWiki); in a group a
     kill counts only for the one who did the most damage (TibiaWiki BR). "Fafnar cultists" when done.
   - **The stolen lyre**: Moe, "lyre" (2 messages): he hid it in a forgotten burial chamber under an old tomb west of the
     Suon shrine at the coast; the sealed door there opens only for those he told (TibiaWiki BR: "você só conseguirá
     passar pela porta selada após falar com o NPC Moe"). The tomb at 33791,31478,7, its sepulchre, a hidden hole at
     33796,31472,8, the sealed door; the Ivory Lyre in a bag on the floor. Black Bert also sells an Ivory Lyre (50,000
     gold). Alyxo, "lyre".
   - **A special present** for her beloved Narsai: a Small Tortoise (young and adult goannas, a net on the water; BR also
     names a nest south of Issavi). Alyxo, "small tortoise". A second one she petrifies for the player: the Small
     Petrified Tortoise.
4. Alyxo, "mission", "yes": the Sunray Emblem (2 messages) and free admission to the Seaside Theatre.
5. The achievement Sculptor Apprentice: give her a small tortoise, a calamary, a scared frog, a scorpion and a bat
   (TibiaWiki). The Net (Fishing) (tool shops, 50 gold) catches a calamary or a small tortoise on the water, a scorpion or
   a bat on the creature, each "after several attempts" (TibiaWiki's item pages and their messages); scared frogs drop
   from goannas.

### A Shark in Need (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Kilmaresh Quest" and "Ninev")

Optional: it "não afeta o andamento da quest" (TibiaWiki BR); no other mission is needed first.

1. Ninev, priestess of Bastesh in the temple in the south-west of Issavi (a bathhouse, 33868,31527,7): "shark" (2
   messages), "yes": a sea serpent wounded the shark in her pool; she needs a healing salve that resists salt water.
2. A book in a tomb in the cemetery north of the city (TibiaWiki BR 33853,31431,9) holds the Recipe ("To make a salve or
   balm waterproof, the use of lanolin, or wool fat, proved to be the best practice."), to be had only during the
   mission (TibiaWiki BR).
3. The Box with Balm: the ashes by the cemetery, north of the boat's exit (TibiaWiki 33878,31439,7; BR 33878,31440,7).
4. Greasy Wool: the Ritual Scissors on a live sheep (TibiaWiki BR; TibiaWiki says "Scissors", but 15.11 has no other
   scissors); it may fail and the sheep run off (BR). Sheep graze west of the Nykri Delta (33758,31498,7).
5. The wool used with the box: the Box with Waterproof Balm.
6. Ninev, "mission" (or "help", her page), "Did you find the cure?", "yes": she takes the balm and gives the Golden Sea
   Horse Figurine; "no": "It is suffering! Please hurry!" (her page).

### Aspiring Oracle (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Kilmaresh Quest"; TibiaWiki "Taya")

Since 12.70 (the Summer Update 2021); no other mission is needed first.

1. Taya, a cleric near the small temple of the Nykri Delta (TibiaWiki 132.23,122.232 = 33815,31464,7; BR's walkthrough
   33815,31463,7): "oracle" (3 messages), "yes": she would join the Circle of the Midnight Flame; ask Narsai.
2. Narsai (the garden south of the central square): "oracle" (5 messages): the Eye of Suon; its eye-shaped frame in the
   Salt Caves under the Green Belt (Bashmu), its red gem in the ruins of the Old Empire under Krailos (by ship, or the
   secret tunnel in the Ruins of Nuur behind a sealed door).
3. The frame: a floating barrel in the Salt Caves (BR 34018,31672,8; out of the south exit, down at 33970,31652,7), used.
4. The gem: a sarcophagus in the Krailos Ruins (BR 33545,31554,9; the ruins' entrance 33580,31585,7), used: "You have
   found a red gem." (BR's screenshot "Kilmaresh Oracle 1-4"); nightmares, nightmare scions and undead gladiators there.
5. The gem used on the frame: the Eye of Suon (an amulet): "You put together the bright red gem and the golden frame.
   The Eye of Suon is restored." (TibiaWiki's spoiler).
6. Narsai, "oracle" (4 messages): the sacramental wine and an old parchment that names seven Anuma: Nasramet, Zabaya,
   Anunit, Nesertis, Kematef, Yaeta and Rimush (TibiaWiki's item page).
7. The wine used near each of their statues, the Eye worn (TibiaWiki's spoiler: "use the Sacramental Wine near each
   statue"; the wine has no "use with" in the client): at each "You pour out the sacramental wine in front of Kematef's
   statue." (the spoiler gives all seven: "Nesertis' statue", the others "'s"); without the Eye a red animation, the
   ritual fails (BR); where none of the seven stands "Sacrificing the wine here will not bestow the blessing of any
   Anuma on the amulet." (BR). The statues: Kematef 33933,31477,3 (the High Gardens), Nesertis 33947,31526,7 (the south
   exit), Anunit 33741,31505,8 (a tomb), Yaeta 33896,31438,9 (the catacombs), Zabaya 33854,31480,7 (the cemetery),
   Nasramet 33848,31579,7 (the Central Steppe), Rimush 33836,31714,10 (the Ruins of Nuur). After the seventh the wine is
   gone.
8. Narsai, "oracle": "You offered all the sacrifices. ..." (the spoiler). Taya, "oracle" (3 messages): she takes the Eye
   and sees Enusat the Onyx Wing, a black manticore in a tomb under the Central Steppe (BR 33795,31551,7; with two
   sphinxes and two crypt wardens; he attacks from a distance). The kill counts for whoever did the most damage (BR).
9. Taya, "oracle": "You killed the Onyx Wing! ..." and the Sun Mosaic in three parts (BR).

### Wanted (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Kilmaresh Quest"; TibiaWiki "Citizen of Issavi Outfits Quest/Spoiler")

Since 12.70; no other mission is needed first (no source names one).

1. Eshaya (north of the market, one floor up), "wanted" (3 messages: four suspects, Amenef, Neferi, Petaris, Hetai),
   "yes" (2 messages: one might be innocent; ask Kallimae).
2. Kallimae, "wanted" (6 messages): a ritual shows the past: a golden hand mirror blackened over a fire, the soot
   scratched off in front of the Benevolent King's statue on the shrine of Suon north-west of Issavi while wearing an
   ivory mask.
3. The ivory mask: Fafnar's Wrath's (the library's ankh mosaic with a small emerald; again when lost, 1e0a9866).
4. The mirror: an ornate case in a small room in the east of the Ruins of Nuur (BR 33861,31712,10; the spoiler's mark
   33860,31715,10; BR's screenshot "Kilmaresh Wanted 1-3": the case in the room's north-east corner).
5. The mirror used on a fire bowl in Issavi (the spoiler) or any lit wall lamp or fire bowl (BR): the blackened hand
   mirror.
6. On the shrine of the Nykri Delta (BR 33811,31463,7, up its stairs), the ivory mask worn, a secret agent tool or an
   obsidian knife (the spoiler) or a kitchen knife (BR) used on the blackened mirror: "A young woman's face appears in
   the mirror and a voice seems to whisper into your ear: 'Petaris is innocent.'" (the spoiler). Without the mask or
   anywhere but on the altar the soot is lost: blacken it again (the spoiler). BR's screenshot "Kilmaresh Wanted 1-6":
   the player right in front of the statue of Suon.
7. Eshaya, "wanted": "Good to know that Petaris is innocent. ..." (BR, the spoiler).
8. The three outlaws, each in a room of its own, killed alone (the spoiler): Neferi the Spy (the portal near Issavi's
   boat, BR 33887,31477,6), Sister Hetai (the catacombs' centre, BR 33883,31467,9), Amenef the Burning (the Ruins of
   Nuur's south, BR 33819,31772,10).
9. Eshaya, "wanted": "Well done! ... Please take these robes. ..." (BR): the basic Citizen of Issavi outfits.
10. The addons (TibiaWiki "Citizen of Issavi Outfits Quest/Spoiler"): the Eye-Embroidered Veil used: "You are now allowed
   to wear an eye-embroidered veil together with your robes of an Issavi citizen!"; the Tagralt-Inlaid Scabbard used:
   "You are now allowed to wear a tagralt blade veil together with your robes of an Issavi citizen!"; both: the
   achievement Citizen of Issavi. Both items drop from the three outlaws (TibiaWiki's item pages).

### The Regalia of Suon, the Gryphon and Sun and Sea (TibiaWiki "Kilmaresh Quest/Spoiler", "The Regalia of Suon", "Gryphon (Mount)", "Sun and Sea"; TibiaWiki BR "Kilmaresh Quest")

1. The four parts: the Sun Medal (Fafnar's Wrath), the Blue and Golden Cordon (Midnight Rituals), the Sunray Emblem (The
   Boards that Mean the World), the Golden Bijou (The Revenge of the Ogres).
2. Yonan (Issavi's market, south of the depot), "the regalia of suon" (2 messages: "You have all parts of the famous
   Regalia of Suon! ...", "As you have all four pieces, I could combine them into the full insignia. Shall I do this for
   you?"), "yes": "Well then, let me have a look." (the spoiler's transcript; BR "Hi - The Regalia of Suon - Yes"): The
   Regalia of Suon (34.00 oz, marketable, TibiaWiki).
3. The Regalia used on a gryphon (the Kilmaresh Mountains) by a player wearing the gryphon mask (Fafnar's Wrath's mask
   of the "One last favor"): the Gryphon mount and the achievement Gryphon Rider. The gryphon's answers (TibiaWiki "The
   Regalia of Suon"): failed "The gryphon flew off." and "The gryphon rejects your gift."; succeeded "The gryphon will now
   accompany you as a friend and ally."
4. Eshaya and Narsai greet a gryphon rider "I feel honoured to speak to a gryphon rider!", Kallimae and Taya "A gryphon
   rider! What a rare honour!" (the spoiler's transcripts).
5. The achievement Sun and Sea (grade 2, 5 points): "Obtainable by completing the first 5 missions of Kilmaresh Quest"
   (TibiaWiki "Sun and Sea"); TibiaWiki BR: after the four missions that give the Regalia's parts.

### The Nykri River Shortcuts (TibiaWiki "Kilmaresh Quest/Spoiler", "Shortcuts"; TibiaWiki BR "Kilmaresh Quest", "Nykri River Shortcuts"; TibiaQA 25926)

1. "After completing all missions of the quest you'll be allowed to use the two shortcuts near Issavi to the hunting
   grounds" (the spoiler): from the Nykri Delta (its map link 33809,31506,7: the boat's bow) to the Ruins of Nuur (its
   link 33777,31710,7, a stone jetty with no boat on CipSoft's satellite view: the area, not the square), and from south
   of Issavi (33891,31568,7: the boat's bow) to the Salt Caves (33917,31656,7). TibiaWiki BR: start 33809,31504 and
   33890,31566 (the banks by the bridges), arrival 33784,31684 (by the Ruins of Nuur's bridge) and 33917,31655 (the Salt
   Caves' bridge); its list of missions has six, without A Shark in Need.
2. TibiaQA 25926 (2021, edited 2021-08-01): "you can simply use the boat from one point to another"; "All of the boats
   are protection zone and you can use them both ways"; its 2023 note: "you need to complete ALL mission from Kilmaresh
   Quest". Ours: all seven missions (the spoiler and TibiaQA).
3. The boats are small boats of four parts and a sail, each beside a rope bridge from the bank. CipSoft's 15.11 minimap
   (`client/assets/minimap-*`) shows the bridges' colour (129) at 33809,31505, 33783,31683, 33891,31567 and 33917,31655,
   water (51) under the boats; its satellite view (`client/assets/satellite-16-*`, 2 pixels a square) shows the four
   boats: 33809-33812,31506 and 33782-33785,31682 and 33891-33894,31568 lying west-east, 33916,31653-31656 north-south
   (bow 1755, a middle part with the sail 1757 and 1765, a middle part 1758, stern 1759: matched part by part on the
   averages of the client's own sprites; the sail on the second square, whose top-left quarter falls on 33915,31653).
4. Ours: a part or sail of one of the four boats used with all seven missions done puts the player on the bridge beside
   the partner boat (33783,31683; 33809,31505; 33917,31655; 33891,31567), a teleport effect there; before that "You
   cannot use this object." (the engine's; no source gives other words). Our map's boats are no protection zones (Lua
   cannot make one): a player who attacked another, who could not step on to a real boat's bridge, is refused with the
   engine's "You can not enter a protection zone after attacking another player."

### The Revenge of the Ogres (TibiaWiki "Kilmaresh Quest/Spoiler"; TibiaWiki BR "Quest:Kilmaresh Puzzle")

1. Saideh stands behind the waterfall in the Kilmaresh Mountains (33844,31638,7). "mission", "yes".
2. Through her door (a quest door), north and down the stairs into the ogres' cave (floor 8). The Wooden Cage Key lies
   in a box beside a fire pit on the west side ("You have found a wooden cage key."); with it, south-east, the cage
   gate (33835,31666,8): the key opens it for good and is used up ("you'll gain permanent access but the key will be
   destroyed"; TibiaWiki BR: each player needs a key of their own).
3. Down the only stairs into the crypt (floor 9): six tests. Every wrong guess after the first sends the player back to
   the first test; a wrong first test throws the player out of the crypt ("to the surface of the Green Belt"; BR: "out
   of the cave, among the creatures, near the waterfall").
   1. *What is your vocation?* Four teleports under a bone club, a snakebite rod, a crossbow and a wand of inferno: the
      player's own vocation's. (Real Tibia 15.01 fixed the test for monks, "not completeable for monks"; how is not
      recorded.)
   2. *Trails of Blaze.* Three basins light and go out; the teleport for the number of lit basins, 0-3 from left to
      right.
   3. *Mummies in the Dark.* Behind glass, two mummies walk over four black stripes; a teleport works while a mummy
      stands on its stripe.
   4. *Pathway of Ever Changing Knowledge.* Four rows of tiles; south of them four tiles (they change every 7-8
      seconds, BR) show the safe kind for each row, the first for the nearest row. Then "open the door to your left"
      and, just north, a door to open for a shortcut that skips tests 1-4 next time.
   5. **The Scorpion Grave**, between two scorpions: its left side ("The grave is empty. Nothing than gaping void.",
      BR's picture) moves the mission on; its right side burns 50% of the health as fire damage. **Saideh's mission
      needs only tests 1-4 and the grave.**
   6. *The More You See the Less You Fear.* Two rectangles of four kinds of tiles change every 10 seconds (BR); the
      teleport standing on the kind there is most of. Then a door to open for a shortcut.
   7. *The Labyrinth of Ancient Melody.* Step on every sparkle once (green notes; twice: red notes); a lever on the west
      side starts over; the sealed door at the end opens when it is done. Past it, a door to open for easy access, and
      the stairs to the floor below: a hunting ground, and in its hall the grave Grave Danger sanctifies ("If you don't
      have this quest open you will not be allowed downstairs").
4. Back to Saideh, "mission": she wonders that the grave was violated and gives the Golden Bijou (and 20,000
   experience, BR).

## NPCs and Keywords

The NPCs' lines are CipSoft's as TibiaWiki BR records them (and CipSoft's own transcripts where noted), copied by
`deploy/n3/p0f_build.php` from `deploy/n3/src/kilmaresh/` (hashes in `SOURCES.txt` there) into
`data-otservbr-global/lib/quests/kilmaresh_lines.lua`.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Eshaya | 33916,31498,6 | greeting "Suon's and Bastesh's blessing, dear guest!"; "mission" by step: the offer, "yes" (5 messages), the empty house (2), the ring found, "Very good. ...", the proof (BR blocks 1-6); "ring of secret thoughts back", "theft", "ring" (BR blocks 4, 5); "wanted" by step: the offer (3 messages), "yes" (2), Petaris innocent, the reward (BR blocks 7-9); "midnight flame", "kallimae" and his farewell "May Suon and Bastesh guard your ways." (the spoiler); to a gryphon rider (the Gryphon mount) the greeting "I feel honoured to speak to a gryphon rider!" (the spoiler) | the mission: Title 1, Investigating 1; the audience only with the three shards in the bags; ours: while a step runs, "mission" repeats his own sentence that names what to do, and with every memory seen but a shard missing he asks for the three shards. Wanted: Wanted.Mission 1 at the "yes" (and the Kilmaresh entry); after the ritual Wanted.Mission 4; with the three outlaws the Citizen of Issavi outfits (both looktypes), Wanted.Mission 5; ours: between the steps a sentence of his request again ("... You could talk to Kallimae, ...", "Bring the rest of them to justice now."), silence to "no" and after the mission (TibiaWiki: Eshaya is male; this row said "her" until K11) |
| Ambassador of Rathleton | 33872,31490,3 | greeting "Greetings, friend."; "present" (BR); after it, "ring"/"present": "Thank you for again the beautiful ring!" (CipSoft's transcript) | takes the Ring of Secret Thoughts: Recovering 3 |
| Moe | 33910,31494,5 | greeting; "ring"/"thief"/"help": ten sphinx feathers; "feathers"; "ring" after the hour (BR blocks 1, 2); "thief" off the step: "Sorry, I'm busy. ..." (CipSoft's transcript); "lyre" (2 messages, BR block 3) | Moe 2, 3 (+1 h), 4: the charged ring into the bags or the step waits; ours: without the feathers and while he waits, a sentence of his own; a charged ring lost before the Empress's audience is given again, one an hour at most (a death in the Ambassador's Mind can take it, and only it leads there); "lyre" only while Alyxo's lyre is asked for and not given (Boards.LyreDoor 1: the sealed door opens); ours: nothing to "lyre" otherwise |
| The Librarian | 33872,31490,5 | greeting; "ring" (2 messages, BR); off the step "A Ring of Secret Thoughts is a powerful artefact." (CipSoft's transcript, for "ring / secret thoughts / shard / memory") | Moe 6, Memories 1; ours: he repeats his instructions while the memories are sought |
| Faloriel | 33909,31513,7 | greeting; "ring"/"hallucinogen": the offer, "yes": "Great. Here, take it." (BR) | a flask for 1000 gold while Memories is 1-5 (until the Empress's favour): the flask into the bags first, then the gold through the engine's own payment, whose result is checked (both or neither) |
| The Empress | 33870,31497,3 | greeting with the audience and the shards: 5 messages; after the five statues: 2 messages (BR) | takes the shards, gives the sceptre (Memories 6, Favor 1); the Sun Medal (Favor 11, Title 2); ours: "You have not been granted an audience, mortal being. Leave my palace!" and the palace's entrance (33887,31502,7) for anyone else, "Where is the proof of the Ambassador's treason, mortal being?" when the audience is granted but a shard is missing (no kick-out), and her request's two sentences about the statues while the favour runs |
| Saideh | 33844,31638,7 (TibiaWiki 132.52,123.150) | greeting -> "Hello, my name is Saideh. Once this was the entry of the crypt of our heroes. ..." + "Unfortunately hordes of ogres have hagged it. ..." (BR, quest page); "mission" -> "I would like you to visit the grave of our beloved hero Dayyan. ... Do you want to start this holy mission?", "yes" -> "Well, I appreciate that. Good Luck!"; after the grave: "mission" -> "The grave has been violated? ..." (3 messages); "job", "ogres", "hero", "dayyan", "help", "grave"; greeting -> "Welcome stranger!" (BR, Saideh's page) | the mission: Ogres.Mission 1; the report: the Golden Bijou into the bags (or the report waits), 20,000 experience, Ogres.Mission 3 |
| Kallimae | 33935,31484,5 | greeting "Suon's and Bastesh's blessing, dear guest!"; "mission" by step: the offer (6 messages), "yes"; "Could you already help Yonan, Tefrit, Shimun and Narsai?", "yes": the pilgrimage (5); "Did you already find all omens?", "yes": the reward (2) (BR blocks 1-3); to a gryphon rider the greeting "A gryphon rider! What a rare honour!" (the spoiler) | after Fafnar's Wrath only (Title 2, or OTServBR's Favor 11/12); the members told (their keys 1); the pilgrimage (Rituals.Mission 2, Nine.Owl 1); takes the hide, gives the cordon into the bags (Rituals.Mission 3, Eleven.Basin 2); ours: "yes" without what a step needs brings a sentence of her own lines (the four's names, "Find the owl and the tree, ...", "Bring me the goanna's hide and the sign of sun and sea."); silence before Fafnar's Wrath and after the pilgrimage. Wanted: "wanted" (6 messages, BR block 4) once Eshaya asked, Wanted.Mission 2; ours: her last sentence again while the ritual waits |
| Yonan | 33922,31513,7 | greeting "Greetings, dear guest! I'm looking forward to trade with you."; "mission", "ritual", "yes" (BR blocks 1, 2); "the regalia of suon" (2 messages), "yes": "Well then, let me have a look." (the spoiler's transcript; CipSoft's own, s2ward's Yonan.txt, is empty) | his list (31715) and the enchanted pick (31613), both into the bags or neither; his ingredients taken only all together; ours: "yes" without them repeats the first sentence of his question; the list and pick again when lost. The Regalia of Suon (any word with "regalia"): his offer with the four parts carried; at the "yes" the Regalia into the bags first, then the four parts taken (when it does not fit, the engine's reason and nothing taken); ours: "Only with all four parts of the Regalia of Suon could I combine them into the full insignia." without them, silence to anything but "yes" after the offer |
| Narsai | 33913,31530,7 | greeting "Greetings, dear guest!"; "mission", "ritual", "yes" (BR blocks 3, 4); "oracle" by step: the Eye of Suon (5 messages), the wine (4) (BR blocks 1, 2), "You offered all the sacrifices. ..." (the spoiler); her farewell "Farewell, friend." (the spoiler); to a gryphon rider the greeting "I feel honoured to speak to a gryphon rider!" (the spoiler) | her list (31717); her ingredients as Yonan's; the Aspiring Oracle: Oracle.Mission 2; with the Eye carried the wine and the parchment into the bags (both or neither), Oracle.Mission 3; ours: "oracle" without the Eye repeats "Find the two parts and combine them...", during the sacrifices "If you bring all sacrifices the Eye of Suon will awake." and a new wine when none is carried; the oracle's word is heard before her Midnight Rituals words |
| Shimun | 33758,31494,7 | greeting "Bastesh's blessings, dear guest!"; "mission", "ritual", "yes" (BR blocks 1, 2) | his list (31714); five vials of ink (empty vials do not count) |
| Tefrit | 33839,31693,5 | greeting "Greetings, traveller! May Bastesh bless you."; "mission" (2 messages), "ritual", "yes" (BR blocks 1, 2) | her list (31716); her trade window unchanged |
| Ninev | 33871,31528,7 (TibiaWiki 132.76,123.39) | greeting "Bastesh's blessing, dear guest!"; "shark" (2 messages), "yes"; "mission" -> "Did you find the cure?", "yes" (BR blocks 1, 2); her page: "help" (the same question), "no" -> "It is suffering! Please hurry!", her farewell "May Bastesh guard your dreams." and 29 plain topics | Shark.Mission 1 at the "yes"; the report: the figurine into the bags first, then the balm taken (or the figurine back), Shark.Mission 2; ours: "shark" while the mission runs and "yes" without the balm repeat her request's sentence ("What I need is a healing salve that resists salt water."), silence after the mission; her temple services stay (OTServBR's template of a Thais priest: healing, the twist of fate, the adventurer's stone; TibiaWiki: every temple NPC gives the last two), and their walk-away line |
| Taya | 33815,31464,7 (TibiaWiki 132.23,122.232; new: OTServBR had no Taya) | greeting "Suon's blessing!"; "oracle" by step: the offer (3 messages), "yes"; the Eye blessed (3); Enusat killed (BR blocks 1-3); her farewell "May Suon bless your path with his light." (the spoiler); her three sounds (TibiaWiki "Taya"); to a gryphon rider the greeting "A gryphon rider! What a rare honour!" (the spoiler) | Oracle.Mission 1 at the "yes" (and the Kilmaresh entry); with the Eye at step 4 she takes it, Oracle.Mission 5; the reward at step 6: the three parts of the Sun Mosaic into the bags (all or none), Oracle.Mission 7; ours: between the steps her request's sentence again ("Ask Narsai in Issavi about it. ...", "Please, find and kill him ..."), silence without the Eye at step 4, to "no", and after the mission; her walk-away line her farewell; her look matched to TibiaWiki's sprite on the client's own sprites (outfit 1199, 114/0/68/79, every frame exact) |
| Alyxo | 33941,31465,7 | greeting "Greetings, dear art lover! Welcome to the Seaside Theatre!"; "mission"/"demon"/"help"/"quest"/"task" before Fafnar's Wrath: Eshaya first (2 messages, CipSoft's transcript); "mission" by step: the offer (10), "yes" (2); "Did you already find Xogixath, Bragrumol and Mozradek? ...", "yes" (3); "fafnar cultists"; "lyre"; "small tortoise"; "Have you been successful with the tasks I asked you to complete?", "yes" (2) (BR blocks 1-6); her farewell and 51 plain topics (CipSoft's transcript; "time" says the game's time) | after Fafnar's Wrath (Title 2, or OTServBR's Favor 11+); the demons' keys 1; Boards.Mission 2 and the cultists counted from 0; the favours' bits; the Sunray Emblem into the bags (or the report waits), Boards.Mission 3, once; the animals' bits and Sculptor Apprentice; the highlighted words of her lines in braces as our NPCs ({Fafnar cultists}; "a precious and important object" and "special present" left plain: no answer is recorded for them); ours: "yes" without the demons repeats their names (her own sentence), an open favour's word or "yes" without it repeats that favour's sentence from her request, the gifts' thanks are her tortoise thanks' first two sentences, "Here is your small petrified tortoise.", nothing after the emblem; the mission's words are heard before her topics (the keyword handler would answer "fafnar" before "fafnar cultists"); not built: her Royal Costume donation (P1-E) |

## Quest Log

No source records CipSoft's texts (TibiaWiki has none; searched for every mission name). Ours, short and in the present
tense (owner to confirm); the quest's name "Kilmaresh" (the catalog drops "Quest", as for Grave Danger: an assumption).

| Mission | Value | Text |
|---|---|---|
| Fafnar's Wrath | 1 (by step) | the step's instruction (`Kilmaresh.Fafnar.questLog`): the house, Eshaya, the ring, the present, the thief, the librarian, the Temple of Bastesh ("Memories seen: n/3"), Eshaya, the audience, the statues ("Statues blessed: n/5", "Masks found: n/4") |
| | 2 | You exposed the Ambassador of Rathleton and saved Issavi from the cultists' earthquake. The Empress gave you the Sun Medal, one of the four parts of the Regalia of Suon. |
| Gifts for Moe | 2 | Moe will steal the Ring of Secret Thoughts back from the Ambassador if you bring him ten sphinx feathers. |
| | 3 | Moe has the feathers and waits for a good moment to steal the ring. Come back to him in an hour. |
| | 4 | Moe stole the Ring of Secret Thoughts back from the Ambassador for you. |
| Midnight Rituals | 1 | Help four members of the Midnight Flame with their yearly rituals: Yonan, Tefrit, Narsai and Shimun. Ask each of them for a mission. ("Members helped: n/4") |
| | 2 | The Midnight Pilgrimage: find the owl resting in a tree and the tree that bleeds, and bring Kallimae the hide of the goanna that bears the symbol of Suon. The sign of sun and sea lies in a basin of blood. ("Omens seen: n/2") |
| | 3 | You completed the Midnight Pilgrimage. Kallimae gave you the Blue and Golden Cordon, one of the four parts of the Regalia of Suon. |
| The Boards that Mean the World | 1 | Alyxo of the Seaside Theatre asked you to kill three demons that the ballads of a play summoned into the steppe outside Issavi: Xogixath, Bragrumol and Mozradek. ("Demons killed: n/3") |
| | 2 | Alyxo asked three favours of you. Tell her of each one when it is done, then ask her for the mission. (the cultists "n/300" or "reported", with which creatures count; her ivory lyre "brought back"/"not yet"; a small tortoise as a present for Narsai "given"/"not yet") |
| | 3 | You did all Alyxo asked of you. She gave you the Sunray Emblem, one of the four parts of the Regalia of Suon. |
| A Shark in Need | 1 | Ninev, priestess of Bastesh in the temple of Issavi, looks after a shark a sea serpent wounded. She needs a healing salve that resists salt water. A book in a tomb in the cemetery north of the city holds a recipe. |
| | 2 | You brought Ninev a box with waterproof balm for the wounded shark in the temple of Issavi. She gave you the Golden Sea Horse Figurine. |
| Aspiring Oracle | 1 | Taya, a cleric of the Nykri Delta, dreams of joining the Circle of the Midnight Flame. She asked you to find an artefact that grants true seeing. Narsai in Issavi may know more. |
| | 2 | Narsai told you of the Eye of Suon: its eye-shaped frame lies in the Salt Caves underneath the Green Belt, its red gem in the ruins of the Old Empire underneath Krailos. Combine them and return to Narsai. |
| | 3 | Wear the Eye of Suon and pour out Narsai's sacramental wine in front of the statues of the seven Anuma named on her parchment. ("Sacrifices: n/7") |
| | 4 | The Eye of Suon is blessed. Tell Taya the good news and bring her the Eye. |
| | 5 | With the Eye of Suon, Taya saw Enusat the Onyx Wing, a black manticore who threatens the steppe villages. Kill him: he might dwell in one of the old tombs underneath the steppe. |
| | 6 | You killed Enusat the Onyx Wing. Tell Taya. |
| | 7 | Taya became an oracle, and the steppe villages are safe from Enusat the Onyx Wing. She gave you a Sun Mosaic in three parts. |
| Wanted | 1 | Eshaya of the Sapphire Blade is looking for four suspects: Amenef, Neferi, Petaris and Hetai. One of them might be innocent. Kallimae of the Midnight Flame might know more. |
| | 2 | Kallimae told you of a ritual: blacken a golden hand mirror over a fire, then scratch the soot off in front of the statue of Suon on the shrine of the Nykri Delta while wearing an ivory mask. |
| | 3 | The mirror showed you that Petaris is innocent. Tell Eshaya. |
| | 4 | Bring Amenef, Neferi and Hetai to justice. Each of them hides in a chamber of their own. Outlaws: n/3. |
| | 5 | You helped the Sapphire Blade to bring the outlaws to justice. Eshaya allowed you to wear the robes of an Issavi citizen. |
| The Revenge of the Ogres | 1 | Saideh, behind the waterfall in the Kilmaresh Mountains, asked you to visit the grave of the hero Dayyan in the crypt below. Ogres have taken the crypt. |
| | 2 | Dayyan's grave is empty. Tell Saideh what you found. |
| | 3 | You told Saideh that Dayyan's grave had been violated. She gave you the Golden Bijou, one of the four parts of the Regalia of Suon. |

## Items and Positions

The Revenge of the Ogres, checked on our map with `tools/mapaudit` (DUMPBOX 33760,31585 - 33870,31690, floors 7-10) and
pictured with the client's own sprites against TibiaWiki's and TibiaWiki BR's screenshots.

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| Saideh's door | 5289 (quest door) | 33845,31635,7 | aid = Ogres.Mission (46930) | open once her mission is taken; had no action id: sealed for everyone |
| Wooden Cage Key's box | 2469 (box) | 33768,31623,8 | uid 57530 (ItemUnique), aid 100 (immovable) at startup | gives the key; our map's box could be carried off |
| Wooden Cage Key | 31379 (multi-use) | | | used on the cage gate |
| Cage gate | 5287 (quest door) | 33835,31666,8 | aid = Ogres.CageGate (46931) | the key opens it for good |
| Test 1 teleports | 1949 | 33829 / 33831 / 33833 / 33835, 31642, 9 | aids 57531-57534 (knight, druid, paladin, sorcerer) | under the bone club 3337, snakebite rod 3066, crossbow 3349, wand of inferno 3071 (at y 31639) |
| Test 2 basins | 2114 unlit / 171 lit | 33830 / 33832 / 33834, 31628, 9 | | missing on our map: placed at startup, change every 5 s (ours) |
| Test 2 teleports | 1949 | 33829-33835 (odd x), 31630, 9 | aids 57539-57542 (0-3 lit) | |
| Test 3 teleports | 1949 | 33829-33835 (odd x), 31620, 9 | aids 57535-57538 (stripes 1-4) | |
| Test 3 stripes | 410 (black marble floor) | x 33825-26, 33829-30, 33833-34, 33837-38; y 31623-31626 | | the map's two mummies spawn at 33829,31624 and 33834,31624 |
| Test 4 rows | grounds 416 dark, 417 brown, 418 orange, 423 light | x 33829-33835 (odd), y 31612 (row 1), 31610, 31608, 31606 | position step-ins | every row in the same order on the map, stone blocks between |
| Test 4 indicators | 31317-31320 (the same four kinds) | 33829-33835 (odd), 31616, 9 | | behind cords; change every 8 s (BR: 7-8) |
| Door after test 4 | 31568 (quest door) | 33824,31603,9 | aid = Ogres.PathDoor (46932) | opens from either side |
| Shortcut door (Scorpion Grave room) | 9567 (quest door) | 33824,31596,9 | aid = Ogres.ScorpionShortcut (46933) | opens from the room (west), then from both sides; had aid 65535 |
| Scorpion Grave | 31668 left, 31669 right | 33811,31598,9 and 33812,31598,9 | position actions | missing on this floor of our map (a copy stands sealed inside the shrine's walled base below): placed at startup; it cannot be walked on, so its squares, listed in `StartupItems` (`lib/quests/kilmaresh.lua`), keep their Actions by square (the quest audit's `pitfall-position-action`, lesson L63) |
| Test 5 board | 31298/31311 black, 31299/31313 grey, 31300/31312 cream, 31301/31314 wood | x 33787-90 and 33794-97, y 31616-31623 (64 squares) | | changes every 10 s, one kind always ahead (17-19 of 64, the others 15-16: ours) |
| Test 5 teleports | 1949 | 33792, 31617 / 31618 / 31620 / 31621, 9 | aids 57545-57548 | on white marble (cream), black marble, stone tile (grey), wooden floor; the first had a map destination (the first test's landing), cleared at startup |
| Shortcut door after test 5 | 9558 (quest door) | 33792,31627,9 | aid = Ogres.BoardShortcut (46934) | opens from the south (where the right teleport lands, 33792,31629,9); had aid 65535 |
| Test 6 sparkles | 25181 on 425 | 22 doorways of the 5 x 3 rooms (x 33799-33819, y 31660-31672) | position step-ins | every room has an even number of doorways: one walk passes all |
| Test 6 lever | 9110 / 9111 | 33794,31665,9 | position action | starts the test over |
| Sealed door | 9558 (quest door) | 33812,31655,9 | aid = Ogres.LabyrinthSolved (46938) | open once every sparkle was stepped on once; had aid 65535 |
| Stair room's door | 9567 (quest door) | 33817,31651,9 | aid = Ogres.LabyrinthShortcut (46935) | opens from the stair room (west); had aid 65535 |
| Grave hall doors (floor 10) | 9558 (quest doors) | 33812,31639,10 (south), 33812,31613,10 (north) | aid = GraveDanger.Questline (46851) | the south one was set already; the north one had no id |
| Grave Danger's grave | 31104/31105/31108/31109 (ancient sarcophagus) | 33813-33814, 31624-31625, 9 | (grave_danger_quest/actions_grave_sanctify.lua) | on the shrine's raised platform: the hall's stairs at 33812-33814,31628,10 climb to it (TibiaWiki BR's picture) |
| The first test's landing | | 33822,31645,9 | | every later wrong guess lands here (our map's own teleport at 33792,31617 led here) |
| Outside, after a wrong first test | | 33850,31655,7 | | ours: the river bank where players swim to the waterfall (BR: 33849,31655,7) |

Fafnar's Wrath (startup tables and our map; the masks' and statues' items carry their unique ids from
`startup/tables/item.lua`):

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The Ambassador's door | 31568 (quest door) | 33959,31501,4 | aid = Second.Investigating | open from the mission on |
| Pile of scrolls, half burnt scroll, torn paper | 31364, 31365, 644 | 33955,31502,4; 33955,31501,3; 33956,31504,3 | uids 40029-40031 | the clues (Second.Clues bits 1, 2, 4) |
| The roof | ground | 33955,31503,2 | aid 50307 (`startup/tables/tile.lua`) | ends the search |
| Urmahlullu's lever | 8911 | 33917,31626,8 | uid 9545 | the boss room (BossLever) |
| Ring of Secret Thoughts, charged | 31263, 31306 | | | the present; the memories |
| Sphinx Feather | 31437 | | | ten for Moe |
| Flask of Hallucinogen | 31350 | | | drunk in the temple (centre 33865,31533,7) with the charged ring worn |
| Mirror neurons | 31349 | 33899,31643,9 and 33936,31647,9 | uids 57505, 57506 | between the mind's two sides |
| Memory shards | 31354 blue, 31355 violet, 31356 green | | | earworm loot; each once on the Memory Enlightener (31357, uid 57507, 33914,31639,9) |
| Energy fields | 2126 | 33915,31635 / 33920,31638 / 33909,31642 / 33916,31642, 9 | aid 40004 | take a random shard |
| The mind's exits | 1949 | 33905,31636,9 and 33928,31638,9 | | to the temple (33871,31533,7) |
| Sceptre of Sun and Sea | 31414 | | | the five statues |
| Masks | 31369 gryphon, 31370 silver, 31371 ivory, 31372 mirror | the nest 33841,31682,3 (uid 40033), the palm 33780,31664,7 (40034), the sarcophagus 33793,31553,8 (40035), the ankh mosaic 33879,31490,6 (40032, a small emerald 3032) | doors keyed to Sixth.*Mask | the catacombs' doors (e.g. the ivory doors 33911,31496,9 and 33855,31496,9) |
| Statues of Fafnar | 31161, 31162 | 33854,31521 / 33879,31545 / 33891,31504 / 33853,31464 / 33874,31433, 9 | uids 40036-40040 | blessed with the sceptre |
| Sun Medal | 31573 | | | the reward |

Midnight Rituals (our map, checked with `tools/mapaudit`; the items' names from `data/items/items.xml`):

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The scissors' sarcophagus | | 33872,31446,8 and 33873,31446,8 | position action | the Ritual Scissors (31327) for whoever carries none while the mission runs |
| The peeler's crates | 2471 (crate), 2469 (box): the top one of each square | 33895-33897,31477,7 | uids 57518-57520 (`startup/tables/item.lua`) | the Bark Peeler (31328), the same way. By the crates' unique ids, not their squares: players can stand there, and with an Action by square a player standing there could use no potion, rune or food (Canary finds no Action for a carried item on such a square; lesson L63) |
| Lists | 31715 Yonan's, 31717 Narsai's, 31714 Shimun's, 31716 Tefrit's | | | given at "mission" |
| Enchanted pick | 31613 | | | on veined stones (30434-30443): a tagralt nugget (31333); three, then five minutes' rest |
| Plants | 30426 veldt flowers, 30422 snake maw, 30427 wild desert roses | the steppes | | the scissors: 31325, 31336, 31330 |
| Large spider webs | 12747-12762, 12765-12781 | | | the scissors: spiderweb clouds shreds (31339), five per web, 20 minutes after its last cut |
| Honey palms | 31375, 31376 | | | the bark peeler: honey palm bark (31329); an empty honey glass (31331): a jar of honey (31332) |
| Flowering cacti | 22298, 22299, 31377, 31378 | | | a hand auger (31334): a vial of cactus milk (31335) |
| Slain biting book | 28609, 28610 | the catacombs below the library | `items.xml` fluidsource ink | an empty vial: a vial of ink (2874, fluid 18) |
| The owl | 25507 (owl), 22293 (juniper tree) | 33817,31458,7 (the tree 33816,31459) | step-ins on the 24 squares around | seen during the pilgrimage |
| The bleeding tree | 30407 (sequoia trunk) | 33862,31616,7 | step-ins on the 24 squares around | seen during the pilgrimage |
| Basin filled with blood | 31432 | 33865,31442,9 | position action | the Symbol of Sun and Sea (31431) into an empty ring slot, once |
| Goanna Hide with Sun Symbol | 31428 | | | the Sun-Marked Goanna's loot (always) |
| Blue and Golden Cordon | 31572 | | | the reward |

The Boards that Mean the World (our map, `tools/mapaudit`; the client's flags from `client/assets/appearances-*.dat`):

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The lyre's sealed door | 9558 (quest door) | 33793,31474,9 | aid = Boards.LyreDoor (46946) | opens for those Moe told; had no action id: sealed for everyone, the lyre out of reach |
| The bag with the lyre | 2853 (bag) | 33792,31472,9, the closet behind the door | uid 57529 (`startup/tables/item.lua`, set by the audit fix 157c2335) | the Ivory Lyre (31447) once, for whoever Moe told while the favour is open ("You have found an ivory lyre.", ours; Boards.LyreDoor 2); else "It is empty." (ours); a lost lyre is Black Bert's to sell |
| Ivory Lyre | 31447 | | | for Alyxo; Black Bert sells one (50,000 gold) |
| Small Tortoise | 31445 | | | the present; goanna loot; the net |
| Small Petrified Tortoise | 31446 | | | a second tortoise, petrified by Alyxo |
| The other animals | 31486 calamary, 31488 scared frog, 31485 scorpion, 31487 bat | | | for Sculptor Apprentice |
| Net (Fishing) | 31489 ("use with" in the client) | | | the tool shops sell it (50 gold); one Action, An Ancient Feud's (cave rats), which hands the water, scorpions and bats to the Kilmaresh Quest; used on an adjacent square (that registration has no far use; unchanged) |
| Shallow water | 629-634, 4597-4602, 4609-4614 | Kilmaresh's sea | | the net's catches (the fishing rod's water ids without the special ones) |
| Sunray Emblem | 31574 (marketable) | | | the reward |
| The tortoise nest | | BR: 33857,31749,7 (item page) or 33841,31751,7 (quest page) | uid 57528 (registered, on no map item) | not on our map at either place: not built |

A Shark in Need (our map, `tools/mapaudit`; the client's flags):

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The book in the tomb | 2824 (book; the unique id keeps it in place) | 33853,31432,9 (TibiaWiki BR 33853,31431,9) | uid 57549 (`startup/tables/item.lua`) | the Recipe (31720) for whoever carries none during the mission ("You have found a recipe.", ours); otherwise the book as it was. Its square can be walked on: with an Action by the square, the potions, runes and food of a player standing there would do nothing (Canary finds no Action for a carried item on such a square), so it goes by the book's unique id |
| The ashes | 21818 (a container, empty on our map) on a campfire | 33878,31439,7 | position action | a Box with Balm (31726) for whoever carries neither box during the mission ("You have found a box with balm.", ours); otherwise they open as before |
| Ritual Scissors | 31327 ("use with") | the sarcophagus below the library (33872/33873,31446,8) | position action (the sarcophagus cannot be walked on) | from the sarcophagus for whoever carries none while Midnight Rituals or this mission runs (TibiaWiki BR's walkthrough of this mission sends players there); on a live sheep (no summon) during the mission: Greasy Wool (31725), one time in two (ours), else the sheep runs off (it leaves the world, ours) |
| Greasy Wool | 31725 ("use with") | | | used with the Box with Balm (which has no "use with" flag): the box becomes the Box with Waterproof Balm (31634), one wool used |
| Golden Sea Horse Figurine | 31911 | | | the reward |

Aspiring Oracle (our map, `tools/mapaudit`; the client's flags; TibiaWiki's item pages):

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The floating cask | 11516 (floating cask, on water) | 34019,31673,8 in the Salt Caves (TibiaWiki BR 34018,31672,8: our map's cask stands one square off) | uid 57521 (`startup/tables/item.lua`) | the eye-shaped frame for whoever Narsai told (Oracle.Mission 2 to 4) and carries neither the frame nor the Eye ("You have found an eye-shaped frame.", ours) |
| The Krailos Ruins' sarcophagus | 1994 + 1995 (a closed sarcophagus's two halves; the head a container, both unmovable) | 33544,31554,9 and 33545,31554,9 (TibiaWiki BR 33545,31554,9; our map had no sarcophagus in the ruins: placed at startup, `StartupItems`, it blocks its squares) | aid 57522, set when it is placed | the red gem the same way ("You have found a red gem.", BR's screenshot); for anyone else it stays shut: "The sarcophagus is empty." (ours, the masks' sarcophagi's words) |
| Red Gem | 36706 ("use with") | | | used on the frame (anywhere in the bags): the frame becomes the Eye of Suon, the gem is used up: "You put together the bright red gem and the golden frame. The Eye of Suon is restored." (TibiaWiki's spoiler) |
| Eye-Shaped Frame | 36707 | | | the Eye's other part |
| The Eye of Suon | 36708 (an amulet: the neck) | | | worn for the sacrifices; Taya takes it at step 4 |
| Sacramental Wine | 36601 (used; no "use with": the client offers none and the engine refuses one, lesson L66) | | | Narsai's (one more while none is carried during the sacrifices); used near one of the seven statues (on the player's floor, within two squares: ours) with the Eye worn: that statue's words from TibiaWiki's spoiler ("You pour out the sacramental wine in front of Kematef's statue."), that statue's bit, a blue sparkle (ours); without the Eye a red effect, nothing counts (BR); where none of the seven stands "Sacrificing the wine here will not bestow the blessing of any Anuma on the amulet." (BR); after the seventh the wine is gone |
| Old Parchment | 36586 | | | Narsai's; its text names the seven Anuma (TibiaWiki) |
| The seven statues | 30454 (Nasramet, Anunit, Nesertis, Yaeta), 30462 (Zabaya), 30463 (Rimush), 30465 (Kematef): "sphinx statue" (30454-30469) | Nasramet 33848,31579,7; Zabaya 33854,31480,7; Anunit 33741,31505,8; Nesertis 33947,31526,7; Kematef 33933,31477,3; Yaeta 33896,31438,9; Rimush 33836,31714,10 (BR's walkthrough; each found on our map there, each with squares to stand on beside it; the spoiler's marked places stand up to two squares off) | the wine's Action by the wine's id, which looks for a statue near the player (no Action on their squares) | Oracle.Statues, one bit each in the parchment's order |
| Sun Mosaic (Left, Middle, Right) | 36915, 36916, 36917 (10.00 oz each) | | | the reward |

Wanted (our map, `tools/mapaudit`; the client's flags; TibiaWiki's and TibiaWiki BR's object and item pages):

| What | Item id | Position | Our id | Does |
|---|---|---|---|---|
| The ornate case | 28522 (a container, not movable; items.xml had it as "unknown item": named "ornate case" now, TibiaWiki BR "Ornate Case"; matched to BR's picture on the client's own sprites, the shape exact) | 33862,31713,10, the north-east corner of the small room in the east of the Ruins of Nuur (BR 33861,31712,10 is the wall above; our map had no case there: placed at startup, `StartupItems`, it blocks its square). Three others stand on our map (31996,31981,13; 34007,31616,10; 33433,32142,4; 32828,32772,10 in the Iksupan Undercity, as BR's page says) | aid 57523, set when it is placed (also with a creature on the square: a girtablilu warrior spawns beside it) | the golden hand mirror while Eshaya's or Kallimae's word is the step and no mirror is carried ("You have found a golden hand mirror.", ours); for anyone else it stays shut: "The ornate case is empty." (ours). It takes nothing: a move into it (a Browse Field window would allow one) is refused (`sealed_containers.lua`, as for the Aspiring Oracle's sarcophagus) |
| Golden Hand Mirror | 36875 ("use with") | | | used on a fire bowl (30965, 31283) or any lit wall lamp (the eighteen ids items.xml names so; Issavi's streets have 2910, its catacombs 30961 and 31158): the blackened hand mirror, a puff of smoke (ours; no words recorded) |
| Blackened Hand Mirror | 36876 ("use with") | | | a kitchen knife (3469), an obsidian knife (5908) or a secret agent tool (9594, 9596, 9598) used on it, carried or on the floor (their own scripts hand it over: `onUseKitchenKnife`, `toolgear.lua` before its chain, `skinning.lua`): the soot comes off (the golden mirror again); on the altar with the ivory mask on the head while the ritual is the step: the vision (the spoiler's message), then Wanted.Mission 3 |
| The altar | | 33809-33811 x 31459-31461, floor 6: the squares in front of the statue of Suon (30616 at 33810,31458,6) inside the red border of the shrine's top (BR's screenshot) | | where the ritual counts (ours: those nine squares) |
| Ivory Mask | 31371 (worn: the head) | | | Fafnar's Wrath's (again when lost) |
| Eye-Embroidered Veil, Tagralt-Inlaid Scabbard | 37003, 37002 (marketable; the three outlaws' loot) | | | used: the first, the second addon (the outfit items' script, `data/scripts/actions/items/usable_outfit_items.lua`; after the base outfits, premium); both: the achievement Citizen of Issavi |

The Regalia of Suon (items.xml; the client's flags; TibiaWiki's item pages):

| What | Item id | Does |
|---|---|---|
| Blue and Golden Cordon, Sun Medal, Sunray Emblem, Golden Bijou | 31572, 31573, 31574, 31575 (8.50 oz each; marketable, "use with") | the four parts Yonan joins |
| The Regalia of Suon | 31576 (34.00 oz as TibiaWiki gives it: items.xml had 8.50; marketable, "use with") | used on a gryphon by a player wearing the gryphon mask: the Gryphon mount (144, the client's 1191), Gryphon Rider and Natural Born Cowboy, the Regalia used up; kept when the try fails (`scripts/actions/mounts/mounts.lua`, a 30 in 100 chance as OTServBR's) |
| Gryphon Mask | 31369 (worn: the head) | Fafnar's Wrath's (again when lost) |

## Creatures and Bosses

The ogres' cave (floor 8): ogre rowdies, ruffians, sages, clomps. The crypt (floors 9 and 10): burning gladiators,
priestesses of the wild sun, black sphinx acolytes; two mummies in the third test's room. No boss in this mission.
Midnight Rituals: the Sun-Marked Goanna (7,800 hitpoints, its hide always in its loot) at 33912,31679,7 among goannas
(TibiaWiki's place; our map had no spawn of it: added, every five minutes, ours); two biting books under the library.
The Boards that Mean the World: the demons spawn on our map (OTServBR's spawns, every 1,109 seconds): Xogixath at
33800,31475,8 (with crypt wardens, a scorpion and a sphinx), Bragrumol at 33808,31597,8, Mozradek at 33932,31450,9
(among cultists); each counts for every player who hurt it and was sent for it. The Fafnar cultists: Priestesses of the
Wild Sun and Burning Gladiators (the catacombs, the sewers, the mountains). Their fights are a boss chat's.
Aspiring Oracle: Enusat the Onyx Wing (TibiaWiki: 25,000 hitpoints, 21,500 experience, an Anuma and a Bane boss of the
Bosstiary, race 2106; hits from a distance up to 650, immune to paralysis, sees the invisible), new: in the tomb under
the Central Steppe at 33799,31552,8 with two sphinxes (one added: our tomb had one) and two crypt wardens (TibiaWiki
places him on floor 7, 33795,31552; our tomb with his guards is the chamber below); his look matched to TibiaWiki's
picture on the client's own sprites (the manticore, 1189, 95/114/94/76, every frame exact); his loot from TibiaWiki's
loot statistics. The kill counts for the player who did the most damage (a summon's for its master; TibiaWiki BR),
summed from his damage map among the players still in the game who hit him within the in-fight time: the engine's mostDamageKiller is not
that, as it names a party's leader while the party shares experience (Canary's Creature::onDeath).
Wanted: the three outlaws (TibiaWiki: Neferi the Spy 28,000 hitpoints and 19,650 experience, Sister Hetai 25,000 and
20,500, Amenef the Burning 26,000 and 21,500; Archfoes of the Bosstiary, races 2105, 2104 and 2103) are OTServBR's
monster files with TibiaWiki's numbers; their attacks are OTServBR's (TibiaWiki gives Neferi a skeleton elite warrior
she summons, ours none: a boss chat's). Each waits in a room of its own behind OTServBR's step-in portal
(`actions_portal_minis_kilmaresh.lua`): Neferi's at 33886,31477,6 (near Issavi's boat, one floor up), Hetai's at
33883,31467,9 (the catacombs' centre), Amenef's at 33819,31773,10 (the Ruins of Nuur's south); TibiaWiki BR's places
within a square. One player at a time (a second is turned back: "There's someone fighting with ..."), level 250, ten hours between
two fights with the same outlaw (the Bosstiary's cooldown), ten minutes in the room, then out (all OTServBR's; each
visit has its own timer and every square of the room's box counts since the outlaws' rooms' commit, Our Code Compared).
A kill
counts for the player who did the most damage (as Enusat's) while Eshaya's word to hunt them is the step; an earlier
kill counts for nothing (the loot drops all the same).
The Gryphon (TibiaWiki: 3,200 hitpoints, 1,000 experience, the Kilmaresh Mountains, race 1819; tamed with the Regalia
of Suon by a player wearing the gryphon mask) spawns 11 times on our map (OTServBR's `monster/magicals/gryphon.lua`); a
failed try lets it fly off (it leaves the world, as OTServBR's other runaway mounts).

## Rewards

The Revenge of the Ogres: the Golden Bijou (31575) and 20,000 experience (TibiaWiki BR), once. Fafnar's Wrath: the Sun
Medal (31573), once; Gifts for Moe: the charged Ring of Secret Thoughts (31306). Midnight Rituals: the Blue and Golden
Cordon (31572), once; the Symbol of Sun and Sea (31431), a keepsake. The Boards that Mean the World: the Sunray Emblem
(31574), once; the Small Petrified Tortoise (31446) for every further tortoise; the achievement Sculptor Apprentice
(id 488, secret) for the five animals. A Shark in Need: the Golden Sea Horse Figurine (31911), once. Aspiring Oracle:
the Sun Mosaic's three parts (36915-36917), once, all three into the bags or the report waits. Wanted: the Citizen of
Issavi outfits (looktype 1386 for men, 1387 for women; both entries, as every outfit), once; the Eye-Embroidered Veil
(37003) gives the first addon and the Tagralt-Inlaid Scabbard (37002) the second, each used up, premium, only after the
outfits ("You need the outfit for this part."); both addons: the achievement Citizen of Issavi. The Regalia of Suon:
from Yonan for the four parts; with it a gryphon tamed: the Gryphon mount and the achievement Gryphon Rider. The
achievement Sun and Sea (489) when the first five missions are done (Fafnar's Wrath, Midnight Rituals, The Boards that
Mean the World, The Revenge of the Ogres, A Shark in Need: each one's reward checks the others). With all seven missions
done: the two Nykri River shortcuts, both ways.

## Gates and Timers

Premium (the island). No level required. The crypt's shortcuts are kept per character for good. Wanted's outlaws:
level 250 at their portals and ten hours between two fights with the same outlaw (OTServBR's). The Nykri River
shortcuts: all seven missions; not for a player who attacked another (real Tibia's boats are protection zones).

## Sources

| Source | Revision / date | Used for |
|---|---|---|
| TibiaWiki "Kilmaresh Quest/Spoiler" | rev 1199254 (2026-08-04); the text at 15.11, rev 1077091 (2024-09-07), differs only in a note on the masks and two words | every mission |
| TibiaWiki "Kilmaresh Quest" | rev 870415 (2021-07-16) | rewards, history (Wanted, Aspiring Oracle 12.70) |
| TibiaWiki BR "Quest:Kilmaresh Puzzle", "Saideh" | rev 371999 (2022-11-21), rev 436074 (2026-06-13) | Saideh's lines, the tests, the doors, the reward; saved in `deploy/n3/src/kilmaresh/` |
| TibiaWiki "Kilmaresh Quest - Ogre 1-6.png", TibiaWiki BR "Túmulo Kilmaresh.png", "Scorpion Grave.png", "Ogre Revenge Fire Damage.png", "Local da Wooden Cage Key.png", "Ogre Revenge Quest 1.png" | as fetched 2026-10-08 | the rooms against our map, the grave's place and message, the key's box and message |
| TibiaWiki "Updates/15.01.744703" | | the monks' fix |
| TibiaWiki "Scorpion Grave", "Wooden Cage Key", "Golden Bijou", item pages | as fetched 2026-10-08 | item ids |
| CipSoft's client data (`server/data/items/appearances.dat`) | 15.11 | which items are "use with" (the key, the holy water) |
| TibiaWiki BR "Kilmaresh Quest" | rev 443994 (2026-09-24) | the transcripts of Fafnar's Wrath and Midnight Rituals; saved in `deploy/n3/src/kilmaresh/` |
| CipSoft's transcripts (github.com/s2ward/tibia, commit cfa256e5) | 2024-06-26 | the Ambassador's thanks, the Librarian's artefact line, Moe's "thief" |
| TibiaWiki "Ink (Liquid)", "Sun-Marked Goanna", "Veldt Flowers (Immobile)" | as fetched 2026-10-08 | the ink, the goanna's loot, the plants |
| TibiaQA 14636 | 2020 (a comment 2021) | Midnight Rituals after Fafnar's Wrath; the symbol and the Gryphon mount |
| CipSoft's transcript of Alyxo (github.com/s2ward/tibia, commit cfa256e5) | 2024-06-26 | her greeting, farewell, her answer before Fafnar's Wrath, her plain topics; saved as `deploy/n3/src/kilmaresh/s2ward-alyxo.txt` |
| TibiaWiki "Calamary (Item)", "Scorpion (Item)", "Bat (Item)" | revs 1116032, 1116031, 1116033 (2025-07-26) | the net's catches and their messages; saved as `en-net-catches.txt` |
| TibiaWiki "Net (Fishing)", "Small Tortoise", "Scared Frog", "Ivory Lyre", "Sunray Emblem", "Small Petrified Tortoise", "Sculptor Apprentice", "Alyxo" | as fetched 2026-10-08 | the net's shops and price, where the animals come from, Black Bert's lyre, the emblem marketable, the achievement and its condition, Alyxo's place |
| TibiaWiki BR "Small Tortoise", "Net (Ferramenta)", "Ivory Lyre", "Alyxo" | as fetched 2026-10-08 | the nest (two places), the shops, the lyre's price |
| TibiaWiki BR "Ninev" | rev 368336 (2022-08-17) | her greeting, farewell, "help", "no" and plain topics; saved as `br-ninev.txt` |
| TibiaWiki BR "Greasy Wool", "Recipe", "Ritual Scissors", "Golden Sea Horse Figurine", "Iptar-Sin"; TibiaWiki "Ninev", "Greasy Wool", "Box with Balm", "Box with Waterproof Balm", "Recipe", "Twist of Fate", "Adventurer's Stone" | as fetched 2026-10-08 | the wool from the Ritual Scissors, the recipe's text, the item ids, which temple NPCs give the twist of fate and the stone |
| TibiaWiki BR "Kilmaresh Quest" (above), its screenshots "Kilmaresh Oracle 1-2.png" and "Kilmaresh Oracle 1-4.png" | rev 443994; the screenshots as fetched 2026-10-08 | the Aspiring Oracle's walkthrough and places, Taya's three answers and Narsai's two, the wine's messages, the red effect without the Eye; the sarcophagus's look and place under the sun emblem, "You have found a red gem." |
| TibiaWiki "Kilmaresh Quest/Spoiler" (above) | rev 1199254 | the Aspiring Oracle's walkthrough ("use the Sacramental Wine near each statue", the statues' marked places), its server messages: the Eye restored and each statue's words (8-15 in the page's order); Narsai's third answer and both farewells |
| CipSoft's client data (`server/data/items/appearances.dat`, `client/assets/appearances-*.dat`) | 15.11 | the gem has "use with" (multiuse), the wine does not (lesson L66); the sarcophagus's halves unmovable, its head a container |
| TibiaWiki "Taya" | rev 1116953 (2025-07-26); saved as `en-taya.txt` | her place (132.23,122.232 = 33815,31464,7), her three sounds |
| TibiaWiki "Enusat the Onyx Wing"; "Loot Statistics:Enusat the Onyx Wing" | as fetched 2026-10-08; rev 1204664 (2026-09-01) | his hitpoints, experience, attack, immunities, Bosstiary class, place; his loot and its chances |
| TibiaWiki "Red Gem", "Eye-Shaped Frame", "The Eye of Suon", "Sacramental Wine", "Old Parchment (Kilmaresh)" (rev 1116145), "Sun Mosaic (Left)", "(Middle)", "(Right)" (revs 1116142, 1116155, 1116154), "Sarcophagus" (rev 1015958) | as fetched 2026-10-08 | the item ids, the Eye an amulet, the parchment's seven names, the mosaics' weight, the sarcophagus's ids |
| TibiaWiki "Krailos Ruins" (rev 1001071), "Ruins of Nuur" (rev 1167870) | as fetched 2026-10-08 | the ruins' entrance and creatures, the tunnel from the Ruins of Nuur |
| TibiaWiki "Taya.gif" (2023-08-31), "Enusat the Onyx Wing.gif" (2022-05-30); the client's own sprites (`tools/npc-audit` outfitserver) | as fetched 2026-10-08 | Taya's and Enusat's looks, every frame matched (the overlap 1.0, the colours within 1.4) |
| TibiaWiki BR "Kilmaresh Quest" (above), its screenshots "Kilmaresh Wanted 1-3.png" and "Kilmaresh Wanted 1-6.png" | rev 443994; the screenshots as fetched 2026-10-08 | Wanted's walkthrough and places, Eshaya's three answers and Kallimae's (blocks 7-9 and 4), the tools (kitchen knives too), any lit wall lamp or fire bowl; the case in the room's north-east corner, the player right in front of the statue of Suon |
| TibiaWiki "Kilmaresh Quest/Spoiler" (above) | rev 1199254 | Wanted's walkthrough, the secret agent tool or obsidian knife, the vision's server message (16 in the page's order), the soot lost without the mask or off the altar; Eshaya's farewell and his "Midnight Flame" and "Kallimae"; the outlaws' places, killed alone |
| TibiaWiki "Citizen of Issavi Outfits Quest/Spoiler" | rev 875550; saved as `en-citizen-of-issavi-outfits.txt` | the addons' messages and the achievement |
| TibiaWiki BR "Ornate Case" | rev 408037 | the case's name and look (on the client's own sprites object 28522, the shape exact: `tools/npc-audit` outfitserver); its other places |
| TibiaWiki "Golden Hand Mirror" (rev 1116141), "Blackened Hand Mirror" (rev 1008186), "Ivory Mask" (rev 1148343), "Fire Bowl" (rev 1139130), "Eye-Embroidered Veil", "Tagralt-Inlaid Scabbard" | as fetched 2026-10-08 | the item ids, the mirrors' looks, the addon items' droppers |
| TibiaWiki "Neferi the Spy" (rev 1174587), "Sister Hetai" (rev 1140926), "Amenef the Burning" (rev 1140862), "Eshaya" | as fetched 2026-10-08 | the outlaws' hitpoints, experience, Bosstiary class and summons; Eshaya a man (this sheet and our comments had said "she") |
| CipSoft's client data (`server/data/items/appearances.dat`) | 15.11 | the mirrors, the knives and the secret agent tools have "use with"; the fire bowl and the lit wall lamps are usable map items; the mask is worn on the head |
| TibiaWiki "Kilmaresh Quest/Spoiler" (above) | rev 1199254 | the Regalia's assembly (Yonan's transcript: "the regalia of suon", "yes"); the greetings of Eshaya, Kallimae, Narsai and Taya to a gryphon rider (their transcripts' first lines) |
| TibiaWiki "The Regalia of Suon" | rev 1116009 (2025-07-26); saved as `en-regalia-of-suon.txt` | its weight (34.00 oz), its use on a gryphon with the gryphon mask worn, the gryphon's three answers |
| TibiaWiki "Gryphon (Mount)" (rev 854296), "Gryphon" (rev 1192039), "Gryphon Mask" (rev 1148341), "Sun and Sea" (rev 1064491), "Gryphon Rider" (rev 1064495); TibiaWiki BR "The Regalia of Suon" (rev 382657), "Gryphon Mask" (rev 388130) | as fetched 2026-10-08 | the mount's ids and taming, the creature, the mask's id and slot, the achievements' ids and conditions (EN: the first five missions; BR's quest page: the four Regalia missions) |
| CipSoft's transcripts (github.com/s2ward/tibia, commit cfa256e5) | 2024-06-26 | `Issavi/Yonan.txt` is empty: no source for his answer without the four parts |
| TibiaWiki "Kilmaresh Quest/Spoiler" (above), "Shortcuts"; TibiaWiki BR "Kilmaresh Quest" (above), "Nykri River Shortcuts" | rev 1199254; rev 443994 | the shortcuts after all missions (EN) or six (BR), their places (both saved in `deploy/n3/src/kilmaresh/`) |
| TibiaQA 25926 | 2021-07-20, edited 2021-08-01, a comment 2023-02-09 | the boats used, both ways, protection zones; all missions (2023) |
| CipSoft's client map data (`client/assets/minimap-32-*`, `satellite-16-*`) | 15.11 | the bridges and boats as CipSoft's map has them (read with scratch tools: the minimap's colours, the satellite's pixels against the averages of the client's own sprites) |

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Saideh gave her mission only after Alyxo's (Fourteen.Remains) and knew two of her lines | `npc/saideh.lua` | CipSoft's lines, the mission on its own, the report and reward (9c58a260); Alyxo's write of the old key removed |
| Every quest door of the crypt was sealed for everyone (no action id, or the placeholder 65535) | the map; `startup/tables/door_quest.lua` | keyed to the mission's storages (9c58a260) |
| The tests' teleports carried no action ids; the scripts read an undefined table (test 1), compared an item with a number (test 3), looked for basins our map lacks (test 2) | `movements_tpvoc/firetp/steptile.lua` | rewritten on `lib/quests/kilmaresh.lua`, the ids in `startup/tables/item.lua` (9c58a260) |
| Tests 4-6, the doors that open from one side, the labyrinth's lever: not built | | built (9c58a260) |
| The Scorpion Grave missing on its floor; the key's box movable; the board's teleport carried a destination | the map | placed or set at startup (9c58a260) |
| The key came from a unique id on no map item and needed Alyxo's storage | `actions_cagekey.lua` | from the box; the gate opens for good (9c58a260) |
| The grave's sides used unique ids on no map item and only printed texts | `actions_tumulo.lua`, `actions_tumuloerro.lua` | the message and the mission; the trap (9c58a260) |
| The grave hall's north door had no action id | `door_quest.lua` | keyed to Grave Danger like its south door (9c58a260) |
| Fafnar's Wrath: Eshaya's lines typed by hand with slips; a Ring of Secret Thoughts in the bags skipped the mission's start; "Keep searching!" and an "empress" line of OTServBR's | `npc/eshaya.lua` | BR's lines by step, the ring only after the house (1e0a9866) |
| The house's clues only in one order ("You already investigated this." to any other) | `1-fafnars-wrath/2-ambassadors-treason.lua` | any order, the roof last (1e0a9866) |
| The Ring of Secret Thoughts dropped for 3.85% of Urmahlullu's kills (each 20 h apart) | `urmahlullu_the_weakened.lua` loot | every participant on the step gets one (`data/scripts/systems/reward_chest.lua` hook, as An Ancient Feud's) (1e0a9866) |
| Moe: no "thief"; the charged ring by `addItem` (dropped when full, the step counted anyway) | `npc/moe.lua` | "thief"/"ring"/"help", the ring only into the bags (1e0a9866) |
| Faloriel: one flask only (Memories 1); the gold taken before the flask (a full bag lost it) | `npc/faloriel.lua` | flasks while the memories are sought, flask first then gold (1e0a9866) |
| The Empress: no shard check, the sceptre and medal by `addItem`, "Greetings." to anyone | `npc/the_empress.lua` | the shards taken, both rewards only into the bags, the kick-out (1e0a9866) |
| The masks once per character, only during the favour (Wanted's "get a new one" impossible) | `1-fafnars-wrath/7-four-masks.lua`, `actions/other/gems.lua` | again whenever none is carried, at any time (1e0a9866) |
| The sceptre on anything but a statue: a Lua error; statues only after all four masks | `1-fafnars-wrath/8-blessing-the-statues.lua` | target checks (lesson L48), statues by bits during the favour (1e0a9866) |
| No Quest Log entries for Fafnar's Wrath and Gifts for Moe | catalog 059 | both (texts ours) (1e0a9866) |
| Midnight Rituals could not be finished: the Sun-Marked Goanna had no spawn, a slain biting book gave blood (no ink for Shimun) | `world/otservbr-monster.xml`, `data/items/items.xml` | the spawn added, the corpse's fluid ink (cf09f8af) |
| Kallimae and the four members: OTServBR's own lines, every one greeting "How could I help you?" (a template from another quest; its `First.Access` is never set); Yonan and Narsai gave each other's lists | `npc/kallimae.lua`, `yonan.lua`, `narsai.lua`, `shimun.lua`, `tefrit.lua` | CipSoft's lines, the right lists, both or neither, all ingredients together (cf09f8af) |
| The tools once each and in an order (scissors, then peeler); the gathering only on the member's step, on one palm id, one cactus id, one stone id, unlimited shreds; the jars took any glass | `actions_scissors*.lua`, `actions_peeler*.lua`, `actions_augerfun.lua`, `actions_glasshoneyfun.lua`, `actions_pickenchanted.lua` | a tool for whoever carries none while the mission runs, every id, the webs' and the pick's rests, the glass used becomes the jar (cf09f8af) |
| The omens were Uses, each only after the one before; the symbol went into the bags | `actions_coruja.lua`, `actions_sangra.lua`, `actions_basin.lua` | walked up to (step-ins), any order; the symbol into an empty ring slot, once, a keepsake (cf09f8af) |
| No Quest Log entry for Midnight Rituals; Kallimae set Favor 12 | catalog 059 | the mission (texts ours); Favor left alone (cf09f8af) |
| Alyxo: OTServBR's own lines ("Could you kill 3 bosses for me?"), the greeting "How could I help you?" (the template that also wrote a key nothing reads), two extra "mission"/"yes" rounds | `npc/alyxo.lua` | CipSoft's lines by step, her topics, the mission's words heard first (a6283db6) |
| Her mission opened only after Midnight Rituals (Twelve.Boss 1, written by Kallimae's report) | `npc/alyxo.lua`, `lib/quests/kilmaresh_rituals.lua` | after Fafnar's Wrath, as the other two Regalia missions; Kallimae's write removed (a6283db6) |
| The lyre's sealed door had no action id: sealed for everyone, the lyre could not be had (Black Bert's aside) | the map; `startup/tables/door_quest.lua` | keyed to Moe's word (a6283db6) |
| The cultists' count began at 1 (299 kills made "300") and went to the whole party, with a chat line at every kill | `creaturescripts_fafnar.lua` | counted from 0 for the one who did the most damage (or a summon's master), silent, the Quest Log counts (a6283db6); the most damage summed from the damage map (65d00ffc): the engine's mostDamageKiller, which a6283db6 read, names a party's leader while it shares experience (lesson L61 seen again, finding (114)) |
| The last report gave a Sunray Emblem (marketable) and the achievement call at every "mission" and "yes" | `npc/alyxo.lua` | once, into the bags or the report waits (a6283db6) |
| The tortoise's petrification at any time for anyone; the other four animals and Sculptor Apprentice not built (the achievement was given at the emblem) | `npc/alyxo.lua` | from the favours on; the five animals once each give the achievement (a6283db6) |
| The net (31489) caught only cave rats (An Ancient Feud): no calamary, bat or scorpion could be had | `scripts/quests/grimvale/ancient_feud_items.lua` | its other targets handed to the Kilmaresh Quest (a6283db6) |
| No Quest Log entry for The Boards that Mean the World | catalog 059 | the mission (texts ours) (a6283db6) |
| A Shark in Need had no code: Ninev spoke a Thais priest's template (his greeting and farewell), nothing gave the recipe, the balm or the wool, and the wool and the box did nothing together | `npc/ninev.lua`; nothing else | the mission, her lines and topics, the book, the ashes, the sheep, the salve, the Quest Log (76f98b73) |
| The peeler's crates went by their squares (ours, cf09f8af; OTServBR's unique id 57518 was on no map item), which players can stand on: a player standing there could use no potion, rune or food from the bags | `actions_peeler.lua` | by the unique ids 57518-57520 on the top crates (6509c364); the quest audit's `pitfall-position-action` keeps the class out (lesson L63) |
| Aspiring Oracle had no code: no Taya, no Enusat, nothing gave the frame, the gem, the wine or the mosaics, and the statues did nothing; Narsai knew nothing of it and had no farewell of her own (the library's "Good bye, <name>.") | nothing; `npc/narsai.lua` | the mission: Taya (new NPC), Narsai's three answers and the spoiler's farewell (as text, lesson L64), the cask by a unique id, the sarcophagus placed at startup, the Eye, the sacrifices, Enusat (new monster and spawn, a second sphinx), the mosaics, the Quest Log (b7d14d11) |
| Wanted had no code: Eshaya and Kallimae knew nothing of it, no case held the mirror (items.xml named the case "unknown item"), nothing blackened or scratched the mirror, the outlaws' kills counted for nothing and nothing gave the outfit; Eshaya had no farewell of his own (the library's "Good bye, <name>.") | `npc/eshaya.lua`, `npc/kallimae.lua`; nothing else | the mission: their answers (BR's and the spoiler's), Eshaya's farewell and two topics (the spoiler's), the case named and placed at startup, the mirror, the fires, the knives' and the secret agent tools' own scripts handing the blackened mirror over, the ritual, the outlaws' kill credit, the outfit, the Quest Log (02fb029d) |
| The Eye-Embroidered Veil and the Tagralt-Inlaid Scabbard did nothing when used | `data/scripts/actions/items/usable_outfit_items.lua` (Canary's) | the two addons and the achievement, the spoiler's messages (02fb029d) |
| Yonan's Regalia (OTServBR's): "You have all parts of the famous Regalia of Suon! ..." to anyone, as one message; "Sorry, you dont have the necessary items."; the Regalia given with `addItem` (onto the floor with full bags) before the parts were taken; the Regalia weighed 8.50 oz | `npc/yonan.lua`, `data/items/items.xml` | the spoiler's two lines with the parts only, the Regalia into the bags first and only then the parts taken (nothing taken when it does not fit), 34.00 oz (cd198650) |
| The gryphon was tamed without the gryphon mask, with OTServBR's words ("Gryphon has run away.", "You have tamed the gryphon.") | `scripts/actions/mounts/mounts.lua` (OTServBR's) | the mask required, TibiaWiki's three answers (cd198650) |
| No greeting for a gryphon rider; nothing gave Sun and Sea | `npc/eshaya.lua`, `kallimae.lua`, `narsai.lua`, `taya.lua`; the five missions' rewards | the spoiler's greetings to a player with the Gryphon mount; Sun and Sea at the fifth of the first five missions (cd198650) |
| No Nykri River shortcuts: the boats did nothing; our map lacked the rope bridge south of Issavi and the Salt Caves' boat and bridge, and ran the Ruins of Nuur's bridge on under its boat (a square to walk into the boat) | nothing; the map | the four boats by an action id put on their parts at startup, all seven missions, both ways; the bridges and the boat placed at startup as CipSoft's map has them, the Ruins of Nuur's boat square water again (this commit) |
| The outlaws' rooms: a player who went in after an earlier visit ended early was sent out by that visit's ten-minute timer, and Sister Hetai's and Amenef's room boxes left out their last row or column (a player standing there let a newcomer in, whose entry removed the fight's outlaw, and was not sent out); "Neferi The Spy" in the portal's words | `scripts/quests/kilmaresh_quest/actions_portal_minis_kilmaresh.lua` (OTServBR's) | each visit's own timer, every square of the box, her name as the game writes it (9df31582; Grimvale's, An Ancient Feud's and Feaster of Souls' portals the same, lesson L54 seen again) |
| Two demons, Brinebrute Inferniarch and Sineater Inferniarch, dropped the Eye of Suon's red gem (36706) beside the valuable red gem (3039): a worthless second "red gem" that also joined the eye-shaped frame from anywhere, so a looted one skipped the Krailos Ruins' sarcophagus (TibiaWiki's loot lists name only the Red Gem 3039) | `monster/demons/brinebrute_inferniarch.lua`, `sineater_inferniarch.lua` (OTServBR's) | the 36706 lines out (the commit with this line; tracker finding (116), corrected) |

## Open Questions

- **Ours, to confirm:** a monk passes the first test through any of the four teleports (real Tibia's 15.01 fix is not
  described); the basins change every 5 seconds; the board's leading kind has 17-19 of 64 tiles; the river bank
  (33850,31655,7) as the place a wrong first test leads; Saideh's answer to "mission" while it runs (the first sentence
  of her own request), her short greeting only after the report, "The box is empty." for a second key, the Quest Log
  texts and the quest's name in it.
- The shrine in the grave hall: on our map its walled base (floor 10) holds a sealed copy of the Scorpion Grave, and
  its raised top (floor 9, up the hall's stairs) the sarcophagus Grave Danger uses; TibiaWiki BR's picture matches the
  top. Whether the copy below belongs there is not settled; nobody can reach it (Low, a note for a map chat).
- **Fafnar's Wrath, ours, to confirm:** the house's clues in any order (no source gives one); Eshaya's, Moe's and the
  Librarian's reminders (their own sentences), and Eshaya's words when a shard is missing; the Empress's kick-out line and place, and her reminder during the favour;
  the masks findable at any time and again when lost; the Quest Log texts. The masks' and the statues' messages and the
  Ambassador's Mind's teleport message and memories are OTServBR's (no source records them).
- **Fafnar's Wrath, from the adversarial review (2026-10-08), fixed:** Eshaya granted the audience without the shards
  and a shard lost afterwards could not be replaced (Faloriel stopped selling); a stale kick-out could end a newer talk
  (now a token per kick-out, and only a player still near the Empress is moved); characters OTServBR had finished
  (Favor 11/12, never Title 2) read as unfinished; the step keys refreshed neither the Quest Log message nor the tracker
  (`Kilmaresh.Fafnar.logUpdated`); the reward hook's errors were thrown away (now logged); Faloriel's payment ignored the
  engine's result; a fourth memory could skip Eshaya. Found there and recorded for the engine (not ours): `Game::removeMoney`
  can pay change twice when a later coin stack does not fit (`game.cpp` `deliverChange`), through every NPC payment with
  change (tracker finding (110), Critical; reproduced on server 2: 18,050 gold of change for 9,050).
- **Fafnar's Wrath, from the second adversarial review (2026-10-08), fixed:** Moe gave a lost charged ring at every
  "ring" (an endless supply; now one an hour, his hour as the first time); a shard lost after every memory was seen left
  no hint (Eshaya now asks for the three shards, ours: "Bring me the three memory shards. They are the proof we need.",
  and the Quest Log names them); a kick-out after a talk she answered could take an older one's token (now a count that
  only goes up); a refused teleport still took the flask (the Ambassador's Mind) or still showed the effect (the
  palace's entrance); characters OTServBR's code started never got the Quest Log's Kilmaresh entry (Eshaya's word and
  every step's update now give it).
- **Midnight Rituals, ours, to confirm:** Kallimae's silence before Fafnar's Wrath and after the pilgrimage, and her
  reminders (sentences of her own lines; the hide's names the sign of sun and sea too, which the report does not need);
  the members' reminders; the tools for whoever carries none while the mission runs (how often real Tibia gives them is
  not recorded); no message and no limit for the plants, the bark, the honey and the cactus milk (none recorded); the
  owl's and the tree's squares (two squares around each); the basin's words for a worn ring ("Your ring finger has to
  be free to take the golden symbol."); the goanna's spawn time (five minutes); the Quest Log texts. Kallimae's "Bring
  me the goanna's hide and the sign of sun and sea" against TibiaWiki's "not required": built as TibiaWiki says (she
  takes the hide only; TibiaWiki BR's walkthrough says she takes the symbol; TibiaQA says keeping it costs the Gryphon
  mount); the honey glass becomes a jar at any time during the mission (Ramina pays 30 gold more for a jar).
- **Midnight Rituals, not built:** the frayed plants (a kitchen knife or a secret agent tool on veldt flowers, a snake
  maw or wild desert roses gives 31618-31620, which wither in 30 seconds; TibiaWiki's item pages); the ritual scissors
  on a sheep (BR). Yonan's Regalia (OTServBR's) lets the regalia drop on the map with full bags (the Regalia's batch).
- **The Boards that Mean the World, ours, to confirm:** the net's chances (10% a calamary, 2% a small tortoise on the
  water, one in three for a scorpion or a bat; TibiaWiki: "several attempts") and the creature leaving the world when
  caught; the net on any shallow water (TibiaWiki's spoiler says "the sea of Kilmaresh"); Alyxo's words for the four other
  animals (her tortoise thanks' first two sentences) and for a petrified tortoise ("Here is your small petrified
  tortoise."); her silence after the emblem and to an animal she has; the bag's "You have found an ivory lyre." and "It is
  empty.", and one lyre per character from it (Black Bert sells another: real Tibia's limit is not recorded); Moe's
  silence to "lyre" outside the favour; the gifts accepted from the favours on (TibiaWiki: after Fafnar's Wrath); the
  net on an adjacent square only (An Ancient Feud's registration); the Quest Log texts. A demon's kill counts for
  everyone who hurt it (OTServBR's; no source says). Her request's two highlighted words with no recorded answer ("a
  precious and important object", "special present") are plain words, not highlights.
- **The Boards that Mean the World, not built:** the tortoise nest (TibiaWiki BR: south of Issavi, two places; nothing
  on our map; its unique id 57528 stays on no item, `actions_tortoise.lua` unchanged); Alyxo's Royal Costume donation in
  her transcript (the outfit's batch, P1-E). OTServBR's tests `q2006_kilmaresh` and `q2007_fafnar_counter` (in no runner)
  test the old flow; `km3_rituals` and `km4_boards` replace them.
- **A Shark in Need, ours, to confirm:** the shearing's chance (one in two) and the sheep that runs off leaving the
  world; the recipe, the box and the wool only during the mission (TibiaWiki BR says so of the recipe); "You have found
  a recipe." and "You have found a box with balm."; the wool and the box together without a message; Ninev's request
  repeated to "shark" during the mission and to a "yes" without the balm; her silence after the mission and before it
  to "help"/"mission"; her temple services kept beside her own lines (her page lists none of them; TibiaWiki gives the
  twist of fate and the adventurer's stone to every temple NPC); the Quest Log texts. Kept as built (harmless, the
  review's Low): a "yes" can still answer her question after one of her services' keywords answered a line in between
  ("shark", "heal", "yes" takes the mission), as the keyword handler's lines do not reach the mission's code; the recipe
  and the box come again when dropped (neither has a buyer or a Market).
- **A Shark in Need, from the adversarial review (2026-10-08), fixed:** the book's Action went by its square, which
  players can stand on (inside the tomb's spawn), and Canary finds no Action for an item carried on a square that has
  one: a player standing there could use no potion, rune or food from the bags ("You cannot use this object."). It goes
  by the book's unique id now, which also keeps the book from being carried off. Ninev's farewell, given as a table, was never said (the talk's end cancels its delayed lines;
  Alyxo's too, a6283db6): both as text now. The sarcophagus gave the Ritual Scissors only during Midnight Rituals: this
  mission's players had none.
- **The Boards that Mean the World, from the adversarial review (2026-10-08), fixed:** a character the old code had
  rewarded (it kept no "done" key) could take a second Sunray Emblem: Sculptor Apprentice, which the old code gave only
  with the emblem, now marks it done; the bag gave a lyre at every use while none was carried (a lyre is worth Black
  Bert's 50,000 gold): once per character now; the old code's finished count (300) and its first counter's 301 before
  the favours were asked carried over wrongly; a second tortoise's figurine stayed when the tortoise could not be taken;
  two highlighted words answered nothing.
- **Aspiring Oracle, ours, to confirm:** the sealed door between the Ruins of Nuur and the Krailos Ruins (a gate of
  expertise at 33775,31699,8, OTServBR's level 50) kept as it is, real Tibia's condition is not recorded; Enusat on
  floor 8 in the tomb's chamber with his guards (TibiaWiki: floor 7), his respawn time (1,109 seconds, as the steppe's
  demons), his speed, armour, defence and his rock as a projectile (TibiaWiki gives none of them), his loot in his
  corpse (not the reward chest: no source says); "You have found an eye-shaped frame." (the gem's message's pattern);
  "The sarcophagus is empty." for anyone else; the wine counted within two squares of a statue on the player's floor,
  and a blue sparkle at the statue; the frame, the gem and the wine again whenever none is carried (none has a buyer
  or a Market; a character could pass a finished Eye to another); Taya's answers between the steps (her request's
  sentence again), her silence to "no", without the Eye and after the mission, her walk-away line (her farewell);
  Narsai's answers between the steps and her new wine while none is carried during the sacrifices; the words again at
  a statue already given its sacrifice; a tie for the most damage goes to the lower creature id; the Quest Log texts.
  The floating cask (11516) has no "usable" flag in the client data: the server takes a use of it, but whether the
  Standard Client and the Lunaris Client offer "Use" on it is for a playtest (TibiaWiki BR tells players to use it).
  TibiaWiki's spoiler gives Taya and Narsai the greetings they say to a gryphon rider: built with the Regalia of Suon
  (see there).
- **Aspiring Oracle, from the adversarial review (2026-10-08), fixed before its commit:** the sacrifices could never
  count in the game: the wine has no "use with" in the client data, so a player can only use it and the engine hands
  the script no target, while the code waited for a statue as the target and the test passed one (lesson L66); it goes
  by where the player stands now, with TibiaWiki's spoiler's words for each statue, and a real client's use of it is
  tested (`km6b_wine_setup`). The kill went by the engine's mostDamageKiller, which names a party's leader while the
  party shares experience: by the damage map now. The sarcophagus's head opened as an empty box for anyone not seeking
  the gem. The gem's message (the spoiler's) was missing. The test's full bags never ran the wine's give-back.
- **Wanted, ours, to confirm:** the case's square (the room's north-east corner, as BR's screenshot shows it; BR's
  coordinates are the wall above it) and its words ("You have found a golden hand mirror.", "The ornate case is
  empty."); a mirror again whenever neither is carried during the search (neither has a buyer or a Market); a puff of
  smoke at the fire and at a scratch that shows nothing (no words recorded), and any fire bowl or lit wall lamp anywhere
  (BR; the spoiler: a fire bowl in Issavi); the altar as the nine squares in front of the statue; Eshaya's and
  Kallimae's reminders (their own last sentences) and his silence to "no"; the outlaws' kills counted only after
  Eshaya's word to hunt them (no source says whether an earlier kill counts); no other mission needed first; the Quest
  Log texts. The portals are OTServBR's: level 250, ten hours between fights, ten minutes in the room, and no check of
  the mission (anyone may fight the outlaws, whose loot holds the addon items); real Tibia's conditions are not
  recorded. TibiaWiki's spoiler gives Eshaya and Kallimae the greetings they say to a gryphon rider: built with the
  Regalia of Suon (see there).
- **Wanted, from the adversarial review (2026-10-08), fixed before its commit:** the secret agent tools could not
  scratch a carried mirror (their chain's machete part refuses any item in a bag: "Sorry, not possible."), and the test
  had called the knives with the player's square, which the engine never sends for a carried item (lesson L66 seen
  again: the test helper passes the engine's positions now); only three of the eighteen lit wall lamp ids blackened the mirror
  (the catacombs' 30961 and 31158 did not, nor the second fire bowl, 31283); the Quest Log's message came before the vision; Eshaya's words on the
  Midnight Flame and Kallimae, and Kallimae's ritual, left an open question of Fafnar's Wrath or Midnight Rituals for a
  later "yes"; an item dropped onto the case in a Browse Field window went into it for good (the Aspiring Oracle's
  sarcophagus head too: both refuse it now); a creature on the case's square at startup would have left the mission
  without its case; the knives' hooks would have broken every knife use had the quest's lib failed to load (guarded
  now). Kept as built: a kill counts for nobody when its player died in the same moment (the damage map counts only
  players in the game).
- **The Regalia of Suon, ours, to confirm:** Yonan's answer without the four parts ("Only with all four parts of the
  Regalia of Suon could I combine them into the full insignia.": his transcript has none) and his silence to "no"; any
  word with "regalia" asks him (the spoiler's player says "the regalia of suon"); which of the gryphon's two failure
  answers goes with what (built: "The gryphon rejects your gift." without the mask, the Regalia kept; "The gryphon flew
  off." for a failed try with it, the gryphon gone, the Regalia kept); the 30 in 100 chance (OTServBR's); the
  greetings for a player who owns the Gryphon mount (whether riding it matters is not recorded); Sun and Sea after the
  first five missions (TibiaWiki's achievement page) where TibiaWiki BR's walkthrough names the four Regalia missions;
  a character who had finished all five before this commit gets it only through a mission's reward, so never (before
  the launch: test characters only); a GM, who owns every mount, gets the riders' greeting.
- **The Regalia of Suon, from the adversarial review (2026-10-08), fixed before its commit:** Yonan took the four parts
  first and gave them back when the Regalia did not fit, but whatever refused the Regalia refused the parts too: a full
  main backpack (the engine gives a new item no place in a full container's bags) or a character over its capacity lost
  some or all of the parts for good. Now the Regalia goes into the bags first and nothing is taken when it does not fit
  (lesson L67; the engine's way is the tracker's finding (120)). The test now fills the main backpack for
  real instead of a stub; it stops when the bot owns the Gryphon or wears a gryphon mask (it could not put those back).
- **The Nykri River shortcuts, ours, to confirm:** all seven missions (the spoiler and TibiaQA; TibiaWiki BR names six,
  without A Shark in Need); where the player comes out (the bridge square beside the partner boat: no source names
  one, BR's arrivals lie beside it or on it) and the teleport effect there; the Salt Caves boat's two middle parts and
  the bridges' lips (the satellite view has 2 pixels a square: the parts matched on averages); the reed taken off the
  Salt Caves boat's bow square (the satellite shows none there); "You cannot use this object." before the missions (no
  source gives words). Our boats and bridges are no protection zones as real Tibia's are (TibiaQA 25926; a map edit
  would make them so): a player who attacked another is refused instead.
- **Urmahlullu (a boss chat's):** OTServBR's five forms share thresholds of a 512,000-health pool and a form turns back
  into the one before after 60 s without damage; TibiaWiki gives Urmahlullu the Immaculate 130,000 health and says nothing
  of a return. Fafnar's Wrath no longer depends on the fight's details: the ring comes from the reward hook.
- From the adversarial review (2026-10-08), kept as built: the Scorpion Grave's right side burns half the **maximum**
  health (TibiaWiki: "50% of your total hitpoints"), so it can kill a player below half health; the box gives a key to
  anyone who carries none and has not opened the gate (a key handed to a friend saves the friend the walk to the box;
  the key has no other use and no price); the labyrinth's 23rd doorway (33813,31660,9) has no sparkle on our map (every
  room still has an even number of doorways, so one walk passes them all; whether CipSoft's has one is not recorded).
