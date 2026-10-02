local mType = Game.createMonsterType("Bakragore")
local monster = {}

monster.description = "Bakragore"
monster.experience = 15000000
monster.outfit = {
	lookType = 1671,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.events = {
	"RottenBloodBakragoreDeath",
}

monster.bosstiary = {
	bossRaceId = 2367,
	bossRace = RARITY_NEMESIS,
}

monster.health = 660000
monster.maxHealth = 660000
monster.race = "undead"
monster.corpse = 44012
monster.speed = 250
monster.manaCost = 0

monster.changeTarget = {
	interval = 10000,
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
	canPushCreatures = true,
	staticAttackChance = 98,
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
	maxSummons = 2,
	summons = {
		{ name = "Elder Bloodjaw", chance = 20, interval = 2000, count = 2 },
	},
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Light ... darkens!", yell = false },
	{ text = "Light .. the ... darkness!", yell = false },
	{ text = "Darkness ... is ... light!", yell = false },
	{ text = "WILL ... PUNISH ... YOU!", yell = false },
	{ text = "RAAAR!", yell = false },
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "crystal coin", chance = 8938, maxCount = 168 },
	{ name = "ultimate mana potion", chance = 11433, maxCount = 198 },
	{ name = "giant amethyst", chance = 10570, maxCount = 4 },
	{ name = "giant topaz", chance = 10570, maxCount = 6 },
	{ name = "ultimate spirit potion", chance = 11433, maxCount = 200 },
	{ name = "giant ruby", chance = 10570, maxCount = 6 },
	{ name = "giant sapphire", chance = 10570, maxCount = 6 },
	{ name = "mastermind potion", chance = 10938, maxCount = 67 },
	{ id = 3039, chance = 10570, maxCount = 3 }, -- red gem
	{ name = "violet gem", chance = 10970, maxCount = 8 },
	{ name = "yellow gem", chance = 10970, maxCount = 9 },
	-- { name = "figurine of bakragore", chance = 10970 },
	-- { name = "bakragore's amalgamation", chance = 570 },
	{ name = "spiritual horseshoe", chance = 470 },
	{ id = 43895, chance = 360 }, -- Bag you covet
	{ id = 7439, chance = 17910, maxCount = 81 }, -- berserk potion
	{ id = 3041, chance = 14925, maxCount = 9 }, -- blue gem
	{ id = 7443, chance = 10448, maxCount = 28 }, -- bullseye potion
	{ id = 30053, chance = 7463 }, -- dragon figurine
	{ id = 39040, chance = 2985 }, -- fiery tear
	{ id = 39037, chance = 1000 }, -- cobalt ridge
	{ id = 3038, chance = 23881, minCount = 4, maxCount = 8 }, -- green gem
	{ id = 23375, chance = 55224, minCount = 68, maxCount = 110 }, -- supreme health potion
	{ id = 49271, chance = 17910, minCount = 27, maxCount = 61 }, -- transcendence potion
	{ id = 30060, chance = 31343, maxCount = 4 }, -- giant emerald
	{ id = 43968, chance = 5970 }, -- Bakragore's amalgamation
	{ id = 43961, chance = 1000 }, -- darklight figurine
	{ id = 43963, chance = 1000 }, -- figurine of Bakragore
	{ id = 43962, chance = 1000 }, -- putrefactive figurine
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -3000 },
	{ name = "combat", interval = 3000, chance = 35, type = COMBAT_ICEDAMAGE, minDamage = -900, maxDamage = -1100, range = 7, radius = 7, shootEffect = CONST_ANI_ICE, effect = 243, target = true },
	{ name = "combat", interval = 2000, chance = 13, type = COMBAT_DEATHDAMAGE, minDamage = -100, maxDamage = -1000, length = 8, spread = 0, effect = 252, target = false },
	{ name = "combat", interval = 3000, chance = 30, type = COMBAT_FIREDAMAGE, minDamage = -1000, maxDamage = -2000, length = 8, spread = 0, effect = 249, target = false },
	{ name = "combat", interval = 2000, chance = 30, type = COMBAT_ICEDAMAGE, minDamage = -950, maxDamage = -2400, range = 7, radius = 3, shootEffect = 37, effect = 240, target = true },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_DEATHDAMAGE, minDamage = -1000, maxDamage = -2500, length = 8, spread = 0, effect = 244, target = false },
}

monster.defenses = {
	defense = 135,
	armor = 135,
	{ name = "combat", interval = 3000, chance = 15, type = COMBAT_HEALING, minDamage = 2500, maxDamage = 3500, effect = 236, target = false },
	{ name = "speed", interval = 4000, chance = 80, speedChange = 700, effect = CONST_ME_MAGIC_RED, target = false, duration = 6000 },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 15 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 15 },
	{ type = COMBAT_EARTHDAMAGE, percent = 15 },
	{ type = COMBAT_FIREDAMAGE, percent = 15 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 15 },
	{ type = COMBAT_HOLYDAMAGE, percent = 15 },
	{ type = COMBAT_DEATHDAMAGE, percent = 15 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType.onThink = function(monster, interval) end

mType.onAppear = function(monster, creature)
	if monster:getType():isRewardBoss() then
		monster:setReward(true)
	end
end

mType.onDisappear = function(monster, creature) end

mType.onMove = function(monster, creature, fromPosition, toPosition) end

mType.onSay = function(monster, creature, type, message) end

mType:register(monster)
