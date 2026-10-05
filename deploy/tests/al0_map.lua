-- C2 map chat (2026-10-05): the Hall of Phases (world/custom/lunaris-hall-of-phases.otbm, The Almanac of the Dark
-- Orders) as the server loaded it. Every square of its two floors (z11: the vestibule and the catacombs; z12: the
-- gate hall, the inner hall, the binding circle and the three wings): the action ids on their items (the build's list,
-- deploy/quests/almanac-map-notes.md), the walkable regions (each joins the rooms it should, through its doors, and no
-- other), no square a player can see without a ground (a black hole), the protection zones, the hunters' stairs both
-- ways (Bot Tester 1 walks them), the planned spawn squares free and in the catacombs. Lists the walkable squares no
-- player reaches (cages, the sealed mausoleum) and the blocking items on room floors, for the notes. Needs 1 bot:
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 40 al0_map
local BOX = { x1 = 33000, y1 = 33032, x2 = 33159, y2 = 33191 }
local FLOORS = { 11, 12 }
local TILES = { [11] = 8408, [12] = 7052 }

-- { action id, x, y, z, item id } (the build's list)
local AIDS = {
	{ 41105, 33098, 33098, 12, 12191 }, { 41106, 33024, 33048, 11, 21463 }, { 41107, 33017, 33153, 12, 43496 }, { 41107, 33050, 33153, 12, 43496 }, { 41107, 33083, 33153, 12, 43496 }, { 41108, 33019, 33155, 12, 2453 },
	{ 41108, 33020, 33165, 12, 2453 }, { 41108, 33020, 33167, 12, 2453 }, { 41108, 33022, 33153, 12, 2453 }, { 41108, 33022, 33155, 12, 2454 }, { 41108, 33027, 33152, 12, 2454 }, { 41108, 33027, 33155, 12, 2454 },
	{ 41108, 33027, 33158, 12, 2454 }, { 41108, 33029, 33158, 12, 2454 }, { 41108, 33029, 33163, 12, 2454 }, { 41108, 33031, 33152, 12, 2453 }, { 41108, 33031, 33163, 12, 2454 }, { 41108, 33031, 33165, 12, 2454 },
	{ 41108, 33052, 33155, 12, 2453 }, { 41108, 33053, 33165, 12, 2453 }, { 41108, 33053, 33167, 12, 2453 }, { 41108, 33055, 33153, 12, 2453 }, { 41108, 33055, 33155, 12, 2454 }, { 41108, 33060, 33152, 12, 2454 },
	{ 41108, 33060, 33155, 12, 2454 }, { 41108, 33060, 33158, 12, 2454 }, { 41108, 33062, 33158, 12, 2454 }, { 41108, 33062, 33163, 12, 2454 }, { 41108, 33064, 33152, 12, 2453 }, { 41108, 33064, 33163, 12, 2454 },
	{ 41108, 33064, 33165, 12, 2454 }, { 41108, 33085, 33155, 12, 2453 }, { 41108, 33086, 33165, 12, 2453 }, { 41108, 33086, 33167, 12, 2453 }, { 41108, 33088, 33153, 12, 2453 }, { 41108, 33088, 33155, 12, 2454 },
	{ 41108, 33093, 33152, 12, 2454 }, { 41108, 33093, 33155, 12, 2454 }, { 41108, 33093, 33158, 12, 2454 }, { 41108, 33095, 33158, 12, 2454 }, { 41108, 33095, 33163, 12, 2454 }, { 41108, 33097, 33152, 12, 2453 },
	{ 41108, 33097, 33163, 12, 2454 }, { 41108, 33097, 33165, 12, 2454 }, { 41109, 33014, 33167, 12, 9567 }, { 41109, 33047, 33167, 12, 9567 }, { 41109, 33080, 33167, 12, 9567 }, { 41110, 33081, 33100, 12, 11440 },
	{ 41110, 33081, 33100, 12, 3522 }, { 41111, 33074, 33110, 12, 2772 }, { 41112, 33011, 33167, 12, 21463 }, { 41112, 33044, 33167, 12, 21463 }, { 41112, 33077, 33167, 12, 21463 }, { 41113, 33089, 33105, 12, 9567 },
	{ 41114, 33088, 33112, 12, 21463 }, { 41115, 33050, 33097, 12, 8667 }, { 41116, 33058, 33097, 12, 8667 }, { 41117, 33045, 33102, 12, 8689 }, { 41118, 33045, 33110, 12, 8689 }, { 41119, 33046, 33100, 12, 2185 },
	{ 41119, 33046, 33112, 12, 2185 }, { 41119, 33047, 33100, 12, 2185 }, { 41119, 33047, 33112, 12, 2185 }, { 41119, 33048, 33098, 12, 2184 }, { 41119, 33048, 33099, 12, 2184 }, { 41119, 33048, 33100, 12, 2184 },
	{ 41119, 33048, 33100, 12, 2185 }, { 41119, 33048, 33112, 12, 2185 }, { 41119, 33048, 33113, 12, 2184 }, { 41119, 33048, 33114, 12, 2184 }, { 41119, 33060, 33098, 12, 2184 }, { 41119, 33060, 33099, 12, 2184 },
	{ 41119, 33060, 33100, 12, 2184 }, { 41119, 33060, 33113, 12, 2184 }, { 41119, 33060, 33114, 12, 2184 }, { 41119, 33061, 33100, 12, 2185 }, { 41119, 33061, 33112, 12, 2185 }, { 41119, 33062, 33100, 12, 2185 },
	{ 41119, 33062, 33112, 12, 2185 }, { 41127, 33017, 33167, 12, 543 }, { 41127, 33020, 33153, 12, 543 }, { 41127, 33027, 33157, 12, 543 }, { 41127, 33028, 33165, 12, 543 }, { 41127, 33050, 33167, 12, 543 },
	{ 41127, 33053, 33153, 12, 543 }, { 41127, 33060, 33157, 12, 543 }, { 41127, 33061, 33165, 12, 543 }, { 41127, 33083, 33167, 12, 543 }, { 41127, 33086, 33153, 12, 543 }, { 41127, 33093, 33157, 12, 543 },
	{ 41127, 33094, 33165, 12, 543 }, { 41128, 33019, 33160, 12, 9569 }, { 41128, 33024, 33155, 12, 9570 }, { 41128, 33024, 33165, 12, 9570 }, { 41128, 33029, 33160, 12, 9569 }, { 41128, 33031, 33160, 12, 9569 },
	{ 41128, 33052, 33160, 12, 9569 }, { 41128, 33057, 33155, 12, 9570 }, { 41128, 33057, 33165, 12, 9570 }, { 41128, 33062, 33160, 12, 9569 }, { 41128, 33064, 33160, 12, 9569 }, { 41128, 33085, 33160, 12, 9569 },
	{ 41128, 33090, 33155, 12, 9570 }, { 41128, 33090, 33165, 12, 9570 }, { 41128, 33095, 33160, 12, 9569 }, { 41128, 33097, 33160, 12, 9569 }, { 41130, 33091, 33109, 12, 21463 }, { 41131, 33018, 33059, 11, 21463 },
	{ 41132, 33054, 33114, 12, 21463 }, { 41133, 33015, 33159, 12, 21463 }, { 41133, 33048, 33159, 12, 21463 }, { 41133, 33081, 33159, 12, 21463 },
}

-- the planned spawn squares (C3 fills the monster file): w werehyaena, s shaman, k phase keeper, m moonwailer
local SPAWNS = {
	{ 33042, 33043, "w" }, { 33050, 33042, "s" }, { 33058, 33043, "w" }, { 33059, 33052, "k" }, { 33058, 33061, "w" }, { 33050, 33062, "s" },
	{ 33042, 33062, "w" }, { 33042, 33048, "m" }, { 33070, 33043, "w" }, { 33077, 33041, "k" }, { 33084, 33044, "w" }, { 33092, 33042, "s" },
	{ 33100, 33044, "w" }, { 33073, 33050, "m" }, { 33085, 33049, "k" }, { 33097, 33050, "m" }, { 33070, 33057, "s" }, { 33080, 33058, "w" },
	{ 33090, 33057, "k" }, { 33100, 33058, "w" }, { 33038, 33075, "w" }, { 33050, 33075, "w" }, { 33044, 33078, "s" }, { 33038, 33084, "w" },
	{ 33050, 33084, "k" }, { 33044, 33088, "m" }, { 33038, 33091, "w" }, { 33050, 33091, "s" }, { 33066, 33075, "k" }, { 33078, 33075, "w" },
	{ 33071, 33080, "m" }, { 33083, 33080, "s" }, { 33066, 33087, "w" }, { 33077, 33087, "k" }, { 33083, 33091, "w" }, { 33071, 33092, "s" },
	{ 33092, 33070, "w" }, { 33102, 33072, "s" }, { 33092, 33080, "k" }, { 33102, 33083, "w" }, { 33092, 33090, "m" }, { 33102, 33091, "w" },
	{ 33046, 33043, "s" }, { 33054, 33043, "k" }, { 33046, 33062, "m" }, { 33055, 33062, "s" }, { 33088, 33041, "w" }, { 33094, 33055, "s" },
	{ 33076, 33054, "k" }, { 33080, 33046, "s" }, { 33095, 33046, "m" }, { 33068, 33070, "w" }, { 33080, 33070, "s" }, { 33074, 33086, "k" },
	{ 33084, 33073, "m" }, { 33044, 33072, "s" }, { 33041, 33087, "w" }, { 33047, 33092, "k" }, { 33100, 33077, "w" }, { 33094, 33094, "s" },
}

-- the regions a player must reach (doors open), with squares each must hold; the wings by their origin (square 0,0)
local WINGS = { { 33014, 33150 }, { 33047, 33150 }, { 33080, 33150 } }
local REGIONS = {
	{ name = "the vestibule and the catacombs", z = 11, seed = { 33018, 33057 }, holds = {
		{ 33018, 33050, "the vestibule" }, { 33032, 33053, "the entry passage" }, { 33040, 33040, "the burial gallery" },
		{ 33085, 33046, "the ossuary" }, { 33044, 33080, "the kennels" }, { 33070, 33072, "the dissection hall" },
		{ 33095, 33080, "the gallery of the four moons" }, { 33100, 33105, "the upper gate hall" } } },
	{ name = "the gate hall and the inner hall", z = 12, seed = { 33098, 33105 }, holds = {
		{ 33104, 33100, "the stairs' foot" }, { 33081, 33108, "the inner hall" }, { 33074, 33111, "the lever's row" } } },
	{ name = "the binding circle", z = 12, seed = { 33054, 33110 }, holds = { { 33054, 33106, "the moon mosaic" } } },
}
for i, o in ipairs(WINGS) do
	local x, y = o[1], o[2]
	REGIONS[#REGIONS + 1] = { name = "wing " .. i, z = 12, seed = { x + 5, y + 7 }, holds = {
		{ x + 15, y + 5, "WANING" }, { x + 15, y + 15, "NEW" }, { x + 5, y + 15, "WAXING" }, { x - 2, y + 17, "the passage behind the seal" } } }
