local mType = Game.createMonsterType("The Scourge of Oblivion")
local monster = {}

monster.description = "The Scourge Of Oblivion"
monster.experience = 75000
monster.outfit = {
	lookType = 875,
	lookHead = 79,
	lookBody = 3,
	lookLegs = 4,
	lookFeet = 2,
	lookAddons = 3,
	lookMount = 0,
}

monster.events = {
	"killingLibrary", -- (was "SecretLibraryBossDeath", which does not exist: no Library Liberator)
}

monster.bosstiary = {
	bossRaceId = 1642,
	bossRace = RARITY_ARCHFOE,
}

monster.health = 800000
monster.maxHealth = 800000
monster.race = "venom"
monster.corpse = 23561
monster.speed = 225
monster.manaCost = 0

monster.changeTarget = {
	interval = 2000,
	chance = 25,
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
	maxSummons = 8,
	summons = {
		{ name = "Charger", chance = 15, interval = 1000, count = 3 },
		{ name = "Spark of Destruction", chance = 15, interval = 1000, count = 5 },
	},
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "The Scourge Of Oblivion prepares a devestating attack!", yell = false },
	{ text = "The Scourge Of Oblivion activates its reflective shields!", yell = false },
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "platinum coin", chance = 100000, maxCount = 15 },
	{ name = "crystal coin", chance = 100000, maxCount = 13 },
	{ name = "green crystal shard", chance = 100000, maxCount = 5 },
	{ name = "violet crystal shard", chance = 100000, maxCount = 5 },
	{ name = "plasmatic lightning", chance = 100000 },
	{ name = "emerald bangle", chance = 100000 },
	{ name = "royal star", chance = 66666, maxCount = 100 },
	{ name = "small amethyst", chance = 66666, maxCount = 12 },
	{ name = "silver token", chance = 66666, maxCount = 22 },
	{ name = "mastermind potion", chance = 66666, maxCount = 10 },
	{ name = "ultimate mana potion", chance = 66666, maxCount = 6 },
	{ name = "giant emerald", chance = 66666 },
	{ id = 3039, chance = 66666 }, -- red gem
	{ name = "small ruby", chance = 33333, maxCount = 12 },
	{ name = "bullseye potion", chance = 33333, maxCount = 10 },
	{ name = "gold token", chance = 33333, maxCount = 8 },
	{ name = "supreme health potion", chance = 33333, maxCount = 6 },
	{ name = "blue crystal shard", chance = 33333, maxCount = 5 },
	{ name = "giant sapphire", chance = 33333 },
	{ name = "green gem", chance = 33333 },
	{ id = 23542, chance = 33333 }, -- collar of blue plasma
	{ name = "huge chunk of crude iron", chance = 33333 },
	{ name = "magic sulphur", chance = 33333 },
	{ name = "ring of the sky", chance = 33333 },
	{ name = "ultimate spirit potion", chance = 15000, maxCount = 20 },
	{ name = "small diamond", chance = 15000, maxCount = 12 },
	{ name = "small emerald", chance = 15000, maxCount = 12 },
	{ name = "rift shield", chance = 5000 },
	{ id = 281, chance = 5000 }, -- giant shimmering pearl (green)
	{ id = 3341, chance = 5000 }, -- arcane staff
	{ name = "skullcracker armor", chance = 5000 },
	{ name = "chaos mace", chance = 5000 },
	{ name = "cat's paw", chance = 5000 },
	{ name = "piggy bank", chance = 5000 },
	{ name = "mysterious remains", chance = 5000 },
	{ name = "energy bar", chance = 5000 },
	{ name = "library ticket", chance = 500, unique = true },
	{ name = "calamity", chance = 500, unique = true },
	{ name = "spark sphere", chance = 100000 },
	{ id = 30059, chance = 30588 }, -- giant ruby
	{ id = 282, chance = 11765 }, -- giant shimmering pearl
	{ id = 23543, chance = 3529 }, -- collar of green plasma
	{ id = 9058, chance = 14118 }, -- gold ingot
	{ id = 3037, chance = 22353 }, -- yellow gem
	{ id = 23544, chance = 10588 }, -- collar of red plasma
	{ id = 5809, chance = 4706 }, -- soul stone
	{ id = 9057, chance = 18824, maxCount = 23 }, -- small topaz
	{ id = 23529, chance = 9412 }, -- ring of blue plasma
	{ id = 23477, chance = 3529 }, -- void boots (LunarisOT: the plain form, not the worn 23476; finding (194))
	{ id = 7439, chance = 18824, maxCount = 19 }, -- berserk potion
	{ id = 3324, chance = 22353 }, -- skull staff
	{ id = 3041, chance = 9412 }, -- blue gem
	{ id = 23533, chance = 7059 }, -- ring of red plasma
	{ id = 22867, chance = 5882 }, -- rift crossbow
	{ id = 23531, chance = 9412 }, -- ring of green plasma
	{ id = 22727, chance = 2353 }, -- rift lance
	{ id = 22866, chance = 3529 }, -- rift bow
	{ id = 3036, chance = 3529 }, -- violet gem
	{ id = 8075, chance = 5882 }, -- spellbook of lost souls
	{ id = 7414, chance = 2353 }, -- abyss hammer
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 250, attack = 350 },
	{ name = "combat", interval = 1000, chance = 7, type = COMBAT_MANADRAIN, minDamage = -900, maxDamage = -1500, range = 7, shootEffect = CONST_ANI_ENERGY, effect = CONST_ME_POFF, target = false },
	{ name = "drunk", interval = 2000, chance = 20, radius = 5, effect = CONST_ME_SMALLCLOUDS, target = false, duration = 9000 },
	{ name = "strength", interval = 1000, chance = 9, range = 7, shootEffect = CONST_ANI_LARGEROCK, effect = CONST_ME_ENERGYAREA, target = false },
	{ name = "energy strike", interval = 2000, chance = 30, minDamage = -2000, maxDamage = -2700, range = 1, target = false },
	{ name = "combat", interval = 2000, chance = 8, type = COMBAT_FIREDAMAGE, minDamage = -1550, maxDamage = -2550, range = 7, radius = 7, shootEffect = CONST_ANI_FIRE, effect = CONST_ME_FIREAREA, target = true },
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_ENERGYDAMAGE, minDamage = -1075, maxDamage = -2405, range = 7, shootEffect = CONST_ANI_ENERGYBALL, effect = CONST_ME_ENERGYHIT, target = true },
	{ name = "combat", interval = 1000, chance = 20, type = COMBAT_LIFEDRAIN, minDamage = -600, maxDamage = -1500, radius = 8, effect = CONST_ME_LOSEENERGY, target = false },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_LIFEDRAIN, minDamage = -750, maxDamage = -1200, length = 8, spread = 0, effect = CONST_ME_PURPLEENERGY, target = false },
	{ name = "choking fear drown", interval = 2000, chance = 20, target = false },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_DEATHDAMAGE, minDamage = -450, maxDamage = -1400, radius = 4, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_MORTAREA, target = true },
	{ name = "combat", interval = 1000, chance = 10, type = COMBAT_MANADRAIN, minDamage = -800, maxDamage = -2300, radius = 8, effect = CONST_ME_MAGIC_GREEN, target = false },
	{ name = "speed", interval = 1000, chance = 12, speedChange = -800, radius = 6, effect = CONST_ME_POISONAREA, target = false, duration = 60000 },
	{ name = "strength", interval = 1000, chance = 8, radius = 5, effect = CONST_ME_HITAREA, target = false },
	{ name = "combat", interval = 1000, chance = 34, type = COMBAT_FIREDAMAGE, minDamage = -100, maxDamage = -700, range = 7, radius = 7, shootEffect = CONST_ANI_FIRE, effect = CONST_ME_FIREAREA, target = true },
	{ name = "combat", interval = 1000, chance = 15, type = COMBAT_LIFEDRAIN, minDamage = -300, maxDamage = -950, length = 8, spread = 0, effect = CONST_ME_MAGIC_RED, target = false },
}

