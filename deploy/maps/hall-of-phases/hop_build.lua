-- The Hall of Phases (The Almanac of the Dark Orders): the build of world/custom/lunaris-hall-of-phases.otbm in
-- Canary's Map Editor, run through the Lunaris Bridge (tools/rme-bridge). C2 map chat, 2026-10-05.
-- Design: deploy/quests/almanac-of-the-dark-orders.md (3.8 the moon's road, 7.3 the crypt); notes and every square:
-- deploy/quests/almanac-map-notes.md. Usage (from a bridge command): return loadfile("maps/hop/hop_build.lua")().build{...}
local L = loadfile("hop_lib.lua")()
local B = { L = L }

-- action ids (design 7.4)
B.AID = {
	gate = 41105, moonlightDown = 41106, statue = 41107, mirror = 41108, seal = 41109, lectern = 41110, lever = 41111,
	oneWay = 41112, doorOfPhases = 41113, innerExit = 41114, circleMirror = { 41115, 41116, 41117, 41118 },
	kennel = 41119, relief = 41127, slit = 41128, moonlightUp = 41130, wayOut = 41131,
	circleExit = 41132, wingExit = 41133, -- ours (spare ids of the block): the binding circle's and a wing's way out
}

-- items
B.ID = {
	statueBase = 43496, statueTop = 43495, blocker = 2187, relief = 543,
	mirrorBack = 2453, mirrorFwd = 2454, -- "\" and "/" (design 3.8: C2 decides; notes 3.2)
	-- every moonlight and way out: a pale mist (21463, light 2/173), NOT a teleport item (1949 and the mystic
	-- flames 775/1959 are teleports in items.xml: without a destination Canary would warn on every step and move
	-- players regardless of the quest's conditions). C3's step-in scripts (by action id) do the moving
	forcefield = 21463,
	crescentH = 50688, crescentV = 50689, -- hanging crescent moons (light 6/179), for north (h) and west (v) walls
	glintH = 43728, glintV = 43741, -- Oskayaat's small glints (light 4/179)
	whiteMarble = 409,
}

-- the wing grid of design 3.8, exactly (x east 0-20, y south 0-20)
B.WING = {
	"#####################",
	"#.........#.........#",
	"#.SS......#..l...m..#",
	"#.SS..F.a.#.........#",
	"#.........#.........#",
	"#....c..b.>..d......#",
	"#.........#.........#",
	"#.........#..W......#",
	"#.........#..e.f....#",
	"#.........#.........#",
	"#####v#########v#v###",
	"#.........#.........#",
	"#.........#.........#",
	"#.........#....g.h..#",
	"#.........#.........#",
	"#.....j...<...N..i..#",
	"#.........#.........#",
	"@..X..k...#.........#",
	"#.........#.........#",
	"#.........#.........#",
	"#####################",
}
B.DOORS = { { 10, 9 }, { 18, 10 }, { 10, 12 }, { 8, 10 } }
-- start settings (design 3.8): every mirror wrong except a and i; decoys c "\", l "/", m "\"
B.MIRROR_START = { a = "\\", b = "/", c = "\\", d = "/", e = "/", f = "/", g = "/", h = "/", i = "/", j = "\\", k = "\\",
	l = "/", m = "\\" }
B.WINGS = { { 33014, 33150 }, { 33047, 33150 }, { 33080, 33150 } } -- origins (wing square 0,0)

local function isDoor(x, y)
	for _, d in ipairs(B.DOORS) do
		if d[1] == x and d[2] == y then return true end
	end
	return false
end

-- every wing square a beam can cross, over all 8,192 mirror settings (the design's tracer, as
-- beam-squares.php): decoration stays off these squares so the light paths stay readable
function B.beamSquares()
	if B._beam then return B._beam end
	local g = B.WING
	local function at(x, y) return g[y + 1]:sub(x + 1, x + 1) end
	local mirrors = {}
	for y = 0, 20 do
		for x = 0, 20 do
			local c = at(x, y)
			if c:match("[a-m]") then mirrors[c] = true end
		end
	end
	local letters = {}
	for l in pairs(mirrors) do letters[#letters + 1] = l end
	table.sort(letters)
	local seen = {}
	for s = 0, (1 << #letters) - 1 do
		local set = {}
		for i, l in ipairs(letters) do set[l] = ((s >> (i - 1)) & 1) == 1 and "\\" or "/" end
		local x, y, dx, dy = 4, 3, 1, 0
		for _ = 1, 400 do
			local c = at(x, y)
			if c == "#" or c == "@" then break end
			seen[x * 100 + y] = true
			if set[c] then
				if set[c] == "/" then dx, dy = -dy, -dx else dx, dy = dy, dx end
			end
			x, y = x + dx, y + dy
		end
	end
	B._beam = seen
	return seen
end
local function onBeam(x, y) return B.beamSquares()[x * 100 + y] == true end

-- decoration of one wing: Drefia's floor patterns, dust, cobwebs and star charts, never on a beam square
function B.wingDecor(ox, oy)
	local z = 12
	local function free(x, y)
		local ch = B.WING[y + 1]:sub(x + 1, x + 1)
		return ch == "." and not onBeam(x, y)
	end
	-- pillars mid-wall on the outer walls (Drefia's rhythm)
	for _, p in ipairs({ { 5, 0 }, { 15, 0 }, { 0, 5 }, { 20, 5 }, { 20, 15 }, { 5, 20 }, { 15, 20 } }) do
		L.cell(ox + p[1], oy + p[2], z).wopt.pillar = true
	end
	-- a 3x3 terracotta rug under each relief, edged in Drefia's cobblestone (the medallion stays in its middle)
	for wy, row in ipairs(B.WING) do
		for wx = 1, #row do
			local ch = row:sub(wx, wx)
			if ch == "W" or ch == "N" or ch == "X" then -- (the full moon's relief lies on the dais)
				local x, y = wx - 1, wy - 1
				for dy = -1, 1 do
					for dx = -1, 1 do
						if not (dx == 0 and dy == 0) then
							local c = L.cell(ox + x + dx, oy + y + dy, z)
							if c and c.kind == "floor" then
								c.g = L.pick({ 17544, 17544, 17544, 17545, 17545, 17546, 17547 }, c.x, c.y, z, 11)
								c.patch = "terracotta"
							end
						end
					end
				end
				L.cell(ox + x, oy + y, z).patch = "terracotta"
			end
		end
	end
	-- the dais counts as a patch too (white marble and the full moon's relief, edged the same way)
	for y = 1, 4 do
		for x = 1, 7 do
			local c = L.cell(ox + x, oy + y, z)
			if c.kind == "floor" and (c.g == B.ID.whiteMarble or c.g == B.ID.relief) then c.patch = "dais" end
		end
	end
	-- dust in the corners and along some walls (small debris patches)
	for _, p in ipairs({ { 9, 9 }, { 19, 9 }, { 19, 1 }, { 11, 19 }, { 19, 19 }, { 1, 19 }, { 9, 11 }, { 4, 9 }, { 16, 19 }, { 12, 11 } }) do
		if free(p[1], p[2]) then L.cell(ox + p[1], oy + p[2], z).debris = true end
	end
	-- cobwebs in corners (2699-2701, walkable)
	for _, p in ipairs({ { 9, 1, 2700 }, { 19, 1, 2699 }, { 19, 19, 2701 }, { 11, 19, 2700 }, { 1, 19, 2699 }, { 11, 11, 2701 } }) do
		if free(p[1], p[2]) then L.item(ox + p[1], oy + p[2], z, p[3]) end
	end
	-- star charts: a celestial map on FULL's north wall and its west wall (CipSoft's two-square pictures: 752+753
	-- side by side on a north wall, 754 above 755 on a west wall), a chalk board in WANING (853 above 854, on the
	-- dividing wall's east face)
	L.item(ox + 7, oy + 0, z, 752)
	L.item(ox + 8, oy + 0, z, 753)
	L.item(ox + 0, oy + 1, z, 754)
	L.item(ox + 0, oy + 2, z, 755)
	L.item(ox + 10, oy + 2, z, 853)
	L.item(ox + 10, oy + 3, z, 854)
	-- old bones in the dark of NEW
	for _, p in ipairs({ { 12, 18, 12198 }, { 18, 16, 3133 } }) do
		if free(p[1], p[2]) then L.item(ox + p[1], oy + p[2], z, p[3]) end
	end
end

-- one wing at origin (ox, oy) on z12, its open floor above on z11
function B.wing(ox, oy)
	local z = 12
	for wy, row in ipairs(B.WING) do
		local y = wy - 1
		for wx = 1, #row do
			local x = wx - 1
			local ch = row:sub(wx, wx)
			local X, Y = ox + x, oy + y
			if ch == "#" or ch == "v" or ch == ">" or ch == "<" or ch == "@" then
				local opts = {}
				if ch == "v" or ch == ">" or ch == "<" then
					opts.window = true
					opts.aid = B.AID.slit
				elseif ch == "@" then
					opts.door = "questDoor"
					opts.aid = B.AID.seal
				elseif isDoor(x, y) then
					opts.door = "door"
				end
				L.wall(X, Y, z, "lime", opts)
			else
				L.floor(X, Y, z)
				if ch == "F" or ch == "W" or ch == "N" or ch == "X" then
					local c = L.floor(X, Y, z, B.ID.relief)
					c.gaid = B.AID.relief
				elseif ch:match("%l") then
					local id = B.MIRROR_START[ch] == "/" and B.ID.mirrorFwd or B.ID.mirrorBack
					L.item(X, Y, z, id, { aid = B.AID.mirror })
				end
			end
		end
	end
	-- the statue: base at (3,3), its picture over (2,2)-(3,3); the other three squares are blocked invisibly
	L.item(ox + 3, oy + 3, z, B.ID.statueBase, { aid = B.AID.statue })
	for _, p in ipairs({ { 2, 2 }, { 3, 2 }, { 2, 3 } }) do L.item(ox + p[1], oy + p[2], z, B.ID.blocker) end
	-- the floor above: open over the wing (no ground), the statue's top above its base
	L.item(ox + 3, oy + 3, z - 1, B.ID.statueTop)
	-- moonlight: FULL bright around the statue, WANING dim, NEW none, WAXING one glint (light passes walls in
	-- Tibia: every lamp here is more than its radius away from the NEW chamber)
	L.item(ox + 4, oy + 0, z, B.ID.crescentH)
	L.item(ox + 0, oy + 4, z, B.ID.crescentV)
	L.item(ox + 1, oy + 0, z, B.ID.glintH)
	L.item(ox + 0, oy + 7, z, B.ID.glintV)
	L.item(ox + 12, oy + 0, z, B.ID.glintH)
	L.item(ox + 18, oy + 0, z, B.ID.glintH)
	L.item(ox + 0, oy + 13, z, B.ID.glintV)
	-- a moonlit dais of white marble from the statue to the full moon's relief (the beam's first stretch)
	for y = 1, 4 do
		for x = 1, 7 do
			local c = L.cell(ox + x, oy + y, z)
			if c.g == L.MARBLE then c.g = B.ID.whiteMarble end
		end
	end
	-- the way back to the gate (ours: aid 41133) in FULL's south-west corner, clear of every beam
	L.item(ox + 1, oy + 9, z, B.ID.forcefield, { aid = B.AID.wingExit })
	-- behind the seal (0,17): a passage west to the one-way forcefield into the inner hall
	for i = 1, 3 do
		L.floor(ox - i, oy + 17, z)
		L.wall(ox - i, oy + 16, z, "lime")
		L.wall(ox - i, oy + 18, z, "lime")
	end
	L.wall(ox - 4, oy + 16, z, "lime")
	L.wall(ox - 4, oy + 17, z, "lime")
	L.wall(ox - 4, oy + 18, z, "lime")
	L.item(ox - 3, oy + 17, z, B.ID.forcefield, { aid = B.AID.oneWay })
end

-- rooms ------------------------------------------------------------------------------------------------------------
-- a rectangular room: walls of family fam on the outline (x1..x2, y1..y2 inclusive), marble inside; opts.pz
function B.room(x1, y1, x2, y2, z, fam, opts)
	opts = opts or {}
	for y = y1, y2 do
		for x = x1, x2 do
			if x == x1 or x == x2 or y == y1 or y == y2 then
				local c = L.cell(x, y, z)
				if not (c and c.kind == "floor") then L.wall(x, y, z, fam) end
			else
				L.floor(x, y, z, opts.ground)
				if opts.pz then L.pz(x, y, z) end
			end
		end
	end
end
-- a patch of ground inside a room (terracotta by default), edged with Drefia's cobblestone at the end
function B.patch(x1, y1, x2, y2, z, kind)
	for y = y1, y2 do
		for x = x1, x2 do
			local c = L.cell(x, y, z)
			if c and c.kind == "floor" then
				if kind == "dais" then
					c.g = B.ID.whiteMarble
				else
					c.g = L.pick({ 17544, 17544, 17544, 17545, 17545, 17546, 17547 }, x, y, z, 11)
				end
				c.patch = kind or "terracotta"
			end
		end
	end
end
function B.setWall(x, y, z, opts)
	local c = L.cell(x, y, z)
	if not c or c.kind ~= "wall" or not c.wopt then return c end -- (an opening carved there)
	for k2, v in pairs(opts) do c.wopt[k2] = v end
	return c
end
-- pillars every `step` squares along the straight parts of a room's outline
function B.pillarRhythm(x1, y1, x2, y2, z, step)
	for x = x1 + step, x2 - 1, step do
		B.setWall(x, y1, z, { pillar = true })
		B.setWall(x, y2, z, { pillar = true })
	end
	for y = y1 + step, y2 - 1, step do
		B.setWall(x1, y, z, { pillar = true })
		B.setWall(x2, y, z, { pillar = true })
	end
end

-- the lower gate hall (z12): the Gate of Phases, the hunters' stairs, the Door of Phases, the moonlight back up
B.GATE = { x1 = 33089, y1 = 33098, x2 = 33107, y2 = 33112 }
function B.gateHall()
	local z, g = 12, B.GATE
	B.room(g.x1, g.y1, g.x2, g.y2, z, "lime", { pz = true })
	B.pillarRhythm(g.x1, g.y1, g.x2, g.y2, z, 6)
	local cx = g.x1 + 9 -- 33098
	-- the Gate of Phases: a stretch of black granite (the tomb walls' dark stone) in the north wall, four
	-- moons hanging above five worn stones; the middle piece carries the gate's action id
	for x = cx - 3, cx + 3 do
		local c = B.setWall(x, g.y1, z, {})
		c.fam = "tomb"
	end
	B.setWall(cx - 3, g.y1, z, { pillar = true, pillarId = 11889 })
	B.setWall(cx + 3, g.y1, z, { pillar = true, pillarId = 11888 })
	B.setWall(cx, g.y1, z, { aid = B.AID.gate })
	for _, x in ipairs({ cx - 2, cx - 1, cx + 1, cx + 2 }) do L.item(x, g.y1, z, B.ID.crescentH) end
	for x = cx - 2, cx + 2 do
		local c = L.floor(x, g.y1 + 1, z, 28471) -- slab
		c.pz = true
	end
	-- the hunters' stairs up to the upper gate hall (CipSoft's pair: stairs 4824 above, 1947 here)
	for _, x in ipairs({ g.x2 - 3, g.x2 - 2 }) do L.item(x, g.y1 + 1, z, 1947) end
	-- the Door of Phases in the west wall (into the inner hall): a limestone quest door
	B.setWall(g.x1, g.y1 + 7, z, { door = "questDoor", aid = B.AID.doorOfPhases })
	-- the moonlight back up to the vestibule (41130), in the south-west corner, a glint either side of it on the
	-- west wall (between the pillars 33105, 33109 and 33110); arrivals land beside it
	L.item(g.x1 + 2, g.y2 - 3, z, B.ID.forcefield, { aid = B.AID.moonlightUp })
	L.item(g.x1, g.y2 - 5, z, B.ID.glintV)
	L.item(g.x1, g.y2 - 1, z, B.ID.glintV)
	-- Drefia's terracotta cross: from the gate's stones south, and from the Door of Phases east
	B.patch(cx - 1, g.y1 + 2, cx + 1, g.y2 - 1, z)
	B.patch(g.x1 + 1, g.y1 + 6, g.x2 - 1, g.y1 + 8, z)
	-- hyaena statues of the House of Howls by the gate, coal basins by the stairs (warm light)
	L.item(cx - 4, g.y1 + 1, z, 12465)
	L.item(cx + 4, g.y1 + 1, z, 12466)
	L.item(g.x2 - 1, g.y1 + 3, z, 2111)
	L.item(g.x2 - 4, g.y1 + 3, z, 2111)
	-- someone came this far before and the gate never opened for them
	L.item(cx - 3, g.y1 + 2, z, 3133)
	-- centuries unopened: cobwebs in the corners (2699 hangs in a north-west corner, 2700 under a north wall), dust
	L.item(g.x1 + 1, g.y1 + 1, z, 2699)
	L.item(g.x2 - 1, g.y1 + 1, z, 2700)
	L.item(g.x1 + 1, g.y2 - 1, z, 2701)
	for _, p in ipairs({ { g.x1 + 3, g.y1 + 3 }, { g.x2 - 2, g.y2 - 2 }, { g.x1 + 5, g.y2 - 1 } }) do
		L.cell(p[1], p[2], z).debris = true
	end
end

-- the inner hall (z12): the lectern with the almanac, the lever and its five squares, the arrivals
B.INNER = { x1 = 33073, y1 = 33097, x2 = 33089, y2 = 33113 }
function B.innerHall()
	local z, h = 12, B.INNER
	B.room(h.x1, h.y1, h.x2, h.y2, z, "lime")
	B.pillarRhythm(h.x1, h.y1, h.x2, h.y2, z, 4)
	local cx = h.x1 + 8 -- 33081
	-- the lectern: a stone block with the almanac on it (as the Lion Sanctum's book), on a dais of moonlight
	B.patch(cx - 2, h.y1 + 2, cx + 2, h.y1 + 4, z, "dais")
	L.item(cx, h.y1 + 3, z, 3522, { aid = B.AID.lectern })
	L.item(cx, h.y1 + 3, z, 11440, { aid = B.AID.lectern })
	L.item(cx - 2, h.y1 + 3, z, 9100) -- pale mystic flames (9100: not a teleport): "chained in moonlight"
	L.item(cx + 2, h.y1 + 3, z, 9100)
	L.item(cx - 1, h.y1, z, B.ID.crescentH)
	L.item(cx + 1, h.y1, z, B.ID.crescentH)
	-- the lever in the south-west, its five squares east of it (skull slabs)
	L.item(h.x1 + 1, h.y2 - 3, z, 2772, { aid = B.AID.lever })
	for i = 1, 5 do L.floor(h.x1 + 1 + i, h.y2 - 3, z, 28473) end
	-- the wings' one-way forcefields arrive in the south (no object), the exit to the gate hall in the south-east
	L.item(h.x2 - 1, h.y2 - 1, z, B.ID.forcefield, { aid = B.AID.innerExit })
	-- Drefia's terracotta cross: north-south from the lectern's dais to the arrivals, east-west from the Door of
	-- Phases across the hall
	B.patch(cx - 1, h.y1 + 5, cx + 1, h.y2 - 1, z)
	B.patch(h.x1 + 2, h.y1 + 7, h.x2 - 1, h.y1 + 9, z)
	-- light, pale blue as the design asks: wall lamps with a cold blue flame (8931 on the north wall, 8929 on the
	-- west wall; light 5, colour 107), between the pillars (33077, 33081, 33085 north; 33101, 33105, 33109 west)
	L.item(h.x1 + 2, h.y1, z, 8931)
	L.item(h.x2 - 2, h.y1, z, 8931)
	L.item(h.x1, h.y1 + 6, z, 8929)
	L.item(h.x1, h.y1 + 10, z, 8929)
	-- the almanac's keepers left their records: bookcases against the north wall either side of the dais (2435-2437
	-- face south), clear of the lectern, the cross and the arrivals
	for _, p in ipairs({ { h.x1 + 1, 2435 }, { h.x1 + 2, 2437 }, { h.x2 - 2, 2436 }, { h.x2 - 1, 2435 } }) do
		L.item(p[1], h.y1 + 1, z, p[2])
	end
	-- one of them never left: a keeper's skeleton by the east shelves, loose pages by the west ones
	L.item(h.x2 - 3, h.y1 + 1, z, 217)
	L.item(h.x1 + 3, h.y1 + 1, z, 11961)
	L.item(h.x1 + 1, h.y1 + 2, z, 11967)
end

-- the binding circle (z12): BossLever's room, 17 x 17 inside, room for a boss up to 2x2 at its centre
B.CIRCLE = { x1 = 33045, y1 = 33097, x2 = 33063, y2 = 33115 }
function B.bindingCircle()
	local z, r = 12, B.CIRCLE
	B.room(r.x1, r.y1, r.x2, r.y2, z, "tomb")
	B.pillarRhythm(r.x1, r.y1, r.x2, r.y2, z, 4)
	local cx, cy = r.x1 + 9, r.y1 + 9 -- 33054, 33106
	-- four wall mirrors pouring moonlight: two on the north wall (8667), two on the west wall (8689), a glint
	-- with each for the light behind the glass
	local m = {
		{ cx - 4, r.y1, 8667, B.ID.glintH, B.AID.circleMirror[1] },
		{ cx + 4, r.y1, 8667, B.ID.glintH, B.AID.circleMirror[2] },
		{ r.x1, cy - 4, 8689, B.ID.glintV, B.AID.circleMirror[3] },
		{ r.x1, cy + 4, 8689, B.ID.glintV, B.AID.circleMirror[4] },
	}
	for _, p in ipairs(m) do
		B.setWall(p[1], p[2], z, { pillar = false })
		L.item(p[1], p[2], z, p[3], { aid = p[5] })
		L.item(p[1], p[2], z, p[4])
	end
	-- the circle: "lines of silver run through the stone and gather at its centre": a ring of grey stone tiles
	-- (429) and four lines from the walls to it, thin on the black marble (no edging)
	local function silver(i, j)
		local c = L.cell(i, j, z)
		if c and c.kind == "floor" and not c.patch then c.g = 429 end
	end
	for j = cy - 5, cy + 5 do
		for i = cx - 5, cx + 5 do
			local d = (i - cx) * (i - cx) + (j - cy) * (j - cy)
			if d >= 16 and d <= 26 then silver(i, j) end
		end
	end
	for k = 6, 8 do
		silver(cx, cy - k)
		silver(cx, cy + k)
		silver(cx - k, cy)
		silver(cx + k, cy)
	end
	-- the centre: the moon half of the Lion Sanctum's mosaic (the boss stands on it), its 3x3 kept clear for
	-- a boss up to 2x2 squares
	local c1 = L.floor(cx, cy - 1, z, 34001)
	c1.patch = "moon"
	local c2 = L.floor(cx, cy, z, 34003)
	c2.patch = "moon"
	-- four kennels in the corners: 2 x 2 cages behind iron bars (the bound pack comes out in front of them)
	local kennels = { { r.x1 + 1, r.y1 + 1, 1, 1 }, { r.x2 - 1, r.y1 + 1, -1, 1 }, { r.x1 + 1, r.y2 - 1, 1, -1 }, { r.x2 - 1, r.y2 - 1, -1, -1 } }
	for n, k in ipairs(kennels) do
		local kx, ky, dx, dy = k[1], k[2], k[3], k[4]
		-- the cage floor: straw, gnawed remains and old blood; unreachable
		for j = 0, 1 do
			for i = 0, 1 do
				local x, y = kx + i * dx, ky + j * dy
				-- (the full straw 5484: the partial piles 5486-5489 leave the black floor showing like holes)
				L.item(x, y, z, 5484)
				L.item(x, y, z, B.ID.blocker)
			end
		end
		L.item(kx, ky, z, (n % 2 == 1) and 3133 or 6396)
		L.item(kx + dx, ky + dy, z, (n % 2 == 1) and 8817 or 8816)
		-- bars on the cage's open sides: horizontal bars 2185 on the row, vertical 2184 on the column, and the corner
		-- as CipSoft joins bars (main map, 116 corners): both pieces at a south-east corner, the horizontal one at a
		-- north-east, the vertical one at a south-west, nothing at a north-west (the two runs meet there)
		local barRow = ky + 2 * dy
		local barCol = kx + 2 * dx
		for i = 0, 1 do
			L.item(kx + i * dx, barRow, z, 2185, { aid = B.AID.kennel })
		end
		for j = 0, 1 do
			L.item(barCol, ky + j * dy, z, 2184, { aid = B.AID.kennel })
		end
		-- (the column runs north of the corner: a vertical piece there; the row runs west of it: a horizontal piece)
		if dy == 1 then L.item(barCol, barRow, z, 2184, { aid = B.AID.kennel }) end
		if dx == 1 then L.item(barCol, barRow, z, 2185, { aid = B.AID.kennel }) end
		-- the pack's trail: blood where they run out towards the circle
		L.item(barCol + dx, barRow + dy, z, (n % 2 == 1) and 2697 or 2698)
		L.item(barCol + 2 * dx, barRow + 2 * dy, z, (n % 2 == 1) and 8816 or 8817)
	end
	-- chains anchoring the silver lines where they meet the north and the west wall (the walls players see)
	L.item(cx, r.y1, z, 5483)
	L.item(r.x1, cy, z, 5482)
	-- the way out (ours: 41132) by the south wall
	L.item(cx, r.y2 - 1, z, B.ID.forcefield, { aid = B.AID.circleExit })
end

-- the vestibule (z11): arrival from Drefia's four fires, Antaly's shade, Antirra's star study, the moonlight down
B.VEST = { x1 = 33010, y1 = 33046, x2 = 33026, y2 = 33060 }
function B.vestibule()
	local z, v = 11, B.VEST
	B.room(v.x1, v.y1, v.x2, v.y2, z, "lime", { pz = true })
	B.pillarRhythm(v.x1, v.y1, v.x2, v.y2, z, 4)
	local cx = v.x1 + 8 -- 33018
	-- the way out to the ritual room (41131): a pale forcefield in the south, the arrival above it
	L.item(cx, v.y2 - 1, z, B.ID.forcefield, { aid = B.AID.wayOut })
	B.patch(cx - 1, v.y2 - 4, cx + 1, v.y2 - 2, z, "dais")
	-- the moonlight down to the Gate of Phases (41106) in the north-east corner, a glint either side above it
	L.item(v.x2 - 2, v.y1 + 2, z, B.ID.forcefield, { aid = B.AID.moonlightDown })
	L.item(v.x2 - 3, v.y1, z, B.ID.glintH)
	L.item(v.x2 - 1, v.y1, z, B.ID.glintH)
	-- the door east into the catacombs (the hunters' way)
	B.setWall(v.x2, v.y1 + 7, z, { door = "door" })
	-- Antirra's star study along the west and north walls (as Drefia's own, one floor up): telescope, astro
	-- clock, armillary sphere, desks with papers, celestial maps (two squares each), a blackboard; the wall
	-- pictures sit between the pillars (33014, 33018, 33022 north; 33050, 33054, 33058 west)
	L.item(v.x1 + 3, v.y1 + 3, z, 750)
	L.item(v.x1 + 6, v.y1 + 2, z, 751)
	L.item(v.x1 + 9, v.y1 + 2, z, 850)
	L.item(v.x1, v.y1 + 5, z, 754)
	L.item(v.x1, v.y1 + 6, z, 755)
	L.item(v.x1 + 2, v.y1, z, 752)
	L.item(v.x1 + 3, v.y1, z, 753)
	L.item(v.x1 + 5, v.y1, z, 2597)
	L.item(v.x1 + 1, v.y1 + 7, z, 2345)
	L.item(v.x1 + 1, v.y1 + 7, z, 11961)
	L.item(v.x1 + 1, v.y1 + 8, z, 2345)
	L.item(v.x1 + 1, v.y1 + 9, z, 2345)
	L.item(v.x1 + 1, v.y1 + 9, z, 11967)
	-- her tables of the moon: two bookcases against the west wall (2438/2439 face east), beside the telescope
	L.item(v.x1 + 1, v.y1 + 2, z, 2438)
	L.item(v.x1 + 1, v.y1 + 3, z, 2439)
	-- Drefia's warm lamps (2910 on north walls, 2908 on west walls: hangings only show on walls facing the room),
	-- either side of the middle pillar
	L.item(v.x1 + 6, v.y1, z, 2910)
	L.item(v.x1 + 10, v.y1, z, 2910)
	L.item(v.x1, v.y1 + 10, z, 2908)
	-- a terracotta runner from the arrival to the door and the moonlight
	B.patch(cx - 1, v.y1 + 6, v.x2 - 1, v.y1 + 8, z)
end

-- the catacombs (z11) --------------------------------------------------------------------------------------------
-- opens a passage: floor over the given rectangle, walls included
function B.carve(x1, y1, x2, y2, z, ground)
	for y = y1, y2 do
		for x = x1, x2 do
			local c = L.cell(x, y, z, true)
			c.kind = "floor"
			c.g = ground or L.MARBLE
			c.wopt = nil
			c.fam = nil
		end
	end
end

B.CATA = {
	entry = { 33026, 33051, 33038, 33055 },
	burial = { 33038, 33038, 33062, 33066 },
	ossuary = { 33066, 33038, 33104, 33062 },
	kennels = { 33030, 33070, 33058, 33094 },
	dissection = { 33062, 33068, 33086, 33094 },
	gallery = { 33088, 33066, 33106, 33097 },
	upperGate = { 33091, 33097, 33107, 33109 },
}
-- planned spawn squares (C3 fills the monster file once the creatures exist): collected while building
B.SPAWNS = {}
local function spawn(x, y, kind) table.insert(B.SPAWNS, { x = x, y = y, z = 11, kind = kind }) end

function B.catacombs()
	local z, C = 11, B.CATA
	for _, name in ipairs({ "entry", "burial", "ossuary", "kennels", "dissection", "gallery", "upperGate" }) do
		local r = C[name]
		B.room(r[1], r[2], r[3], r[4], z, "tomb")
	end
	-- passages between the rooms (3 squares wide, the wall ends become pillars)
	B.carve(33038, 33052, 33038, 33054, z) -- entry -> burial gallery
	B.carve(33062, 33044, 33066, 33046, z) -- burial -> ossuary
	B.carve(33042, 33066, 33044, 33070, z) -- burial -> kennels (the sand fall)
	B.carve(33058, 33079, 33062, 33081, z) -- kennels -> dissection hall (in place of the east side's third cage)
	B.carve(33094, 33062, 33096, 33066, z) -- ossuary -> gallery
	B.carve(33086, 33079, 33088, 33081, z) -- dissection hall -> gallery (in line with the kennels' passage)
	B.carve(33097, 33097, 33099, 33097, z) -- gallery -> upper gate hall
	-- the passages' side walls (where the carve ran through open fill)
	local function sideWalls(x1, y1, x2, y2, horizontal)
		if horizontal then
			for x = x1, x2 do
				for _, y in ipairs({ y1 - 1, y2 + 1 }) do
					local c = L.cell(x, y, z)
					if not c or c.kind ~= "floor" then L.wall(x, y, z, "tomb") end
				end
			end
		else
			for y = y1, y2 do
				for _, x in ipairs({ x1 - 1, x2 + 1 }) do
					local c = L.cell(x, y, z)
					if not c or c.kind ~= "floor" then L.wall(x, y, z, "tomb") end
				end
			end
		end
	end
	sideWalls(33062, 33044, 33066, 33046, true)
	sideWalls(33042, 33066, 33044, 33070, false)
	sideWalls(33058, 33079, 33062, 33081, true)
	sideWalls(33094, 33062, 33096, 33066, false)
	sideWalls(33086, 33079, 33088, 33081, true)
	B.burialGallery()
	B.ossuary()
	B.kennels()
	B.dissectionHall()
	B.gallery()
	B.upperGateHall()
	B.entryCorridor()
end

function B.entryCorridor()
	local z = 11
	L.item(33030, 33051, z, 2910)
	L.item(33035, 33051, z, 2910)
	for _, p in ipairs({ { 33029, 33054 }, { 33036, 33052 } }) do L.cell(p[1], p[2], z).debris = true end
	L.item(33037, 33054, z, 2700)
end

-- the burial gallery: a cloister round a block of tombs, coffins in niches along the outer walls
function B.burialGallery()
	local z = 11
	local x1, y1, x2, y2 = 33038, 33038, 33062, 33066
	B.pillarRhythm(x1, y1, x2, y2, z, 4)
	-- the sealed mausoleum in the middle: no way in; over its bone-carved walls one sees rows of stone coffins
	-- (CipSoft's two-square coffin: 1983 the head to the north, 1984 the foot) and the glow of candles
	local bx1, by1, bx2, by2 = 33046, 33046, 33054, 33058
	for y = by1, by2 do
		for x = bx1, bx2 do
			if x == bx1 or x == bx2 or y == by1 or y == by2 then
				L.wall(x, y, z, "tomb", { deco = (x + y) % 3 == 0 })
			else
				L.floor(x, y, z)
			end
		end
	end
	B.pillarRhythm(bx1, by1, bx2, by2, z, 4)
	for _, x in ipairs({ bx1 + 2, bx1 + 4, bx1 + 6 }) do
		for _, y in ipairs({ by1 + 2, by1 + 5, by1 + 8 }) do
			L.item(x, y, z, 1983)
			L.item(x, y + 1, z, 1984)
		end
	end
	L.item(bx1 + 4, by1 + 4, z, 19038)
	L.item(bx1 + 4, by1 + 7, z, 19039)
	L.item(bx1 + 1, by1 + 1, z, 2699)
	L.item(bx2 - 1, by2 - 1, z, 2701)
	L.cell(bx1 + 3, by2 - 2, z).debris = true
	-- coffins set into the walls the walkways face (CipSoft's crypts put the sarcophagus on the wall square itself:
	-- 205 closed / 210 open on north walls, 206 closed / 209 open on west walls): the outer north and west walls,
	-- the mausoleum's south and east walls, one per bay between the pillars; dripping candles at the foot of some
	-- (the only light here: the dead need no lamps)
	local function coffin(x, y, id, candle)
		B.setWall(x, y, z, { deco = false })
		L.item(x, y, z, id)
		if candle then L.item(candle[1], candle[2], z, candle[3]) end
	end
	for i, x in ipairs({ 33040, 33044, 33048, 33052, 33056, 33060 }) do
		coffin(x, y1, (i % 3 == 0) and 210 or 205, (i % 2 == 0) and { x, y1 + 1, 19177 } or nil)
	end
	for i, y in ipairs({ 33040, 33044, 33048, 33060, 33064 }) do -- (the entry passage at 33052-33054)
		coffin(x1, y, (i % 3 == 0) and 209 or 206, (i % 2 == 1) and { x1 + 1, y, 19178 } or nil)
	end
	for i, x in ipairs({ 33048, 33052 }) do coffin(x, by2, (i == 2) and 210 or 205) end
	for i, y in ipairs({ 33048, 33052, 33056 }) do coffin(bx2, y, (i == 2) and 209 or 206) end
	-- cobwebs, dust, bones
	for _, p in ipairs({ { x1 + 1, y1 + 1, 2699 }, { x2 - 1, y1 + 1, 2700 }, { x1 + 1, y2 - 1, 2701 }, { x2 - 1, y2 - 1, 2700 } }) do
		L.item(p[1], p[2], z, p[3])
	end
	for _, p in ipairs({ { 33042, 33042 }, { 33058, 33050 }, { 33043, 33061 }, { 33057, 33063 }, { 33050, 33041 }, { 33041, 33058 } }) do
		L.cell(p[1], p[2], z).debris = true
	end
	for _, p in ipairs({ { 33044, 33044, 6395 }, { 33057, 33045, 3133 }, { 33043, 33060, 6397 }, { 33059, 33061, 212 } }) do
		L.item(p[1], p[2], z, p[3])
	end
	-- spawns: werehyaenas and their shamans prowl the cloister
	for _, p in ipairs({ { 33042, 33043, "w" }, { 33050, 33042, "s" }, { 33058, 33043, "w" }, { 33059, 33052, "k" },
		{ 33058, 33061, "w" }, { 33050, 33062, "s" }, { 33042, 33062, "w" }, { 33042, 33048, "m" } }) do
		spawn(p[1], p[2], p[3])
	end
end

-- the ossuary: a pillared hall of bones (decorated tomb walls, skull pillars, bone heaps)
function B.ossuary()
	local z = 11
	local x1, y1, x2, y2 = 33066, 33038, 33104, 33062
	-- the outer walls all decorated with bones
	for y = y1, y2 do
		for x = x1, x2 do
			local c = L.cell(x, y, z)
			if c and c.kind == "wall" and c.wopt then c.wopt.deco = true end
		end
	end
	B.pillarRhythm(x1, y1, x2, y2, z, 6)
	-- two rows of free-standing skull pillars
	for x = x1 + 6, x2 - 6, 6 do
		for _, y in ipairs({ y1 + 7, y2 - 7 }) do
			L.item(x, y, z, (x % 12 == 0) and 7059 or 7058)
		end
	end
	-- bone heaps and skulls
	for _, p in ipairs({ { 33069, 33041, 6394 }, { 33101, 33041, 6398 }, { 33069, 33059, 6399 }, { 33101, 33059, 6396 },
		{ 33085, 33040, 10205 }, { 33079, 33050, 6395 }, { 33091, 33050, 6397 }, { 33085, 33060, 10336 } }) do
		L.item(p[1], p[2], z, p[3])
	end
	for _, p in ipairs({ { 33075, 33039 }, { 33095, 33039 }, { 33068, 33050 }, { 33102, 33050 } }) do L.item(p[1], p[2], z, 12198) end
	-- a skull candle and burning skulls for a little light (5020 hangs on north walls, as CipSoft's)
	L.item(33085, 33039, z, 5024)
	L.item(33075, y1, z, 5020)
	L.item(33095, y1, z, 5020)
	for _, p in ipairs({ { 33072, 33043 }, { 33098, 33043 }, { 33072, 33057 }, { 33085, 33052 }, { 33078, 33060 }, { 33092, 33040 } }) do
		L.cell(p[1], p[2], z).debris = true
	end
	-- scattered bones, skulls and cracks over the floor (the dead were stacked here, and some fell)
	for y = y1 + 1, y2 - 1 do
		for x = x1 + 1, x2 - 1 do
			local c = L.cell(x, y, z)
			if c and c.kind == "floor" and #c.items == 0 then
				local r = L.rnd(x, y, z, 21)
				if r < 0.035 then
					L.item(x, y, z, L.pick({ 6396, 12198, 3133, 6396 }, x, y, z, 22))
				elseif r < 0.06 then
					table.insert(c.borders, L.pick({ 6284, 6285, 6290, 6291, 6292, 6293, 6297, 6298 }, x, y, z, 23))
				end
			end
		end
	end
	-- the south-east corner gave way: the djinns' sand broke through the wall and runs into the hall
	for y = y2 - 4, y2 do
		for x = x2 - 6, x2 do
			local dx, dy = x - (x2 - 6), y - (y2 - 4)
			if dx + dy >= 6 then
				local c = L.cell(x, y, z, true)
				c.kind = "fill"
				c.g = L.FILL
				c.wopt = nil
				c.items = {}
			end
		end
	end
	for _, p in ipairs({ { 33099, 33061 }, { 33100, 33060 }, { 33101, 33059 }, { 33100, 33061 }, { 33101, 33060 },
		{ 33102, 33058 }, { 33098, 33061 }, { 33102, 33059 }, { 33103, 33057 }, { 33099, 33060 }, { 33097, 33061 } }) do
		local c = L.cell(p[1], p[2], z)
		if c and c.kind == "floor" then
			c.g = 231
			c.sand = true
		end
	end
	L.item(33101, 33058, z, 18624)
	L.item(33097, 33060, z, 18625)
	for _, p in ipairs({ { 33070, 33043, "w" }, { 33077, 33041, "k" }, { 33084, 33044, "w" }, { 33092, 33042, "s" },
		{ 33100, 33044, "w" }, { 33073, 33050, "m" }, { 33085, 33049, "k" }, { 33097, 33050, "m" }, { 33070, 33057, "s" },
		{ 33080, 33058, "w" }, { 33090, 33057, "k" }, { 33100, 33058, "w" } }) do
		spawn(p[1], p[2], p[3])
	end
end

-- the kennels of the bound pack: cages behind bars along the walls, straw, chains, troughs, gnawed bones
function B.kennels()
	local z = 11
	local x1, y1, x2, y2 = 33030, 33070, 33058, 33094
	B.pillarRhythm(x1, y1, x2, y2, z, 5)
	-- cages along the west and east walls: 3 deep, bars on the open side, straw inside
	local function cage(cx1, cy1, cx2, cy2, barX)
		for y = cy1, cy2 do
			for x = cx1, cx2 do
				if x == barX then
					L.item(x, y, z, 2184)
				else
					-- full straw, a tuft on some (partial piles alone leave the floor showing like holes)
					L.item(x, y, z, 5484)
					if (x + 2 * y) % 3 == 0 then L.item(x, y, z, 5485) end
					if (x + y) % 4 == 0 then L.item(x, y, z, L.pick({ 6396, 12198, 3133 }, x, y, z, 2)) end
				end
			end
		end
	end
	-- four cages a side, three squares deep, from the north wall down with a wall between and below them; on the
	-- east side the third is the way through to the dissection hall (its walls stay: the passage's sides)
	for i, y in ipairs({ y1 + 1, y1 + 5, y1 + 9, y1 + 13 }) do
		cage(x1 + 1, y, x1 + 3, y + 2, x1 + 3)
		if i ~= 3 then
			cage(x2 - 3, y, x2 - 1, y + 2, x2 - 3)
		end
		for _, wy in ipairs({ y - 1, y + 3 }) do
			for x = x1 + 1, x1 + 3 do L.wall(x, wy, z, "tomb") end
			for x = x2 - 3, x2 - 1 do L.wall(x, wy, z, "tomb") end
		end
	end
	-- the middle: chains, troughs, bowls of old water, gnawed bones, blood
	for _, p in ipairs({ { 33036, 33070, 5483 }, { 33052, 33070, 5483 } }) do L.item(p[1], p[2], z, p[3]) end
	for _, p in ipairs({ { 33042, 33080, 2524 }, { 33046, 33080, 2524 }, { 33044, 33086, 10205 }, { 33040, 33090, 6397 },
		{ 33049, 33089, 3133 }, { 33038, 33077, 2698 }, { 33050, 33083, 2696 }, { 33044, 33092, 2697 },
		{ 33041, 33083, 8816 }, { 33047, 33076, 8817 } }) do
		L.item(p[1], p[2], z, p[3])
	end
	-- lamps either side of the passage from the burial gallery
	L.item(33039, 33070, z, 2910)
	L.item(33047, 33070, z, 2910)
	for _, p in ipairs({ { 33037, 33072 }, { 33051, 33072 }, { 33044, 33083 }, { 33037, 33092 }, { 33051, 33092 } }) do
		L.cell(p[1], p[2], z).debris = true
	end
	-- the sand fall: the djinns' sand pours through the passage's walls from the burial gallery
	for _, p in ipairs({ { 33043, 33067 }, { 33042, 33068 }, { 33043, 33068 }, { 33044, 33068 }, { 33043, 33069 },
		{ 33042, 33069 }, { 33043, 33070 }, { 33043, 33071 }, { 33044, 33071 }, { 33042, 33072 }, { 33043, 33072 } }) do
		local c = L.cell(p[1], p[2], z)
		if c and c.kind == "floor" then
			c.g = 231
			c.sand = true
		end
	end
	L.item(33041, 33067, z, 18610)
	L.item(33041, 33069, z, 18612)
	L.item(33044, 33073, z, 18622)
	for _, p in ipairs({ { 33038, 33075, "w" }, { 33050, 33075, "w" }, { 33044, 33078, "s" }, { 33038, 33084, "w" },
		{ 33050, 33084, "k" }, { 33044, 33088, "m" }, { 33038, 33091, "w" }, { 33050, 33091, "s" } }) do
		spawn(p[1], p[2], p[3])
	end
end

-- the dissection hall of the House of Howls: stone tables, blood basins, shackles, an iron maiden, anatomical charts
function B.dissectionHall()
	local z = 11
	local x1, y1, x2, y2 = 33062, 33068, 33086, 33094
	B.pillarRhythm(x1, y1, x2, y2, z, 6)
	-- three rows of tables (stone table 7273-7276: one 2x2 table each), with a body on some
	for _, ty in ipairs({ y1 + 5, y1 + 12, y1 + 19 }) do
		for _, tx in ipairs({ x1 + 6, x1 + 12, x1 + 18 }) do
			L.item(tx, ty, z, 7273)
			L.item(tx + 1, ty, z, 7274)
			L.item(tx, ty + 1, z, 7275)
			L.item(tx + 1, ty + 1, z, 7276)
			if (tx + ty) % 3 ~= 0 then L.item(tx, ty, z, L.pick({ 216, 217, 3133 }, tx, ty, z, 4)) end
			L.item(tx + 2, ty + 1, z, 2698)
		end
	end
	-- blood basins, coal basins (the only warm light), shackles and an iron maiden on the walls' side
	for _, p in ipairs({ { 33064, 33070, 8525 }, { 33084, 33070, 8525 }, { 33064, 33092, 8525 }, { 33084, 33092, 8525 } }) do
		L.item(p[1], p[2], z, p[3])
	end
	for _, p in ipairs({ { 33074, 33070, 2111 }, { 33074, 33092, 2111 } }) do L.item(p[1], p[2], z, p[3]) end
	-- the iron maiden and shackles flank the two passages (33079-33081; west: from the kennels, east: to the
	-- gallery)
	L.item(33063, 33078, z, 5473)
	L.item(33063, 33082, z, 5480)
	L.item(33085, 33078, z, 5481)
	L.item(33085, 33082, z, 5481)
	-- anatomical charts: chalk boards (851+852 side by side on a north wall, 853 above 854 on a west wall) and a
	-- blackboard pair, between the pillars (33068, 33074, 33080 north; 33074, 33086 and the passage's 33078 and
	-- 33082 west)
	L.item(33070, 33068, z, 851)
	L.item(33071, 33068, z, 852)
	L.item(33077, 33068, z, 2597)
	L.item(33078, 33068, z, 2597)
	L.item(33062, 33076, z, 853)
	L.item(33062, 33077, z, 854)
	L.item(33062, 33083, z, 853)
	L.item(33062, 33084, z, 854)
	for _, p in ipairs({ { 33066, 33072 }, { 33082, 33076 }, { 33070, 33090 }, { 33080, 33090 }, { 33072, 33081 } }) do
		L.cell(p[1], p[2], z).debris = true
	end
	for _, p in ipairs({ { 33066, 33075, "k" }, { 33078, 33075, "w" }, { 33071, 33080, "m" }, { 33083, 33080, "s" },
		{ 33066, 33087, "w" }, { 33077, 33087, "k" }, { 33083, 33091, "w" }, { 33071, 33092, "s" } }) do
		spawn(p[1], p[2], p[3])
	end
end

-- the gallery of the four moons: a long hall south to the gate; the mural on its west wall
function B.gallery()
	local z = 11
	local x1, y1, x2, y2 = 33088, 33066, 33106, 33097
	B.pillarRhythm(x1, y1, x2, y2, z, 5)
	-- the mural on the west wall, symmetric about the passage from the dissection hall (33079-33081): four
	-- hanging moons beside it, a celestial map (754 above 755) at each end, every piece between the pillars
	-- (33071, 33076, 33086, 33091; 33078 and 33082 frame the passage)
	for _, y in ipairs({ 33073, 33077, 33083, 33087 }) do
		L.item(x1, y, z, B.ID.crescentV)
	end
	for _, y in ipairs({ 33067, 33092 }) do
		L.item(x1, y, z, 754)
		L.item(x1, y + 1, z, 755)
	end
	-- a black-marble aisle edged with terracotta down the middle
	B.patch(33096, 33068, 33098, 33095, z)
	-- a colonnade along the aisle: Drefia's dark columns carved with bones (11886/11887, as in the vampire crypt),
	-- two rows, open in the middle where the passage from the dissection hall comes in (33079-33081)
	for _, y in ipairs({ 33072, 33076, 33084, 33088 }) do
		L.item(33094, y, z, (y % 2 == 0) and 11886 or 11887)
		L.item(33100, y, z, (y % 2 == 0) and 11887 or 11886)
	end
	for _, p in ipairs({ { 33090, 33068, 2700 }, { 33104, 33068, 2699 }, { 33090, 33095, 2701 }, { 33104, 33095, 2700 } }) do
		L.item(p[1], p[2], z, p[3])
	end
	for _, p in ipairs({ { 33092, 33073 }, { 33102, 33079 }, { 33091, 33088 }, { 33103, 33093 } }) do
		L.cell(p[1], p[2], z).debris = true
	end
	for _, p in ipairs({ { 33092, 33070, "w" }, { 33102, 33072, "s" }, { 33092, 33080, "k" }, { 33102, 33083, "w" },
		{ 33092, 33090, "m" }, { 33102, 33091, "w" } }) do
		spawn(p[1], p[2], p[3])
	end
end

-- the upper gate hall: the hunters' end of the catacombs and the stairs down to the Gate of Phases
function B.upperGateHall()
	local z = 11
	local x1, y1, x2, y2 = 33091, 33097, 33107, 33109
	B.pillarRhythm(x1, y1, x2, y2, z, 4)
	-- the stairs down (CipSoft's pair: 4824 here, 1947 below at the same squares)
	for _, x in ipairs({ 33104, 33105 }) do L.floor(x, 33099, z, 4824) end
	B.patch(33093, 33101, 33105, 33103, z)
	-- lamps either side of the passage from the gallery (33097-33099), clear of the pillars (33095, 33103)
	L.item(33094, y1, z, 2910)
	L.item(33102, y1, z, 2910)
	L.item(x1, y1 + 6, z, 2908)
	-- the hunters' trophies on the west wall either side of the lamp: red banners and spears (as in Drefia's
	-- vampire crypt), between the pillars (33101, 33105)
	for _, p in ipairs({ { y1 + 2, 11184 }, { y1 + 10, 11185 } }) do
		L.item(x1, p[1], z, p[2])
		L.item(x1, p[1], z, 10049)
	end
	L.item(33093, 33108, z, 2701)
	for _, p in ipairs({ { 33094, 33106 }, { 33103, 33107 } }) do L.cell(p[1], p[2], z).debris = true end
end

-- more spawn squares, so the catacombs hold about 60 (design 7.5: 40% werehyaenas, 25% shamans, 20% phase
-- keepers, 15% moonwailers): w = moonbound werehyaena, s = moonbound shaman, k = phase keeper, m = moonwailer
function B.moreSpawns()
	for _, p in ipairs({
		{ 33046, 33043, "s" }, { 33054, 33043, "k" }, { 33046, 33062, "m" }, { 33055, 33062, "s" },
		{ 33088, 33041, "w" }, { 33094, 33055, "s" }, { 33076, 33054, "k" }, { 33080, 33046, "s" }, { 33095, 33046, "m" },
		{ 33068, 33070, "w" }, { 33080, 33070, "s" }, { 33074, 33086, "k" }, { 33084, 33073, "m" },
		{ 33044, 33072, "s" }, { 33041, 33087, "w" }, { 33047, 33092, "k" },
		{ 33100, 33077, "w" }, { 33094, 33094, "s" },
	}) do
		spawn(p[1], p[2], p[3])
	end
end

-- solid rock on z11 over the z12 rooms that are not wings (so the client never shows z11 above them)
function B.cover()
	for _, r in ipairs({ B.GATE, B.INNER, B.CIRCLE }) do
		for y = r.y1 - 2, r.y2 + 2 do
			for x = r.x1 - 2, r.x2 + 2 do
				L.fill(x, y, 11)
			end
		end
	end
end

-- sandstone fill around everything built on z (margin squares), with a ring of rock edges next to the walls; never
-- outside the site's box (G11: the burial gallery's north wall is 6 squares from its edge, still past what a player
-- on its first row sees)
function B.fillAround(z, margin, box)
	local cells = {}
	L.each(z, function(c) if c.kind == "wall" or c.kind == "floor" then cells[#cells + 1] = c end end)
	for _, c in ipairs(cells) do
		for dy = -margin, margin do
			for dx = -margin, margin do
				local x, y = c.x + dx, c.y + dy
				if not box or (x >= box[1] and y >= box[2] and x <= box[3] and y <= box[4]) then
					L.fill(x, y, z)
				end
			end
		end
	end
end

function B.build(opts)
	opts = opts or {}
	L.M = {}
	local box = opts.box or { 33000, 33032, 33159, 33191 }
	local wings = opts.wings or { 1, 2, 3 }
	for _, i in ipairs(wings) do
		B.wing(B.WINGS[i][1], B.WINGS[i][2])
		B.wingDecor(B.WINGS[i][1], B.WINGS[i][2])
	end
	if opts.halls ~= false then
		B.gateHall()
		B.innerHall()
		B.bindingCircle()
		B.vestibule()
	end
	B.SPAWNS = {}
	if opts.catacombs ~= false then
		B.catacombs()
		B.moreSpawns()
	end
	B.cover()
	local problems = {}
	for _, z in ipairs({ 11, 12 }) do
		B.fillAround(z, opts.margin or 9, box)
		L.solveWalls(z)
		for _, p in ipairs(L.checkHangings(z)) do problems[#problems + 1] = p end
		-- Drefia's cobblestone edging around terracotta and the daises (on floor squares only)
		L.border(z, function(x, y)
			local c = L.cell(x, y, z)
			return c ~= nil and c.patch ~= nil
		end, L.SETS.cobble, function(c) return c.kind == "floor" end)
		-- sand drifts: the editor's desert sand border on the floor around them
		L.border(z, function(x, y)
			local c = L.cell(x, y, z)
			return c ~= nil and c.sand == true
		end, L.SETS.sand, function(c) return c.kind == "floor" end)
		-- debris: a full square on each core, the edge pieces around it (floors and walls)
		L.each(z, function(c) if c.debris then table.insert(c.borders, 6373) end end)
		L.border(z, function(x, y)
			local c = L.cell(x, y, z)
			return c ~= nil and c.debris == true
		end, L.SETS.debris, function(c) return c.kind == "floor" or c.kind == "wall" end)
		-- wall action ids (slits, seals, the gate)
		L.each(z, function(c)
			if c.kind == "wall" and c.wopt.aid then c.wallAid = c.wopt.aid end
		end)
		-- rock edges: the sandstone fill is a 64x64 ground; the editor's border 68 on every square next to it
		-- closes the picture (without it the fill north and west of a room shows black)
		L.border(z, function(x, y)
			local c = L.cell(x, y, z)
			return c ~= nil and c.kind == "fill"
		end, L.SETS.rock, function(c) return c.kind ~= "fill" end)
	end
	-- a wrong hanging stops the build before anything is written (opts.force writes anyway, to look at it)
	if #problems > 0 and not opts.force then
		return { problems = problems, written = 0 }
	end
	if opts.clear ~= false then L.clearBox(box[1], box[2], box[3], box[4], { 11, 12 }) end
	local written = 0
	for _, z in ipairs({ 11, 12 }) do written = written + L.write(z) end
	-- every square with an action id (for the notes and C3), and the protection-zone count
	local aids, pz = {}, 0
	for _, z in ipairs({ 11, 12 }) do
		L.each(z, function(c)
			local function add(aid, id)
				aids[#aids + 1] = string.format("%d %d,%d,%d %d", aid, c.x, c.y, z, id)
			end
			if c.gaid then add(c.gaid, c.g) end
			if c.wallAid then add(c.wallAid, c.wallId) end
			for _, it in ipairs(c.items) do
				if it.aid then add(it.aid, it.id) end
			end
			if c.pz then pz = pz + 1 end
		end)
	end
	table.sort(aids)
	return { written = written, spawns = B.SPAWNS, aids = aids, pz = pz, problems = problems }
end

return B
