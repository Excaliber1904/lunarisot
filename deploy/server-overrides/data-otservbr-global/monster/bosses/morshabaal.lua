-- TibiaOT: Morshabaal and its two stronger stages, Enraged Morshabaal and Furious Morshabaal
-- (Morshabaal's Revenge world raid, Nexus of Pain below Edron, added in client 12.85.11485).
--
-- Canary only had the first stage, with abilities that are not in Tibia. Rewritten from TibiaWiki
-- (tibia.fandom.com, tibiawiki.com.br) and TibiaQA. Values the wikis do not publish are marked "not published".
-- * All three stages use looktype 1468: the three TibiaWiki images are identical files, and the 15.11 client
--   has no other Morshabaal outfit.
-- * They are separate creatures in Tibia (race ids 2118, 2119, 2120). The fight script turns the same monster
--   into the next one with Monster:setType(), which also re-sends it to the players' clients so the name above
--   it changes; the monster keeps its health, experience/loot participation and fight state.
-- * Bosstiary: Tibia's bosstiary only has Morshabaal (the 15.11 client knows race 2118, not 2119/2120), so all
--   three forms count as Morshabaal there (bossRaceId 2118). A kill in any form gives the bosstiary kill.
--   Canary keeps the first name registered for a bosstiary race, so the bosstiary still shows "Morshabaal".
-- * The fight mechanics are scripted in scripts/raids/bosses/morshabaal.lua (stage counter, damage taken,
--   reflection, lifesteal, blocker counter, heals, arena rules) and the ice chain in
--   scripts/spells/monster/morshabaal_ice_chain.lua.

local BOSSTIARY = { bossRaceId = 2118, bossRace = RARITY_NEMESIS }

local STAGES = {
	{
		name = "Morshabaal",
		voices = { "Revenge for my little brother!", "You are starting to annoy me!", "I will restore our family honor!", "You all will suffer!" },
		-- Morshabaal: 95% fire and energy damage, the rest 100%
		elements = { [COMBAT_FIREDAMAGE] = 5, [COMBAT_ENERGYDAMAGE] = 5 },
	},
	{
		name = "Enraged Morshabaal",
		voices = { "Revenge for my little brother!", "You are starting to annoy me!", "I will restore our family honor!" },
		elements = "half", -- 50% from every element
	},
	{
		name = "Furious Morshabaal",
		voices = { "Revenge for my little brother!", "You are starting to annoy me!", "I will restore our family honor!" },
		elements = "half",
	},
}

local ELEMENTS = {
	COMBAT_PHYSICALDAMAGE,
	COMBAT_ENERGYDAMAGE,
	COMBAT_EARTHDAMAGE,
	COMBAT_FIREDAMAGE,
	COMBAT_LIFEDRAIN,
	COMBAT_MANADRAIN,
	COMBAT_DROWNDAMAGE,
	COMBAT_ICEDAMAGE,
	COMBAT_HOLYDAMAGE,
	COMBAT_DEATHDAMAGE,
}

-- Reward chest loot. Items from TibiaWiki's loot list; amounts observed on tibiawiki.com.br.
local LOOT = {
	{ id = 3043, chance = 60000, maxCount = 131 }, -- crystal coin (0-131)
	{ id = 3035, chance = 100000 }, -- platinum coin (1)
	{ id = 23373, chance = 40000, maxCount = 35 }, -- ultimate mana potion (0-35)
	{ id = 7643, chance = 30000, maxCount = 49 }, -- ultimate health potion (0-49)
	{ id = 23374, chance = 30000, maxCount = 67 }, -- ultimate spirit potion (0-67)
	{ id = 37810, chance = 100000 }, -- Morshabaal's extract
	{ id = 33780, chance = 100000, maxCount = 2 }, -- watermelon tourmaline (pear) (1-2)
	{ id = 33779, chance = 100000, maxCount = 3 }, -- watermelon tourmaline (slice) (0-3)
	{ id = 33778, chance = 20000 }, -- raw watermelon tourmaline
	{ id = 32625, chance = 40000 }, -- amber with a dragonfly
	{ id = 30054, chance = 20000 }, -- unicorn figurine
	{ id = 31323, chance = 20000 }, -- sea horse figurine
	{ id = 37611, chance = 10000 }, -- Morshabaal's mask
	{ id = 30060, chance = 10000 }, -- giant emerald
	{ id = 14112, chance = 10000 }, -- bar of gold
	{ id = 37613, chance = 6666 }, -- Morshabaal's brain
	{ id = 37608, chance = 6666 }, -- green demon armor
	{ id = 37609, chance = 6666 }, -- green demon helmet
	{ id = 37607, chance = 6666 }, -- green demon legs
	{ id = 37610, chance = 6666 }, -- green demon slippers
	{ id = 30053, chance = 6666 }, -- dragon figurine
	{ id = 3309, chance = 6666 }, -- thunder hammer
}

-- TibiaWiki abilities. Damage the wiki does not publish is marked; those are balanced against the published ones.
local ATTACKS = {
	-- Melee (1000-2500)
	{ name = "melee", interval = 2000, chance = 100, minDamage = -1000, maxDamage = -2500 },
	-- Great Energy Beam, energy, 5500+ (8-square beam, grey chain effect)
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_ENERGYDAMAGE, minDamage = -3000, maxDamage = -5800, length = 8, spread = 0, effect = CONST_ME_WHITE_ENERGY_SPARK, target = false },
	-- Musical Beam (8-square beam, red notes); damage not published - makes players drunk
	{ name = "drunk", interval = 2000, chance = 10, length = 8, spread = 0, effect = CONST_ME_SOUND_RED, target = false, duration = 6000 },
	-- Death Bomb, death, 2000+ (radius 2 around itself)
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_DEATHDAMAGE, minDamage = -1500, maxDamage = -2500, radius = 2, effect = CONST_ME_MORTAREA, target = false },
	-- Fire Explosion, fire (radius 6 around itself); damage not published
	{ name = "combat", interval = 2000, chance = 12, type = COMBAT_FIREDAMAGE, minDamage = -600, maxDamage = -1200, radius = 6, effect = CONST_ME_FIREAREA, target = false },
	-- Fire Ball, fire, 1500+ (radius 3 on the target, large death missile, purple teleport effect)
	{ name = "combat", interval = 2000, chance = 15, type = COMBAT_FIREDAMAGE, minDamage = -1000, maxDamage = -1600, range = 7, radius = 3, shootEffect = CONST_ANI_SUDDENDEATH, effect = CONST_ME_PURPLETELEPORT, target = true },
	-- Ice Chain: jumps between players standing next to each other and grows with each (about 1,000 to 30,000+)
	{ name = "morshabaal ice chain", interval = 2000, chance = 12, target = true, range = 7 },
	-- Fear ("Morshabaal uses Fear quite often"; blockers and shooters use flower bowls against it)
	{ name = "fear", interval = 2000, chance = 8, radius = 7, effect = CONST_ME_SOUND_PURPLE, target = false, duration = 3000 },
}

