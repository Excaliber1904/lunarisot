local mType = Game.createMonsterType("Realityquake")
local monster = {}

monster.description = "Realityquake"
monster.experience = 20000
monster.outfit = {
	lookTypeEx = 1949,
}

monster.bosstiary = {
	bossRaceId = 1218,
	bossRace = RARITY_ARCHFOE,
}

monster.health = 110000
monster.maxHealth = 110000
monster.race = "venom"
monster.corpse = 23567
monster.speed = 200
monster.manaCost = 0

monster.changeTarget = {
	interval = 3000,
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
	{ id = 238, chance = 8000, maxCount = 15 }, -- great mana potion
	{ id = 7642, chance = 8000, maxCount = 17 }, -- great spirit potion
	{ id = 7643, chance = 8000, maxCount = 17 }, -- ultimate health potion
	{ id = 23535, chance = 8000, maxCount = 9 }, -- energy bar
	{ id = 16119, chance = 8000, maxCount = 5 }, -- blue crystal shard
	{ id = 16121, chance = 8000, maxCount = 5 }, -- green crystal shard
	{ id = 3032, chance = 8000, maxCount = 14 }, -- small emerald
	{ id = 3030, chance = 8000, maxCount = 19 }, -- small ruby
	{ id = 16120, chance = 8000, maxCount = 5 }, -- violet crystal shard
	{ id = 23507, chance = 8000 }, -- crystallized anger
	{ id = 23508, chance = 8000 }, -- energy vein
	{ id = 3039, chance = 8000 }, -- red gem
	{ id = 22721, chance = 100000, maxCount = 7 }, -- gold token
	{ id = 23509, chance = 100000 }, -- mysterious remains
	{ id = 281, chance = 4000 }, -- giant shimmering pearl (green)
	{ id = 282, chance = 4000 }, -- giant shimmering pearl (brown)
	{ id = 3073, chance = 8000 }, -- wand of cosmic energy
	{ id = 23531, chance = 6000 }, -- ring of green plasma
	{ id = 23533, chance = 6000 }, -- ring of red plasma
	{ id = 3036, chance = 8333 }, -- violet gem
	{ id = 3035, chance = 100000, minCount = 25, maxCount = 25 }, -- platinum coin
	{ id = 23543, chance = 13333 }, -- collar of green plasma
	{ id = 7418, chance = 1667 }, -- nightmare blade
	{ id = 23474, chance = 3333 }, -- tiara of power
	{ id = 23477, chance = 25000 }, -- void boots (LunarisOT: the plain form, not the worn 23476; finding (194))
	{ id = 3029, chance = 21667, maxCount = 17 }, -- small sapphire
	{ id = 825, chance = 5000 }, -- lightning robe
	{ id = 3037, chance = 23333 }, -- yellow gem
	{ id = 23544, chance = 5000 }, -- collar of red plasma
	{ id = 9057, chance = 16667, maxCount = 16 }, -- small topaz
	{ id = 3333, chance = 8333 }, -- crystal mace
	{ id = 3033, chance = 31667, maxCount = 19 }, -- small amethyst
	{ id = 7388, chance = 1667 }, -- vile axe
	{ id = 23542, chance = 6667 }, -- collar of blue plasma (LunarisOT: the plain form, not the worn 23526; finding (194))
	{ id = 3041, chance = 16667 }, -- blue gem
	{ id = 3038, chance = 15000 }, -- green gem
	{ id = 828, chance = 6667 }, -- lightning headband
	{ id = 23529, chance = 10000 }, -- ring of blue plasma
	{ id = 8050, chance = 3333 }, -- crystalline armor
	{ id = 3364, chance = 3333 }, -- golden legs
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = -400, maxDamage = -1000 },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_ENERGYDAMAGE, minDamage = -350, maxDamage = -800, length = 10, spread = 0, effect = CONST_ME_ENERGYAREA, target = false },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_PHYSICALDAMAGE, minDamage = -350, maxDamage = -800, length = 10, spread = 0, effect = CONST_ME_BLOCKHIT, target = false },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_PHYSICALDAMAGE, minDamage = -240, maxDamage = -600, radius = 5, effect = CONST_ME_POFF, target = true },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_HOLYDAMAGE, minDamage = -240, maxDamage = -600, radius = 5, shootEffect = CONST_ANI_HOLY, effect = CONST_ME_HOLYDAMAGE, target = true },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_EARTHDAMAGE, minDamage = -200, maxDamage = -450, length = 4, spread = 2, effect = CONST_ME_MAGIC_RED, target = false },
	{ name = "combat", interval = 2000, chance = 25, type = COMBAT_DEATHDAMAGE, minDamage = -240, maxDamage = -600, radius = 5, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_SMALLCLOUDS, target = true },
	{ name = "anomaly break", interval = 2000, chance = 40, target = false },
}

monster.defenses = {
	defense = 100,
	armor = 100,
	--	mitigation = ???,
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_HEALING, radius = 8, effect = CONST_ME_POFF, target = false },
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
