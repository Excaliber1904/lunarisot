<?php
// Hand-curated player-impact notes (based on the wiki reward/location text + known game structure).
$q = [];
$set = function ($t, $impact, $extra = []) use (&$q) { $q[$t] = array_merge(['impact' => $impact], $extra); };

$set('Forgotten Knowledge Quest', 'CORE: unlocks Imbuing (elemental protection/damage, skill boost, life/mana leech, critical) - every 100+ character depends on it; 7 library bosses (Lloyd, Thorn Knight, Lady Tenebris, Frozen Horror, Dragonking Zyrtarch, Time Guardian, Last Lore Keeper).', ['access' => 'Imbuing shrine use + Powerful/Intricate imbuements listed in reward; boss rooms in the Library areas', 'score' => 30]);
$set('The Djinn War - Marid Faction', 'CORE ECONOMY: trade with Nah\'Bob/Haroun (Blue Djinn) - main sink for selling rings, amulets, weapons and armour loot; djinn hunting in Ankrahmun/Yalahar. Exclusive with the Efreet faction per character.', ['access' => 'Trade with Nah\'Bob and Haroun; Efreet/Green Djinn hunting and task', 'score' => 28]);
$set('The Djinn War - Efreet Faction', 'CORE ECONOMY: trade with Yaman/Alesar (Green Djinn) - sells/buys magic items and loot; exclusive with the Marid faction per character.', ['access' => 'Trade with Yaman and Alesar; Marid/Blue Djinn hunting and task', 'score' => 27]);
$set('The Shattered Isles Quest', 'Gates the Liberty Bay archipelago: boat to Goroma, Meriana, Laguna, Nargor, Ramoa, Talahu, Malada, Morgaroth\'s lair and Ferumbras\' Citadel - many 30-150 hunts; Pirate Outfit base.', ['access' => 'Travel Liberty Bay-Goroma; Meriana, Laguna Islands, Nargor, Morgaroth\'s lair, Ramoa, Talahu, Malada, Ferumbras\' Citadel', 'score' => 26]);
$set('In Service of Yalahar Quest', 'Gates the Yalahar city quarters (Alchemist, Cemetery, Arena, Factory, Sunken, Magician, Foreigner) - the classic 80-150 hunting hub; Yalahari set item choice; Yalaharian Outfit base; Azerus boss.', ['access' => 'Passage into the innermost area and through the gates to the Yalahar city quarters', 'score' => 25]);
$set('The Inquisition Quest', 'Demon Hunter outfit + addons, deeper Demon Forge (Ushuriel, Zugurosh, Madareth, Latrivan & Golgordan, Annihilon, Hellgorak), Blessing of the Inquisition, top-tier weapon/armour choice. Needs The Pits of Inferno to finish.', ['access' => 'Deeper Demon Forge areas (bosses); can buy the Blessing of the Inquisition', 'score' => 25]);
$set('The Pits of Inferno Quest', 'Pits of Inferno throne route + Hub shortcut; prerequisite to finish The Inquisition; Soft Boots + Arcane Staff/Avenger/Arbalest choice; one shrine for The Way of the Monk sits behind its Levers mission.', ['access' => 'Hub Shortcut in the Pits of Inferno; ability to finish The Inquisition Quest', 'score' => 22]);
$set('Bigfoot\'s Burden Quest', 'Gnome questline: GCTS teleports, Gnomegate/Gnomebase Alpha hunts and Warzones 1-3 bosses (Deathstrike, Gnomevil, Abyssador); crystalline tokens; leads to Crystal Warlord/Soil Guardian outfits, Dangerous Depths and Too Hot to Handle.', ['access' => 'Gnomish Crystal Teleport System, Gnomegate, Gnomebase Alpha and hunting areas incl. Warzones 1-3', 'score' => 24]);
$set('Dangerous Depths Quest', 'Warzones 4-6 (Gnome Deep Hub) with their bosses; unlocks the Powerful Featherweight imbuement; Makeshift Warrior outfit.', ['access' => 'Warzones 4-6; Powerful Featherweight imbuement', 'score' => 22]);
$set('Heart of Destruction Quest', 'Otherworld bosses (World Devourer chain); unlocks Powerful Strike, Void, Vampirism and Epiphany imbuements - mandatory for most 150+ builds.', ['access' => 'Powerful Strike, Void, Vampirism and Epiphany imbuements; Otherworld vortices', 'score' => 24]);
$set('Threatened Dreams Quest', 'Grants access to Feyrist (fae hunting island) - needed before The Dream Courts; low-level friendly (30+).', ['access' => 'Feyrist', 'score' => 18]);
$set('The Dream Courts Quest', 'Court of Summer/Winter and Dream Labyrinth bosses; Powerful Vibrancy (boots) imbuement; Dream Warrior outfit base. Takes place partly in Feyrist (Threatened Dreams).', ['access' => 'Court of Summer, Court of Winter, Dream Labyrinth; Powerful Vibrancy imbuement', 'score' => 21]);
$set('Soul War Quest', 'ENDGAME (12.40): Zarganash Soul War hunts + five Goshnar bosses and Goshnar\'s Megalomania; Soul Set (best-in-slot of its era); Revenant outfit. 250 req, 600+ realistic. Post-15.11 Tibia added harder variants (15.20/15.30) - not ours.', ['access' => 'Soul War boss chain and areas (Claustrophobic Inferno, Rotten Wasteland, Ebb and Flow, Furious Crater, Mirrored Nightmare)', 'score' => 24]);
$set('Rotten Blood Quest', 'ENDGAME (13.20): Rotten Blood hunting grounds (Jaded Roots, Gloom Pillars, Putrefactory, Darklight Core) and bosses; Crimson Offerings; Sanguine gear; Decaying Defender outfit. 250 req, 800+ realistic.', ['access' => 'Rotten Blood areas and bosses; permission to make Crimson Offerings', 'score' => 24]);
$set('Primal Ordeal Quest', 'ENDGAME (12.90): Gnomprona/Sparkling Pools hunts and Primal bosses with hazard system; Ripptor mount; Primal Set; Fire-Fighter outfit. One part needs Within the Tides.', ['access' => 'Gnomprona hazard areas and Primal bosses', 'score' => 22]);
$set('Feaster of Souls Quest', 'High-level (250+) chain: Brain Grounds, Netherworld, Barren Drift, Zarganash with bosses (Dread Maiden, Fear Feaster, Unwelcome, Pale Worm); Poltergeist outfit. One part needs Sea of Light.', ['access' => 'Feaster of Souls areas and bosses', 'score' => 20]);
$set('Grave Danger Quest', '250+ chain: Grave Danger crypt bosses (Inquisition crypts); Hand of the Inquisition outfit base; uses Kilmaresh puzzle floors.', ['access' => 'Grave Danger crypts and bosses', 'score' => 19]);
$set('The Secret Library Quest', '250+ chain unlocking Falcon Bastion, Deep Desert, Ancient Ancestorial Grounds, Extension Site, underground Asura Palace and the Secret Library bosses - several of the most used 250-500 hunts; Battle Mage outfit base.', ['access' => 'Falcon Bastion, Deep Desert, Ancient Ancestorial Grounds, Extension Site, underground Asura Palace, Secret Library', 'score' => 23]);
$set('Kilmaresh Quest', 'Kilmaresh/Issavi island chain (250): shortcuts across the island, Regalia of Suon set, Citizen of Issavi outfit; floors used by Grave Danger.', ['access' => 'Shortcuts between Issavi and southern Kilmaresh', 'score' => 18]);
$set('Ferumbras\' Ascension Quest', 'Ruthless Seven minion dungeons + Ferumbras Mortal Shell (Ferumbras\' Hat); Rift Warrior outfit; silver tokens. 150 req.', ['access' => 'Ferumbras\' Ascension boss dungeons', 'score' => 19]);
$set('Killing in the Name of... Quest', 'Paw and Fur hunting tasks: boss access after tasks, Grizzly Adams trade, Lorek travel into Tiquanda, task points/ranks - used at every level 6-1000.', ['access' => 'Task bosses; trade with Grizzly Adams; travel with Lorek', 'score' => 22]);
$set('The New Frontier Quest', 'Farmine/Zao opener: access to southern and central Zao (lizards, draken), Warmaster outfit base; needed for the Zao Fire Portal used in Forgotten Knowledge.', ['access' => 'Southern and central Zao', 'score' => 21]);
$set('Tomes of Knowledge Quest', 'Zao follow-up: enter Zao Palace and the Corruption Hole, trade with Esrik and Pompan (buys/sells draken & lizard goods).', ['access' => 'Zao Palace, Corruption Hole; trade with Esrik and Pompan', 'score' => 15]);
$set('Wrath of the Emperor Quest', 'Zao chain finale: teleports to Razachai, the Rebel Camp and the Inner Sanctum (draken/lizard hunts 100-250); Draken gear choice; Wayfarer outfit base. Needs Children of the Revolution.', ['access' => 'Razachai, Rebel Camp, Inner Sanctum (with teleports)', 'score' => 20]);
$set('Children of the Revolution Quest', 'Zao rebel chain; prerequisite for Wrath of the Emperor; Warmaster addon (Serpent Crest).', ['score' => 12]);
$set('The Ice Islands Quest', 'Svargrond citizenship chain: Formorgar Mines, Helheim, Tyrsung, Nibelor-Inukaya dogsleds; Norseman outfit. Requires Barbarian Test.', ['access' => 'Formorgar Mines, Helheim, Tyrsung; dogsleds; Svargrond citizenship', 'score' => 18]);
$set('Barbarian Test Quest', 'Svargrond entry test: arena, citizenship, boat with Buddel; starts The Ice Islands Quest.', ['access' => 'Svargrond Arena, citizenship, travel with Buddel', 'score' => 12]);
$set('The Explorer Society Quest', 'Travel network: Port Hope-Northport and Liberty Bay-Svargrond teleporters, Calassa & Frozen Trench underwater hunting, Orichalcum Pearls/Crown Backpacks shop.', ['access' => 'Explorer Society teleporters; travel to Calassa and Frozen Trench', 'score' => 20]);
$set('The Ape City Quest', 'Banuta deeper floors and the Forbidden Lands (popular 80-150 hunts), Hairycles healing/bananas; Shaman outfit.', ['access' => 'Forbidden Lands and Deeper Banuta', 'score' => 18]);
$set('Roshamuul Quest', 'Roshamuul (Guzzlemaw Valley, Upper Roshamuul - nightmares/frazzlemaws, 200+) server-wide access and Umbral item crafting.', ['access' => 'Guzzlemaw Valley and Upper Roshamuul; Umbral item creation/refining', 'score' => 19]);
$set('Rathleton Quest', 'Rathleton citizenship ranks: Oramond teleports, more boat routes to Oramond, voting.', ['access' => 'Oramond teleports; sailing to/from Oramond from more cities', 'score' => 17]);
$set('Oramond Quest', 'Oramond daily/vote tasks (Glooth Factory); earns the votes that drive Rathleton ranks.', ['score' => 13]);
$set('Hero of Rathleton Quest', 'Jaccus Maxxen\'s dungeon and its bosses; Raging Fire charm hunt.', ['access' => 'Jaccus Maxxen\'s Dungeon and bosses', 'score' => 13]);
$set('Dark Trails Quest', 'Oramond Fury Dungeon access; Glooth Engineer outfit; Death Priest Shargon/The Ravager.', ['access' => 'Oramond Fury Dungeon', 'score' => 13]);
$set('Within the Tides Quest', 'Access to Marapur (naga hunts, 250-400); Giant Beaver mount item; prerequisite for part of Primal Ordeal.', ['access' => 'Marapur', 'score' => 18]);
$set('Grimvale Quest', 'Grimvale werecreatures + Feroxa; Lion Sanctum shortcuts and Domizian trade (An Ancient Feud); Foxmouse mount, Oskayaat doors and training statues (Paradise Lost).', ['access' => 'Lion Sanctum shortcuts; trade with Domizian; Foxmouse lair; Oskayaat locked doors', 'score' => 18]);
$set('Too Hot to Handle Quest', 'Kazordoon "Those Below" crypts: Antrum of the Fallen, Grotto of the Lost, Dwelling of the Forgotten (shield levels 1-6), Eldritch Caskets. Needs Bigfoot\'s Burden recruitment.', ['access' => 'Antrum of the Fallen, Grotto of the Lost, Dwelling of the Forgotten', 'score' => 17]);
$set('The Travelling Trader Quest', 'Rashid trade (buys most valuable loot at top prices, roams cities by weekday) - big economy unlock for 50+.', ['access' => 'Trade with Rashid', 'score' => 20]);
$set('Liquid Black Quest', 'Deeper Fiehonja (Manta Rays, Deepling Guardians - 130+ hunts); Deepling outfit.', ['access' => 'Deeper parts of Fiehonja', 'score' => 15]);
$set('Twenty Miles Beneath the Sea Quest', 'Seacrest Grounds access (Seacrest Serpents, 150+); ties into the Fire-Feathered Serpent world change.', ['access' => 'Seacrest Grounds', 'score' => 15]);
$set('A Pirate\'s Tail Quest', 'Rascacoon/The Wreckoning: Krakoloss mount, vocation familiar variant + figurine (Tentugly, Ratmiral Blackwhiskers bosses), Rascoohan outfit base.', ['access' => 'Rascacoon and The Wreckoning areas/bosses', 'score' => 17]);
$set('The Order of the Lion Quest', 'Bounac bosses with Lion Set loot; prerequisite for part of Adventures of Galthen (and for 15.20 Order of the Stag - post-15.11).', ['access' => 'Bounac boss fights', 'score' => 16]);
$set('Adventures of Galthen Quest', 'Galthen\'s Satchel, Iksupan (Ancient Aucar outfit), Royal Bounacean Advisor outfit; one part needs The Order of the Lion.', ['score' => 15]);
$set('Blood Brothers Quest', 'Vengoth incl. the castle (vampire hunts, Arthei/Boreth/Lersatio/Marziel bosses); Yalaharian addon; Vengoth is also the 15.10 Bloody Tusks area.', ['access' => 'Vengoth and Vengoth Castle', 'score' => 15]);
$set('Bloody Tusks Quest', '15.10 (summer 2025) 250+ storyline in Vengoth: new hunting grounds between Bulltaur Lair/Nimmersatt\'s and Ingol, Gloom Maw mount, Mysterious Machine top-floor bonus. Newest content in our version.', ['access' => 'Mysterious Machine on the highest floor (hunt bonus)', 'score' => 17]);
$set('Between the Lines Quest', '15.10 (summer 2025) 200+ storyline: Book World hunting grounds (Lion Sanctum/Asura Palace difficulty) and teleports; Illuminator outfit base; needs the Familiar spell. Newest content in our version.', ['access' => 'Book World hunting grounds and teleports', 'score' => 18]);
$set('20 Years a Cook Quest', '350+ chain: access to Bulltaur Lair and Nimmersatt\'s Breeding Ground (top 400-700 hunts); Draccoon Herald outfit base.', ['access' => 'Bulltaur Lair, Nimmersatt\'s Breeding Ground', 'score' => 19]);
$set('The Cradle of Monsters Quest', '13.10 250+ chain: Ingol hunting ground; Mutated Abomination mount.', ['access' => 'Ingol', 'score' => 15]);
$set('Podzilla Quest', '13.40 300+ chain: Podzilla area + bosses; Amber Crusher; Rootwalker outfit base.', ['access' => 'Podzilla area', 'score' => 15]);
$set('No Rest for the Wicked Quest', '14.10 250+ chain in Azzilon Castle: access to the Doomforge (doomforging) and Fiend Slayer outfit base.', ['access' => 'Doomforge (Azzilon Castle)', 'score' => 16]);
$set('The Way of the Monk Quest', '15.00 Monk vocation chain (275): 10 shrines across Tibia; for Monks +25/50% auto-attack damage and the Forceful Uppercut + Mystic Repulse spells; 10 promotion points for all vocations. Monk-critical. (15.25 expanded bonuses - post-15.11, not ours.)', ['score' => 20]);
$set('Cults of Tibia Quest', '8+ (150 rec.) chain of cult bosses across Tibia; vocation crowns; 325k exp.', ['access' => 'Cult areas and bosses', 'score' => 14]);
$set('Krailos Quest', 'Krailos depot and NPC trade (ogre/goblin island near Darashia).', ['access' => 'Krailos depot; trade with Krailos NPCs', 'score' => 13]);
$set('The Postman Missions Quest', 'Cheaper boat fares (-10 gp), parcels and letters for life; Post Officer\'s hat; discount in The Thieves Guild. Popular early quest.', ['access' => 'Locked mailboxes; reduced boat fares', 'score' => 14]);
$set('The Hidden City of Beregar Quest', 'Beregar Mines access (Kazordoon west), Firewalker Boots part, Rust Remover shop.', ['access' => 'Beregar Mines; buy Rust Remover', 'score' => 14]);
$set('The White Raven Monastery Quest', 'Isle of the Kings access, Blessed Ankh, Family Brooch.', ['access' => 'Isle of the Kings', 'score' => 12]);
$set('Dreamer\'s Challenge Quest', 'Join Nightmare Knights or Brotherhood of Bones: many teleports, Nightmare/Brotherhood outfits and shields.', ['access' => 'Teleports to many locations; faction membership', 'score' => 14]);
$set('The Hunt for the Sea Serpent Quest', 'Access to the Sea Serpent spawns near Svargrond (classic 60-130 hunt).', ['access' => 'Sea Serpent spawns', 'score' => 12]);
$set('The Isle of Evil Quest', 'Isle of Evil access.', ['access' => 'Isle of Evil', 'score' => 10]);
$set('The Thieves Guild Quest', 'Black Bert trade (quest items) + Modified Crossbow/Spellbook of Warding/Assassin Dagger.', ['access' => 'Trade with Black Bert', 'score' => 10]);
$set('Shadows of Yalahar Quest', 'Telas trade and Golem Wrench (Modified Gnarlhound access).', ['access' => 'Trade with Telas; Modified Gnarlhound', 'score' => 11]);
$set('Lion\'s Rock Quest', 'Lion\'s Rock area near Darashia; random gem/Lion\'s Heart reward.', ['score' => 9]);
$set('Elemental Spheres Quest', 'Vocation armour (Dragon Robe/Greenwood Coat/Windborn Colossus/Ironworker/Spirit Bind) + elemental lord bosses (80+).', ['score' => 13]);
$set('The Annihilator Quest', 'Iconic 100+ team quest: Demon Outfit base + Magic Sword/Demon Armor/Stonecutter Axe/Annihilation Bear.', ['type' => 'main quest', 'score' => 16]);
$set('The Demon Oak Quest', 'Iconic 120+ challenge: Demon outfit 2nd addon eligibility + Demon Legs/Rainbow Shield/Spellbook of Ancient Arcana/Thorn Spitter.', ['type' => 'main quest', 'score' => 13]);
$set('Barbarian Arena Quest', 'Svargrond arena (3 difficulties) - goblets + reward choice per difficulty.', ['type' => 'main quest', 'score' => 10]);
$set('Demon Outfits Quest', 'Demon outfit + addons (needs Annihilator, Demon Helmet, Demon Oak) - prestige outfit.', ['score' => 13]);
$set('Demon Helmet Quest', 'Demon Helmet/Shield/Steel Boots + Demon outfit first addon.', ['score' => 12]);
$set('What a Foolish Quest', 'Jester outfit + addons, Jester Staff/Hat.', ['score' => 10]);
$set('Yalaharian Outfits Quest', 'Yalaharian outfit addon (one of two) - needs In Service of Yalahar.', ['score' => 10]);
$set('Tibia Tales', 'Umbrella page for 28 small NPC missions grouped under "Tibia Tales" in the quest log (each has its own page). Not a separate quest.', ['score' => 5, 'type' => 'mini/side quest']);
$set('Exchange Quests', 'Umbrella page for exchange mini-quests (trade dropped items for quest items).', ['score' => 2]);
$set('Pilgrimage of Ashes Quest', 'One-time 1,000 gp discount on all blessings - early-game utility.', ['score' => 8]);
$set('Golden Outfits Quest', 'Prestige outfit bought from monarchs for huge gold sums (store/gold sink); name on Memorials.', ['score' => 9]);
$set('Royal Costume Outfits Quest', 'Prestige outfit (gold sink/tokens); name on Memorials.', ['score' => 8]);
$set('Measuring Tibia Quest', 'Cyclopedia map exploration; Discoverer outfit + 22 achievements (achievement hunters).', ['score' => 9]);
$set('Spike Tasks Quest', 'The Spike daily tasks (25+): exp + Cave Explorer outfit.', ['score' => 9]);
$set('War Against the Hive Quest', 'Hive (Quirefang) tasks: Insectoid outfit + 21 achievements.', ['score' => 10]);
$set('Mystery of the Valley Quest', '14.12 chain (250 rec.) collecting three pieces in Nibelor/Inukaya, Zao/Muggy Plains, Kilmaresh/Kha\'zeel; reward not documented on the wiki infobox.', ['score' => 9]);
$set('The First Dragon Quest', 'Wiki types it as a world event (20th anniversary) but it is a permanent questline with the four First Dragon bosses; Festive outfit; gold tokens.', ['type' => 'main quest', 'score' => 12]);

