-- Q2-016: the ghost detector always picks a target tile a player can stand on.
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/spike_tasks/actions_ghost_detector.lua")[1]
	local key = Storage.Quest.U10_20.SpikeTaskQuest.Spike_Upper_Track_Main
	local saved = t.player:getStorageValue(key)
	local guid = t.player:getGuid()
	local bad = 0
	for stat = 0, 2 do
		t.player:setStorageValue(key, stat)
		for _ = 1, 40 do
			GHOST_DETECTOR_MAP[guid] = nil
			action.onUse(t.player, { itemid = 19205 }, t.player:getPosition(), nil, t.player:getPosition(), false)
			local target = GHOST_DETECTOR_MAP[guid]
			local tile = target and Tile(target)
			if not (tile and tile:isWalkable(false, false, false, false, true)) then
				bad = bad + 1
			end
		end
	end
	GHOST_DETECTOR_MAP[guid] = nil
	t.player:setStorageValue(key, saved)
	t.check(bad == 0, "120 targets on floors 8-10, not walkable: " .. bad)
	t.done()
end
