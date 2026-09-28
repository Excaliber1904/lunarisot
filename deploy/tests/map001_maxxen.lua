-- MAP-001 / Q2-002: Professor Maxxen's 8 machines (aid 24867) power his teleport, and his reward chest
-- (uid 9299) gives the reward, the Fast Way codes and storage 24850 (Rift Runner scroll).
local DIR = "data-otservbr-global/scripts/quests/hero_of_rathleton/"
local HR = GlobalStorage.HeroRathleton
local MACHINES = {
	Position(33607, 32031, 15), Position(33610, 32094, 15), Position(33619, 32055, 15), Position(33629, 32043, 15),
	Position(33642, 32082, 15), Position(33650, 32068, 15), Position(33670, 32033, 15), Position(33673, 32095, 15),
}
local REWARD = { [21203] = 5, [3035] = 4, [21897] = 1, [9058] = 1, [836] = 1 }

local function registered(object, method, id)
	for _, call in ipairs(object.calls) do
		if call[1] == method and call[2] == id then
			return true
		end
	end
	return false
end

return function(t)
	local machine = t.capture(DIR .. "actions_machines_professor_maxxen.lua")[1]
	local teleport = t.capture(DIR .. "movements_professor_maxxen.lua")[1]
	local chest = t.capture(DIR .. "actions_reward.lua")[1]
	t.check(registered(machine, "aid", 24867), "machine script registered on aid 24867")
	t.check(registered(chest, "uid", 9299), "reward script registered on uid 9299")

	local savedMachines, savedRunning = Game.getStorageValue(HR.ThirdMachines), Game.getStorageValue(HR.MaxxenRunning)
	Game.setStorageValue(HR.ThirdMachines, 0)
	Game.setStorageValue(HR.MaxxenRunning, 0)
	local reverts = {}
	local realAddEvent = addEvent
	addEvent = function(fn, delay, ...)
		local args = { ... }
		reverts[#reverts + 1] = function()
			fn(unpack(args))
		end
		return 0
	end
	local found = 0
	local ok, err = pcall(function()
		for _, pos in ipairs(MACHINES) do
			local item = Tile(pos):getItemById(21743)
			if item and item:getActionId() == 24867 then
				found = found + 1
				machine.onUse(t.player, item, pos, nil, pos, false)
			end
		end
	end)
	addEvent = realAddEvent
	t.check(ok, "using the machines: no Lua error " .. (ok and "" or tostring(err)))
	t.check(found == 8, "8 strange machines (21743, aid 24867) on the map (found " .. found .. ")")
	t.check(Game.getStorageValue(HR.ThirdMachines) == 8, "all 8 machines working (ThirdMachines = 8)")

	-- the teleport now lets a player with access through (the fight start is only scheduled, not run)
	local home = t.player:getPosition()
	local access = t.player:getStorageValue(Storage.HeroRathleton.AccessTeleport3)
	t.player:setStorageValue(Storage.HeroRathleton.AccessTeleport3, 1)
	local scheduled = {}
	addEvent = function(fn)
		scheduled[#scheduled + 1] = fn
		return 0
	end
	ok, err = pcall(teleport.onStepIn, t.player, nil, Position(33662, 32060, 15), home)
	addEvent = realAddEvent
	t.check(ok, "Maxxen teleport: no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getPosition() == Position(33711, 32052, 15), "Maxxen teleport takes the player to the boss room")
	t.player:setStorageValue(Storage.HeroRathleton.AccessTeleport3, access)
	t.player:teleportTo(home)

	for _, revert in ipairs(reverts) do
		revert()
	end
	t.check(Game.getStorageValue(HR.ThirdMachines) == 0 and Tile(MACHINES[1]):getItemById(21743) ~= nil, "machines switch off again after their timer")
	Game.setStorageValue(HR.ThirdMachines, savedMachines)
	Game.setStorageValue(HR.MaxxenRunning, savedRunning)

	-- the reward chest
	local chestItem = Tile(Position(33707, 32096, 15)):getItemById(2472)
	if not t.check(chestItem ~= nil and chestItem:getUniqueId() == 9299, "chest 2472 with uid 9299 at 33707,32096,15") then
		return t.done()
	end
	local saved = { t.player:getStorageValue(24850), t.player:getStorageValue(Storage.HeroRathleton.FastWay) }
	local before = {}
	for id in pairs(REWARD) do
		before[id] = t.player:getItemCount(id)
	end
	t.player:setStorageValue(24850, -1)
	ok, err = pcall(chest.onUse, t.player, chestItem, chestItem:getPosition(), nil, chestItem:getPosition(), false)
	t.check(ok, "opening the chest: no Lua error " .. (ok and "" or tostring(err)))
	local all = true
	for id, count in pairs(REWARD) do
		all = all and t.player:getItemCount(id) == before[id] + count
		t.player:removeItem(id, t.player:getItemCount(id) - before[id])
	end
	t.check(all, "chest gives the reward items")
	t.check(t.player:getStorageValue(24850) == 1 and t.player:getStorageValue(Storage.HeroRathleton.FastWay) == 1, "chest sets 24850 (reward taken) and the Fast Way codes")
	t.player:setStorageValue(24850, saved[1])
	t.player:setStorageValue(Storage.HeroRathleton.FastWay, saved[2])
	t.done()
end
