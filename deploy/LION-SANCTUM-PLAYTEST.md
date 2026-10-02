# An Ancient Feud: playtest guide

How to play the whole quest with your own character, step by step.
Every GM command below was tried in the game first (tests `pg_setup`/`pg_check`, `pg2_setup`/`pg2_check`,
2026-10-02).

Design and sources: `deploy/LION-SANCTUM-DESIGN.md`.

## Before you start

- **Your character:** a normal player, level 250 or more.
  The four bosses' slabs need level 250.
  Werehyaenas and werelions hit hard: bring potions.
- **Do not play it on GOD.** Staff never get kill credit,
  so the 300 werehyaenas would never count.
- **GOD in a second client** is handy for the shortcuts:
  - `/goto <your name>` takes GOD to you.
  - `/c <your name>` pulls you next to GOD.
  - `/pos x, y, z` takes GOD to a square.
  - `/i <item id>[, <count>]` makes an item in GOD's backpack.
    Hand it over by trade, or drop it at your feet.
  - `/setstorage <path>, <value>, <your name>` sets a quest step.
    It saves the character.
- **The Quest Log** (Grimvale Quest: "An Ancient Feud" and "Rhargu's Demand")
  always says what to do next.

## The steps

### 1. Daniel Steelsoul (Edron)

- **Where:** Edron castle, about 33192,31796,7.
- **Say:** `hi`, `lion`, `yes`.
- **You see:** "Then please travel to Darashia and search for a man called Domizian..."
  "Your questlog has been updated."
- From now on every werehyaena you kill counts (for step 9).

### 2. Domizian (Darashia)

- **Where:** first floor of the house west of the boat, 33262,32463,6.
  He wears red and white (the Sun Priest outfit).
- **Say:** `hi`, then `curse` (or `were`, `mission`, `lion`).
- **You see:** a long speech about the werehyaenas and Drefia.
- He also answers `name`, `job`, `daniel`, `leader`, `rhargu`, `special`, `therianthropes`.

### 3. The Hyaena Lairs: three places and a skull

- **Way in:** north of Darashia at a large standing stone (33212,32359,7).
- **Walk into each place.** You get one message per place:
  - Pool of Blood (33153,32436,11): "You found the pool of blood."
  - Skulls on a Stonepile (33200,32443,11): "You found the skulls on a stonepile."
  - Blood-stained Pagoda (33204,32432,10): "You found the blood-stained pagoda."
- **The talking skull** (33164,32492,11) talks only at night.
  Night = real time xx:45 to xx:15.
  The server's clock runs a little behind: up to about 5 minutes late
  just before the daily restart.
  **Say:** `hi`, `undead` (it counts), `leader` (names Rhargu), `bye`.
  By day it says nothing.
- Then **Domizian**: `mission`.
  He says the werehyaenas work with Drefia's undead.

### 4. Rhargu and her food

- **Way:** in the lairs, the hole at 33168,32537,11 (bring a rope for the way back).
  Rhargu stands at 33171,32536,12.
- **Say:** `hi` ("Grr. Intruder!"), `curse` (or `undead`).
  She asks for food and gives an **empty cask**.
  The Quest Log gets "Rhargu's Demand".
- **The food:**
  - a **haunch of boar**;
  - a **hard-boiled hydra egg**: use a hydra egg on the pot campfire in the lairs
    (33160,32394,11) or on an oven: "You boil the hydra egg.";
  - **five lion's manes**: the new **stump on top of the Lion's Rock** (33136,32353,5)
    gives them once, while her demand is open: "You find five lion's manes.";
  - **the cask with five salted cave rats**:
    buy a **net** from Halif (50 gold) and **salt** from Mugluf (5 gold), both in Darashia.
    Use the net on a cave rat in the lairs (1 time in 5: "You have caught a cave rat.").
    Use the salt on the caught rat, then the salted rat on the cask. Five times.
- **Back to Rhargu:** `hi`, `curse`, `yes` ("Do you have my food?").
  She takes the food and gives a **lit torch** and a **goblin zombie cask**.
  Lost something? `lost cask`, `lost torch`.

### 5. The bone shrine (first try)

- **Where:** the stones with the skull at the dragon skeleton, 33200,32440,11.
- **Use** the torch on them.
- **You see:** "You try to burn down the bone shrine but it doesn't catch fire. Maybe holy fire is needed here."

### 6. The ritual

- **Domizian:** `destroy` (or `shrine`). He tells the ritual and the phrase.
- **The sanctum door** under the Lion's Rock: 33124,32261,10.
  Stand within 2 squares and **say in normal chat:**
  `The sun guides our hearts. The moon guards our dreams`
  The door opens for you for good.
- **A lion's mane flower:** pick one on top of the Lion's Rock
  ("You picked a beautiful lion's mane flower.").
- **Chop it** with a kitchen knife, cleaver, small axe, obsidian knife or a secret agent tool:
  "You chop the lion mane flower into small pieces."
- **The altar:** stand on the north-east mosaic square in front of the book altar (33097,32267,11)
  and use the petals on the torch:
  "You sprinkle the chopped petals into the flame. The torch begins to sparkle."
  Anywhere else: "This is not the right place. The petals are lost."

### 7. The bone shrine (second try)

- **Use** the sparkling torch on the shrine:
  "The bone shrine catches fire and you burn it down."
- **Domizian:** `mission` (or `destroyed`).
  He asks for 300 werehyaenas and werehyaena shamans.

### 8. Three hundred werehyaenas

- Kill werehyaenas and werehyaena shamans (the lairs).
  Kills since Daniel's "yes" count.
  A party counts when it really shares experience.
