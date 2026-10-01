local mType = Game.createMonsterType("Mazzinor")
local monster = {}

monster.description = "Mazzinor"
monster.experience = 100000
monster.outfit = {
	lookType = 1062,
	lookHead = 85,
	lookBody = 7,
	lookLegs = 3,
	lookFeet = 15,
	lookAddons = 2,
	lookMount = 0,
}

-- ("mazzinorHealth" turned every hit into an attacker-less health loss: no damage credit, so no experience,
-- bosstiary kill or reward share for damage dealers; the Supercharged phase it may have been meant for does not exist)
monster.events = {
	"mazzinorDeath",
}

monster.bosstiary = {
	bossRaceId = 1605,
	bossRace = RARITY_ARCHFOE,
}

monster.health = 300000
monster.maxHealth = 300000
monster.race = "blood"
monster.corpse = 22495
monster.speed = 115
monster.manaCost = 0

monster.changeTarget = {
	interval = 2000,
	chance = 4,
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
	staticAttackChance = 98,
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
}

-- TibiaOT loot audit 2026-10-01: items and amounts as on TibiaWiki (tools/loot-audit)
monster.loot = {
	{ name = "platinum coin", chance = 90000, maxCount = 39 },
	{ name = "crystal coin", chance = 70000, minCount = 10, maxCount = 10 },
	{ name = "ultimate mana potion", chance = 70000, minCount = 12, maxCount = 12 },
	{ name = "ultimate spirit potion", chance = 70000, minCount = 8, maxCount = 8 },
	{ name = "supreme health potion", chance = 70000, maxCount = 4 },
	{ name = "berserk potion", chance = 70000, maxCount = 2 },
	{ name = "mastermind potion", chance = 70000, maxCount = 3 },
	{ name = "onyx chip", chance = 70000, maxCount = 12 },
	{ name = "small emerald", chance = 70000, maxCount = 12 },
	{ name = "demon horn", chance = 70000 },
	{ name = "lightning boots", chance = 70000 },
	{ id = 3039, chance = 70000 }, -- red gem
	{ name = "violet gem", chance = 70000 },
	{ name = "stone skin amulet", chance = 70000 },
	{ name = "wand of starstorm", chance = 70000 },
	{ name = "gold token", chance = 30000, maxCount = 4 },
	{ name = "assassin dagger", chance = 30000 },
	{ name = "crystalline armor", chance = 30000 },
	{ name = "dreaded cleaver", chance = 30000 },
	{ name = "frozen lightning", chance = 30000 },
	{ name = "sinister book", chance = 1000 },
	{ name = "wand of dimensions", chance = 10 },
	{ id = 6499, chance = 22581 }, -- demonic essence
	{ id = 8902, chance = 32258 }, -- slightly rusted shield
	{ id = 7443, chance = 41935 }, -- bullseye potion
	{ id = 22516, chance = 77419, minCount = 6, maxCount = 6 }, -- silver token
	{ id = 281, chance = 9677 }, -- giant shimmering pearl
	{ id = 3028, chance = 6452, minCount = 12, maxCount = 12 }, -- small diamond
	{ id = 3030, chance = 29032, minCount = 12, maxCount = 12 }, -- small ruby
	{ id = 3037, chance = 22581 }, -- yellow gem
	{ id = 27933, chance = 1000 }, -- ominous book
	{ id = 28793, chance = 1000 }, -- epaulette
	{ id = 27934, chance = 1000 }, -- knowledgeable book
	{ id = 3038, chance = 16129 }, -- green gem
	{ id = 28830, chance = 1000 }, -- energized demonbone
	{ id = 5904, chance = 29032 }, -- magic sulphur
	{ id = 825, chance = 6452 }, -- lightning robe
	{ id = 9057, chance = 32258, maxCount = 23 }, -- small topaz
	{ id = 3019, chance = 6452 }, -- demonbone amulet
	{ id = 30060, chance = 19355 }, -- giant emerald
	{ id = 8908, chance = 22581 }, -- slightly rusted helmet
	{ id = 16117, chance = 12903 }, -- muck rod
	{ id = 3033, chance = 12903, maxCount = 22 }, -- small amethyst
	{ id = 3041, chance = 22581 }, -- blue gem
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, skill = 90, attack = 80 },
	{ name = "divine missile", interval = 2000, chance = 10, minDamage = -135, maxDamage = -700, target = true },
	{ name = "berserk", interval = 2000, chance = 20, minDamage = -90, maxDamage = -500, range = 7, target = true },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_LIFEDRAIN, minDamage = -135, maxDamage = -280, range = 7, radius = 5, effect = CONST_ME_MAGIC_BLUE, target = true },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_ENERGYDAMAGE, minDamage = -210, maxDamage = -600, length = 8, spread = 0, effect = CONST_ME_ENERGYAREA, target = false },
	{ name = "combat", interval = 2000, chance = 10, type = COMBAT_HOLYDAMAGE, minDamage = -210, maxDamage = -700, length = 8, spread = 0, effect = CONST_ME_HOLYAREA, target = false },
}

monster.defenses = {
	defense = 40,
	armor = 40,
	--	mitigation = ???,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 5 },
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
