-- run.ps1 -Server 2 -Seconds 20 em26_place_zones (engine-suite.ps1)
-- Engine chat M, m26 (part D4: the reward wall chat's finding (23); deploy/ENGINE-NEXT-CHAT-PROMPT.md): a creature placed
-- where its square is taken goes to a square beside it (Map::placeCreature), but only the asked square's zones were
-- checked and told (Game::internalPlaceCreature): a familiar made beside a boss room's door could land inside a room that
-- refuses familiars, and the zone it landed in never heard it come. Two test zones (made once per server start, and again
-- after a /reload scripts, which clears every zone; their squares given back at the end): "em26-refuse" takes no monster,
-- "em26-track" writes down who comes in. Z1-Z4 use the 8 squares around an open square on which a rat stands, so a second
-- rat asked for that square can only go beside it:
--   Z1: a rat asked for the centre, the ring a refusing zone: it is not made (no square takes it);
--   Z2: the same with the ring a zone that takes it: it is made beside the centre, and the zone heard it come;
--   Z3, extended placement (2 squares away) with the refusing ring: it is made 2 squares away, outside the zone;
--   Z4 (m26's review): the centre alone in the tracking zone: the rat is made beside it, and the zone neither heard it
--       come nor lists it (it heard and listed it before m26).
-- Z5 (m26's review) uses a square beside a floor change (stairs, a ladder, a hole) near the temple: a creature put on the
-- floor change stands on its destination on the other floor (Tile::queryDestination). The blocker rat on that square, the
-- other squares around it in the refusing zone, a familiar (it may stand on a floor change) made there with the rat as
-- its master:
--   Z5c, the control: it is made on the other floor (the floor change is its only square);
--   Z5: the floor change's destination in the refusing zone too: it is not made (m26's first version checked the floor
--       change's own square and let it land inside).
-- On the engine before m26 (exe 1B9230E9, 2026-10-15) Z1, Z2, Z4 and Z5 fail (the rat lands inside the refusing ring;
-- the tracking zone hears nothing, or hears a rat that never came in; the familiar lands in the zone below the floor
-- change); Z3 and Z5c can pass on both (the old engine picked a square at random; that run failed them too: 6 of 11).
-- Every creature is removed and every square given back, also after an error.
local RAT = "Rat"
local FAMILIAR = "Knight Familiar"
local TEMPLE = Position(32369, 32241, 7)

-- the datapack's zones on a square, as one text, and whether this test's refusing or tracking zone holds it (a zone of
-- the datapack's lies under all of Thais alike: the rat raid's spawn area "thais.rats", which has no events; a test
-- area lies under one set of them, so only the test's own zones tell its squares apart)
local function zoneKey(pos)
	local names, ours = {}, false
	for _, zone in ipairs(Zone.getByPosition(pos) or {}) do
		local name = zone:getName()
		if name == "em26-refuse" or name == "em26-track" then
			ours = true
		elseif name ~= "em26-inert" then
			names[#names + 1] = name
		end
	end
	table.sort(names)
	return table.concat(names, ","), ours
end

-- what keeps a creature off a square, or makes it more than a square: none of these (an item without them, a border or
-- a plant, is no matter)
local NOT_OPEN = {
	TILESTATE_PROTECTIONZONE, TILESTATE_BLOCKSOLID, TILESTATE_BLOCKPATH, TILESTATE_IMMOVABLEBLOCKSOLID, TILESTATE_IMMOVABLEBLOCKPATH,
	TILESTATE_NOFIELDBLOCKPATH, TILESTATE_IMMOVABLENOFIELDBLOCKPATH, TILESTATE_FLOORCHANGE, TILESTATE_TELEPORT, TILESTATE_MAGICFIELD,
	TILESTATE_MAILBOX, TILESTATE_TRASHHOLDER, TILESTATE_BED, TILESTATE_DEPOT,
}

-- a free, walkable square outside any protection zone or house (no monster is placed in a protection zone), in no zone
-- of this test's but its inert one
local function openSquare(pos)
	local tile = Tile(pos)
	if not tile or not tile:getGround() or tile:getHouse() or tile:getTopCreature() then
		return false
	end
	for _, flag in ipairs(NOT_OPEN) do
		if tile:hasFlag(flag) then
			return false
		end
	end
	local _, ours = zoneKey(pos)
	return not ours
end

-- the 8 squares around c
local function around(c)
	local list = {}
	for dx = -1, 1 do
		for dy = -1, 1 do
			if dx ~= 0 or dy ~= 0 then
				list[#list + 1] = Position(c.x + dx, c.y + dy, c.z)
			end
		end
	end
	return list
end

-- an open square with the 8 around it open too, and one of the 4 squares 2 away in a line open (extended placement's
-- outer ring, for Z3), all of them under the same zones of the datapack's
local function openArea(center)
	for radius = 3, 25 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local c = Position(center.x + dx, center.y + dy, center.z)
					local key = zoneKey(c)
					local function fits(p)
						return openSquare(p) and zoneKey(p) == key
					end
					local ok = fits(c)
					for _, p in ipairs(around(c)) do
						ok = ok and fits(p)
					end
					local far = false
					for _, d in ipairs({ { 0, -2 }, { -2, 0 }, { 2, 0 }, { 0, 2 } }) do
						far = far or fits(Position(c.x + d[1], c.y + d[2], c.z))
					end
					if ok and far then
						return c
					end
				end
			end
		end
	end
	return nil
end

-- where a creature put on a floor change square stands, as Tile::queryDestination finds it; nil when it would stay (no
-- such square on the other floor) or the square is no floor change
local function floorChangeDestination(pos)
	local tile = Tile(pos)
	if not tile then
		return nil
	end
	local x, y, z = pos.x, pos.y, pos.z
	if tile:hasFlag(TILESTATE_FLOORCHANGE_DOWN) then
		z = z + 1
		local southDown = Tile(Position(x, y - 1, z))
		local eastDown = Tile(Position(x - 1, y, z))
		if southDown and southDown:hasFlag(TILESTATE_FLOORCHANGE_SOUTH_ALT) then
			y = y - 2
		elseif eastDown and eastDown:hasFlag(TILESTATE_FLOORCHANGE_EAST_ALT) then
			x = x - 2
		else
			local down = Tile(Position(x, y, z))
			if not down then
				return nil
			end
			if down:hasFlag(TILESTATE_FLOORCHANGE_NORTH) then
				y = y + 1
			end
			if down:hasFlag(TILESTATE_FLOORCHANGE_SOUTH) then
				y = y - 1
			end
			if down:hasFlag(TILESTATE_FLOORCHANGE_SOUTH_ALT) then
				y = y - 2
			end
			if down:hasFlag(TILESTATE_FLOORCHANGE_EAST) then
				x = x - 1
			end
			if down:hasFlag(TILESTATE_FLOORCHANGE_EAST_ALT) then
				x = x - 2
			end
			if down:hasFlag(TILESTATE_FLOORCHANGE_WEST) then
				x = x + 1
			end
		end
	elseif tile:hasFlag(TILESTATE_FLOORCHANGE) then
		z = z - 1
		if tile:hasFlag(TILESTATE_FLOORCHANGE_NORTH) then
			y = y - 1
		end
		if tile:hasFlag(TILESTATE_FLOORCHANGE_SOUTH) then
			y = y + 1
		end
		if tile:hasFlag(TILESTATE_FLOORCHANGE_EAST) then
			x = x + 1
		end
		if tile:hasFlag(TILESTATE_FLOORCHANGE_WEST) then
			x = x - 1
		end
		if tile:hasFlag(TILESTATE_FLOORCHANGE_SOUTH_ALT) then
			y = y + 2
		end
		if tile:hasFlag(TILESTATE_FLOORCHANGE_EAST_ALT) then
			x = x + 2
		end
	else
		return nil
	end
	local dest = Position(x, y, z)
	return Tile(dest) and dest or nil
end

-- a floor change square a creature can stand on for a moment: no house, no teleport, nobody on it, a destination
local function usableFloorChange(pos)
	local tile = Tile(pos)
	return tile ~= nil and tile:getGround() ~= nil and tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getHouse() and not tile:getTopCreature() and floorChangeDestination(pos) ~= nil
end

-- near the temple: an open square beside a usable floor change, every floor change around it usable; returns the square
-- and the floor changes around it
local function stairSpot(center)
	for radius = 1, 60 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local s = Position(center.x + dx, center.y + dy, center.z)
					if usableFloorChange(s) then
						for _, c in ipairs(around(s)) do
							if openSquare(c) then
								local stairs, ok = {}, true
								for _, p in ipairs(around(c)) do
									local tile = Tile(p)
									if tile and tile:hasFlag(TILESTATE_FLOORCHANGE) then
										if usableFloorChange(p) then
											stairs[#stairs + 1] = p
										else
											ok = false
										end
									end
								end
								if ok then
									return c, stairs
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
	-- (the zones and their events are made once per server start: events cannot be taken back; a /reload scripts clears
	-- every zone with its events, so they are made again then. "em26-inert" has no event: Zone:subtractArea leaves the
	-- squares' tiles in the zone, as Zone::refresh refreshes only the squares it still has, so the inert zone is laid over
	-- the same squares, and its refresh gives them their zones again)
	if not EM26_ZONES or not Zone.getByName("em26-refuse") then
		EM26_ZONES = { refuse = Zone("em26-refuse"), track = Zone("em26-track"), inert = Zone("em26-inert"), entered = {} }
		local refuseEvent = ZoneEvent(EM26_ZONES.refuse)
		function refuseEvent.beforeEnter(_zone, creature)
			return not creature:isMonster()
		end
		refuseEvent:register()
		local trackEvent = ZoneEvent(EM26_ZONES.track)
		function trackEvent.afterEnter(_zone, creature)
			EM26_ZONES.entered[creature:getId()] = true
		end
		trackEvent:register()
	end
	local Z = EM26_ZONES
	local made = {}
	local added = {} -- every rectangle this run put in a test zone and has not taken out: { zone, from, to }
	local touched = {} -- every square this run put in a test zone
	local function make(name, pos, extended, force, master)
		local m = Game.createMonster(name, pos, extended, force, master)
		if m then
			made[#made + 1] = m:getId()
		end
		return m
	end
	local function addArea(zone, from, to)
		zone:addArea(from, to)
		added[#added + 1] = { zone = zone, from = from, to = to }
		for x = from.x, to.x do
			for y = from.y, to.y do
				touched[#touched + 1] = Position(x, y, from.z)
			end
		end
	end
	-- out of the zone again, and the squares' tiles refreshed through the inert zone (see above)
	local function takeOut(entry)
		entry.zone:subtractArea(entry.from, entry.to)
		Z.inert:addArea(entry.from, entry.to)
	end
	local function takeOutAll(zone)
		for i = #added, 1, -1 do
			if added[i].zone == zone then
				takeOut(added[i])
				table.remove(added, i)
			end
		end
	end
	local function removeMade()
		for _, id in ipairs(made) do
			local m = Creature(id)
			if m then
				m:remove()
			end
		end
		made = {}
	end
	local function listed(zone, id)
		for _, m in ipairs(zone:getMonsters() or {}) do
			if m:getId() == id then
				return true
			end
		end
		return false
	end

	local ok, err = pcall(function()
		local center = openArea(TEMPLE)
		if not t.check(center ~= nil, "an open square with the 8 around it open, outside any protection zone, near Thais' temple") then
			return
		end
		local blocker = make(RAT, center, false, true)
		if not t.check(blocker ~= nil and blocker:getPosition() == center, "a rat on the centre " .. center:toString()) then
			return
		end
		local ring = around(center)
		-- Z1
		for _, p in ipairs(ring) do
			addArea(Z.refuse, p, p)
		end
		local z1 = make(RAT, center, false, false)
		t.check(z1 == nil, "Z1: with every square beside the centre in a zone that takes no monster, no rat is made" .. (z1 and (" (one stands at " .. z1:getPosition():toString() .. ")") or ""))
		-- Z3 (the ring still refusing)
		local z3 = make(RAT, center, true, false)
		t.check(z3 ~= nil and z3:getPosition():getDistance(center) == 2, "Z3: with extended placement it is made 2 squares away, outside the zone" .. (z3 and (" (" .. z3:getPosition():toString() .. ")") or ""))
		takeOutAll(Z.refuse)
		-- Z2
		for _, p in ipairs(ring) do
			addArea(Z.track, p, p)
		end
		local z2 = make(RAT, center, false, false)
		local heard = z2 and Z.entered[z2:getId()] or false
		t.check(z2 ~= nil and z2:getPosition():getDistance(center) == 1 and heard, string.format("Z2: with the ring a zone that takes it, the rat is made beside the centre (%s) and the zone heard it come (%s)", z2 and z2:getPosition():toString() or "none", tostring(heard)))
		takeOutAll(Z.track)
		-- Z4: the centre alone in the tracking zone
		addArea(Z.track, center, center)
		local z4 = make(RAT, center, false, false)
		local heard4 = z4 and Z.entered[z4:getId()] or false
		local listed4 = z4 and listed(Z.track, z4:getId()) or false
		t.check(z4 ~= nil and z4:getPosition():getDistance(center) == 1 and not heard4 and not listed4, string.format("Z4: with the centre alone in a zone, the rat is made beside it (%s), and the zone neither heard it come (%s) nor lists it (%s)", z4 and z4:getPosition():toString() or "none", tostring(heard4), tostring(listed4)))
		takeOutAll(Z.track)
		removeMade()

		-- Z5: beside a floor change
		local spot, stairs = stairSpot(TEMPLE)
		if not t.check(spot ~= nil, "Z5: an open square beside a floor change near the temple") then
			return
		end
		local described = {}
		for _, s in ipairs(stairs) do
			described[#described + 1] = s:toString() .. " to " .. floorChangeDestination(s):toString()
		end
		t.log(string.format("Z5: the square %s, its floor changes %s", spot:toString(), table.concat(described, ", ")))
		local rat5 = make(RAT, spot, false, true)
		if not t.check(rat5 ~= nil and rat5:getPosition() == spot, "Z5: a rat on " .. spot:toString()) then
			return
		end
		for _, p in ipairs(around(spot)) do
			local tile = Tile(p)
			if not (tile and tile:hasFlag(TILESTATE_FLOORCHANGE)) then
				addArea(Z.refuse, p, p)
			end
		end
		-- Z5c: the floor change is the familiar's only square
		local fc = make(FAMILIAR, spot, false, false, rat5)
		t.check(fc ~= nil and fc:getPosition().z ~= spot.z, "Z5c: a familiar made there goes by the floor change to the other floor" .. (fc and (" (" .. fc:getPosition():toString() .. ")") or " (none made)"))
		if fc then
			fc:remove()
		end
		-- Z5: its destination refusing too
		for _, s in ipairs(stairs) do
			local d = floorChangeDestination(s)
			addArea(Z.refuse, Position(d.x - 1, d.y - 1, d.z), Position(d.x + 1, d.y + 1, d.z))
		end
		local f5 = make(FAMILIAR, spot, false, false, rat5)
		t.check(f5 == nil, "Z5: with the floor change's destination in the refusing zone too, no familiar is made" .. (f5 and (" (one stands at " .. f5:getPosition():toString() .. ")") or ""))
	end)
	if not ok then
		t.check(false, "the run stopped: " .. tostring(err))
	end
	-- the end, after an error too: every creature made removed, every square out of the test zones
	removeMade()
	takeOutAll(Z.refuse)
	takeOutAll(Z.track)
	local left = 0
	for _, p in ipairs(touched) do
		for _, zone in ipairs(Zone.getByPosition(p) or {}) do
			if zone:getName() == "em26-refuse" or zone:getName() == "em26-track" then
				left = left + 1
			end
		end
	end
	t.check(#Z.refuse:getPositions() == 0 and #Z.track:getPositions() == 0 and left == 0, "the test zones hold no square again, and no square is left in them")
	t.done()
end
