-- run.ps1 -Server 2 -Seconds 150 em14_send_back (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, part C (quest lane 2's finding (145), P0-F GD3; deploy/ENGINE-NEXT-CHAT-PROMPT.md part C): Canary's
-- teleport guard (game.cpp shouldBlockTeleportRate, in Game::internalTeleport) refuses a creature's teleports past 10 in
-- one second or 30 in ten seconds, and all of them for 1 s or 5 s after; the datapack's send-back gates call
-- teleportTo(fromPosition) and ignore the answer (187 calls in 120 movement scripts). Measured with real steps: the
-- tester's client holds an arrow key against a send-back gate (a step packet every 50 ms; the server walks them at the
-- player's own speed), 12 seconds at each of three speeds (Player::updateBaseSpeed: a base of 110 + level - 1;
-- ConditionSpeed: haste makes it 1.3 x (base - 40) + 40, strong haste 1.7 x (base - 40) + 40):
--   G1: the tester's own, 134 (a level-25 knight);
--   G2: 583 (about a level-250 player with strong haste: 1.7 x (359 - 40) + 40 = 582);
--   G3: 1430 (about a level-750 player with strong haste: 1.7 x (859 - 40) + 40 = 1432).
-- The gate is the Schrodinger's Island gate's own script (aid 15998: "You need level 999 to enter here." and
-- teleportTo(fromPosition)), set on the ground of the square beside the tester, a wall behind it. Each send-back
-- (Creature.teleportTo, wrapped while the client walks) is counted with its answer and time. A player must always be
-- sent back: a refused send-back fails its case (the player stands on the gate, and on a real gate walks on).
--   G5 (m14's review): once per step: the tester steps (Creature:move) beside its square, then 12 teleports in a moment
--       between the two squares: the first (back to where the step started) is not counted, the other 11 are: the
--       12th is refused. (Without m14 the 11th is refused; if a teleport did not forget the step, every other one would
--       be a send-back and all 12 would go.)
--   G4: a teleport that is no send-back is still limited as before: 11 in a moment between two squares, the 11th
--       refused (G4's and G5's "[Game::internalTeleport] - Blocked rate-limited teleport" lines are allowed by
--       em_gold.ps1).
-- On the engine before m14 (exe FDC787D6, m13's build) G2's and G3's 31st send-back is refused, 4.6 s and 3.2 s in, and
-- the tester stands on the gate, and G5's 11th teleport is refused (5 of 25 checks fail); G1 (2.8 send-backs a second,
-- 29 in ten seconds: one short of the limit) and G4 pass. On m14's build (914A7DE8) none is refused (0 of 40, 91 and
-- 131), G5's 12th is: 23 of 23.
-- The end: the wrapper, the ground's action id, the speed and the tester's square put back.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local GATE_AID = 15998 -- data-otservbr-global/scripts/movements/teleport/schrodingers_island_teleport_lvl_999.lua
local GATE_TEXT = "You need level 999 to enter here."
local WALK_STEPS, WALK_EVERY = 240, 50 -- 12 seconds of a held arrow key
local CASES = {
	{ name = "G1", what = "the tester's own speed, a level-25 knight" },
	{ name = "G2", what = "about a level-250 player with strong haste", speed = 583 },
	{ name = "G3", what = "about a level-750 player with strong haste", speed = 1430 },
}
local DIRS = { { dx = 0, dy = -1 }, { dx = 1, dy = 0 }, { dx = 0, dy = 1 }, { dx = -1, dy = 0 } } -- the walk op's 0-3

-- a square a player can stand on, empty: ground, no item, no creature (but the tester), not a house, nothing that moves
-- or blocks
local function freeSquare(pos, testerId)
	local tile = Tile(pos)
	local top = tile and tile:getTopCreature()
	return tile ~= nil and tile:getGround() ~= nil and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and (not top or top:getId() == testerId) and #(tile:getItems() or {}) == 0
end

-- an NPC within 8 squares (as EM.quietSpot: an NPC's walk could take a square)
local function npcNear(pos)
	for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
		if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
			return true
		end
	end
	return false
end

-- near the temple: the tester's square, the gate beside it (its ground without an action id), a wall behind the gate and
-- another free square beside the tester's (G4, G5); the tester's own square counts as free, so every run finds the same
local function findLine(center, testerId)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local home = Position(center.x + dx, center.y + dy, center.z)
					if freeSquare(home, testerId) and not npcNear(home) then
						for dir, d in ipairs(DIRS) do
							local gate = Position(home.x + d.dx, home.y + d.dy, home.z)
							local wall = Position(gate.x + d.dx, gate.y + d.dy, gate.z)
							local wallTile = Tile(wall)
							local aside = false
							for _, e in ipairs(DIRS) do
								local pos = Position(home.x + e.dx, home.y + e.dy, home.z)
								aside = aside or (pos ~= gate and freeSquare(pos, testerId))
							end
							if aside and freeSquare(gate, testerId) and Tile(gate):getGround():getActionId() == 0 and wallTile and wallTile:hasFlag(TILESTATE_BLOCKSOLID) then
								return home, dir - 1, gate, wall
							end
						end
					end
				end
			end
		end
	end
	return nil
end

-- the most send-backs in any `span` ms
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
	local home, dir, gate, wall = findLine(EM.CENTER, testerId)
	if not t.check(home ~= nil, "a quiet square near the temple with a free square beside it, a wall behind that and another free square beside it") then
		return t.done()
	end
	t.log(string.format("the tester's square %s, the gate %s, the wall %s; the tester's base speed %d, speed %d", home:toString(), gate:toString(), wall:toString(), p:getBaseSpeed(), p:getSpeed()))
	if not t.check(rawget(Player, "teleportTo") == nil and type(Creature.teleportTo) == "function", "a player's teleportTo is Creature.teleportTo") then
		return t.done()
	end

	local original = Creature.teleportTo
	local log, measuring = {}, false
	local function wrapper(self, ...)
		local result = original(self, ...)
		if measuring and self:getId() == testerId then
			log[#log + 1] = { at = systemTime(), ok = result }
		end
		return result
	end
	local ground = Tile(gate):getGround()
	local delta = 0 -- the speed a case added
	local ready = false -- the tester on its square, the gate set

	local function putBack()
		measuring = false
		if rawget(Creature, "teleportTo") == wrapper then
			Creature.teleportTo = original
		end
		local gateGround = Tile(gate) and Tile(gate):getGround()
		if gateGround and gateGround:getActionId() == GATE_AID then
			gateGround:setActionId(0)
		end
		local tester = Player(testerId)
		if tester and delta ~= 0 then
			tester:changeSpeed(-delta)
			delta = 0
		end
	end

	local steps = {
		function()
			p = Player(testerId)
			p:teleportTo(home)
			if not t.check(p:getPosition() == home, "the tester stands on " .. home:toString()) then
				return
			end
			ground:setActionId(GATE_AID)
			Creature.teleportTo = wrapper
			ready = t.check(Tile(gate):getGround():getActionId() == GATE_AID, "the gate's script is on the square beside the tester (aid " .. GATE_AID .. ")")
			return 11000 -- (the guard's windows start again after the teleport above)
		end,
	}
	for _, case in ipairs(CASES) do
		local n
		steps[#steps + 1] = function()
			local tester = Player(testerId)
			if not ready or not tester then
				return
			end
			if case.speed then
				delta = case.speed - tester:getSpeed()
				tester:changeSpeed(delta)
			end
			log = {}
			measuring = true
			n = EM.send("walk", { dir = dir, times = WALK_STEPS, every = WALK_EVERY })
			return WALK_STEPS * WALK_EVERY + 2000
		end
		steps[#steps + 1] = function()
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
			local span = #times > 1 and (times[#times] - times[1]) or 0
			local where = tester and tester:getPosition() or Position(0, 0, 0)
			local texts = EM.textsOf(n) or {}
			t.log(string.format("%s (%s, speed %d): %d send-backs in %.1f s (%.2f a second), at most %d in one second and %d in ten; %d refused%s; the tester at %s",
				case.name, case.what, speed, #times, span / 1000, span > 0 and (#times - 1) * 1000 / span or 0, most(times, 1000), most(times, 10000), refused,
				firstRefused and string.format(" (the first at send-back %d, %.1f s in)", firstRefused, (times[firstRefused] - times[1]) / 1000) or "", where:toString()))
			t.check(#times > 0 and EM.hasText(texts, GATE_TEXT), string.format("%s: the client walked into the gate and was sent back (%d send-backs; \"%s\")", case.name, #times, GATE_TEXT))
			if case.speed then
				-- (m14's review: a slower client or a speed that did not apply would make the pass prove nothing)
				t.check(most(times, 10000) > 30, string.format("%s: past the guard's old limit (%d send-backs in ten seconds, the limit 30)", case.name, most(times, 10000)))
			end
			t.check(refused == 0, string.format("%s: every send-back went through (%d of %d refused)", case.name, refused, #times))
			t.check(where ~= gate, string.format("%s: the tester never stays on the gate (it stands on %s)", case.name, where:toString()))
			-- (a refused teleport blocks the next ones for up to 5 s: the way home waits)
			return 6000
		end
		steps[#steps + 1] = function()
			local tester = Player(testerId)
			if tester and tester:getPosition() ~= home then
				tester:teleportTo(home)
				t.check(tester:getPosition() == home, case.name .. ": the tester back on its square")
			end
			return 11000 -- (the guard's windows start again)
		end
	end
	-- a free square beside the tester's (not the gate) and the direction to it (the walk op's and Creature:move's 0-3)
	local function findAside()
		for i, d in ipairs(DIRS) do
			local pos = Position(home.x + d.dx, home.y + d.dy, home.z)
			if pos ~= gate and freeSquare(pos, testerId) then
				return pos, i - 1
			end
		end
		return nil
	end
	-- G5: a step beside the square, then 12 teleports in a moment: the first is the step's send-back, the 12th refused
	steps[#steps + 1] = function()
		local tester = Player(testerId)
		if not ready or not tester then
			return
		end
		local aside, toAside = findAside()
		if not t.check(aside ~= nil, "G5: a free square beside the tester's, not the gate") then
			return
		end
		local moved = tester:move(toAside)
		if not t.check(moved == RETURNVALUE_NOERROR and tester:getPosition() == aside, "G5: the tester steps to " .. aside:toString() .. " (" .. tostring(moved) .. ")") then
			return
		end
		local answers = {}
		for i = 1, 12 do
			answers[i] = original(tester, i % 2 == 1 and home or aside) and "yes" or "no"
		end
		t.check(table.concat(answers, " ", 1, 11) == "yes yes yes yes yes yes yes yes yes yes yes" and answers[12] == "no", "G5: once per step: the send-back after the step is not counted, the 11 teleports after it are: the 12th is refused (" .. table.concat(answers, " ") .. ")")
		return 11000 -- (the guard's windows start again)
	end
	-- G4: 11 teleports in a moment between the tester's square and another beside it (not the gate): the 11th refused
	steps[#steps + 1] = function()
		local tester = Player(testerId)
		if not ready or not tester then
			return
		end
		local aside = findAside()
		if not t.check(aside ~= nil, "G4: a free square beside the tester's, not the gate") then
			return
		end
		-- (from whichever of the two it stands on: a teleport onto its own square is no teleport)
		local first = tester:getPosition() == aside and home or aside
		local second = first == aside and home or aside
		local answers = {}
		for i = 1, 11 do
			answers[i] = original(tester, i % 2 == 1 and first or second) and "yes" or "no"
		end
		t.check(table.concat(answers, " ", 1, 10) == "yes yes yes yes yes yes yes yes yes yes" and answers[11] == "no", "G4: a teleport that is no send-back is still limited: 10 go, the 11th is refused (" .. table.concat(answers, " ") .. ")")
		return 2000 -- (the guard's block of 1 s)
	end
	steps[#steps + 1] = function()
		local tester = Player(testerId)
		if tester and tester:getPosition() ~= home then
			tester:teleportTo(home)
		end
		putBack()
		t.check(rawget(Creature, "teleportTo") == original and Tile(gate):getGround():getActionId() == 0, "the wrapper and the ground's action id put back")
		t.check(tester ~= nil and tester:getPosition() == home, "the tester on its square")
		t.done()
	end
	local ok, err = pcall(EM.run, t, steps, 500)
	if not ok then
		putBack()
		t.check(false, "the run stopped: " .. tostring(err))
		t.done()
	end
end
