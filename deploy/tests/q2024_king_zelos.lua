-- Q2-024: the King Zelos lever sends the team to the knight rooms (zone covers them), creates King Zelos with the
-- ritual start time and the four lich knights; when the last knight dies, Zelos stores the seconds they took.
local function leverFor()
	local captured, object
	local original = BossLever
	BossLever = function(config)
		captured = config
		object = setmetatable({}, { __index = function() return function() end end })
		return object
	end
	pcall(dofile, DATA_DIRECTORY .. "/scripts/quests/grave_danger_quest/actions_king_zelos.lua")
	BossLever = original
	return captured, object
end

local knightNames = { "Rewar The Bloody", "The Red Knight", "Magnor Mournbringer", "Nargol the Impaler" }

return function(t)
	local config, lever = leverFor()
	t.check(config.playerPositions[1].teleport == Position(33436, 31572, 13), "players go to 33436,31572,13")
	t.check(config.specPos.from == Position(33414, 31520, 13) and config.specPos.to == Position(33474, 31574, 13), "the zone covers the knight rooms")
	t.check(type(lever.createBoss) == "function" and lever.createBoss(), "createBoss ran")
	local zelos = Creature("King Zelos")
	t.check(zelos and math.abs(zelos:getStorageValue(1) - os.time()) <= 2, "King Zelos holds the ritual start time")
	local all = true
	for _, name in ipairs(knightNames) do
		all = all and Creature(name) ~= nil
	end
	t.check(all, "the four knights are there")
	-- the last knight dies: remove them all, then run the death event for the last one
	-- (combat areas can only be built at startup: stub them while the file is loaded again)
	local originalArea, originalCombat, originalTile = createCombatArea, Combat, onTargetTile
	createCombatArea = function() return {} end
	Combat = function() return setmetatable({}, { __index = function() return function() end end }) end
	local zelosInit = t.capture("data-otservbr-global/scripts/quests/grave_danger_quest/creaturescripts_king_zelos.lua")
	createCombatArea, Combat, onTargetTile = originalArea, originalCombat, originalTile
	local event
	for _, e in ipairs(zelosInit) do
		if e.args and e.args[1] == "zelos_init" then
			event = e
		end
	end
	for _, name in ipairs(knightNames) do
		local knight = Creature(name)
		if knight then
			knight:remove()
		end
	end
	if t.check(event ~= nil, "zelos_init found") and zelos then
		local fake = { getMonster = function(self) return self end, getMaster = function() return nil end, getId = function() return 1 end }
		event.onDeath(fake)
		local stored = zelos:getStorageValue(1)
		t.check(stored >= 0 and stored < 10, "after the last knight: the seconds they took (" .. stored .. ")")
	end
	if zelos then
		zelos:remove()
	end
	t.done()
end
