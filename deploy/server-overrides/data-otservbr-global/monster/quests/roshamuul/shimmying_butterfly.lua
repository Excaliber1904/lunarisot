-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): the Shimmying Butterfly, what a shiversleep hypnotised with Morax's
-- pendulum believes itself to be (Waters of Life, lib/quests/roshamuul_waters.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md). OTServBR had none. TibiaWiki "Shimmying Butterfly" (rev 907073): 20 health,
-- no experience, no loot, no attacks ("Follows its target around but does not harm them."), immune to earth, pushable,
-- does not push objects, walks around energy and fire and through poison, not illusionable; its two sounds. Its look:
-- TibiaWiki's sprite is the Dream Butterfly's, frame for frame (outfit 589, matched for the NPC on the client's own
-- sprites). Ours: the speed, armour and defence and the blood (a butterfly's).
local mType = Game.createMonsterType("Shimmying Butterfly")
local monster = {}

monster.description = "a shimmying butterfly"
monster.experience = 0
monster.outfit = {
	lookType = 589,
	lookHead = 0,
	lookBody = 0,
	lookLegs = 0,
	lookFeet = 0,
	lookAddons = 0,
	lookMount = 0,
}

-- killed, it brings the Dream Butterfly's curse at the next talk (Mend What's Broken, lib/quests/roshamuul_mend.lua)
monster.events = {
	"RoshamuulButterflyDeath",
}

monster.health = 20
monster.maxHealth = 20
monster.race = "venom"
monster.corpse = 20187
monster.speed = 160
monster.manaCost = 0

monster.changeTarget = {
	interval = 5000,
	chance = 20,
}

monster.strategiesTarget = {
	nearest = 100,
}

monster.flags = {
	summonable = false,
	attackable = true,
	hostile = true,
	convinceable = false,
	pushable = true,
	rewardBoss = false,
	illusionable = false,
	canPushItems = false,
	canPushCreatures = false,
	staticAttackChance = 90,
	targetDistance = 1,
	runHealth = 0,
	healthHidden = false,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = false,
	canWalkOnPoison = true,
}

monster.light = {
	level = 0,
	color = 0,
}

monster.voices = {
	interval = 5000,
	chance = 10,
	{ text = "Dance, endless dance, dance the endless.", yell = false },
	{ text = "Sweet dreams, sweet, dreams!", yell = false },
}

monster.loot = {}

monster.defenses = {
	defense = 5,
	armor = 10,
}

monster.elements = {
	{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
	{ type = COMBAT_ENERGYDAMAGE, percent = 0 },
	{ type = COMBAT_EARTHDAMAGE, percent = 100 },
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
