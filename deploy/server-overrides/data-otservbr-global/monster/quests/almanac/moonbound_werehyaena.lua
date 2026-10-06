-- LunarisOT (2026-10-05): a werehyaena of the pack, bound by Antirra Grayhound's rite (The Almanac of the Dark Orders,
-- the Hall of Phases' catacombs; deploy/quests/almanac-of-the-dark-orders.md 8.1, band 1.5k-3k). No race id (no
-- Bestiary entry: D-QC7). Look approved by the owner from renders (D-AL30, 2026-10-05): grey with moon blue.
local mType = Game.createMonsterType("Moonbound Werehyaena")
local monster = {}

monster.description = "a moonbound werehyaena"
monster.experience = 2500
monster.outfit = {
	lookType = 1300,
	lookHead = 0,
	lookBody = 19,
	lookLegs = 86,
	lookFeet = 86,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 3100
monster.maxHealth = 3100
monster.race = "blood"
monster.corpse = 33821
monster.speed = 125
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

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Snarl!", yell = false },
	{ text = "Hrrrr...", yell = false },
}

-- design 8.1: about 509 gold a kill (203 per 1,000 experience), coins 29%; ids only (no name lookups)
monster.loot = {
	{ id = 3035, chance = 100000, maxCount = 2 }, -- platinum coin
	{ id = 239, chance = 45000, maxCount = 3 }, -- great health potion
	{ id = 33943, chance = 12000 }, -- werehyaena nose
	{ id = 678, chance = 8000, maxCount = 3 }, -- small enchanted amethyst
	{ id = 3039, chance = 4000 }, -- red gem
	{ id = 3037, chance = 4000 }, -- yellow gem
	{ id = 3269, chance = 10000 }, -- halberd
	{ id = 16126, chance = 8000 }, -- red crystal fragment
	{ id = 16127, chance = 5000 }, -- green crystal fragment
	{ id = 10303, chance = 10000 }, -- dark rosary
	{ id = 17812, chance = 4000 }, -- ratana
	{ id = 33944, chance = 1000 }, -- werehyaena talisman
	{ id = 22083, chance = 1500 }, -- moonlight crystals
	{ id = 3324, chance = 500 }, -- skull staff
	{ id = 34219, chance = 150 }, -- werehyaena trophy
}

monster.attacks = {
	{ name = "melee", type = COMBAT_PHYSICALDAMAGE, interval = 2 * 1000, minDamage = 0, maxDamage = -330 },
	{ name = "combat", type = COMBAT_EARTHDAMAGE, interval = 2 * 1000, chance = 17, minDamage = -175, maxDamage = -260, radius = 3, effect = CONST_ME_HITBYPOISON },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2 * 1000, chance = 15, minDamage = -300, maxDamage = -370, target = true, range = 5, radius = 1, shootEffect = CONST_ANI_LARGEROCK, effect = CONST_ME_MORTAREA },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2 * 1000, chance = 13, minDamage = -225, maxDamage = -280, length = 3, spread = 0, effect = CONST_ME_MORTAREA },
}

monster.defenses = {
	{ name = "speed", chance = 15, interval = 2 * 1000, speed = 200, duration = 5 * 1000, effect = CONST_ME_MAGIC_BLUE },
	defense = 0,
	armor = 36,
	mitigation = 0.90,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 40 },
	{ type = COMBAT_FIREDAMAGE, percent = 40 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -15 },
	{ type = COMBAT_HOLYDAMAGE, percent = -20 },
	{ type = COMBAT_DEATHDAMAGE, percent = 25 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = true },
}

mType:register(monster)
