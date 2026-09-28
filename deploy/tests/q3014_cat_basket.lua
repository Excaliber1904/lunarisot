-- Q3-014: What a Foolish Quest, the queen's cat basket: a cat jumps out (for 10 seconds) without a Lua error.
local W = Storage.Quest.U8_1.WhatAFoolishQuest
local AREA = Position(32314, 31746, 9)

local function findBasket()
	for dx = -6, 6 do
		for dy = -6, 6 do
			local tile = Tile(Position(AREA.x + dx, AREA.y + dy, AREA.z))
			local basket = tile and tile:getItemById(122)
			if basket then
				return basket
			end
		end
	end
end

local function cats(position)
	local found = {}
	for _, creature in ipairs(Game.getSpectators(position, false, false, 3, 3, 3, 3)) do
		if creature:isMonster() and creature:getName() == "Cat" then
			found[#found + 1] = creature
		end
	end
	return found
end

return function(t)
	local action = t.capture("data-otservbr-global/scripts/quests/what_a_foolish_quest/action_cat_basket.lua")[1]
	local basket = findBasket()
	if not t.check(basket ~= nil, "cat basket (122) found near 32314,31746,9") then
		return t.done()
	end
	local pos = basket:getPosition()
	local saved = { t.player:getStorageValue(W.Questline), t.player:getStorageValue(W.CatBasket) }
	t.player:setStorageValue(W.Questline, 19)
	t.player:setStorageValue(W.CatBasket, -1)
	local ok, err = pcall(action.onUse, t.player, basket, pos, nil, pos, false)
	t.check(ok, "using the basket: no Lua error " .. (ok and "" or tostring(err)))
	t.check(t.player:getStorageValue(W.CatBasket) == 1, "mission step recorded (CatBasket = 1)")
	t.check(#cats(pos) == 1, "a cat jumped out")
	t.after(11000, function(t)
		t.check(#cats(pos) == 0, "the cat is gone after 10 seconds")
		local left = Tile(pos):getItemById(123)
		if left then
			left:remove()
		end
		t.player:setStorageValue(W.Questline, saved[1])
		t.player:setStorageValue(W.CatBasket, saved[2])
		t.done()
	end)
end
