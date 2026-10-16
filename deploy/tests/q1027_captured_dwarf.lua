-- Q1-027: an escorted Captured Dwarf is removed after 5 minutes (the removal got an undefined id).
-- The stand-ins for addEvent and math.random, the storages and the square are put back on every path, a Lua error in
-- the quest's script too (R1, the beta readiness chat, 2026-10-15: RUNNER-GROUPING.md section 15).
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/dangerous_depth/actions_wooden_trash.lua")[1]
	local D = Storage.Quest.U11_50.DangerousDepths.Dwarves
	local saved = { t.player:getStorageValue(D.Home), t.player:getStorageValue(D.Prisoners) }
	local home = t.player:getPosition()
	local originalAddEvent, originalRandom = addEvent, math.random
	local id
	local ok, err = pcall(function()
		t.player:setStorageValue(D.Home, 1)
		t.player:setStorageValue(D.Prisoners, 0)
		t.player:teleportTo(Position(32312, 32122, 7)) -- outside a protection zone (monsters cannot be placed there)
		local p = t.player:getPosition()
		local spot
		for _, d in ipairs({ { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 }, { 2, 2 }, { -2, -2 }, { 3, 0 }, { 0, 3 } }) do
			local candidate = Position(p.x + d[1], p.y + d[2], p.z)
			local probe = not spot and Game.createMonster("Rat", candidate)
			if probe then
				spot = probe:getPosition()
				probe:remove()
			end
		end
		if not t.check(spot ~= nil, "a free tile nearby") then
			return
		end
		local trash = { getPosition = function() return spot end, remove = function() end }
		local scheduled
		addEvent = function(fn, delay, ...)
			scheduled = { fn = fn, delay = delay, args = { ... } }
			return 0
		end
		math.random = function() return 1 end
		local used, useErr = pcall(action.onUse, t.player, trash)
		addEvent, math.random = originalAddEvent, originalRandom
		t.check(used, "the trash's use ran" .. (used and "" or ": " .. tostring(useErr)))
		t.check(scheduled and scheduled.delay == 5 * 60 * 1000 and scheduled.args[1] ~= nil, "removal scheduled with the dwarf's id")
		id = scheduled and scheduled.args[1]
		t.check(id and Monster(id) ~= nil, "the Captured Dwarf is there")
		if scheduled then
			scheduled.fn(unpack(scheduled.args))
		end
		t.check(not id or Monster(id) == nil, "after the timer: removed")
	end)
	addEvent, math.random = originalAddEvent, originalRandom
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
		local dwarf = id and Monster(id)
		if dwarf then
			dwarf:remove()
		end
	end
	t.player:setStorageValue(D.Home, saved[1])
	t.player:setStorageValue(D.Prisoners, saved[2])
	t.player:teleportTo(home)
	t.done()
end
