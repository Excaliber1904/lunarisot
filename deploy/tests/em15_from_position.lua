-- run.ps1 -Server 2 -Seconds 60 em15_from_position (only through deploy\tests\em_gold.ps1, which logs "Gold Tester" in as a real client)
-- Engine chat M, m15 (part C; two older gate bypasses m14's review found, 2026-10-15): a step event's fromPosition is
-- creature:getLastPosition() (movement.cpp), which Canary set when a walk step or a push of another creature started.
--   F1: a player who drags its own character onto a gate (the client's move request, item id 99: allowed,
--       Game::playerMoveCreature) had its last position set to the gate after the move (game.cpp, before the step
--       events, which a walk task runs later): the gate "sent it back" onto the gate itself, and it stayed there.
--   F2: Creature:move(tile) (the levitate spell) never set it: a gate reached so sent the player to where it had last
--       walked from, anywhere (here a square a few steps away, reached by a teleport since).
--   F3, the control: a step into the gate (the client's walk request) sends the player back, as before.
-- The gate is the Schrodinger's Island gate's script (aid 15998: "You need level 999 to enter here." and
-- teleportTo(fromPosition)) on the ground of the square beside the tester; each of its send-backs is recorded
-- (Creature.teleportTo wrapped) with where it sent the tester. The end puts back the wrapper and the action id.
-- On the engine before m15 (exe 914A7DE8, m14's build) F1 and F2 fail; F3 passes on both.
local EM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/em_lib.lua")
local GATE_AID = 15998 -- data-otservbr-global/scripts/movements/teleport/schrodingers_island_teleport_lvl_999.lua
local CREATURE = 99 -- the item id of a creature in a client's move request
local DIRS = { { dx = 0, dy = -1 }, { dx = 1, dy = 0 }, { dx = 0, dy = 1 }, { dx = -1, dy = 0 } } -- north, east, south, west

-- a square a player can stand on, empty but for the tester: ground, no item, not a house, nothing that moves or blocks
local function freeSquare(pos, testerId)
	local tile = Tile(pos)
	local top = tile and tile:getTopCreature()
	return tile ~= nil and tile:getGround() ~= nil and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and (not top or top:getId() == testerId) and #(tile:getItems() or {}) == 0
end

local function npcNear(pos)
	for _, c in ipairs(Game.getSpectators(pos, false, false, 10, 10, 10, 10)) do
		if c:isNpc() and c:getPosition():getDistance(pos) <= 9 then
			return true
		end
	end
	return false
end

-- near the temple: the tester's square, the gate beside it (its ground without an action id) with a wall behind, and a
-- free square 3-6 squares away with a free square beside it (F2's walk from afar)
local function findPlaces(center, testerId)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local home = Position(center.x + dx, center.y + dy, center.z)
					if freeSquare(home, testerId) and not npcNear(home) then
						for _, d in ipairs(DIRS) do
							local gate = Position(home.x + d.dx, home.y + d.dy, home.z)
							local wallTile = Tile(Position(gate.x + d.dx, gate.y + d.dy, gate.z))
							if freeSquare(gate, testerId) and Tile(gate):getGround():getActionId() == 0 and wallTile and wallTile:hasFlag(TILESTATE_BLOCKSOLID) then
								for far = 3, 6 do
									for _, f in ipairs({ { far, 0 }, { -far, 0 }, { 0, far }, { 0, -far } }) do
										local away = Position(home.x + f[1], home.y + f[2], home.z)
										if away ~= gate and freeSquare(away, testerId) then
											for i, e in ipairs(DIRS) do
												local next = Position(away.x + e.dx, away.y + e.dy, away.z)
												if next ~= gate and next ~= home and freeSquare(next, testerId) then
													return home, gate, away, i - 1, next
												end
											end
										end
									end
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

return function(t)
	local p = EM.tester()
	if not t.check(p ~= nil, "Gold Tester is online (the runner's client)") then
		return t.done()
	end
	local testerId = p:getId()
	local home, gate, away, awayDir, awayNext = findPlaces(EM.CENTER, testerId)
	if not t.check(home ~= nil, "a quiet square near the temple, a gate square beside it, and a free pair of squares a few steps away") then
		return t.done()
	end
	t.log(string.format("the tester's square %s, the gate %s, afar %s -> %s", home:toString(), gate:toString(), away:toString(), awayNext:toString()))
	if not t.check(rawget(Player, "teleportTo") == nil and type(Creature.teleportTo) == "function", "a player's teleportTo is Creature.teleportTo") then
		return t.done()
	end

	local original = Creature.teleportTo
	local sent = {} -- the tester's send-backs: where to
	local function wrapper(self, pos, ...)
		if self:getId() == testerId then
			sent[#sent + 1] = Position(pos)
		end
		return original(self, pos, ...)
	end
	local function putBack()
		if rawget(Creature, "teleportTo") == wrapper then
			Creature.teleportTo = original
		end
		local ground = Tile(gate) and Tile(gate):getGround()
		if ground and ground:getActionId() == GATE_AID then
			ground:setActionId(0)
		end
	end
	local function where()
		local tester = Player(testerId)
		return tester and tester:getPosition() or Position(0, 0, 0)
	end
	local function sentTo()
		return #sent > 0 and sent[#sent]:toString() or "nowhere (no send-back)"
	end

	local steps = {
		function()
			original(Player(testerId), home)
			Tile(gate):getGround():setActionId(GATE_AID)
			Creature.teleportTo = wrapper
			t.check(where() == home and Tile(gate):getGround():getActionId() == GATE_AID, "the tester on " .. home:toString() .. ", the gate's script beside it")
		end,
		-- F1: the client drags its own character onto the gate (the push waits pushDelay, 1 s)
		function()
			sent = {}
			EM.send("move", { fromx = home.x, fromy = home.y, fromz = home.z, id = CREATURE, stack = 1, tox = gate.x, toy = gate.y, toz = gate.z, count = 1 })
			return 3000
		end,
		function()
			t.check(#sent == 1 and sent[1] == home, "F1: dragged onto the gate, the player is sent back to the square it came from (sent to " .. sentTo() .. ")")
			t.check(where() == home, "F1: the player does not stay on the gate (it stands on " .. where():toString() .. ")")
			original(Player(testerId), home)
		end,
		-- F2: from afar, a walk step, then a teleport to the square beside the gate, then Creature:move onto the gate
		function()
			local tester = Player(testerId)
			original(tester, away)
			local stepped = tester:move(awayDir)
			t.check(stepped == RETURNVALUE_NOERROR and where() == awayNext, "F2: the tester walks a step afar, " .. away:toString() .. " -> " .. awayNext:toString())
			original(tester, home)
			sent = {}
			local moved = tester:move(Tile(gate))
			t.check(moved == RETURNVALUE_NOERROR, "F2: Creature:move onto the gate goes (" .. tostring(moved) .. ")")
			t.check(#sent == 1 and sent[1] == home, "F2: the gate sends the player back to the square it came from, not where it last walked from (sent to " .. sentTo() .. ")")
			t.check(where() == home, "F2: the player stands on its square (on " .. where():toString() .. ")")
			original(tester, home)
		end,
		-- F3, the control: one step into the gate
		function()
			sent = {}
			EM.send("walk", { dir = (function()
				for i, d in ipairs(DIRS) do
					if home.x + d.dx == gate.x and home.y + d.dy == gate.y then
						return i - 1
					end
				end
			end)(), times = 1, every = 50 })
			return 2000
		end,
		function()
			t.check(#sent == 1 and sent[1] == home and where() == home, "F3: a step into the gate is sent back, as before (sent to " .. sentTo() .. ", on " .. where():toString() .. ")")
		end,
		function()
			if where() ~= home then
				original(Player(testerId), home)
			end
			putBack()
			t.check(rawget(Creature, "teleportTo") == original and Tile(gate):getGround():getActionId() == 0, "the wrapper and the ground's action id put back")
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
