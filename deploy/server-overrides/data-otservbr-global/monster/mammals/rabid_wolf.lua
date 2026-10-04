-- LunarisOT (2026-10): Ravenous Madness (Hector the Mentor's quest, 13.32; deploy/quests/ravenous-madness.md).
-- Stats: TibiaWiki "Rabid Wolf" (13.32.14520); look type and race id: CipSoft's static data in the 15.11 client; loot
-- chances: TibiaWiki's loot statistics (14.00, 2,189 kills). "Behaves like a normal Wolf" (TibiaWiki): the wolf's runHealth.
local mType = Game.createMonsterType("Rabid Wolf")
local monster = {}

monster.description = "a rabid wolf"
monster.experience = 90
monster.outfit = {
	lookType = 27,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.events = {
	"RavenousMadnessDeath",
}

monster.raceId = 2417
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

monster.health = 75
monster.maxHealth = 75
monster.race = "blood"
monster.corpse = 5968
monster.speed = 90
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
	{ text = "*Grrrowl*", yell = false },
	{ text = "*Yaaaaaoooooh!*", yell = false },
	{ text = "*Grrrrrr*", yell = false },
}

monster.loot = {
	{ id = 3031, chance = 52080, maxCount = 18 }, -- gold coin
	{ id = 3447, chance = 51390, maxCount = 9 }, -- arrow
	{ id = 3577, chance = 24940 }, -- meat
	{ id = 7876, chance = 10640 }, -- small health potion
	{ id = 5897, chance = 8770 }, -- wolf paw
	{ id = 268, chance = 4930 }, -- mana potion
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -30 },
}

monster.defenses = {
	defense = 5,
	armor = 1,
	mitigation = 0.08,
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
