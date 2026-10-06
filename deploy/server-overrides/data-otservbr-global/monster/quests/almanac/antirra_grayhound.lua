-- LunarisOT (2026-10-05): Antirra Grayhound, the priestess of the Dark Orders in her binding circle (The Almanac of the
-- Dark Orders, the finale; deploy/quests/almanac-of-the-dark-orders.md 3.10, 8.6). A lever boss (BossLever,
-- scripts/quests/almanac/almanac_boss.lua) whose fight lives in lib/quests/almanac_fight.lua: four mirrors of moonlight
-- (15% less damage each, healing while three are lit), the bound pack at 80/60/40/20%, Moon's Mark from half health.
-- Bosstiary: an archfoe with her own race id 10001 (far above CipSoft's ids; the owner, 2026-10-05: boostable like every
-- archfoe; the Standard Client shows her Bosstiary and boosted-boss entries blank until her sprite ships). No Bestiary
-- entry. TEMPORARY LOOK: the lich (99), her stand-in until her own sprite comes from the custom boss sprites pipeline
-- (D-QC27, D-AL30; the tracker's row "Custom boss sprites pipeline"); her echo by the lectern wears the same.
-- Two monster types, one boss: "Antirra Grayhound" and, under the full moon (the server-save days 12-14, read when the
-- lever is pulled), "Antirra Grayhound Full Moon" (named Antirra Grayhound in game: 200,000 health, spells x1.25, the
-- same race, loot and experience). Both are made here, in this order, so the Bosstiary's race 10001 always names the
-- first (the engine keeps the first type that registers a race; script folders load in no fixed order on Linux).

local RACE_ID = 10001

local function antirra(typeName, health, spellFactor)
	local mType = Game.createMonsterType(typeName)
	local monster = {}

	local function dmg(value)
		return -math.floor(value * spellFactor + 0.5)
	end

	monster.name = "Antirra Grayhound"
	monster.description = "Antirra Grayhound"
	monster.experience = 75000
	monster.outfit = {
		lookType = 99, -- TEMPORARY stand-in (see above)
	}

	monster.bosstiary = {
		bossRaceId = RACE_ID,
		bossRace = RARITY_ARCHFOE,
	}

	monster.health = health
	monster.maxHealth = health
	monster.race = "undead"
	monster.corpse = 6028
	monster.speed = 120
	monster.manaCost = 0

	monster.events = {
		"AlmanacAntirraThink",
		"AlmanacAntirraHealthChange",
		"AlmanacAntirraDeath",
	}

	monster.changeTarget = {
		interval = 4000,
		chance = 15,
	}

	monster.strategiesTarget = {
		nearest = 70,
		health = 15,
		random = 15,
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

	monster.light = {
		level = 4,
		color = 179,
	}

	-- her idle lines (design 5.9: "now and then"); the fight's lines are said by almanac_fight.lua
	monster.voices = {
		interval = 8000,
		chance = 10,
		{ text = "Every night is a binding night.", yell = false },
		{ text = "Your will is tired. I can hear it.", yell = false },
		{ text = "Howl for me.", yell = false },
	}

	-- design 8.6 (one table per participant, scaled by the reward chest): about 5,450 NPC gold per table
	monster.loot = {
		{ id = 3035, chance = 100000, minCount = 10, maxCount = 40 }, -- platinum coin
		{ id = 7643, chance = 100000, minCount = 2, maxCount = 5 }, -- ultimate health potion
		{ id = 7642, chance = 60000, minCount = 2, maxCount = 5 }, -- great spirit potion
		{ id = 238, chance = 60000, minCount = 2, maxCount = 5 }, -- great mana potion
		{ id = 22083, chance = 30000, maxCount = 3 }, -- moonlight crystals
		{ id = 33943, chance = 35000, maxCount = 3 }, -- werehyaena nose
		{ id = 33944, chance = 25000, maxCount = 2 }, -- werehyaena talisman
		{ id = 678, chance = 25000, maxCount = 4 }, -- small enchanted amethyst
		{ id = 3027, chance = 20000, maxCount = 3 }, -- black pearl
		{ id = 3026, chance = 20000, maxCount = 3 }, -- white pearl
		{ id = 10303, chance = 25000, maxCount = 2 }, -- dark rosary
		{ id = 9058, chance = 15000 }, -- gold ingot
		{ id = 3036, chance = 4000 }, -- violet gem
		{ id = 3041, chance = 4000 }, -- blue gem
		{ id = 3324, chance = 2000 }, -- skull staff
		{ id = 22060, chance = 2000 }, -- werewolf amulet
		{ id = 22085, chance = 2000 }, -- fur armor
		{ id = 22086, chance = 1500 }, -- badger boots
		{ id = 22087, chance = 2000 }, -- wereboar loincloth
		{ id = 7424, chance = 2000 }, -- lunar staff
		{ id = 5741, chance = 1000 }, -- skull helmet
		{ id = 32619, chance = 800 }, -- pair of nightmare boots
		{ id = 34219, chance = 500 }, -- werehyaena trophy
		{ id = 22062, chance = 250 }, -- werewolf helmet (the signature)
	}

	monster.attacks = {
		{ name = "melee", interval = 2000, chance = 100, minDamage = 0, maxDamage = -350 },
		-- the ice beam: long and straight (stand diagonal)
		{ name = "combat", interval = 2000, chance = 18, type = COMBAT_ICEDAMAGE, minDamage = dmg(350), maxDamage = dmg(600), length = 7, spread = 0, effect = CONST_ME_ICEATTACK, target = false },
		-- death around herself (do not stand next to her)
		{ name = "combat", interval = 2000, chance = 15, type = COMBAT_DEATHDAMAGE, minDamage = dmg(250), maxDamage = dmg(400), radius = 3, effect = CONST_ME_MORTAREA, target = false },
		-- life drain on her target
		{ name = "combat", interval = 2000, chance = 15, type = COMBAT_LIFEDRAIN, minDamage = dmg(250), maxDamage = dmg(380), range = 7, shootEffect = CONST_ANI_DEATH, effect = CONST_ME_MAGIC_RED, target = true },
		-- paralyze on her target
		{ name = "speed", interval = 2000, chance = 10, speedChange = -600, range = 7, shootEffect = CONST_ANI_SMALLICE, effect = CONST_ME_MAGIC_RED, target = true, duration = 10000 },
	}

	monster.defenses = {
		defense = 40,
		armor = 60,
		mitigation = 2.00,
	}

	monster.elements = {
		{ type = COMBAT_PHYSICALDAMAGE, percent = 0 },
		{ type = COMBAT_ENERGYDAMAGE, percent = -10 },
		{ type = COMBAT_EARTHDAMAGE, percent = 30 },
		{ type = COMBAT_FIREDAMAGE, percent = 0 },
		{ type = COMBAT_LIFEDRAIN, percent = 100 },
		{ type = COMBAT_MANADRAIN, percent = 100 },
		{ type = COMBAT_DROWNDAMAGE, percent = 100 },
		{ type = COMBAT_ICEDAMAGE, percent = 20 },
		{ type = COMBAT_HOLYDAMAGE, percent = -20 },
		{ type = COMBAT_DEATHDAMAGE, percent = 40 },
	}

	monster.immunities = {
		{ type = "paralyze", condition = true },
		{ type = "outfit", condition = true },
		{ type = "invisible", condition = true },
		{ type = "drunk", condition = true },
		{ type = "bleed", condition = true },
	}

	mType:register(monster)
end

antirra("Antirra Grayhound", 170000, 1)
antirra("Antirra Grayhound Full Moon", 200000, 1.25)
