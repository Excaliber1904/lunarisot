-- MAP-012: both Kazordoon lifts move the player in the cabin on every pull of their levers.
local levers = {
	{ aid = 50013, lever = Position(32632, 31939, 8), cabin = Position(32633, 31939, 8), destination = Position(32633, 31939, 2) },
	{ aid = 50014, lever = Position(32634, 31939, 2), cabin = Position(32633, 31939, 2), destination = Position(32633, 31939, 8) },
	{ aid = 50011, lever = Position(32637, 31881, 7), cabin = Position(32636, 31881, 7), destination = Position(32636, 31881, 2) },
	{ aid = 50012, lever = Position(32637, 31881, 2), cabin = Position(32636, 31881, 2), destination = Position(32636, 31881, 7) },
}

return function(t)
	local action = t.capture("data-otservbr-global/scripts/actions/kazordoon/elevator_lever.lua")[1]
	local registered = {}
	for _, call in ipairs(action.calls) do
		if call[1] == "aid" then
			for i = 2, #call do
				registered[call[i]] = true
			end
		end
	end
	local start = t.player:getPosition()
	local i = 0
	local function nextLever(t)
		i = i + 1
		local l = levers[i]
		if not l then
			t.player:teleportTo(start)
			return t.done()
		end
		local tile = Tile(l.lever)
		local item
		for _, id in ipairs({ 2772, 2773 }) do
			item = item or (tile and tile:getItemById(id))
		end
		t.check(item and item:getActionId() == l.aid, "lever " .. l.aid .. " is on the map at " .. l.lever:toString())
		t.check(registered[l.aid], "aid " .. l.aid .. " is registered")
		if not item then
			return nextLever(t)
		end
		t.player:teleportTo(l.cabin)
		t.after(1600, function(t)
			action.onUse(t.player, item, l.lever, item, l.lever, false)
			t.check(t.player:getPosition() == l.destination, "lever " .. l.aid .. ": moved to " .. l.destination:toString() .. " (at " .. t.player:getPosition():toString() .. ")")
			-- a second pull (lever now flipped) works as well
			t.player:teleportTo(l.cabin)
			t.after(1600, function(t)
				action.onUse(t.player, item, l.lever, item, l.lever, false)
				t.check(t.player:getPosition() == l.destination, "lever " .. l.aid .. ": second pull moves too")
				t.after(1600, nextLever)
			end)
		end)
	end
	nextLever(t)
end
