-- The Almanac of the Dark Orders, the Wyrm Hills' day/night spawner (design 10.7; test al4b_night_spawner of section
-- 11), driven with given times and periods (the background tick paused meanwhile): by day a wyrm on each of the four
-- squares; at night the wyrms leave and each hill holds a werehyaena and a shaman (the shamans marked with their hill);
-- a killed slot waits 90 s; a creature still fighting stays past the change and leaves once free; a player on a slot's
-- square moves the spawn to the nearest free square of that hilltop (the bot stands there for one server tick only);
-- the spawn file holds no other hilltop wyrm. At the end the hills are rebuilt for the real time of day.
-- Needs 1 bot (run.ps1 -Bots 1 -Seconds 30 al4b_night_spawner).
local AL = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/al_lib.lua")
local A = Almanac

local function clearSlots()
	for _, slot in ipairs(A.HILL_SLOTS) do
		local m = slot.creatureId and Monster(slot.creatureId)
		if m then
			A.hillShamans[m:getId()] = nil
			m:remove()
		end
		slot.creatureId, slot.respawnAt = nil, nil
	end
end

local function slotMonster(i)
	local slot = A.HILL_SLOTS[i]
	return slot.creatureId and Monster(slot.creatureId) or nil
end

local function onHill(monster, hill)
	return monster ~= nil and A.inArea(monster:getPosition(), A.HILLS[hill].area)
end

-- every creature on the two hilltops
local function hilltopCreatures()
	local list = {}
	for _, hill in pairs(A.HILLS) do
		local a = hill.area
		for x = a.from.x, a.to.x do
			for y = a.from.y, a.to.y do
				local tile = Tile(Position(x, y, a.from.z))
				for _, c in ipairs(tile and tile:getCreatures() or {}) do
					if c:isMonster() then
						list[#list + 1] = c
					end
				end
			end
		end
	end
	return list
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	A.hillPaused = true
	local realGetTarget = rawget(Monster, "getTarget")
	local ok, err = pcall(function()
		local now = os.time()
		clearSlots()
		t.check(#hilltopCreatures() == 0, "the hilltops hold no creature but the spawner's (the four wyrms left the spawn file)")

		A.hillTick(now, false)
		local day = true
		for i = 1, 4 do
			local m = slotMonster(i)
			day = day and m ~= nil and m:getName():lower() == "wyrm" and m:getPosition() == A.HILL_SLOTS[i].pos
		end
		t.check(day, "by day: a wyrm on each of the four squares")

		A.hillTick(now, true)
		local names, good = {}, true
		for i = 1, 4 do
			local m = slotMonster(i)
			names[#names + 1] = m and m:getName() or "none"
			good = good and m ~= nil and m:getName():lower() == A.HILL_SLOTS[i].night and onHill(m, A.HILL_SLOTS[i].hill)
		end
		local shamans = slotMonster(2) and A.hillShamans[slotMonster(2):getId()] == "north" and slotMonster(4) and A.hillShamans[slotMonster(4):getId()] == "south"
		t.check(good and shamans, "at night: the wyrms left; a werehyaena and a shaman on each hill, the shamans marked north and south (" .. table.concat(names, ", ") .. ")")
		local wyrms = 0
		for _, c in ipairs(hilltopCreatures()) do
			wyrms = wyrms + (c:getName():lower() == "wyrm" and 1 or 0)
		end
		t.check(wyrms == 0 and #hilltopCreatures() == 4, string.format("at night no wyrm is left on the hilltops (%d creatures)", #hilltopCreatures()))

		-- a kill: the slot waits 90 s
		slotMonster(1):remove()
		local done = A.hillTick(now, true)
		t.check(slotMonster(1) == nil and table.concat(done, ","):find("1:died", 1, true) ~= nil, "a killed slot stays empty")
		A.hillTick(now + 89, true)
		t.check(slotMonster(1) == nil, "after 89 s still empty")
		A.hillTick(now + 90, true)
		t.check(slotMonster(1) ~= nil and slotMonster(1):getName():lower() == "werehyaena", "after 90 s the werehyaena is back")

		-- a creature still fighting at dawn stays, and leaves once free
		local fighting = slotMonster(2):getId()
		rawset(Monster, "getTarget", function(self, ...)
			if self:getId() == fighting then
				return true
			end
			return Creature.getTarget(self, ...)
		end)
		A.hillTick(now + 100, false)
		rawset(Monster, "getTarget", realGetTarget)
		t.check(slotMonster(2) ~= nil and slotMonster(2):getId() == fighting and slotMonster(1):getName():lower() == "wyrm", "at dawn a shaman in a fight stays; the free werehyaena became a wyrm")
		A.hillTick(now + 110, false)
		t.check(slotMonster(2) ~= nil and slotMonster(2):getName():lower() == "wyrm", "once free it leaves: a wyrm in its place")

		-- a player on a slot's square: the spawn goes to the nearest free square of that hilltop
		local slot3 = A.HILL_SLOTS[3]
		slotMonster(3):remove()
		slot3.creatureId, slot3.respawnAt = nil, now
		local placed
		AL.visit(bot, slot3.pos, bot:getPosition(), function(b)
			A.hillTick(now + 120, false)
			placed = slotMonster(3)
			return true
		end)
		t.check(placed ~= nil and placed:getPosition() ~= slot3.pos and onHill(placed, "south") and bot:getPosition() ~= slot3.pos,
			"a player on the slot's square: the wyrm appears on another square of the south hilltop (" .. (placed and placed:getPosition():toString() or "none") .. ")")
	end)
	rawset(Monster, "getTarget", realGetTarget)
	t.check(ok, "no Lua error" .. (ok and "" or (": " .. tostring(err))))
	-- the hills as they should be now
	clearSlots()
	A.hillPaused = false
	A.hillTick()
	local count = 0
	for i = 1, 4 do
		count = count + (slotMonster(i) and 1 or 0)
	end
	t.check(count == 4, string.format("the hills rebuilt for the real time of day (%s): 4 creatures", A.isNight() and "night" or "day"))
	t.done()
end
