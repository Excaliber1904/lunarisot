-- Q1-007: Ferumbras' Ascension tower stair: floor 9 only with all seven Godbreaker parts (Plagirath's alone was enough).
local FA = Storage.Quest.U10_90.FerumbrasAscension
local PARTS = { FA.Razzagorn, FA.Ragiaz, FA.Zamulosh, FA.Mazoran, FA.Tarbaz, FA.Shulgrax, FA.Plagirath }

return function(t)
	local stair = t.capture("data-otservbr-global/scripts/quests/ferumbras_ascension/movements_stair.lua")[1]
	local saved, home = {}, t.player:getPosition()
	for _, key in ipairs(PARTS) do
		saved[key] = t.player:getStorageValue(key)
		t.player:setStorageValue(key, -1)
	end
	local step = { getId = function()
		return 22157
	end }
	t.player:setStorageValue(FA.Plagirath, 1)
	stair.onStepIn(t.player, step, Position(33271, 32395, 7), home)
	t.check(t.player:getPosition().z == 8, "only Plagirath's part: floor 8")
	t.after(1500, function(t)
		for _, key in ipairs(PARTS) do
			t.player:setStorageValue(key, 1)
		end
		stair.onStepIn(t.player, step, Position(33271, 32395, 7), home)
		t.check(t.player:getPosition() == Position(33271, 32396, 9), "all seven parts: floor 9")
		for key, value in pairs(saved) do
			t.player:setStorageValue(key, value)
		end
		t.after(1500, function(t)
			t.player:teleportTo(home)
			t.done()
		end)
	end)
end
