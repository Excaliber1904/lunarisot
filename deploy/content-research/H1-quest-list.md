# H1 - Canonical Tibia quest list up to client 15.11

Research only (no repo changes). Built 2026-10-04 from TibiaWiki (tibia.fandom.com) through its MediaWiki API. Raw responses are cached in `research/H1-work/cache/`; scripts are `H1-work/01..16_*.php`. Machine-readable list: `research/H1-quests.json`.

## Scope and cutoff

- **Client 15.11** = builds 15.11.c5bf24 (5 Aug 2025) to 15.11.9e5d3f (14 Oct 2025). The previous major was 15.10.46b862 (Summer Update 2025, 21 Jul 2025).
- **First build after the cutoff:** 15.12.c7d92c "Newhaven Update" (21 Oct 2025). Everything whose wiki `implemented` value is 15.12 or later is listed below as post-15.11 and left out of the main list.
- **Source set:** all 370 pages in Category:Quest Overview Pages, plus every non-subpage that embeds `Template:Infobox Quest` (764 pages, including /Spoiler pages and city pages that transclude quests), plus the non-subpage members of the 16 subcategories of Category:Quests. That gives 373 quest infoboxes, 25 quest-like pages with no infobox (city pages, umbrella pages), and 1 duplicate.
- **Version to date mapping:** 700 `Updates/*` pages (Infobox Update `date` field).
- **Premium:** the wiki value is kept but does not matter for LunarisOT.
- **Level band:** uses the recommended level (first number), or the required level if that is higher. "Lvl" columns show required/recommended exactly as the wiki writes them.
- **Heuristics:** the key NPCs are the NPC pages linked most often from the overview and /Spoiler pages. Tags such as access, mount, imbuement or boss come from the reward and danger text. About 80 high-impact quests also have a hand-written impact note.

**Totals:** 358 quest pages in scope (<= 15.11; this includes 2 umbrella pages, Tibia Tales and Exchange Quests), 10 post-15.11, 4 removed or deprecated, 1 duplicate dropped.

## Totals by type and era

| Type | Total | Unknown | Classic | 7.x | 8.x | 9.x | 10.x | 11.x-12.x | 13.x-14.x | 15.x |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| main quest | 50 |  | 3 | 4 | 16 | 4 | 6 | 10 | 5 | 2 |
| access quest | 44 |  |  | 8 | 15 | 2 | 8 | 9 | 1 | 1 |
| outfit/addon quest | 53 |  |  | 15 | 6 | 6 | 4 | 15 | 6 | 1 |
| mini/side quest | 136 | 34 | 30 | 21 | 39 | 1 | 10 | 1 |  |  |
| achievement-only | 1 |  |  |  |  |  | 1 |  |  |  |
| Rookgaard/Dawnport (newbie island) | 21 | 4 | 9 | 3 | 1 | 2 | 2 |  |  |  |
| world quest / seasonal event | 14 |  |  |  | 9 | 1 |  | 3 | 1 |  |
| world change | 15 |  |  |  |  | 14 | 1 |  |  |  |
| mini world change | 24 |  |  |  |  | 15 | 9 |  |  |  |
| **All** | **358** | **38** | **42** | **51** | **86** | **45** | **41** | **38** | **13** | **4** |

Era columns: Unknown = no `implemented` value on the wiki (almost all are old free-account chest quests); Classic = 6.x and older (1997-2002); 7.x = 2002-06; 8.x = 2007-10; 9.x = 2011-13; 10.x = 2013-16; 11.x-12.x = 2016-22; 13.x-14.x = 2022-25; 15.x = 15.00-15.11 (2025).

Quest log: 132 of the 358 quests in scope have an in-game quest log entry (the wiki `log` field, or a listing on the wiki "Quest Log" page). Grouped log entries: Tibia Tales (28), Adventurers Guild (Quest) (5), The Ultimate Challenges (3), Friends and Traders (3), The Ice Islands (1), Factions (1), The New Frontier Quest (1), The Inquisition Quest (1), Outfit and Addon Quests (1).

## Top 40 by player impact (levels 8-1000)

Ranked by how much content each one gates: imbuements, hunting areas, bosses, travel, NPC trade, endgame chains, and the outfits, addons and mounts players chase. Chains that belong together share one line.

| # | Quest(s) | Ver | Lvl (req/rec) | Why |
|---:|---|---|---|---|
| 1 | Forgotten Knowledge Quest | 11.02 | 0/200 | Unlocks the whole imbuing system + 7 library bosses; no 100+ character progresses without it. |
| 2 | The Djinn War - Marid Faction + The Djinn War - Efreet Faction | 7.4 | 40/50+ | Djinn traders are the main loot sink for every level; pick one faction (lvl 40+). |
| 3 | Heart of Destruction Quest | 10.94 | 150/250+ | Unlocks Powerful Strike/Void/Vampirism/Epiphany imbuements - mandatory for 150+ builds. |
| 4 | The Shattered Isles Quest | 7.8 | 20/65+ | Opens the Liberty Bay archipelago (Goroma, Nargor, Meriana, Ramoa, Talahu, Malada, Ferumbras' Citadel). |
| 5 | In Service of Yalahar Quest | 8.40 | 80/120+ | Gates all Yalahar quarters - the classic 80-150 hunting hub; Yalahari set; Azerus. |
| 6 | The Inquisition Quest | 8.20 | 100/150+ | Demon Forge bosses, Blessing of the Inquisition, Demon Hunter outfit, top-tier item choice (100+). |
| 7 | The Pits of Inferno Quest | 7.9 | 80/130+ | Prerequisite to finish Inquisition, Hub shortcut, Soft Boots; also a Way of the Monk shrine route. |
| 8 | Bigfoot's Burden Quest | 9.60 | 80/120 | GCTS + Gnomegate hunts + Warzones 1-3; gateway to Dangerous Depths and Too Hot to Handle. |
| 9 | Dangerous Depths Quest | 11.50 | 100/200 | Warzones 4-6 bosses + Powerful Featherweight imbuement (100-200+). |
| 10 | Soul War Quest | 12.40 | 250/600? | Endgame Goshnar chain + Soul Set + Revenant outfit; Zarganash hunts (250 req, 600+ real). |
| 11 | Rotten Blood Quest | 13.20 | 250/800+ | Endgame hunts/bosses of 13.20 + Crimson Offerings + Decaying Defender outfit (800+ real). |
| 12 | Primal Ordeal Quest | 12.90 | 250/400 | Gnomprona hazard hunts/bosses, Primal Set, Ripptor mount, Fire-Fighter outfit (250-400+). |
| 13 | The Secret Library Quest | 11.80 | 250/500+ for the Secret Library bosses | Unlocks Falcon Bastion, Deep Desert, Ancestorial Grounds, Extension Site, Asura vaults, Secret Library bosses. |
| 14 | Feaster of Souls Quest | 12.30 | 250/300 | 250+ chain with 4 bosses and Netherworld/Zarganash hunts; Poltergeist outfit. |
| 15 | Grave Danger Quest | 12.20 | 250/300 | 250+ Inquisition crypt bosses; Hand of the Inquisition outfit. |
| 16 | Kilmaresh Quest | 12.20 | 0/250 | Issavi/Kilmaresh shortcuts, Regalia of Suon set, Citizen of Issavi outfit; feeds Grave Danger. |
| 17 | Threatened Dreams Quest + The Dream Courts Quest | 11.40, 12.00 | 30/100, 250/250 | Feyrist access (30+) then Dream Courts bosses + Powerful Vibrancy imbuement + Dream Warrior outfit. |
| 18 | Ferumbras' Ascension Quest | 10.90 | 150/250+ | Ruthless Seven minion bosses + Ferumbras (Ferumbras' Hat); Rift Warrior outfit (150+). |
| 19 | Killing in the Name of... Quest | 8.50 | various/various | Paw and Fur task system: boss access, Grizzly Adams shop, Lorek travel - used at every level. |
| 20 | The New Frontier Quest + Tomes of Knowledge Quest | 8.54 | 77/110+, 0/100+ | Opens Zao (south/central), Zao Palace, Corruption Hole, Esrik/Pompan trade; needed for the Zao Fire Portal. |
| 21 | Children of the Revolution Quest + Wrath of the Emperor Quest | 8.54, 8.60 | 0/70+, 80/130+ | Zao chain: Razachai/Rebel Camp/Inner Sanctum teleports, Draken gear, Warmaster addon, Wayfarer outfit. |
| 22 | Barbarian Test Quest + The Ice Islands Quest | 8.00 | 0/25, 0/130+ | Svargrond citizenship, Formorgar Mines, Helheim, Tyrsung, dogsleds, Norseman outfit. |
| 23 | The Explorer Society Quest | 7.6 | 0/110+ | Teleport network (PH-Northport, LB-Svargrond) + Calassa/Frozen Trench underwater hunting. |
| 24 | The Ape City Quest | 7.6 | 0/130+ | Banuta deeper floors + Forbidden Lands; Shaman outfit. |
| 25 | Roshamuul Quest | 10.30 | 0/200 | Guzzlemaw Valley/Upper Roshamuul (200+ nightmare hunts) + Umbral item crafting. |
| 26 | Oramond Quest + Rathleton Quest + Hero of Rathleton Quest + Dark Trails Quest | 10.50, 10.70 | 0/200, 0/150, ?/200, ?/150+ | Oramond chain: city ranks (teleports, boat routes), Jaccus Maxxen bosses, Oramond Fury Dungeon, Glooth Engineer outfit. |
| 27 | Within the Tides Quest | 12.90 | ?/150 | Marapur access (naga hunts 250-400), Giant Beaver mount item; needed for part of Primal Ordeal. |
| 28 | Grimvale Quest | 10.80 | 0/100 | Feroxa/werecreatures, Lion Sanctum shortcuts, Foxmouse mount, Oskayaat training statues. |
| 29 | Too Hot to Handle Quest | 12.70 | 80/300 | Kazordoon crypts (Antrum/Grotto/Dwelling) progressive hunts + Eldritch Caskets. |
| 30 | 20 Years a Cook Quest | 13.30 | ?/350+ | Bulltaur Lair + Nimmersatt's Breeding Ground (prime 400-700 hunts); Draccoon Herald outfit. |
| 31 | The Travelling Trader Quest | 8.10 | 0/50+ | Rashid trade - best NPC prices for valuable loot. |
| 32 | A Pirate's Tail Quest | 12.60 | 0/250 | Krakoloss mount, vocation familiar variant, Rascoohan outfit, Tentugly/Ratmiral bosses. |
| 33 | Between the Lines Quest | 15.10 | 200/? | 15.10 Book World hunts (Lion Sanctum/Asura level) + Illuminator outfit - newest 200+ content. |
| 34 | Bloody Tusks Quest + Blood Brothers Quest | 15.10, 8.40 | 250/?, 40/70+ | Vengoth chain: castle access (Blood Brothers) + 15.10 250+ hunts and Gloom Maw mount (Bloody Tusks). |
| 35 | The Cradle of Monsters Quest + Podzilla Quest + No Rest for the Wicked Quest | 13.10, 13.40, 14.10 | 250/250, 300/600+, 250/500+ | 13.x-14.x 250-300+ hunts: Ingol, Podzilla, Azzilon Doomforge; three mounts/outfits. |
| 36 | The Order of the Lion Quest + Adventures of Galthen Quest | 12.40, 12.70 | 250/250, 0/250 | Bounac Lion Set bosses, Galthen's Satchel, Royal Bounacean Advisor + Ancient Aucar outfits. |
| 37 | The Way of the Monk Quest | 15.00 | 275/? | Monk-critical: auto-attack bonus + Forceful Uppercut/Mystic Repulse spells; 10 promotion points for all. |
| 38 | Liquid Black Quest + Twenty Miles Beneath the Sea Quest | 9.40, 10.70 | 0/130+, 0/100 | Deeper Fiehonja (deeplings) and Seacrest Grounds - popular 130-250 hunts. |
| 39 | The Annihilator Quest + The Demon Oak Quest + Demon Helmet Quest + Demon Outfits Quest | 7.24, 8.20, 6.4, 9.80 | 100/130, 120/130+, 100/120+, 100/150+ | Iconic Demon outfit chain + classic top items (Magic Sword, Demon Armor, Demon Legs, Demon Helmet). |
| 40 | Citizen Outfits Quest, Hunter Outfits Quest, Knight Outfits Quest, Mage Outfits Quest, Summoner Outfits Quest, Warrior Outfits Quest + 20 more | 7.8-9.60 | varies | Classic NPC addon quests (7.8-9.x): the outfit/addon collection every player chases (addon achievements, outfit counts). |

Honourable mentions: Cults of Tibia (cult bosses, 8+/150), Krailos (depot and trade), The Postman Missions (cheaper boats), The Hidden City of Beregar (Beregar Mines), The White Raven Monastery (Isle of the Kings), Dreamer's Challenge (teleports, Nightmare/Brotherhood outfits), The Hunt for the Sea Serpent, Elemental Spheres (vocation armours), Shadows of Yalahar, The Thieves Guild, What a Foolish Quest (Jester outfit), Pilgrimage of Ashes (blessing discount).

## Full list by type and level band

Columns: Ver = wiki `implemented` (major.minor), Lvl = required/recommended, Log = has a quest log entry (Y), Impact = the curated or heuristic note (shortened; full text is in the JSON). A rank in brackets marks a top-40 entry.

### Main quest (50)