local function copyList(list)
	local copy = {}
	for i, entry in ipairs(list) do
		copy[i] = {}
		for k, v in pairs(entry) do
			copy[i][k] = v
		end
	end
	return copy
end

for _, stage in ipairs(STAGES) do
	local mType = Game.createMonsterType(stage.name)
	local monster = {}

	monster.description = stage.name
	monster.experience = 3000000 -- not published (TibiaWiki: "?")
	monster.outfit = {
		lookType = 1468,
		lookHead = 0,
		lookBody = 0,
		lookLegs = 0,
		lookFeet = 0,
		lookAddons = 0,
		lookMount = 0,
	}

	monster.events = {
		"MorshabaalThink",
		"MorshabaalHealthChange",
		"MorshabaalDeath",
	}

	monster.health = 1000000
	monster.maxHealth = 1000000
	monster.race = "blood"
	monster.corpse = 37704
	monster.speed = 530 -- not published
	monster.manaCost = 0

	monster.changeTarget = {
		interval = 2000,
		chance = 10,
	}

	monster.bosstiary = BOSSTIARY -- Morshabaal is registered first, so its name stays the bosstiary entry

	monster.strategiesTarget = {
		nearest = 70,
		health = 10,
		damage = 10,
		random = 10,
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
		staticAttackChance = 70,
		targetDistance = 1,
		runHealth = 40000, -- retreats at 1 to 39999 health (0% - 4%, deep red)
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
	for _, text in ipairs(stage.voices) do
		table.insert(monster.voices, { text = text, yell = false })
	end

	monster.summons = {}
	monster.loot = copyList(LOOT)
	monster.attacks = copyList(ATTACKS)

	-- Heals only through lifesteal and its full heal when left alone (scripted); armor/defense not published.
	monster.defenses = {
		defense = 160,
		armor = 160,
	}

	monster.elements = {}
	for _, element in ipairs(ELEMENTS) do
		local percent = 0
		if stage.elements == "half" then
			percent = 50
		elseif stage.elements[element] then
			percent = stage.elements[element]
		end
		table.insert(monster.elements, { type = element, percent = percent })
	end

	monster.immunities = {
		{ type = "paralyze", condition = true },
		{ type = "outfit", condition = false },
		{ type = "invisible", condition = true },
		{ type = "drunk", condition = true },
		{ type = "bleed", condition = false },
	}

	mType:register(monster)
end
