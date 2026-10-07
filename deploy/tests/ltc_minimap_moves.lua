-- The Lunaris Client's minimap check, the server's part (client chat 2, 2026-10-07; deploy/ltc/feasibility/deep-run.ps1
-- -Part minimap starts it through run.ps1 while the client plays "Keys Tester"). The client turns the character with
-- Ctrl and an arrow key (real input); a turn to the next step's direction does that step: north the Thais depot, east the
-- cellar under the Thais temple (floor 8), south the gate hall of the Hall of Phases (our own map, floor 12, open to
-- everyone, no creature there), west the Thais temple; then north puts a wooden railing on a grass square of the temple
-- in sight, and east takes it away again. That is a change our minimap files can't have, so the client must draw it
-- over them, and with CipSoft's colour rule: a railing is a plain item with an automap colour (red), which OTClient 4.1
-- left out (the square stayed the grass's green; deploy/ltc/cxx/c11-minimap-static-under-seen.diff). A step needs a turn:
-- the client faces another way first. Only Keys Tester (the test account's, made and removed by the runner) is moved; the
-- railing carries a mark of this test and is taken away at the end whatever happened, and at the start if a run that
-- was killed left it. The scene ends after the last step or its time.
local TESTER = "Keys Tester"
local RAILING_AT, RAILING, MARK = Position(32375, 32245, 7), 2154, "lunaris-minimap-test"

local function railing()
	local tile = Tile(RAILING_AT)
	local item = tile and tile:getItemById(RAILING) or nil
	if item and item:getCustomAttribute(MARK) then
		return item
	end
	return nil
end

local STEPS = {
	{ dir = DIRECTION_NORTH, move = Position(32352, 32226, 7), name = "the Thais depot" },
	{ dir = DIRECTION_EAST, move = Position(32369, 32241, 8), name = "the cellar under the Thais temple" },
	{ dir = DIRECTION_SOUTH, move = Position(33093, 33109, 12), name = "the gate hall of the Hall of Phases" },
	{ dir = DIRECTION_WEST, move = Position(32369, 32241, 7), name = "the Thais temple" },
	{ dir = DIRECTION_NORTH, put = true },
	{ dir = DIRECTION_EAST, take = true },
}

return function(t)
	local seconds = 460
	local started = os.time()
	local nextStep, lastDir = 1, nil
	-- (a railing a killed run left)
	local left = railing()
	if left then
		left:remove()
		t.log("a railing an earlier run left was taken away")
	end
	local function finish(t)
		local r = railing()
		if r then
			r:remove()
			t.log("the railing taken away at the end")
		end
		t.log(string.format("the scene ends (%d of %d steps)", nextStep - 1, #STEPS))
		t.done()
	end
	local function tick(t)
		local ok, err = pcall(function()
			local tester = Player(TESTER)
			if not tester then
				return
			end
			local dir = tester:getDirection()
			local step = STEPS[nextStep]
			-- (a turn: the direction changed since the last look, to this step's)
			if step and lastDir ~= nil and dir ~= lastDir and dir == step.dir then
				if step.move then
					local moved = tester:teleportTo(step.move)
					local p = tester:getPosition()
					t.check(moved ~= false and p.x == step.move.x and p.y == step.move.y and p.z == step.move.z,
						string.format("%s turned: taken to %s (%d,%d,%d)", TESTER, step.name, step.move.x, step.move.y, step.move.z))
				elseif step.put then
					local item = Game.createItem(RAILING, 1, RAILING_AT)
					if item then
						item:setCustomAttribute(MARK, 1)
					end
					t.check(railing() ~= nil, string.format("%s turned: a wooden railing (%d) put at %d,%d,%d", TESTER, RAILING, RAILING_AT.x, RAILING_AT.y, RAILING_AT.z))
				elseif step.take then
					local r = railing()
					if r then
						r:remove()
					end
					t.check(railing() == nil, string.format("%s turned: the railing taken away again", TESTER))
				end
				nextStep = nextStep + 1
			end
			lastDir = dir
		end)
		if not ok then
			t.check(false, "the scene's step stopped: " .. tostring(err))
			nextStep = #STEPS + 1
		end
		if nextStep <= #STEPS and os.time() - started < seconds then
			t.after(200, tick)
			return
		end
		finish(t)
	end
	t.log(string.format("the scene runs up to %d s: each turn of %s (north, east, south, west, north, east) does a step", seconds, TESTER))
	tick(t)
end
