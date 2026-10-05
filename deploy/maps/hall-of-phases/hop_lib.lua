-- Map-building helpers for Canary's Map Editor, run through the Lunaris Bridge (tools/rme-bridge). C2 map chat,
-- 2026-10-05. A build first describes the map in a model (grounds, walls, items per square), then the solvers pick
-- the wall pieces and the border pieces, and write() puts it on the open map. Everything is deterministic: the
-- "random" choices hash the square, so a rebuild gives the same map.
--
-- Walls follow Tibia's rule as the editor applies it (source/wall_brush.cpp): a piece draws its link to the west
-- (horizontal) and/or north (vertical). Drefia's grammar is used on top: straight runs get the family's horizontal or
-- vertical pieces; corners, junctions, ends and lone squares get the pillar block 11890 (as in Drefia's halls and the
-- vampire crypt). Borders use the editor's own table (border_table.lua, generated from its GroundBrush::init) with
-- CipSoft's border sets, so they are exactly what its auto-border draws.
local L = {}

L.BORDER = loadfile("border_table.lua")()

-- border sets: edge name (the side of this square where the other ground lies) -> item id
L.SETS = {
	-- cobblestone edging, CipSoft's around terracotta in Drefia (the editor's border 177)
	cobble = { n = 17470, e = 17471, s = 17469, w = 17472, cnw = 17479, cne = 17480, csw = 17478, cse = 17477,
		dnw = 17475, dne = 17476, dsw = 17474, dse = 17473 },
	-- sandstone rock edges around the sandstone fill: the editor's border 68 as it is (it has no cnw/cne/csw pieces)
	rock = { n = 18632, e = 18631, s = 18633, w = 18630, cse = 18637, dnw = 18638, dne = 18640, dsw = 18639,
		dse = 18641 },
	-- desert sand edges around sand on a floor (the editor's border 16)
	sand = { n = 4761, e = 4764, s = 4762, w = 4763, cnw = 4765, cne = 4766, csw = 4767, cse = 4768,
		dnw = 4769, dne = 4770, dsw = 4771, dse = 4772 },
	-- grey debris (CipSoft scatters it as small patches: 6373 the full square, these around it)
	debris = { n = 6376, e = 6377, s = 6374, w = 6375, cnw = 6380, cne = 6381, csw = 6379, cse = 6378,
		dnw = 6385, dne = 6384, dsw = 6383, dse = 6382 },
}

L.FAMILY = {
	-- Drefia's halls (z10): limestone walls; doors and windows of the same family (Canary's door tables:
	-- KeyDoorTable 9551-9553 / 9560-9562, QuestDoorTable 9558/9559 and 9567/9568)
	lime = { h = { 9260 }, v = { 9259 }, window = { h = 9569, v = 9570 },
		door = { h = 9552, v = 9561 }, questDoor = { h = 9558, v = 9567 } },
	-- the tomb walls of Drefia's crypts
	tomb = { h = { 11903, 11903, 11903, 11903, 12191 }, v = { 11902, 11902, 11902, 12190, 12192 },
		hDeco = { 11907, 11908, 11909, 11913, 11914, 11915, 11916, 12193 },
		vDeco = { 11904, 11905, 11906, 11910, 11911, 11912 } },
}
L.PILLAR = 11890
L.FILL = 18880 -- sandstone (solid), Drefia's underground fill
L.MARBLE = 410

-- deterministic hash of a square -> [0, 1)
function L.rnd(x, y, z, salt)
	local h = (x * 374761393 + y * 668265263 + z * 2147483647 + (salt or 0) * 1274126177) & 0xffffffff
	h = ((h ~ (h >> 13)) * 1274126177) & 0xffffffff
	h = h ~ (h >> 16)
	return (h & 0xffffff) / 0x1000000
