# Kilmaresh Quest: Truth Sheet

| | |
|---|---|
| Register row | `deploy/quests/QUEST-REGISTER.md`: BROKEN -> (set per mission below; the row changes with each commit of P0-F) |
| Tier, batch | P0 / P0-F |
| Chat, date | quest lane 2 (P0-F), 2026-10-08 |
| Static check | `tools/quest-audit`: the batch's 15 dead action and unique ids of the crypt gone with The Revenge of the Ogres; First.Access, First.JamesfrancisTask (only read) stay for the NPC missions |
| Walkthrough test | `deploy/tests/km1_ogres.lua` (The Revenge of the Ogres); the other missions' tests come with their commits; all in `quest-regression.ps1` as `km` |
| Commit | The Revenge of the Ogres: (this commit) |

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

Saideh's lines are CipSoft's as TibiaWiki BR records them, copied by `deploy/n3/p0f_build.php` from
`deploy/n3/src/kilmaresh/br-saideh-kilmaresh-puzzle.txt` (hash in `SOURCES.txt` there) into
`data-otservbr-global/lib/quests/kilmaresh_lines.lua`.

| NPC | Position | Keyword -> answer (source) | Conditions / effects |
|---|---|---|---|
| Saideh | 33844,31638,7 (TibiaWiki 132.52,123.150) | greeting -> "Hello, my name is Saideh. Once this was the entry of the crypt of our heroes. ..." + "Unfortunately hordes of ogres have hagged it. ..." (BR, quest page); "mission" -> "I would like you to visit the grave of our beloved hero Dayyan. ... Do you want to start this holy mission?", "yes" -> "Well, I appreciate that. Good Luck!"; after the grave: "mission" -> "The grave has been violated? ..." (3 messages); "job", "ogres", "hero", "dayyan", "help", "grave"; greeting -> "Welcome stranger!" (BR, Saideh's page) | the mission: Ogres.Mission 1; the report: the Golden Bijou into the bags (or the report waits), 20,000 experience, Ogres.Mission 3 |

## Quest Log

No source records CipSoft's texts (TibiaWiki has none; searched for every mission name). Ours, short and in the present
tense (owner to confirm); the quest's name "Kilmaresh" (the catalog drops "Quest", as for Grave Danger: an assumption).

| Mission | Value | Text |
|---|---|---|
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
| Scorpion Grave | 31668 left, 31669 right | 33811,31598,9 and 33812,31598,9 | position actions | missing on this floor of our map (a copy stands sealed inside the shrine's walled base below): placed at startup |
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

## Creatures and Bosses

The ogres' cave (floor 8): ogre rowdies, ruffians, sages, clomps. The crypt (floors 9 and 10): burning gladiators,
priestesses of the wild sun, black sphinx acolytes; two mummies in the third test's room. No boss in this mission.

## Rewards

The Revenge of the Ogres: the Golden Bijou (31575) and 20,000 experience (TibiaWiki BR), once.

## Gates and Timers

Premium (the island). No level required. The crypt's shortcuts are kept per character for good.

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

## Our Code Compared

| Difference | Where | Done |
|---|---|---|
| Saideh gave her mission only after Alyxo's (Fourteen.Remains) and knew two of her lines | `npc/saideh.lua` | CipSoft's lines, the mission on its own, the report and reward (this commit); Alyxo's write of the old key removed |
| Every quest door of the crypt was sealed for everyone (no action id, or the placeholder 65535) | the map; `startup/tables/door_quest.lua` | keyed to the mission's storages (this commit) |
| The tests' teleports carried no action ids; the scripts read an undefined table (test 1), compared an item with a number (test 3), looked for basins our map lacks (test 2) | `movements_tpvoc/firetp/steptile.lua` | rewritten on `lib/quests/kilmaresh.lua`, the ids in `startup/tables/item.lua` (this commit) |
| Tests 4-6, the doors that open from one side, the labyrinth's lever: not built | | built (this commit) |
| The Scorpion Grave missing on its floor; the key's box movable; the board's teleport carried a destination | the map | placed or set at startup (this commit) |
| The key came from a unique id on no map item and needed Alyxo's storage | `actions_cagekey.lua` | from the box; the gate opens for good (this commit) |
| The grave's sides used unique ids on no map item and only printed texts | `actions_tumulo.lua`, `actions_tumuloerro.lua` | the message and the mission; the trap (this commit) |
| The grave hall's north door had no action id | `door_quest.lua` | keyed to Grave Danger like its south door (this commit) |

## Open Questions

- **Ours, to confirm:** a monk passes the first test through any of the four teleports (real Tibia's 15.01 fix is not
  described); the basins change every 5 seconds; the board's leading kind has 17-19 of 64 tiles; the river bank
  (33850,31655,7) as the place a wrong first test leads; Saideh's answer to "mission" while it runs (the first sentence
  of her own request), her short greeting only after the report, "The box is empty." for a second key, the Quest Log
  texts and the quest's name in it.
- The shrine in the grave hall: on our map its walled base (floor 10) holds a sealed copy of the Scorpion Grave, and
  its raised top (floor 9, up the hall's stairs) the sarcophagus Grave Danger uses; TibiaWiki BR's picture matches the
  top. Whether the copy below belongs there is not settled; nobody can reach it (Low, a note for a map chat).
- From the adversarial review (2026-10-08), kept as built: the Scorpion Grave's right side burns half the **maximum**
  health (TibiaWiki: "50% of your total hitpoints"), so it can kill a player below half health; the box gives a key to
  anyone who carries none and has not opened the gate (a key handed to a friend saves the friend the walk to the box;
  the key has no other use and no price); the labyrinth's 23rd doorway (33813,31660,9) has no sparkle on our map (every
  room still has an even number of doorways, so one walk passes them all; whether CipSoft's has one is not recorded).
