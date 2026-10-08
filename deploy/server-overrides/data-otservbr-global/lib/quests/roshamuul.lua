-- LunarisOT (P0-G, quest lane 1): the Roshamuul Quest (truth sheet deploy/quests/truth/roshamuul-quest.md; owner
-- D-RS1, D-RS2: the island is open from day one, as our map is).
-- The Roshamuul Cistern's ruined stairs (MAP-003). On our map every one of them had destination 0,0,0, so the cistern
-- (z8-z11: 65 feversleeps and terrorsleeps, a tea cup, the Waters of Life levers) could not be entered.
-- TibiaWiki "Roshamuul Cistern" (rev 1117021, 2025-07-26) gives each stair's destination by letter; its four marked
-- floor maps (2014) say which stair is which letter (each letter read from the pictures' pixels and lined up with our
-- stairs), and TibiaWiki BR's "Mapa_Deep_Cisterns.png" confirms the pairs. Each stair is a teleport item
-- (20142/20143, items.xml type teleport): the engine moves whoever steps on it (players; monsters never step on a
-- teleport, tile.cpp) and throws items through, as with any teleporter. RS.setupCisternStairs (startup) sets each
-- destination on the map's item.
-- Our map differs from CipSoft's in three spots (a finding for a map chat): the north-east room of z8 lacks its top
-- rows (where D, E and #'s arrival are), the V/W room of z10 lacks its south rows (X's arrival) and T's square holds a
-- ruined foundation. Those stairs and arrivals use the nearest squares of the same rooms (`real` keeps TibiaWiki's
-- square), so every connection is the real one. Eleven stairs (A, B, C, F, G, I, J, L, N, Q, S) also stood on no
-- floor (the engine refuses a step onto a square without ground, tile.cpp): each gets the floor of a neighbour.
Roshamuul = Roshamuul or {}
local RS = Roshamuul

RS.RUINED_STAIRS = { 20142, 20143 }

-- letter = TibiaWiki's label; pos = the stair on our map; dest = where it leads; add = the stair is not on our map and
-- is placed at startup (with `remove`: the item on that square that a player could not pass); real = TibiaWiki's
-- square where ours differs
RS.CISTERN_STAIRS = {
	{ letter = "A", pos = Position(33669, 32268, 8), dest = Position(33668, 32274, 10) },
	{ letter = "B", pos = Position(33672, 32257, 8), dest = Position(33665, 32298, 10) },
	{ letter = "C", pos = Position(33680, 32257, 8), dest = Position(33669, 32274, 9) },
	{ letter = "D", pos = Position(33700, 32260, 8), dest = Position(33709, 32274, 9), add = 20142, real = { pos = Position(33700, 32257, 8) } },
	{ letter = "E", pos = Position(33706, 32260, 8), dest = Position(33671, 32292, 8), add = 20142, real = { pos = Position(33706, 32257, 8) } },
	{ letter = "F", pos = Position(33703, 32288, 8), dest = Position(33666, 32279, 8) },
	{ letter = "G", pos = Position(33698, 32284, 8), dest = Position(33680, 32258, 8) },
	{ letter = "H", pos = Position(33671, 32291, 8), dest = Position(33664, 32285, 10) },
	{ letter = "I", pos = Position(33665, 32279, 8), dest = Position(33670, 32279, 11) },
	{ letter = "J", pos = Position(33666, 32275, 8), dest = Position(33666, 32281, 11) },
	{ letter = "K", pos = Position(33669, 32273, 9), dest = Position(33710, 32270, 10) },
	{ letter = "L", pos = Position(33668, 32273, 10), dest = Position(33666, 32281, 11) },
	{ letter = "M", pos = Position(33663, 32285, 10), dest = Position(33709, 32270, 10) },
	{ letter = "N", pos = Position(33676, 32279, 10), dest = Position(33679, 32257, 8) },
	{ letter = "O", pos = Position(33724, 32267, 10), dest = Position(33673, 32282, 11) },
	{ letter = "P", pos = Position(33708, 32270, 10), dest = Position(33672, 32303, 10) },
	{ letter = "Q", pos = Position(33700, 32292, 10), dest = Position(33676, 32280, 10) },
	{ letter = "R", pos = Position(33692, 32288, 10), dest = Position(33673, 32277, 11) },
	{ letter = "S", pos = Position(33672, 32295, 10), dest = Position(33698, 32285, 8) },
	{ letter = "T", pos = Position(33671, 32303, 10), dest = Position(33666, 32276, 11), add = 20142, remove = 19592 },
	{ letter = "U", pos = Position(33664, 32298, 10), dest = Position(33666, 32279, 8), add = 20142 },
	{ letter = "V", pos = Position(33721, 32277, 10), dest = Position(33666, 32276, 11) },
	{ letter = "W", pos = Position(33724, 32277, 10), dest = Position(33691, 32290, 10) },
	{ letter = "X", pos = Position(33666, 32274, 11), dest = Position(33722, 32277, 10), real = { dest = Position(33721, 32279, 10) } },
	{ letter = "Y", pos = Position(33665, 32276, 11), dest = Position(33701, 32292, 10) },
	{ letter = "Z", pos = Position(33665, 32281, 11), dest = Position(33690, 32287, 8) },
	{ letter = "@", pos = Position(33670, 32278, 11), dest = Position(33669, 32270, 8) },
	{ letter = "#", pos = Position(33671, 32276, 11), dest = Position(33698, 32260, 8), real = { dest = Position(33697, 32257, 8) } },
	{ letter = "%", pos = Position(33672, 32277, 11), dest = Position(33723, 32268, 10) },
	{ letter = "&", pos = Position(33672, 32282, 11), dest = Position(33680, 32258, 8) },
}

-- Stairs that stay without a destination for now (P0-G2): "$" leads into the Shiversleep chamber (33693,32266,10),
-- which only players who pulled the three Waters of Life levers enter and whose only ways out are the vortex to the
-- reward room or a timed kick-out, none of them built yet (so it would be a trap); no source names the other three.
RS.CISTERN_SHUT = {
	{ letter = "$", pos = Position(33675, 32274, 11), real = { dest = Position(33693, 32266, 10) } },
	{ pos = Position(33659, 32287, 9) },
	{ pos = Position(33683, 32274, 10) },
	{ pos = Position(33682, 32273, 11) },
}

-- Squares whose teleport destination a startup script sets: tools/quest-audit (harness.lua) reads this list as it reads
-- the startup tables, so it does not report these stairs as "leads to 0,0,0" (they are 0,0,0 on the map file). rawget:
-- the harness answers an unknown global with a stand-in, which it never dumps.
StartupTeleports = rawget(_G, "StartupTeleports") or {}
for _, s in ipairs(RS.CISTERN_STAIRS) do
	StartupTeleports[#StartupTeleports + 1] = { itemId = false, itemPos = s.pos, by = "Roshamuul.CISTERN_STAIRS" }
end

-- the ruined stair on a square, or nil
function RS.stairAt(position)
	local tile = Tile(position)
	if not tile then
		return nil
	end
	for _, id in ipairs(RS.RUINED_STAIRS) do
		local item = tile:getItemById(id)
		if item then
			return item
		end
	end
	return nil
end

-- the floor of the first neighbour a player can stand on (orthogonal first): the floor a groundless stair gets (a wall
-- square's ground can be a solid item: Q's north neighbour, 19478)
function RS.neighbourGround(position)
	for _, d in ipairs({ { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
		local tile = Tile(Position(position.x + d[1], position.y + d[2], position.z))
		local ground = tile and tile:getGround()
		if ground and not ItemType(ground:getId()):isBlocking() and not tile:hasProperty(CONST_PROP_BLOCKSOLID) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:hasFlag(TILESTATE_FLOORCHANGE) then
			return ground:getId()
		end
	end
	return nil
end

-- Startup: places the stairs our map lacks, lays a floor under the stairs that stand on none and sets every
-- destination. Returns the number set, the floors laid and a list of problems (each logged by the caller as an error: a
-- stair or square missing means the map changed under the table).
function RS.setupCisternStairs()
	local set, floors, problems = 0, 0, {}
	for _, s in ipairs(RS.CISTERN_STAIRS) do
		local stair, problem = RS.stairAt(s.pos), nil
		if not stair and s.add then
			local tile = Tile(s.pos)
			if not tile then
				problem = "no square there"
			else
				local blocking = s.remove and tile:getItemById(s.remove)
				if blocking then
					blocking:remove()
				end
				stair = Game.createItem(s.add, 1, s.pos)
			end
		end
		if not problem and not stair then
			problem = "no ruined stair there"
		elseif not problem and not Tile(s.dest) then
			problem = "no square at its destination " .. s.dest:toString()
		end
		if not problem and not Tile(s.pos):getGround() then
			local groundId = RS.neighbourGround(s.pos)
			if groundId and Game.createItem(groundId, 1, s.pos) and Tile(s.pos):getGround() then
				floors = floors + 1
			else
				problem = "no floor could be laid under it"
			end
		end
		if problem then
			problems[#problems + 1] = string.format("stair %s at %s: %s", s.letter, s.pos:toString(), problem)
		else
			stair:setDestination(s.dest)
			set = set + 1
		end
	end
	return set, floors, problems
end
