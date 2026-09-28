-- Q3-005: Queen of the Banshees, first seal: pulling the lever (uid 30012) twice closes the magic wall again and
-- leaves a working lever (the second pull turned it into sand).
local LEVER = Position(32266, 31861, 11)
local WALL = Position(32266, 31860, 11)

local function lever()
	local tile = Tile(LEVER)
	for _, id in ipairs({ 27260, 2773, 32400 }) do
		local item = tile:getItemById(id)
		if item then
			return item
		end
	end
end

return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/the_queen_of_the_banshees/action-1-first_seal_lever.lua")[1]
	local item = lever()
	if not t.check(item ~= nil and item:getId() == 27260 and item:getUniqueId() == 30012, "lever 27260 (uid 30012) and wall found") then
		return t.done()
	end
	action.onUse(t.player, item, LEVER, nil, LEVER, false)
	item = lever()
	t.check(item and item:getId() == 2773 and not Tile(WALL):getItemById(2129), "first pull opens the magic wall")
	local ok, err = pcall(action.onUse, t.player, item, LEVER, nil, LEVER, false)
	item = lever()
	t.check(ok and Tile(WALL):getItemById(2129) ~= nil, "second pull closes it again " .. (ok and "" or tostring(err)))
	t.check(item and item:getId() == 27260 and item:getUniqueId() == 30012, "and the lever is a lever again (" .. tostring(item and item:getId()) .. ", uid " .. tostring(item and item:getUniqueId()) .. ")")
	action.onUse(t.player, item, LEVER, nil, LEVER, false)
	t.check(not Tile(WALL):getItemById(2129), "a third pull opens it again")
	item = lever()
	action.onUse(t.player, item, LEVER, nil, LEVER, false)
	t.done()
end
