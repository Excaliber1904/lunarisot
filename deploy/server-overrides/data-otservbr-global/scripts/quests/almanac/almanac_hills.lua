-- LunarisOT (2026-10-05): the Darashia Wyrm Hills by day and by night (The Almanac of the Dark Orders, mission 4;
-- data-otservbr-global/lib/quests/almanac.lua, Almanac.hillTick; the design 10.7). Real Tibia since 12.40: one
-- werehyaena and one werehyaena shaman on top of each hill at night, instead of the wyrms. The four hilltop wyrms left
-- world/otservbr-monster.xml; this spawner keeps the four squares (no monster type changes: wyrms elsewhere stay).

local spawner = GlobalEvent("AlmanacWyrmHills")

function spawner.onThink(interval, lastExecution)
	if not Almanac.hillPaused then
		Almanac.hillTick()
	end
	return true
end

spawner:interval(10000)
spawner:register()

local startup = GlobalEvent("AlmanacWyrmHillsStartup")

function startup.onStartup()
	Almanac.hillTick()
	return true
end

startup:register()

-- a shaman of the spawner died: the torn piece of its hill for the players on mission 4
local shamanDeath = CreatureEvent("AlmanacHillShamanDeath")

function shamanDeath.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if monster then
		Almanac.onHillShamanDeath(monster)
	end
	return true
end

shamanDeath:register()
