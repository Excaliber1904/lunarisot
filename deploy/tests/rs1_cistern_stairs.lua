-- The Roshamuul Cistern's ruined stairs (P0-G, quest lane 1, 2026-10-07; truth sheet deploy/quests/truth/roshamuul-quest.md;
-- the stairs are set at startup by data-otservbr-global/scripts/quests/roshamuul_quest/startup_cistern.lua from the table in
-- lib/quests/roshamuul.lua). The test keeps its own copy of the truth (TibiaWiki's letters and destinations, our squares
-- where our map lacks the real ones), so it fails on a server without the fix instead of failing to load.
--   1. on the live map: each stair a ruined stair (20142/20143) on a floor (eleven stood on none: the engine refuses a
--      step onto a square without ground) with its destination; each destination a square a player can stand on that
--      holds no teleport and no floor change; the stair no source names keeps 0,0,0; P0-G2's Waters of Life: "$" and the
--      reward room's stairs keep 0,0,0 too (their step events lead, by action id) and the cave's stair is the instable
--      vortex; the library's table is the same as this one;
--   2. each stair walked as a player: Bot Tester 1 stands on a free square beside it, the stair's square takes a player
--      (Tile:queryAdd with the walk's flag), Creature:move onto it, and the engine's own teleport leaves the bot on the
--      destination;
--   3. each ordinary floor change of the cistern (z8-z11) and the entrance (33666,32271-32272,7) walked the same way;
--   4. the cistern as a maze: the walkable regions of z8-z11 (ground and no solid item: a creature does not split a
--      region; a stair or floor change belongs to a region but is not walked through), joined by what 2 and 3 measured.
--      From the entrance every region where a creature stands now is reached, and from every region reached the way out
--      (z7) is reached again: no trap. The Shiversleep cave behind "$" and its reward room (P0-G2, Waters of Life) are
--      joined by their scripts' moves (lib/quests/roshamuul_waters.lua): reached only through "$", left by the vortex
--      and the reward room's stairs, or the timers.
-- One visit at a time, each inside one Lua call (teleport beside, step, back home: no creature gets a turn), 0.8 s apart
-- (two teleports a visit; the engine allows 30 in 10 s). Puts back: the bot's place, health, mana and any field condition.
--   powershell -ExecutionPolicy Bypass -File deploy\tests\run.ps1 -Bots 1 -Seconds 120 rs1_cistern_stairs
local GAP = 800
local BOX = { x1 = 33645, y1 = 32245, x2 = 33730, y2 = 32310 }
local ENTRANCE = { Position(33666, 32271, 7), Position(33666, 32272, 7) }
local SHIVERSLEEP_CAVE = Position(33690, 32266, 10) -- a square of the cave "$" leads into
local RUINED = { [20142] = true, [20143] = true }

-- TibiaWiki "Roshamuul Cistern" (rev 1117021): letter, stair, destination; D, E, T, U are placed at startup; D, E, #
-- and X use the nearest squares of their rooms (our map lacks the real rows)
local STAIRS = {
	{ "A", 33669, 32268, 8, 33668, 32274, 10 }, { "B", 33672, 32257, 8, 33665, 32298, 10 }, { "C", 33680, 32257, 8, 33669, 32274, 9 },
	{ "D", 33700, 32260, 8, 33709, 32274, 9 }, { "E", 33706, 32260, 8, 33671, 32292, 8 }, { "F", 33703, 32288, 8, 33666, 32279, 8 },
	{ "G", 33698, 32284, 8, 33680, 32258, 8 }, { "H", 33671, 32291, 8, 33664, 32285, 10 }, { "I", 33665, 32279, 8, 33670, 32279, 11 },
	{ "J", 33666, 32275, 8, 33666, 32281, 11 }, { "K", 33669, 32273, 9, 33710, 32270, 10 }, { "L", 33668, 32273, 10, 33666, 32281, 11 },
	{ "M", 33663, 32285, 10, 33709, 32270, 10 }, { "N", 33676, 32279, 10, 33679, 32257, 8 }, { "O", 33724, 32267, 10, 33673, 32282, 11 },
	{ "P", 33708, 32270, 10, 33672, 32303, 10 }, { "Q", 33700, 32292, 10, 33676, 32280, 10 }, { "R", 33692, 32288, 10, 33673, 32277, 11 },
	{ "S", 33672, 32295, 10, 33698, 32285, 8 }, { "T", 33671, 32303, 10, 33666, 32276, 11 }, { "U", 33664, 32298, 10, 33666, 32279, 8 },
	{ "V", 33721, 32277, 10, 33666, 32276, 11 }, { "W", 33724, 32277, 10, 33691, 32290, 10 }, { "X", 33666, 32274, 11, 33722, 32277, 10 },
	{ "Y", 33665, 32276, 11, 33701, 32292, 10 }, { "Z", 33665, 32281, 11, 33690, 32287, 8 }, { "@", 33670, 32278, 11, 33669, 32270, 8 },
	{ "#", 33671, 32276, 11, 33698, 32260, 8 }, { "%", 33672, 32277, 11, 33723, 32268, 10 }, { "&", 33672, 32282, 11, 33680, 32258, 8 },
}
local SHUT = { Position(33659, 32287, 9) }
-- Waters of Life (P0-G2): "$" and the reward room's stairs lead by their step events (their map destination stays
-- 0,0,0); the cave's ruined stair is turned into the instable vortex at startup
local STAIRWAY = Position(33675, 32274, 11)
local SCRIPTED = { { pos = STAIRWAY, aid = 41206 }, { pos = Position(33682, 32273, 11), aid = 41209 } }
local VORTEX = { pos = Position(33683, 32274, 10), id = 20122, aid = 41207 }

