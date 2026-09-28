-- Q3-022: after a run is reverted, the slime-gobbler waves can summon the Mad Mage again (the state was never reset,
-- so only the first group of a server run got the boss). The lib is loaded again with stubbed monster creation.
local path = DATA_DIRECTORY .. "/lib/quests/their_masters_voice.lua"

return function(t)
	local original = { create = Game.createMonster, creature = Creature, addEvent = addEvent, tile = Tile }
	Tile = function() return { getGround = function() return { transform = function() end } end } end
	local created, byId, nextId, mages, removedMage = {}, {}, 1, 0, false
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
	local ok, err = pcall(dofile, path)
	if ok then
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
	else
		t.check(false, "lib loaded: " .. tostring(err))
	end
	Game.createMonster, Creature, addEvent, Tile = original.create, original.creature, original.addEvent, original.tile
	dofile(path) -- the real state again
	t.done()
end
