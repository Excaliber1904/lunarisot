-- LunarisOT (2026-10): Ravenous Madness (Hector the Mentor's quest, 13.32; deploy/quests/ravenous-madness.md).
-- Stats: TibiaWiki "Ragged Rabid Wolf" (13.32.14520); look type and race id: CipSoft's static data in the 15.11 client;
-- loot chances: TibiaWiki's loot statistics (14.00, 821 kills; gold up to 25 by the statistics, the infobox says 1-19).
-- The corpse: the 15.11 client's unused black wolf corpse 44187 (items.xml, D-RM16). "Behaves like a normal Wolf".
local mType = Game.createMonsterType("Ragged Rabid Wolf")
local monster = {}

monster.description = "a ragged rabid wolf"
monster.experience = 126
monster.outfit = {
	lookType = 1684,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.raceId = 2418
monster.Bestiary = {
	class = "Mammal",
	race = BESTY_RACE_MAMMAL,
	toKill = 500,
	FirstUnlock = 25,
	SecondUnlock = 250,
	CharmsPoints = 15,
	Stars = 2,
	Occurrence = 1,
	Locations = "Thais Wolf Den, east of Hector the Mentor's camp south-east of Thais.",
}

monster.health = 120
monster.maxHealth = 120
monster.race = "blood"
monster.corpse = 44187
monster.speed = 105
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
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
	illusionable = true,
	canPushItems = true,
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 8,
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
	{ text = "*RRRROAAARRR!!!*", yell = false },
	{ text = "*GRRRRR!!*", yell = false },
	{ text = "*AOOOOOUUUH!*", yell = false },
}

monster.loot = {
	{ id = 3447, chance = 75640, maxCount = 9 }, -- arrow
	{ id = 3582, chance = 59440 }, -- ham
	{ id = 3031, chance = 59320, maxCount = 25 }, -- gold coin
	{ id = 3577, chance = 40190 }, -- meat
	{ id = 7876, chance = 18510 }, -- small health potion
	{ id = 266, chance = 10840 }, -- health potion
	{ id = 268, chance = 10110 }, -- mana potion
	{ id = 3012, chance = 8770 }, -- wolf tooth chain
	{ id = 5897, chance = 7670 }, -- wolf paw
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -50 },
}

monster.defenses = {
	defense = 5,
	armor = 3,
	mitigation = 0.12,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 0 },
	{ type = COMBAT_FIREDAMAGE, percent = -10 },
	{ type = COMBAT_LIFEDRAIN, percent = 0 },
	{ type = COMBAT_MANADRAIN, percent = 0 },
	{ type = COMBAT_DROWNDAMAGE, percent = 0 },
	{ type = COMBAT_ICEDAMAGE, percent = -10 },
	{ type = COMBAT_HOLYDAMAGE, percent = 0 },
	{ type = COMBAT_DEATHDAMAGE, percent = 0 },
}

monster.immunities = {
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)
