-- LunarisOT (2026-10-05): Antirra Grayhound's echo (The Almanac of the Dark Orders, mission 5: her image by the lectern
-- that speaks and fades after five seconds, and her unseen voice behind a wing's seal; deploy/quests/
-- almanac-of-the-dark-orders.md 3.7, 3.8; lib/quests/almanac_hall.lua). Not a fight: it cannot be attacked, never
-- moves, gives nothing. TEMPORARY LOOK: the lich (99), Antirra's stand-in until her own sprite comes from the custom
-- boss sprites pipeline (D-QC27, D-AL30; the tracker's row "Custom boss sprites pipeline"), as the boss's.
local mType = Game.createMonsterType("Antirra's Echo")
local monster = {}

monster.name = "Antirra Grayhound"
monster.description = "Antirra Grayhound"
monster.experience = 0
monster.outfit = {
	lookType = 99, -- TEMPORARY stand-in (see above)
}

monster.health = 1
monster.maxHealth = 1
monster.race = "undead"
monster.corpse = 0
monster.speed = 0
monster.manaCost = 0

monster.changeTarget = {
	interval = 4000,
	chance = 0,
}

monster.flags = {
	summonable = false,
	attackable = false,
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
	healthHidden = true,
	isBlockable = false,
	canWalkOnEnergy = false,
	canWalkOnFire = false,
	canWalkOnPoison = false,
}

monster.light = {
	level = 3,
	color = 179,
}

monster.loot = {}
monster.attacks = {}

monster.defenses = {
	defense = 0,
	armor = 0,
}

monster.elements = {}
monster.immunities = {
	{ type = "paralyze", condition = true },
	{ type = "outfit", condition = true },
	{ type = "drunk", condition = true },
	{ type = "bleed", condition = true },
}

mType:register(monster)
