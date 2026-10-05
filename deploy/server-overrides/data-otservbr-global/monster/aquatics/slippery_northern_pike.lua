-- TibiaOT (P0-E2, 2026-10-05; LAUNCH-PLAN finding (26d)): the Slippery Northern Pike, which "rarely spawns when
-- Northern Pikes are killed" (Quirefang). OTServBR had no creature file for it. Numbers from TibiaWiki "Slippery
-- Northern Pike" (revision 1106101 of 2025-06-20): 100 health, 0 experience, no attacks, flees like a fish, pushable,
-- walks around energy and through fire and poison, sees invisible; physical and energy 105%, earth and fire 0%, the rest
-- 100%; "Blib!", "Blub!". Its look is the Northern Pike's (TibiaWiki's pictures are the same file). Not in the
-- Bestiary. "There's a chance a Northern Pike (item) will appear when its killed": no corpse, the pike laid by its death
-- event (creaturescripts/monster/northern_pike.lua). Speed, defence and armour are the Northern Pike's (ours).
local mType = Game.createMonsterType("Slippery Northern Pike")
local monster = {}

monster.description = "a slippery northern pike"
monster.experience = 0
monster.outfit = {
	lookType = 454,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

monster.events = {
	"SlipperyNorthernPikeDeath",
}

monster.health = 100
monster.maxHealth = 100
monster.race = "blood"
monster.corpse = 0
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
	convinceable = true,
	pushable = true,
	rewardBoss = false,
	illusionable = true,
	canPushItems = true,
	canPushCreatures = true,
	staticAttackChance = 95,
	targetDistance = 1,
	runHealth = 100,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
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
	{ text = "Blib!", yell = false },
	{ text = "Blub!", yell = false },
}

monster.loot = {}

monster.defenses = {
	defense = 5,
	armor = 9,
	mitigation = 0.10,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = -5 },
	{ type = COMBAT_ENERGYDAMAGE, percent = -5 },
	{ type = COMBAT_EARTHDAMAGE, percent = 100 },
	{ type = COMBAT_FIREDAMAGE, percent = 100 },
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
	{ type = "invisible", condition = true },
	{ type = "bleed", condition = false },
}

mType:register(monster)
