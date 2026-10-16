-- Q3-022: after a run is reverted, the slime-gobbler waves can summon the Mad Mage again (the state was never reset,
-- so only the first group of a server run got the boss). The lib is loaded again with stubbed monster creation.
-- The stand-ins (Tile, Game.createMonster, Creature, addEvent) are put back on every path, a Lua error in the lib's
-- functions too (R1, the beta readiness chat, 2026-10-15: RUNNER-GROUPING.md section 15).
local path = DATA_DIRECTORY .. "/lib/quests/their_masters_voice.lua"

return function(t)
	local original = { create = Game.createMonster, creature = Creature, addEvent = addEvent, tile = Tile }
	local ok, err = pcall(function()
		Tile = function() return { getGround = function() return { transform = function() end } end } end
		local byId, nextId, mages, removedMage = {}, 1, 0, false
		Game.createMonster = function(name)
			local id = nextId
			nextId = nextId + 1
			local m = { uid = id, name = name }
			m.getId = function() return id end
			m.registerEvent = function() end
			m.remove = function()
				byId[id] = nil
				if name == "Mad Mage" then
					removedMage = true
				end
			end
			byId[id] = m
			if name == "Mad Mage" then
				mages = mages + 1
			end
			return m
		end
		Creature = function(id) return byId[id] end
		local revert
		addEvent = function(fn) revert = fn return 0 end
		dofile(path)
		local player = { uid = 777, say = function() end, addExperience = function() end, sendCancelMessage = function() end }
		local target = { itemid = 12059, transform = function() end }
		Gobbler_onUse(player, {}, Position(1, 1, 7), target, Position(1, 1, 7))
		for _ = 1, 26 do
			startServantWave()
		end
		t.check(mages == 1, "first run: the Mad Mage came (" .. mages .. ")")
		t.check(type(revert) == "function", "the revert is scheduled")
		if revert then
			revert()
		end
		t.check(removedMage, "the revert removed the mage")
		for _ = 1, 26 do
			startServantWave()
		end
		t.check(mages == 2, "second run: the Mad Mage came again (" .. mages .. ")")
	end)
	Game.createMonster, Creature, addEvent, Tile = original.create, original.creature, original.addEvent, original.tile
	if not ok then
		t.check(false, "Lua error: " .. tostring(err))
	end
	dofile(path) -- the real state again
	t.done()
end
