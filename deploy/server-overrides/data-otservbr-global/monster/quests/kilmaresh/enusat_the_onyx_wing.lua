-- LunarisOT (P0-F, quest lane 2, 2026-10-08): Enusat the Onyx Wing, the black manticore of the Kilmaresh Quest's
-- Aspiring Oracle (lib/quests/kilmaresh_oracle.lua; truth sheet deploy/quests/truth/kilmaresh-quest.md). OTServBR had
-- none. TibiaWiki "Enusat the Onyx Wing": 25,000 health, 21,500 experience, a physical attack of up to 650 from a
-- distance, paralysis immune, sees the invisible, walks through fire, energy and poison, not pushable, pushes objects;
-- a Bane of the Bosstiary (race 2106). The loot's chances: TibiaWiki's loot statistics (67 kills). Ours: the speed,
-- armour and defence (the Manticore's), the shot's look, the corpse (the Manticore's). His look: TibiaWiki's sprite
-- matched on the client's own sprites (tools/npc-audit outfitserver: the manticore, every frame exact).
local mType = Game.createMonsterType("Enusat the Onyx Wing")
local monster = {}

monster.description = "Enusat the Onyx Wing"
monster.experience = 21500
monster.outfit = {
	lookType = 1189,
	lookHead = 95,
	lookBody = 114,
	lookLegs = 94,
	lookFeet = 76,
	lookAddons = 0,
	lookMount = 0,
}

monster.events = {
	"EnusatTheOnyxWingDeath",
}

monster.health = 25000
monster.maxHealth = 25000
monster.race = "blood"
monster.corpse = 31390
monster.speed = 150
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 10,
}

monster.bosstiary = {
	bossRaceId = 2106,
	bossRace = RARITY_BANE,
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
	illusionable = false,
	canPushItems = true,
	canPushCreatures = true,
	staticAttackChance = 90,
	targetDistance = 4,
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

monster.loot = {
	{ name = "crystal coin", chance = 49250 },
	{ name = "dagger", chance = 25370 },
	{ name = "manticore ear", chance = 13430 },
	{ name = "terra boots", chance = 13430 },
	{ name = "terra rod", chance = 11940 },
	{ name = "violet gem", chance = 11940 },
	{ name = "guardian halberd", chance = 7460 },
	{ name = "manticore tail", chance = 7460 },
	{ name = "small diamond", chance = 7460 },
	{ name = "springsprout rod", chance = 7460 },
	{ name = "gold ingot", chance = 5970 },
	{ name = "sacred tree amulet", chance = 5970 },
	{ name = "small emerald", chance = 5970 },
	{ name = "fire sword", chance = 4480 },
	{ name = "knight armor", chance = 4480 },
	{ name = "onyx chip", chance = 4480 },
	{ name = "lightning headband", chance = 2990 },
	{ name = "wand of inferno", chance = 2990 },
	{ name = "lightning legs", chance = 1490 },
	{ id = 23533, chance = 1490 }, -- ring of red plasma
	{ name = "rusted armor", chance = 1490 },
	{ name = "terra hood", chance = 1490 },
	{ name = "titan axe", chance = 1490 },
}

monster.attacks = {
	-- (TibiaWiki: up to 650 physical, from a distance)
	{ name = "combat", interval = 2000, chance = 100, type = COMBAT_PHYSICALDAMAGE, minDamage = 0, maxDamage = -650, range = 7, shootEffect = CONST_ANI_LARGEROCK, target = true },
}

monster.defenses = {
	defense = 78,
	armor = 78,
	mitigation = 2.16,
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
