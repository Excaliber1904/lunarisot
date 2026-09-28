local spawns = {
	[1] = { position = Position(33339, 31914, 9), monster = "Mad Mage" },
	[2] = { position = Position(33358, 31914, 9), monster = "Mad Mage" },
	[3] = { position = Position(33348, 31899, 9), monster = "Mad Mage" },
	[4] = { position = Position(33369, 31873, 9), monster = "Mad Mage" },
	[5] = { position = Position(33360, 31852, 9), monster = "Mad Mage" },
	[6] = { position = Position(33328, 31860, 9), monster = "Mad Mage" },
	[7] = { position = Position(33335, 31873, 9), monster = "Mad Mage" },
}

-- the Mad Mage this event spawned: no new one while it is alive (they used to pile up, one every 4 hours)
local spawnedId

local mad = GlobalEvent("MadMage")
function mad.onThink(interval, lastExecution)
	if spawnedId and Monster(spawnedId) then
		return true
	end
	local spawn = spawns[math.random(#spawns)]
	local monster = Game.createMonster(spawn.monster, spawn.position, true, true)
	if not monster then
		logger.error("[mad.onThink] - Failed to spawn {}", spawn.monster)
		return true
	end

	monster:setReward(true)
	spawnedId = monster:getId()
	return true
end

mad:interval(14400000)
mad:register()
