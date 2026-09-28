-- Q2-019: Hero of Rathleton lava room. A run is scheduled once, however many players enter in the first
-- 30 seconds, and a failed run stops all its remaining events (they used to error on changes[0] and fire into
-- the next team's run). addEvent/stopEvent are recorded instead of scheduled, so no waiting is needed.
local HR = GlobalStorage.HeroRathleton
local GLOBALS = { HR.LavaRunning, HR.LavaChange, HR.LavaCounter, HR.FourthMachines }

return function(t)
	local lava = t.capture("data-otservbr-global/scripts/quests/hero_of_rathleton/movements_lava.lua")[1]
	local home, access = t.player:getPosition(), t.player:getStorageValue(Storage.HeroRathleton.AccessTeleport2)
	local saved = {}
	for _, key in ipairs(GLOBALS) do
		saved[key] = Game.getStorageValue(key)
	end

	local scheduled, stopped = {}, {}
	local realAddEvent, realStopEvent = addEvent, stopEvent
	addEvent = function(fn, delay, ...)
		scheduled[#scheduled + 1] = { fn = fn, delay = delay, args = { ... } }
		return 900000 + #scheduled
	end
	stopEvent = function(id)
		stopped[#stopped + 1] = id
		return true
	end
	local ok, err = pcall(function()
		t.player:setStorageValue(Storage.HeroRathleton.AccessTeleport2, 1)
		Game.setStorageValue(HR.FourthMachines, 7)
		Game.setStorageValue(HR.LavaRunning, 0)
		Game.setStorageValue(HR.LavaCounter, 3) -- left over from an earlier run
		local entry = t.player:getPosition()
		-- two team members step on the teleport within the first 30 seconds
		lava.onStepIn(t.player, nil, entry, entry)
		lava.onStepIn(t.player, nil, entry, entry)
	end)
	addEvent, stopEvent = realAddEvent, realStopEvent
	t.check(ok, "entering: no Lua error " .. (ok and "" or tostring(err)))

	local checks = {}
	for _, event in ipairs(scheduled) do
		if event.fn ~= Game.setStorageValue and event.fn ~= Game.createMonster then
			checks[#checks + 1] = event
		end
	end
	t.check(#checks == 7, "two entrants schedule one run: 7 stage checks (got " .. #checks .. ")")
	t.check(Game.getStorageValue(HR.LavaCounter) == 0, "the kill counter starts at 0")

	-- the first stage check with too few raging fires killed: the run fails
	scheduled, stopped = {}, {}
	addEvent, stopEvent = function()
		return 0
	end, function(id)
		stopped[#stopped + 1] = id
		return true
	end
	ok, err = pcall(checks[1].fn)
	local ok2, err2 = true, nil
	if ok then
		-- a stage check that had not been stopped (the old behaviour) must not error either
		ok2, err2 = pcall(checks[2].fn)
	end
	addEvent, stopEvent = realAddEvent, realStopEvent
	t.check(ok, "failed stage check: no Lua error " .. (ok and "" or tostring(err)))
	t.check(#stopped == 13, "failed run stops all 13 of its events (stopped " .. #stopped .. ")")
	t.check(Game.getStorageValue(HR.LavaRunning) == 0 and Game.getStorageValue(HR.LavaChange) == 0, "failed run: room free again")
	t.check(ok2, "a stale stage check after the run: no Lua error " .. (ok2 and "" or tostring(err2)))
	t.check(t.player:getPosition() == Position(33371, 31955, 15), "failed run: player sent back out")

	for key, value in pairs(saved) do
		Game.setStorageValue(key, value)
	end
	t.player:setStorageValue(Storage.HeroRathleton.AccessTeleport2, access)
	t.player:teleportTo(home)
	t.done()
end
