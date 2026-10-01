# Loot audit (2026-10-01)

Owner request (2026-10-01): "deep research on the loot drops for all monsters particularly using tibia wiki and any other credible source to accurately reflect the loot dropped by creatures. not the loot rate as that will change with the server but the loot type and quantity".

Snapshot of TibiaWiki taken 2026-10-01 (re-run the tools to refresh). Tools: `tools/loot-audit/` (`fetch-wiki.php` → `audit.php` → `apply.php` → `report.php`). Every single change is listed in `deploy/loot-audit-changes.txt`.

## Sources

- **TibiaWiki creature pages** (2,196 pages with the creature infobox): the loot list, amounts and rarity.
- **TibiaWiki loot statistics** (1,423 pages): what players actually got, per game version, with kill counts (reward-chest statistics for bosses).
- **TibiaWiki item pages** (2,582): the item id (Canary uses the client ids), whether it stacks, and "dropped by" (catches drops a creature's own page forgot, e.g. Arbaziloth's Inferniarch weapons).

## Rules

- **Chances of existing drops were not touched** (the owner: the rate is the server's choice).
- **Missing items** (on the creature's TibiaWiki list, not in our file) are added. Chance: the statistics' share of kills when the sample is big enough (100+ kills or 10+ drops), else the middle of TibiaWiki's rarity band (always 100%, common 40%, uncommon 12%, semi-rare 2.5%, rare 0.5%, very rare 0.12%), else 1% (coins: always).
- **Amounts** (stackable items only; others always drop one): (1) the statistics' observed range when the sample has seen the whole range (game version 10 or newer, 30+ drops and 5 drops per possible amount; e.g. Dragon Ham 1-2 in 10,517 drops although the infobox still says 1-3); (2) else the infobox amount, for bosses only widening ours (their infobox ranges come from a handful of kills), and an infobox more than 3 times the observed maximum is treated as a typo (Orc Cult Priest "1-1816"); (3) else ours, widened to anything the statistics saw.
- **Items nobody has seen it drop** are removed only when TibiaWiki lists at least 3 items for the creature, the item is in neither its list, nor any of its loot statistics, nor the item's "dropped by", and the statistics (if any) cover at least 50 kills. Entries with a sub type, text or action id stay.
- **One item in two lines** (old files split gold above 100 into two entries): merged into one line with the TibiaWiki amount.
- **Creatures with no loot here** (a boss's earlier form, a summon, a copy) get nothing added unless it is a regular creature of that very name; the rest are listed below.
- New lines are written by item id (with the name as a comment), so the engine never has to guess between two items of one name. Files changed get the line `-- TibiaOT loot audit 2026-10-01 ...` above the table. The Time Guardian's Blazing and Freezing forms keep sharing its table (Q1-016).

## Totals (they add up)

| | Count |
|---|---|
| Creature types in our monster files | 1655 |
| ... found on TibiaWiki | 1613 |
| ... not on TibiaWiki (internal forms, event and test creatures; listed below) | 42 |
| Found ones whose loot was already right | 789 |
| Found ones with changes | 824 |
| Files written | 823 (824 creatures with changes, less 1 without a loot table to change; the 2 forms that copy their boss are written with the boss's table) |
| Items added | 2430 planned - 28 not written (Monk of the Order, The Blazing Time Guardian, The Freezing Time Guardian) = 2402 written |
| Items removed (never seen; incl. merged second lines) | 396 |
| Amounts corrected | 1611 planned - 25 not written = 1586 written |
| Items removed, written | 396 |
| Our extra items kept (reasons below) | 993 |
| Items not added to creatures with no loot here | 391 (on 26 creatures) |

Why extra items were kept:

- 400: TibiaWiki lists fewer than 3 items
- 319: not in the infobox, but in the loot statistics
- 201: too few kills in the TibiaWiki statistics to say it never drops
- 53: some TibiaWiki items could not be matched
- 19: not in the infobox, but the item's page says this creature drops it
- 1: second entry of an item whose amount stays

## Left for later (also in `deploy/LAUNCH-PLAN.md`)

### Items TibiaWiki lists that our items.xml does not define (40)

They exist in the 15.11 client, but without an items.xml entry (weight, description) they were not added. Add them to items.xml, then re-run the audit.

- Abridged Promotion Scroll (TibiaWiki item id 43946, not in our items.xml): Bakragore
- Advanced Promotion Scroll (TibiaWiki item id 43950, not in our items.xml): Bakragore
- Bakragore's Amalgamation (TibiaWiki item id 43968, not in our items.xml): Bakragore
- Basalt Core (TibiaWiki item id 43859, not in our items.xml): Wandering Pillar
- Basalt Crumbs (TibiaWiki item id 43858, not in our items.xml): Darklight Emitter, Wandering Pillar
- Basic Promotion Scroll (TibiaWiki item id 43947, not in our items.xml): Bakragore
- Bloated Maggot (TibiaWiki item id 43856, not in our items.xml): Bloated Man-Maggot
- Blooded Worm (TibiaWiki item id 43857, not in our items.xml): Rotten Man-Maggot
- Bulltaur Armor Scrap (TibiaWiki item id 44738, not in our items.xml): Bulltaur Brute
- Bulltaur Hoof (TibiaWiki item id 44737, not in our items.xml): Bulltaur Brute
- Bulltaur Horn (TibiaWiki item id 44736, not in our items.xml): Bulltaur Alchemist, Bulltaur Brute, Bulltaur Forgepriest
- Chagorz Igneous Obsidian (TibiaWiki item id 43966, not in our items.xml): Chagorz
- Cursed Wood (TibiaWiki item id 43899, not in our items.xml): Ichgahal
- Darklight Figurine (TibiaWiki item id 43961, not in our items.xml): Bakragore, Chagorz, Vemiath
- Darklight Geode (TibiaWiki item id 43900, not in our items.xml): Chagorz
- Darklight Obsidian Axe (TibiaWiki item id 43781, not in our items.xml): Converter, Darklight Construct, Darklight Emitter, Wandering Pillar
- Demonic Core Essence (TibiaWiki item id 49909, not in our items.xml): Brinebrute Inferniarch, Broodrider Inferniarch, Gorger Inferniarch, Hellhunter Inferniarch, Sineater Inferniarch, Spellreaper Inferniarch
- Demonic Matter (TibiaWiki item id 49894, not in our items.xml): Brinebrute Inferniarch, Broodrider Inferniarch, Gorger Inferniarch, Hellhunter Inferniarch, Sineater Inferniarch, Spellreaper Inferniarch
- Dragon Trophy (TibiaWiki item id 44158, not in our items.xml): Dragon
- Encrypted Notes (TibiaWiki item id 44739, not in our items.xml): Bulltaur Alchemist
- Extended Promotion Scroll (TibiaWiki item id 43949, not in our items.xml): Bakragore
- Figurine of Bakragore (TibiaWiki item id 43963, not in our items.xml): Bakragore
- Ichgahal's Fungal Infestation (TibiaWiki item id 43964, not in our items.xml): Ichgahal
- Idol of the Forge (TibiaWiki item id 44742, not in our items.xml): Bulltaur Forgepriest
- Lichen Gobbler (TibiaWiki item id 43782, not in our items.xml): Meandering Mushroom, Oozing Carcass, Rotten Man-Maggot, Sopping Carcass
- Mummified Demon Finger (TibiaWiki item id 49908, not in our items.xml): Brinebrute Inferniarch, Broodrider Inferniarch, Gorger Inferniarch, Hellhunter Inferniarch, Sineater Inferniarch, Spellreaper Inferniarch
- Organic Acid (TibiaWiki item id 43778, not in our items.xml): Bloated Man-Maggot, Mycobiontic Beetle, Oozing Corpus, Sopping Corpus
- Putrefactive Figurine (TibiaWiki item id 43962, not in our items.xml): Bakragore, Ichgahal, Murcion
- Revised Promotion Scroll (TibiaWiki item id 43948, not in our items.xml): Bakragore
- Simple Jo Staff (TibiaWiki item id 51166, not in our items.xml): Dawnfly
- Spiritual Horseshoe (TibiaWiki item id 44048, not in our items.xml): Bakragore, Chagorz, Ichgahal, Murcion, Vemiath
- Staff Piece (TibiaWiki item id 44741, not in our items.xml): Bulltaur Forgepriest
- Strange Substance (TibiaWiki item id 44740, not in our items.xml): Bulltaur Alchemist
- The Essence of Chagorz (TibiaWiki item id 43504, not in our items.xml): Chagorz
- The Essence of Ichgahal (TibiaWiki item id 43502, not in our items.xml): Ichgahal
- The Essence of Murcion (TibiaWiki item id 43501, not in our items.xml): Murcion
- The Essence of Vemiath (TibiaWiki item id 43503, not in our items.xml): Vemiath
- Unstable Darklight Matter (TibiaWiki item id 43779, not in our items.xml): Darklight Matter, Darklight Striker
- Vemiath's Infused Basalt (TibiaWiki item id 43967, not in our items.xml): Vemiath
- Yellow Darklight Matter (TibiaWiki item id 43780, not in our items.xml): Darklight Source, Walking Pillar

### Creatures with no loot here that TibiaWiki gives loot (26)

Most are a boss's earlier forms, summons or copies that are right to drop nothing; check the regular ones by hand.

- Deathspawn (1 items on TibiaWiki "Deathspawn")
- Fleshslicer (15 items on TibiaWiki "Fleshslicer")
- Glitterscale (1 items on TibiaWiki "Glitterscale")
- Heoni (1 items on TibiaWiki "Heoni")
- Splasher (1 items on TibiaWiki "Splasher")
- The Collector (1 items on TibiaWiki "The Collector")
- Spidris Elite Summon (14 items on TibiaWiki "Spidris Elite")
- Phantasm Summon (16 items on TibiaWiki "Phantasm")
- Zamulosh2 (30 items on TibiaWiki "Zamulosh")
- Zamulosh3 (30 items on TibiaWiki "Zamulosh")
- Tentacle of the Deep Terror (1 items on TibiaWiki "Tentacle of the Deep Terror")
- Goshnar's Megalomania Purple (28 items on TibiaWiki "Goshnar's Megalomania")
- Feroxa (39 items on TibiaWiki "Feroxa")
- Feroxa2 (39 items on TibiaWiki "Feroxa")
- Feroxa3 (39 items on TibiaWiki "Feroxa")
- Feroxa4 (39 items on TibiaWiki "Feroxa")
- Dark Knowledge (1 items on TibiaWiki "Dark Knowledge")
- Lokathmor Stuck (38 items on TibiaWiki "Lokathmor")
- The Blazing Rose (16 items on TibiaWiki "The Blazing Rose")
- The Diamond Blossom (13 items on TibiaWiki "The Diamond Blossom")
- The Lily of Night (13 items on TibiaWiki "The Lily of Night")
- The Keeper (1 items on TibiaWiki "The Keeper")
- Spawn of the Welter (1 items on TibiaWiki "Spawn of the Welter")
- Deathslicer (1 items on TibiaWiki "Deathslicer")
- Demon Summoner (11 items on TibiaWiki "Bones")
- Mechanical Fighter (1 items on TibiaWiki "Mechanical Fighter")
- Monk of the Order (its file has no loot table at all)

### Health or experience different from TibiaWiki (165, not changed)

Not part of the loot request and they change the game's balance; many are CipSoft rebalances after 15.11 (e.g. +7.5% experience on several 2025 creatures) or internal forms. Owner decision D30 (2026-10-01): keep ours for now, may be updated later. Ours / TibiaWiki:

| Creature | Health | Experience |
|---|---|---|
| Makara | = | 5,720 / 5,180 |
| Headpecker | = | 12,026 / 12,930 |
| Antenna | 5,000 / 10,000 | = |
| Big Boss Trolliver | 150 / 140 | = |
| Cerebellum | 20,000 / 15,000 | 0 / 18,000 |
| Chagorz | 350,000 / 600,000 | = |
| Chikhaton | 20,000 / 130,000 | 20,000 / 50,000 |
| Dharalion | 380 / 390 | = |
| Glitterscale | 1,000 / 1,111 | = |
| Izcandar Champion of Winter | = | 6,900 / 55,000 |
| Mitmah Vanguard | 200,000 / 50,000 | = |
| Murcion | 350,000 / 600,000 | = |
| The Monster | 450,000 / 45,000 | = |
| The Rootkraken | = | 600,000 / 700,000 |
| Vemiath | 350,000 / 600,000 | = |
| Verminor | 80,000 / 110,000 | 35,000 / 30,000 |
| Glooth Golem | = | 1,606 / 1,930 |
| Magma Crawler | = | 3,900 / 4,250 |
| Metal Gargoyle | = | 1,278 / 1,470 |
| Rustheap Golem | = | 2,100 / 2,350 |
| Shrieking Cry-Stal | = | 13,560 / 14,580 |
| Stone Devourer | = | 2,900 / 3,650 |
| War Golem | = | 2,310 / 2,680 |
| Muglex Clan Assassin | 75 / 45 | 48 / 34 |
| Muglex Clan Footman | 50 / 30 | 25 / 24 |
| Dawnfire Asura | = | 4,100 / 3,610 |
| Fury | = | 3,600 / 4,000 |
| Midnight Asura | = | 4,100 / 3,700 |
| Shaburak Demon | = | 900 / 1,150 |
| Shaburak Lord | = | 1,200 / 1,800 |
| Shaburak Prince | = | 1,700 / 2,300 |
| Dragolisk | = | 5,050 / 4,650 |
| Mega Dragon | = | 7,810 / 7,180 |
| Wardragon | = | 5,810 / 5,340 |
| Foam Stalker | = | 3,120 / 3,525 |
| Sulphur Spouter | = | 11,517 / 12,381 |
| Mitmah Seer | = | 4,580 / 4,900 |
| Hulking Prehemoth | = | 12,690 / 13,640 |
| Elf Overseer | 220 / 500 | 200 / 290 |
| Glooth Powered Minotaur | = | 2,600 / 0 |
| Lost Husher | = | 1,100 / 1,800 |
| Minotaur Invader | = | 1,600 / 1,760 |
| Phantasm Summon | 65 / 3,950 | 1 / 4,400 |
| Terrorsleep | = | 6,900 / 7,240 |
| Gore Horn | = | 12,595 / 13,540 |
| Gorerilla | = | 13,172 / 14,160 |
| Nighthunter | = | 12,647 / 13,600 |
| Sabretooth | = | 11,931 / 12,830 |
| Rootthing Amber Shaper | = | 12,400 / 13,380 |
| Rootthing Bug Tracker | = | 9,650 / 10,420 |
| Rootthing Nutshell | = | 9,200 / 9,940 |
| Stalking Stalk | = | 11,569 / 12,440 |
| Deathstrike | = | 40,000 / 400,000 |
| Minion of Versperoth | = | 0 / 4,000 |
| Dorokoll The Mystic Stop | = | 0 / 50,000 |
| Eliz The Unyielding Stop | = | 0 / 50,000 |
| Eshtaba The Conjurer Stop | = | 0 / 50,000 |
| Malkhar Deathbringer Stop | = | 0 / 50,000 |
| Mezlon The Defiler Stop | = | 0 / 50,000 |
| Destroyed Pillar | 20,000 / 0 | = |
| Dread Minion | 4,500 / 2,500 | = |
| Minotaur Idol | 5,200 / 6,500 | = |
| Misguided Bully | = | 1,200 / 1,800 |
| Misguided Thief | = | 1,200 / 1,600 |
| The Baron from Below | = | 50,000 / 300,000 |
| The Count of the Core | 350,000 / 500,000 | = |
| Makeshift Home | 6,900 / 7,000 | = |
| Snail Slime | 4,500 / 5,000 | = |
| Brother Worm | 300,000 / 290,000 | = |
| The Fear Feaster | 300,000 / 290,000 | = |
| The Pale Worm | 420,000 / 435,000 | 30,000 / 128,000 |
| Death Dragon | = | 350 / 320 |
| Ragiaz | 280,000 / 290,000 | = |
| Shulgrax | 40,000 / 290,000 | = |
| The Shatterer | 220,000 / 80,000 | 58,000 / 0 |
| Zamulosh2 | = | 55,000 / 500,000 |
| Zamulosh3 | = | 55,000 / 500,000 |
| Damned Soul | = | 300 / 1 |
| Rage of Mazoran | = | 0 / 300 |
| Lady Tenebris | 150,000 / 250,000 | = |
| Lloyd | 64,000 / 65,000 | = |
| The Blazing Time Guardian | 150,000 / 290,000 | = |
| The Freezing Time Guardian | 150,000 / 290,000 | = |
| The Time Guardian | 150,000 / 290,000 | = |
| Lost Time | 2,000 / 4,000 | = |
| Time Keeper | 1,000 / 2,500 | = |
| Count Vlarkorth | 75,000 / 300,000 | = |
| Duke Krule | 75,000 / 290,000 | = |
| Sir Baeloc | 75,000 / 150,000 | = |
| Fetter | 13,500 / 5,500 | = |
| Regenerating Mass | 100,000 / 110,000 | = |
| Shard of Magnor | 20,000 / 205,000 | = |
| Soul Scourge | 10,000 / 6,900 | = |
| The Red Knight | 250,000 / 200,000 | = |
| Urmahlullu the Immaculate | 512,000 / 130,000 | = |
| Urmahlullu the Tamed | 512,000 / 100,000 | = |
| Urmahlullu the Weakened | = | 55,000 / 50,000 |
| Wildness of Urmahlullu | 512,000 / 70,000 | = |
| Wisdom of Urmahlullu | 512,000 / 50,000 | = |
| Xogixath | 28,000 / 35,000 | = |
| Magma Bubble | 450,000 / 150,000 | = |
| Magma Crystal | 40,000 / 22,000 | = |
| Travelling Merchant | 110 / 100 | 0 / 65 |
| Goshnar's Malice | 300,000 / 550,000 | = |
| Bony Sea Devil | = | 19,470 / 17,328 |
| Branchy Crawler | = | 17,860 / 17,324 |
| Capricious Phantom | = | 19,360 / 17,230 |
| Druid's Apparition | = | 18,870 / 21,130 |
| Poor Soul | 500 / 1,000 | = |
| Hateful Soul | = | 5,580 / 0 |
| Knight's Apparition | = | 18,870 / 21,130 |
| Monk's Apparition | = | 18,870 / 21,130 |
| Mould Phantom | = | 18,330 / 17,780 |
| Paladin's Apparition | = | 18,870 / 21,130 |
| Rotten Golem | = | 17,860 / 17,324 |
| Sorcerer's Apparition | = | 18,870 / 21,130 |
| Turbulent Elemental | = | 19,360 / 17,230 |
| Soul Cage | = | 100,000 / 0 |
| Soul Sphere | 10,000 / 15,000 | = |
| Faceless Bane | 35,000 / 17,000 | 20,000 / 14,000 |
| The Nightmare Beast | 850,000 / 750,000 | 75,000 / 255,000 |
| Drume | 80,000 / 35,000 | = |
| Warm Fire | = | 220 / 0 |
| Bone Jaw | 10,000 / 4,500 | = |
| Gorzindel | 300,000 / 350,000 | 100,000 / 55,000 |
| Grand Master Oberon | 60,000 / 30,000 | = |
| Lokathmor | = | 100,000 / 55,000 |
| Mazzinor | 300,000 / 350,000 | 100,000 / 55,000 |
| Lokathmor Stuck | = | 0 / 55,000 |
| Dragon Hoard | 999,999 / 50,000 | 0 / 600,000 |
| Control Tower | = | 3,000 / 4,500 |
| Ferumbras | = | 12,000 / 35,000 |
| Giant Spider Wyda | 20 / 1,300 | 12 / 900 |
| Glooth Battery | = | 3,000 / 4,200 |
| Adult Goanna | = | 6,650 / 6,180 |
| Boar Man | = | 7,720 / 7,100 |
| Carnivostrich | = | 7,290 / 6,710 |
| Dreadmaw | 2,000 / 3,500 | = |
| Emerald Tortoise | = | 12,129 / 13,040 |
| Liodile | = | 6,860 / 6,310 |
| Lizard Chosen | = | 2,200 / 2,530 |
| Lizard Sentinel | = | 110 / 160 |
| Lizard Templar | = | 155 / 265 |
| Mantosaurus | = | 11,569 / 12,440 |
| Mercurial Menace | = | 12,095 / 13,000 |
| Naga Archer | = | 5,150 / 4,640 |
| Naga Warrior | = | 5,890 / 5,480 |
| Noxious Ripptor | = | 13,190 / 14,180 |
| Two-Headed Turtle | = | 2,930 / 3,310 |
| Young Goanna | 6,200 / 6,950 | 6,100 / 5,250 |
| Demon Summoner | 100 / 9,500 | 0 / 3,750 |
| Hell Hole | 100 / 120 | = |
| Cursed Ape | = | 1,860 / 2,000 |
| Evil Prospector | = | 9,000 / 9,800 |
| Iks Aucar | = | 1,150 / 1,240 |
| Iks Chuka | = | 1,050 / 1,310 |
| Iks Pututu | = | 980 / 1,390 |
| Iks Yapunac | = | 3,125 / 2,340 |
| Skeleton Elite Warrior | = | 4,800 / 5,370 |
| Undead Elite Gladiator | = | 5,090 / 5,700 |
| Afflicted Strider | = | 5,700 / 6,550 |
| Sulphider | = | 13,328 / 14,330 |
| Tremendous Tyrant | = | 6,100 / 6,950 |
| Undertaker | = | 13,543 / 14,560 |
| Varnished Diremaw | = | 5,900 / 6,300 |

### Not on TibiaWiki (42)

Agressive Chicken, Alchemist Container, Clubarc The Plunderer, Mutated Visco, Pinata Dragon, Beast Hulking Prehemoth, Donkey, Old Beholder, Animated Stone Rhino, Animated Stone Golem, The Sandking Fake, The Sinister Hermit Dirty, Lovely Deer, Lovely Frazzlemaw, Lovely Polar Bear, Lovely Rotworm, Lovely Scorpion, Lovely Snake, Lovely Souleater, Lovely Yielothax, Electric Sparks, Void, Condensed Sins, An Observer Eye (imune), Demon Goblin, Generator, Overcharged Energy Elemental, Somewhat Beatable, a carved stone tile, Bright Percht Sleigh, Cold Percht Sleigh, Dark Percht Sleigh, Oberon's Bile, Oberon's Hate, Oberon's Ire, Oberon's Spite, Spyrat East, Spyrat North, Spyrat South, Spyrat West, Training Machine, Deaththrower
