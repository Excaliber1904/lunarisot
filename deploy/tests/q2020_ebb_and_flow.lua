-- Q2-020: every Ebb and Flow map switch must update the zone's players once (callbacks used to pile up,
-- one more per switch). Forces three switches through the script's own map-change event.
return function(t)
	local flow = SoulWarQuest.ebbAndFlow
	local change
	for _, object in ipairs(t.capture("data-otservbr-global/scripts/quests/soul_war/globalevent-ebb_and_flow_change_maps.lua")) do
		if object.kind == "GlobalEvent" and object.args[1] == "eddAndFlowInundate" then
			change = object
		end
	end
	if not t.check(change ~= nil, "found the map-change event") then
		return t.done()
	end

	local realUpdate = flow.updateZonePlayers
	local calls = 0
	flow.updateZonePlayers = function(...)
		calls = calls + 1
		return realUpdate(...)
	end

	local function switch(n)
		if n > 3 then
			flow.updateZonePlayers = realUpdate
			return t.done()
		end
		calls = 0
		local toEmpty = not flow.isLoadedEmptyMap()
		change.onThink(0, 0)
		t.after(4000, function(t)
			t.check(calls == 1, string.format("switch %d (to %s map): zone players updated once (%d)", n, toEmpty and "empty" or "inundated", calls))
			switch(n + 1)
		end)
	end
	switch(1)
end
