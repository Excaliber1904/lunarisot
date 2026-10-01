local mType = Game.createMonsterType("Feroxa5")
local monster = {}

monster.name = "Feroxa"
monster.description = "Feroxa"
monster.experience = 0
monster.outfit = {
	lookType = 731,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.health = 150000
monster.maxHealth = 150000
monster.race = "blood"
monster.corpse = 22089
monster.speed = 175
monster.manaCost = 0

monster.changeTarget = {
	interval = 2000,
	chance = 2,
}

-- the form that is killed (form 1 is replaced, never killed) counts for Feroxa's bosstiary entry
monster.bosstiary = {
	bossRaceId = 1149,
	bossRace = RARITY_NEMESIS,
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
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = false,
	canWalkOnPoison = false,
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
	{ id = 16119, chance = 10000, maxCount = 9 }, -- blue crystal shard
	{ id = 16120, chance = 10000, maxCount = 3 }, -- violet crystal shard
	{ id = 16124, chance = 10000, maxCount = 9 }, -- blue crystal splinter
	{ id = 3041, chance = 2500 }, -- blue gem
	{ id = 3039, chance = 2500 }, -- red gem
	{ id = 3079, chance = 1500 }, -- boots of haste
	{ id = 3035, chance = 100000, maxCount = 50 }, -- platinum coin
	{ id = 7643, chance = 10000, maxCount = 9 }, -- ultimate health potion
	{ id = 238, chance = 10000, maxCount = 10 }, -- great mana potion
	{ id = 239, chance = 10000, maxCount = 9 }, -- great health potion
	{ id = 22062, chance = 10000, unique = true }, -- werewolf helmet
	{ id = 22060, chance = 1500 }, -- werewolf amulet
	{ id = 22084, chance = 1500 }, -- wolf backpack
	{ id = 7436, chance = 1500 }, -- angelic axe
	{ id = 7419, chance = 1500 }, -- dreaded cleaver
	{ id = 22085, chance = 1500 }, -- fur armor
	{ id = 22086, chance = 1500 }, -- badger boots
	{ id = 22104, chance = 12000 }, -- trophy of feroxa
	{ id = 16126, chance = 52542 }, -- red crystal fragment
	{ id = 3028, chance = 64407, maxCount = 5 }, -- small diamond
	{ id = 22083, chance = 100000, maxCount = 9 }, -- moonlight crystals
	{ id = 8061, chance = 1000 }, -- skullcracker armor
	{ id = 3030, chance = 57627, maxCount = 8 }, -- small ruby
	{ id = 16123, chance = 13559, maxCount = 8 }, -- brown crystal splinter
	{ id = 16121, chance = 10169, maxCount = 9 }, -- green crystal shard
	{ id = 3070, chance = 8475 }, -- moonlight rod
	{ id = 22087, chance = 13559 }, -- wereboar loincloth
	{ id = 8082, chance = 6780 }, -- underworld rod
	{ id = 7642, chance = 13559, maxCount = 8 }, -- great spirit potion
	{ id = 3029, chance = 11864, maxCount = 9 }, -- small sapphire
	{ id = 3326, chance = 1695 }, -- epee
	{ id = 3031, chance = 25424, maxCount = 381 }, -- gold coin
	{ id = 16122, chance = 11864, maxCount = 9 }, -- green crystal splinter
	{ id = 3033, chance = 6780, maxCount = 8 }, -- small amethyst
	{ id = 8094, chance = 10169 }, -- wand of voodoo
	{ id = 7428, chance = 5085 }, -- bonebreaker
	{ id = 3081, chance = 1695 }, -- stone skin amulet
	{ id = 9057, chance = 10169, maxCount = 8 }, -- small topaz
	{ id = 7454, chance = 3390 }, -- glorious axe
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = -1400, maxDamage = -1800 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_DEATHDAMAGE, minDamage = -700, maxDamage = -1050, radius = 6, effect = CONST_ME_MORTAREA, target = false },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_MANADRAIN, minDamage = -700, maxDamage = -1250, length = 9, spread = 0, effect = CONST_ME_MAGIC_BLUE, target = false },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_PHYSICALDAMAGE, minDamage = -450, maxDamage = -700, radius = 7, effect = CONST_ME_BLOCKHIT, target = false },
}

monster.defenses = {
	defense = 55,
	armor = 50,
	{ name = "speed", interval = 2000, chance = 12, speedChange = 1250, effect = CONST_ME_MAGIC_RED, target = false, duration = 10000 },
	{ name = "feroxa summon", interval = 2000, chance = 20, target = false },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = 0 },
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
