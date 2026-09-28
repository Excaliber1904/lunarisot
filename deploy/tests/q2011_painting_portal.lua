-- Q2-011: both halves of the painted portal (32104/32103,31921,13) lead to 32114,32014,13.
return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/the_dream_courts_quest/actions_magicalPaint.lua")[1]
	local key = Storage.Quest.U12_00.TheDreamCourts.TheSevenKeys.Painting
	local saved = t.player:getStorageValue(key)
	local home = t.player:getPosition()
	t.player:setStorageValue(key, 2)
	local halves = { Position(32104, 31921, 13), Position(32103, 31921, 13) }
	local i = 0
	local function nextHalf(t)
		i = i + 1
		local pos = halves[i]
		if not pos then
			t.player:setStorageValue(key, saved)
			t.player:teleportTo(home)
			return t.done()
		end
		local tile = Tile(pos)
		local painting = tile and (tile:getItemById(29997) or tile:getItemById(29996))
		if not t.check(painting ~= nil, "painting at " .. pos:toString()) then
			return nextHalf(t)
		end
		action.onUse(t.player, painting, pos, nil, pos, false)
		t.check(t.player:getPosition() == Position(32114, 32014, 13), pos:toString() .. " -> " .. t.player:getPosition():toString())
		t.after(1600, nextHalf)
	end
	nextHalf(t)
end
