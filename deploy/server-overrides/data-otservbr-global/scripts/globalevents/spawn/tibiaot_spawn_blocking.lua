-- LunarisOT (playtest chat C, part C3, owner D106, 2026-10-14): respawn as in real Tibia. A monster of these types waits
-- to respawn while a player is near its spawn on that floor (the engine's SpawnMonster::checkSpawnMonster for a
-- "blockable" type; the distance: engine l02); the other types respawn anyway, as real Tibia lets them (rats, orcs,
-- demons ...), and bosses, raids and event creatures keep their own rules. OTServBR marked 1,655 of its 1,671 types
-- "not blockable", so almost every monster came back beside the players who had just killed it.
-- MADE BY tools/spawn-blocking/make.php from deploy/content-research/spawn-blocking/ (TibiaWiki, read 2026-10-14):
-- edit the research or the generator, not this file. Of the types the map's spawn files place:
--   waits (TibiaWiki: Regular): 523
--   waits (no TibiaWiki spawn type, our own area's spawn): 0
--   waits (no TibiaWiki spawn type, a creature folder): 63
--   unchanged: held by the release: 4
--   unchanged: a boss: 60
--   unchanged: real Tibia lets it respawn anyway: 176
--   unchanged: TibiaWiki has no Regular spawn: 31
--   unchanged: a quest, trap, raid or event folder without TibiaWiki data: 47
--   unchanged: waits already: 3
local WAITS = {
	"Acid Blob", "Acolyte of the Cult", "Adept of the Cult", "Adult Goanna", "Adventurer", "Afflicted Strider",
	"Agrestic Chicken", "Amazon", "Ancient Lion Archer", "Ancient Lion Warlock", "Ancient Scarab", "Angry Sugar Fairy",
	"Animated Clomp", "Animated Feather", "Animated Mummy", "Animated Ogre Brute", "Animated Ogre Savage", "Animated Ogre Shaman",
	"Animated Rotworm", "Arachnophobica", "Armadile", "Askarak Demon", "Assassin", "Azure Frog",
	"Bad Dream", "Bandit", "Banshee", "Barbarian Bloodwalker", "Barbarian Brutetamer", "Barbarian Headsplitter",
	"Barbarian Skullhunter", "Barkless Devotee", "Barkless Fanatic", "Bashmu", "Berserker Chicken", "Betrayed Wraith",
	"Biting Book", "Black Sheep", "Black Sphinx Acolyte", "Blazing Fire Elemental", "Blemished Spawn", "Blightwalker",
	"Blistering Fire Elemental", "Blood Hand", "Blood Priest", "Blue Djinn", "Boar", "Boar Man",
	"Bog Frog", "Bog Raider", "Bonelord", "Bony Sea Devil", "Boogy", "Brain Squid",
	"Braindeath", "Breach Brood", "Brimstone Bug", "Brinebrute Inferniarch", "Broken Shaper", "Broodrider Inferniarch",
	"Brown Horse", "Bug", "Burning Book", "Burning Gladiator", "Burster Spectre", "Butterfly",
	"Calamary", "Candy Floss Elemental", "Candy Horror", "Capricious Phantom", "Carniphila", "Carnivostrich",
	"Cat", "Cave Chimera", "Cave Devourer", "Cave Parrot", "Centipede", "Chakoya Toolshaper",
	"Chakoya Tribewarden", "Chakoya Windcaller", "Charged Energy Elemental", "Chasm Spawn", "Chicken", "Chocolate Blob",
	"Choking Fear", "Clay Guardian", "Cliff Strider", "Clomp", "Cobra Assassin", "Cobra Scout",
	"Cobra Vizier", "Converter", "Coral Frog", "Corym Charlatan", "Corym Skirmisher", "Corym Vanguard",
	"Crab", "Crape Man", "Crawler", "Crazed Beggar", "Crazed Summer Rearguard", "Crazed Summer Vanguard",
	"Crazed Winter Rearguard", "Crazed Winter Vanguard", "Cream Blob", "Crimson Frog", "Crocodile", "Crypt Warden",
	"Crypt Warrior", "Cult Believer", "Cult Enforcer", "Cult Scholar", "Cursed Book", "Cursed Prospector",
	"Cyclops", "Cyclops Drone", "Cyclops Smith", "Damaged Crystal Golem", "Damaged Worker Golem", "Dark Apprentice",
	"Dark Carnisylvan", "Dark Faun", "Dark Magician", "Dark Monk", "Darklight Construct", "Darklight Emitter",
	"Darklight Matter", "Darklight Source", "Darklight Striker", "Death Blob", "Deathling Scout", "Deathling Spellsinger",
	"Deepling Brawler", "Deepling Elite", "Deepling Guard", "Deepling Master Librarian", "Deepling Scout", "Deepling Spellsinger",
	"Deepling Tyrant", "Deepling Warrior", "Deepling Worker", "Defiler", "Demon Outcast", "Demon Parrot",
	"Desperate Soul", "Diabolic Imp", "Diamond Servant Replica", "Distorted Phantom", "Dog", "Doom Deer",
	"Dragolisk", "Dragon", "Dragon Hatchling", "Dragon Lord", "Dragon Lord Hatchling", "Dragonling",
	"Draken Abomination", "Draken Elite", "Draken Spellweaver", "Draken Warmaster", "Dread Intruder", "Dromedary",
	"Dryad", "Dwarf", "Dwarf Geomancer", "Dwarf Guard", "Dwarf Soldier", "Dworc Fleshhunter",
	"Dworc Venomsniper", "Dworc Voodoomaster", "Earth Elemental", "Earworm", "Efreet", "Elder Bonelord",
	"Elephant", "Elf", "Elf Arcanist", "Elf Scout", "Emerald Damselfly", "Emerald Tortoise",
	"Energetic Book", "Energuardian of Tales", "Energy Elemental", "Enfeebled Silencer", "Enlightened of the Cult", "Enraged Crystal Golem",
	"Enslaved Dwarf", "Eternal Guardian", "Evil Prospector", "Evil Sheep", "Exotic Bat", "Exotic Cave Spider",
	"Eyeless Devourer", "Faun", "Feral Sphinx", "Feversleep", "Fire Devil", "Fire Elemental",
	"Fish", "Flamingo", "Flimsy Lost Soul", "Floating Savant", "Floor Blob", "Flying Book",
	"Forest Fury", "Fox", "Frazzlemaw", "Freakish Lost Soul", "Frost Dragon", "Frost Dragon Hatchling",
	"Frost Flower Asura", "Frost Giant", "Frost Giantess", "Frost Troll", "Fruit Drop", "Furious Orc Berserker",
	"Furious Troll", "Fury", "Gang Member", "Gargoyle", "Gazer", "Gazer Spectre",
	"Ghastly Dragon", "Ghost", "Ghost Wolf", "Ghoulish Hyaena", "Giant Beaver", "Gingerbread Man",
	"Girtablilu Warrior", "Gladiator", "Gloom Wolf", "Glooth Bandit", "Glooth Brigand", "Gnarlhound",
	"Goblin", "Goblin Assassin", "Goblin Leader", "Goblin Scavenger", "Goggle Cake", "Golden Servant Replica",
	"Goldhanded Cultist", "Gore Horn", "Gorerilla", "Gorger Inferniarch", "Gozzler", "Grave Robber",
	"Gravedigger", "Green Djinn", "Green Frog", "Grimeleech", "Gryphon", "Guardian of Tales",
	"Guzzlemaw", "Hand of Cursed Fate", "Harpy", "Haunted Treeling", "Hazardous Phantom", "Headpecker",
	"Hellflayer", "Hellhunter Inferniarch", "Hero", "Hibernal Moth", "Hideous Fungus", "Hive Overseer",
	"Honey Elemental", "Horse", "Hot Dog", "Hulking Carnisylvan", "Hulking Prehemoth", "Humongous Fungus",
	"Hunter", "Husky", "Hyaena", "Hydra", "Ice Dragon", "Ice Golem",
	"Ice Witch", "Icecold Book", "Incredibly Old Witch", "Infected Weeper", "Infernal Demon", "Infernal Frog",
	"Infernal Phantom", "Infernalist", "Ink Blob", "Insane Siren", "Insect Swarm", "Insectoid Worker",
	"Instable Breach Brood", "Instable Sparkion", "Iron Servant Replica", "Ironblight", "Island Troll", "Jagged Earth Elemental",
	"Jellyfish", "Jungle Moa", "Juvenile Bashmu", "Killer Caiman", "Killer Rabbit", "Knowledge Elemental",
	"Kollos", "Kongra", "Ladybug", "Lamassu", "Lancer Beetle", "Lava Golem",
	"Lavafungus", "Lavahole", "Lavaworm", "Leaf Golem", "Lesser Swarmer", "Librarian",
	"Lich", "Liodile", "Lion", "Lion Archer", "Lion Knight", "Lion Warlock",
	"Little Corym Charlatan", "Lizard Chosen", "Lizard Dragon Priest", "Lizard High Guard", "Lizard Legionnaire", "Lizard Magistratus",
	"Lizard Noble", "Lizard Sentinel", "Lizard Snakecharmer", "Lizard Templar", "Lizard Zaogun", "Lost Basher",
	"Lost Berserker", "Lost Exile", "Lost Husher", "Lost Soul", "Lost Thrower", "Mad Scientist",
	"Magma Crawler", "Makeshift Home", "Mammoth", "Manta Ray", "Manticore", "Mantosaurus",
	"Marid", "Marsh Stalker", "Massive Earth Elemental", "Massive Energy Elemental", "Massive Water Elemental", "Mean Lost Soul",
	"Meandering Mushroom", "Mechanical Fighter", "Medusa", "Mega Dragon", "Memory of a Carnisylvan", "Memory of a Manticore",
	"Memory of a Werelion", "Mercurial Menace", "Mercury Blob", "Merlkin", "Minotaur Cult Follower", "Minotaur Cult Prophet",
	"Minotaur Cult Zealot", "Minotaur Mage", "Mirror Image", "Misguided Bully", "Misguided Thief", "Mole",
	"Monk", "Monk of the Order", "Mould Phantom", "Muddy Earth Elemental", "Mushroom Sniffer", "Mutated Bat",
	"Mutated Human", "Mutated Rat", "Mutated Tiger", "Mycobiontic Beetle", "Naga Archer", "Necromancer",
	"Nibblemaw", "Nightfiend", "Nighthunter", "Nightmare", "Nightmare Scion", "Nightstalker",
	"Noble Lion", "Nomad", "Nomad Female", "Northern Pike", "Novice of the Cult", "Noxious Ripptor",
	"Nymph", "Ogre Brute", "Ogre Rowdy", "Ogre Ruffian", "Ogre Sage", "Ogre Savage",
	"Ogre Shaman", "Old Bug", "Omnivora", "Oozing Carcass", "Oozing Corpus", "Orc Berserker",
	"Orc Cult Fanatic", "Orc Cult Inquisitor", "Orc Cult Minion", "Orc Cult Priest", "Orc Cultist", "Orc Leader",
	"Orc Marauder", "Orc Rider", "Orc Shaman", "Orc Spearman", "Orc Warlord", "Orc Warrior",
	"Orchid Frog", "Orclops Doomhauler", "Orclops Ravager", "Orewalker", "Panda", "Parder",
	"Parrot", "Penguin", "Phantasm", "Pig", "Pigeon", "Pirat Cutthroat",
	"Pirat Scoundrel", "Pirate Buccaneer", "Pirate Corsair", "Pirate Cutthroat", "Pirate Marauder", "Pixie",
	"Plaguesmith", "Poacher", "Poisonous Carnisylvan", "Polar Bear", "Pooka", "Priestess",
	"Priestess of the Wild Sun", "Putrid Mummy", "Quara Constrictor Scout", "Quara Hydromancer Scout", "Quara Mantassin Scout", "Quara Pincher Scout",
	"Quara Predator Scout", "Rabid Wolf", "Rage Squid", "Ragged Rabid Wolf", "Reality Reaver", "Renegade Knight",
	"Retching Horror", "Rhindeer", "Ripper Spectre", "Roaring Lion", "Roaring Water Elemental", "Rorc",
	"Rotten Man-Maggot", "Sabretooth", "Sacred Snake", "Salamander", "Salamander Trainer", "Sandcrawler",
	"Seagull", "Serpent Spawn", "Shaburak Demon", "Shadow Pupil", "Shaper Matriarch", "Shock Head",
	"Shrieking Cry-Stal", "Sibang", "Silencer", "Silver Rabbit", "Sineater Inferniarch", "Skeleton Elite Warrior",
	"Skeleton Warrior", "Skunk", "Slick Water Elemental", "Slime", "Slug", "Smuggler",
	"Snake", "Son of Verminor", "Sopping Carcass", "Sopping Corpus", "Soul-Broken Harbinger", "Souleater",
	"Sparkion", "Spectre", "Spellreaper Inferniarch", "Sphinx", "Spidris", "Spidris Elite",
	"Spit Nettle", "Spitter", "Squid Warden", "Stalker", "Stalking Stalk", "Stampor",
	"Starving Wolf", "Stone Devourer", "Stone Golem", "Stone Rhino", "Stonerefiner", "Streaked Devourer",
	"Sugar Cube", "Sulphider", "Sulphur Spouter", "Swamp Troll", "Swampling", "Swan Maiden",
	"Swarmer", "Tainted Soul", "Tarantula", "Tarnished Spirit", "Terror Bird", "Terrorsleep",
	"Thanatursus", "Thornback Tortoise", "Tiger", "Toad", "Tomb Servant", "Tortoise",
	"Tremendous Tyrant", "Troll", "Troll Champion", "Troll Guard", "Troll Legionnaire", "Truffle",
	"Truffle Cook", "Twisted Pooka", "Twisted Shaper", "Undead Dragon", "Undead Elite Gladiator", "Undead Gladiator",
	"Undead Mine Worker", "Undead Prospector", "Undertaker", "Usurper Archer", "Usurper Knight", "Usurper Warlock",
	"Valkyrie", "Vampire", "Vampire Bride", "Vampire Pig", "Vampire Viscount", "Varnished Diremaw",
	"Venerable Girtablilu", "Vexclaw", "Vibrant Phantom", "Vicious Squire", "Vile Grandmaster", "Wailing Widow",
	"Walking Pillar", "Wandering Pillar", "War Wolf", "Wardragon", "Warlock", "Waspoid",
	"Water Elemental", "Weakened Frazzlemaw", "Weeper", "Werebadger", "Werebear", "Wereboar",
	"Werefox", "Werehyaena", "Werehyaena Shaman", "Werelion", "Werelioness", "Werewolf",
	"White Deer", "White Lion", "White Shade", "Wild Fire Magic", "Wild Fury Magic", "Wild Nature Magic",
	"Wild Warrior", "Wild Water Magic", "Wilting Leaf Golem", "Winter Wolf", "Wisp", "Witch",
	"Yielothax", "Young Goanna", "Young Troll", "Zombie",
}

local spawnBlocking = GlobalEvent("TibiaotSpawnBlocking")

function spawnBlocking.onStartup()
	local marked, missing = 0, {}
	for _, name in ipairs(WAITS) do
		local monsterType = MonsterType(name)
		if monsterType then
			monsterType:isBlockable(true)
			marked = marked + 1
		else
			missing[#missing + 1] = name
		end
	end
	logger.info("[SpawnBlocking] {} monster types wait to respawn while a player is near (real Tibia)", marked)
	if #missing > 0 then
		logger.warn("[SpawnBlocking] not found: {}", table.concat(missing, ", "))
	end
	return true
end

spawnBlocking:register()
