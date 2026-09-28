-- Q3-011: Shattered Isles (Goroma) forcefield: only with the four mushrooms on the four coal basins (then consumed).
local BASINS = { { 3723, Position(31918, 32598, 10) }, { 3725, Position(31918, 32599, 10) }, { 3732, Position(31920, 32598, 10) }, { 3728, Position(31920, 32599, 10) } }
local FIELD = Position(31919, 32600, 10)

return function(t)
	local teleport = t.capture("data-otservbr-global/scripts/quests/the_shattered_isles_quest/movement_teleport.lua")[1]
	local home = t.player:getPosition()
	teleport.onStepIn(t.player, nil, FIELD, home)
	t.check(t.player:getPosition() == Position(31919, 32596, 10), "without the sacrifice: sent back")
	for _, b in ipairs(BASINS) do
		Game.createItem(b[1], 1, b[2])
	end
	t.after(1500, function(t)
		teleport.onStepIn(t.player, nil, FIELD, home)
		t.check(t.player:getPosition() == Position(31916, 32607, 10), "with the four mushrooms: through")
		local left, basins = 0, 0
		for _, b in ipairs(BASINS) do
			left = left + (Tile(b[2]):getItemById(b[1]) and 1 or 0)
			basins = basins + (Tile(b[2]):getItemById(2114) and 1 or 0)
		end
		t.check(left == 0 and basins == 4, "the mushrooms are consumed, the basins stay")
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end)
end
