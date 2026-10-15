-- run.ps1 -Server 2 -Seconds 90 em27_teleport_send_back (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m27 (finding (189), from m15's review; upstream's #4127): a send-back gate that is a teleport ITEM with
-- a map destination. The engine moves the player to the destination first (Teleport::addThing), then the item's step-in
-- script sends it back (teleportTo(fromPosition)); m14 exempted a send-back from the teleport guard only while the player
-- stands on its step's end, so this one was counted, and a fast enough player was refused its send-back and stayed at
-- the destination: on our map the Dream Courts' portals (aid 23103: the Dream Scar's boss room, the Nightmare Beast's
-- room, the rubble), each with a map destination and a send-back script. Measured with real steps as em14 does: the
-- tester's client holds an arrow key against the gate for 12 seconds at speed 1430 (about a level-750 player with
-- strong haste). The gate: a teleport (1949) on the square beside the tester with its destination on another square
-- beside the tester, and the Schrodinger's Island gate's send-back script (aid 15998) on it.
--   T1: every send-back goes through (none refused), more than 30 in ten seconds (the guard's limit), and the tester
--       ends on its own square, never at the destination.
--   T2 (m27's review): still once per step: the tester steps into the gate (Creature:move) and is sent back, then 11
--       teleports in a moment between its square and the destination: the send-back is not counted, the 11 are: the
--       11th is refused (the guard takes 10 a second).
-- On the engine before m27 (exe 1B9230E9, 2026-10-15) the 31st send-back is refused and the tester stands at the
-- destination, and T2's 10th teleport is refused (the send-back was counted): 3 of 13 checks fail.
-- The end: the teleport, the wrapper and the speed put back.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local GATE_AID = 15998 -- data-otservbr-global/scripts/movements/teleport/schrodingers_island_teleport_lvl_999.lua
local GATE_TEXT = "You need level 999 to enter here."
local TELEPORT = 1949 -- a magic forcefield (a teleport item)
local WALK_STEPS, WALK_EVERY = 240, 50
local SPEED = 1430
local DIRS = { { dx = 0, dy = -1 }, { dx = 1, dy = 0 }, { dx = 0, dy = 1 }, { dx = -1, dy = 0 } } -- the walk op's 0-3

local function freeSquare(pos, testerId)
	local tile = Tile(pos)
	local top = tile and tile:getTopCreature()
	return tile ~= nil and tile:getGround() ~= nil and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and (not top or top:getId() == testerId) and #(tile:getItems() or {}) == 0
end

local function npcNear(pos)
	for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
		if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
			return true
		end
	end
	return false
end

-- the tester's square, the gate beside it, a wall behind the gate, and another free square beside the tester's (the
-- teleport's destination)
local function findLine(center, testerId)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local home = Position(center.x + dx, center.y + dy, center.z)
					if freeSquare(home, testerId) and not npcNear(home) then
						for dir, d in ipairs(DIRS) do
							local gate = Position(home.x + d.dx, home.y + d.dy, home.z)
							local wallTile = Tile(Position(gate.x + d.dx, gate.y + d.dy, gate.z))
							for _, e in ipairs(DIRS) do
								local dest = Position(home.x + e.dx, home.y + e.dy, home.z)
								if dest ~= gate and freeSquare(dest, testerId) and freeSquare(gate, testerId) and wallTile and wallTile:hasFlag(TILESTATE_BLOCKSOLID) then
									return home, dir - 1, gate, dest
								end
							end
						end
					end
				end
			end
		end
	end
	return nil
end

local function most(times, span)
	local best, first = 0, 1
	for last = 1, #times do
		while times[last] - times[first] >= span do
			first = first + 1
		end
		best = math.max(best, last - first + 1)
	end
	return best
end

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local testerId = p:getId()
	local home, dir, gate, dest = findLine(EM.CENTER, testerId)
	if not t.check(home ~= nil, "a quiet square near the temple with a gate square beside it (a wall behind), and a destination square beside it") then
		return t.done()
	end
	t.log(string.format("the tester's square %s, the gate %s, its destination %s", home:toString(), gate:toString(), dest:toString()))
	local original = Creature.teleportTo
	local log, measuring = {}, false
	local function wrapper(self, ...)
		local result = original(self, ...)
		if measuring and self:getId() == testerId then
			log[#log + 1] = { at = systemTime(), ok = result }
		end
		return result
	end
	local delta = 0
	local ready = false

	local function putBack()
		measuring = false
		if rawget(Creature, "teleportTo") == wrapper then
			Creature.teleportTo = original
		end
		local gateTile = Tile(gate)
		local teleport = gateTile and gateTile:getItemById(TELEPORT)
		if teleport then
			teleport:remove()
		end
		local tester = Player(testerId)
		if tester and delta ~= 0 then
			tester:changeSpeed(-delta)
			delta = 0
		end
	end

	local n, moved
	local steps = {
		function()
			p = Player(testerId)
			p:teleportTo(home)
			if not t.check(p:getPosition() == home, "the tester stands on " .. home:toString()) then
				return
			end
			local teleport = Game.createItem(TELEPORT, 1, gate)
			if not t.check(teleport ~= nil and teleport.getDestination ~= nil, "a teleport on the gate square") then
				return
			end
			teleport:setDestination(dest)
			teleport:setActionId(GATE_AID)
			Creature.teleportTo = wrapper
			ready = t.check(teleport:getDestination() == dest and teleport:getActionId() == GATE_AID, string.format("the teleport leads to %s and carries the send-back script (aid %d)", dest:toString(), GATE_AID))
			return 11000 -- (the guard's windows start again after the teleport above)
		end,
		function()
			local tester = Player(testerId)
			if not ready or not tester then
				return
			end
			delta = SPEED - tester:getSpeed()
			tester:changeSpeed(delta)
			log = {}
			measuring = true
			n = EM.send("walk", { dir = dir, times = WALK_STEPS, every = WALK_EVERY })
			return WALK_STEPS * WALK_EVERY + 2000
		end,
		function()
			if not ready then
				return
			end
			measuring = false
			local tester = Player(testerId)
			local speed = tester and tester:getSpeed() or 0
			if tester and delta ~= 0 then
				tester:changeSpeed(-delta)
				delta = 0
			end
			local times, refused, firstRefused = {}, 0, nil
			for i, entry in ipairs(log) do
				times[i] = entry.at
				if not entry.ok then
					refused = refused + 1
					firstRefused = firstRefused or i
				end
			end
			local where = tester and tester:getPosition() or Position(0, 0, 0)
			local texts = EM.textsOf(n) or {}
			t.log(string.format("speed %d: %d send-backs, at most %d in one second and %d in ten; %d refused%s; the tester at %s", speed, #times, most(times, 1000), most(times, 10000), refused, firstRefused and string.format(" (the first at send-back %d, %.1f s in)", firstRefused, (times[firstRefused] - times[1]) / 1000) or "", where:toString()))
			t.check(#times > 0 and EM.hasText(texts, GATE_TEXT), string.format("T1: the client walked into the teleport and was sent back (%d send-backs; \"%s\")", #times, GATE_TEXT))
			t.check(most(times, 10000) > 30, string.format("T1: past the guard's limit (%d send-backs in ten seconds, the limit 30)", most(times, 10000)))
			t.check(refused == 0, string.format("T1: every send-back went through (%d of %d refused)", refused, #times))
			t.check(where == home, string.format("T1: the tester ends on its own square, never at the destination (it stands on %s)", where:toString()))
			return 6000
		end,
		function()
			local tester = Player(testerId)
			if ready and tester and tester:getPosition() ~= home then
				tester:teleportTo(home)
			end
			return 11000 -- (the guard's windows start again)
		end,
		-- T2: a step into the gate, its send-back, then 11 teleports in a moment: the 11th refused
		function()
			local tester = Player(testerId)
			if not ready or not tester or not t.check(tester:getPosition() == home, "T2: the tester stands on its square " .. home:toString()) then
				return
			end
			log = {}
			measuring = true
			moved = tester:move(dir) -- (the step's events run in this call: no walk task defers them)
			return 200
		end,
		function()
			local tester = Player(testerId)
			measuring = false
			if not ready or not tester or moved == nil then
				return
			end
			local sentBack = #log == 1 and log[1].ok and tester:getPosition() == home
			if not t.check(moved == RETURNVALUE_NOERROR and sentBack, string.format("T2: the tester stepped into the gate (%s) and was sent back to its square (%d send-backs; it stands on %s)", tostring(moved), #log, tester:getPosition():toString())) then
				return 11000
			end
			local answers = {}
			for i = 1, 11 do
				answers[i] = original(tester, i % 2 == 1 and dest or home) and "yes" or "no"
			end
			t.check(table.concat(answers, " ", 1, 10) == "yes yes yes yes yes yes yes yes yes yes" and answers[11] == "no", "T2: once per step: the send-back after the step is not counted, the 11 teleports after it are: the 11th is refused (" .. table.concat(answers, " ") .. ")")
			return 11000 -- (the guard's windows start again)
		end,
		function()
			local tester = Player(testerId)
			if tester and tester:getPosition() ~= home then
				tester:teleportTo(home)
			end
			putBack()
			t.check(rawget(Creature, "teleportTo") == original and not Tile(gate):getItemById(TELEPORT), "the wrapper put back, the teleport removed")
			t.done()
		end,
	}
	local ok, err = pcall(EM.run, t, steps, 500)
	if not ok then
		putBack()
		t.check(false, "the run stopped: " .. tostring(err))
		t.done()
	end
end
