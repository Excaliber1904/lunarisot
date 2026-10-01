local mType = Game.createMonsterType("Ushuriel")
local monster = {}

monster.description = "Ushuriel"
monster.experience = 10000
monster.outfit = {
	lookType = 12,
	lookHead = 0,
	lookBody = 57,
	lookLegs = 0,
	lookFeet = 80,
	lookAddons = 0,
	lookMount = 0,
}

monster.events = {
	"InquisitionBossDeath",
}

monster.health = 31500
monster.maxHealth = 31500
monster.race = "fire"
monster.corpse = 6068
monster.speed = 220
monster.manaCost = 0

monster.changeTarget = {
	interval = 5000,
	chance = 8,
}

monster.bosstiary = {
	bossRaceId = 415,
	bossRace = RARITY_BANE,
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
	rewardBoss = false,
	illusionable = false,
	canPushItems = true,
	canPushCreatures = true,
	staticAttackChance = 85,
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
	{ text = "You can't run or hide forever!", yell = false },
	{ text = "I'm the executioner of the Seven!", yell = false },
	{ text = "The final punishment awaits you!", yell = false },
	{ text = "The judgement is guilty! The sentence is death!", yell = false },
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "gold coin", chance = 50000, maxCount = 192 },
	{ name = "platinum coin", chance = 20000, maxCount = 30 },
	{ name = "orb", chance = 16666 },
	{ name = "life crystal", chance = 16666 },
	{ name = "mind stone", chance = 20000 },
	{ name = "spike sword", chance = 9090 },
	{ name = "fire sword", chance = 14285 },
	{ name = "giant sword", chance = 7692 },
	{ id = 3307, chance = 11111 }, -- scimitar
	{ name = "warrior helmet", chance = 20000 },
	{ name = "strange helmet", chance = 8333 },
	{ name = "crown helmet", chance = 6250 },
	{ name = "royal helmet", chance = 20000 },
	{ name = "brown mushroom", chance = 50000, maxCount = 30 },
	{ name = "mysterious voodoo skull", chance = 12500 },
	{ name = "skull helmet", chance = 20000 },
	{ name = "iron ore", chance = 33333 },
	{ id = 5884, chance = 4761 }, -- spirit container
	{ name = "flask of warrior's sweat", chance = 5555 },
	{ name = "enchanted chicken wing", chance = 7692 },
	{ name = "huge chunk of crude iron", chance = 14285 },
	{ name = "hardened bone", chance = 25000, maxCount = 20 },
	{ name = "demon horn", chance = 8333, maxCount = 2 },
	{ id = 6103, chance = 2063 }, -- unholy book
	{ name = "demonic essence", chance = 100000 },
	{ id = 7385, chance = 10000 }, -- crimson sword
	{ name = "thaian sword", chance = 25000 },
	{ name = "dragon slayer", chance = 8333 },
	{ name = "runed sword", chance = 6666 },
	{ name = "great mana potion", chance = 20000 },
	{ name = "great health potion", chance = 20000, maxCount = 2 },
	{ name = "great spirit potion", chance = 20000 },
	{ name = "ultimate health potion", chance = 20000 },
	{ name = "gold ingot", chance = 16666 },
	{ id = 3028, chance = 1000, maxCount = 3 }, -- small diamond
	{ id = 3029, chance = 1000, maxCount = 8 }, -- small sapphire
	{ id = 3027, chance = 1000, maxCount = 14 }, -- black pearl
	{ id = 3032, chance = 1000, maxCount = 6 }, -- small emerald
	{ id = 3026, chance = 1000, maxCount = 14 }, -- white pearl
	{ id = 3033, chance = 1000, maxCount = 17 }, -- small amethyst
	{ id = 7365, chance = 1000, maxCount = 8 }, -- onyx arrow
	{ id = 3069, chance = 1000 }, -- necrotic rod
	{ id = 3066, chance = 1000 }, -- snakebite rod
	{ id = 3275, chance = 1000 }, -- double axe
	{ id = 3046, chance = 1000 }, -- magic light wand
	{ id = 6299, chance = 1000 }, -- death ring
	{ id = 3051, chance = 1000 }, -- energy ring
	{ id = 3049, chance = 1000 }, -- stealth ring
	{ id = 3063, chance = 1000 }, -- gold ring
	{ id = 3290, chance = 1000 }, -- silver dagger
	{ id = 3054, chance = 1000 }, -- silver amulet
	{ id = 3084, chance = 1000 }, -- protection amulet
	{ id = 3356, chance = 1000 }, -- devil helmet
	{ id = 3048, chance = 1000 }, -- might ring
	{ id = 3081, chance = 1000 }, -- stone skin amulet
	{ id = 3098, chance = 1000 }, -- ring of healing
	{ id = 3072, chance = 1000 }, -- wand of decay
	{ id = 3070, chance = 1000 }, -- moonlight rod
	{ id = 3079, chance = 1000 }, -- boots of haste
	{ id = 3038, chance = 1000 }, -- green gem
	{ id = 3041, chance = 1000 }, -- blue gem
	{ id = 8896, chance = 16928 }, -- slightly rusted armor
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -1088 },
	{ name = "combat", interval = 1000, chance = 10, type = COMBAT_PHYSICALDAMAGE, minDamage = -250, maxDamage = -500, length = 10, spread = 3, effect = CONST_ME_MORTAREA, target = false },
	{ name = "combat", interval = 1000, chance = 8, type = COMBAT_DEATHDAMAGE, minDamage = -30, maxDamage = -760, radius = 5, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MORTAREA, target = false },
	{ name = "combat", interval = 2000, chance = 9, type = COMBAT_EARTHDAMAGE, minDamage = -200, maxDamage = -585, length = 8, spread = 3, effect = CONST_ME_SMALLPLANTS, target = false },
	{ name = "combat", interval = 1000, chance = 8, type = COMBAT_ICEDAMAGE, minDamage = 0, maxDamage = -430, radius = 6, effect = CONST_ME_ICETORNADO, target = false },
	{ name = "drunk", interval = 3000, chance = 11, radius = 6, effect = CONST_ME_SOUND_PURPLE, target = false },
	-- energy damage
	{ name = "condition", type = CONDITION_ENERGY, interval = 2000, chance = 15, minDamage = -250, maxDamage = -250, radius = 4, effect = CONST_ME_ENERGYHIT, target = false },
}

monster.defenses = {
	defense = 45,
	armor = 50,
	{ name = "combat", interval = 1000, chance = 12, type = COMBAT_HEALING, minDamage = 400, maxDamage = 600, effect = CONST_ME_MAGIC_GREEN, target = false },
	{ name = "speed", interval = 1000, chance = 4, speedChange = 400, effect = CONST_ME_MAGIC_BLUE, target = false, duration = 7000 },
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 50 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 30 },
	{ type = COMBAT_EARTHDAMAGE, percent = 30 },
	{ type = COMBAT_FIREDAMAGE, percent = 30 },
	{ type = COMBAT_LIFEDRAIN, percent = 100 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = 30 },
	{ type = COMBAT_HOLYDAMAGE, percent = 25 },
	{ type = COMBAT_DEATHDAMAGE, percent = 100 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
