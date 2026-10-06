-- LunarisOT (2026-10-05): a werehyaena shaman bound by Antirra Grayhound's rite (The Almanac of the Dark Orders, the
-- Hall of Phases' catacombs; deploy/quests/almanac-of-the-dark-orders.md 8.2, band 1.5k-3k). No race id (D-QC7). Look
-- approved by the owner from renders (D-AL30, 2026-10-05): dark with violet, so hunters tell the caster from the brute.
local mType = Game.createMonsterType("Moonbound Shaman")
local monster = {}

monster.description = "a moonbound shaman"
monster.experience = 2450
monster.outfit = {
	lookType = 1300,
	lookHead = 19,
	lookBody = 114,
	lookLegs = 89,
	lookFeet = 89,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 2800
monster.maxHealth = 2800
monster.race = "blood"
monster.corpse = 34189
monster.speed = 115
monster.manaCost = 0

monster.changeTarget = {
	interval = 5000,
	chance = 0,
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
	rewardBoss = false,
	illusionable = false,
	canPushItems = true,
	canPushCreatures = true,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0, -- bound: it never flees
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

-- design 8.2: about 594 gold a kill (242 per 1,000 experience), coins 25%
monster.loot = {
	{ id = 3035, chance = 100000, maxCount = 2 }, -- platinum coin
	{ id = 238, chance = 25000, maxCount = 2 }, -- great mana potion
	{ id = 33943, chance = 15000 }, -- werehyaena nose
	{ id = 3033, chance = 10000, maxCount = 2 }, -- small amethyst
	{ id = 16122, chance = 9000 }, -- green crystal splinter
	{ id = 16123, chance = 5000 }, -- brown crystal splinter
	{ id = 8092, chance = 4000 }, -- wand of starstorm
	{ id = 3067, chance = 4000 }, -- hailstorm rod
	{ id = 677, chance = 4000, maxCount = 3 }, -- small enchanted emerald
	{ id = 3429, chance = 2500 }, -- black shield
	{ id = 10303, chance = 10000 }, -- dark rosary
	{ id = 33944, chance = 1000 }, -- werehyaena talisman
	{ id = 22083, chance = 1000 }, -- moonlight crystals
	{ id = 34219, chance = 100 }, -- werehyaena trophy
}

monster.attacks = {
	{ name = "melee", type = COMBAT_PHYSICALDAMAGE, interval = 2 * 1000, minDamage = 0, maxDamage = -260 },
	{ name = "combat", type = COMBAT_EARTHDAMAGE, interval = 2 * 1000, chance = 17, minDamage = -280, maxDamage = -315, range = 5, radius = 4, target = true, shootEffect = CONST_ANI_EARTH, effect = CONST_ME_GREEN_RINGS },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2 * 1000, chance = 15, minDamage = -370, maxDamage = -430, range = 5, radius = 1, target = true, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2 * 1000, chance = 13, minDamage = -280, maxDamage = -325, length = 3, spread = 0, effect = CONST_ME_MORTAREA },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2 * 1000, chance = 10, minDamage = -280, maxDamage = -325, radius = 3, effect = CONST_ME_MORTAREA },
}

monster.defenses = {
	{ name = "speed", chance = 15, interval = 2 * 1000, speed = 200, duration = 5 * 1000, effect = CONST_ME_MAGIC_BLUE },
	defense = 0,
	armor = 38,
	mitigation = 0.90,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 40 },
	{ type = COMBAT_FIREDAMAGE, percent = 25 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -20 },
	{ type = COMBAT_HOLYDAMAGE, percent = -15 },
	{ type = COMBAT_DEATHDAMAGE, percent = 25 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = true },
}

mType:register(monster)