monster.defenses = {
	defense = 160,
	armor = 160,
	--	mitigation = ???,
	{ name = "combat", interval = 6000, chance = 25, type = COMBAT_HEALING, minDamage = 2000, maxDamage = 5000, effect = CONST_ME_MAGIC_BLUE, target = false },
	{ name = "speed", interval = 1000, chance = 8, speedChange = 1901, effect = CONST_ME_MAGIC_RED, target = false, duration = 5000 },
	{ name = "invisible", interval = 1000, chance = 4, effect = CONST_ME_MAGIC_BLUE },
	{ name = "invisible", interval = 1000, chance = 17, effect = CONST_ME_MAGIC_BLUE },
}

monster.reflects = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 100 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 100 },
	{ type = COMBAT_EARTHDAMAGE, percent = 100 },
	{ type = COMBAT_FIREDAMAGE, percent = 100 },
	{ type = COMBAT_LIFEDRAIN, percent = 100 },
	{ type = COMBAT_MANADRAIN, percent = 100 },
	{ type = COMBAT_DROWNDAMAGE, percent = 100 },
	{ type = COMBAT_ICEDAMAGE, percent = 100 },
	{ type = COMBAT_HOLYDAMAGE, percent = 100 },
	{ type = COMBAT_DEATHDAMAGE, percent = 100 },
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
