local mType = Game.createMonsterType("Lord Azaram")
local monster = {}

monster.description = "Lord Azaram"
monster.experience = 55000
monster.outfit = {
	lookType = 1223,
	lookHead = 19,
	lookBody = 2,
	lookLegs = 94,
	lookFeet = 81,
	lookAddons = 3,
	lookMount = 0,
}

monster.events = {
	"azaram_health",
	"azaram_summon",
	"grave_danger_death", -- LunarisOT (P0-F, 2026-10-14): his kill counts the Ghostlands grave (the other bosses had it)
}

monster.health = 300000
monster.maxHealth = 300000
monster.race = "venom"
monster.corpse = 31599
monster.speed = 125
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 10,
}

monster.bosstiary = {
	bossRaceId = 1756,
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

monster.summon = {
	maxSummons = 5,
	summons = {
		{ name = "Condensed Sins", chance = 50, interval = 2000, count = 5 },
	},
}

monster.voices = {
	interval = 5000,
	chance = 10,
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "platinum coin", chance = 100000, maxCount = 9 },
	{ name = "crystal coin", chance = 50000, maxCount = 3 },
	{ name = "supreme health potion", chance = 35000, maxCount = 14 },
	{ name = "ultimate mana potion", minCount = 0, maxCount = 20, chance = 32000 },
	{ name = "ultimate spirit potion", minCount = 0, maxCount = 20, chance = 32000 },
	{ name = "bullseye potion", minCount = 0, maxCount = 10, chance = 12000 },
	{ name = "berserk potion", minCount = 0, maxCount = 10, chance = 12000 },
	{ name = "piece of hell steel", minCount = 0, maxCount = 4, chance = 9000 },
	{ id = 3039, chance = 12000, maxCount = 2 }, -- red gem
	{ name = "blue gem", minCount = 0, maxCount = 2, chance = 12000 },
	{ name = "silver token", chance = 9500, maxCount = 3 },
	{ name = "ancient liche bone", chance = 5200 },
	{ id = 23542, chance = 5200 }, -- collar of blue plasma
	{ id = 23544, chance = 5200 }, -- collar of red plasma
	{ id = 23543, chance = 5200 }, -- collar of green plasma
	{ name = "giant sapphire", chance = 7000 },
	{ name = "haunted blade", chance = 9000 },
	{ name = "huge chunk of crude iron", chance = 4500 },
	{ name = "knight armor", chance = 15000 },
	{ name = "violet gem", minCount = 0, maxCount = 1, chance = 10000 },
	{ name = "yellow gem", chance = 10000, maxCount = 2 },
	{ id = 23531, chance = 5000 }, -- ring of green plasma
	{ id = 23533, chance = 5000 }, -- ring of red plasma
	{ name = "young lich worm", chance = 5800 },
	{ name = "bear skin", chance = 1600 },
	{ name = "noble cape", chance = 1500 },
	{ name = "terra helmet", chance = 720 },
	{ name = "final judgement", chance = 410 },
	{ id = 7440, chance = 20588, minCount = 10, maxCount = 10 }, -- mastermind potion
	{ id = 3038, chance = 19608, maxCount = 2 }, -- green gem
	{ id = 828, chance = 3922 }, -- lightning headband
	{ id = 30059, chance = 1961 }, -- giant ruby
	{ id = 9058, chance = 16667 }, -- gold ingot
	{ id = 31579, chance = 1961 }, -- embrace of nature
	{ id = 31589, chance = 5882 }, -- rotten heart
	{ id = 23529, chance = 4902 }, -- ring of blue plasma
	{ id = 30060, chance = 980 }, -- giant emerald
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -1000, effect = CONST_ME_DRAWBLOOD },
	{ name = "lord azaram wave", interval = 3500, chance = 50, minDamage = -360, maxDamage = -900 },
	{ name = "combat", interval = 2700, chance = 20, type = COMBAT_EARTHDAMAGE, minDamage = -500, maxDamage = -1200, length = 7, spread = 0, effect = CONST_ME_STONES, target = false },
}

monster.defenses = {
	defense = 25,
	armor = 78,
	--	mitigation = ???,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 5 },
	{ type = COMBAT_EARTHDAMAGE, percent = 100 },
	{ type = COMBAT_FIREDAMAGE, percent = -10 },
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
