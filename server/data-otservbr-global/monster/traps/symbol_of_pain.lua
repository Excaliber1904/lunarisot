-- TibiaOT: Symbol of Pain, the immortal pillars in Morshabaal's Nexus of Pain (client 12.85.11485).
-- TibiaWiki: a trap that takes no damage from any element (0%), has infinite hit points and "reflects a large
-- amount of damage" - players are told never to hit them or use area attacks near them (TibiaQA: 500+ mages died
-- in one hit from the reflection). It looks like the crystal spike object (item 11427); the map has one on each
-- pillar spot, which scripts/raids/bosses/morshabaal.lua replaces with the creature on startup.
-- The damage it takes is cancelled and reflected by the "SymbolOfPainHealthChange" event in that script
-- (elements stay at 0% here: an element immunity would stop the hit, and the reflection, before the script runs).
local mType = Game.createMonsterType("Symbol of Pain")
local monster = {}

monster.description = "a symbol of pain"
monster.experience = 0
monster.outfit = {
	lookTypeEx = 10797,
}

monster.events = {
	"SymbolOfPainHealthChange",
}

monster.health = 1000000
monster.maxHealth = 1000000
monster.race = "undead"
monster.corpse = 0
monster.speed = 0
monster.manaCost = 0

monster.changeTarget = {
	interval = 5000,
	chance = 0,
}

monster.strategiesTarget = {
	nearest = 100,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = false,
	convinceable = false,
	pushable = false,
	rewardBoss = false,
	illusionable = false,
	canPushItems = false,
	canPushCreatures = false,
	staticAttackChance = 100,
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
	chance = 0,
}

monster.loot = {}

monster.attacks = {}

monster.defenses = {
	defense = 0,
	armor = 0,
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
	{ type = "outfit", condition = true },
	{ type = "invisible", condition = true },
	{ type = "drunk", condition = true },
	{ type = "bleed", condition = true },
	{ type = "fire", condition = true },
	{ type = "energy", condition = true },
	{ type = "earth", condition = true },
	{ type = "ice", condition = true },
	{ type = "holy", condition = true },
	{ type = "death", condition = true },
	{ type = "physical", condition = true },
}

mType:register(monster)
