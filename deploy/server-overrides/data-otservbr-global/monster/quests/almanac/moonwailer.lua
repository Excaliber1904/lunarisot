-- LunarisOT (2026-10-05): a banshee of the House of Howls whose dirge keeps the bound beasts asleep in themselves (The
-- Almanac of the Dark Orders, the Hall of Phases' catacombs; deploy/quests/almanac-of-the-dark-orders.md 8.4, band
-- 1.5k-3k). No race id (D-QC7). Look approved by the owner from renders (D-AL30, 2026-10-05): a wailing spirit with
-- star-signs (look 1389, which no other creature of ours wears; the plain banshee could not be told apart by colour).
local mType = Game.createMonsterType("Moonwailer")
local monster = {}

monster.description = "a moonwailer"
monster.experience = 2000
monster.outfit = {
	lookType = 1389,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 2400
monster.maxHealth = 2400
monster.race = "undead"
monster.corpse = 6019
monster.speed = 110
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
	canPushItems = false,
	canPushCreatures = false,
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
	{ text = "Sleep, little wolf. Sleep inside yourself.", yell = false },
	{ text = "Hush now.", yell = false },
	{ text = "Mmmmmm...", yell = false },
}

-- design 8.4: about 369 gold a kill (184 per 1,000 experience), coins 27% (0-2 platinum: 1-2 at two in three, the
-- engine rolls 1 to the maximum)
monster.loot = {
	{ id = 3035, chance = 66667, maxCount = 2 }, -- platinum coin
	{ id = 11446, chance = 10000 }, -- hair of a banshee
	{ id = 10420, chance = 10000 }, -- petrified scream
	{ id = 3027, chance = 6000 }, -- black pearl
	{ id = 3026, chance = 6000 }, -- white pearl
	{ id = 3017, chance = 4000 }, -- silver brooch
	{ id = 3054, chance = 5000 }, -- silver amulet
	{ id = 237, chance = 15000 }, -- strong mana potion
	{ id = 2917, chance = 10000 }, -- candlestick
	{ id = 3081, chance = 1000 }, -- stone skin amulet
	{ id = 3098, chance = 2000 }, -- ring of healing
	{ id = 3007, chance = 800 }, -- crystal ring
	{ id = 3061, chance = 1000 }, -- life crystal
	{ id = 3038, chance = 600 }, -- green gem
	{ id = 3036, chance = 400 }, -- violet gem
	{ id = 3567, chance = 600 }, -- blue robe
	{ id = 811, chance = 300 }, -- terra mantle
	{ id = 22083, chance = 1000 }, -- moonlight crystals
}

monster.attacks = {
	{ name = "melee", type = COMBAT_PHYSICALDAMAGE, interval = 2 * 1000, minDamage = 0, maxDamage = -150 },
	{ name = "combat", type = COMBAT_LIFEDRAIN, interval = 2 * 1000, chance = 15, minDamage = -150, maxDamage = -250, radius = 3, effect = CONST_ME_SOUND_WHITE, target = false },
	{ name = "combat", type = COMBAT_DEATHDAMAGE, interval = 2 * 1000, chance = 15, minDamage = -150, maxDamage = -330, range = 7, target = true, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA },
	{ name = "speed", interval = 2 * 1000, chance = 10, speedChange = -600, range = 7, target = true, duration = 15 * 1000, effect = CONST_ME_SOUND_BLUE },
}

monster.defenses = {
	{ name = "combat", type = COMBAT_HEALING, interval = 2 * 1000, chance = 15, minDamage = 120, maxDamage = 190, effect = CONST_ME_MAGIC_BLUE, target = false },
	defense = 0,
	armor = 25,
	mitigation = 1.74, -- the banshee's (the design names armor only)
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 100 },
	{ type = COMBAT_FIREDAMAGE, percent = 100 },
	{ type = COMBAT_LIFEDRAIN, percent = 100 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 100 },
	{ type = COMBAT_ICEDAMAGE, percent = 0 },
	{ type = COMBAT_HOLYDAMAGE, percent = -25 },
	{ type = COMBAT_DEATHDAMAGE, percent = 100 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
