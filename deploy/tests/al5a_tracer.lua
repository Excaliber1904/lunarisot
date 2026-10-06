-- The Almanac of the Dark Orders, the moon's road tracer as a unit test (design 3.8; the first part of section 11's
-- al5b_moon_road): over all 8,192 settings of the 13 mirrors exactly one path reaches the seal (8 settings: the three
-- decoys off the path), lighting the four reliefs in the moon's order; 256 settings enter NEW and 1,024 enter WAXING out
-- of order; no beam crosses a players' door; none loops; 124 floor squares can carry light (the same counts as C2's
-- deploy/maps/hall-of-phases/beam-squares.php). The start settings end at FULL's north wall; the solution's straight
-- runs are the hero picture's (al0_tour). Then the model against the map in all three wings: every wall of the grid
-- is solid, every square a beam can cross is free of blocking things, the mirrors, slits, reliefs and seal where the
-- grid has them. Needs no bot (run.ps1 -Seconds 20 al5a_tracer).
local A = Almanac

return function(t)
	local letters = A.ROAD.LETTERS
	local toSeal, newOut, waxOut, doorHits, loops, walls = {}, 0, 0, 0, 0, 0
	local squares, n = {}, 0
	for s = 0, 8191 do
		local settings = {}
		for i, l in ipairs(letters) do
			settings[l] = math.floor(s / 2 ^ (i - 1)) % 2 == 1 and "\\" or "/"
		end
		local tr = A.trace(settings)
		n = n + 1
		for _, sq in ipairs(tr.squares) do
			squares[sq[1] .. "," .. sq[2]] = true
		end
		doorHits = doorHits + tr.doorHits
		if tr.result == "seal" then
			toSeal[#toSeal + 1] = tr
		elseif tr.result == "loop" then
			loops = loops + 1
		else
			walls = walls + 1
		end
		if tr.litBefore.NEW and not table.contains(tr.litBefore.NEW, "waning") then
			newOut = newOut + 1
		end
		if tr.litBefore.WAXING and not table.contains(tr.litBefore.WAXING, "new") then
			waxOut = waxOut + 1
		end
	end
	local samePath = #toSeal > 0
	local function path(tr)
		local p = {}
		for _, sq in ipairs(tr.squares) do
			p[#p + 1] = sq[1] .. "," .. sq[2]
		end
		return table.concat(p, " ")
	end
	for _, tr in ipairs(toSeal) do
		samePath = samePath and path(tr) == path(toSeal[1]) and table.concat(tr.reliefs, ",") == "full,waning,new,waxing" and A.litInOrder(tr) == 4 and not tr.outOfOrder
	end
	local count = 0
	for _ in pairs(squares) do
		count = count + 1
	end
	t.check(n == 8192 and #toSeal == 8 and samePath, string.format("8,192 settings: %d reach the seal, all on one path with the reliefs full, waning, new, waxing", #toSeal))
	t.check(newOut == 256 and waxOut == 1024, string.format("out of order: %d enter NEW (want 256), %d enter WAXING (want 1,024)", newOut, waxOut))
	t.check(doorHits == 0 and loops == 0 and walls == 8192 - 8, string.format("no beam on a players' door (%d), none loops (%d); every other setting ends at a wall (%d)", doorHits, loops, walls))
	t.check(count == 124, string.format("124 floor squares can carry light (%d)", count))

	local start = A.trace(A.WING.start)
	t.check(start.result == "wall" and start.last[1] == 5 and start.last[2] == 1 and table.concat(start.reliefs, ",") == "full" and not start.outOfOrder,
		string.format("the start settings: the light ends at FULL's north wall (%d,%d), only the full moon lit", start.last[1], start.last[2]))
	local solution = { a = "\\", b = "\\", c = "\\", d = "\\", e = "\\", f = "\\", g = "\\", h = "\\", i = "/", j = "/", k = "/", l = "/", m = "\\" }
	local sol = A.trace(solution)
	local RUNS = { { 4, 3, 8, 3 }, { 8, 3, 8, 5 }, { 8, 5, 13, 5 }, { 13, 5, 13, 8 }, { 13, 8, 15, 8 }, { 15, 8, 15, 13 }, { 15, 13, 17, 13 }, { 17, 13, 17, 15 }, { 17, 15, 6, 15 }, { 6, 15, 6, 17 }, { 6, 17, 1, 17 } }
	local runsOk = #sol.runs == #RUNS
	for i, r in ipairs(RUNS) do
		runsOk = runsOk and sol.runs[i] and sol.runs[i][1] == r[1] and sol.runs[i][2] == r[2] and sol.runs[i][3] == r[3] and sol.runs[i][4] == r[4]
	end
	t.check(sol.result == "seal" and runsOk, "the solution reaches the seal in the hero picture's eleven straight runs")
	-- the out-of-order lessons the design names: b "/" with c "/" sends the light into WAXING early; d "/" via l and m into NEW
	local early = {}
	for k, v in pairs(solution) do
		early[k] = v
	end
	early.b, early.c = "/", "/"
	local waxEarly = A.trace(early)
	for k, v in pairs(solution) do
		early[k] = v
	end
	early.d, early.l, early.m = "/", "/", "\\"
	local newEarly = A.trace(early)
	t.check(waxEarly.outOfOrder == "WAXING" and newEarly.outOfOrder == "NEW", string.format("the two traps: FULL's decoy into WAXING (%s), WANING's decoys into NEW (%s)", tostring(waxEarly.outOfOrder), tostring(newEarly.outOfOrder)))

	-- the model against the map
	for wing = 1, 3 do
		local problems = {}
		for y = 0, 20 do
			for x = 0, 20 do
				local c = A.ROAD.cell(x, y)
				local pos = A.wingPos(wing, { x, y })
				local tile = Tile(pos)
				local solid = tile and tile:hasFlag(TILESTATE_BLOCKSOLID)
				if c == "#" then
					if not solid then
						problems[#problems + 1] = string.format("wall %d,%d open", x, y)
					end
				elseif A.WING.mirrors[c] then
					if #A.itemsOn(pos, { 2453, 2454 }) == 0 then
						problems[#problems + 1] = "mirror " .. c
					end
				elseif A.ROAD.SLIT[c] then
					if #A.itemsOn(pos, { 9569, 9570 }) == 0 then
						problems[#problems + 1] = string.format("slit %d,%d", x, y)
					end
				elseif c == "@" then
					if #A.itemsOn(pos, { 9567, 9568 }) == 0 then
						problems[#problems + 1] = "seal"
					end
				elseif squares[x .. "," .. y] and solid then
					problems[#problems + 1] = string.format("beam square %d,%d blocked", x, y)
				end
				if A.ROAD.RELIEF[c] and #A.itemsOn(pos, { 543 }) == 0 then
					problems[#problems + 1] = "relief " .. c
				end
			end
		end
		t.check(#problems == 0, string.format("wing %d matches the grid (walls solid, beam squares free, mirrors, slits, reliefs, seal)%s", wing, #problems > 0 and (": " .. table.concat(problems, "; ")) or ""))
	end
	t.done()
end