**Level band 0-49** (14)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Barbarian Arena Quest | 8.00 | 0/30+ | Y | Svargrond | A choice out of 5 different rewards per difficulty, as well as a Bronze, Silver or Gold... | Svargrond arena (3 difficulties) - goblets + reward choice per difficulty. |
| Barbarian Test Quest [22] | 8.00 | 0/25 | Y | Svargrond | Mead Horn, ability to fight in the Svargrond Arena, ability to become a citizen of Svar... | Svargrond entry test: arena, citizenship, boat with Buddel; starts The Ice Islands Quest. |
| Dreamer's Challenge Quest | 7.9 | 0/40 | Y | Abandoned Monastery and under Plains of Ha... | Achievements Lucid Dreamer, Nightmare Knight/Bone Brother, Lord Protector/Dread Lord, N... | Join Nightmare Knights or Brotherhood of Bones: many teleports, Nightmare/Brotherhood outfits and shields. |
| Goblin Merchant Quest | 9.80 | 0/35 | Y | Venore | 5200 exp, 1100 gp, achievement Task Manager | low gating impact |
| Hot Cuisine Quest | 8.50 | 35/? | Y | West of the Blue Djinn Fortress, Near Ankr... | Delicious dishes, achievement Culinary Master, Jean Pierre's Cookbook I and Jean Pierre... | low gating impact |
| Loose Ends Quest | 9.10 | 8/10 | Y | Ankrahmun, Edron, Outlaw Camp, Thais and V... | 500 experience by talking to the NPCs. There are more rewards as you complete their que... | low gating impact |
| Rottin Wood and the Married Men Quest | 8.70 | 0/20 | Y | Outlaw Camp | 2,500 gp, 1600 experience, possible chance to get Hunting Horn or Time Ring, Achievemen... | low gating impact |
| Sea of Light Quest | 8.54 | 0/25 | Y | Edron and Lost Mines (west of town), Vega | 1900 exp (400 + 500 + 1000), 1 Yellow Gem and 10 Small Diamonds. | boss fight(s) |
| Spike Tasks Quest | 10.20 | Varies/25+ | Y | The Spike and surroundings | Experience, Cave Explorer Outfits and its addons, Cave Completionist achievement. | The Spike daily tasks (25+): exp + Cave Explorer outfit. |
| The Desert Dungeon Quest | 6.1 | 20/20+ | Y | Deep below the Jakundaf Desert. | Golden Bag with 25 Platinum Coins for each participating vocation and a Green Bag with:... | low gating impact |
| The Repenters Quest | 10.10 | 0?/40 | Y | Hellgate | Doing all tasks and getting the bonus: 10,600 experience (always); Pannier Backpack (ra... | low gating impact |
| The Scatterbrained Sorcerer Quest | 8.50 | 0/8 | Y | Around Thais - Eclesius' house, Venore, Ka... | 5350 gp and 10650 experience. | low gating impact |
| Unnatural Selection Quest | 8.54 | 0/40 | Y | Mostly Zao Mountain, but takes you all ove... | Tome of Knowledge, Tribal Crest, experience, achievement Talented Dancer | low gating impact |
| Venore Daily Tasks Quest | 9.80 | 0/15 | Y | Venore | Daily: 1,000 Exp, 1,000 gp. | low gating impact |

**Level band 50-99** (10)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| A Father's Burden Quest | 8.60 | 25/50+ | Y | Edron, Zao Wailing Widow Cave, Isle of the... | 28,000 exp, 8,000 gp, Old Cape | low gating impact |
| An Uneasy Alliance Quest | 8.54 | 0?/70+ | Y | Zao. | 2x Tome of Knowledge, experience and gold coins | boss fight(s) |
| Children of the Revolution Quest [21] | 8.54 | 0/70+ | Y | Zao, Muggy Plains | 10,000 Experience, Tome of Knowledge, Serpent Crest - 2nd addon for Warmaster Outfits,... | Zao rebel chain; prerequisite for Wrath of the Emperor; Warmaster addon (Serpent Crest). |
| Kissing a Pig Quest | 8.10 | 60/70 | Y | All Free Account Cities, Femor Hills, Ghos... | 5 Gold Coins, Firlefanz, achievement Passionate Kisser. | low gating impact |
| Secret Service Quest | 8.10 | 50/60+ | Y | Begin: Thais, Venore or Carlin. Includes t... | Mysterious Package, achievements Secret Agent and only one of the following three, Top... | boss fight(s) |
| The Gravedigger of Drefia Quest | 10.10 | 50/60+ | Y | Drefia | 2 Small Emeralds, 2 Small Rubies, 3 Black Pearls, 1500 exp, Nail Case (used for Hellgri... | mount; boss fight(s) |
| The Outlaw Camp Quest | 6.4 | 45/50+ | Y | Outlaw Camp | Bright Sword, Red Gem | low gating impact |
| The Paradox Tower Quest | 6.61-6.97 | 30/50+ | Y | Paradox Tower near Kazordoon. | Up to two of the following: 10k gp, Wand of Cosmic Energy, 32 Talons and Phoenix Egg. Y... | low gating impact |
| The Queen of the Banshees Quest | 7.2 | 60/80+ | Y | Isle of the Kings underground and Ghostland | Boots of Haste, Giant Sword, Tower Shield, Stealth Ring, Stone Skin Amulet and 100 Plat... | low gating impact |
| What a Foolish Quest | 8.10 | 40*/60+ | Y | In and around Thais, Edron, Cormaya, Kazor... | A Jester Staff, a Jester Hat and Jester Outfits and addons, achievements: Allow Cookies... | Jester outfit + addons, Jester Staff/Hat. |

**Level band 100-199** (7)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| 25 Years of Tibia Quest | 12.85 | 20/100 | Y | Thais, Time Travel Dungeon | First Achievement achievement and base Formal Dress Outfits | outfit/addons; boss fight(s) |
| Elemental Spheres Quest | 8.20 | 80/100+ | Y | Edron, Elemental Spheres. | * Sorcerers: Dragon Robe * Druids: Greenwood Coat * Knights: Windborn Colossus Armor *... | Vocation armour (Dragon Robe/Greenwood Coat/Windborn Colossus/Ironworker/Spirit Bind) + elemental lord boss... |
| The Ancient Tombs Quest | 7.4 | 75/120+ | Y | Ankrahmun Tombs | Helmet of the Ancients | low gating impact |
| The Annihilator Quest [39] | 7.24 | 100/130 | Y | Edron Hero Cave. | Demon Outfits and one out of four available items: Magic Sword, Demon Armor, Stonecutte... | Iconic 100+ team quest: Demon Outfit base + Magic Sword/Demon Armor/Stonecutter Axe/Annihilation Bear. |
| The Demon Oak Quest [39] | 8.20 | 120/130+ | Y | Plains of Havoc | Herbicide achievement, ability to obtain the Demon Outfits' second addon and one out of... | Iconic 120+ challenge: Demon outfit 2nd addon eligibility + Demon Legs/Rainbow Shield/Spellbook of Ancient... |
| Vampire Hunter Quest | 8.20 | 0/100+ | Y | Hellgate, Nargor, Drefia, Edron, Kazordoon. | 186,000 Experience Points, Vampire Doll, the ability to obtain the Blood Skull in the b... | low gating impact |
| War Against the Hive Quest | 9.40 | 0/150+ | Y | Gray Beach, Quirefang | Experience, 21 Achievements (58 total points), Insectoid Outfits and addons  Insectoid... | Hive (Quirefang) tasks: Insectoid outfit + 21 achievements. |

**Level band 200-299** (10)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Adventures of Galthen Quest [36] | 12.70 | 0/250 | Y | Bounac, Edron, Port Hope Surroundings, Iks... | * Galthen and the Lost Queen: Royal Bounacean Advisor Outfits, Violet Tulip, Woodcarver... | Galthen's Satchel, Iksupan (Ancient Aucar outfit), Royal Bounacean Advisor outfit; one part needs The Order... |
| Bloody Tusks Quest [34] | 15.10 | 250/? | Y | Vengoth | Gloom Maw mount, Bat Person achievement. Ability to use Mysterious Machine on the highe... | 15.10 (summer 2025) 250+ storyline in Vengoth: new hunting grounds between Bulltaur Lair/Nimmersatt's and I... |
| Ferumbras' Ascension Quest [18] | 10.90 | 150/250+ | Y | Darashia, the Dungeons of The Ruthless Sev... | Hat Hunter Achievement, Rift Warrior Outfits, 5 Silver Tokens, Ferumbras' Teddy, 4 Fold... | Ruthless Seven minion dungeons + Ferumbras Mortal Shell (Ferumbras' Hat); Rift Warrior outfit; silver token... |
| Heart of Destruction Quest [3] | 10.94 | 150/250+ | Y | The Otherworld as reached through the vort... | Ender of the End achievement, 5 Gold Tokens, Spying Eye, Vibrant Egg, Energetic Backpac... | Otherworld bosses (World Devourer chain); unlocks Powerful Strike, Void, Vampirism and Epiphany imbuements... |
| Kilmaresh Quest [16] | 12.20 | 0/250 | Y | All the island of Kilmaresh. | The four parts of The Regalia of Suon, Sun and Sea achievement, three parts of the Sun... | Kilmaresh/Issavi island chain (250): shortcuts across the island, Regalia of Suon set, Citizen of Issavi ou... |
| Mystery of the Valley Quest | 14.12 | 0/250 | Y | * First piece: Nibelor - Inukaya * Second... |  | 14.12 chain (250 rec.) collecting three pieces in Nibelor/Inukaya, Zao/Muggy Plains, Kilmaresh/Kha'zeel; re... |
| Oramond Quest [26] | 10.50 | 0/200 | Y | Oramond, Rathleton | Earn voting points which can be used in the Rathleton Quest within the Rathleton Magist... | Oramond daily/vote tasks (Glooth Factory); earns the votes that drive Rathleton ranks. |
| The Cradle of Monsters Quest [35] | 13.10 | 250/250 | Y | Cormaya, Ingol | Mutated Abomination mount. | 13.10 250+ chain: Ingol hunting ground; Mutated Abomination mount. |
| The First Dragon Quest | 11.02 | 40/200 | Y | All over Tibia | Festive Outfits, a Porcelain Mask, 3 Colourful Feathers and a backpack containing, 3 Go... | Wiki types it as a world event (20th anniversary) but it is a permanent questline with the four First Drago... |
| The Way of the Monk Quest [37] | 15.00 | 275/? | Y | Blue Valley, Targuna, Thais, Tyrsung, Ab'd... | 10 Promotion Points and the achievement Hope of the Merudri for all vocations. It will... | 15.00 Monk vocation chain (275): 10 shrines across Tibia; for Monks +25/50% auto-attack damage and the Forc... |

**Level band 300-599** (5)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| 20 Years a Cook Quest [30] | 13.30 | ?/350+ | Y | Venore, Kazordoon, Ghostlands, Edron, Gray... | Access to Bulltaur Lair and Nimmersatt's Breeding Ground, and the base Draccoon Herald... | 350+ chain: access to Bulltaur Lair and Nimmersatt's Breeding Ground (top 400-700 hunts); Draccoon Herald o... |
| Feaster of Souls Quest [14] | 12.30 | 250/300 | Y | Brain Grounds, Netherworld, Barren Drift a... | Poltergeist Outfits, Prospectre and Beyonder achievements. | High-level (250+) chain: Brain Grounds, Netherworld, Barren Drift, Zarganash with bosses (Dread Maiden, Fea... |
| Grave Danger Quest [15] | 12.20 | 250/300 | Y | Thais, Kilmaresh, Cobra Bastion and more. | Basic Hand of the Inquisition Outfits, Inquisition's Hand Achievement | 250+ chain: Grave Danger crypt bosses (Inquisition crypts); Hand of the Inquisition outfit base; uses Kilma... |
| Primal Ordeal Quest [12] | 12.90 | 250/400 | Y | Gnomprona, Monster Graveyard, Crystal Enig... | For finishing the main questline: * The base Fire-Fighter Outfits  Fire-Fighter Male.gi... | ENDGAME (12.90): Gnomprona/Sparkling Pools hunts and Primal bosses with hazard system; Ripptor mount; Prima... |
| Too Hot to Handle Quest [29] | 12.70 | 80/300 | Y | Kazordoon, Antrum of the Fallen, Grotto of... | Two Eldritch Caskets and permission to purchase more, the Some Like It Hot Achievement,... | Kazordoon "Those Below" crypts: Antrum of the Fallen, Grotto of the Lost, Dwelling of the Forgotten (shield... |

**Level band 600+** (3)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Podzilla Quest [35] | 13.40 | 300/600+ | Y | Edron, Podzilla | You will receive an Amber Crusher Amber Crusher and the base Rootwalker Outfits. * Root... | 13.40 300+ chain: Podzilla area + bosses; Amber Crusher; Rootwalker outfit base. |
| Rotten Blood Quest [11] | 13.20 | 250/800+ | Y | Blood Vestibule, Jaded Roots, Putrefactory... | Permission to make Crimson Offerings. Base Decaying Defender Outfits | ENDGAME (13.20): Rotten Blood hunting grounds (Jaded Roots, Gloom Pillars, Putrefactory, Darklight Core) an... |
| Soul War Quest [10] | 12.40 | 250/600? | Y | Zarganash, Claustrophobic Inferno, Rotten... | One random item from the Soul Set,  Grade Symbol.gif Soul Mender achievement (under cer... | ENDGAME (12.40): Zarganash Soul War hunts + five Goshnar bosses and Goshnar's Megalomania; Soul Set (best-i... |

**Level band unknown** (1)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Measuring Tibia Quest | 11.80 | ?/? | Y | All over Tibia. | New information for the Cyclopedia Map, Discoverer Outfits and addons, 22 Achievements... | Cyclopedia map exploration; Discoverer outfit + 22 achievements (achievement hunters). |

### Access quest (44)

**Level band 0-49** (2)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| The Postman Missions Quest | 7.24 | 0/25 | Y | Begins in Kevin's office at the Tibia Post... | Cheaper parcels (10 gp), letters (5 gp), boat fares (10 gp cheaper). 6k discount in The... | Cheaper boat fares (-10 gp), parcels and letters for life; Post Officer's hat; discount in The Thieves Guil... |
| The White Raven Monastery Quest | 7.24 | 0/45+ | Y | Near Carlin, (Ghostlands and the Isle of t... | Blessed Ankh, Family Brooch, access to the Isle of the Kings | Isle of the Kings access, Blessed Ankh, Family Brooch. |

**Level band 50-99** (10)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Blood Brothers Quest [34] | 8.40 | 40/70+ | Y | Yalahar, Vengoth. | Access to Vengoth including the castle, Vampiric Crest or Yalaharian Outfits addon, 132... | Vengoth incl. the castle (vampire hunts, Arthei/Boreth/Lersatio/Marziel bosses); Yalaharian addon; Vengoth... |
| Lion's Rock Quest | 10.70 | 0/70 | Y | Lion's Rock near Darashia. | Achievement Lion's Den Explorer. Random item out of the following: The Lion's Heart, Go... | Lion's Rock area near Darashia; random gem/Lion's Heart reward. |
| The Djinn War - Efreet Faction [2] | 7.4 | 40/50+ | Y | Mal'ouquah (Green Djinn Fortress) | 600 gp, Gemmed Lamp, permission to trade with Yaman and Alesar, possibility to hunt Mar... | CORE ECONOMY: trade with Yaman/Alesar (Green Djinn) - sells/buys magic items and loot; exclusive with the M... |
| The Djinn War - Marid Faction [2] | 7.4 | 40/50+ | Y | Ashta'daramai (Blue Djinn Fortress) | 3 Small Sapphires, Gemmed Lamp, the ability to trade with Nah'Bob and Haroun, possibili... | CORE ECONOMY: trade with Nah'Bob/Haroun (Blue Djinn) - main sink for selling rings, amulets, weapons and ar... |
| The Hidden City of Beregar Quest | 8.40 | 0 (100 For The Firewa... | Y | Beregar, Fenrock, Mistrock, Ab'dendriel, Y... | Access to the Beregar Mines, Rusted Armor, Gold Ingot, 3 Small Topaz, Crystal of Focus,... | Beregar Mines access (Kazordoon west), Firewalker Boots part, Rust Remover shop. |
| The Hunt for the Sea Serpent Quest | 8.20 | 61/61 | Y | Sea Serpent Area, Svargrond | Access to Sea Serpent Spawns. | Access to the Sea Serpent spawns near Svargrond (classic 60-130 hunt). |
| The Isle of Evil Quest | 8.50 | 35/50 | Y | Kazordoon, Yalahar, Liberty Bay, Northport... | Access to the Isle of Evil, Isle of Evil (Book), Mechanical Fishing Rod, Fan Doll of Ki... | Isle of Evil access. |
| The Shattered Isles Quest [4] | 7.8 | 20/65+ | Y | Liberty Bay, Meriana, Goroma, Nargor, Edron | Ability to travel to Goroma from Liberty Bay, access to Meriana, access to Laguna Islan... | Gates the Liberty Bay archipelago: boat to Goroma, Meriana, Laguna, Nargor, Ramoa, Talahu, Malada, Morgarot... |
| The Thieves Guild Quest | 8.20 | 0/70+ | Y | Thais, Carlin, Outlaw Camp, Venore, Port H... | Ability to trade with Black Bert and one of the following items: a Modified Crossbow, a... | Black Bert trade (quest items) + Modified Crossbow/Spellbook of Warding/Assassin Dagger. |
| The Travelling Trader Quest [31] | 8.10 | 0/50+ | Y | Svargrond, Liberty Bay, Port Hope, Ankrahm... | Ability to trade with Rashid, achievement Recognised Trader. | Rashid trade (buys most valuable loot at top prices, roams cities by weekday) - big economy unlock for 50+. |

**Level band 100-199** (21)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Bigfoot's Burden Quest [8] | 9.60 | 80/120 | Y | Gnomegate and Gnomebase Alpha | Access to the Gnomish Crystal Teleport System (GCTS), Gnomegate, Gnomebase Alpha and th... | Gnome questline: GCTS teleports, Gnomegate/Gnomebase Alpha hunts and Warzones 1-3 bosses (Deathstrike, Gnom... |
| Cults of Tibia Quest | 11.40 | 8/150 | Y | Outlaw Camp, Ab'Dendriel, Edron Orc Cave,... | 325,000 Experience, the Corruption Contained achievement, a Mystery Box, aswell as one... | 8+ (150 rec.) chain of cult bosses across Tibia; vocation crowns; 325k exp. |
| Dark Trails Quest [26] | 10.50 | ?/150+ | Y | Oramond | Glooth Engineer Outfits, 15 Glooth Bags, Giant Shimmering Pearl (Green), 2 Crystal Coin... | Oramond Fury Dungeon access; Glooth Engineer outfit; Death Priest Shargon/The Ravager. |
| Formorgar Mines Hoist Quest | 8.00 | 0/120 |  | Formorgar Mines, Near Svargrond | Floor Plan of the Formorgar Mines (Book), Instructions to the Formorgar Mines Hoist (Bo... | gates access (areas/NPCs/bosses) |
| Grimvale Quest [28] | 10.80 | 0/100 | Y | Grimvale, Edron, Venore Corym Cave, Cormay... | * The Curse of the Full Moon: A chance to fight Feroxa;; * The Curse Spreads: Foxtail A... | Grimvale werecreatures + Feroxa; Lion Sanctum shortcuts and Domizian trade (An Ancient Feud); Foxmouse moun... |
| In Service of Yalahar Quest [5] | 8.40 | 80/120+ | Y | Edron, Liberty Bay, Yalahar. | Passage into the innermost area and through the gates to the city quarters; 5 Platinum... | Gates the Yalahar city quarters (Alchemist, Cemetery, Arena, Factory, Sunken, Magician, Foreigner) - the cl... |
| Krailos Quest | 10.90 | 0/100 | Y | Krailos. | Onyx Pendant, access to the Krailos depot, ability to trade with Krailos NPCs, Ogre Che... | Krailos depot and NPC trade (ogre/goblin island near Darashia). |
| Liquid Black Quest [38] | 9.40 | 0/130+ | Y | Gray Beach, Fiehonja, Edron. | Access to deeper parts of Fiehonja including Manta Rays and Deepling Guardians, a few r... | Deeper Fiehonja (Manta Rays, Deepling Guardians - 130+ hunts); Deepling outfit. |
| Rathleton Quest [26] | 10.50 | 0/150 | Y | Rathleton | Ability to vote on several topics, ability to use various teleport within Oramond, and... | Rathleton citizenship ranks: Oramond teleports, more boat routes to Oramond, voting. |
| Shadows of Yalahar Quest | 8.50 | 75/100+ | Y | Various, starts in Edron | Golem Wrench, access to Modified Gnarlhound, Golem Disassembler, 5 Platinum Coins, abil... | Telas trade and Golem Wrench (Modified Gnarlhound access). |
| The Ape City Quest [24] | 7.6 | 0/130+ | Y | Various; begins in Tiquanda | Possibility of being healed by Hairycles, ability to buy Bananas, Monkey Statue (No Hea... | Banuta deeper floors and the Forbidden Lands (popular 80-150 hunts), Hairycles healing/bananas; Shaman outfit. |
| The Explorer Society Quest [23] | 7.6 | 0/110+ | Y | Begins in Port Hope or Northport, but requ... | Ice Pick, Spectral Stone, 6 Orichalcum Pearls, 1 Crown Backpack, 5250 gp, the ability t... | Travel network: Port Hope-Northport and Liberty Bay-Svargrond teleporters, Calassa & Frozen Trench underwat... |
| The Ice Islands Quest [22] | 8.00 | 0/130+ | Y | Svargrond | Norseman Outfit, access to the Formorgar Mines, Helheim, Tyrsung, ability to use the do... | Svargrond citizenship chain: Formorgar Mines, Helheim, Tyrsung, Nibelor-Inukaya dogsleds; Norseman outfit.... |
| The Inquisition Quest [6] | 8.20 | 100/150+ | Y | Various, starts in Thais | Demon Hunter Outfit and addons  Demon Hunter Male Addon 3.gif  Demon Hunter Female Addo... | Demon Hunter outfit + addons, deeper Demon Forge (Ushuriel, Zugurosh, Madareth, Latrivan & Golgordan, Annih... |
| The New Frontier Quest [20] | 8.54 | 77*(for the last miss... | Y | Farmine, Zao, Kazordoon, Edron, Venore, Th... | Tome of Knowledge, Piggy Bank, 2 Gold Ingots, Bullseye Potion, Mastermind Potion and Be... | Farmine/Zao opener: access to southern and central Zao (lizards, draken), Warmaster outfit base; needed for... |
| The Pits of Inferno Quest [7] | 7.9 | 80/130+ | Y | Pits of Inferno, under the Plains of Havoc... | Access to the Hub Shortcut, ability to finish The Inquisition Quest, 100 Platinum Coins... | Pits of Inferno throne route + Hub shortcut; prerequisite to finish The Inquisition; Soft Boots + Arcane St... |
| Threatened Dreams Quest [17] | 11.40 | 30/100 | Y | Fields of Glory, Poacher Caves, Edron, Cor... | Access to Feyrist, Butterfly Ring, 5 Ancient Coins, 5 Rainbow Quartzes, Blossom Bag, Su... | Grants access to Feyrist (fae hunting island) - needed before The Dream Courts; low-level friendly (30+). |
| Tomes of Knowledge Quest [20] | 8.54 | 0/100+ | Y | Zao, Chazorai, Dragonblaze Peaks, Farmine,... | Ability to buy Dragon Tapestry, Minotaur Backpack, Dragon Backpack, War Drum, Didgerido... | Zao follow-up: enter Zao Palace and the Corruption Hole, trade with Esrik and Pompan (buys/sells draken & l... |
| Twenty Miles Beneath the Sea Quest [38] | 10.70 | 0/100 | Y | Seacrest Grounds beneath Oramond. | Access to the Seacrest Grounds, Blue Crystal Shard, Green Crystal Shard, Violet Crystal... | Seacrest Grounds access (Seacrest Serpents, 150+); ties into the Fire-Feathered Serpent world change. |
| Within the Tides Quest [27] | 12.90 | ?/150 | Y | Asura Palace, Marapur | Access to Marapur, Colourful Water Lily (used to tame a Giant Beaver), a Lilypad Backpa... | Access to Marapur (naga hunts, 250-400); Giant Beaver mount item; prerequisite for part of Primal Ordeal. |
| Wrath of the Emperor Quest [21] | 8.60 | 80 (Expertise door du... | Y | Primarily Zao including the Zao Rebel Camp... | Spiritual Charm, Black Jade Cobra, 100 Platinum Coins, 10 Crystal Coins, 10 Red Dragon... | Zao chain finale: teleports to Razachai, the Rebel Camp and the Inner Sanctum (draken/lizard hunts 100-250)... |

**Level band 200-299** (8)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| A Pirate's Tail Quest [32] | 12.60 | 0/250 | Y | Venore, Rascacoon, The Wreckoning | Krakoloss mount, Snowbash, Mossmasher, Sandscourge, Bladespark or Moonhunter Familiar (... | Rascacoon/The Wreckoning: Krakoloss mount, vocation familiar variant + figurine (Tentugly, Ratmiral Blackwh... |
| Between the Lines Quest [33] | 15.10 | 200/? | Y | Carlin, Edron, Kazordoon (if you're a Sorc... | Access to the Book World's hunting grounds and its teleports, a Skullfrost Figurine, Em... | 15.10 (summer 2025) 200+ storyline: Book World hunting grounds (Lion Sanctum/Asura Palace difficulty) and t... |
| Dangerous Depths Quest [9] | 11.50 | 100/200 | Y | The Gnome Deep Hub. | Ability to imbue items with Powerful Featherweight, Achievements His Days are Counted,... | Warzones 4-6 (Gnome Deep Hub) with their bosses; unlocks the Powerful Featherweight imbuement; Makeshift Wa... |
| Forgotten Knowledge Quest [1] | 11.02 | 0/200 | Y | Halls of Hope and six other areas in Tibia. | Ability to Imbue items and access to the powerful elemental protection, elemental damag... | CORE: unlocks Imbuing (elemental protection/damage, skill boost, life/mana leech, critical) - every 100+ ch... |
| Hero of Rathleton Quest [26] | 10.70 | ?/200 | Y | Jaccus Maxxen's Dungeon in Oramond. | Bag containing a Glooth Glider Blueprint, 4 Glooth Bags, 5 Platinum Coins, a Walnut. Ab... | Jaccus Maxxen's dungeon and its bosses; Raging Fire charm hunt. |
| Roshamuul Quest [25] | 10.30 | 0/200 | Y | Roshamuul | Clusters of Solace, Essences of Dread, Essences of Wishful Thinking, server-wide abilit... | Roshamuul (Guzzlemaw Valley, Upper Roshamuul - nightmares/frazzlemaws, 200+) server-wide access and Umbral... |
| The Dream Courts Quest [17] | 12.00 | 250/250 | Y | Edron, Feyrist, Tyrsung, Tiquanda, Outlaw... | Access to the Court of Summer, to the Court of Winter and to the Dream Labyrinth, abili... | Court of Summer/Winter and Dream Labyrinth bosses; Powerful Vibrancy (boots) imbuement; Dream Warrior outfi... |
| The Order of the Lion Quest [36] | 12.40 | 250/250 | Y | Bounac | Achievement Lionheart, Title Hero of Bounac and the ability to kill bosses for a chance... | Bounac bosses with Lion Set loot; prerequisite for part of Adventures of Galthen (and for 15.20 Order of th... |

**Level band 300-599** (2)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| No Rest for the Wicked Quest [35] | 14.10 | 250/500+ | Y | Edron, Azzilon Castle | Access to the Doomforge and the base Fiend Slayer Outfits:; link=Fiend Slayer Outfits l... | 14.10 250+ chain in Azzilon Castle: access to the Doomforge (doomforging) and Fiend Slayer outfit base. |
| The Secret Library Quest [13] | 11.80 | 250/500+ for the Secr... | Y | Cormaya, Asura Palace, Ancient Ancestorial... | Access to the Falcon Bastion, Deep Desert (Elite Skeletons), Ancient Ancestorial Ground... | 250+ chain unlocking Falcon Bastion, Deep Desert, Ancient Ancestorial Grounds, Extension Site, underground... |

**Level band unknown** (1)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Killing in the Name of... Quest [19] | 8.50 | various/various | Y | various | Various amounts of experience and money, ability to kill boss monsters, ability to trad... | Paw and Fur hunting tasks: boss access after tasks, Grizzly Adams trade, Lorek travel into Tiquanda, task p... |

### Outfit/addon quest (53)

**Level band 0-49** (7)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Afflicted Outfits Quest [40] | 9.10 | 0/25+ |  | Venore | Afflicted Outfits and addons, achievement Beak Doctor ;  Afflicted Male.gif  Afflicted... | outfit/addons |
| Brotherhood Outfits Quest [40] | 8.10 | 0/40-70+ |  | Plains of Havoc | Brotherhood Outfits and addons, achievement Skull and Bones ;  3.gif  3.gif | outfit/addons |
| Citizen Outfits Quest [40] | 7.8 | 0/10+ |  | Hanna (Thais), Lubo (south of Mount Sternum) | Addons for the Citizen Outfits and the achievement Exemplary Citizen;  Citizen Male Add... | outfit/addons |
| Golden Outfits Quest | 12.15 | 0/8 |  | King Tibianus (Thais) or Queen Eloise (Car... | Golden Outfits and addons as well as the respective The Golden Outfit Display. Addition... | Prestige outfit bought from monarchs for huge gold sums (store/gold sink); name on Memorials. |
| Nightmare Outfits Quest [40] | 8.10 | 0/40-70+ |  | Plains of Havoc | Nightmare Outfits and addons, achievement Nightmare Walker ; | outfit/addons |
| Nobleman Outfits Quest [40] | 7.8 | 0/8 |  | Irmana (Venore) | Addons for the Nobleman and Noblewoman Outfits, Aristocrat Achievement  Nobleman Male A... | outfit/addons |
| Royal Costume Outfits Quest | 12.80 | 0/8 |  | Percybald (Carlin) or Alyxo (Issavi). | Royal Costume Outfits and addons. Additionally, your character name will be listed on M... | Prestige outfit (gold sink/tokens); name on Memorials. |

**Level band 50-99** (11)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Barbarian Outfits Quest [40] | 7.8 | 0/70+ |  | Bron (Northport) | Addons for the Barbarian Outfits;  Barbarian Male Addon 3.gif  Barbarian Female Addon 3... | outfit/addons |
| Beggar Outfits Quest [40] | 7.8 | 0/70+ |  | Hugo (Venore), Simon the Beggar (Fibula) | Beggar Outfits and addons, achievement Life on the Streets ;  Beggar Male Addon 3.gif... | outfit/addons |
| Cave Explorer Outfits Quest | 10.20 | 80/? |  | The Spike. | Cave Explorer Outfits and addons:;  Cave Explorer Female_Addon_3.gif and the Cave Compl... | outfit/addons |
| Elementalist Outfits Quest [40] | 9.10 | 8/70+ |  | Edron, Farmine and Zao | Elementalist Outfits and addons, achievement Mystic Fabric Magic ;  Elementalist Male A... | outfit/addons; boss fight(s) |
| Hunter Outfits Quest [40] | 7.8 | 0/50+ |  | Elane (Thais) | Addons for the Hunter Outfits & the achievement Hunting with Style. ;  Hunter Male Addo... | outfit/addons |
| Knight Outfits Quest [40] | 7.8 | 0/60+ |  | Sabrehaven (NPC Morgan) and Thais (NPC Gre... | Addons for the Knight Outfits & the achievement In Shining Armor. ;  Knight Male Addon... | outfit/addons |
| Mage Outfits Quest [40] | 7.8 | 0/60-200 |  | Dark Cathedral, Edron | Addons for Mage Outfits and the achievement Alumni (if male) or Ritualist (if female) ;... | outfit/addons; boss fight(s) |
| Oriental Outfits Quest [40] | 7.8 | 0/70+ |  | Razan, Habdel(male)/Ishina, Miraia(female)... | Addons for the Oriental Outfits and the achievement One Thousand and One ;  Oriental Ma... | outfit/addons; boss fight(s) |
| Pirate Outfits Quest [40] | 7.8 | 0/70+ |  | Meriana | Pirate Outfits, addons, & achievement Swashbuckler.;  Pirate Male Addon 3.gif  Pirate F... | outfit/addons |
| Shaman Outfits Quest [40] | 7.8 | 0/80+ |  | Hairycles (Banuta), Chondur (Sabrehaven) | Shaman Outfits and addons ;  Shaman Male Addon 3.gif  Shaman Female Addon 3.gif, achiev... | outfit/addons |
| Summoner Outfits Quest [40] | 7.8 | 0/60-200 |  | Myra (Port Hope), Sandra (Edron) | Addons for the Summoner Outfits and the achievement Ritualist (if male) or Alumni (if f... | outfit/addons; boss fight(s) |

**Level band 100-199** (14)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Assassin Outfits Quest [40] | 7.8 | 0/100+ |  | Samir (Plague Spike) | Assassin Outfits and addons, achievement Swift Death ;  Assassin Male Addon 3.gif  Assa... | outfit/addons; boss fight(s) |
| Crystal Warlord Outfits Quest [40] | 9.60 | 0/120 |  | Gnomegate | Crystal Warlord Outfits and addons, achievement Crystal Clear ;  Crystal Warlord Female... | outfit/addons |
| Demon Outfits Quest [39] | 9.80 | 100/150+ |  | Edron, Plains of Havoc | Demon outfit and addons, achievement True Dedication ; | Demon outfit + addons (needs Annihilator, Demon Helmet, Demon Oak) - prestige outfit. |
| Dragon Slayer Outfits Quest | 13.21 | 0/100+ |  | Nimmersatt's Lair | Dragon Slayer Outfits | outfit/addons |
| Druid Outfits Quest [40] | 7.8 | 0/100+ |  | Ceiron (Ab'Dendriel), Ustan (Port Hope), A... | Addons for the Druid Outfits and the achievement Of Wolves and Bears ;  Druid Female Ad... | outfit/addons |
| Formal Dress Outfits Quest | 12.85 | 20/100 |  | All the locations of the 25 Years of Tibia... | Formal Dress Outfits and addons, achievement Sharp Dressed ; Formal Dress Outfits Outfi... | outfit/addons; boss fight(s) |
| Insectoid Outfits Quest [40] | 9.40 | 0/120+ |  | Gray Beach, Quirefang | Experience and Insectoid Outfits and addons, achievement Bane of the Hive ;  Insectoid... | outfit/addons |
| Norseman Outfits Quest [40] | 8.00 | 0/100+ |  | Hjaern (Svargrond) | Norseman Outfits and addons, achievement Out in the Snowstorm ;  Norseman Male Addon 3.... | outfit/addons |
| Soil Guardian Outfits Quest [40] | 9.60 | 0/120 |  | Gnomegate | Soil Guardian Outfits and addons, achievement Funghitastic ;  Soil Guardian Female_Addo... | outfit/addons |
| Warmaster Outfits Quest [40] | 8.54 | 80/130+ |  | Farmine/Zao | Warmaster Outfits and addons ;  Warmaster Male Addon 3.gif  Warmaster Female Addon 3.gi... | outfit/addons; boss fight(s) |
| Warrior Outfits Quest [40] | 7.8 | 0/100+ |  | Carlin Knight Guild, Sabrehaven Blacksmith | Addons for the Warrior Outfits ;  Warrior Male Addon 3.gif  Warrior Female Addon 3.gif... | outfit/addons; boss fight(s) |
| Wayfarer Outfits Quest [40] | 8.60 | 80/130+ |  | Farmine/Zao | Wayfarer Outfits and addons, Peazzekeeper achievement ;  Wayfarer Male Addon 3.gif  Way... | outfit/addons; boss fight(s) |
| Wizard Outfits Quest [40] | 7.8 | 0/100+ | Y | Lugri (Thais), The Queen Of The Banshees (... | Addons for the Wizard Outfits and the achievement Warlock ;  Wizard Male Addon 3.gif  W... | outfit/addons |
| Yalaharian Outfits Quest [40] | 8.40 | 80/120+ |  | Yalahar/Vengoth | Yalaharian Outfits and only one of two addons, with their respective achievement: Yalah... | Yalaharian outfit addon (one of two) - needs In Service of Yalahar. |

**Level band 200-299** (7)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Ancient Aucar Outfits Quest | 13.10 | 0/250+ |  | Tiquanda, Iksupan | Base Outfit and Addons for the Ancient Aucar Outfits and the Warrior of the Iks achieve... | outfit/addons; boss fight(s) |
| Dream Warden Outfits Quest | 10.30 | 0/250 |  | Roshamuul | Dream Warden Outfits and addons:;  Dream Warden Female_Addon_3.gif and the Dream Warden... | outfit/addons |
| Festive Outfits Quest | 11.02 | 40/200 |  | Muriel (Thais) | Festive Outfits and addons, Reason to Celebrate achievement ;  Festive Male Addon 3.gif... | outfit/addons; boss fight(s) |
| Fire-Fighter Outfits Quest | 12.90 | 250/? |  | Gnomprona | Fire-Fighter Outfits and addons, Friendly Fire Achievement; Fire-Fighter Outfits  Fire-... | outfit/addons |
| Glooth Engineer Outfits Quest | 10.50 | 0/200 |  | Oramond | Achievement Glooth Engineer and Glooth Engineer Outfits and addons:;  Glooth Engineer F... | outfit/addons |
| Rascoohan Outfits Quest | 12.60 | ?/250 |  | Venore, Rascacoon, The Wreckoning | Rascoohan Outfits and addons, achievement Honorary Rascoohan; Rascoohan Outfits  Rascoo... | outfit/addons |
| Rift Warrior Outfits Quest | 10.90 | 0/250 |  | Dungeons of The Ruthless Seven Minions, Ad... | Rift Warrior Outfits and addons:;  Warrior_Male_Addon_3.gif Rift Warrior Female_Addon_3... | outfit/addons |

**Level band 300-599** (9)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Battle Mage Outfits Quest | 11.80 | ?/300+ |  | Several locations. | Battle Mage Outfits and addons:; Battle Mage Outfits Outfit Battle Mage Male Addon 3 Ba... | outfit/addons |
| Citizen of Issavi Outfits Quest | 12.70 | 250/350 |  | Kilmaresh | Citizen of Issavi Outfits and addons, achievement Citizen of Issavi ; Citizen of Issavi... | outfit/addons |
| Dream Warrior Outfits Quest | 12.00 | 250/300+ |  |  | Dream Warrior Outfits and addons, achievement Dream Warrior. ; Dream Warrior Outfits Ou... | outfit/addons |
| Fiend Slayer Outfits Quest | 14.10 | 250/500+ |  | Edron, Azzilon | Fiend Slayer Outfits and the achievement Fiend Slayer. ;  Fiend Slayer Male Addon 3.gif... | outfit/addons |
| Hand of the Inquisition Outfits Quest | 12.20 | 250/300+ |  | All the locations of the Grave Danger Quest. | Hand of the Inquisition Outfits and addons, achievement Inquisition's Arm ; Hand of the... | outfit/addons |
| Illuminator Outfits Quest | 15.10 | 200/300+ |  | Edron, Book World | Illuminator Outfits and the achievement Illuminator. ;  Illuminator Male Addon 3.gif  I... | outfit/addons |
| Poltergeist Outfits Quest | 12.30 | 250/300 |  | Locations of the Feaster of Souls Quest. | Poltergeist Outfits and Addons, achievement Mainstreet Nightmare ; | outfit/addons |
| Rootwalker Outfits Quest | 13.40 | 300/? |  | Podzilla | Rootwalker Outfits and addons ; Rootwalker Outfits  Rootwalker Outfits ; and the achiev... | outfit/addons |
| Royal Bounacean Advisor Outfits Quest | 12.70 | 250/350 |  | Bounac, Bounacean Lion, Forest of Life | Royal Bounacean Advisor Outfits and addons, achievement King's Council ; Royal Bounacea... | outfit/addons |

**Level band 600+** (2)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Decaying Defender Outfits Quest | 13.20 | 250/700+ |  | All the locations of the Rotten Blood Quest. | Decaying Defender Outfits and addons, achievement Fully Decayed ; Decaying Defender Out... | outfit/addons |
| Revenant Outfits Quest | 12.40 | 250/700+ |  | All the locations of the Soul War Quest. | Revenant Outfits and addons, achievement Unleash the Beast ; Revenant Outfits  Revenant... | outfit/addons |

**Level band unknown** (3)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Draccoon Herald Outfits Quest | 13.30 | ?/? |  | All the locations of the 20 Years a Cook Q... | Draccoon Herald Outfits and addons ; Draccoon Herald Outfits Outfit Draccoon Herald Mal... | outfit/addons |
| Falconer Outfits Quest | 12.30 | ?/? |  | Several locations. | Falconer Outfits and addons, and the achievement Falconer.; Falconer Outfits  Falconer... | outfit/addons |
| Makeshift Warrior Outfits Quest | 11.50 | ?/? |  | Gnome Deep Hub. | Makeshift Warrior Outfits and addons:;  and Cobbled and Patched Achievement. | outfit/addons |

### Mini/side quest (136)

**Level band 0-49** (92)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Adorned UH Rune Quest | 6.4 | 0/40 |  | Edron Hero Cave. | Silver Rune Emblem (Ultimate Healing). | items/gold/exp only - low gating impact |
| Against the Spider Cult Quest | 8.10 | 42?/45 | Y | Edron Orc Cave | Terra Amulet | items/gold/exp only - low gating impact |
| Alawar's Vault Quest | 6.5 | 0/25 |  | Senja/Folda | 3 White Pearls, Broadsword, Dark Helmet, 4 Throwing Knives, Blank Rune, 33gp, Key 4501,... | items/gold/exp only - low gating impact |
| Arito's Task Quest | 8.10 | 0/20 | Y | Ankrahmun and Kha'Zeel | 50 Platinum Coins | items/gold/exp only - low gating impact |
| Barbarian Axe Quest | 6.4 | 0/40 |  | Edron Orc Cave | Barbarian Axe, Scimitar | items/gold/exp only - low gating impact |
| Battle Axe Quest | ? | 0/8 |  | Thais sewers | Battle Axe | items/gold/exp only - low gating impact |
| Berserker Treasure Quest | 6.4 | 0/40+ |  | Edron Orc Cave | 3 White Pearls and 175 gp. | items/gold/exp only - low gating impact |
| Blood Herb Quest | 6.1 | 0/20+ |  | Greenclaw Swamp, Near Venore | Blood Herb or Witchesbroom | items/gold/exp only - low gating impact |
| Circle Room Quest | ? | 32/40+ |  | Kazordoon, Western Mines | Dwarven Axe, War Hammer | items/gold/exp only - low gating impact |
| Crusader Helmet Quest | ? | 35/40+ |  | Dwarf Mines west of Kazordoon or north of... | Crusader Helmet | items/gold/exp only - low gating impact |
| Dark Armor Quest | 6.4 | 0/40+ |  | Edron Orc Cave | Dark Armor | items/gold/exp only - low gating impact |
| Dead Archer Quest | ? | 0/15+ |  | Thais Troll Cave | Bow, 5 Poison Arrow, Mana Potion, Health Potion | items/gold/exp only - low gating impact |
| Devil Helmet Quest | 5.01 | 30/40+ |  | Thais Ancient Temple | Devil Helmet, Halberd, 4 Small Sapphire | items/gold/exp only - low gating impact |
| Draconia Quest | 6.2 | 25/25+ |  | Draconia, through Hellgate, near Ab'Dendriel | Ice Rapier, Serpent Sword, Stone Skin Amulet and Energy Ring. | items/gold/exp only - low gating impact |
| Dragon Tower Quest | 7.1 | 0/25+ |  | Shadowthorn, Near Venore | 2 Small Sapphires, 30 Burst Arrows, 60 Poison Arrows, Bow, 1 Health Potion, 1 Mana Potion | items/gold/exp only - low gating impact |
| Edron Goblin Quest | 6.4 | 0/15+ |  | Edron Goblin Cave, west of town | Steel Shield, Silver Amulet | items/gold/exp only - low gating impact |
| Elephant Tusk Quest | 7.5 | 0/28 |  | East of Port Hope in Tiquanda | 2 Elephant Tusks | items/gold/exp only - low gating impact |
| Elvenbane Quest | ? | 0/35+ |  | Elvenbane Castle, near Ab'Dendriel | Morning Star, Dwarven Shield, Strong Mana Potion, Blank Rune, Spellbook, 2 Small Diamon... | items/gold/exp only - low gating impact |
| Emperor's Cookies Quest | 6.1 | 0/20+ |  | Kazordoon | Key 3800, a bag with 20+7 cookies & Key 3801 and Key 3802 | items/gold/exp only - low gating impact |
| Exchange Quests (umbrella page) | ? | 0-35/8-20 |  | Various | Exchange dropped items for Quest Items | Umbrella page for exchange mini-quests (trade dropped items for quest items). |
| Explorer Brooch Quest | 6.1 | 0/8 |  | North side of The Jolly Axeman Tavern in K... | Explorer Brooch | items/gold/exp only - low gating impact |
| Fanfare Quest | ? | 0/8 |  | Carlin Graveyard | Fanfare | items/gold/exp only - low gating impact |
| Fishing Box Quest | 8.00 | 0/40 |  | Krimhorn (near center) | 3 Green Perches, 3 Rainbow Trouts, 5 Platinum Coins | items/gold/exp only - low gating impact |
| Geomancer Quest | ? | 0/45+ |  | Mount Sternum Undead Cave, vicinity of Thais | Small Sapphire, Small Diamond, Dwarven Ring | items/gold/exp only - low gating impact |
| Ghoul Room Quest | 5.01 | 0/20 |  | Thais Ancient Temple | Garlic Necklace, Club Ring | items/gold/exp only - low gating impact |
| Giant Smithhammer Quest | 7.24 | 0/40 |  | Plains of Havoc | Talon, Giant Smithhammer, 100 gp | items/gold/exp only - low gating impact |
| Heaven Blossom Quest | ? | 0/15 |  | Shadowthorn, near Venore | Heaven Blossom | items/gold/exp only - low gating impact |
| Into The Bone Pit Quest | 8.10 | 0/8 | Y | Thais, Ancient Temple | Death Ring | items/gold/exp only - low gating impact |
| Inukaya Quest | 8.00 | 0/35+ |  | Inukaya, the Chakoyas encampment near Svar... | Shard, 48 gold, 3 Rainbow Trout. | items/gold/exp only - low gating impact |
| Iron Hammer Quest | 6.61-6.97 | 0/30+ |  | Minotaur caves near Kazordoon | Iron Hammer | items/gold/exp only - low gating impact |
| Iron Helmet Quest | ? | 0/25 |  | Plains of Havoc | Iron Helmet, Sudden Death Rune, Leather Armor, Porgol's Strange Behaviour (Book), Worn... | items/gold/exp only - low gating impact |
| Iron Ore Quest | ? | 0/8 |  | Dwarf Mines | Iron Ore | items/gold/exp only - low gating impact |
| Isle of the Mists Quest | ? | 0/40 |  | Isle of the Mists, Near Kazordoon and Venore | 2 Small Emeralds, Book | boss fight(s) |
| Jack to the Future Quest | 8.70 | 0/10 | Y | Edron | Piece of Marble Rock, 6,000 Experience Points and the Achievement Truth Be Told or You... | items/gold/exp only - low gating impact |
| Kingdom of Kormarak Quest | ? | 0/15 |  | Thais Ancient Temple | Brass Armor, Brass Helmet, Hatchet and 13 Throwing Stars. | items/gold/exp only - low gating impact |
| Life Ring Quest | ? | 0/35+ |  | Thais | Life Ring, Dragon Necklace | items/gold/exp only - low gating impact |
| Lion Trophy Quest | 8.00 | 0/45+ |  | Formorgar Mines | Lion Trophy, Shard, 2 Platinum Coins | items/gold/exp only - low gating impact |
| Longsword Quest | ? | 0/30 |  | Dusalk's Troll Clan Cave, near Dwarf Bridge | Longsword, Mirror, 3 Blank Runes, Wooden Doll, Wedding Ring, 76 gp | items/gold/exp only - low gating impact |
| Marlin Trophy Quest | 7.8 | 0/8+ |  | Goroma | Marlin Trophy | items/gold/exp only - low gating impact |
| Minotaur Leather Quest | ? | 0/10+ |  | South of Thais. | Minotaur Leather | items/gold/exp only - low gating impact |
| Mintwallin Cyclops Quest | ? | 0/25+ |  | Thais Ancient Temple | Small Diamond, two Strong Health Potions, Hatchet, Chain Helmet and a Chain Armor. | items/gold/exp only - low gating impact |
| Noble Armor Quest | ? | 35/35+ |  | Deep in a hidden cave below Mt. Sternum. | Noble Armor and Crown Helmet | items/gold/exp only - low gating impact |
| Nomads Land Quest | 8.10 | 0/15 | Y | Ankrahmun, Kha'labal | 50 Platinum Coins, Jewel Case (Nomad), The Sacred Casket (Book), 2 Small Sapphires. | items/gold/exp only - low gating impact |
| Obsidian Knife Quest | 7.8 | 0/8 |  | Ab'Dendriel and Kazordoon | Obsidian Knife | items/gold/exp only - low gating impact |
| Orc Shaman Quest | ? | 0/20 |  | Venore Orc Cave, east of Venore | Magic Light Wand, Axe Ring and Blank Rune | items/gold/exp only - low gating impact |
| Panpipe Quest | 6.1 | 0/35+ |  | Jakundaf Desert | Panpipes, 2 Small Amethysts, Power Ring | items/gold/exp only - low gating impact |
| Pilgrimage of Ashes Quest | 8.50 | 0/15+ | Y | various locations in tibia, starts at any... | all blessings with 1000 gold discount (once only), 20 platinum coins. | One-time 1,000 gp discount on all blessings - early-game utility. |
| Plate Armor Quest | 6.61-6.97 | 0/40 |  | Ghostship | Plate Armor | boss fight(s) |
| Poison Daggers Quest | 6.4 | 0/40 |  | Edron Orc Cave | 2 Poison Daggers, 30 Poison Arrows | items/gold/exp only - low gating impact |
| Power Bolts Quest | ? | 0/40+ |  | Plains of Havoc | 5 Power Bolts, 12 Burst Arrows, Two Handed Sword, The Dreammaster (Book), 6 Throwing St... | items/gold/exp only - low gating impact |
| Power Ring Quest | ? | 0/15 |  | Femor Hills | a Power Ring and a Bronze Amulet | items/gold/exp only - low gating impact |
| Ravenous Madness Quest | ? | 8/10 | Y | Rabid Wolf Cave | Knight - Protection Amulet Paladin - 25 x Poison Arrow and 25 x Burst Arrow Druid - 10... | boss fight(s) |
| Research and Development Quest | 8.70 | 0/35+ | Y | Edron | 500 experience points, 500 experience points, Achievement: Guinea Pig. | items/gold/exp only - low gating impact |
| Rest in Hallowed Ground Quest | 8.10 | 0/25+ | Y | Edron | 5 Health Potions, 5 Mana Potions | items/gold/exp only - low gating impact |
| Sam's Old Backpack Quest | 7.5 | 35/40+ |  | Ulderek's Rock, Dwarf Mines. | Dwarven Armor | items/gold/exp only - low gating impact |
| Scale Armor Quest | ? | 0/10 |  | Near Thais | Scale Armor | items/gold/exp only - low gating impact |
| Serpentine Tower Quest | 7.3 | 0/8 |  | Serpentine Tower in Ankrahmun | White Pearl | items/gold/exp only - low gating impact |
| Shaman Treasure Quest | 6.4 | 0/30 |  | Edron Orc Cave | 3 Blank Runes | items/gold/exp only - low gating impact |
| Silver Amulet Quest | 5.2 | 0/10 |  | Thais Troll Cave | Silver Amulet | items/gold/exp only - low gating impact |
| Silver Brooch Quest | ? | 0/40+ |  | Greenclaw Swamp | Silver Brooch, 2 Small Rubies, 3 Small Diamonds | items/gold/exp only - low gating impact |
| Sinatuki Quest | 8.00 | 0/8 |  | Nibelor, near Svargrond | 5 Shards, achievement Jamjam | items/gold/exp only - low gating impact |
| Skeleton Decoration Quest | 8.00 | 0/30+ |  | Tyrsung | Skeleton Decoration, 89gp, Shard | items/gold/exp only - low gating impact |
| Skull of Ratha Quest | 7.24 | 0/25+ |  | Venore Amazon Camp. | White Pearl, 2 Black Pearls, Skull of Ratha, Wolf Tooth Chain, Dwarven Ring, 100 gp, Cr... | items/gold/exp only - low gating impact |
| Small Ruby Quest | ? | 0/40 |  | Mintwallin | 1 Small Ruby | items/gold/exp only - low gating impact |
| Spike Sword Quest | ? | 0/40+ |  | A few steps north east of Triangle Tower | Spike Sword | items/gold/exp only - low gating impact |
| Steal From Thieves Quest | 8.10 | 0/20 | Y | Ankrahmun | 100 Brown Mushrooms, 100 Gold Coins | items/gold/exp only - low gating impact |
| Stealth Ring Quest | 6.61-6.97 | 0/40 |  | Minotaur Pyramid north-east of Darashia. | Stealth Ring and Protection Amulet. | items/gold/exp only - low gating impact |
| Steel Helmet Quest | 6.61-6.97 | 0/35 |  | Minotaur Tower west of Kazordoon | Steel Helmet, 47 gp, 56 gp, The Fox Is Out (Book) | boss fight(s) |
| Thais Lighthouse Quest | 3.0 | 0/25 |  | Thais | Dark Shield and Battle Hammer | items/gold/exp only - low gating impact |
| The Blessed Stake Quest | 7.8 | 0/15+ | Y | Ab'Dendriel Carlin Kazordoon Thais Venore... | Blessed Wooden Stake, achievement Blessed!. | items/gold/exp only - low gating impact |
| The Exterminator Quest | 8.10 | 0/20+ | Y | Carlin sewers | Small Sapphire, Small Ruby, Small Amethyst, Small Emerald | items/gold/exp only - low gating impact |
| The Great Dragon Hunt Quest | 10.80 | 0/40+ | Y | Kha'zeel Dragon Lairs. | Red Dragon Scale once, and one of the following every time you complete the quest: 5 Pl... | items/gold/exp only - low gating impact |
| The Mermaid Marina Quest | 7.8 | 0/10+ |  | Meriana. | Ability to deal with Marina. | NPC trade unlock |
| The Sweaty Cyclops Quest | 7.8 | 0/20+ | Y | Ab'Dendriel. | Ability to deal with A Sweaty Cyclops. | NPC trade unlock |
| The Tainted Souls Quest | 10.80 | 0/30+ | Y | Tainted Caves in the Green Claw Swamp. | Chance to fight Ekatrix. | boss fight(s) |
| The Ultimate Booze Quest | 8.10 | 0/10 | Y | Venore, Kazordoon | Light Shovel, 10 Platinum Coins, 100 Experience Points | items/gold/exp only - low gating impact |
| Throwing Star Quest | ? | 0/30+ |  | Thais Ancient Temple | 10 Throwing Stars | items/gold/exp only - low gating impact |
| Tibia Tales (umbrella page) | 8.10 | 0 - 61/10 - 80+ | Y | All over Tibia | Various items and valuables. | Umbrella page for 28 small NPC missions grouped under "Tibia Tales" in the quest log (each has its own page... |
| Time Ring Quest | 7.1 | 0/40 |  | Venore, Shadowthorn | Time Ring, Elven Amulet, Crystal Ball | boss fight(s) |
| Tinder Box Quest | 10.37 | 0/25 |  | Chyllfroest. | Tinder Box. | items/gold/exp only - low gating impact |
| To Appease the Mighty Quest | 8.10 | 30/30 | Y | Darashia, Ashta'daramai, Mal'ouquah | 20 Platinum Coins | items/gold/exp only - low gating impact |
| To Blind the Enemy Quest | 8.10 | 0/30+ | Y | Ab'Dendriel, Elvenbane castle | 10 Platinum Coins, Elven Amulet | items/gold/exp only - low gating impact |
| To Outfox a Fox Quest | 8.10 | 0/35 | Y | Dwarf Mines | Mining Helmet, ability to start the Turmoil of War Task. | items/gold/exp only - low gating impact |
| Top of the City Quest | 8.40 | 0/40 | Y | Yalahar, Former Trade Quarter. | 10 Heaven Blossoms. | items/gold/exp only - low gating impact |
| Tower Defence Quest | 8.10 | 0/10+ | Y | Carlin, Femor Hills | 50 Shiver Arrows, 50 Earth Arrows, 50 Flaming Arrows, 50 Flash Arrows | items/gold/exp only - low gating impact |
| Treasure Island Quest | 7.8 | 0/40 |  | Treasure Island | Unknown | items/gold/exp only - low gating impact |
| Triangle Tower Quest | ? | 0/40 |  | Triangle Tower | Garlic Necklace, Dwarven Ring and 2 Small Sapphires | items/gold/exp only - low gating impact |
| Troll Cave Quest | 6.4 | 0/12 |  | Edron Troll Cave, west of town | Brass Legs, Garlic Necklace | items/gold/exp only - low gating impact |
| Troll Sabotage Quest | 8.20 | 0/10 | Y | Edron. | Elvenhair Rope or 200gp and Jerom's Family Necklace. | items/gold/exp only - low gating impact |
| Voodoo Doll Quest | 7.24 | 0/35+ |  | Green Claw Swamp. | Voodoo Doll (King), Magic Light Wand. | items/gold/exp only - low gating impact |
| Waterfall Quest | 8.10 | 0/35+ |  | Near Forbidden Lands in Tiquanda | Pirate Backpack, Pirate Hat, Dwarven Ring | boss fight(s) |
| Waterskin of Mead Quest | 8.00 | 0/40+ |  | Formorgar Mines | Berserk Potion, 82gp, Waterskin of Mead | items/gold/exp only - low gating impact |

**Level band 50-99** (36)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| An Interest In Botany Quest | 8.60 | 0/50+ | Y | Farmine, Zao Wailing Widow Cave | 1,000 gp, Sedge Hat, 3000 exp. | items/gold/exp only - low gating impact |
| Behemoth Quest | 7.2 | 80/80 |  | Edron (Cyclopolis) | Demon Shield, Golden Armor, Guardian Halberd, Platinum Amulet, Life Ring, Crystal Ring,... | items/gold/exp only - low gating impact |
| Berserk Potion Quest | 8.00 | 0/50+ |  | Helheim, near Svargrond | Berserk Potion, 2 Platinum Coins, Shard, 3 Demonic Essence | items/gold/exp only - low gating impact |
| Black Knight Quest | 7.1 | 50/50+ |  | Villa Scapula, north of Venore | Crown Armor, Crown Shield | boss fight(s) |
| Braindeath Quest | 8.50 | 0/70+ |  | Fenrock, near Beregar. | A Red Backpack with 2 Great Health Potion, Mana Potion, Shovel, Rope, and 13 Platinum C... | items/gold/exp only - low gating impact |
| Crystal Wand Quest | ? | 60/70+ |  | Demona Warlock area. | Crystal Wand, Silver Rune Emblem (SD), Twinkiller Rune (Book) | items/gold/exp only - low gating impact |
| Darashia Dragon Quest | 8.50 | 40/60+ |  | Darashia Dragon Lair | Life Ring | items/gold/exp only - low gating impact |
| Deeper Fibula Quest | 5.0 | 50/60+ |  | Fibula | Knight Axe, Warrior Helmet, Elven Amulet, Tower Shield, Dwarven Ring | items/gold/exp only - low gating impact |
| Demona Ring Quest | ? | 60/70+ |  | Demona. | Energy Ring, Stealth Ring. | items/gold/exp only - low gating impact |
| Double Hero Quest | 6.4 | 0/70 |  | Edron Hero Cave | Club Ring, Red Gem | items/gold/exp only - low gating impact |
| Fire Axe Quest | 6.4 | 60/70+ |  | Edron Dragon Lair | Fire Axe, Ring of Healing, Dragon Necklace, 7 Small Diamonds | items/gold/exp only - low gating impact |
| Frost Dragon Quest | 8.00 | 0/50 |  | Okolnir, near Svargrond | 1 Shard, 1 Bullseye Potion and 10 Platinum Coins. | items/gold/exp only - low gating impact |
| Griffin Shield Quest | ? | 30/50 |  | Gates of Demona, deep inside the Maze of L... | Griffin Shield, Dwarven Axe, Obsidian Lance | items/gold/exp only - low gating impact |
| Hidden Threats Quest | 11.50 | 0/50 | Y | Corym Mines. | 2 Gold Nuggets, 1 Small Ruby, 1 Small Emerald and 1 Small Amethyst. | boss fight(s) |
| Hunting for Tokens Quest | 10.10 | 0/50+ | Y | All over the Tibian lands. | Trade unique items. | items/gold/exp only - low gating impact |
| Hydra Egg Quest | 7.6 | 0/70+ |  | Port Hope | Hydra Egg | items/gold/exp only - low gating impact |
| Koshei the Deathless Quest | 8.10 | 40/70+ | Y | Darashia | Koshei's Ancient Amulet or Blue Legs (also 50 Platinum Coins, but you will need to sacr... | boss fight(s) |
| Lone Medusa Quest | 8.50 | 0/70+ |  | Vandura Mountain | 4 Black Pearls | items/gold/exp only - low gating impact |
| Machinery of War Quest | 8.20 | 50/50+ | Y | Thais, Orc Fortress | 1,000 exp for each mission, 2,000 exp once you have achieved the highest rank. | items/gold/exp only - low gating impact |
| Mad Mage Room Quest | 7.24 | 40/50+ |  | Thais Ancient Temple | Hat of the Mad, Stone Skin Amulet and Star Amulet in Quest boxes. Silver Dagger and som... | items/gold/exp only - low gating impact |
| Mastermind Potion Quest | 8.00 | 0/90 |  | Formorgar Mines. | 2 Mastermind Potions, 78 gp and 123 gp, 1 Green Perch, 2 Rainbow Trout | items/gold/exp only - low gating impact |
| Medusa Shield Quest | 7.3 | 60/70 |  | Drefia west of Darashia | Medusa Shield, Skull Staff, Blue Robe | boss fight(s) |
| Naginata Quest | ? | 40/50+ |  | Thais Dragon Lair | Naginata | items/gold/exp only - low gating impact |
| Orc Fortress Quest | 6.1 | 40/50+ |  | Orc Fortress, near Ab'Dendriel | Knight Armor, Knight Axe, Fire Sword | items/gold/exp only - low gating impact |
| Ornamented Shield Quest | 5.1 | 0/70 |  | Plains of Havoc Dragon Lair | Brown Bag containing Key 3702, Might Ring, Dragon Necklace, Spike Sword, Devious Dragon... | boss fight(s) |
| Purple Tome Quest | ? | 60/70+ |  | Demona | Tibia Map (Book), Fields of Glory Map (Book) and Purple Tome. | items/gold/exp only - low gating impact |
| Realm of Dreams Quest | 9.44 | 40/60 |  | Northern Ankrahmun Dragon Lair. | Beach Backpack containing: Music Box, Blue Rose, Dracoyle Statue, Black Pearl, Red Drag... | items/gold/exp only - low gating impact |
| Ring Quest | 7.1 | 0/60 |  | Edron Hero Cave | Time Ring, Sword Ring. | items/gold/exp only - low gating impact |
| Six Rubies Quest | ? | 0/50 |  | Thais Ancient Temple | Six Small Rubies | items/gold/exp only - low gating impact |
| Small Sapphire Quest | 10.10 | 0/50 |  | Drefia. | Small Sapphire, 50 Gold Coins, Women Seduced (Book), Travel Expenses (Book). | travel/teleport route |
| Spirithunters Quest | 8.70 | 0/70+ | Y | Edron, Ghostlands, Drefia or Mount Sternum... | Varies depending on chosen difficulty:; 1,000 exp and 500 gp for the simplest task (Gho... | items/gold/exp only - low gating impact |
| Strong Potions Quest | 8.10 | 0/60 |  | Edron Hero Cave | 5 Strong Mana Potions. | items/gold/exp only - low gating impact |
| The Cursed Crystal Quest | 10.70 | 0/90 | Y | Crystal Gardens near Nargor. | Crystal Shard and an Eye Patch, a Peg Leg, a Hook or a Pirate Backpack, achievement Wai... | items/gold/exp only - low gating impact |
| Treasure Hunt Quest | 8.50 | 35 (The Shattered Isl... | Y | Liberty Bay, Edron, Tiquanda, Nargor and m... | 3 Gold Ingots, Bejeweled Ship's Telescope. | travel/teleport route |
| Vampire Shield Quest | 6.4 | 70/80 |  | Edron Hero Cave | Vampire Shield, Dragon Lance, Strange Symbol, Black Pearl, Mysterious Fetish | items/gold/exp only - low gating impact |
| Wedding Ring Quest | 6.4 | 0/70+ |  | Edron Hero Cave | Wedding Ring, Dragon Necklace. | items/gold/exp only - low gating impact |

**Level band 100-199** (5)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Demon Helmet Quest [39] | 6.4 | 100/120+ |  | Edron Hero Cave | Demon Outfits' first addon as well as Demon Helmet, Demon Shield and Steel Boots. | Demon Helmet/Shield/Steel Boots + Demon outfit first addon. |
| Formorgar Mines Quest | 8.00 | 0/120 |  | Formorgar Mines, Near Svargrond | Shard, 100 gp, Bullseye Potion, Crossbow, 20 Power Bolts | items/gold/exp only - low gating impact |
| Opticording Sphere Quest | 10.10 | 100/150 |  | Ab'Dendriel, Horestis Tomb, Venore, Fiehon... | Mysterious Metal Egg, Lightsphere, The Supreme Cube, a Monolith of the Planes and the P... | boss fight(s) |
| Parchment Room Quest | 7.2 | 0/120 |  | Edron Hero Cave | Brown Bag containing Key 6010, Bone, Stealth Ring, 2 Talons, Skull. | items/gold/exp only - low gating impact |
| The Spirit Will Get You Quest | 8.60 | 0/130+ | Y | Souleater Mountains in Zao, near the Zao R... | 50 points of experience per level you have, and the ability to obtain the addons of the... | outfit/addons |

**Level band 200-299** (3)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Asura Palace Quest | 10.80 | 0/200+ |  | Asura Palace. | 3 Small Rubies, 3 Small Sapphires, loot of The Flaming Orchid, achievement Lost Palace... | items/gold/exp only - low gating impact |
| Nightmare Teddy Quest | 10.80 | 0/250+ |  | Nightmare Isles. | Nightmare Teddy. | items/gold/exp only - low gating impact |
| The Lost Brother Quest | 10.80 | 0/200+ | Y | Tiquanda, Asura Palace. | 3000 experience points, ability to trade with Tarun, a Red Gem, and the achievement Los... | NPC trade unlock |

### Achievement-only (1)

**Level band 100-199** (1)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Cartography 101 Quest | 10.80 | 0/100 | Y | Begin at Adventurers' Guild, then all over... | Achievement Cartography 101. | low gating impact |

### Rookgaard/Dawnport (newbie island) (21)

**Level band 0-49** (21)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Bear Room Quest | 5.2 | 0/6 |  | Rookgaard main cave. | Chain Armor, Brass Helmet, 12 Arrows and 40 gp | items/gold/exp only - low gating impact |
| Captain Iglues Treasure Quest | ? | 0/5 |  | Below the Rookgaard Poison Spider tower. | Treasure of Captain Iglue (Book) and some Salmon. | items/gold/exp only - low gating impact |
| Child of Destiny Quest | 9.80 | 0/? | Y | Festival of Initiates | Mean Knight Sword, Studded Shield, Small Health Potion, Sorc and Druid Staff, 3 Meat, 3... | items/gold/exp only - low gating impact |
| Citizen Outfits Quest on Rook | 7.8 | 0/6 |  | Norma (Hat) and Amber (Backpack) | Addons for the Citizen Outfits;  Citizen Male Addon 3.gif  Citizen Female Addon 3.gif | outfit/addons |
| Combat Knife Quest | 5.2 | 0/1 |  | Rookgaard | Combat Knife | items/gold/exp only - low gating impact |
| Dawnport Quest | 10.55 | 2 - 20/2 | Y | Dawnport | 350 Gold Coins. | items/gold/exp only - low gating impact |
| Doublet Quest | ? | 0/1 |  | Tom's Stable on Rookgaard | Doublet | items/gold/exp only - low gating impact |
| Dragon Corpse Quest | 5.2 | 0/5 |  | Deep in Rookgaard wilderness. | Bag containing Copper Shield and Legion Helmet. | items/gold/exp only - low gating impact |
| Druid Outfits Quest on Rook | 7.8 | 0/5 |  | Tom | Paws Addon for the Druid Outfits;  Druid Male Addon 1.gif  Druid Female Addon 1.gif | outfit/addons |
| Goblin Temple Quest | ? | 0/6 |  | Rookgaard Goblin Temple | 50 gp, 4 Snowballs, 5 Small Stones, Sandals, Pan and a Vial of Milk. | items/gold/exp only - low gating impact |
| Katana Quest | 5.2 | 0/6 |  | Rookgaard, Rotworm Dungeon under graves 12... | Katana, Viking Helmet, Key 4603 | items/gold/exp only - low gating impact |
| Minotaur Hell Quest | 5.2 | 0/6 |  | Rookgaard | Carlin Sword, 4 Poison Arrows, 10 Arrows and a Fishing Rod | boss fight(s) |
| Pick Quest | ? | 0/4 |  | Rookgaard. | Small Axe that you can exchange for Pick. | items/gold/exp only - low gating impact |
| Present Quest | 5.2 | 0/6 |  | Near the Bear Room Quest. | Backpack containing Jug, Plate, Cup and a Present or a Legion Helmet. | items/gold/exp only - low gating impact |
| Rapier Quest | 5.2 | 0/1 |  | Rookgaard sewers | Rapier | items/gold/exp only - low gating impact |
| Short Sword Quest | 5.2 | 0/2 |  | Rookgaard. | Notebook or Short Sword. | items/gold/exp only - low gating impact |
| Small Health Potion Quest | 8.20 | 0/6 |  | Premium side of Rookgaard. | Small Health Potion. | items/gold/exp only - low gating impact |
| Studded Legs Quest | 7.11 (2) | 0/5 |  | North-west side of Rookgaard. | Honey Flower that you can change for Studded Legs | items/gold/exp only - low gating impact |
| Studded Shield Quest | 6.0 | 0/3 |  | North-east Rookgaard. | Banana which can be traded for a Studded Shield | items/gold/exp only - low gating impact |
| The Rookie Guard Quest | 9.10 | 0 - 5/2 | Y | Rookgaard | Sabre, Sword, Brass Helmet, Studded Armor, Leather Legs, Leather Boots, Studded Shield,... | boss fight(s) |
| Tutorial | 10.32 | 0/? |  | Beneath Dawnport. | Backpack, Rope, Torch, 3 Gold Coins. | items/gold/exp only - low gating impact |

### World quest / seasonal event (14)

**Level band 0-49** (13)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| A Piece of Cake | 8.70 | 0/8 |  | Carlin, Thais, Edron, Darashia or Liberty... | Successful worlds get seven days of 25% more health and mana regeneration and an experi... | low gating impact |
| A Pirate's Death to Me | 8.70 | 0/8 |  | Thais Lighthouse, cave below Calcanea and... | 4 Achievements (11 total points), 20 Platinum Coins and a Pirates Surprise in a Pirate... | low gating impact |
| Annual Autumn Vintage | 8.70 | 0/8 |  | Thais | If the world finishes the quest, Health and Mana Potions' effects will be enhanced by 3... | low gating impact |
| Bewitched | 8.70 | 0/8 |  | Green Claw Swamp. | Points that can be exchanged with Minzy for Potions and Raven decorations, up to 8 Achi... | boss fight(s) |
| Demon's Lullaby | 8.70 | 0/30 |  | Starts in Jakundaf Desert. Random: Ab'Dend... | Achievements Baby Sitter and Nanny from Hell, a demon baby doll (Evilina, Impward, Mean... | low gating impact |
| Last Creep Standing | 8.70 | 0/20+ |  | Darashia (north of town, 129.238 126.108 7... | Shapeshifter Ring, Reward Box, the Master Shapeshifter achievement and a temporary 20%... | low gating impact |
| Nimmersatt's Lair | 13.21 | 0/0 |  | Northwest of Carlin, 125.252 123.102 7 1.... | A chance to obtain the Bottled Dragon Breath, necessary to obtain the Dragon Slayer Out... | outfit/addons |
| Orcsoberfest | 12.20 | 0/8 |  | Orcsoberfest Island | Festive points that can be exchanged for different rewards; 50% XP boost for creatures... | mount; outfit/addons |
| Rise of Devovorga | 8.61 | 20/20 | Y | Vengoth | World Reward * Increased health and mana regeneration by 50%, and XP for Extra Dimensio... | boss fight(s) |
| Spring into Life | 9.50 | 0/8 |  | Tibian cities and Dragon Lairs | Dragon Hatchlings yelds 25% more experience. Coloured Eggs, Candies, Bars of Chocolate,... | low gating impact |
| The Colours of Magic | 8.70 | 0/8 |  | All over tibia | One week of benefits depending on the winning wizard as well as the possibility of obta... | low gating impact |
| The Lightbearer | 8.50 | 0/20 |  | Various - starts in Yalahar. | * Various, depending on torches lit * 2 Achievements + World Quest achievement I Did My... | mount |
| Tibia Anniversary | 12.02 | 0/? |  | Thais | 15% Bonus Experience Rate, chance to obtain unique items. | low gating impact |

**Level band 100-199** (1)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Winterlight Solstice | 12.02 | ?/100 |  | Percht Island | Opportunity to obtain the Sleigh mounts, increased (2x) Respawn rate, increased (2x) Ma... | outfit/addons; boss fight(s) |

### World change (15)

**Level band 0-49** (7)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Awash World Change | 9.10 | None/25 |  | Kazordoon | Until the next server save, for all players on the server: access to Deepling Scout min... | gates access (areas/NPCs/bosses); travel/teleport route; boss fight(s) |
| Horse Station World Change | 9.10 | 0/8 |  | East of Thais, West of Venore. | Ability to rent Horses (applies to entire server, even free account players). Also duri... | mount |
| Insectoid Invasion World Change | 9.10 | 0/20 |  | Greenshore | Ability to kill Insectoid Scouts for 15 charm points. | low gating impact |
| Overhunting World Change | 9.10 | 0/20 |  | Forests around Ab'Dendriel and near Carlin... | White Deer can be mounted when they are not overhunted. | mount |
| Swamp Fever World Change | 9.10 | 0/8 |  | Venore. | Potential to obtain Slug Drug and some strange pieces of cloth | low gating impact |
| Thornfire World Change | 9.10 | None/30 |  | Shadowthorn | Crystal Wolf (Mount), achievement Firefighter, Firestarter loot: Coal, Flintstone | mount |
| Twisted Waters World Change | 9.10 | 0/20 |  | Lake Equivocolao in Tiquanda, north of Por... | Potential to catch Shimmer Swimmer, Biodegradable achievement. | low gating impact |

**Level band 50-99** (2)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Steamship World Change | 9.10 | 0/60 |  | Thais | Until the next server save: ability to travel from Thais to Kazordoon; access to Robson... | gates access (areas/NPCs/bosses); travel/teleport route |
| Their Master's Voice World Change | 9.10 | 8+/80+ |  | Edrons - Mad Mage Dungeon, 130.33 124.95 7 8. | Potential to loot items for Elementalist Outfit, and a Golden Can of Oil. | outfit/addons; boss fight(s) |

**Level band 100-199** (6)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Deeplings World Change | 9.40 | 0/130 |  | Quirefang | Access to more areas. | gates access (areas/NPCs/bosses) |
| Demon Wars World Change | 9.10 | 0/100 |  | Edron (Hero Cave) | Chance to obtain the achievements Shaburak Nemesis and Askarak Nemesis | low gating impact |
| Hive Born World Change | 9.40 | 0/150 |  | Quirefang. | Access to the inner Hive Born, possibility to complete the Insectoid Outfits Quest and... | gates access (areas/NPCs/bosses); mount; outfit/addons |
| The Fire-Feathered Serpent World Change | 10.70 | 0/100 |  | Seacrest Grounds | Chance to complete the Twenty Miles Beneath the Sea Quest and get the achievements Mind... | low gating impact |
| The Mage's Tower World Change | 9.10 | 0/100 |  | Zao Steppe, another dimension | Raging Mage, Yielothax loot. Access to Uniwheel (Mount). | gates access (areas/NPCs/bosses); mount; boss fight(s) |
| The Mummy's Curse World Change | 9.10 | None/100 |  | Horestis Tomb near Ankrahmun. | Access to Sandstone Scorpion for mounting. | gates access (areas/NPCs/bosses); mount; boss fight(s) |

### Mini world change (24)

**Level band 0-49** (17)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Bank Robbery Mini World Change | 9.40 | 0/25 |  | Ab'Dendriel (Dwarf Mines), Carlin (Ghostla... | Achievements Honest Finder and Goldhunter, 10 Platinum Coins. | low gating impact |
| Bored Mini World Change | 9.40 | 0/8 |  | Green Claw Swamp | Achievements Torn Treasures and Someone's Bored, Ability to obtain a Torn Teddy. | low gating impact |
| Chakoya Iceberg Mini World Change | 10.80 | 0/15 |  | Northern Tiquanda | None | low gating impact |
| Chyllfroest Mini World Change | 10.37 | 0/25 |  | Chyllfroest | Ability to obtain a Ursagrodon. | mount |
| Devovorga's Essence Mini World Change | 9.60 | 0/? |  | Vengoth | Achievements Slayer of Anmothra, Slayer of Chikhaton, Slayer of Irahsae, Slayer of Phro... | low gating impact |
| Down the Drain Mini World Change | 9.40 | 0/40 |  | Outlaw Camp/Water Elemental Dungeon (Outla... | Achievement Down the Drain | low gating impact |
| Jungle Camp Mini World Change | 10.80 | 0/25 |  | Hunter Camp / Dworc Camp (Tiquanda) |  | boss fight(s) |
| Kingsday Mini World Change | 9.40 | 0/8 |  | Thais | Achievement Loyal Subject, fight against the raids in the Knights Arena. | low gating impact |
| Lumberjack Mini World Change | 9.40 | 0/15 |  | Fields of Glory | Achievement Whistle-Blower, Ability to sell Wood. | NPC trade unlock |
| Nomads Mini World Change | 9.40 | 0/15 |  | Kha'labal (north of Ankrahmun) | Achievement Chest Robber, 10 Ham, 50 Fishes, 3 Small Emeralds, Black Pearl, Small Topaz... | low gating impact |
| Noodles is Gone Mini World Change | 9.40 | 0/8 |  | Thais and its surroundings | Achievement Dog Sitter, 1,000 experience points and 500 gp, Fan Doll of Queen Eloise or... | low gating impact |
| Oriental Trader Mini World Change | 9.40 | 0/8 |  | Ankrahmun, Carlin or Liberty Bay | Achievement Si, Ariki!, ability to sell many Creature Products. | NPC trade unlock |
| Poacher Caves Mini World Change | 10.80 | 0/20 |  | Poacher Caves (Ferngrims Gate) | Hunting various creatures. | low gating impact |
| River Runs Deep Mini World Change | 9.40 | 0/20 |  | Zao Steppe | Achievement Desert Fisher, Sandfishes. | low gating impact |
| Spirit Grounds Mini World Change | 10.20 | 0/? |  | Spirit Grounds (via Darama, Ghostlands or... | ? | low gating impact |
| Stampede Mini World Change | 9.40 | 0/30 |  | Tiquanda | Achievement Trail of the Ape God, chance to loot Elephant Tusks. | low gating impact |
| Thawing Mini World Change | 9.40 | 0/8 |  | Svargrond | Achievement Ice Harvester, Ice Flower Seeds. | low gating impact |

**Level band 50-99** (3)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Fire from the Earth Mini World Change | 9.40 | 0/80 |  | Goroma | Achievement Fire from the Earth, stronger creatures inside Hellgore, opportunity to tam... | mount |
| Spider Nest Mini World Change | 9.60 | 0/75 |  | At the Thaian-Venorean Road, close to Venore. | Achievements Nestling, ability to kill Mamma Longlegs. | boss fight(s) |
| Warpath Mini World Change | 9.60 | 0/60 |  | Jakundaf Desert, Carlin or Femor Hills | Achievement Bibby's Bloodbath, ability to kill Bibby Bloodbath. | boss fight(s) |

**Level band 100-199** (3)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Fury Gates Mini World Change | 10.10 | 60/140 |  | Fury Dungeon |  | boss fight(s) |
| Grimvale Mini World Change | 10.80 | 0/100 |  | Grimvale | Able to do the Grimvale Quest | low gating impact |
| Hive Outpost Mini World Change | 10.80 | 0/140 |  | Hive Outpost (Vandura) | The ability to do a part of the Cartography 101 Quest, and the chance to meet the rare... | boss fight(s) |

**Level band 200-299** (1)

| Quest | Ver | Lvl | Log | Location | Main rewards | Impact |
|---|---|---|---|---|---|---|
| Nightmare Isles Mini World Change | 10.80 | 0/250 |  | Nightmare Isles (via Kha'labal or Devourer) | Ability to obtain a Nightmare Teddy. | low gating impact |

## Post-15.11 quests (excluded)

| Quest | Implemented | Date | Lvl | Type | What it is |
|---|---|---|---|---|---|
| Feral Trappers Quest | 15.20.7a5cc9 | November 24, 2025 | ?/? | outfit/addon quest | Feral Trapper Outfits and addons, and the achievement Feral Trapper.; Feral Trapper Outfits Outfit Feral Trapper Male... |
| Illuminated Warrior Outfits Quest | 15.30.a30dad | July 13, 2026 | 1000+/? | outfit/addon quest | Illuminated Warrior Outfits and addons ; Illuminated Warrior Outfits Outfit Illuminated Warrior Male Addon 3 Illumina... |
| Make Believe Quest | 15.30.a30dad | July 13, 2026 | 300/800+ | main quest | Rewards for the quest come through the fights against its bosses. It includes: * the best in slot equipment from Summ... |
| Newhaven Legion Helmet Quest | 15.12.c7d92c | October 21, 2025 | ?/? | Rookgaard/Dawnport (newbie island) | Legion Helmet |
| Newhaven Quest | 15.12.c7d92c | October 21, 2025 | 2/? | Rookgaard/Dawnport (newbie island) | Guardian Ring, Scarf, and 1,600 Experience Points. |
| Shards of a Broken Moon Quest | 15.30.a30dad | July 13, 2026 | ?/400+ | main quest | Skewered Fish (to get the Jaracal (Mount)). Achievements Amati's Echo, Six Steps Ahead (if taming the Jaracal). |
| Targuna Quest | 15.24.95dcf3 | March 17, 2026 | 10 / 12/? | access quest | Adventurer Backpack, Bunch of Turnips 2 Platinum Coins, Reliable Ram mount and the achievement A reliable Friend |
| The Great Expedition | 15.32.f84c0e | August 5, 2026 | 20/? | world quest / seasonal event | Global World Bonuses, Exclusive Landsailer mount, Distinctive Captain outfit, Decorative house items (like themed rub... |
| The Order of the Stag Quest | 15.20.7a5cc9 | November 24, 2025 | 250/400+ team, 600+ solo | main quest | * Brass-Shod Chest (Order of the Stag) link=Brass-Shod Chest (Order of the Stag) * The Broken Sword of Eldoran Etzel... |
| The Roost of the Graveborn Quest | 15.20.7a5cc9 | November 24, 2025 | 450/450 | main quest | One random Crypt Rune. |

Post-15.11 changes to quests that **are** in scope (Tibia changed them after our client, so do not copy these when implementing):

- **Jack to the Future Quest** - 15.12.c7d92c (October 21, 2025): ** Berserk, Mastermind, and Bullseye Potions, as well as the Jack to the Future Quest, become available to all vocations (potions without effect).
- **Loose Ends Quest** - 15.24.c50b3f (March 31, 2026): * The five Loose Ends Quests can now be marked as completed through NPC Oblivis, provided the player has already finished the respective quest. This fix applies to players whose quest progress was...
- **Primal Ordeal Quest** - 15.30.a30dad (July 13, 2026): ** Extra challenging bosses (Tibia's most challenging boss experience yet) and gameplay mechanics for high level players, especially calling on those who already conquered Rotten Blood Quest, Soul...
- **Roshamuul Quest** - 15.23.86efd0 (February 4, 2026): * Fixed an issue where a half-buried face was not working for the Mend What's Broken quest.
- **Rotten Blood Quest** - 15.23.bf9553 (February 24, 2026): * Changes to Crystal Coin loot in Rotten Blood Quest and Soul War Quest bosses:
- **Rotten Blood Quest** - 15.30.a30dad (July 13, 2026): ** Extra challenging bosses (Tibia's most challenging boss experience yet) and gameplay mechanics for high level players, especially calling on those who already conquered Rotten Blood Quest, Soul...
- **Soul War Quest** - 15.20.7a5cc9 (November 24, 2025): ** A new challenge focused on boss encounters with specific mechanics, with difficulty level comparable to the Soul War Quest.
- **Soul War Quest** - 15.23.bf9553 (February 24, 2026): * Changes to Crystal Coin loot in Rotten Blood Quest and Soul War Quest bosses:
- **Soul War Quest** - 15.30.a30dad (July 13, 2026): ** Extra challenging bosses (Tibia's most challenging boss experience yet) and gameplay mechanics for high level players, especially calling on those who already conquered Rotten Blood Quest, Soul...
- **The Cradle of Monsters Quest** - 15.21.0d352b (January 20, 2026): * Fixed an issue where Mission 4 in The Cradle of Monsters Quest could not be completed.
- **The Order of the Lion Quest** - 15.20.7a5cc9 (November 24, 2025): * New Order of the Stag Quest, for premium account players who finished The Order of the Lion Quest, introducing a new storyline about the mysterious and tragic fate of the Etzel bloodline.
- **The Secret Library Quest** - 15.23.86efd0 (February 4, 2026): * Fixed an issue where NPC Dedoras would reopen a completed quest in The Secret Library Questline.
- **The Way of the Monk Quest** - 15.25.3a4a52 (June 16, 2026): ** The Way of the Monk Quest bonuses have been expanded. In addition to granting up to 100% increased damage for auto-attacks, each shrine now grants 2% damage reduction against melee auto attacks,...
- **The Way of the Monk Quest** - 15.24.95dcf3 (March 17, 2026): shrine 6 "Guidance" now sits on Targuna (a 15.24 island). The wiki spoiler revision of 2025-09-23 (our 15.11 era) places it on the Thais Peninsula. The other shrines were Thais, Tyrsung, Elvenbane...

## Removed or deprecated (not in 15.11)

- **Magic Sword Quest** (?) - wiki status "deprecated": Magic Sword, Yellow Spell Wand and two sets of Demon Armors and Demon Legs.
- **Sanctuary of the Lizard God Quest** (10.55) - wiki status "deprecated": Legion Helmet
- **The Beginning Quest** (8.20) - wiki status "deprecated": 150 Exp, Shovel, Rope, Torch, Club, Fish and a Coat. If you choose to skip the quest, you will in...
- **Torch Quest** (?) - wiki status "deprecated": Torch
- Dropped as a duplicate: **Illuminator Outfit Quest**, a second page for Illuminator Outfits Quest (15.10).

## Ambiguities and notes

- **Versions missing on the wiki:** 38 pages in scope have an empty `implemented` value. Almost all are old free-account chest quests, so they are counted as "Unknown/classic". Two needed a decision: **Ravenous Madness Quest** (the infobox misspells it "Ravnous"; the page was created 2024-09-15, it is in the Tibia Tales log and has a Monk reward line) is kept in scope. **Newhaven Quest** has an empty version but belongs to the 15.12 Newhaven Update, so it is listed as post-15.11.
- **Parent version vs later parts:** the `implemented` value is the first release of a quest. Several in-scope quests gained parts in later updates that are still at or before 15.11: Grimvale (The Curse Spreads 11.50, Paradise Lost 13.20), Krailos (Hungry New World 13.10), Adventures of Galthen (City of Gold 13.30), Threatened Dreams (Sweet Dreams 13.40), Roshamuul (Mend What's Broken), Killing in the Name of... (10.20 / 11.50 task additions). A quest that "exists" may still be missing a later part in our datapack.
- **World changes (15) and mini world changes (24)** use the quest infobox, but they are server events (random or player-triggered) rather than quests. They need event scripts more than quest scripts. They are listed in full and counted separately.
- **Seasonal or world events (14)** such as A Piece of Cake, Bewitched, Demon's Lullaby, Orcsoberfest, Winterlight Solstice, Spring into Life, The Lightbearer, Rise of Devovorga and Tibia Anniversary are date-bound or one-time world quests. They are in scope by version, but whether to run them is a scheduling decision. The wiki types **The First Dragon Quest** as an event, but it is a permanent questline, so it is counted as a main quest here.
- **Umbrella or no-infobox pages:** Tibia Tales and Exchange Quests have infoboxes but are collections (each sub-quest has its own page and is counted on its own). Adventurers Guild (Quest), Friends and Traders and The Ultimate Challenges are quest-log groups with no infobox; their members are counted on their own pages. City and area pages (Carlin, Thais, Kazordoon, Yalahar, Dawnport, Oramond, Rathleton, Gnomegate, Blue Valley, Podzilla, Fields of Glory and others) embed quest infoboxes but are not quests.
- **Quest-like pages outside the quest categories:** "Star-room Demon Quest" is a historic one-day GM event (now the Medusa Shield Quest area), so it is excluded. "Djinn Quest" is a disambiguation page for the two Djinn factions. "World Quests" is a list page.
- **Quests named in update changelogs without their own page:** Royal Rescue Quest (12.20.9030), Mysterious Ornate Chest Quest (12.61.10522), Scatterbrained Sorcerer / Pits of Inferno / Thieves Guild / First Dragon / Desert Dungeon (naming variants of existing pages). Paradise Lost Quest redirects to Grimvale Quest and Glooth Factory Quest redirects to Oramond Quest.
- **Quest log groupings that are not quest pages:** "Factions" (Dreamer's Challenge), "Outfit and Addon Quests" (Wizard addons and others), "The Inquisition Quest" log (also holds the Vampire Hunter Quest), "The New Frontier Quest" log (also holds Tomes of Knowledge) and "Roshamuul (Lower Roshamuul)".
- **Type field oddities:** No Rest for the Wicked has type "outfit quest, achievement, doomforging", so it is classified here as an access quest (Doomforge). The Way of the Monk and Targuna use the type "quest". The wiki "Access Quests" list includes Targuna (15.24, post-15.11).
- **Jack to the Future Quest** became available to all vocations only in 15.12 (monks included). In 15.11 it presumably excluded Monks, like the Berserk, Mastermind and Bullseye potions it rewards.
- **The Way of the Monk shrine moved after 15.11:** the current wiki spoiler puts shrine 6 (Guidance) on Targuna, a 15.24 island. The 2025-09-23 revision (15.11 era) puts it on the Thais Peninsula. Use the old revision (cached in H1-work/pages/WayOfTheMonk_Spoiler_2025-10-14.txt) for our version. The +2% melee damage reduction per shrine is also a 15.25 change.
- **Key NPCs** are heuristic (the most-linked NPC pages). Treat them as starting points for the datapack check, not as a full cast.
- **Deprecated content:** Magic Sword Quest, Torch Quest, The Beginning Quest (old Tutorial Island) and Sanctuary of the Lizard God Quest (old Dawnport) are marked deprecated on the wiki and should not be expected in 15.11.
- **Correction (quest lane 1, P0-A2, 2026-10-06):** the Sanctuary of the Lizard God Quest IS in 15.11: TibiaWiki marks it deprecated because Dawnport left the game in 15.12. It is now in `deploy/quests/QUEST-REGISTER.md` and VERIFIED. Of the other three, The Beginning Quest (Summer Update 2008) and the Torch Quest (Summer Update 2011) were gone before 15.11; the Magic Sword Quest is an early Mintwallin quest with no removal date on TibiaWiki (its entrance now holds a monument), taken as gone. Lesson L20 in `deploy/LESSONS.md`.
