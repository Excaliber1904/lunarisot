local mType = Game.createMonsterType("The Source of Corruption")
local monster = {}

monster.description = "The Source Of Corruption"
monster.experience = 50000
monster.outfit = {
	lookType = 979,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.events = {
	"CultsOfTibiaBossDeath",
}

monster.bosstiary = {
	bossRaceId = 1500,
	bossRace = RARITY_ARCHFOE,
}

monster.health = 500000
monster.maxHealth = 500000
monster.race = "undead"
monster.corpse = 23567
monster.speed = 60
monster.manaCost = 0

monster.changeTarget = {
	interval = 5000,
	chance = 20,
}

monster.strategiesTarget = {
	nearest = 70,
	health = 10,
	damage = 10,
	random = 10,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = false,
	rewardBoss = true,
	illusionable = false,
	canPushItems = true,
	canPushCreatures = false,
	staticAttackChance = 95,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
}

-- TibiaWiki loot statistics (13.30, 111 kills); it had no loot at all
-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ id = 9632, chance = 100000 }, -- ancient stone
	{ id = 3031, chance = 100000, maxCount = 387 }, -- gold coin
	{ id = 22721, chance = 100000, maxCount = 4 }, -- gold token
	{ id = 5904, chance = 100000, maxCount = 5 }, -- magic sulphur
	{ id = 22193, chance = 100000 }, -- onyx chip
	{ id = 5888, chance = 100000, maxCount = 9 }, -- piece of hell steel
	{ id = 3035, chance = 100000, maxCount = 49 }, -- platinum coin
	{ id = 22516, chance = 100000, maxCount = 3 }, -- silver token
	{ id = 23517, chance = 66667, maxCount = 21 }, -- solid rage
	{ id = 23507, chance = 59459, maxCount = 19 }, -- crystallized anger
	{ id = 238, chance = 58559, maxCount = 16 }, -- great mana potion
	{ id = 7642, chance = 58559, maxCount = 14 }, -- great spirit potion
	{ id = 7643, chance = 53153, maxCount = 13 }, -- ultimate health potion
	{ id = 3037, chance = 31532 }, -- yellow gem
	{ id = 3039, chance = 27027 }, -- red gem
	{ id = 9058, chance = 25225 }, -- gold ingot
	{ id = 9057, chance = 24324, maxCount = 37 }, -- small topaz
	{ id = 3029, chance = 20721, maxCount = 35 }, -- small sapphire
	{ id = 22194, chance = 19820, maxCount = 3 }, -- opal
	{ id = 3030, chance = 18919, maxCount = 37 }, -- small ruby
	{ id = 3038, chance = 18018 }, -- green gem
	{ id = 3033, chance = 18018, maxCount = 39 }, -- small amethyst
	{ id = 3032, chance = 18018, maxCount = 37 }, -- small emerald
	{ id = 3041, chance = 17117 }, -- blue gem
	{ id = 5906, chance = 16216 }, -- demon dust
	{ id = 281, chance = 16216 }, -- giant shimmering pearl
	{ id = 5909, chance = 15315, maxCount = 7 }, -- white piece of cloth
	{ id = 24392, chance = 13514, maxCount = 5 }, -- gemmed figurine
	{ id = 7437, chance = 13514 }, -- sapphire hammer
	{ id = 23533, chance = 12613 }, -- ring of red plasma
	{ id = 5891, chance = 11712 }, -- enchanted chicken wing
	{ id = 3324, chance = 11712 }, -- skull staff
	{ id = 3036, chance = 6306 }, -- violet gem
	{ id = 8029, chance = 3604 }, -- silkweaver bow
	{ id = 16120, chance = 3604, maxCount = 13 }, -- violet crystal shard
	{ id = 3356, chance = 2703 }, -- devil helmet
	{ id = 20067, chance = 1802 }, -- crude umbral slayer
	{ id = 8061, chance = 1802 }, -- skullcracker armor
	{ id = 20068, chance = 1802 }, -- umbral slayer
	{ id = 25361, chance = 901 }, -- blood of the mountain
	{ id = 16160, chance = 901 }, -- crystalline sword
	{ id = 8098, chance = 901 }, -- demonwing axe
	{ id = 3340, chance = 901 }, -- heavy mace
	{ id = 3366, chance = 901 }, -- magic plate armor
	{ id = 16115, chance = 901 }, -- wand of everblazing
	{ id = 9068, chance = 901 }, -- yalahari figurine
	{ id = 236, chance = 1000, maxCount = 2 }, -- strong health potion
	{ id = 239, chance = 1000, maxCount = 3 }, -- great health potion
	{ id = 7418, chance = 1000 }, -- nightmare blade
	{ id = 22866, chance = 1000 }, -- rift bow
	{ id = 25360, chance = 1000 }, -- heart of the mountain
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -1500 },
	{ name = "source of corruption wave", interval = 2000, chance = 15, target = false },
}

monster.defenses = {
	defense = 30,
	armor = 30,
	--	mitigation = ???,
}

monster.reflects = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 15 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 15 },
	{ type = COMBAT_EARTHDAMAGE, percent = 15 },
	{ type = COMBAT_FIREDAMAGE, percent = 15 },
	{ type = COMBAT_LIFEDRAIN, percent = 15 },
	{ type = COMBAT_MANADRAIN, percent = 15 },
	{ type = COMBAT_DROWNDAMAGE, percent = 15 },
	{ type = COMBAT_ICEDAMAGE, percent = 15 },
	{ type = COMBAT_HOLYDAMAGE, percent = 15 },
	{ type = COMBAT_DEATHDAMAGE, percent = 15 },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