local function key(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local function stairOn(tile)
	if not tile then
		return nil
	end
	for id in pairs(RUINED) do
		local item = tile:getItemById(id)
		if item then
			return item
		end
	end
	return nil
end

-- ground and no solid item: a creature standing there does not matter
local function open(tile)
	return tile ~= nil and tile:getGround() ~= nil and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:hasProperty(CONST_PROP_IMMOVABLEBLOCKSOLID)
end

-- a square entered but not walked through (a ruined stair, a teleport or a floor change)
local function passage(tile)
	return tile ~= nil and (tile:hasFlag(TILESTATE_TELEPORT) or tile:hasFlag(TILESTATE_FLOORCHANGE))
end

local DIRS = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }

-- a square beside `target` the bot can stand on: open, no passage, no creature, no magic field, takes a player
local function freeBeside(bot, target)
	for _, d in ipairs(DIRS) do
		local p = Position(target.x + d[1], target.y + d[2], target.z)
		local tile = Tile(p)
		if open(tile) and not passage(tile) and not tile:getTopCreature() and not tile:hasFlag(TILESTATE_MAGICFIELD) and tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE) == RETURNVALUE_NOERROR then
			return p
		end
	end
	return nil
end

-- the bot steps onto `target` from a free square beside it, as a player's step; returns where it stood before, where
-- the step left it, and a problem
local function stepOnto(bot, home, target)
	local beside = freeBeside(bot, target)
	if not beside then
		return nil, nil, "no free square beside " .. key(target)
	end
	bot:teleportTo(beside)
	if bot:getPosition() ~= beside then
		bot:teleportTo(home)
		return nil, nil, "could not stand on " .. key(beside)
	end
	local tile = Tile(target)
	local answer = tile and tile:queryAdd(bot, FLAG_IGNOREFIELDDAMAGE)
	if answer ~= RETURNVALUE_NOERROR then
		bot:teleportTo(home)
		return beside, nil, string.format("%s refuses a player (%s)", key(target), tostring(answer))
	end
	bot:move(tile, FLAG_IGNOREFIELDDAMAGE)
	local landed = bot:getPosition()
	bot:teleportTo(home)
	return beside, landed
end

