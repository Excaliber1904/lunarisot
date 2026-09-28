-- Q3-016: the Paradox Tower skull sacrifice records FirstParadoxAcess (the key was an undefined global).
return function(t)
	local event = t.capture("data-otservbr-global/scripts/quests/the_paradox_tower/movement_sacrifice_skulls.lua")[1]
	local key = Storage.Quest.U7_24.TheParadoxTower.FirstParadoxAcess
	local saved = t.player:getStorageValue(key)
	local home = t.player:getPosition()
	t.player:setStorageValue(key, -1)
	local spots = { Position(32563, 31957, 1), Position(32565, 31957, 1), Position(32567, 31957, 1), Position(32569, 31957, 1) }
	for _, pos in ipairs(spots) do
		Game.createItem(3114, 1, pos)
	end
	event.onStepIn(t.player, nil, t.player:getPosition(), t.player:getPosition())
	t.check(t.player:getStorageValue(key) == 1, "FirstParadoxAcess = 1")
	t.check(t.player:getPosition() == Position(32479, 31923, 7), "teleported on")
	for _, pos in ipairs(spots) do
		local tile = Tile(pos)
		local left = tile and tile:getItemById(105)
		if left then
			left:remove()
		end
	end
	t.player:setStorageValue(key, saved)
	t.after(1600, function(t)
		t.player:teleportTo(home)
		t.done()
	end)
end
