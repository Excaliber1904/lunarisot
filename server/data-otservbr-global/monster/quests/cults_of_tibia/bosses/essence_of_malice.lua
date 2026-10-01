local mType = Game.createMonsterType("Essence of Malice")
local monster = {}

monster.description = "Essence of Malice"
monster.experience = 150000
monster.outfit = {
	lookType = 351,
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
	bossRaceId = 1487,
	bossRace = RARITY_ARCHFOE,
}

monster.health = 250000
monster.maxHealth = 250000
monster.race = "undead"
monster.corpse = 10445
monster.speed = 160
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 5,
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
	canPushCreatures = true,
	staticAttackChance = 95,
	targetDistance = 1,
	runHealth = 366,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.light = {
	level = 4,
	color = 119,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Your demised will please me!", yell = false },
	{ text = "You will suffer!", yell = false },
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "silver token", chance = 2732 },
	{ name = "gold token", chance = 1530 },
	{ name = "gold coin", chance = 100000, maxCount = 200 },
	{ name = "platinum coin", chance = 29840, maxCount = 57 },
	{ name = "lightning legs", chance = 8723 },
	{ name = "yellow gem", chance = 29460 },
	{ name = "demon shield", chance = 2270 },
	{ name = "shockwave amulet", chance = 15100, maxCount = 2 },
	{ name = "witch hat", chance = 9510 },
	{ name = "mysterious remains", chance = 100000 },
	{ name = "small amethyst", chance = 14700, maxCount = 10 },
	{ name = "odd organ", chance = 100000 },
	{ name = "energy bar", chance = 16872, maxCount = 9 },
	{ id = 23529, chance = 8762 }, -- ring of blue plasma
	{ name = "ultimate health potion", chance = 27652, maxCount = 10 },
	{ name = "blade of corruption", chance = 3775 },
	{ id = 23506, chance = 98701 }, -- plasma pearls
	{ id = 23533, chance = 1299 }, -- ring of red plasma
	{ id = 3071, chance = 66234 }, -- wand of inferno
	{ id = 238, chance = 58442, maxCount = 13 }, -- great mana potion
	{ id = 23531, chance = 2597 }, -- ring of green plasma
	{ id = 3038, chance = 23377 }, -- green gem
	{ id = 7642, chance = 57143, maxCount = 14 }, -- great spirit potion
	{ id = 3320, chance = 14286 }, -- fire axe
	{ id = 3029, chance = 22078, maxCount = 19 }, -- small sapphire
	{ id = 16096, chance = 6494 }, -- wand of defiance
	{ id = 3039, chance = 18182 }, -- red gem
	{ id = 281, chance = 12987 }, -- giant shimmering pearl
	{ id = 16115, chance = 6494 }, -- wand of everblazing
	{ id = 827, chance = 9091 }, -- magma monocle
	{ id = 3028, chance = 12987, maxCount = 19 }, -- small diamond
	{ id = 7456, chance = 5195 }, -- noble axe
	{ id = 9057, chance = 18182, maxCount = 18 }, -- small topaz
	{ id = 3032, chance = 24675, maxCount = 19 }, -- small emerald
	{ id = 3036, chance = 2597 }, -- violet gem
	{ id = 25361, chance = 1299 }, -- blood of the mountain
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -603 },
	{ name = "ghastly dragon curse", interval = 2000, chance = 5, range = 5, target = false },
	-- poison
	{ name = "condition", type = CONDITION_POISON, interval = 2000, chance = 10, minDamage = -520, maxDamage = -780, range = 5, effect = CONST_ME_SMALLCLOUDS, target = true },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_LIFEDRAIN, minDamage = -80, maxDamage = -230, range = 7, effect = CONST_ME_MAGIC_RED, target = true },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_DEATHDAMAGE, minDamage = -120, maxDamage = -250, length = 8, spread = 0, effect = CONST_ME_LOSEENERGY, target = false },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_DEATHDAMAGE, minDamage = -110, maxDamage = -180, radius = 4, effect = CONST_ME_MORTAREA, target = false },
	{ name = "speed", interval = 2000, chance = 20, speedChange = -800, range = 7, effect = CONST_ME_SMALLCLOUDS, target = true, duration = 30000 },
}

monster.defenses = {
	defense = 35,
	armor = 35,
	--	mitigation = ???,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -50 },
	{ type = COMBAT_EARTHDAMAGE, percent = -50 },
	{ type = COMBAT_FIREDAMAGE, percent = -50 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 50 },
	{ type = COMBAT_HOLYDAMAGE, percent = -50 },
	{ type = COMBAT_DEATHDAMAGE, percent = 100 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