return function(t)
	local bot = Player("Bot Tester 1")
	if not t.check(bot ~= nil, "Bot Tester 1 is online") then
		return t.done()
	end
	local home = bot:getPosition()
	local savedMana = bot:getMana()
	local function putBack()
		bot = Player("Bot Tester 1")
		if not bot then
			return
		end
		for _, condition in ipairs({ CONDITION_POISON, CONDITION_FIRE, CONDITION_ENERGY, CONDITION_BLEEDING, CONDITION_DROWN, CONDITION_CURSED }) do
			bot:removeCondition(condition)
		end
		if bot:getPosition() ~= home then
			bot:teleportTo(home)
		end
		bot:addHealth(bot:getMaxHealth())
		bot:addMana(savedMana - bot:getMana())
	end

	-- 1. the stairs on the live map
	local ok, err = pcall(function()
		local wrong = {}
		for _, s in ipairs(STAIRS) do
			local pos, dest = Position(s[2], s[3], s[4]), Position(s[5], s[6], s[7])
			local stair = stairOn(Tile(pos))
			local have = stair and stair:getDestination()
			local destTile = Tile(dest)
			if not stair then
				wrong[#wrong + 1] = s[1] .. ": no ruined stair at " .. key(pos)
			elseif not open(Tile(pos)) then
				wrong[#wrong + 1] = s[1] .. ": no floor under it, or a solid one (a step onto it is refused)"
			elseif have ~= dest then
				wrong[#wrong + 1] = string.format("%s: leads to %s, not %s", s[1], have and key(have) or "?", key(dest))
			elseif not open(destTile) or passage(destTile) then
				wrong[#wrong + 1] = s[1] .. ": its destination " .. key(dest) .. " is no square to stand on"
			end
		end
		t.check(#wrong == 0, string.format("the %d cistern stairs lead where TibiaWiki says (D, E, #, X on the nearest squares of their rooms)%s", #STAIRS, #wrong > 0 and (": " .. table.concat(wrong, "; ")) or ""))
		local shutWrong = {}
		for _, pos in ipairs(SHUT) do
			local stair = stairOn(Tile(pos))
			local have = stair and stair:getDestination()
			if not stair or not have or have.x ~= 0 or have.y ~= 0 or have.z ~= 0 then
				shutWrong[#shutWrong + 1] = key(pos) .. (stair and (" leads to " .. (have and key(have) or "?")) or " has no stair")
			end
		end
		for _, s in ipairs(SCRIPTED) do
			local stair = stairOn(Tile(s.pos))
			local have = stair and stair:getDestination()
			if not stair or not have or have.x ~= 0 or have.y ~= 0 or have.z ~= 0 or stair:getActionId() ~= s.aid then
				shutWrong[#shutWrong + 1] = key(s.pos) .. (stair and string.format(" leads to %s, action id %d", have and key(have) or "?", stair:getActionId()) or " has no stair")
			end
		end
		local vortexTile = Tile(VORTEX.pos)
		local vortex = vortexTile and vortexTile:getItemById(VORTEX.id)
		if not vortex or vortex:getActionId() ~= VORTEX.aid or stairOn(vortexTile) then
			shutWrong[#shutWrong + 1] = key(VORTEX.pos) .. " is not the instable vortex with action id 41207"
		end
		t.check(#shutWrong == 0, "the stair no source names stays shut (0,0,0); \"$\" and the reward room's stairs lead by their step events (0,0,0, action ids 41206 and 41209); the cave's stair is the instable vortex (41207)" .. (#shutWrong > 0 and (": " .. table.concat(shutWrong, "; ")) or ""))
		local same = Roshamuul ~= nil and #Roshamuul.CISTERN_STAIRS == #STAIRS
		if same then
			for i, s in ipairs(STAIRS) do
				local r = Roshamuul.CISTERN_STAIRS[i]
				same = same and r.letter == s[1] and r.pos == Position(s[2], s[3], s[4]) and r.dest == Position(s[5], s[6], s[7])
			end
		end
		t.check(same, "lib/quests/roshamuul.lua has the same table")
	end)
	if not ok then
		t.check(false, "Lua error in part 1: " .. tostring(err))
	end

	-- 2. and 3.: the visits (the stairs, then the floor changes found in the box, then the entrance)
	local visits = {}
	for _, s in ipairs(STAIRS) do
		visits[#visits + 1] = { label = "stair " .. s[1], target = Position(s[2], s[3], s[4]), expect = Position(s[5], s[6], s[7]) }
	end
	for z = 8, 11 do
		for y = BOX.y1, BOX.y2 do
			for x = BOX.x1, BOX.x2 do
				local tile = Tile(Position(x, y, z))
				if tile and tile:hasFlag(TILESTATE_FLOORCHANGE) and not stairOn(tile) then
					visits[#visits + 1] = { label = "floor change", target = Position(x, y, z) }
				end
			end
		end
	end
	for _, pos in ipairs(ENTRANCE) do
		visits[#visits + 1] = { label = "the entrance", target = pos }
	end
	t.log(string.format("%d visits: %d stairs, %d floor changes, 2 entrance squares", #visits, #STAIRS, #visits - #STAIRS - 2))

	local results = {}
	for i, v in ipairs(visits) do
		t.after(GAP * i, function(t)
			bot = Player("Bot Tester 1")
			if not bot then
				return
			end
			local okVisit, from, landed, problem = pcall(stepOnto, bot, home, v.target)
			if not okVisit then
				problem, from, landed = tostring(from), nil, nil
				bot:teleportTo(home)
			end
			results[i] = { from = from, landed = landed, problem = problem }
		end)
	end

	t.after(GAP * (#visits + 2), function(t)
		local okReport, errReport = pcall(function()
			bot = Player("Bot Tester 1")
			local stairsWrong, changes = {}, 0
			for i, v in ipairs(visits) do
				local r = results[i] or { problem = "never ran" }
				if v.expect then
					if r.problem or r.landed ~= v.expect then
						stairsWrong[#stairsWrong + 1] = string.format("%s: %s", v.label, r.problem or ("left the bot on " .. (r.landed and key(r.landed) or "?")))
					end
				elseif r.landed and r.landed ~= v.target then
					changes = changes + 1
				end
			end
			t.check(#stairsWrong == 0, string.format("a step onto each of the %d stairs leaves the bot on its destination%s", #STAIRS, #stairsWrong > 0 and (": " .. table.concat(stairsWrong, "; ")) or ""))
			t.check(changes == #visits - #STAIRS, string.format("each of the %d ordinary floor changes and entrance squares takes a player up or down (%d did)", #visits - #STAIRS, changes))

			-- 4. the regions
			local regionOf, regions = {}, {}
			for z = 8, 11 do
				for y = BOX.y1, BOX.y2 do
					for x = BOX.x1, BOX.x2 do
						local start = Position(x, y, z)
						if not regionOf[key(start)] and open(Tile(start)) and not passage(Tile(start)) then
							local id = #regions + 1
							local reg = { id = id, z = z, n = 0, creatures = 0 }
							regions[id] = reg
							local stack = { start }
							regionOf[key(start)] = id
							while #stack > 0 do
								local p = table.remove(stack)
								reg.n = reg.n + 1
								local tile = Tile(p)
								for _, c in ipairs(tile:getCreatures() or {}) do
									if c:isMonster() then
										reg.creatures = reg.creatures + 1
									end
								end
								if not passage(tile) then
									for _, d in ipairs(DIRS) do
										local q = Position(p.x + d[1], p.y + d[2], z)
										if q.x >= BOX.x1 and q.x <= BOX.x2 and q.y >= BOX.y1 and q.y <= BOX.y2 and not regionOf[key(q)] and open(Tile(q)) then
											regionOf[key(q)] = id
											stack[#stack + 1] = q
										end
									end
								end
							end
						end
					end
				end
			end
			local EXIT = "exit"
			local function regionAt(p)
				if not p then
					return nil
				end
				if p.z <= 7 or p.x < BOX.x1 or p.x > BOX.x2 or p.y < BOX.y1 or p.y > BOX.y2 then
					return EXIT
				end
				return regionOf[key(p)]
			end
			local edges = {}
			local function addEdge(a, b)
				if a and b and a ~= b then
					edges[a] = edges[a] or {}
					edges[a][b] = true
				end
			end
			local entry
			for i, v in ipairs(visits) do
				local r = results[i]
				if r and r.landed and r.landed ~= v.target then
					if v.label == "the entrance" then
						entry = entry or regionAt(r.landed)
					else
						-- every region beside the square can use it
						for _, d in ipairs(DIRS) do
							local side = Position(v.target.x + d[1], v.target.y + d[2], v.target.z)
							local sideTile = Tile(side)
							if open(sideTile) and not passage(sideTile) then
								addEdge(regionAt(side), regionAt(r.landed))
							end
						end
					end
				end
			end
			if not t.check(entry ~= nil and entry ~= EXIT, "the entrance stairs (33666,32271-32272,7) lead into the cistern") then
				return
			end
			local function reach(from)
				local seen, queue = { [from] = true }, { from }
				while #queue > 0 do
					local r = table.remove(queue, 1)
					for b in pairs(edges[r] or {}) do
						if b ~= EXIT and not seen[b] then
							seen[b] = true
							queue[#queue + 1] = b
						end
					end
				end
				return seen
			end
			-- the engine's moves only, then with Waters of Life's scripted ones (P0-G2): "$" into the cave, the vortex into
			-- the reward room, its stairs out (z7), the timers to the safe zone
			local engineReached = reach(entry)
			local cave = regionOf[key(SHIVERSLEEP_CAVE)]
			local W = Roshamuul and Roshamuul.Waters
			local room
			if W then
				room = regionAt(W.ROOM_ARRIVAL)
				local safe = regionAt(W.SAFE_ZONE)
				for _, d in ipairs(DIRS) do
					local side = Position(STAIRWAY.x + d[1], STAIRWAY.y + d[2], STAIRWAY.z)
					if open(Tile(side)) and not passage(Tile(side)) then
						addEdge(regionAt(side), regionAt(W.CHAMBER_ARRIVAL))
					end
				end
				addEdge(regionAt(W.CHAMBER_ARRIVAL), room)
				addEdge(room, regionAt(W.EXIT_TO))
				addEdge(regionAt(W.CHAMBER_ARRIVAL), safe)
				addEdge(room, safe)
			end
			local reached = reach(entry)
			local back = { [EXIT] = true }
			local changed = true
			while changed do
				changed = false
				for a, list in pairs(edges) do
					if not back[a] then
						for b in pairs(list) do
							if back[b] then
								back[a] = true
								changed = true
								break
							end
						end
					end
				end
			end
			local traps, missed, reachedCount, creaturesReached, creaturesAll = {}, {}, 0, 0, 0
			for id, reg in ipairs(regions) do
				creaturesAll = creaturesAll + reg.creatures
				if reached[id] then
					reachedCount = reachedCount + 1
					creaturesReached = creaturesReached + reg.creatures
					if not back[id] then
						traps[#traps + 1] = string.format("r%d (z%d, %d squares)", id, reg.z, reg.n)
					end
				elseif reg.creatures > 0 then
					missed[#missed + 1] = string.format("r%d (z%d, %d squares, %d creatures)%s", id, reg.z, reg.n, reg.creatures, id == cave and " (the Shiversleep cave)" or "")
				end
			end
			t.check(#traps == 0, string.format("no trap: from each of the %d regions reached the way out is reached again%s", reachedCount, #traps > 0 and (": " .. table.concat(traps, ", ")) or ""))
			t.check(#missed == 0 and creaturesAll > 0, string.format("every creature in the cistern (%d now) stands where a player can get from the entrance%s", creaturesAll, #missed > 0 and (": not reached " .. table.concat(missed, ", ")) or ""))
			t.check(W ~= nil and cave ~= nil and regionAt(W.CHAMBER_ARRIVAL) == cave and not engineReached[cave] and reached[cave] and back[cave] and room ~= nil and room ~= cave and reached[room] and back[room], "the Shiversleep cave behind \"$\" and its reward room (Waters of Life): reached only through \"$\"'s step event, left by the vortex and the reward room's stairs, or the timers")
			-- Waters of Life's three levers and "$": a square beside each reached from the entrance, no spine cut on the way
			local unreached = {}
			for _, target in ipairs({ Position(33677, 32276, 8), Position(33677, 32280, 8), Position(33698, 32262, 8), STAIRWAY }) do
				local beside = false
				for _, d in ipairs(DIRS) do
					local side = Position(target.x + d[1], target.y + d[2], target.z)
					local sideTile = Tile(side)
					beside = beside or (open(sideTile) and not passage(sideTile) and engineReached[regionAt(side)] ~= nil)
				end
				if not beside then
					unreached[#unreached + 1] = key(target)
				end
			end
			t.check(#unreached == 0, "Waters of Life's three levers and \"$\": each has a square beside it reached from the entrance" .. (#unreached > 0 and (": not " .. table.concat(unreached, ", ")) or ""))
		end)
		if not okReport then
			t.check(false, "Lua error in the report: " .. tostring(errReport))
		end
		putBack()
		bot = Player("Bot Tester 1")
		t.check(bot ~= nil and bot:getPosition() == home and bot:getHealth() == bot:getMaxHealth(), "Bot Tester 1 is home again, unhurt")
		t.done()
	end)
end
