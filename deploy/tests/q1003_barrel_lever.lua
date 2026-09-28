-- Q1-003: Dangerous Depths "Explosive Growth" barrel lever. A fuse timer left over from a logout/death/restart
-- (a past timestamp) no longer locks the lever; a running fuse still does.
local S = Storage.Quest.U11_50.DangerousDepths.Scouts
local BARREL = Position(33838, 32077, 14)

local function findLever()
	for dx = -12, 12 do
		for dy = -12, 12 do
			local tile = Tile(Position(BARREL.x + dx, BARREL.y + dy, BARREL.z))
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if item:getActionId() == 57234 then
					return item
				end
			end
		end
	end
end

local function barrels()
	return Tile(BARREL) and Tile(BARREL):getItemCountById(27492) or 0
end

return function(t)
	local lever = findLever()
	if not t.check(lever ~= nil, "barrel lever (aid 57234) found") then
		return t.done()
	end
	local action = t.capture("data-otservbr-global/scripts/quests/dangerous_depth/actions_lever_barrel.lua")[1]
	local saved = { t.player:getStorageValue(S.Growth), t.player:getStorageValue(S.BarrelCount), t.player:getStorageValue(S.BarrelTimer) }
	t.player:setStorageValue(S.Growth, 1)
	t.player:setStorageValue(S.BarrelCount, 0)

	local realAddEvent = addEvent
	addEvent = function()
		return 0
	end -- no explosion during the test
	local function pull()
		if lever:getId() ~= 2772 then
			lever:transform(2772)
		end
		return pcall(action.onUse, t.player, lever)
	end

	t.player:setStorageValue(S.BarrelTimer, os.time() - 600) -- the fuse of a pull before a logout
	local before = barrels()
	local ok, err = pull()
	t.check(ok, "pull: no Lua error " .. (ok and "" or tostring(err)))
	t.check(barrels() == before + 1, "a stale fuse timer does not lock the lever: barrel placed")
	before = barrels()
	pull() -- the fuse (2 minutes) is now running
	t.check(barrels() == before, "while the fuse runs, no second barrel")
	addEvent = realAddEvent

	for _ = 1, barrels() do
		local barrel = Tile(BARREL):getItemById(27492)
		if barrel then
			barrel:remove()
		end
	end
	if lever:getId() ~= 2772 then
		lever:transform(2772)
	end
	t.player:setStorageValue(S.Growth, saved[1])
	t.player:setStorageValue(S.BarrelCount, saved[2])
	t.player:setStorageValue(S.BarrelTimer, saved[3])
	t.done()
end
