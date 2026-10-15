-- Respawn as in real Tibia (playtest chat C, part C3, 2026-10-14, owner D106; engine l02 and the list
-- data-otservbr-global/scripts/globalevents/spawn/tibiaot_spawn_blocking.lua). Run only by deploy/tests/rsp_respawn.ps1:
-- on server 2, started with rateSpawn = 2, the throwaway "Equip Tester" (a normal player) online.
-- 1. The list: the types it names wait (Chicken), the others don't (Sheep: real Tibia lets it respawn anyway).
-- 2. Spawns made with Monster:setSpawnPosition(10) around the tester, who stands in a protection zone (no monster can
--    reach him): a chicken 8 squares east and one 6 south wait while he stands there (on his 15 x 11 screen or within 2
--    squares of it); one 9 east and one 7 south come back at their first check (2 squares off the screen, TibiaWiki
--    "Spawn"); a sheep 8 west comes back anyway (after the three teleport effects of a creature that can't be blocked);
--    a chicken far away comes back too. Each first check comes after the interval with rateSpawn = 2 applied once
--    (10 s -> 5 s); before l02, Monster:setSpawnPosition applied it twice as well (2.5 s).
-- 3. The tester goes to another town's temple: the two waiting chickens come back at their next check.
-- The times are measured (systemTime between server ticks) and logged. The spawns stay until server 2 restarts:
-- rsp_respawn.ps1 restarts it at its end.
local TESTER = "Equip Tester"
local INTERVAL = 10 -- seconds given to Monster:setSpawnPosition: with rateSpawn = 2, 5 s
local FIRST_CHECK = { 4000, 7000 } -- ms after the spawns are made: the first check (5 s), with some slack
local SHEEP_BACK = { 8000, 11500 } -- the first check, then the three teleport effects (4.2 s)
local WATCH_PHASE_1 = 13000 -- ms to watch before the tester leaves (two checks and the sheep's effects)
local WATCH_PHASE_2 = 12000 -- ms to watch after he left (the next check comes within 5 s; one more as slack)
local BACK_AFTER_LEFT = 11000
local POLL = 250

-- the squares around the tester (east = +x, south = +y)
local SPAWNS = {
	{ key = "east8", dx = 8, dy = 0, name = "Chicken", waits = true, why = "8 squares east: within 2 squares of his screen" },
	{ key = "east9", dx = 9, dy = 0, name = "Chicken", waits = false, why = "9 squares east: 2 squares off his screen" },
	{ key = "south6", dx = 0, dy = 6, name = "Chicken", waits = true, why = "6 squares south: within 2 squares of his screen" },
	{ key = "south7", dx = 0, dy = 7, name = "Chicken", waits = false, why = "7 squares south: 2 squares off his screen" },
	{ key = "sheep", dx = -8, dy = 0, name = "Sheep", waits = false, sheep = true, why = "a sheep 8 squares west: it cannot be blocked" },
}
-- the far chicken: outside even Canary's old 11 x 11 squares, on one of these squares (the first one free)
local FAR = { { 14, 0 }, { -14, 0 }, { 0, 14 }, { 0, -14 }, { 15, 0 }, { -15, 0 }, { 0, 15 }, { 0, -15 }, { 13, 3 }, { -13, 3 }, { 3, 13 }, { 3, -13 } }

local function at(base, dx, dy)
	return Position(base.x + dx, base.y + dy, base.z)
end

--- A square a creature can be put on and nothing else is on: ground, no wall or blocking object, no stairs or
--- teleport, no house, no creature.
local function free(pos)
	local tile = Tile(pos)
	if not tile or not tile:getGround() or tile:getHouse() then
		return false
	end
	if tile:hasFlag(TILESTATE_FLOORCHANGE) or tile:hasFlag(TILESTATE_TELEPORT) then
		return false
	end
	if tile:hasProperty(CONST_PROP_BLOCKSOLID) or tile:hasProperty(CONST_PROP_IMMOVABLEBLOCKSOLID) or tile:hasProperty(CONST_PROP_BLOCKPATH) then
		return false
	end
	return tile:getCreatureCount() == 0
end

--- The tester's square (in a protection zone) and the far chicken's, near a town's temple: the first layout where every
--- square is free.
local function findLayout()
	local towns = Game.getTowns()
	table.sort(towns, function(a, b)
		return a:getId() < b:getId()
	end)
	for _, town in ipairs(towns) do
		local temple = town:getTemplePosition()
		for dy = -8, 8 do
			for dx = -8, 8 do
				local t = at(temple, dx, dy)
				local tile = Tile(t)
				if tile and tile:hasFlag(TILESTATE_PROTECTIONZONE) and free(t) then
					local ok = true
					for _, s in ipairs(SPAWNS) do
						if not free(at(t, s.dx, s.dy)) then
							ok = false
							break
						end
					end
					if ok then
						for _, f in ipairs(FAR) do
							if free(at(t, f[1], f[2])) then
								return t, at(t, f[1], f[2]), town
							end
						end
					end
				end
			end
		end
	end
	return nil
end

--- A temple far from `pos` (another town's, at least 40 squares away or on another floor).
local function farTemple(pos)
	for _, town in ipairs(Game.getTowns()) do
		local temple = town:getTemplePosition()
		if temple.z ~= pos.z or math.max(math.abs(temple.x - pos.x), math.abs(temple.y - pos.y)) >= 40 then
			return temple
		end
	end
	return nil
end

-- the creatures already counted as back, by id (engine chat M, 2026-10-15): a chicken that came back on its own square
-- and then wandered onto a neighbour's (east9 beside east8, south7 beside south6) was counted as the neighbour's return
-- (the checkpoint run of 04:24: "6 squares south ... came back after 10.9 s", 5.8 s after south7's)
local claimed = {}

local function present(pos, name)
	local tile = Tile(pos)
	for _, creature in ipairs(tile and tile:getCreatures() or {}) do
		if creature:isMonster() and creature:getName() == name and not claimed[creature:getId()] then
			return creature
		end
	end
	return nil
end

return function(t)
	local tester = Player(TESTER)
	if not t.check(tester ~= nil, TESTER .. " is online (rsp_respawn.ps1 logs him in)") then
		return t.done()
	end
	local testerId = tester:getId()

	-- 1. the list, as the server loaded it at its start
	t.check(MonsterType("Chicken"):isBlockable() == true, "Chicken waits while a player is near (the list)")
	t.check(MonsterType("Dragon"):isBlockable() == true, "Dragon waits while a player is near (the list)")
	t.check(MonsterType("Sheep"):isBlockable() == false, "Sheep respawns anyway (not in the list)")
	t.check(MonsterType("Rat"):isBlockable() == false, "Rat respawns anyway (not in the list)")

	-- the rates the timings assume
	local boosted = Game.getBoostedCreature()
	local ready = t.check(configManager.getNumber(configKeys.RATE_SPAWN) == 2, "server 2 runs with rateSpawn = 2 (rsp_respawn.ps1 sets it)")
	ready = t.check(EventsScheduler.getSpawnMonsterSchedule() == 100, "no event changes the respawn rate today") and ready
	ready = t.check(boosted ~= "Chicken" and boosted ~= "Sheep", "the boosted creature is not a test type (" .. tostring(boosted) .. ")") and ready
	local spot, farSpot, town = findLayout()
	ready = t.check(spot ~= nil, "a layout: a protection-zone square with every test square free" .. (spot and string.format(" (%s, near %s's temple)", spot:toString(), town:getName()) or "")) and ready
	local away = spot and farTemple(spot)
	ready = t.check(away ~= nil, "a temple far from it for the tester to go to") and ready
	if not ready then
		return t.done()
	end

	tester:teleportTo(spot)
	t.check(tester:getPosition() == spot, "the tester stands on his square")

	-- 2. the spawns: a monster made on each square, its spawn made from it, and the monster taken away again
	local watched = {}
	for _, s in ipairs(SPAWNS) do
		watched[#watched + 1] = { key = s.key, pos = at(spot, s.dx, s.dy), name = s.name, waits = s.waits, sheep = s.sheep, why = s.why }
	end
	watched[#watched + 1] = { key = "far", pos = farSpot, name = "Chicken", waits = false, why = "a chicken far from the tester" }
	for _, w in ipairs(watched) do
		local monster = Game.createMonster(w.name, w.pos, false, true)
		if not t.check(monster ~= nil, "a " .. w.name .. " made on " .. w.pos:toString()) then
			return t.done()
		end
		monster:setSpawnPosition(INTERVAL)
		monster:remove()
	end
	local started = systemTime()
	local left -- when the tester went away

	local function poll(deadline, after)
		local now = systemTime()
		for _, w in ipairs(watched) do
			local creature = not w.seen and present(w.pos, w.name)
			if creature then
				claimed[creature:getId()] = w.key
				w.seen = now - started
				w.seenAfterLeft = left and (now - left) or nil
				t.log(string.format("%s (%s): back after %.1f s%s", w.key, w.name, w.seen / 1000, w.seenAfterLeft and string.format(", %.1f s after the tester left", w.seenAfterLeft / 1000) or ""))
			end
		end
		if now - (left or started) < deadline then
			addEvent(function()
				poll(deadline, after)
			end, POLL)
		else
			after()
		end
	end

	local function phase2()
		for _, w in ipairs(watched) do
			if w.waits then
				t.check(w.seenAfterLeft ~= nil and w.seenAfterLeft <= BACK_AFTER_LEFT, string.format("%s: back at a check once the tester left (%s)", w.why, w.seenAfterLeft and string.format("%.1f s after", w.seenAfterLeft / 1000) or "not back"))
			end
		end
		t.done()
	end

	local function phase1()
		for _, w in ipairs(watched) do
			if w.waits then
				t.check(w.seen == nil, string.format("%s: waits while the tester stands there (%s)", w.why, w.seen and string.format("came back after %.1f s", w.seen / 1000) or "not back"))
			elseif w.sheep then
				t.check(w.seen ~= nil and w.seen >= SHEEP_BACK[1] and w.seen <= SHEEP_BACK[2], string.format("%s: back after the first check and its three teleport effects (%s, wanted %.1f-%.1f s)", w.why, w.seen and string.format("%.1f s", w.seen / 1000) or "not back", SHEEP_BACK[1] / 1000, SHEEP_BACK[2] / 1000))
			else
				t.check(w.seen ~= nil and w.seen >= FIRST_CHECK[1] and w.seen <= FIRST_CHECK[2], string.format("%s: back at the first check, %d s with rateSpawn 2 counted once (%s, wanted %.1f-%.1f s)", w.why, INTERVAL / 2, w.seen and string.format("%.1f s", w.seen / 1000) or "not back", FIRST_CHECK[1] / 1000, FIRST_CHECK[2] / 1000))
			end
		end
		-- 3. the tester goes away
		local p = Player(testerId)
		if not t.check(p ~= nil, "the tester is still online") then
			return t.done()
		end
		p:teleportTo(away)
		left = systemTime()
		-- (a refused teleport is silent: lesson L69)
		if not t.check(p:getPosition() == away, "the tester went to " .. away:toString()) then
			return t.done()
		end
		addEvent(function()
			poll(WATCH_PHASE_2, phase2)
		end, POLL)
	end

	addEvent(function()
		poll(WATCH_PHASE_1, phase1)
	end, POLL)
end
