# Moon Hunts: LunarisOT's own task system (Phase 3 #5)

**Status: approved by the owner on 2026-09-30 as written (decision D27): the design, earned-only cosmetics, and prey
wildcards with the weekly cap.** Numbers marked "estimate" are starting values, tuned in the beta.

## In one paragraph

A hunter NPC, **Orion the Moonhunter**, stands in the Adventurers' Guild, which every major temple reaches with the
free Adventurer's Stone. He gives **Moon Hunts**: kill tasks on one hunting ground (for example "Dragons: 400 dragons
or dragon hatchlings"), picked from six lists by level. A finished hunt pays **experience** (a quarter of what the
kills were worth, at your stage) and **Moon Marks**, our own points. Moon Marks raise your **hunter rank** for life
and are spent in **Orion's shop** on outfits, mounts and a few small things. No gold, no gear, no coins: the economy
keeps its value (D21) and nothing is bought power (pillar 3).

## Why this shape (research, 2026-09-30)

| Server | What they do | What we take |
|---|---|---|
| RubinOT | "Linked Tasks": a fixed chain of about 94 tasks on Adventurer Isle, one at a time, first clear pays differently from repeats; rewards gold, exp x server rate, power items (+2 tiers, boss cooldown resets). Players: early chain too slow for veterans, kill-stealing at single spawns, want more than one active task | A first-clear bonus. **Not** the power items, not one task at a time |
| Aurera | NPC Ragnar, 111 tasks in 7 ranks unlocked by task points that are never spent; fixed exp (1.5M to 150M at x200-400) plus items | Ranks from points earned for life. **Not** fixed exp (only fits high rates) |
| Gunzodus | No own system: real Grizzly Adams (capped at 10 repeats) and CipSoft's Task Board | |
| IglaOTS | NPC in two cities, four level lists, progress kept when you stop, unlimited repeats; bags that can hold Tibia Coins | Level lists, progress kept. **Not** coins as rewards |
| Real Tibia | Prey hunting tasks (Hunting Task Points, Walter Jaeger's shop: Falconer outfit, Antelope, trophies); Grizzly Adams (one point per task, ranks, bosses) | Repeatable tasks with a rest time; an exclusive cosmetic shop |

Not one 15.x real-map server publishes a points shop of its own that fits our rules, so the shop below is our own.

## How it works for a player

1. **Take a hunt.** Say "hunt" to Orion. A window lists the hunts you can take: your level's list and every list
   below it. Up to **3 hunts at once** (like prey slots and Grizzly Adams).
2. **Hunt.** A kill counts for you if you hit the creature, and for party members sharing experience nearby (the
   same rule as Tibia's own hunting tasks). Summons, Soul Pit creatures and kills by staff never count. One kill counts
   for everything at once: a Moon Hunt, a Grizzly Adams task, a prey task and the bestiary, as in real Tibia.
3. **See progress** in the client's Quest Log and quest tracker ("Dragons 123/400"), with `!hunt` anywhere, and a
   line on screen every 25%.
4. **Claim at Orion.** The hunt pays its experience and Moon Marks. That hunt then **rests for 20 hours** before you
   can take it again (real Tibia's rhythm for hunting tasks), so players move around the map and log in daily.
5. **Drop a hunt** any time to free its slot. Its kills are kept: take it again later and you go on from there.

## Rewards

- **Experience:** a quarter of the base experience of the creatures the hunt counted, times your experience stage
  when you claim. It follows the effort: harder creatures pay more, and it gets smaller as stages slow down.
  Example (estimate): 400 dragons are worth 280,000 base experience. At level 70 (stage x60) the hunt pays 4.2M on
  top of the 16.8M the kills gave, about one and a half levels.
- **Moon Marks:** List 1 pays 1 per hunt, List 2 pays 2, up to List 6 paying 6. **The first time you finish each hunt
  it pays double.**
- **No gold.** The loot from the kills is the gold. Gold rewards would feed the economy alerts (D24) and lower the
  value of gold bought on the website (D21).

How fast players earn (estimate, 25 playing days a month):

| Player | Hunts a day | Moon Marks a month |
|---|---|---|
| Level 30, List 1 | 2-3 | 60-75 (plus first-time doubles) |
| Level 150, List 3 | 2 | about 150 |
| Level 400, List 5 | 3 | about 375 |
| Level 600, List 6 | 3 | about 450 |

## Hunter ranks (Moon Marks earned for life; spending never lowers them)

| Rank | Earned | What it gives |
|---|---|---|
| Wanderer | 0 | Start |
| Tracker | 50 | Shop: Moon Backpack, Boisterous Bull |
| Hunter | 200 | Shop: Doom Knight outfit, Surly Steer |
| Moonhunter | 500 | Shop: Doom Knight addons, Obstinate Ox |
| Night Warden | 1,000 | Shop: Darklight Evoker outfit and addons, Glacier Wyrm, Bog Tyrant |
| Lunar Legend | 2,000 | Shop: Crimson Fang |

Shown in the look text ("He is a Night Warden of the Moon Hunts."), on the website's character page, and the first
character to reach Moonhunter, Night Warden and Lunar Legend goes into the Hall of Fame (D25).

## Orion's shop (prices in Moon Marks)

Every outfit and mount below is a real Tibia store cosmetic that **our store does not sell** (Canary's store catalog
is older than they are) and that no script gives. Here they become earned only, like the Falconer outfit and Antelope
at Walter Jaeger. Quest and taming rewards that we have not built yet (Glooth Glider, Shellodon, Giant Beaver...)
stay for their quests.

| Offer | Moon Marks | Rank | Notes |
|---|---|---|---|
| Moon Backpack | 50 | Tracker | 20 slots; bound to the character (cannot be traded or sold) |
| Boisterous Bull (mount) | 150 | Tracker | |
| Surly Steer (mount) | 300 | Hunter | |
| Obstinate Ox (mount) | 450 | Moonhunter | |
| Doom Knight outfit | 400 | Hunter | Real Tibia: store, Dec 2023 (600 coins) |
| Doom Knight first addon | 250 | Moonhunter | |
| Doom Knight second addon | 250 | Moonhunter | |
| Darklight Evoker outfit | 600 | Night Warden | Real Tibia: Rotten Blood bundle, 2023 (1,500 coins). Owner 2026-10-01: the top outfit, so the higher tier (swapped with the Doom Knight) |
| Darklight Evoker first addon | 350 | Night Warden | |
| Darklight Evoker second addon | 350 | Night Warden | |
| Glacier Wyrm (mount) | 700 | Night Warden | |
| Bog Tyrant (mount) | 700 | Night Warden | |
| Crimson Fang (mount) | 1,000 | Lunar Legend | |
| 5 Prey Wildcards | 20 | none | At most 10 wildcards a week, and never above the game's limit of 50 |

Everything once: 5,550 Moon Marks, about a year for a high-level player and longer for others (estimate). Outfits and
mounts go to the buying character; the backpack arrives in the Store inbox.

**Left out on purpose:** gold, Lunari or Tibia Coins (Igla's coin bags), gear or tokens that buy gear (Monzera),
Wheel of Destiny points or +tiers (bought power), exercise weapons and blessings (both are gold sinks: selling them for
Marks would take gold sinks away), boss cooldown resets (more boss loot into the economy), charm points (they are a
highscore).

## The six lists (first draft)

Built from our own map: every creature below spawns on it (646 creatures checked). During the build each group was
checked against the places listed in our monster files (each creature's bestiary "Locations"), so one hunt is one
hunting ground; three names changed to match (Werecreatures, Demon Hordes, Nimmersatt's Dragons). Kill counts aim at
roughly 45-60 minutes alone at the list's level, less in a party (estimate, tuned in the beta).

**List 1, level 8 and up, 1 Moon Mark**

| Hunt | Creatures | Kills |
|---|---|---|
| Rotworms | rotworm, carrion worm | 250 |
| Trolls | troll, swamp troll, frost troll, island troll, troll champion, troll legionnaire | 250 |
| Orcs | orc, orc spearman, orc warrior, orc shaman, orc rider, orc berserker, orc leader, orc warlord | 300 |
| Minotaurs | minotaur, minotaur archer, minotaur mage, minotaur guard | 300 |
| Dwarves | dwarf, dwarf soldier, dwarf guard, dwarf geomancer | 300 |
| Amazons | amazon, valkyrie, witch | 250 |
| Crypts | skeleton, skeleton warrior, ghoul, ghost, crypt shambler, mummy | 300 |
| Desert Insects | larva, scarab, scorpion | 300 |
| Cyclopes | cyclops, cyclops drone, cyclops smith | 250 |
| Elves | elf, elf scout, elf arcanist | 250 |
| Pirates | pirate marauder, pirate cutthroat, pirate buccaneer, pirate corsair | 300 |
| Barbarians | barbarian headsplitter, barbarian skullhunter, barbarian brutetamer, barbarian bloodwalker | 250 |

**List 2, level 50 and up, 2 Moon Marks**

| Hunt | Creatures | Kills |
|---|---|---|
| Dragons | dragon, dragon hatchling | 400 |
| Coryms | corym charlatan, corym skirmisher, corym vanguard | 500 |
| Ancient Scarabs | ancient scarab | 350 |
| Quaras | quara constrictor, mantassin, hydromancer, pincher, predator (and their scouts) | 400 |
| The Cult | novice, acolyte, adept and enlightened of the cult | 400 |
| Yalahar Mutants | mutated rat, mutated bat, mutated tiger, mutated human | 400 |
| Wyverns | wyvern | 400 |
| Vampires | vampire, vampire bride, vampire viscount | 400 |
| Zzaion Lizards | lizard templar, sentinel, snakecharmer, legionnaire, dragon priest | 400 |
| Djinns | blue djinn, green djinn, marid, efreet | 400 |
| Giant Spiders | giant spider | 300 |
| Necromancers | necromancer, priestess, bonebeast, demon skeleton, lich | 400 |

**List 3, level 100 and up, 3 Moon Marks**

| Hunt | Creatures | Kills |
|---|---|---|
| Dragon Lords | dragon lord, dragon lord hatchling | 500 |
| Frost Dragons | frost dragon, frost dragon hatchling | 500 |
| Hydras | hydra | 400 |
| Wyrms | wyrm, elder wyrm | 500 |
| Werecreatures | werewolf, werebear, wereboar, werebadger, werefox | 500 |
| Nightmares | nightmare, nightmare scion | 400 |
| Zao Lizards | lizard chosen, high guard, zaogun, legionnaire, dragon priest | 600 |
| Deeplings | deepling warrior, spellsinger, guard, elite, scout | 500 |
| Sea Serpents | sea serpent, young sea serpent | 500 |
| Oramond Minotaurs | minotaur hunter, mooh'tah warrior, worm priestess, moohtant, execowtioner | 500 |
| Glooth Factory | glooth bandit, glooth brigand, glooth golem, rustheap golem, glooth anemone | 500 |
| Lost Dwarves | lost basher, lost thrower, lost husher | 600 |
| Behemoths | behemoth | 400 |

**List 4, level 200 and up, 4 Moon Marks**

| Hunt | Creatures | Kills |
|---|---|---|
| Grim Reapers | grim reaper | 600 |
| Demons | demon | 400 |
| Demon Hordes | destroyer, hellspawn, dark torturer, hellhound, diabolic imp, plaguesmith, hellfire fighter | 700 |
| Asuras | dawnfire asura, midnight asura, frost flower asura | 700 |
| Medusas | medusa, serpent spawn | 600 |
| Draken | draken warmaster, spellweaver, elite, abomination | 700 |
| Werelions and Werehyaenas | werelion, werelioness, werehyaena, werehyaena shaman | 700 |
| The Hive | kollos, spidris, spidris elite, hive overseer | 700 |
| Roshamuul | frazzlemaw, guzzlemaw, silencer, retching horror, choking fear | 700 |
| Lost Souls | lost soul, flimsy, mean and freakish lost soul | 700 |
| Spectres | gazer spectre, ripper spectre, burster spectre | 600 |
| Ogres | ogre rowdy, ogre ruffian, ogre sage | 600 |

**List 5, level 300 and up, 5 Moon Marks**

| Hunt | Creatures | Kills |
|---|---|---|
| Cobra Bastion | cobra assassin, cobra scout, cobra vizier | 800 |
| Falcon Bastion | falcon knight, falcon paladin | 800 |
| Issavi Sphinxes | sphinx, feral sphinx, lamassu, manticore, black sphinx acolyte, priestess of the wild sun | 800 |
| Infernal Demons | vexclaw, grimeleech, hellflayer | 800 |
| Ingol | boar man, carnivostrich, harpy, liodile, rhindeer, crape man | 800 |
| Kilmaresh Ruins | bashmu, juvenile bashmu, girtablilu warrior, venerable girtablilu | 800 |
| True Asuras | true dawnfire, true midnight and true frost flower asura | 800 |
| Nagas | naga warrior, naga archer, makara | 700 |
| Nimmersatt's Dragons | dragolisk, mega dragon, wardragon | 800 |

**List 6, level 500 and up, 6 Moon Marks**

| Hunt | Creatures | Kills |
|---|---|---|
| Secret Library | the books, squids, guardians of tales, knowledge elemental, ink blob, animated feather | 1,000 |
| Soul War | the phantoms, rotten golem, branchy crawler, many faces, turbulent elemental, bony sea devil, cloak of terror, courage leech | 1,000 |
| Brachiodemons | brachiodemon, infernal demon, infernal phantom | 1,000 |
| Rotten Blood | the darklight and oozing creatures, man-maggots, mycobiontic beetle, pillars, converter | 1,000 |
| Gnomprona | sulphur spouter, stalking stalk, mantosaurus, gore horn, nighthunter, gorerilla, sabretooth and the rest of its creatures | 1,000 |
| Inferniarchs | sineater, gorger, broodrider, hellhunter, spellreaper and brinebrute inferniarch | 1,000 |

64 hunts in all (the proposal said 63: a miscount; list 2's Elementals became Wyverns, because the four elementals do not share a hunting ground). New areas get new hunts later (a list entry, no code).

**Closed until their hunting ground can be reached (2026-10-01, reachability check of every 2020-2025 area):** Nimmersatt's Dragons (the breeding ground is only reached through the 20 Years a Cook quest, not in this datapack). It stays in `moon_hunts.lua` with a `closed` reason; removing that field opens it again. Cobra Bastion was closed too until the same day's boat (level 250+, `cobra_bastion/actions_boat.lua`). So **63 hunts are offered** (list 5 has 8). Werelions and Werehyaenas is open in full since 2026-10-02: the Hyaena Lairs are free, the Lion Sanctum opens through the An Ancient Feud quest (Domizian's phrase opens its door, his Lion Ring the lower floor; `deploy/LION-SANCTUM-DESIGN.md`). One hunt is open but partly limited: Ingol (harpies, rhindeer and crape men are upstairs; Vasko opens only his laboratory, owner 2026-10-01: the deeper floors wait for the rest of The Cradle of Monsters).

## Where players see it

- **In game:** Orion (dialogue and a pick-list window), `!hunt` (your hunts, rank, Marks), the Quest Log and tracker,
  the look text, a Server Log line for Hall of Fame firsts.
- **Website:** a Moon Hunts page (how it works, all six lists with our hosted creature pictures, the shop with
  prices and ranks), the character page (rank, hunts finished, Marks earned), a new highscore list "Moon Marks
  (earned)" in the Tasks group (D26: 19 lists), Hall of Fame entries.

## How it is built (for the record)

Our usual pattern: `data/libs/systems/moon_hunts.lua` (settings, the six lists, SQL tables `lunaris_hunts_*` created at
start-up, player KV for slots), a monster death event registered on every task creature at start-up (as Killing in the
Name Of does), the NPC file, `!hunt`, website pages in plugin `lunaris-rankings`. Tests: the kill and party rules, the
20-hour rest, rewards and stage maths, every shop offer delivered once, the window flow with a bot talking to Orion,
and the start-up check that every listed creature exists.

## Owner decisions (2026-09-30)

1. The shape, the names (Orion, Moon Hunts, Moon Marks, the ranks) and the shop: approved as written.
2. The shop's outfits and mounts are earned only (never sold for coins).
3. Prey wildcards stay in the shop with the weekly cap.
4. The other real Tibia store cosmetics our store also lacked (Blade Dancer, Beekeeper and Martial Artist outfits;
   Gorgon Hydra and Bumblebee mounts) go into the coin store at real Tibia prices (D28).