$top = [
    [['Forgotten Knowledge Quest'], 'Unlocks the whole imbuing system + 7 library bosses; no 100+ character progresses without it.'],
    [['The Djinn War - Marid Faction', 'The Djinn War - Efreet Faction'], 'Djinn traders are the main loot sink for every level; pick one faction (lvl 40+).'],
    [['Heart of Destruction Quest'], 'Unlocks Powerful Strike/Void/Vampirism/Epiphany imbuements - mandatory for 150+ builds.'],
    [['The Shattered Isles Quest'], 'Opens the Liberty Bay archipelago (Goroma, Nargor, Meriana, Ramoa, Talahu, Malada, Ferumbras\' Citadel).'],
    [['In Service of Yalahar Quest'], 'Gates all Yalahar quarters - the classic 80-150 hunting hub; Yalahari set; Azerus.'],
    [['The Inquisition Quest'], 'Demon Forge bosses, Blessing of the Inquisition, Demon Hunter outfit, top-tier item choice (100+).'],
    [['The Pits of Inferno Quest'], 'Prerequisite to finish Inquisition, Hub shortcut, Soft Boots; also a Way of the Monk shrine route.'],
    [['Bigfoot\'s Burden Quest'], 'GCTS + Gnomegate hunts + Warzones 1-3; gateway to Dangerous Depths and Too Hot to Handle.'],
    [['Dangerous Depths Quest'], 'Warzones 4-6 bosses + Powerful Featherweight imbuement (100-200+).'],
    [['Soul War Quest'], 'Endgame Goshnar chain + Soul Set + Revenant outfit; Zarganash hunts (250 req, 600+ real).'],
    [['Rotten Blood Quest'], 'Endgame hunts/bosses of 13.20 + Crimson Offerings + Decaying Defender outfit (800+ real).'],
    [['Primal Ordeal Quest'], 'Gnomprona hazard hunts/bosses, Primal Set, Ripptor mount, Fire-Fighter outfit (250-400+).'],
    [['The Secret Library Quest'], 'Unlocks Falcon Bastion, Deep Desert, Ancestorial Grounds, Extension Site, Asura vaults, Secret Library bosses.'],
    [['Feaster of Souls Quest'], '250+ chain with 4 bosses and Netherworld/Zarganash hunts; Poltergeist outfit.'],
    [['Grave Danger Quest'], '250+ Inquisition crypt bosses; Hand of the Inquisition outfit.'],
    [['Kilmaresh Quest'], 'Issavi/Kilmaresh shortcuts, Regalia of Suon set, Citizen of Issavi outfit; feeds Grave Danger.'],
    [['Threatened Dreams Quest', 'The Dream Courts Quest'], 'Feyrist access (30+) then Dream Courts bosses + Powerful Vibrancy imbuement + Dream Warrior outfit.'],
    [['Ferumbras\' Ascension Quest'], 'Ruthless Seven minion bosses + Ferumbras (Ferumbras\' Hat); Rift Warrior outfit (150+).'],
    [['Killing in the Name of... Quest'], 'Paw and Fur task system: boss access, Grizzly Adams shop, Lorek travel - used at every level.'],
    [['The New Frontier Quest', 'Tomes of Knowledge Quest'], 'Opens Zao (south/central), Zao Palace, Corruption Hole, Esrik/Pompan trade; needed for the Zao Fire Portal.'],
    [['Children of the Revolution Quest', 'Wrath of the Emperor Quest'], 'Zao chain: Razachai/Rebel Camp/Inner Sanctum teleports, Draken gear, Warmaster addon, Wayfarer outfit.'],
    [['Barbarian Test Quest', 'The Ice Islands Quest'], 'Svargrond citizenship, Formorgar Mines, Helheim, Tyrsung, dogsleds, Norseman outfit.'],
    [['The Explorer Society Quest'], 'Teleport network (PH-Northport, LB-Svargrond) + Calassa/Frozen Trench underwater hunting.'],
    [['The Ape City Quest'], 'Banuta deeper floors + Forbidden Lands; Shaman outfit.'],
    [['Roshamuul Quest'], 'Guzzlemaw Valley/Upper Roshamuul (200+ nightmare hunts) + Umbral item crafting.'],
    [['Oramond Quest', 'Rathleton Quest', 'Hero of Rathleton Quest', 'Dark Trails Quest'], 'Oramond chain: city ranks (teleports, boat routes), Jaccus Maxxen bosses, Oramond Fury Dungeon, Glooth Engineer outfit.'],
    [['Within the Tides Quest'], 'Marapur access (naga hunts 250-400), Giant Beaver mount item; needed for part of Primal Ordeal.'],
    [['Grimvale Quest'], 'Feroxa/werecreatures, Lion Sanctum shortcuts, Foxmouse mount, Oskayaat training statues.'],
    [['Too Hot to Handle Quest'], 'Kazordoon crypts (Antrum/Grotto/Dwelling) progressive hunts + Eldritch Caskets.'],
    [['20 Years a Cook Quest'], 'Bulltaur Lair + Nimmersatt\'s Breeding Ground (prime 400-700 hunts); Draccoon Herald outfit.'],
    [['The Travelling Trader Quest'], 'Rashid trade - best NPC prices for valuable loot.'],
    [['A Pirate\'s Tail Quest'], 'Krakoloss mount, vocation familiar variant, Rascoohan outfit, Tentugly/Ratmiral bosses.'],
    [['Between the Lines Quest'], '15.10 Book World hunts (Lion Sanctum/Asura level) + Illuminator outfit - newest 200+ content.'],
    [['Bloody Tusks Quest', 'Blood Brothers Quest'], 'Vengoth chain: castle access (Blood Brothers) + 15.10 250+ hunts and Gloom Maw mount (Bloody Tusks).'],
    [['The Cradle of Monsters Quest', 'Podzilla Quest', 'No Rest for the Wicked Quest'], '13.x-14.x 250-300+ hunts: Ingol, Podzilla, Azzilon Doomforge; three mounts/outfits.'],
    [['The Order of the Lion Quest', 'Adventures of Galthen Quest'], 'Bounac Lion Set bosses, Galthen\'s Satchel, Royal Bounacean Advisor + Ancient Aucar outfits.'],
    [['The Way of the Monk Quest'], 'Monk-critical: auto-attack bonus + Forceful Uppercut/Mystic Repulse spells; 10 promotion points for all.'],
    [['Liquid Black Quest', 'Twenty Miles Beneath the Sea Quest'], 'Deeper Fiehonja (deeplings) and Seacrest Grounds - popular 130-250 hunts.'],
    [['The Annihilator Quest', 'The Demon Oak Quest', 'Demon Helmet Quest', 'Demon Outfits Quest'], 'Iconic Demon outfit chain + classic top items (Magic Sword, Demon Armor, Demon Legs, Demon Helmet).'],
    [['Citizen Outfits Quest', 'Hunter Outfits Quest', 'Knight Outfits Quest', 'Mage Outfits Quest', 'Summoner Outfits Quest', 'Warrior Outfits Quest', 'Barbarian Outfits Quest', 'Druid Outfits Quest', 'Nobleman Outfits Quest', 'Oriental Outfits Quest', 'Wizard Outfits Quest', 'Assassin Outfits Quest', 'Beggar Outfits Quest', 'Pirate Outfits Quest', 'Shaman Outfits Quest', 'Norseman Outfits Quest', 'Nightmare Outfits Quest', 'Brotherhood Outfits Quest', 'Yalaharian Outfits Quest', 'Warmaster Outfits Quest', 'Wayfarer Outfits Quest', 'Elementalist Outfits Quest', 'Afflicted Outfits Quest', 'Insectoid Outfits Quest', 'Crystal Warlord Outfits Quest', 'Soil Guardian Outfits Quest'], 'Classic NPC addon quests (7.8-9.x): the outfit/addon collection every player chases (addon achievements, outfit counts).'],
];
return ['quests' => $q, 'top' => $top];
