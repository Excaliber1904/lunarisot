-- run.ps1 -Server 2 -Seconds 30 j04_resting_scan   (a tool, not a check: see j04_resting_make.php's header)
-- Tool: builds the resting-area seeds with j04_resting_make.php, not a check (R1, 2026-10-16).
-- Engine chat J (2026-10-05), the Resting Areas (owner D45, D83). From every depot locker (j04_resting_seeds.lua), every
-- town's temple position and the Adventurers' Guild, the protection-zone squares a character can walk to from it on
-- its floor (side by side; ground and nothing solid, or a door) make one region: walls end it, so a depot or temple
-- never runs on into the protection zone of a building next to it. House squares are left out (every house is a
-- resting area by the engine's own house flag) and end a region too. Writes logs\resting-scan.tsv: a "region" line per
-- region (id, kind, name: the nearest temple's town for a depot) and a "tile" line per square.
local MAX_REGION = 6000

return function(t)
	local lockers = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/j04_resting_seeds.lua")
	local seeds = {}
	local temples = {}
	for _, town in ipairs(Game.getTowns()) do
		local p = town:getTemplePosition()
		table.insert(seeds, { kind = "temple", name = town:getName(), pos = Position(p.x, p.y, p.z) })
		table.insert(temples, { name = town:getName(), pos = p })
	end
	table.insert(seeds, { kind = "guild", name = "Adventurers' Guild", pos = Position(32210, 32300, 6) })
	for _, l in ipairs(lockers) do
		local pos = Position(l[1], l[2], l[3])
		local nearest, best = "?", math.huge
		for _, temple in ipairs(temples) do
			local d = math.abs(temple.pos.x - pos.x) + math.abs(temple.pos.y - pos.y) + 10 * math.abs(temple.pos.z - pos.z)
			if d < best then
				nearest, best = temple.name, d
			end
		end
		table.insert(seeds, { kind = "depot", name = nearest, pos = pos })
	end

	local function key(x, y, z)
		return (z * 65536 + y) * 65536 + x
	end
	-- a square of the region: protection zone, no house, walkable (ground and nothing solid) or a door
	local function pz(x, y, z)
		local tile = Tile(x, y, z)
		if not tile or not tile:hasFlag(TILESTATE_PROTECTIONZONE) or tile:getHouse() or not tile:getGround() then
			return false
		end
		return not tile:hasProperty(CONST_PROP_BLOCKSOLID) or tile:getItemByType(ITEM_TYPE_DOOR) ~= nil
	end

	local regionOf, regions, noStart = {}, {}, {}
	for _, seed in ipairs(seeds) do
		local p = seed.pos
		-- the seed's square, or one beside it, must be in a protection zone
		local start
		for _, d in ipairs({ { 0, 0 }, { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
			if pz(p.x + d[1], p.y + d[2], p.z) then
				start = { p.x + d[1], p.y + d[2], p.z }
				break
			end
		end
		if not start then
			-- (a locker in a house is covered by the house rule; others stand outside any protection zone)
			local where = "outside a protection zone"
			for _, d in ipairs({ { 0, 0 }, { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }) do
				local tile = Tile(p.x + d[1], p.y + d[2], p.z)
				if tile and tile:getHouse() then
					where = "in the house " .. tile:getHouse():getName()
					break
				end
			end
			table.insert(noStart, string.format("%s %s at %d,%d,%d: %s", seed.kind, seed.name, p.x, p.y, p.z, where))
		else
			local k = key(start[1], start[2], start[3])
			local id = regionOf[k]
			if id then
				regions[id].seeds[seed.kind .. ":" .. seed.name] = true
			else
				id = #regions + 1
				local region = { id = id, kind = seed.kind, name = seed.name, seeds = { [seed.kind .. ":" .. seed.name] = true }, tiles = {}, houses = 0 }
				regions[id] = region
				local queue, head = { start }, 1
				regionOf[k] = id
				while head <= #queue and #region.tiles < MAX_REGION do
					local c = queue[head]
					head = head + 1
					table.insert(region.tiles, c)
					local tile = Tile(c[1], c[2], c[3])
					if tile and tile:getHouse() then
						region.houses = region.houses + 1
					end
					for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
						local nx, ny = c[1] + d[1], c[2] + d[2]
						local nk = key(nx, ny, c[3])
						if not regionOf[nk] and pz(nx, ny, c[3]) then
							regionOf[nk] = id
							table.insert(queue, { nx, ny, c[3] })
						end
					end
				end
				region.capped = head <= #queue
			end
		end
	end

	local path = os.getenv("TIBIAOT_TEST_DIR") .. "/../../logs/resting-scan.tsv"
	local file = io.open(path, "w")
	if not t.check(file ~= nil, "logs/resting-scan.tsv can be written") then
		return t.done()
	end
	local squares = 0
	for _, region in ipairs(regions) do
		local names = {}
		for s in pairs(region.seeds) do
			table.insert(names, s)
		end
		table.sort(names)
		file:write(string.format("region\t%d\t%s\t%s\t%d\t%s\t%d\t%s\n", region.id, region.kind, region.name, #region.tiles, table.concat(names, "; "), region.houses, region.capped and "CAPPED" or ""))
		local box = {}
		for _, c in ipairs(region.tiles) do
			file:write(string.format("tile\t%d\t%d\t%d\t%d\n", region.id, c[1], c[2], c[3]))
			local b = box[c[3]]
			if not b then
				box[c[3]] = { c[1], c[2], c[1], c[2] }
			else
				b[1], b[2], b[3], b[4] = math.min(b[1], c[1]), math.min(b[2], c[2]), math.max(b[3], c[1]), math.max(b[4], c[2])
			end
		end
		-- inside the region's box: the walkable protection-zone squares of other places (a rectangle of this region must
		-- not take them in); walls, houses and squares outside any protection zone may be covered (the engine asks for a
		-- protection zone that is no house anyway)
		for z, b in pairs(box) do
			for x = b[1], b[3] do
				for y = b[2], b[4] do
					if regionOf[key(x, y, z)] ~= region.id and pz(x, y, z) then
						file:write(string.format("other\t%d\t%d\t%d\t%d\n", region.id, x, y, z))
					end
				end
			end
		end
		squares = squares + #region.tiles
		if region.capped or region.houses > 0 or #region.tiles > 400 then
			t.log(string.format("CHECK region %d (%s %s): %d squares, %d house squares%s", region.id, region.kind, region.name, #region.tiles, region.houses, region.capped and ", CAPPED" or ""))
		end
	end
	file:close()
	for _, s in ipairs(noStart) do
		t.log("NO REGION: " .. s)
	end
	t.log(string.format("%d seeds (%d lockers), %d regions, %d squares, %d seeds outside protection zones", #seeds, #lockers, #regions, squares, #noStart))
	t.done()
end
