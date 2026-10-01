local mType = Game.createMonsterType("Giant Spider Wyda")
local monster = {}

monster.name = "Giant Spider"
monster.description = "a giant spider"
monster.experience = 12
monster.outfit = {
	lookType = 38,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 20
monster.maxHealth = 20
monster.race = "venom"
monster.corpse = 5977
monster.speed = 120
monster.manaCost = 0

monster.changeTarget = {
	interval = 2000,
	chance = 0,
}

monster.strategiesTarget = {
	nearest = 70,
	health = 20,
	random = 10,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = true,
	rewardBoss = false,
	illusionable = false,
	canPushItems = false,
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 6,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = false,
	canWalkOnPoison = false,
}

monster.events = {
	"GiantSpiderWyda",
}

monster.light = {
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "gold coin", chance = 65150, maxCount = 195 },
	{ id = 3448, chance = 11929, maxCount = 12 }, -- poison arrow
	{ id = 3357, chance = 10037 }, -- plate armor
	{ id = 3557, chance = 7894 }, -- plate legs
	{ id = 3265, chance = 5085 }, -- two handed sword
	{ id = 5879, chance = 1982 }, -- spider silk
	{ id = 3351, chance = 4905 }, -- steel helmet
	{ id = 236, chance = 3544 }, -- strong health potion
	{ id = 3370, chance = 493 }, -- knight armor
	{ id = 3371, chance = 816 }, -- knight legs
	{ id = 3053, chance = 717 }, -- time ring
	{ id = 828, chance = 272 }, -- lightning headband
	{ id = 3055, chance = 272 }, -- platinum amulet
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -9 },
}

monster.defenses = {
	defense = 2,
	armor = 2,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = -20 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)
