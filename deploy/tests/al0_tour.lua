-- C2 map chat (2026-10-05): the Hall of Phases walked in the Lunaris Client (the GM walk of C2's check list and the
-- website's screenshots). Run by deploy/maps/hall-of-phases/tour/run-tour.ps1, whose client logs in Bot Tester 8 and
-- takes a screenshot after every move of its character. This test moves that character, invisible (ghost mode),
-- through every view: pass 1 in full light (the character faces north: the client then lifts its ambient light to
-- full) over the named views and a cover of every walkable square (15 x 11 squares per view); pass 2 with
-- a light spell's light (8, white) over the named views, and the wing with the moon's road drawn as the design
-- describes it (mirrors set to the solution, the beam's distance effects, the reliefs glowing; put back after).
-- Each view is logged as "VIEW <n> <name> <x,y,z> <light>" (the runner names the screenshots by it). At the end the
-- character goes back where it was, visible, without the light.
local SEEDS = { { 33018, 33057, 11 }, { 33098, 33105, 12 }, { 33054, 33110, 12 }, { 33019, 33157, 12 }, { 33052, 33157, 12 }, { 33085, 33157, 12 } }
local WINGS = { { 33014, 33150 }, { 33047, 33150 }, { 33080, 33150 } }
local DOORS = { [9552] = true, [9561] = true, [9558] = true, [9567] = true }
local STEP = 2600 -- ms per view (the client shoots 1.6 s after the move)

local function named()
	local v = {
		{ "vestibule", 33018, 33053, 11 }, { "entry", 33032, 33053, 11 }, { "burial", 33050, 33052, 11 },
		{ "ossuary", 33085, 33050, 11 }, { "kennels", 33044, 33081, 11 }, { "dissection", 33074, 33080, 11 },
		{ "gallery", 33097, 33080, 11 }, { "upper_gate", 33099, 33103, 11 }, { "gate_hall", 33098, 33105, 12 },
		{ "inner_hall", 33081, 33104, 12 }, { "circle", 33054, 33106, 12 },
	}
	for i, o in ipairs(WINGS) do
		local x, y = o[1], o[2]
		v[#v + 1] = { "wing" .. i .. "_middle", x + 10, y + 10, 12 }
		v[#v + 1] = { "wing" .. i .. "_full", x + 5, y + 5, 12 }
		v[#v + 1] = { "wing" .. i .. "_waning", x + 15, y + 5, 12 }
		v[#v + 1] = { "wing" .. i .. "_new", x + 15, y + 15, 12 }
		v[#v + 1] = { "wing" .. i .. "_waxing", x + 5, y + 15, 12 }
	end
	return v
end

-- every walkable square of the reached regions (as al0_map: 8 directions, doors open), then views that cover them
local function cover(bot)
	local list = {}
	for _, s in ipairs(SEEDS) do
		local z = s[3]
		local seen, queue, head = { [s[1] * 100000 + s[2]] = true }, { { s[1], s[2] } }, 1
		while queue[head] do
			local x, y = queue[head][1], queue[head][2]
			head = head + 1
			for dx = -1, 1 do
				for dy = -1, 1 do
					local nx, ny = x + dx, y + dy
					local k = nx * 100000 + ny
					if not seen[k] then
						local tile = Tile(Position(nx, ny, z))
						local ok = false
						if tile and tile:getGround() then
							for id in pairs(DOORS) do
								ok = ok or tile:getItemById(id) ~= nil
							end
							ok = ok or tile:queryAdd(bot, FLAG_IGNOREBLOCKCREATURE) == RETURNVALUE_NOERROR
						end
						if ok then
							seen[k] = true
							queue[#queue + 1] = { nx, ny }
						end
					end
				end
			end
		end
		-- greedy: the first uncovered square (row by row) becomes a view's top-left part
		local squares = {}
		for k in pairs(seen) do
			squares[#squares + 1] = { math.floor(k / 100000), k % 100000 }
		end
		table.sort(squares, function(a, b)
			return a[2] < b[2] or (a[2] == b[2] and a[1] < b[1])
		end)
		local covered = {}
		for _, q in ipairs(squares) do
			if not covered[q[1] * 100000 + q[2]] then
				-- the view's middle: the walkable square nearest to 6 east and 4 south of it (the character must
				-- stand on a square of the region, and the first square must stay in view)
				local wx, wy = q[1] + 6, q[2] + 4
				local cx, cy, best = q[1], q[2], math.huge
				for _, c in ipairs(squares) do
					local d = (c[1] - wx) ^ 2 + (c[2] - wy) ^ 2
					if d < best and math.abs(c[1] - q[1]) <= 7 and math.abs(c[2] - q[2]) <= 5 then
						cx, cy, best = c[1], c[2], d
					end
				end
				for x = cx - 7, cx + 7 do
					for y = cy - 5, cy + 5 do
						covered[x * 100000 + y] = true
					end
				end
				list[#list + 1] = { string.format("cover_%d_%d_%d", cx, cy, z), cx, cy, z }
			end
		end
	end
	return list
end

-- the moon's road in wing 1 (design 3.8): the solution, and the straight runs of the beam (wing squares)
local SOLUTION = { a = "\\", b = "\\", d = "\\", e = "\\", f = "\\", g = "\\", h = "\\", i = "/", j = "/", k = "/" }
local LETTERS = { a = { 8, 3 }, b = { 8, 5 }, c = { 5, 5 }, d = { 13, 5 }, e = { 13, 8 }, f = { 15, 8 }, g = { 15, 13 }, h = { 17, 13 }, i = { 17, 15 },
	j = { 6, 15 }, k = { 6, 17 }, l = { 13, 2 }, m = { 17, 2 } }
local RUNS = { { 4, 3, 8, 3 }, { 8, 3, 8, 5 }, { 8, 5, 13, 5 }, { 13, 5, 13, 8 }, { 13, 8, 15, 8 }, { 15, 8, 15, 13 }, { 15, 13, 17, 13 },
	{ 17, 13, 17, 15 }, { 17, 15, 6, 15 }, { 6, 15, 6, 17 }, { 6, 17, 1, 17 } }
local RELIEFS = { { 6, 3 }, { 13, 7 }, { 14, 15 }, { 3, 17 } }
local MIRROR = { ["\\"] = 2453, ["/"] = 2454 }

return function(t)
	local bot = Player("Bot Tester 8")
	local tries = 0
	local function start(t)
		bot = Player("Bot Tester 8")
		if not bot then
			tries = tries + 1
			if tries > 90 then
				t.check(false, "Bot Tester 8 logged in through the client within 90 s")
				return t.done()
			end
			return t.after(1000, start)
		end
		t.check(true, "Bot Tester 8 is online (the client)")
		local home = bot:getPosition()
		local views = {}
		-- the website's pictures only (al0_tour_web.lua sets AL0_TOUR_WEB): the views the design's list asks for
		local web = rawget(_G, "AL0_TOUR_WEB") == true
		AL0_TOUR_WEB = nil
		if web then
			-- (each view's 11 rows include the north wall that carries the room's pictures and lamps)
			for _, v in ipairs({ { "web_vestibule", 33018, 33052, 11 }, { "web_inner_hall", 33081, 33102, 12 },
				{ "web_circle_mirrors", 33052, 33102, 12 }, { "web_drefia_seal", 33022, 32363, 10 },
				{ "web_burial", 33050, 33043, 11 }, { "web_kennels", 33038, 33079, 11 },
				{ "web_gallery", 33097, 33080, 11 }, { "web_gate_hall", 33098, 33103, 12 } }) do
				-- (a square apart: the client shoots after a move)
				views[#views + 1] = { v[1] .. "_full", v[2], v[3] + 1, v[4], 20 }
				views[#views + 1] = { v[1], v[2], v[3], v[4], 8 }
			end
		else
			for _, v in ipairs(named()) do
				views[#views + 1] = { v[1], v[2], v[3], v[4], 20 }
			end
			for _, v in ipairs(cover(bot)) do
				views[#views + 1] = { v[1], v[2], v[3], v[4], 20 }
			end
			for _, v in ipairs(named()) do
				views[#views + 1] = { v[1] .. "_lit", v[2], v[3], v[4], 8 }
			end
		end
		views[#views + 1] = { "hero_wing1_road", WINGS[1][1] + 11, WINGS[1][2] + 10, 12, 8, beam = true }
		views[#views + 1] = { "hero_wing1_road_dark", WINGS[1][1] + 11, WINGS[1][2] + 9, 12, 0, beam = true }
		views[#views + 1] = { "wing1_new_road_dark", WINGS[1][1] + 14, WINGS[1][2] + 14, 12, 0, beam = true }
		t.log(string.format("%d views, about %d s", #views, math.floor(#views * STEP / 1000)))

		-- invisible without ghost mode (the client draws a ghost as sparkles): the character looks like the empty
		-- item 2187 for the tour, its own outfit back at the end
		local outfit = bot:getOutfit()
		bot:setOutfit({ lookTypeEx = 2187 })
		local ox, oy = WINGS[1][1], WINGS[1][2]
		local beamOn = false
		-- the start setting (design 3.8: every mirror wrong except a and i), to put back afterwards
		local START = {}
		for letter, p in pairs(LETTERS) do
			local tile = Tile(Position(ox + p[1], oy + p[2], 12))
			local item = tile and (tile:getItemById(2453) or tile:getItemById(2454))
			START[letter] = item and item:getId()
		end
		local function restoreMirrors()
			for letter, p in pairs(LETTERS) do
				local tile = Tile(Position(ox + p[1], oy + p[2], 12))
				local item = tile and (tile:getItemById(2453) or tile:getItemById(2454))
				if item and START[letter] and item:getId() ~= START[letter] then
					item:transform(START[letter])
				end
			end
		end
		-- the beam: the design's distance effect along every straight run, and (so a still picture shows the road) a
		-- small blue light on every square of it
		local road = {}
		for _, r in ipairs(RUNS) do
			local dx, dy = r[3] > r[1] and 1 or (r[3] < r[1] and -1 or 0), r[4] > r[2] and 1 or (r[4] < r[2] and -1 or 0)
			local x, y = r[1], r[2]
			while true do
				road[#road + 1] = Position(ox + x, oy + y, 12)
				if x == r[3] and y == r[4] then
					break
				end
				x, y = x + dx, y + dy
			end
		end
		local function beam()
			if not beamOn then
				return
			end
			for _, r in ipairs(RUNS) do
				Position(ox + r[1], oy + r[2], 12):sendDistanceEffect(Position(ox + r[3], oy + r[4], 12), CONST_ANI_SMALLICE)
			end
			for _, p in ipairs(road) do
				p:sendMagicEffect(CONST_ME_ICEATTACK)
			end
			for _, p in ipairs(RELIEFS) do
				Position(ox + p[1], oy + p[2], 12):sendMagicEffect(CONST_ME_MAGIC_BLUE)
			end
			Position(ox + 1, oy + 17, 12):sendMagicEffect(CONST_ME_ICEAREA)
			addEvent(beam, 300)
		end

		local i = 0
		local function step(t)
			i = i + 1
			local b = Player("Bot Tester 8")
			if not b then
				-- (its outfit was saved as the empty item: put back in the database by the runner's clean-up)
				beamOn = false
				restoreMirrors()
				t.check(false, "Bot Tester 8 stayed online for the whole tour")
				return t.done()
			end
			if i > #views then
				beamOn = false
				restoreMirrors()
				b:removeCondition(CONDITION_LIGHT)
				b:setOutfit(outfit)
				b:teleportTo(home)
				t.check(b:getPosition() == home, string.format("the tour went through %d views and Bot Tester 8 is back home", #views))
				t.log("TOUR DONE")
				-- logged out and saved (the runner then closes the client; a killed client would leave it in the game)
				b:remove()
				return t.done()
			end
			local v = views[i]
			if v.beam and not beamOn then
				for letter, want in pairs(SOLUTION) do
					local p = LETTERS[letter]
					local tile = Tile(Position(ox + p[1], oy + p[2], 12))
					local item = tile and (tile:getItemById(2453) or tile:getItemById(2454))
					if item then
						item:transform(MIRROR[want])
					end
				end
				beamOn = true
				beam()
			end
			local light = Condition(CONDITION_LIGHT)
			light:setParameter(CONDITION_PARAM_LIGHT_LEVEL, v[5])
			light:setParameter(CONDITION_PARAM_LIGHT_COLOR, 215)
			light:setTicks(10 * 60 * 1000)
			b:removeCondition(CONDITION_LIGHT)
			if v[5] > 0 then
				b:addCondition(light)
			end
			local pos = Position(v[2], v[3], v[4])
			b:teleportTo(pos)
			-- the client's signal for full light (it cannot read a creature's light): facing north
			b:setDirection(v[5] >= 20 and DIRECTION_NORTH or DIRECTION_SOUTH)
			t.log(string.format("VIEW %d %s %d,%d,%d %d", i, v[1], pos.x, pos.y, pos.z, v[5]))
			t.after(STEP, step)
		end
		-- the client needs a moment in the world before the first view
		t.after(3000, step)
	end
	start(t)
end