- The Quest Log counts: "Killed: n of 300."
- **Domizian:** `kill` (or `mission`).
  He tells you he is a werelion and gives the **Lion Ring**.
  Lost it? `lost lion ring`.

### 9. Down to the lower sanctum

- **Wear the Lion Ring** and use the lion column
  in the south-west of the sanctum's upper floor (33092,32314,11).
  Without the ring: "You are not worthy to travel by the lion's roar."
- **The statue** in the lower sanctum (33116,32307,12), first use:
  "You have to prove that you are worthy of an audience with Heliodor."
  The boss door in the north (33123,32230,12) now opens for you.

### 10. The four beasts

- Behind the door are four slabs, one per boss (level 250+):
  - Yirkas Blue Scales: slab 33123,32239,12 (drops **Yirkas' egg**)
  - Srezz Yellow Eyes: slab 33131,32252,12 (**Srezz' eye**)
  - Utua Stone Sting: slab 33123,32265,12 (**Utua's poison**)
  - Katex Blood Tongue: slab 33114,32252,12 (**Katex' blood**)
- On this step each boss **always** drops its item for you
  (in the reward chest).
- **Each boss: once every 20 hours** (new, 2026-10-02).
  Too early: "You have to wait 20 hours to face ... again!"

### 11. The statue and Heliodor

- **The statue** with all four items:
  "The items vanish. Walk over the mosaic to meet Heliodor."
- **Walk over the mosaic** next to the statue (33120,32310,12).
- **Heliodor:** `hi` ("Greetings!"), `curse`.
  You get the achievement **Drama in Darama**.
- The mosaic in his room takes you back.

### 12. The reward

- **Domizian:** `mission`.
  You get the **Lion Mosaic (Mane)** and the **Lion Mosaic (Head)**.
- **Now open for you:**
  - Domizian trades (`trade`: he buys 18 items).
  - The lion statue on top of the Lion's Rock (33137,32352,5) leads into the sanctum.
  - The door from the Hyaena Lairs (33159,32322,12).
  - The lion column works without the ring.
- After the quest he says: "My king will consider to pardon me! Thank you again!"

## GM shortcuts: jump to any step

All paths start with `Storage.Quest.U10_80.GrimvaleQuest.`
Example: `/setstorage Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Questline, 8, Yourname`

| Key (after the prefix) | Number | What it means |
|---|---|---|
| `AncientFeud.Questline` | 45154 | the step (table below) |
| `AncientFeud.PoolOfBlood` | 45155 | 1 = found |
| `AncientFeud.Stonepile` | 45156 | 1 = found |
| `AncientFeud.Pagoda` | 45157 | 1 = found |
| `AncientFeud.Skull` | 45158 | 1 = the skull heard |
| `AncientFeud.RhargusDemand` | 45159 | 1 = demand open, 2 = food given |
| `AncientFeud.Kills` | 45160 | werehyaenas killed (up to 300) |
| `AncientFeud.BossDoor` | 45161 | 1 = the boss door opens |
| `AncientFeud.Stump` | 45162 | 1 = the stump's manes taken |
| `AncientFeudDoors` | 45150 | 1 = the sanctum door (the phrase) |
| `AncientFeudShortcut` | 45151 | 1 = quest done (shortcuts) |

### Where to start

| Start at | Set | Hand over (`/i`) |
|---|---|---|
| 2. Domizian | Questline 1 | - |
| 3. report to Domizian | Questline 2, PoolOfBlood 1, Stonepile 1, Pagoda 1, Skull 1 | - |
| 4. Rhargu's demand | Questline 3 | - |
| 4. hand in the food | Questline 3, RhargusDemand 1 | `12310` haunch of boar, `33947` hard-boiled egg, `9691, 5` lion's manes, `33942` full cask |
| 5. first try at the shrine | Questline 4, RhargusDemand 2 | `34017` lit torch |
| 6. the ritual | Questline 6 (add AncientFeudDoors 1 to skip the phrase) | `34017` lit torch, `21389` lion's mane flower, `3469` kitchen knife |
| 7. burn the shrine | Questline 6 | `34016` sparkling torch |
| 8. the 300 kills done | Questline 8, Kills 300 | - |
| 9. the lion column | Questline 9 | `34080` Lion Ring |
| 10. the bosses | Questline 10, BossDoor 1 | - |
| 11. the statue | Questline 10, BossDoor 1 | `34100`, `34101`, `34102`, `34103` (the four items) |
| 11. Heliodor | Questline 11 | - |
| 12. the reward | Questline 12 | - |

Other helpers:
- `/getstorage Yourname, Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Questline` shows the step.
- `/clearcooldown Yirkas Blue Scales, Yourname` lets you fight a boss again at once.
- `/goto Domizian`, `/goto Rhargu`, `/goto Heliodor`, `/goto Daniel Steelsoul` take GOD to them.
- `/pos 33138, 32353, 5` is the top of the Lion's Rock (the stump, the flowers, the statue).
- `/pos 33124, 32262, 10` is just south of the sanctum door.

## Reset your character afterwards

1. Set every key above back to `-1`
   (`/setstorage Storage.Quest.U10_80.GrimvaleQuest.AncientFeud.Questline, -1, Yourname`, and so on, 11 keys).
2. Throw away the quest items:
   cask, goblin zombie cask, torches, petals, Lion Ring, the four boss items, both lion mosaics.
3. `/removeachievement Yourname, 510` takes Drama in Darama away.
4. `/clearcooldown <boss>, Yourname` for each boss you fought.
5. **Cannot be undone by a command:** the bosstiary kills of the four bosses
   and the experience you gained. Use a test character if that matters.