end
function L.pick(list, x, y, z, salt)
	return list[1 + math.floor(L.rnd(x, y, z, salt) * #list)]
end

-- the model ---------------------------------------------------------------------------------------------------
L.M = {}
local function k(x, y) return x * 100000 + y end
function L.cell(x, y, z, create)
	local f = L.M[z]
	if not f then
		if not create then return nil end
		f = {}
		L.M[z] = f
	end
	local c = f[k(x, y)]
	if not c and create then
		c = { x = x, y = y, z = z, items = {}, borders = {} }
		f[k(x, y)] = c
	end
	return c
end
function L.each(z, fn)
	for _, c in pairs(L.M[z] or {}) do fn(c) end
end

function L.floor(x, y, z, ground)
	local c = L.cell(x, y, z, true)
	c.g = ground or L.MARBLE
	c.kind = "floor"
	return c
end
function L.fill(x, y, z, ground)
	local c = L.cell(x, y, z, true)
	if c.kind then return c end -- never over a room
	c.g = ground or L.FILL
	c.kind = "fill"
	return c
end
-- an empty square (no ground): used where a floor must stay open above a two-storey room
function L.void(x, y, z)
	local c = L.cell(x, y, z, true)
	c.g = nil
	c.kind = "void"
	return c
end
-- a wall square; fam = "lime" | "tomb"; opts: pillar = true (force a pillar), door = "door"|"questDoor",
-- window = true, deco = true (a decorated tomb piece), id = a fixed wall item
function L.wall(x, y, z, fam, opts)
	local c = L.cell(x, y, z, true)
	if c.kind == "wall" and c.wopt then
		-- a wall shared by two rooms: keep what the first set (doors, pillars...), add the new options
		for key, v in pairs(opts or {}) do c.wopt[key] = v end
		return c
	end
	c.kind = "wall"
	c.fam = fam
	c.g = c.g or L.MARBLE
	c.wopt = opts or {}
	return c
end
function L.item(x, y, z, id, opts)
	local c = L.cell(x, y, z, true)
	local it = { id = id }
	if opts then
		for key, v in pairs(opts) do it[key] = v end
	end
	table.insert(c.items, it)
	return it
end
function L.pz(x, y, z)
	L.cell(x, y, z, true).pz = true
end

-- paints rows of characters at (x0, y0); legend[char] = function(x, y, z) (nil chars and spaces are skipped)
function L.paint(x0, y0, z, rows, legend)
	for dy, row in ipairs(rows) do
		for dx = 1, #row do
			local ch = row:sub(dx, dx)
			local f = legend[ch]
			if f then f(x0 + dx - 1, y0 + dy - 1, z, ch) end
		end
	end
end

-- solvers --------------------------------------------------------------------------------------------------------
local function isWall(x, y, z)
	local c = L.cell(x, y, z)
	return c ~= nil and c.kind == "wall"
end

function L.solveWalls(z)
	L.each(z, function(c)
		if c.kind ~= "wall" then return end
		local o = c.wopt
		local n, s = isWall(c.x, c.y - 1, z), isWall(c.x, c.y + 1, z)
		local w, e = isWall(c.x - 1, c.y, z), isWall(c.x + 1, c.y, z)
		local vertical = n and s and not w and not e
		local horizontal = w and e and not n and not s
		local fam = L.FAMILY[c.fam]
		local id
		if o.id then
			id = o.id
		elseif (o.door or o.window) and (vertical or horizontal) then
			-- doors and windows win over the pillar rhythm (they need a straight wall)
			id = o.door and fam[o.door][vertical and "v" or "h"] or fam.window[vertical and "v" or "h"]
		elseif o.pillar or not (vertical or horizontal) then
			id = o.pillarId or L.PILLAR
		elseif vertical then
			id = (o.deco and fam.vDeco) and L.pick(fam.vDeco, c.x, c.y, z, 7) or L.pick(fam.v, c.x, c.y, z, 3)
		else
			id = (o.deco and fam.hDeco) and L.pick(fam.hDeco, c.x, c.y, z, 7) or L.pick(fam.h, c.x, c.y, z, 3)
		end
		c.wallId = id
		c.vertical = vertical
	end)
end

-- wall hangings (single-picture objects: their orientation is in the id, not in the wall's hook): north-wall ones
-- (h) on a straight horizontal wall with the room south of it, west-wall ones (v) on a straight vertical wall with
-- the room east of it (the faces players see), never on a pillar or a floor; CipSoft's two-square pictures whole.
-- Ids from CipSoft's own placements in the main map (2910/5483/2597 on horizontal tomb walls, 2908 on vertical ones,
-- 752+753 and 851+852 side by side, 754 above 755 and 853 above 854; 5020 on north walls).
-- The same rules hold for CipSoft's wall-set sarcophagi (205/210 north, 206/209 west), the wall mirrors and the red
-- banner with its spears (west walls, as in Drefia's vampire crypt).
L.HANG_H = { [2910] = true, [50688] = true, [43728] = true, [752] = true, [753] = true, [2597] = true, [851] = true,
	[852] = true, [5483] = true, [5020] = true, [8667] = true, [205] = true, [210] = true, [8931] = true }
L.HANG_V = { [2908] = true, [50689] = true, [43741] = true, [754] = true, [755] = true, [853] = true, [854] = true,
	[8689] = true, [206] = true, [209] = true, [10049] = true, [11184] = true, [11185] = true, [5482] = true,
	[8929] = true }
L.PAIRS = { [752] = { 1, 0, 753 }, [851] = { 1, 0, 852 }, [754] = { 0, 1, 755 }, [853] = { 0, 1, 854 } }
L.PILLARS = { [11888] = true, [11889] = true, [11890] = true }
function L.checkHangings(z)
	local problems = {}
	local function has(x, y, id)
		local c = L.cell(x, y, z)
		if not c then return false end
		for _, it in ipairs(c.items) do
			if it.id == id then return true end
		end
		return false
	end
	local function kind(x, y)
		local c = L.cell(x, y, z)
		return c and c.kind
	end
	L.each(z, function(c)
		for _, it in ipairs(c.items) do
			local h, v = L.HANG_H[it.id], L.HANG_V[it.id]
			if h or v then
				local where = string.format("%d at %d,%d,%d", it.id, c.x, c.y, z)
				if c.kind ~= "wall" then
					problems[#problems + 1] = where .. ": not on a wall"
				elseif L.PILLARS[c.wallId] then
					problems[#problems + 1] = where .. ": on a pillar"
				elseif h and not (kind(c.x - 1, c.y) == "wall" and kind(c.x + 1, c.y) == "wall") then
					problems[#problems + 1] = where .. ": a north-wall picture on a wall that is not horizontal"
				elseif v and not (kind(c.x, c.y - 1) == "wall" and kind(c.x, c.y + 1) == "wall") then
					problems[#problems + 1] = where .. ": a west-wall picture on a wall that is not vertical"
				elseif h and kind(c.x, c.y + 1) ~= "floor" then
					problems[#problems + 1] = where .. ": no room south of it (players would not see it)"
				elseif v and kind(c.x + 1, c.y) ~= "floor" then
					problems[#problems + 1] = where .. ": no room east of it (players would not see it)"
				end
				local pair = L.PAIRS[it.id]
				if pair and not has(c.x + pair[1], c.y + pair[2], pair[3]) then
					problems[#problems + 1] = where .. string.format(": its other half %d is missing", pair[3])
				end
				for first, p in pairs(L.PAIRS) do
					if p[3] == it.id and not has(c.x - p[1], c.y - p[2], first) then
						problems[#problems + 1] = where .. string.format(": its other half %d is missing", first)
					end
				end
			end
		end
	end)
	return problems
end

-- outer border of a patch: every square for which isPatch() is false but some of its 8 neighbours are patch
-- squares gets the pieces of the editor's table; canTake(cell) decides which squares may carry them
local NB = { { -1, -1, 1 }, { 0, -1, 2 }, { 1, -1, 4 }, { -1, 0, 8 }, { 1, 0, 16 }, { -1, 1, 32 }, { 0, 1, 64 }, { 1, 1, 128 } }
function L.border(z, isPatch, set, canTake, keep)
	local adds = {}
	L.each(z, function(c)
		if isPatch(c.x, c.y) or (canTake and not canTake(c)) then return end
		local mask = 0
		for _, nb in ipairs(NB) do
			if isPatch(c.x + nb[1], c.y + nb[2]) then mask = mask | nb[3] end
		end
		if mask ~= 0 and (not keep or keep(c)) then
			for _, piece in ipairs(L.BORDER[mask]) do
				if set[piece] then table.insert(adds, { c, set[piece] }) end
			end
		end
	end)
	for _, a in ipairs(adds) do table.insert(a[1].borders, a[2]) end
end

-- write the model to the open map ---------------------------------------------------------------------------------
-- clears every square of the box first (both floors given), so a rebuild starts clean
function L.clearBox(x1, y1, x2, y2, zs)
	local map = app.map
	for _, z in ipairs(zs) do
		for y = y1, y2 do
			for x = x1, x2 do
				local t = map:getTile(x, y, z)
				if t then
					local its = t.items
					for i = #its, 1, -1 do t:removeItem(its[i]) end
					t.ground = nil
					if t.mapFlags ~= 0 then t.mapFlags = 0 end
				end
			end
		end
	end
end

function L.write(z)
	local map = app.map
	local count = 0
	L.each(z, function(c)
		local t = map:getOrCreateTile(c.x, c.y, z)
		if c.g then
			t.ground = c.g
			if c.gaid then t.ground.actionId = c.gaid end
		end
		for _, b in ipairs(c.borders) do t:addItem(b) end
		if c.wallId then
			local w = t:addItem(c.wallId)
			if w and c.wallAid then w.actionId = c.wallAid end
		end
		for _, it in ipairs(c.items) do
			local item = it.count and t:addItem(it.id, it.count) or t:addItem(it.id)
			if item then
				if it.aid then item.actionId = it.aid end
				if it.text then item.text = it.text end
			end
		end
		if c.pz then t.mapFlags = 1 end
		count = count + 1
	end)
	return count
end

return L
