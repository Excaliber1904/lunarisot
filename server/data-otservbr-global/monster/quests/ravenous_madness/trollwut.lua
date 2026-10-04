-- LunarisOT (2026-10): Ravenous Madness (Hector the Mentor's quest, 13.32; deploy/quests/ravenous-madness.md).
-- Trollwut, the troll behind the rabid wolves: TibiaWiki "Trollwut" (13.32.14520; hp, exp, melee, sounds, loot); look
-- type and race id: CipSoft's static data in the 15.11 client (its boss list). Speed, armor and defense are blank on
-- TibiaWiki: the troll's (D-RM6); elements all neutral ("100%?"). Bosstiary Bane; loot in his corpse (no reward chest).
-- His death credits the quest only inside his room or den (RavenousMadness.onDeath, D-RM5).
local mType = Game.createMonsterType("Trollwut")
local monster = {}

monster.description = "Trollwut"
monster.experience = 250
monster.outfit = {
	lookType = 15,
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

monster.bosstiary = {
	bossRaceId = 2419,
	bossRace = RARITY_BANE,
}

monster.health = 280
monster.maxHealth = 280
monster.race = "blood"
monster.corpse = 5960
monster.speed = 63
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
	{ text = "Hrrrrngh, humans!!!", yell = true },
	{ text = "FOOD FOR MY WOLVES!!!", yell = true },
	{ text = "SICK'EM!!!", yell = true },
}

monster.loot = {
	{ id = 9689, chance = 100000 }, -- bunch of troll hair
	{ id = 3035, chance = 100000 }, -- platinum coin
	{ id = 3003, chance = 7460 }, -- rope
	{ id = 3336, chance = 7460 }, -- studded club
}

monster.attacks = {
	{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -55 },
}

monster.defenses = {
	defense = 10,
	armor = 6,
	mitigation = 0.20,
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
	{ type = "paralyze", condition = false },
	{ type = "outfit", condition = false },
	{ type = "invisible", condition = false },
	{ type = "bleed", condition = false },
}

mType:register(monster)
