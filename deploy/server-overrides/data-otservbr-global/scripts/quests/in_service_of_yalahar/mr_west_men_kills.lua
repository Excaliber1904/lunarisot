-- TibiaOT (P0-E2, 2026-10-05): In Service of Yalahar, mission 4: a smuggler, bandit, gang member or gladiator killed in
-- the Trade Quarter while the mission is open makes Mr. West greet the player as a murderer
-- (InServiceOfYalahar.onMrWestManKilled, lib/quests/in_service_of_yalahar.lua). Registered on the four creature types at
-- startup (MonsterType:registerEvent also reaches the ones already spawned).
local death = CreatureEvent("InServiceOfYalaharMrWestMenDeath")

function death.onDeath(creature, corpse, killer, mostDamageKiller, lastHitUnjustified, mostDamageUnjustified)
	local monster = creature:getMonster()
	if monster then
		InServiceOfYalahar.onMrWestManKilled(monster)
	end
	return true
end

death:register()

local startup = GlobalEvent("InServiceOfYalaharMrWestMenStartup")

function startup.onStartup()
	local types = Game.getMonsterTypes()
	for name in pairs(InServiceOfYalahar.MR_WEST.men) do
		local mType = types[name]
		if mType then
			mType:registerEvent("InServiceOfYalaharMrWestMenDeath")
		else
			logger.warn("[InServiceOfYalahar] creature '{}' for Mr. West's men does not exist", name)
		end
	end
	return true
end

startup:register()
