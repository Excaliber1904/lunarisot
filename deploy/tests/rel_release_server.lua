-- The release server's own test (the release build chat, 2026-10-07; the owner's D93, D99, D100, D101;
-- deploy/RELEASE-BUILD-CHAT-PROMPT.md part D). It runs only on a Canary made from a release bundle, on its own ports and
-- database (deploy/tests/release-server-run.ps1), never on server 1 or 2: nothing held exists in the running server, and
-- what launches is there.
--   - no held creature type (the Almanac's six custom types, Antirra Grayhound and her full-moon form), no creature
--     type with a race or look of ours, no item of ours known to the server, no Phase Regalia code (PhaseRegalia nil,
--     no /regalia), no achievement 4004 while the Almanac's 4001-4003 are there;
--   - what the website's pages read from the game at start-up holds nothing held: the Hall of Fame's subjects
--     (lunaris_hof_subjects), the Bestiary and Bosstiary races (lunaris_monster_races), the Creatures page
--     (myaac_monsters);
--   - the Almanac launches: its library, Suhayla and Domizian in the world, its first stage set and read back on GOD (put
--     back), its Quest Log module;
--   - the Hall of Phases: its spawns stand, every creature a real type and none held; the Moon Hunts' hunt there names
--     real types; the squares of the Hall the client test uses (a protection zone and the nearest creatures) are logged.
return function(t)
	local HELD = { "moonbound werehyaena", "moonbound shaman", "phase keeper", "moonwailer", "bound werehyaena", "antirra's echo", "antirra grayhound", "antirra grayhound full moon" }
	local heldSet = {}
	for _, n in ipairs(HELD) do
		heldSet[n] = true
	end

	-- creature types
	local types = {}
	for name, mType in pairs(Game.getMonsterTypes()) do
		types[name:lower()] = mType
		types[mType:name():lower()] = mType
	end
	for _, n in ipairs(HELD) do
		t.check(types[n] == nil, "no creature type " .. n)
	end
	local ours = {}
	for name, mType in pairs(Game.getMonsterTypes()) do
		local race = mType:raceId()
		local look = mType:outfit().lookType or 0
		if (race >= 10000 and race <= 10999) or (look >= 4000 and look <= 4999) then
			ours[#ours + 1] = string.format("%s (race %d, look %d)", name, race, look)
		end
	end
	t.check(#ours == 0, "no creature type with a race or look of ours (" .. table.concat(ours, ", ") .. ")")

	-- items
	local known = {}
	for id = 64000, 64998 do
		local it = ItemType(id)
		if it and it:getId() == id then
			known[#known + 1] = id
		end
	end
	t.check(#known == 0, string.format("the server knows no item of ours (64000-64998): %d known (%s)", #known, table.concat(known, ", ")))

	-- the Phase Regalia's code and achievement
	t.check(rawget(_G, "PhaseRegalia") == nil, "the Phase Regalia's library is not loaded (PhaseRegalia is nil)")
	t.check(ACHIEVEMENTS[4004] == nil, "no achievement 4004 (In Full Regalia)")
	t.check(ACHIEVEMENTS[4001] ~= nil and ACHIEVEMENTS[4002] ~= nil and ACHIEVEMENTS[4003] ~= nil, "the Almanac's achievements 4001-4003 are there")

	-- what the website reads from the game at start-up
	local function count(query)
		local r = db.storeQuery(query)
		if not r then
			return -1
		end
		local n = Result.getNumber(r, "n")
		Result.free(r)
		return n
	end
	t.check(count("SELECT COUNT(*) AS `n` FROM `lunaris_hof_subjects` WHERE `subject` LIKE '%regalia%' OR `title` LIKE '%regalia%'") == 0, "the Hall of Fame's subjects name no Phase Regalia")
	t.check(count("SELECT COUNT(*) AS `n` FROM `lunaris_hof_subjects`") > 0, "the Hall of Fame's subjects were written at start-up")
	t.check(count("SELECT COUNT(*) AS `n` FROM `lunaris_monster_races` WHERE `race_id` BETWEEN 10000 AND 10999") == 0, "the Bestiary and Bosstiary list no race of ours")
	local quoted = {}
	for _, n in ipairs(HELD) do
		quoted[#quoted + 1] = db.escapeString(n)
	end
	local monsters = count("SELECT COUNT(*) AS `n` FROM `myaac_monsters`")
	t.check(monsters > 0, string.format("the Creatures page's list was exported at start-up (%d creatures)", monsters))
	t.check(count("SELECT COUNT(*) AS `n` FROM `myaac_monsters` WHERE LOWER(`name`) IN (" .. table.concat(quoted, ", ") .. ")") == 0, "the Creatures page lists no held creature")

	-- the Almanac launches
	t.check(rawget(_G, "Almanac") ~= nil and type(Almanac.setStage) == "function" and type(Almanac.stage) == "function", "the Almanac's library is loaded")
	t.check(Npc("Suhayla") ~= nil, "Suhayla is in the world")
	t.check(Npc("Domizian") ~= nil, "Domizian is in the world")
	local god = t.player
	if Almanac and god then
		local before = Almanac.stage(god)
		Almanac.setStage(god, Almanac.STAGE.ASHES)
		t.check(Almanac.stage(god) == Almanac.STAGE.ASHES, "the Almanac starts: its first stage (search the ashes) is set and read back")
		god:setStorageValue(Storage.LunarisOT.Almanac.Questline, before > 0 and before or -1)
		t.check(Almanac.stage(god) == before, "GOD's Almanac stage put back")
	end

	-- the Hall of Phases: its spawns, real creatures only
	local seen, held, unknown, nearest = 0, {}, {}, {}
	for _, z in ipairs({ 11, 12 }) do
		for _, c in ipairs(Game.getSpectators(Position(33059, 33110, z), false, false, 60, 60, 75, 75)) do
			local p = c:getPosition()
			if c:isMonster() and p.x >= 33000 and p.x <= 33120 and p.y >= 33030 and p.y <= 33185 then
				seen = seen + 1
				local n = c:getName():lower()
				if heldSet[n] then
					held[#held + 1] = n
				end
				if not types[n] then
					unknown[#unknown + 1] = n
				end
				if z == 11 then
					nearest[#nearest + 1] = { d = math.abs(p.x - 33018) + math.abs(p.y - 33053), text = string.format("%s at %d,%d,%d", c:getName(), p.x, p.y, p.z) }
				end
			end
		end
	end
	t.check(seen >= 50, string.format("the Hall of Phases' spawns stand (%d creatures)", seen))
	t.check(#held == 0, "no held creature in the Hall (" .. table.concat(held, ", ") .. ")")
	t.check(#unknown == 0, "every creature in the Hall is a known type (" .. table.concat(unknown, ", ") .. ")")
	table.sort(nearest, function(a, b) return a.d < b.d end)
	for i = 1, math.min(3, #nearest) do
		t.log("near the vestibule: " .. nearest[i].text)
	end
	local pz = {}
	for x = 33008, 33030 do
		for y = 33045, 33062 do
			local tile = Tile(Position(x, y, 11))
			if tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) and tile:getGround() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) then
				pz[#pz + 1] = string.format("%d,%d,11", x, y)
			end
		end
	end
	t.log("protection zone squares near the vestibule: " .. (#pz > 0 and table.concat(pz, " ", 1, math.min(#pz, 12)) or "none"))

	-- the Moon Hunts' hunt in the Hall: real types
	local hunt
	for _, h in ipairs(MoonHunts and MoonHunts.hunts or {}) do
		if h.id == "hall-of-phases" then
			hunt = h
		end
	end
	if t.check(hunt ~= nil, "the Moon Hunts offer the Hall of Phases hunt") then
		local bad = {}
		for _, n in ipairs(hunt.creatures or {}) do
			if heldSet[n:lower()] or not types[n:lower()] then
				bad[#bad + 1] = n
			end
		end
		t.check(#bad == 0, "the Hall of Phases hunt names real creature types only (" .. table.concat(bad, ", ") .. ")")
	end
	t.done()
end