end

local DOORS = { [9552] = "door", [9561] = "door", [9558] = "quest door", [9567] = "quest door" }
local MIST = 21463
local VIEW_X, VIEW_Y = 9, 7 -- what a client can see around a player (15 x 11 squares and the big items' margin)

local function key(x, y)
	return x * 100000 + y
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local home = bot:getPosition()

	-- every square of the box: tiles, grounds, kinds (door / stop = moves the player on / floor / nil)
	local kinds, tiles, grounds, pz = {}, {}, {}, {}
	for _, z in ipairs(FLOORS) do
		local kz = {}
		kinds[z], tiles[z], grounds[z], pz[z] = kz, 0, 0, 0
		for x = BOX.x1, BOX.x2 do
			for y = BOX.y1, BOX.y2 do
				local tile = Tile(Position(x, y, z))
				if tile then
					tiles[z] = tiles[z] + 1
					if tile:getGround() then
						grounds[z] = grounds[z] + 1
						local kind
						for id, _ in pairs(DOORS) do
							if tile:getItemById(id) then
								kind = "door"
							end
						end
						if not kind and tile:queryAdd(bot, FLAG_IGNOREBLOCKCREATURE) == RETURNVALUE_NOERROR then
							kind = (tile:hasFlag(TILESTATE_FLOORCHANGE) or tile:getItemById(MIST)) and "stop" or "floor"
						end
						kz[key(x, y)] = kind
					end
					if tile:hasFlag(TILESTATE_PROTECTIONZONE) then
						pz[z] = pz[z] + 1
					end
				end
			end
		end
		t.log(string.format("floor %d: %d squares, %d with a ground", z, tiles[z], grounds[z]))
	end
	-- (the counts of the saved map; a rebuild that changes the outline changes them)
	t.check(tiles[11] == TILES[11] and tiles[12] == TILES[12], string.format("the map's two floors loaded (z11 %d squares, want %d; z12 %d, want %d)", tiles[11], TILES[11], tiles[12], TILES[12]))
	-- only the statue tops (z11, over each wing's statue) stand without a ground
	local noGround = (tiles[11] - grounds[11]) + (tiles[12] - grounds[12])
	t.check(noGround == 3, string.format("every square has a ground but the three statue tops (%d without)", noGround))

	-- the action ids on their items
	local missing = {}
	for _, a in ipairs(AIDS) do
		local aid, pos, id = a[1], Position(a[2], a[3], a[4]), a[5]
		local tile = Tile(pos)
		local found = false
		if tile then
			local ground = tile:getGround()
			if ground and ground:getId() == id and ground:getActionId() == aid then
				found = true
			end
			for _, item in ipairs(tile:getItems() or {}) do
				if item:getId() == id and item:getActionId() == aid then
					found = true
				end
			end
		end
		if not found then
			missing[#missing + 1] = string.format("%d on %d at %d,%d,%d", aid, id, pos.x, pos.y, pos.z)
		end
	end
	t.check(#missing == 0, string.format("all %d action ids on their items%s", #AIDS, #missing > 0 and (": missing " .. table.concat(missing, "; ")) or ""))

	-- walkable regions (8 directions, as players step; doors open; a stop square is entered but not left)
	local region = {}
	for _, z in ipairs(FLOORS) do
		region[z] = {}
	end
	local list = {}
	local function flood(z, sx, sy)
		local kz, rz = kinds[z], region[z]
		local id = #list + 1
		local r = { id = id, z = z, size = 0, doors = 0, x1 = sx, y1 = sy, x2 = sx, y2 = sy, squares = {} }
		list[id] = r
		local queue, head = { { sx, sy } }, 1
		rz[key(sx, sy)] = id
		while queue[head] do
			local x, y = queue[head][1], queue[head][2]
			head = head + 1
			r.size = r.size + 1
			r.squares[#r.squares + 1] = { x, y }
			r.x1, r.y1, r.x2, r.y2 = math.min(r.x1, x), math.min(r.y1, y), math.max(r.x2, x), math.max(r.y2, y)
			local kind = kz[key(x, y)]
			if kind == "door" then
				r.doors = r.doors + 1
			end
			if kind ~= "stop" then
				for dx = -1, 1 do
					for dy = -1, 1 do
						local nx, ny = x + dx, y + dy
						local k = key(nx, ny)
						if (dx ~= 0 or dy ~= 0) and kz[k] and not rz[k] then
							rz[k] = id
							queue[#queue + 1] = { nx, ny }
						end
					end
				end
			end
		end
		return r
	end
	local expected = {}
	for _, want in ipairs(REGIONS) do
		local z, sx, sy = want.z, want.seed[1], want.seed[2]
		local r
		if kinds[z][key(sx, sy)] then
			r = region[z][key(sx, sy)] and list[region[z][key(sx, sy)]] or flood(z, sx, sy)
		end
		if t.check(r ~= nil, string.format("%s: its first square (%d,%d,%d) is walkable", want.name, sx, sy, z)) then
			local lacking = {}
			for _, h in ipairs(want.holds) do
				if region[z][key(h[1], h[2])] ~= r.id then
					lacking[#lacking + 1] = string.format("%s (%d,%d)", h[3], h[1], h[2])
				end
			end
			t.check(#lacking == 0 and not expected[r.id], string.format("%s: one region of %d squares (%d,%d to %d,%d, %d doors)%s%s", want.name, r.size, r.x1, r.y1, r.x2, r.y2, r.doors,
				#lacking > 0 and (", without " .. table.concat(lacking, ", ")) or "", expected[r.id] and (", the same region as " .. expected[r.id]) or ""))
			expected[r.id] = want.name
		end
	end
	-- the rest: walkable squares no player reaches (expected: cages, the mausoleum); listed for the notes
	local islands, islandSquares = {}, 0
	for _, z in ipairs(FLOORS) do
		for x = BOX.x1, BOX.x2 do
			for y = BOX.y1, BOX.y2 do
				local k = key(x, y)
				if kinds[z][k] and not region[z][k] then
					local r = flood(z, x, y)
					islands[#islands + 1] = r
					islandSquares = islandSquares + r.size
				end
			end
		end
	end
	for _, r in ipairs(islands) do
		t.log(string.format("unreached: %d squares at %d,%d to %d,%d, z%d", r.size, r.x1, r.y1, r.x2, r.y2, r.z))
	end
	t.log(string.format("unreached in all: %d squares in %d places", islandSquares, #islands))

	-- black holes: every square a player in a reached region can see has a ground (same floor; the floors below
	-- show only through a missing ground, the floors above the wings are open on purpose)
	local holes, seen = {}, 0
	for id, name in pairs(expected) do
		local r = list[id]
		local z, done = r.z, {}
		for _, s in ipairs(r.squares) do
			for x = s[1] - VIEW_X, s[1] + VIEW_X do
				for y = s[2] - VIEW_Y, s[2] + VIEW_Y do
					local k = key(x, y)
					if not done[k] then
						done[k] = true
						seen = seen + 1
						local tile = Tile(Position(x, y, z))
						if not tile or not tile:getGround() then
							if #holes < 20 then
								holes[#holes + 1] = string.format("%d,%d,%d (from %s)", x, y, z, name)
							end
						end
					end
				end
			end
		end
	end
	t.check(#holes == 0, string.format("no black holes: all %d squares in view of a reached square have a ground%s", seen, #holes > 0 and (": " .. table.concat(holes, "; ")) or ""))

	-- protection zones: the vestibule's and the gate hall's insides, nothing else
	local function insideOf(x, y, z)
		if z == 11 then
			return x > 33010 and x < 33026 and y > 33046 and y < 33060
		end
		return x > 33089 and x < 33107 and y > 33098 and y < 33112
	end
	local wrongPz = {}
	for _, z in ipairs(FLOORS) do
		for x = BOX.x1, BOX.x2 do
			for y = BOX.y1, BOX.y2 do
				local tile = Tile(Position(x, y, z))
				local isPz = tile ~= nil and tile:hasFlag(TILESTATE_PROTECTIONZONE)
				if isPz ~= insideOf(x, y, z) and #wrongPz < 10 then
					wrongPz[#wrongPz + 1] = string.format("%d,%d,%d", x, y, z)
				end
			end
		end
	end
	t.check(#wrongPz == 0 and pz[11] == 195 and pz[12] == 221, string.format("protection zone exactly in the vestibule (%d squares) and the gate hall (%d)%s", pz[11], pz[12],
		#wrongPz > 0 and (": wrong at " .. table.concat(wrongPz, "; ")) or ""))

	-- the planned spawn squares: walkable, no protection zone, in the catacombs' region, not on a stop square
	local catacombs = region[11][key(33018, 33057)]
	local badSpawns = {}
	for _, s in ipairs(SPAWNS) do
		local k = key(s[1], s[2])
		local tile = Tile(Position(s[1], s[2], 11))
		if kinds[11][k] ~= "floor" or region[11][k] ~= catacombs or tile:hasFlag(TILESTATE_PROTECTIONZONE) then
			badSpawns[#badSpawns + 1] = string.format("%s %d,%d", s[3], s[1], s[2])
		end
	end
	t.check(#badSpawns == 0, string.format("all %d planned spawn squares free floor in the catacombs%s", #SPAWNS, #badSpawns > 0 and (": not " .. table.concat(badSpawns, "; ")) or ""))

	-- blocking items on room floors (counted by item id, for the notes; wall squares left out)
	local WALLS = { [9259] = true, [9260] = true, [11888] = true, [11889] = true, [11890] = true, [9569] = true, [9570] = true, [8667] = true, [8689] = true }
	for id = 11902, 11916 do
		WALLS[id] = true
	end
	for id = 12190, 12193 do
		WALLS[id] = true
	end
	local blockers = {}
	for _, z in ipairs(FLOORS) do
		for x = BOX.x1, BOX.x2 do
			for y = BOX.y1, BOX.y2 do
				local tile = Tile(Position(x, y, z))
				if tile and tile:getGround() and not kinds[z][key(x, y)] and tile:getGround():getId() ~= 18880 then
					local top, wall = nil, false
					for _, item in ipairs(tile:getItems() or {}) do
						wall = wall or WALLS[item:getId()] == true
						if ItemType(item:getId()):isBlocking() then
							top = item:getId()
						end
					end
					if top and not wall then
						blockers[top] = (blockers[top] or 0) + 1
					end
				end
			end
		end
	end
	local parts = {}
	for id, n in pairs(blockers) do
		parts[#parts + 1] = string.format("%d %s x%d", id, ItemType(id):getName(), n)
	end
	table.sort(parts)
	t.log("blocking items: " .. table.concat(parts, ", "))

	-- the hunters' stairs, both squares, both ways (as a player steps: Creature:move)
	local stepsDone = 0
	local function stairs(x)
		bot:teleportTo(Position(x, 33098, 11))
		bot:move(DIRECTION_SOUTH)
		local at = bot:getPosition()
		t.check(at == Position(x, 33100, 12), string.format("stairs %d,33099 down: the bot arrives at %d,%d,%d (want %d,33100,12)", x, at.x, at.y, at.z, x))
		bot:move(DIRECTION_NORTH)
		at = bot:getPosition()
		t.check(at == Position(x, 33098, 11), string.format("stairs %d,33099 up: the bot arrives at %d,%d,%d (want %d,33098,11)", x, at.x, at.y, at.z, x))
		stepsDone = stepsDone + 1
	end
	-- a moved creature waits for its step time before the next step (Creature:move ignores it, teleportTo resets
	-- it), so the two pairs are a second apart
	stairs(33104)
	t.after(1200, function(t)
		local b = Player("Bot Tester 1")
		if not b then
			t.check(false, "Bot Tester 1 is still online")
			return t.done()
		end
		bot = b
		stairs(33105)
		-- the bot stands once in each reached region (the server sends it the map there) and stays online
		local spots = {}
		for _, want in ipairs(REGIONS) do
			spots[#spots + 1] = Position(want.seed[1], want.seed[2], want.z)
		end
		local i = 0
		local function visit(t)
			i = i + 1
			local b2 = Player("Bot Tester 1")
			if not b2 then
				t.check(false, "Bot Tester 1 is still online")
				return t.done()
			end
			if i > #spots then
				b2:teleportTo(home)
				t.check(b2:getPosition() == home, string.format("Bot Tester 1 stood in all %d regions and is back home", #spots))
				return t.done()
			end
			b2:teleportTo(spots[i])
			t.check(b2:getPosition() == spots[i], string.format("Bot Tester 1 stands in %s (%d,%d,%d)", REGIONS[i].name, spots[i].x, spots[i].y, spots[i].z))
			t.after(700, visit)
		end
		t.after(700, visit)
	end)
end
