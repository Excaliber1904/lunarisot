local mType = Game.createMonsterType("King Zelos")
local monster = {}

monster.description = "King Zelos"
monster.experience = 75000
monster.outfit = {
	lookType = 1224,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 480000
monster.maxHealth = 480000
monster.race = "venom"
monster.corpse = 31611
monster.speed = 212

monster.events = {
	"zelos_damage",
	"zelos_init",
	"grave_danger_death",
}

monster.bosstiary = {
	bossRaceId = 1784,
	bossRace = RARITY_ARCHFOE,
}

monster.changeTarget = {
	interval = 4000,
	chance = 10,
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
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "crystal coin", chance = 50000, maxCount = 8 },
	{ name = "supreme health potion", minCount = 0, maxCount = 20, chance = 45000 },
	{ name = "ultimate mana potion", chance = 42000, maxCount = 14 },
	{ name = "ultimate spirit potion", minCount = 0, maxCount = 14, chance = 42000 },
	{ name = "bullseye potion", minCount = 0, maxCount = 10, chance = 22000 },
	{ name = "berserk potion", minCount = 0, maxCount = 10, chance = 22000 },
	{ name = "gold token", chance = 18000, maxCount = 5 },
	{ name = "silver token", chance = 25000, maxCount = 6 },
	{ name = "green gem", chance = 19000 },
	{ id = 3039, chance = 18500, maxCount = 2 }, -- red gem
	{ name = "yellow gem", chance = 18500, maxCount = 2 },
	{ name = "giant sapphire", chance = 16800 },
	{ id = 23543, chance = 15200 }, -- collar of green plasma
	{ name = "magma coat", chance = 15200 },
	{ name = "gold ingot", minCount = 0, maxCount = 1, chance = 18000 },
	{ name = "red tome", chance = 18200 },
	{ id = 23529, chance = 12000 }, -- ring of blue plasma
	{ id = 23533, chance = 12000 }, -- ring of red plasma
	{ name = "young lich worm", chance = 5500 },
	{ name = "mortal mace", chance = 1300 },
	{ name = "golden hyaena pendant", chance = 1100 },
	{ name = "bow of cataclysm", chance = 600 },
	{ name = "galea mortis", chance = 550 },
	{ name = "shadow cowl", chance = 530 },
	{ name = "toga mortis", chance = 500 },
	{ name = "death oyoroi", chance = 500 },
	{ id = 5909, chance = 1000, maxCount = 4 }, -- white piece of cloth
	{ id = 7440, chance = 22642, minCount = 10, maxCount = 10 }, -- mastermind potion
	{ id = 3041, chance = 15094 }, -- blue gem
	{ id = 3036, chance = 13208 }, -- violet gem
	{ id = 14112, chance = 1000 }, -- bar of gold
	{ id = 3381, chance = 18868 }, -- crown armor
	{ id = 5885, chance = 1887 }, -- flask of warrior's sweat
	{ id = 11674, chance = 1887 }, -- cobra crown
	{ id = 5904, chance = 7547 }, -- magic sulphur
	{ id = 23542, chance = 15094 }, -- collar of blue plasma (LunarisOT: the plain form, not the worn 23526; finding (194))
	{ id = 825, chance = 1887 }, -- lightning robe
	{ id = 811, chance = 9434 }, -- terra mantle
	{ id = 3079, chance = 9434 }, -- boots of haste
	{ id = 23531, chance = 15094 }, -- ring of green plasma
	{ id = 824, chance = 11321 }, -- glacier robe
	{ id = 31588, chance = 11321 }, -- ancient liche bone
	{ id = 23544, chance = 9434 }, -- collar of red plasma
	{ id = 31589, chance = 3774 }, -- rotten heart
	{ id = 30060, chance = 1887 }, -- giant emerald
	{ id = 5892, chance = 1887 }, -- huge chunk of crude iron
	{ id = 7414, chance = 3774 }, -- abyss hammer
	{ id = 30056, chance = 1000 }, -- ornate locket
	{ id = 30059, chance = 3774 }, -- giant ruby
	{ id = 5884, chance = 1887 }, -- spirit container
	{ id = 24392, chance = 1000 }, -- gemmed figurine
}

monster.attacks = {
	{ name = "melee", type = COMBAT_PHYSICALDAMAGE, interval = 2000, minDamage = -900, maxDamage = -2700 },
	{ name = "combat", type = COMBAT_FIREDAMAGE, interval = 2000, chance = 15, length = 8, spread = 0, minDamage = -1200, maxDamage = -3200, effect = CONST_ME_HITBYFIRE },
	{ name = "combat", type = COMBAT_LIFEDRAIN, interval = 2000, chance = 10, length = 8, spread = 0, minDamage = -600, maxDamage = -1600, effect = CONST_ME_SMALLCLOUDS },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2000, chance = 30, radius = 6, minDamage = -1200, maxDamage = -1500, effect = CONST_ME_MORTAREA, target = false },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2000, chance = 20, length = 8, minDamage = -1700, maxDamage = -2000, effect = CONST_ME_MORTAREA, target = false },
}

monster.defenses = {
	defense = 130,
	armor = 130,
	{ name = "combat", type = COMBAT_HEALING, chance = 15, interval = 2000, minDamage = 1450, maxDamage = 5350, effect = CONST_ME_MAGIC_BLUE },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 10 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 3 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 5 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "invisible", condition = true },
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Feel the power of death unleashed!", yell = false },
	{ text = "I will rule again and my realm of death will span the world!", yell = false },
	{ text = "My lich-knights will conquer this world for me!", yell = false },
}

mType:register(monster)
