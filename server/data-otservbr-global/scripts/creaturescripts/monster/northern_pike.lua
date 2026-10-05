-- TibiaOT (P0-E2, 2026-10-05; LAUNCH-PLAN finding (26d)): the Slippery Northern Pike "rarely spawns when Northern
-- Pikes are killed", and when one is killed "there's a chance a Northern Pike (item) will appear" (TibiaWiki "Slippery
-- Northern Pike", revision 1106101). OTServBR's event was on no creature, came half the time and called a creature that
-- had no file. The chances are ours: no source gives the spawn's; the pike's from TibiaWiki's loot statistics (3 in 30
-- kills). Registered on the Northern Pike at startup; the Slippery one names its own event in its file.
local SLIPPERY_CHANCE = 5 -- percent of Northern Pike deaths
local PIKE_CHANCE = 10 -- percent of Slippery Northern Pike deaths
local PIKE_ITEM = 3580

local northernPike = CreatureEvent("NorthernPike")

function northernPike.onDeath(creature, corpse, killer, mostDamage, unjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if not monster or monster:getMaster() then
		return true
	end
	if math.random(100) <= SLIPPERY_CHANCE then
		Game.createMonster("Slippery Northern Pike", monster:getPosition(), true, true)
	end
	return true
end

northernPike:register()

local slipperyPike = CreatureEvent("SlipperyNorthernPikeDeath")

function slipperyPike.onDeath(creature, corpse, killer, mostDamage, unjustified, mostDamageUnjustified)
	if math.random(100) <= PIKE_CHANCE then
		Game.createItem(PIKE_ITEM, 1, creature:getPosition())
	end
	return true
end

slipperyPike:register()

local startup = GlobalEvent("NorthernPikeStartup")

function startup.onStartup()
	local mType = Game.getMonsterTypes()["northern pike"]
	if mType then
		mType:registerEvent("NorthernPike")
	else
		logger.warn("[NorthernPike] creature 'Northern Pike' does not exist")
	end
	return true
end

startup:register()
