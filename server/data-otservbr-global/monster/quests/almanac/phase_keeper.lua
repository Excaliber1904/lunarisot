-- LunarisOT (2026-10-05): an undead astrologer of the House of Howls who tends the hall's mirrors (The Almanac of the
-- Dark Orders, the Hall of Phases' catacombs; deploy/quests/almanac-of-the-dark-orders.md 8.3, band 3k-5k). No race id
-- (D-QC7). Look approved by the owner from renders (D-AL30, 2026-10-05): a hooded spirit in moonfire (look 1844, which
-- no other creature of ours wears; the plain lich could not be told apart by colour).
local mType = Game.createMonsterType("Phase Keeper")
local monster = {}

monster.description = "a phase keeper"
monster.experience = 3600
monster.outfit = {
	lookType = 1844,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 4400
monster.maxHealth = 4400
monster.race = "undead"
monster.corpse = 6028
monster.speed = 105
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 10,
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
	{ text = "The moon is a clock. Yours has stopped.", yell = false },
	{ text = "Mind the mirrors.", yell = false },
}

-- design 8.3: about 779 gold a kill (216 per 1,000 experience), coins 24%
monster.loot = {
	{ id = 3035, chance = 95000, maxCount = 3 }, -- platinum coin
	{ id = 237, chance = 30000, maxCount = 2 }, -- strong mana potion
	{ id = 3027, chance = 10000, maxCount = 2 }, -- black pearl
	{ id = 9057, chance = 10000, maxCount = 2 }, -- small topaz
	{ id = 10320, chance = 15000 }, -- book of necromantic rituals
	{ id = 3062, chance = 5000 }, -- mind stone
	{ id = 3037, chance = 3000 }, -- yellow gem
	{ id = 3373, chance = 2000 }, -- strange helmet
	{ id = 3098, chance = 3000 }, -- ring of healing
	{ id = 3324, chance = 2500 }, -- skull staff
	{ id = 7424, chance = 1500 }, -- lunar staff
	{ id = 9058, chance = 800 }, -- gold ingot
	{ id = 3041, chance = 600 }, -- blue gem
	{ id = 8073, chance = 500 }, -- spellbook of warding
	{ id = 3435, chance = 500 }, -- castle shield
	{ id = 3055, chance = 600 }, -- platinum amulet
	{ id = 3567, chance = 500 }, -- blue robe
	{ id = 820, chance = 500 }, -- lightning boots
	{ id = 22083, chance = 3000 }, -- moonlight crystals
}

monster.attacks = {
	{ name = "melee", type = COMBAT_PHYSICALDAMAGE, interval = 2 * 1000, minDamage = 0, maxDamage = -200 },
	{ name = "combat", type = COMBAT_ICEDAMAGE, interval = 2 * 1000, chance = 15, minDamage = -300, maxDamage = -450, length = 6, spread = 0, effect = CONST_ME_ICEATTACK },
	{ name = "combat", type = COMBAT_LIFEDRAIN, interval = 2 * 1000, chance = 20, minDamage = -250, maxDamage = -400, range = 7, target = true, shootEffect = CONST_ANI_SMALLICE, effect = CONST_ME_MAGIC_RED },
	{ name = "combat", type = COMBAT_ICEDAMAGE, interval = 2 * 1000, chance = 10, minDamage = -200, maxDamage = -300, range = 7, radius = 2, target = true, shootEffect = CONST_ANI_ICE, effect = CONST_ME_ICEAREA },
	{ name = "speed", interval = 2 * 1000, chance = 10, speedChange = -600, range = 7, target = true, duration = 15 * 1000, effect = CONST_ME_MAGIC_RED },
}

monster.defenses = {
	{ name = "combat", type = COMBAT_HEALING, interval = 2 * 1000, chance = 10, minDamage = 150, maxDamage = 250, effect = CONST_ME_MAGIC_BLUE, target = false },
	defense = 0,
	armor = 50,
	mitigation = 1.50,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 20 },
	{ type = COMBAT_EARTHDAMAGE, percent = 80 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
	{ type = COMBAT_LIFEDRAIN, percent = 100 },
	{ type = COMBAT_MANADRAIN, percent = 100 },
	{ type = COMBAT_DROWNDAMAGE, percent = 100 },
	{ type = COMBAT_ICEDAMAGE, percent = 30 },
	{ type = COMBAT_HOLYDAMAGE, percent = -25 },
	{ type = COMBAT_DEATHDAMAGE, percent = 80 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
