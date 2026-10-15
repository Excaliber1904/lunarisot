-- run.ps1 -Server 2 -Seconds 60 em03_spawn_interval (only through deploy\tests\em03_spawn.ps1, which restarts server 2 with an event's spawn rate)
-- Engine chat M, m03 (playtest chat C's findings (153) and (154), 2026-10-14; deploy/ENGINE-NEXT-CHAT-PROMPT.md part
-- A2). (153): SpawnMonster::addMonster sets a spawn's check interval to the greatest common divisor of 30 s and its
-- entries' intervals, with no minimum, and an event's spawn rate makes an interval that is no whole second (an 11 s spawn
-- at 150% is 7,333 ms: checks every 1 ms; at 200% 5,500 ms: every 500 ms; at 500% 2,200 ms: every 200 ms). (154): the
-- interval is computed as `ms * 100` in 32 bits, which wraps past 42,949 s (a spawntime of 42,953 s came out as 2.2 s at
-- 150% instead of 8 hours: the creature came back at once). With m03 a check runs at most once a second and the interval
-- is computed in 64 bits.
-- A spawn made by Monster:setSpawnPosition places its own monster at its FIRST check, one check interval after it is made
-- (its last spawn time starts at 0; finding (150)), so the time until that monster appears is the spawn's check interval.
-- The runner writes the event's rate it set into logs/em03-rate.txt and restarts server 2 with it; every spawn here is
-- made far from any player (GOD, who runs the test, never blocks a respawn) and goes at the runner's next restart.
-- On the engine before m03 (exe 79C7FE86): at 150%, 200% and 500% S1 and S2 appear before 750 ms; at every rate, 100%
-- too, S3 comes back within 4 s of its removal (S2 at 100% only when the boosted creature waits for players: its spawn
-- then checks every 500 ms).
local RATE_FILE = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/em03-rate.txt"
local CENTER = Position(32312, 32122, 7) -- outside Thais' temple: open ground, no protection zone
-- seconds, prime to 2, 3 and 5, so that at 150%, 200% and 500%, boosted (2x) or not, the interval is no multiple of a
-- second and its common divisor with 30 s is at most one second (11 s at 150%: 7,333 ms, checks every 1 ms)
local SPAWNTIME = { [100] = 11, [150] = 11, [200] = 11, [500] = 11 }
local LONG = 42953 -- seconds: 42,953,000 ms * 100 passes 2^32 (wrapped: 3,327 ms at 100%, 2,218 at 150%, 1,663 at 200%, 1 s at 500%)

local function readRate()
	local file = io.open(RATE_FILE, "r")
	if not file then
		return nil
	end
	local text = file:read("*a") or ""
	file:close()
	return tonumber(text:match("(%d+)"))
end

-- a free open square at least 10 squares from every player (not a protection zone or house, no creature or item on it)
local function freeSquare(center, taken)
	for radius = 0, 20 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					local key = pos.x .. "," .. pos.y
					if not taken[key] and tile and tile:getGround() and not tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() and #(tile:getItems() or {}) == 0 then
						local near = false
						for _, p in ipairs(Game.getPlayers()) do
							local pp = p:getPosition()
							if pp.z == pos.z and math.abs(pp.x - pos.x) <= 10 and math.abs(pp.y - pos.y) <= 10 then
								near = true
							end
						end
						if not near then
							-- the squares around it are kept free too: a forced placement may use them
							for ox = -1, 1 do
								for oy = -1, 1 do
									taken[(pos.x + ox) .. "," .. (pos.y + oy)] = true
								end
							end
							return pos
						end
					end
				end
			end
		end
	end
	return nil
end

local function monsterAt(pos, name)
	local tile = Tile(pos)
	for _, creature in ipairs(tile and tile:getCreatures() or {}) do
		if creature:isMonster() and creature:getName():lower() == name:lower() then
			return creature
		end
	end
	return nil
end

-- makes a spawn of `name` at a free square with the given spawntime; the monster used to make it is taken away, so the
-- spawn's own monster appears on the square itself
local function makeSpawn(t, label, name, spawntime, taken)
	local pos = freeSquare(CENTER, taken)
	if not t.check(pos ~= nil, label .. ": a free square far from every player") then
		return nil
	end
	local m = Game.createMonster(name, pos, false, true)
	if not t.check(m ~= nil and m:getPosition() == pos, label .. ": a " .. name .. " made at " .. pos:toString()) then
		if m then
			m:remove()
		end
		return nil
	end
	local made = m:setSpawnPosition(spawntime)
	m:remove()
	t.check(made == true, string.format("%s: a spawn of %s made there (spawntime %d s)", label, name, spawntime))
	return { label = label, name = name, pos = pos, made = os.clock() }
end

return function(t)
	local rate = readRate()
	local schedule = EventsScheduler.getSpawnMonsterSchedule()
	if not t.check(rate ~= nil and SPAWNTIME[rate] ~= nil and schedule == rate, string.format("the event's spawn rate is the runner's (%s, the server says %s)", tostring(rate), tostring(schedule))) then
		return t.done()
	end
	local taken = {}
	local spawns = {}
	-- S1: a chicken (a type that waits: it appears at the check itself) with a spawntime that is no whole second at this rate
	spawns.s1 = makeSpawn(t, "S1", "Chicken", SPAWNTIME[rate], taken)
	-- S2: the boosted creature, whose rate counts twice (at 150%: 3,333 ms for 10 s)
	local boosted = Game.getBoostedCreature()
	local boostedType = boosted and boosted ~= "" and MonsterType(boosted)
	if boostedType and boostedType:canSpawn(CENTER) then
		spawns.s2 = makeSpawn(t, "S2", boosted, SPAWNTIME[rate], taken)
		if spawns.s2 then
			spawns.s2.delay = boostedType:isBlockable() and 0 or 4200 -- a type that does not wait appears after three teleport effects
		end
	else
		t.log("S2: no boosted creature that can spawn here now (" .. tostring(boosted) .. "): skipped")
	end
	-- S3, (154): a spawntime of 42,953 s
	spawns.s3 = makeSpawn(t, "S3", "Chicken", LONG, taken)

	-- before the first second: a spawn's first check comes no sooner than one second after it is made
	t.after(750, function(t)
		for _, key in ipairs({ "s1", "s2" }) do
			local s = spawns[key]
			if s and (s.delay or 0) == 0 then
				t.check(monsterAt(s.pos, s.name) == nil, string.format("%s: no %s yet 750 ms after the spawn was made (its first check comes after a second, not every few milliseconds)", s.label, s.name))
			end
		end
	end)
	if spawns.s2 and spawns.s2.delay > 0 then
		t.after(750 + spawns.s2.delay, function(t)
			t.check(monsterAt(spawns.s2.pos, spawns.s2.name) == nil, string.format("S2: no %s yet %d ms after the spawn was made", spawns.s2.name, 750 + spawns.s2.delay))
		end)
	end
	-- after it: every spawn has placed its monster
	t.after(2000 + (spawns.s2 and spawns.s2.delay or 0), function(t)
		for _, key in ipairs({ "s1", "s2", "s3" }) do
			local s = spawns[key]
			if s then
				local m = monsterAt(s.pos, s.name)
				t.check(m ~= nil, string.format("%s: the spawn placed its %s at its first check", s.label, s.name))
				if key == "s3" and m then
					m:remove() -- as if killed: the spawn's next check notes the time, and it comes back a whole spawntime later
				end
			end
		end
	end)
	-- (154): 4 s after the removal, S3's chicken is not back (with the overflow its interval was 1 s)
	t.after(6500 + (spawns.s2 and spawns.s2.delay or 0), function(t)
		local s = spawns.s3
		if s then
			t.check(monsterAt(s.pos, s.name) == nil, string.format("S3: the %s is not back 4.5 s after it went (a spawntime of %d s is not cut to one second)", s.name, LONG))
		end
		-- the monsters the spawns placed go (the spawns themselves go at the runner's restart)
		for _, key in ipairs({ "s1", "s2", "s3" }) do
			local sp = spawns[key]
			local m = sp and monsterAt(sp.pos, sp.name)
			if m then
				m:remove()
			end
		end
		t.done()
	end)
end
