-- Q1-004: Forgotten Knowledge, the birches grown on fertile soil turn back into fertile soil after 10 minutes
-- (the revert used ids that do not exist, so every soil could be used once per server day).
local PLANT = Storage.Quest.U11_02.ForgottenKnowledge.PlantCounter
local CENTER = Position(32740, 32115, 10)

local function findSoil()
	for z = 8, 10 do
		for dx = -40, 40 do
			for dy = -40, 40 do
				local tile = Tile(Position(CENTER.x + dx, CENTER.y + dy, z))
				local soil = tile and tile:getItemById(23814)
				if soil then
					return soil
				end
			end
		end
	end
end

return function(t)
	local soil = findSoil()
	if not t.check(soil ~= nil, "a fertile soil (23814) found") then
		return t.done()
	end
	local pos = soil:getPosition()
	local action = t.capture("data-otservbr-global/scripts/quests/forgotten_knowledge/actions_plant.lua")[1]
	local saved = t.player:getStorageValue(PLANT)
	local seeds, phial = t.player:addItem(23811, 1), t.player:addItem(23810, 1)

	local reverts = {}
	local realAddEvent = addEvent
	addEvent = function(fn, delay, ...)
		local args = { ... }
		reverts[#reverts + 1] = function()
			fn(unpack(args))
		end
		return 0
	end
	local ok, err = pcall(function()
		action.onUse(t.player, seeds, seeds:getPosition(), soil, pos, false)
		assert(Tile(pos):getItemById(23816), "no growing birch after the seeds")
		action.onUse(t.player, phial, phial:getPosition(), Tile(pos):getItemById(23816), pos, false)
		assert(Tile(pos):getItemById(23815), "no blooming birch after the phial")
	end)
	addEvent = realAddEvent
	t.check(ok, "seeds and phial grow a birch " .. (ok and "" or tostring(err)))
	t.check(#reverts == 2, "two reverts scheduled (" .. #reverts .. ")")
	for _, revert in ipairs(reverts) do
		revert()
	end
	t.check(Tile(pos):getItemById(23814) ~= nil and not Tile(pos):getItemById(23815), "10 minutes later the soil is fertile soil again")

	t.player:setStorageValue(PLANT, saved)
	t.player:removeItem(23811, t.player:getItemCount(23811))
	t.player:removeItem(23810, t.player:getItemCount(23810))
	t.done()
end
