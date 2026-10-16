local mType = Game.createMonsterType("Rupture")
local monster = {}

monster.description = "Rupture"
monster.experience = 112000
monster.outfit = {
	lookType = 875,
	lookHead = 77,
	lookBody = 79,
	lookLegs = 3,
	lookFeet = 85,
	lookAddons = 0,
	lookMount = 0,
}

monster.bosstiary = {
	bossRaceId = 1225,
	bossRace = RARITY_ARCHFOE,
}

monster.health = 290000
monster.maxHealth = 290000
monster.race = "venom"
monster.corpse = 23564
monster.speed = 225
monster.manaCost = 0

monster.changeTarget = {
	interval = 2000,
	chance = 25,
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
	canWalkOnEnergy = true,
	canWalkOnFire = true,
	canWalkOnPoison = true,
}

monster.events = {
	"RuptureResonance",
	"RuptureHeal",
	"HeartBossDeath",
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
	{ id = 3031, chance = 100000, maxCount = 200 }, -- gold coin
	{ id = 3035, chance = 100000, minCount = 30, maxCount = 30 }, -- platinum coin
	{ id = 7643, chance = 8000, maxCount = 5 }, -- ultimate health potion
	{ id = 16119, chance = 8000, maxCount = 5 }, -- blue crystal shard
	{ id = 16121, chance = 8000, maxCount = 5 }, -- green crystal shard
	{ id = 3033, chance = 8000, maxCount = 10 }, -- small amethyst
	{ id = 3029, chance = 8000, maxCount = 19 }, -- small sapphire
	{ id = 16120, chance = 8000, maxCount = 5 }, -- violet crystal shard
	{ id = 23535, chance = 8000, maxCount = 9 }, -- energy bar
	{ id = 23506, chance = 8000 }, -- plasma pearls
	{ id = 23510, chance = 100000 }, -- odd organ
	{ id = 22721, chance = 100000, maxCount = 7 }, -- gold token
	{ id = 23509, chance = 100000 }, -- mysterious remains
	{ id = 3038, chance = 6000 }, -- green gem
	{ id = 7427, chance = 6000 }, -- chaos mace
	{ id = 23531, chance = 4000 }, -- ring of green plasma
	{ id = 23533, chance = 4000 }, -- ring of red plasma
	{ id = 23474, chance = 2000, unique = true }, -- tiara of power
	{ id = 23477, chance = 2000, unique = true }, -- void boots
	{ id = 281, chance = 17857 }, -- giant shimmering pearl
	{ id = 3036, chance = 10714 }, -- violet gem
	{ id = 9057, chance = 14286, minCount = 10, maxCount = 10 }, -- small topaz
	{ id = 23529, chance = 16071 }, -- ring of blue plasma
	{ id = 7642, chance = 67857, minCount = 5, maxCount = 5 }, -- great spirit potion
	{ id = 23543, chance = 12500 }, -- collar of green plasma
	{ id = 8050, chance = 7143 }, -- crystalline armor
	{ id = 3039, chance = 21429 }, -- red gem
	{ id = 7426, chance = 14286 }, -- amber staff
	{ id = 238, chance = 48214, maxCount = 14 }, -- great mana potion
	{ id = 3028, chance = 16071, maxCount = 19 }, -- small diamond
	{ id = 23544, chance = 10714 }, -- collar of red plasma
	{ id = 3032, chance = 26786, maxCount = 18 }, -- small emerald
	{ id = 828, chance = 10714 }, -- lightning headband
	{ id = 7451, chance = 17857 }, -- shadow sceptre
	{ id = 3037, chance = 19643 }, -- yellow gem
	{ id = 822, chance = 1786 }, -- lightning legs
	{ id = 23542, chance = 12500 }, -- collar of blue plasma (LunarisOT: the plain form, not the worn 23526; finding (194))
	{ id = 3041, chance = 12500 }, -- blue gem
	{ id = 6553, chance = 1786 }, -- ruthless axe
	{ id = 7403, chance = 1786 }, -- berserker
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = -250, maxDamage = -1000 },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_ENERGYDAMAGE, minDamage = -350, maxDamage = -800, length = 10, spread = 0, effect = CONST_ME_LOSEENERGY, target = false },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_DEATHDAMAGE, minDamage = -150, maxDamage = -300, radius = 4, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_SMALLCLOUDS, target = true },
	{ name = "rupture wave", interval = 2000, chance = 20, minDamage = -700, maxDamage = -1100, target = false },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_LIFEDRAIN, minDamage = -300, maxDamage = -600, length = 9, spread = 0, effect = CONST_ME_MAGIC_RED, target = false },
	{ name = "anomaly break", interval = 2000, chance = 40, target = false },
}

monster.defenses = {
	defense = 100,
	armor = 100,
	--	mitigation = ???,
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_HEALING, minDamage = 150, maxDamage = 400, effect = CONST_ME_MAGIC_BLUE, target = false },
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
