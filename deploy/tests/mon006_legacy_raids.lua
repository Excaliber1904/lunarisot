-- MON-006: the raids.xml raids are Lua raids now: all 62 registered from their files, the XML loop has none, only one
-- runs at a time with its margin, and a forced raid announces and spawns (area and single spawns).
local function countIn(name, from, to)
	local n = 0
	for x = from.x, to.x do
		for y = from.y, to.y do
			local tile = Tile(Position(x, y, from.z))
			for _, c in ipairs(tile and tile:getCreatures() or {}) do
				if c:isMonster() and c:getName():lower() == name:lower() then
					n = n + 1
				end
			end
		end
	end
	return n
end

local function removeIn(names, from, to)
	for x = from.x, to.x do
		for y = from.y, to.y do
			local tile = Tile(Position(x, y, from.z))
			for _, c in ipairs(tile and tile:getCreatures() or {}) do
				if c:isMonster() and names[c:getName():lower()] then
					c:remove()
				end
			end
		end
	end
end

return function(t)
	local count = 0
	for _, raid in pairs(Raid.registry) do
		if raid.zone and raid.zone:find("^legacy%-raid%.") then
			count = count + 1
		end
	end
	t.check(count == 62, "62 legacy raids registered (" .. count .. ")")
	local orshabaal = Raid.registry["Orshabaal"]
	t.check(orshabaal and #orshabaal.stages == 6, "Orshabaal: wait + 3 announcements + spawn + end = 6 stages (" .. (orshabaal and #orshabaal.stages or 0) .. ")")
	local xmlResult = Game.startRaid("Badger")
	t.check(xmlResult ~= RETURNVALUE_NOERROR, "the XML raid loop has no raids (result " .. tostring(xmlResult) .. ")")

	-- one at a time and the margin
	local saved = { running = LegacyRaids.running, lastEnd = LegacyRaids.lastEnd }
	LegacyRaids.running, LegacyRaids.lastEnd = nil, os.time()
	t.check(Raid.registry["Badger"]:canStart() == false, "no raid within its margin after the last one")

	local rats = { from = Position(32066, 32187, 7), to = Position(32110, 32219, 7) }
	local before = countIn("Rat", rats.from, rats.to) + countIn("Cave Rat", rats.from, rats.to)
	t.check(Raid.registry["Rats"]:tryStart(true), "Rookgaard rats raid forced")
	t.check(LegacyRaids.running == "Rats", "it is the running raid")
	LegacyRaids.lastEnd = 0
	t.check(Raid.registry["Badger"]:canStart() == false, "no second raid while one runs")
	t.check(Raid.registry["Dharalion"]:tryStart(true), "Dharalion raid forced as well")
	t.after(2500, function(t)
		local spawned = countIn("Rat", rats.from, rats.to) + countIn("Cave Rat", rats.from, rats.to) - before
		t.check(spawned >= 25, "area spawn: " .. spawned .. " of 30 rats and cave rats")
		local tile = Tile(Position(33038, 32176, 9))
		local creature = tile and tile:getTopCreature()
		t.check(creature and creature:getName() == "Dharalion", "single spawn: Dharalion at 33038,32176,9")
		t.check(Raid.registry["Rats"].currentStage == Encounter.unstarted and LegacyRaids.running == nil, "the raids ended")
		t.check(os.time() - LegacyRaids.lastEnd <= 3, "the end time was recorded")
		removeIn({ rat = true, ["cave rat"] = true }, rats.from, rats.to)
		if creature and creature:getName() == "Dharalion" then
			creature:remove()
		end
		for _, name in ipairs({ "Rats", "Dharalion" }) do
			Raid.registry[name].kv:set("last-occurrence", 0)
		end
		LegacyRaids.running, LegacyRaids.lastEnd = saved.running, saved.lastEnd
		t.done()
	end)
end
