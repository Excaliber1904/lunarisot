-- run.ps1 -Server 2 -Seconds 45 em06_spawn_countdown (only through deploy\tests\em03_spawn.ps1, which restarts server 2 at each spawn rate)
-- Engine chat M, m06 (found by m03's adversarial review, 2026-10-14): a creature that does not wait for players to go
-- (not on the respawn list: bosses, rare creatures) appears after a countdown of three teleport effects (4.2 s), and
-- SpawnMonster::checkSpawnMonster started another countdown at every check while its block was due. A spawn that checks
-- more often than every 4.2 s ran several at once, and one that ended after the creature had been killed placed it again
-- at once, its spawntime skipped (Bibby Bloodbath, a Bosstiary boss whose spawn checks every 2 s: up to 3 kills a
-- respawn). With m06 a block runs one countdown at a time.
-- The case: a spawn of such a creature with a spawntime of 11 s (its spawn checks every second: 11 s and 30 s have one
-- second in common), made far from every player. Its creature appears after a check and a countdown and is taken away at
-- once, as if killed. 4.5 s later it must not be back (at 500% its spawntime is 2.2 s: back at the earliest 6.4 s later),
-- and it must be back once two checks, its spawntime and a countdown have passed, alone.
-- On the engine before m06 (exe 79C7FE86) it is back within about a second of its removal.
local RATE_FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/em03-rate.txt"
local CENTER = Position(32342, 32122, 7) -- 30 squares east of em03_spawn_interval's spawns, which stay until the restart
local SPAWNTIME = 11 -- seconds
local COUNTDOWN = 4200 -- ms: three teleport effects, NONBLOCKABLE_SPAWN_MONSTER_INTERVAL 1,400 each
-- rats respawn anyway in real Tibia (not on the respawn list, tibiaot_spawn_blocking.lua); the others in case they ever wait
local CANDIDATES = { "Rat", "Cave Rat", "Snake", "Wolf", "Demon Parrot" }

local function readRate()
	local file = io.open(RATE_FILE, "r")
	if not file then
		return nil
	end
	local text = file:read("*a") or ""
	file:close()
	return tonumber(text:match("(%d+)"))
end

-- a free open square at least 10 squares from every player (not a protection zone or house, no creature or item on it,
-- its neighbours free too)
local function freeSquare(center)
	for radius = 0, 20 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local free = true
					for ox = -1, 1 do
						for oy = -1, 1 do
							local tile = Tile(Position(pos.x + ox, pos.y + oy, pos.z))
							if not tile or not tile:getGround() or tile:hasFlag(TILESTATE_PROTECTIONZONE) or tile:getHouse() or tile:hasFlag(TILESTATE_BLOCKSOLID) or tile:hasFlag(TILESTATE_FLOORCHANGE) or tile:hasFlag(TILESTATE_TELEPORT) or tile:getTopCreature() or #(tile:getItems() or {}) > 0 then
								free = false
							end
						end
					end
					if free then
						for _, p in ipairs(Game.getPlayers()) do
							local pp = p:getPosition()
							if pp.z == pos.z and math.abs(pp.x - pos.x) <= 10 and math.abs(pp.y - pos.y) <= 10 then
								free = false
							end
						end
					end
					if free then
						return pos
					end
				end
			end
		end
	end
	return nil
end

-- the creatures of that name on the square and around it
local function around(pos, name)
	local found = {}
	for ox = -1, 1 do
		for oy = -1, 1 do
			local tile = Tile(Position(pos.x + ox, pos.y + oy, pos.z))
			for _, creature in ipairs(tile and tile:getCreatures() or {}) do
				if creature:isMonster() and creature:getName():lower() == name:lower() then
					found[#found + 1] = creature
				end
			end
		end
	end
	return found
end

return function(t)
	local rate = readRate()
	local schedule = EventsScheduler.getSpawnMonsterSchedule()
	if not t.check(rate ~= nil and schedule == rate, string.format("the event's spawn rate is the runner's (%s, the server says %s)", tostring(rate), tostring(schedule))) then
		return t.done()
	end
	local pos = freeSquare(CENTER)
	if not t.check(pos ~= nil, "a free square far from every player") then
		return t.done()
	end
	local boosted = (Game.getBoostedCreature() or ""):lower()
	local name
	for _, candidate in ipairs(CANDIDATES) do
		local mt = MonsterType(candidate)
		if not name and mt and not mt:isBlockable() and candidate:lower() ~= boosted and mt:canSpawn(pos) then
			name = candidate
		end
	end
	if not t.check(name ~= nil, "a creature that does not wait for players, not the boosted one, that can spawn there") then
		return t.done()
	end
	-- its spawntime at these rates (SpawnMonster::addMonster: ms * 100 / (rateSpawn * event rate))
	local rateSpawn = math.max(1, configManager.getNumber(configKeys.RATE_SPAWN))
	local effective = math.floor(SPAWNTIME * 1000 * 100 / (rateSpawn * math.max(1, schedule)))
	local m = Game.createMonster(name, pos, false, true)
	if not t.check(m ~= nil and m:getPosition() == pos, "a " .. name .. " made at " .. pos:toString()) then
		if m then
			m:remove()
		end
		return t.done()
	end
	local made = m:setSpawnPosition(SPAWNTIME)
	m:remove()
	t.check(made == true, string.format("a spawn of %s made there (spawntime %d s: %d ms at these rates)", name, SPAWNTIME, effective))

	local waited, removedAt = 0, nil
	local function finish(t)
		for _, creature in ipairs(around(pos, name)) do
			creature:remove()
		end
		t.done()
	end
	-- 3. back once two checks (a second each at most, with m03), its spawntime and a countdown have passed: and alone
	local latest = 2000 + effective + COUNTDOWN + 1500
	local function waitBack(t)
		local found = around(pos, name)
		if #found > 0 or waited - removedAt >= latest then
			t.check(#found >= 1, string.format("the %s is back %.1f s after it went (its spawntime at these rates: %.1f s; at the latest %.1f s)", name, (waited - removedAt) / 1000, effective / 1000, latest / 1000))
			t.check(#found <= 1, string.format("one %s came back, no more (%d)", name, #found))
			return finish(t)
		end
		waited = waited + 250
		t.after(250, waitBack)
	end
	-- 2. 4.5 s after it went: not back
	local function notBackYet(t)
		waited = waited + 4500
		local found = around(pos, name)
		t.check(#found == 0, string.format("4.5 s after the %s went it is not back (%d there; its spawntime at these rates is %.1f s)", name, #found, effective / 1000))
		if #found > 0 then
			-- back too soon: taken again, and the last check counts from now (the spawn's own next respawn)
			for _, creature in ipairs(found) do
				creature:remove()
			end
			removedAt = waited
		end
		waitBack(t)
	end
	-- 1. the spawn's creature appears after a check and a countdown, and is taken away at once, as if killed
	local function waitFirst(t)
		local found = around(pos, name)
		if #found > 0 then
			for _, creature in ipairs(found) do
				creature:remove()
			end
			t.check(true, string.format("the spawn placed its %s after %.1f s; taken away at once, as if killed", name, waited / 1000))
			removedAt = waited
			t.after(4500, notBackYet)
			return
		end
		if waited >= 12000 then
			t.check(false, "the spawn placed its " .. name .. " within 12 s")
			return finish(t)
		end
		waited = waited + 100
		t.after(100, waitFirst)
	end
	waitFirst(t)
end
