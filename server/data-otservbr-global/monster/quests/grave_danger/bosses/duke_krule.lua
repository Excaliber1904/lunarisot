local mType = Game.createMonsterType("Duke Krule")
local monster = {}

monster.description = "Duke Krule"
monster.experience = 55000
monster.outfit = {
	lookType = 1221,
	lookHead = 8,
	lookBody = 8,
	lookLegs = 19,
	lookFeet = 79,
	lookAddons = 3,
	lookMount = 0,
}

monster.events = {
	"grave_danger_death",
}

monster.health = 75000
monster.maxHealth = 75000
monster.race = "venom"
monster.corpse = 31599
monster.speed = 125
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 10,
}

monster.bosstiary = {
	bossRaceId = 1758,
	bossRace = RARITY_ARCHFOE,
}

monster.strategiesTarget = {
	nearest = 100,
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

monster.summon = {
	maxSummons = 4,
	summons = {
		{ name = "Soul Scourge", chance = 20, interval = 2000, count = 4 },
	},
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "platinum coin", chance = 100000, maxCount = 9 },
	{ name = "crystal coin", minCount = 0, maxCount = 2, chance = 50000 },
	{ name = "supreme health potion", chance = 35000, maxCount = 20 },
	{ name = "ultimate mana potion", minCount = 0, maxCount = 20, chance = 32000 },
	{ name = "ultimate spirit potion", minCount = 0, maxCount = 20, chance = 32000 },
	{ name = "bullseye potion", minCount = 0, maxCount = 10, chance = 12000 },
	{ name = "mastermind potion", minCount = 0, maxCount = 10, chance = 12000 },
	{ name = "berserk potion", minCount = 0, maxCount = 10, chance = 12000 },
	{ name = "green gem", minCount = 0, maxCount = 2, chance = 12000 },
	{ name = "silver token", chance = 9500, maxCount = 3 },
	{ name = "blue gem", chance = 11000, maxCount = 2 },
	{ name = "crusader helmet", chance = 6400 },
	{ name = "gold ingot", minCount = 0, maxCount = 1, chance = 10000 },
	{ id = 3039, chance = 11000, maxCount = 2 }, -- red gem
	{ name = "terra hood", chance = 7800 },
	{ name = "yellow gem", chance = 9500, maxCount = 2 },
	{ name = "young lich worm", chance = 5800 },
	{ name = "bear skin", chance = 1800 },
	{ name = "noble amulet", chance = 1100 },
	{ name = "rotten heart", chance = 1700 },
	{ name = "terra helmet", chance = 700 },
	{ name = "final judgement", chance = 460 },
	{ id = 5888, chance = 29524, minCount = 4, maxCount = 4 }, -- piece of hell steel
	{ id = 3036, chance = 11429, maxCount = 2 }, -- violet gem
	{ id = 23544, chance = 9524 }, -- collar of red plasma
	{ id = 23542, chance = 10476 }, -- collar of blue plasma (LunarisOT: the plain form, not the worn 23526; finding (194))
	{ id = 23543, chance = 13333 }, -- collar of green plasma
	{ id = 23533, chance = 1905 }, -- ring of red plasma
	{ id = 23529, chance = 10476 }, -- ring of blue plasma
	{ id = 23531, chance = 7619 }, -- ring of green plasma
	{ id = 5885, chance = 16190 }, -- flask of warrior's sweat
	{ id = 7427, chance = 14286 }, -- chaos mace
	{ id = 31588, chance = 6667 }, -- ancient liche bone
	{ id = 30060, chance = 952 }, -- giant emerald
	{ id = 30061, chance = 4762 }, -- giant sapphire
	{ id = 30059, chance = 1000 }, -- giant ruby
	{ id = 31579, chance = 1000 }, -- embrace of nature
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -900 },
	{ name = "combat", interval = 3500, chance = 37, type = COMBAT_PHYSICALDAMAGE, minDamage = -700, maxDamage = -1200, length = 7, spread = 0, effect = CONST_ME_BLOCKHIT, target = false },
	{ name = "combat", interval = 2500, chance = 20, type = COMBAT_PHYSICALDAMAGE, minDamage = -400, maxDamage = -1000, length = 7, spread = 0, effect = CONST_ME_BLOCKHIT, target = false },
	{ name = "combat", interval = 4200, chance = 40, type = COMBAT_FIREDAMAGE, minDamage = -300, maxDamage = -500, radius = 9, effect = CONST_ME_HITBYFIRE, target = false },
}

monster.defenses = {
	defense = 25,
	armor = 78,
	--	mitigation = ???,
	{ name = "combat", interval = 2000, chance = 14, type = COMBAT_HEALING, minDamage = 150, maxDamage = 350, effect = CONST_ME_MAGIC_BLUE, target = false },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 5 },
	{ type = COMBAT_EARTHDAMAGE, percent = 20 },
	{ type = COMBAT_FIREDAMAGE, percent = -15 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 40 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
