-- run.ps1 -Seconds 15 p0e2_pike
-- P0-E2 (2026-10-05), Part B finding (26d): the Slippery Northern Pike (monster/aquatics/slippery_northern_pike.lua,
-- creaturescripts/monster/northern_pike.lua). Outside the Thais temple, no bot needed: the creature exists with
-- TibiaWiki's numbers; a Northern Pike carries the NorthernPike death event, the Slippery one its own; with the dice
-- fixed: a Northern Pike's death brings a Slippery one (5%) or not, a Slippery one's death leaves a northern pike (10%)
-- or not. Puts back: removes the creatures and pikes it made.
local SPOT = Position(32312, 32122, 7)

return function(t)
	local made, items = {}, {}
	local realRandom = math.random
	local function finish()
		math.random = realRandom
		for _, c in ipairs(made) do
			if Creature(c) then
				Creature(c):remove()
			end
		end
		for _, c in ipairs(Game.getSpectators(SPOT, false, false, 3, 3, 3, 3)) do
			if c:isMonster() and (c:getName() == "Slippery Northern Pike" or c:getName() == "Northern Pike") then
				c:remove()
			end
		end
		local tile = Tile(SPOT)
		local pike = tile and tile:getItemById(3580)
		while pike do
			pike:remove()
			pike = tile:getItemById(3580)
		end
		t.done()
	end

	local ok, err = pcall(function()
		local mType = MonsterType("Slippery Northern Pike")
		if not t.check(mType ~= nil, "the Slippery Northern Pike exists") then
			return
		end
		t.check(mType:maxHealth() == 100 and mType:experience() == 0, string.format("100 health, 0 experience (%d, %d)", mType:maxHealth(), mType:experience()))
		local pike = Game.createMonster("Northern Pike", SPOT, true, true)
		if not t.check(pike ~= nil and table.contains(pike:getEvents(CREATURE_EVENT_DEATH), "NorthernPike"), "a Northern Pike carries the NorthernPike event") then
			return
		end
		made[#made + 1] = pike:getId()
		local handlers = t.capture("data-otservbr-global/scripts/creaturescripts/monster/northern_pike.lua")
		local function slipperies()
			local n = 0
			for _, c in ipairs(Game.getSpectators(SPOT, false, false, 3, 3, 3, 3)) do
				if c:isMonster() and c:getName() == "Slippery Northern Pike" then
					n = n + 1
				end
			end
			return n
		end
		math.random = function(...)
			return (select('#', ...) == 1 and select(1, ...) == 100) and 100 or realRandom(...)
		end
		handlers[1].onDeath(pike)
		t.check(slipperies() == 0, "a Northern Pike's death, the dice at 100: no Slippery one")
		math.random = function(...)
			return (select('#', ...) == 1 and select(1, ...) == 100) and 1 or realRandom(...)
		end
		handlers[1].onDeath(pike)
		math.random = realRandom
		t.check(slipperies() == 1, "the dice at 1: a Slippery Northern Pike comes")
		local slippery
		for _, c in ipairs(Game.getSpectators(SPOT, false, false, 3, 3, 3, 3)) do
			if c:isMonster() and c:getName() == "Slippery Northern Pike" then
				slippery = c
			end
		end
		if slippery then
			made[#made + 1] = slippery:getId()
			t.check(table.contains(slippery:getEvents(CREATURE_EVENT_DEATH), "SlipperyNorthernPikeDeath"), "it carries its own death event")
			local at = slippery:getPosition()
			local function pikes()
				local tile = Tile(at)
				return tile and tile:getItemCountById(3580) or 0
			end
			local n0 = pikes()
			math.random = function(...)
				return (select('#', ...) == 1 and select(1, ...) == 100) and 100 or realRandom(...)
			end
			handlers[2].onDeath(slippery)
			t.check(pikes() == n0, "its death, the dice at 100: no northern pike")
			math.random = function(...)
				return (select('#', ...) == 1 and select(1, ...) == 100) and 1 or realRandom(...)
			end
			handlers[2].onDeath(slippery)
			math.random = realRandom
			t.check(pikes() == n0 + 1, "the dice at 1: a northern pike")
			local tile = Tile(at)
			local item = tile and tile:getItemById(3580)
			if item then
				item:remove()
			end
		end
	end)
	math.random = realRandom
	if not ok then
		t.check(false, "no Lua error: " .. tostring(err))
	end
	finish()
end
