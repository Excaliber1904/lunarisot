-- The forge chat (D60), engine fix E6 (deploy/canary/fixes/e06-zone-weak-cache.diff): a zone's creature lists. They
-- were hash sets keyed by the creature's id, and a creature enters its zone before it gets an id: the entry made under
-- id 0 was never found again, so a creature placed in a zone could be listed twice after it left and came back, and
-- one removed from the game stayed listed while anything still held it (this test's own variables do).
-- 20 rats placed in a test zone, 10 of them out of the zone and back, then those 10 removed: each rat listed once while
-- it is in the zone, none once removed. Needs no bot; a field north of Thais that other tests use for their monsters.
return function(t)
	local FROM, TO = Position(32305, 32115, 7), Position(32319, 32128, 7)
	local OUTSIDE = Position(32330, 32123, 7)
	local zone = Zone("tibiaot-e06-test")
	zone:addArea(FROM, TO)

	local rats, ids = {}, {}
	for i = 0, 19 do
		local rat = Game.createMonster("Rat", Position(32310 + i % 5, 32119 + math.floor(i / 5), 7), false, true)
		if rat then
			rats[#rats + 1] = rat
			ids[#ids + 1] = rat:getId()
		end
	end
	if not t.check(#rats == 20, string.format("20 rats placed in the zone (%d)", #rats)) then
		for _, rat in ipairs(rats) do
			rat:remove()
		end
		zone:subtractArea(FROM, TO)
		return t.done()
	end

	-- how often each of the rats is listed, and whether any creature is listed twice
	local function counts(list)
		local byId, twice = {}, 0
		for _, creature in ipairs(list) do
			local id = creature:getId()
			byId[id] = (byId[id] or 0) + 1
			if byId[id] == 2 then
				twice = twice + 1
			end
		end
		return byId, twice
	end
	local function check(what, from, to, wanted)
		for _, listName in ipairs({ "getCreatures", "getMonsters" }) do
			local byId, twice = counts(zone[listName](zone))
			local wrong = {}
			for i = from, to do
				if (byId[ids[i]] or 0) ~= wanted then
					wrong[#wrong + 1] = string.format("rat %d: %d", i, byId[ids[i]] or 0)
				end
			end
			t.check(#wrong == 0 and twice == 0, string.format("%s: zone:%s() lists rats %d-%d %d time%s each%s%s", what, listName, from, to, wanted,
				wanted == 1 and "" or "s", #wrong > 0 and (" (" .. table.concat(wrong, ", ") .. ")") or "", twice > 0 and string.format(", %d creatures twice", twice) or ""))
		end
	end

	check("placed", 1, 20, 1)
	-- rats 1-10 leave the zone and come back
	for i = 1, 10 do
		local home = rats[i]:getPosition()
		rats[i]:teleportTo(OUTSIDE, true)
		rats[i]:teleportTo(home, true)
	end
	check("10 rats out and back", 1, 20, 1)
	-- rats 1-10 removed from the game (their Lua objects still held here)
	for i = 1, 10 do
		rats[i]:remove()
	end
	check("10 rats removed", 1, 10, 0)
	check("10 rats removed", 11, 20, 1)

	for i = 11, 20 do
		rats[i]:remove()
	end
	zone:subtractArea(FROM, TO)
	check("all removed, the zone emptied", 1, 20, 0)
	t.done()
end
