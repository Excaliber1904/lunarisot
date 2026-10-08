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

-- The Giant Traverse (Lower Roshamuul): mortar for Mortis's bridge. TibiaWiki "Roshamuul Quest/Spoiler" (rev 1104388):
-- a pick on a gravel stone gives fine gravel half the time, else a frazzlemaw, and the stone is back after a minute;
-- ten fine gravels used while an empty bucket is carried fill it, ten chalk spots likewise (a spot is back after 2
-- minutes); gravel and chalk mixed, water added, and the bucket of mortar goes into a trough by Mortis (100 inquisition
-- gold at Sandomo). The counts are the character's ("the variable applies to your character until you fill the
-- bucket"): storages. The messages: TibiaWiki and TibiaWiki BR's 2013 screenshots.
RS.BUCKET = 2873
RS.PER_BUCKET = 10
RS.GRAVEL = { STONE = 20135, FINE = 20133, CRUSHED = 20134, FILLED = 20053 }
RS.CHALK = { SPOT = 20125, RESIDUE = 20136, FILLED = 20054 }
RS.STONE_BACK_MS = 60 * 1000
RS.STONE_WAIT_MS, RS.STONE_WAIT_TRIES = 5 * 1000, 12
RS.CHALK_BACK_MS = 2 * 60 * 1000
RS.FRAZZLEMAWS_PER_STONE = 3
-- Lower Roshamuul's chalk caves (our map's 58 chalk squares there lie in x 33549-33578, y 32535-32570, z 8): the only
-- chalk that counts (the map has chalk elsewhere too: The Secret Library's patch and 48 squares near 34060,31497,11)
RS.CHALK_CAVES = { x1 = 33545, y1 = 32530, x2 = 33585, y2 = 32575, z = 8 }

-- the stone back on its square a minute after the pick, its fine gravel used or not. A creature standing on the
-- (walkable) fine gravel would end up inside the stone: then it waits, 5 s at a time, up to a minute more (addEvent:
-- the position only)
function RS.stoneBack(position, tries)
	local tile = Tile(position)
	local item = tile and (tile:getItemById(RS.GRAVEL.FINE) or tile:getItemById(RS.GRAVEL.CRUSHED))
	if not item then
		return
	end
	tries = tries or 0
	if tile:getTopCreature() and tries < RS.STONE_WAIT_TRIES then
		addEvent(RS.stoneBack, RS.STONE_WAIT_MS, position, tries + 1)
		return
	end
	item:transform(RS.GRAVEL.STONE)
end

-- the frazzlemaws a stone's crushing brought, by stone square (at most nine stones, three ids each)
local stoneFrazzlemaws = {}

-- A cap of ours: a stone's frazzlemaws have no spawn, so they stay until killed, and the stone is back every minute;
-- while three of its own are alive, a stone brings no more
local function frazzlemawAt(position)
	local key = position.x .. "," .. position.y .. "," .. position.z
	local alive = {}
	for _, id in ipairs(stoneFrazzlemaws[key] or {}) do
		if Creature(id) then
			alive[#alive + 1] = id
		end
	end
	if #alive < RS.FRAZZLEMAWS_PER_STONE then
		local monster = Game.createMonster("Frazzlemaw", position)
		if monster then
			alive[#alive + 1] = monster:getId()
		end
	end
	stoneFrazzlemaws[key] = alive
end

-- a pick used on a gravel stone (scripts/lib/register_actions.lua, onUsePick)
function RS.crushStone(player, stone)
	local position = stone:getPosition()
	if math.random(100) > 50 then
		stone:transform(RS.GRAVEL.FINE)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Crushing the stone produces some fine gravel.")
	else
		stone:transform(RS.GRAVEL.CRUSHED)
		frazzlemawAt(position)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Crushing the stone yields nothing but slightly finer, yet still unusable rubble.")
	end
	addEvent(RS.stoneBack, RS.STONE_BACK_MS, position)
	return true
end

-- one more fine gravel or chalk spot for the character's bucket: the tenth fills the empty bucket carried (the count
-- is kept in `key` until then); false without an empty bucket
local function addToBucket(player, key, filledId)
	local bucket = player:getItemById(RS.BUCKET, true, 0)
	if not bucket then
		return false
	end
	local count = math.max(0, player:getStorageValue(key)) + 1
	if count >= RS.PER_BUCKET then
		bucket:transform(filledId)
		count = 0
	end
	player:setStorageValue(key, count)
	return true
end

-- fine gravel used (scripts/quests/roshamuul_quest/actions_gravel.lua): it is gathered and the crushed stone stays
function RS.gatherGravel(player, item)
	if not addToBucket(player, Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Gravel_Count, RS.GRAVEL.FILLED) then
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end
	item:transform(RS.GRAVEL.CRUSHED)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You gather some fine gravel.")
	return true
end

-- chalk used (scripts/quests/roshamuul_quest/actions_chalk.lua): the spot turns into residues for 2 minutes; false
-- outside Lower Roshamuul's caves (the engine's "You cannot use this object.")
function RS.gatherChalk(player, item)
	local p, c = item:getPosition(), RS.CHALK_CAVES
	if p.z ~= c.z or p.x < c.x1 or p.x > c.x2 or p.y < c.y1 or p.y > c.y2 then
		return false
	end
	if not addToBucket(player, Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Chalk_Count, RS.CHALK.FILLED) then
		item:getPosition():sendMagicEffect(CONST_ME_POFF)
		return true
	end
	item:transform(RS.CHALK.RESIDUE)
	-- this residue's own 2 minutes: items.xml gives chalk residues 30 seconds, which The Secret Library's fine chalk
	-- keeps (actions_chalk.lua), and item:setDuration would change the item type, every residue
	item:setAttribute(ITEM_ATTRIBUTE_DURATION, RS.CHALK_BACK_MS)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You fill some of the fine chalk into a bucket.")
	return true
end

-- Sandomo's inquisition gold (npc/sandomo.lua). TibiaWiki's spoiler: a mortar delivered 100, a frazzlemaw or a silencer
-- killed 1 ("repairs"). The counters run until Sandomo adds their gold to his book (Roshamuul_Gold_Record); 100 gold
-- from the book is one cluster of solace.
RS.REPAIRS = { { key = "Roshamuul_Mortar_Thrown", gold = 100 }, { key = "Roshamuul_Killed_Frazzlemaws", gold = 1 }, { key = "Roshamuul_Killed_Silencers", gold = 1 } }
RS.CLUSTER, RS.GOLD_PER_CLUSTER = 20062, 100

local function counted(player, name)
	return math.max(0, player:getStorageValue(Storage.Quest.U10_30.RoshamuulQuest[name]))
end

-- the mortar, frazzlemaws and silencers counted so far
function RS.repairs(player)
	return counted(player, "Roshamuul_Mortar_Thrown"), counted(player, "Roshamuul_Killed_Frazzlemaws"), counted(player, "Roshamuul_Killed_Silencers")
end

-- the gold the repairs' counters are worth
function RS.repairsGold(player)
	local gold = 0
	for _, r in ipairs(RS.REPAIRS) do
		gold = gold + counted(player, r.key) * r.gold
	end
	return gold
end

-- all the gold earned and not yet in Sandomo's book
function Player.getInquisitionGold(self)
	return RS.repairsGold(self)
end

function RS.goldRecord(player)
	return counted(player, "Roshamuul_Gold_Record")
end

-- Sandomo's book: the earned gold added to the record and the counters back to 0, in this one call (storages: they
-- reach the database together, with the player's save). Returns the gold added.
function RS.bookGold(player)
	local gold = player:getInquisitionGold()
	player:setStorageValue(Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Gold_Record, RS.goldRecord(player) + gold)
	for _, r in ipairs(RS.REPAIRS) do
		player:setStorageValue(Storage.Quest.U10_30.RoshamuulQuest[r.key], 0)
	end
	return gold
end

-- the free bag slots a stack of clusters can go into: the backpack's and those of the containers in it, quivers left
-- out (they take ammunition only; Container:getEmptySlots(true) counts them too, and a stack that finds no slot falls
-- on the player's square)
local function clusterSlots(backpack)
	local slots = backpack:getEmptySlots(false)
	for _, item in ipairs(backpack:getItems(true)) do
		if item:isContainer() and not ItemType(item:getId()):isQuiver() then
			slots = slots + item:getEmptySlots(false)
		end
	end
	return slots
end

-- clusters of solace for gold from the book: enough gold, then room for them (capacity, and a free bag slot for each
-- stack of 100), then the clusters, then the gold taken from the book, all in this one call (the clusters in the bags
-- and the storage reach the database together, with the player's save). Returns true, or false and why ("gold" or
-- "room").
function RS.tradeClusters(player, count)
	local record = RS.goldRecord(player)
	if count * RS.GOLD_PER_CLUSTER > record then
		return false, "gold"
	end
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	if not backpack or not backpack:isContainer() then
		return false, "room"
	end
	-- the weight of one times the count: ItemType:getWeight(count) reads a 16-bit count
	if player:getFreeCapacity() < ItemType(RS.CLUSTER):getWeight() * count or clusterSlots(backpack) < math.ceil(count / 100) then
		return false, "room"
	end
	player:addItem(RS.CLUSTER, count)
	player:setStorageValue(Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Gold_Record, record - count * RS.GOLD_PER_CLUSTER)
	return true
end

-- The troughs for the mortar (20216, blocking): none on our map. TibiaWiki: "Located on the bridge in Roshamuul near
-- Mortis". TibiaWiki BR's two screenshots (2013-11-27) show two troughs in one row, one square apart, on the bridge then
-- being built, a few rows north of Mortis; our bridge (the finished one) is three squares wide, so they stand on its two
-- outer lanes, four rows north of Mortis's square (he walks two squares at most), the middle lane free. The squares are
-- ours: no source gives today's (truth sheet, open questions).
RS.TROUGH = 20216
RS.TROUGHS = { Position(33536, 32499, 5), Position(33538, 32499, 5) }

-- Startup: places the troughs (none placed twice). Returns the number placed and a list of problems.
function RS.setupTroughs()
	local placed, problems = 0, {}
	for _, pos in ipairs(RS.TROUGHS) do
		local tile = Tile(pos)
		if not tile or not tile:getGround() then
			problems[#problems + 1] = "no square at " .. pos:toString()
		elseif tile:getItemById(RS.TROUGH) then
			placed = placed + 1
		elseif Game.createItem(RS.TROUGH, 1, pos) then
			placed = placed + 1
		else
			problems[#problems + 1] = "the trough could not be placed at " .. pos:toString()
		end
	end
	return placed, problems
end

-- The cave ramps (the map's action id 1500 on its five ramp stairs; scripts/quests/roshamuul_quest/
-- movements_lower_roshamuul.lua): a ramp leads into one of the caves below, not necessarily its own, and which one
-- changes every 2 minutes (TibiaWiki: "Each ramp has a destination which changes every 2 minutes"). The sixth cave is the
-- lava cave, left by its instable vortex.
RS.RAMP_AID = 1500
RS.RAMP_SECONDS = 2 * 60
RS.RAMPS = { Position(33560, 32525, 7), Position(33554, 32545, 7), Position(33573, 32547, 7), Position(33543, 32562, 7), Position(33579, 32567, 7) }
RS.CAVES = { Position(33560, 32523, 8), Position(33554, 32543, 8), Position(33573, 32545, 8), Position(33543, 32560, 8), Position(33579, 32565, 8), Position(33527, 32597, 8) }
local rampWindow, rampCave = nil, {}

-- the cave a ramp square leads to now (each ramp's cave drawn again when a new 2-minute window starts), or nil
function RS.rampDestination(position)
	local window = math.floor(os.time() / RS.RAMP_SECONDS)
	if window ~= rampWindow then
		rampWindow = window
		for i = 1, #RS.RAMPS do
			rampCave[i] = math.random(#RS.CAVES)
		end
	end
	for i, ramp in ipairs(RS.RAMPS) do
		if ramp == position then
			return RS.CAVES[rampCave[i]]
		end
	end
	return nil
end
