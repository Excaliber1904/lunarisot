-- Q1-001: a wrong element lever and the hourly gem timeout must reset the puzzle storages without a Lua error.
local E = Storage.Quest.U10_90.FerumbrasAscension.Elements
local KEYS = { E.Active, E.First, E.Second, E.Third, E.Four, E.Done }
local DIR = "data-otservbr-global/scripts/quests/ferumbras_ascension/"

local function setAll(player, value)
	for _, key in ipairs(KEYS) do
		player:setStorageValue(key, value)
	end
end

local function allZero(player)
	for _, key in ipairs(KEYS) do
		if player:getStorageValue(key) ~= 0 then
			return false
		end
	end
	return true
end

return function(t)
	local saved = {}
	for _, key in ipairs(KEYS) do
		saved[key] = t.player:getStorageValue(key)
	end

	-- wrong order: the first (blue) lever pulled when a later step is already done
	local lever = t.capture(DIR .. "actions_lever_first.lua")[1]
	local leverPos = Position(33671, 32638, 13)
	local item = Tile(leverPos):getItemById(9110)
	if t.check(item ~= nil, "blue lever (9110) found at 33671,32638,13") then
		setAll(t.player, 1)
		local ok, err = pcall(lever.onUse, t.player, item, leverPos, nil, leverPos, false)
		t.check(ok, "wrong lever: no Lua error " .. (ok and "" or tostring(err)))
		t.check(allZero(t.player), "wrong lever: puzzle storages reset to 0")
	end

	-- the hourly reset scheduled by the gems (called with the player id)
	setAll(t.player, 1)
	addEvent(revertStorages, 100, t.player:getId())
	-- and a reset for a player who logged out does nothing
	addEvent(revertStorages, 100, 0x10000000)
	t.after(1000, function(t)
		t.check(allZero(t.player), "timed reset by player id: puzzle storages reset to 0")
		for key, value in pairs(saved) do
			t.player:setStorageValue(key, value)
		end
		t.done()
	end)
end
