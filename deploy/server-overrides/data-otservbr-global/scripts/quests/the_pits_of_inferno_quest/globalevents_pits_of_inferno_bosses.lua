local spawns = {
	[1] = { position = Position(32876, 32270, 15), monster = "Massacre" },
	[2] = { position = Position(32837, 32309, 15), monster = "Dracola" },
	[3] = { position = Position(32907, 32215, 15), monster = "The Imperor" },
	[4] = { position = Position(32763, 32243, 15), monster = "Mr. Punish" },
	[5] = { position = Position(32802, 32333, 15), monster = "Countess Sorrow" },
	[6] = { position = Position(32845, 32332, 15), monster = "The Plasmother" },
	[7] = { position = Position(32785, 32290, 15), monster = "The Handmaiden" },
}

-- the boss this event spawned: no new one while it is alive (they used to pile up, one every 13 hours)
local spawnedId

local pitsOfInfernoBosses = GlobalEvent("PitsOfInfernoBosses")
function pitsOfInfernoBosses.onThink(interval, lastExecution)
	if spawnedId and Monster(spawnedId) then
		return true
	end
	local spawn = spawns[math.random(#spawns)]
	local monster = Game.createMonster(spawn.monster, spawn.position, true, true)

	if not monster then
		logger.error("[PitsOfInfernoBosses] - Failed to spawn {}", spawn.monster)
		return true
	end
	spawnedId = monster:getId()
	return true
end

pitsOfInfernoBosses:interval(46800000)
pitsOfInfernoBosses:register()
