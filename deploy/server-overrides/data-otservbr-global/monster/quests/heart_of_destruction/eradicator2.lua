local mType = Game.createMonsterType("Eradicator2")
local monster = {}

monster.name = "Eradicator"
monster.description = "Eradicator"
monster.experience = 50000
monster.outfit = {
	lookType = 875,
	lookHead = 94,
	lookBody = 3,
	lookLegs = 78,
	lookFeet = 94,
	lookAddons = 1,
	lookMount = 0,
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

monster.bosstiary = {
	bossRaceId = 1226, -- Eradicator's (1225 is Rupture's)
	bossRace = RARITY_ARCHFOE,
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

monster.events = {
	"HeartBossDeath",
	"EradicatorTransform",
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
	{ id = 3035, chance = 100000, maxCount = 42 }, -- platinum coin
	{ id = 16121, chance = 8000, maxCount = 5 }, -- green crystal shard
	{ id = 238, chance = 8000, maxCount = 14 }, -- great mana potion
	{ id = 7642, chance = 8000, maxCount = 17 }, -- great spirit potion
	{ id = 3033, chance = 8000, minCount = 10, maxCount = 10 }, -- small amethyst
	{ id = 3030, chance = 8000, maxCount = 19 }, -- small ruby
	{ id = 9057, chance = 8000, maxCount = 19 }, -- small topaz
	{ id = 7643, chance = 8000, maxCount = 18 }, -- ultimate health potion
	{ id = 16120, chance = 8000, maxCount = 5 }, -- violet crystal shard
	{ id = 23535, chance = 8000 }, -- energy bar
	{ id = 23520, chance = 8000 }, -- plasmatic lightning
	{ id = 22721, chance = 100000, maxCount = 7 }, -- gold token
	{ id = 23509, chance = 100000 }, -- mysterious remains
	{ id = 3041, chance = 6000 }, -- blue gem
	{ id = 3038, chance = 6000 }, -- green gem
	{ id = 8073, chance = 6000 }, -- spellbook of warding
	{ id = 3333, chance = 4000 }, -- crystal mace
	{ id = 23529, chance = 3500 }, -- ring of blue plasma
	{ id = 23531, chance = 3500 }, -- ring of green plasma
	{ id = 23533, chance = 3500 }, -- ring of red plasma
	{ id = 3554, chance = 5000, unique = true }, -- steel boots
	{ id = 8075, chance = 3000, unique = true }, -- spellbook of lost souls
	{ id = 3037, chance = 21138 }, -- yellow gem
	{ id = 23544, chance = 9756 }, -- collar of red plasma
	{ id = 23518, chance = 100000 }, -- spark sphere
	{ id = 23474, chance = 4878 }, -- tiara of power
	{ id = 23477, chance = 20325 }, -- void boots (LunarisOT: the plain form, not the worn 23476; finding (194))
	{ id = 16119, chance = 66667, maxCount = 5 }, -- blue crystal shard
	{ id = 3032, chance = 19512, maxCount = 19 }, -- small emerald
	{ id = 281, chance = 15447 }, -- giant shimmering pearl
	{ id = 3028, chance = 24390, maxCount = 19 }, -- small diamond
	{ id = 3036, chance = 3252 }, -- violet gem
	{ id = 3039, chance = 23577 }, -- red gem
	{ id = 23542, chance = 4878 }, -- collar of blue plasma (LunarisOT: the plain form, not the worn 23526; finding (194))
	{ id = 23543, chance = 13008 }, -- collar of green plasma
	{ id = 7426, chance = 12195 }, -- amber staff
	{ id = 8050, chance = 1626 }, -- crystalline armor
	{ id = 7388, chance = 1626 }, -- vile axe
	{ id = 7421, chance = 4065 }, -- onyx flail
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = -300, maxDamage = -1800 },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_PHYSICALDAMAGE, minDamage = -600, maxDamage = -1000, length = 8, spread = 0, effect = CONST_ME_BLOCKHIT, target = false },
	{ name = "combat", interval = 2000, chance = 20, type = COMBAT_PHYSICALDAMAGE, minDamage = -450, maxDamage = -900, radius = 8, effect = CONST_ME_BLOCKHIT, target = false },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_HOLYDAMAGE, minDamage = -300, maxDamage = -600, radius = 4, shootEffect = CONST_ANI_SMALLHOLY, effect = CONST_ME_HOLYDAMAGE, target = true },
	{ name = "big lifedrain wave", interval = 2000, chance = 20, minDamage = -700, maxDamage = -1000, target = false },
	{ name = "anomaly break", interval = 2000, chance = 40, target = false },
}

monster.defenses = {
	defense = 60,
	armor = 60,
	{ name = "combat", interval = 2000, chance = 100, type = COMBAT_HEALING, minDamage = 500, maxDamage = 1200, effect = CONST_ME_MAGIC_GREEN, target = false },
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
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
