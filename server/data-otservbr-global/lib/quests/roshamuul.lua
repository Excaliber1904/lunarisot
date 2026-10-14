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

-- Stairs that stay without a destination: one no source names. (P0-G2: "$", into the Shiversleep chamber, the chamber's
-- stair, now its instable vortex, and the reward room's stairs out are Waters of Life's: lib/quests/roshamuul_waters.lua,
-- their step events by the action ids RS.UPPER_OBJECTS gives them.)
RS.CISTERN_SHUT = {
	{ pos = Position(33659, 32287, 9) },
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
-- killed 1 ("repairs"); a horn blown at the great wall 100, a maw shrine desecrated 10, a resonating chamber used on the
-- Silencer Plateau 50, a Sight of Surrender killed 10 ("destroying"). The counters run until Sandomo adds their gold to
-- his book (Roshamuul_Gold_Record); 100 gold from the book is one cluster of solace.
RS.REPAIRS = { { key = "Roshamuul_Mortar_Thrown", gold = 100 }, { key = "Roshamuul_Killed_Frazzlemaws", gold = 1 }, { key = "Roshamuul_Killed_Silencers", gold = 1 } }
RS.DESTROYING = {
	{ key = "Roshamuul_Horns_Blown", gold = 100 },
	{ key = "Roshamuul_Shrines_Desecrated", gold = 10 },
	{ key = "Roshamuul_Silencers_Lured", gold = 50 },
	{ key = "Roshamuul_Killed_Sights", gold = 10 },
}
RS.CLUSTER, RS.GOLD_PER_CLUSTER = 20062, 100

local function counted(player, name)
	return math.max(0, player:getStorageValue(Storage.Quest.U10_30.RoshamuulQuest[name]))
end

-- the mortar, frazzlemaws and silencers counted so far
function RS.repairs(player)
	return counted(player, "Roshamuul_Mortar_Thrown"), counted(player, "Roshamuul_Killed_Frazzlemaws"), counted(player, "Roshamuul_Killed_Silencers")
end

-- the horns, shrines, lured silencers and Sights of Surrender counted so far
function RS.destroying(player)
	return counted(player, "Roshamuul_Horns_Blown"), counted(player, "Roshamuul_Shrines_Desecrated"), counted(player, "Roshamuul_Silencers_Lured"), counted(player, "Roshamuul_Killed_Sights")
end

local function goldOf(player, list)
	local gold = 0
	for _, r in ipairs(list) do
		gold = gold + counted(player, r.key) * r.gold
	end
	return gold
end

-- the gold the repairs' counters are worth
function RS.repairsGold(player)
	return goldOf(player, RS.REPAIRS)
end

-- the gold the destroying's counters are worth
function RS.destroyingGold(player)
	return goldOf(player, RS.DESTROYING)
end

-- all the gold earned and not yet in Sandomo's book
function Player.getInquisitionGold(self)
	return RS.repairsGold(self) + RS.destroyingGold(self)
end

function RS.goldRecord(player)
	return counted(player, "Roshamuul_Gold_Record")
end

-- LunarisOT (P0-G2): the Quest Log's "Roshamuul (Lower Roshamuul)" texts for Sandomo's two kinds of work ("repairs":
-- The Giant Traverse; "walls": The Walls of Roshamuul, with the Never Surrender count, TibiaWiki "Never Surrender"). Ours:
-- no source records a mission text (truth sheet, Quest Log).
function RS.lowerLog(player, which)
	if which == "repairs" then
		return string.format("Sandomo of the inquisition pays for the repairs of the Giant Traverse: mortar thrown into the troughs on the bridge, frazzlemaws and silencers killed. Not yet in his book: %d mortar, %d frazzlemaws, %d silencers.", RS.repairs(player))
	end
	local horns, shrines, lured, sights = RS.destroying(player)
	local surrender = player:hasAchievement("Never Surrender") and 100 or math.min(100, tonumber(player:kv():scoped("achievements"):get("Never Surrender-progress")) or 0)
	return string.format("Sandomo pays for the destroying at the Walls of Roshamuul: horns blown at the great wall, maw shrines desecrated, silencers lured into the resonating chambers, Sights of Surrender killed. Not yet in his book: %d horns, %d shrines, %d silencers, %d Sights of Surrender. Never Surrender: %d/100.", horns, shrines, lured, sights, surrender)
end

-- Sandomo's book: the earned gold added to the record and the counters back to 0, in this one call (storages: they
-- reach the database together, with the player's save). Returns the gold added.
function RS.bookGold(player)
	local gold = player:getInquisitionGold()
	player:setStorageValue(Storage.Quest.U10_30.RoshamuulQuest.Roshamuul_Gold_Record, RS.goldRecord(player) + gold)
	for _, list in ipairs({ RS.REPAIRS, RS.DESTROYING }) do
		for _, r in ipairs(list) do
			player:setStorageValue(Storage.Quest.U10_30.RoshamuulQuest[r.key], 0)
		end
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

-- LunarisOT (P0-G2): the Upper Roshamuul tasks' rewards. Room for `count` of an item (capacity, and a free bag slot for
-- each stack of 100 or for each piece of an item that does not stack); nothing is given without it, so nothing falls on
-- the floor or is lost (a stack added to a full inventory can lose its rest: tracker finding (101)). Returns true, or
-- false and the engine's own reason (RETURNVALUE_NOTENOUGHCAPACITY, RETURNVALUE_NOTENOUGHROOM).
function RS.room(player, itemId, count)
	count = count or 1
	local itemType = ItemType(itemId)
	local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
	-- the weight of one times the count: ItemType:getWeight(count) reads a 16-bit count
	if player:getFreeCapacity() < itemType:getWeight() * count then
		return false, RETURNVALUE_NOTENOUGHCAPACITY
	end
	local stacks = itemType:isStackable() and math.ceil(count / 100) or count
	if not backpack or not backpack:isContainer() or clusterSlots(backpack) < stacks then
		return false, RETURNVALUE_NOTENOUGHROOM
	end
	return true
end

-- the reward given when there is room for all of it, else the engine's message and nothing given (true or false)
function RS.give(player, itemId, count)
	local ok, why = RS.room(player, itemId, count)
	if not ok then
		player:sendCancelMessage(why)
		return false
	end
	player:addItem(itemId, count or 1)
	return true
end

-- a storage's value, 0 when it was never set
function RS.value(player, key)
	return math.max(0, player:getStorageValue(key))
end

-- the Quest Log's "Roshamuul" entry (Upper Roshamuul's tasks) appears with the first of them
function RS.startUpper(player)
	local key = Storage.Quest.U10_30.RoshamuulQuest.Questline
	if player:getStorageValue(key) < 1 then
		player:setStorageValue(key, 1)
	end
end

-- the achievement Sleepwalking (346; TibiaWiki BR): Ancient Dreams handed in at least once, A Cup of Tea ("Private
-- Investeagator") and Waters of Life done. Each of the three calls this when it is done; the last one awards it.
function RS.checkSleepwalking(player)
	local K = Storage.Quest.U10_30.RoshamuulQuest
	if player:hasAchievement("Sleepwalking") then
		return false
	end
	if RS.value(player, K.AncientDreamsNext) > 0 and player:getStorageValue(K.CupOfTea) >= 2 and player:getStorageValue(K.WatersOfLife) >= 3 then
		player:addAchievement("Sleepwalking")
		return true
	end
	return false
end

-- LunarisOT (P0-G2): Upper Roshamuul's objects our map lacks, placed at startup, and the action ids the tasks' objects
-- get (startup/README.md: 41200-41249). place = the item placed on that square (none placed twice); uid/aid = the id it
-- gets; on = an item already on the square that gets the id instead (turned into `transform` first, if given). Each
-- entry names what it is for.
RS.UPPER_OBJECTS = {
	{ what = "the Roshamuul Mines' box (Ancient Dreams)", place = 2469, pos = Position(33691, 32346, 8), uid = 41200 },
	{ what = "the cistern's first lever (Waters of Life)", on = 9110, pos = Position(33677, 32276, 8), aid = 41205 },
	{ what = "the cistern's second lever (Waters of Life; on the ruined foundation beside TibiaWiki's mark)", place = 9110, pos = Position(33677, 32280, 8), aid = 41205 },
	{ what = "the cistern's third lever (Waters of Life; on the ruined foundation beside TibiaWiki's mark)", place = 9110, pos = Position(33698, 32262, 8), aid = 41205 },
	{ what = "the stairway \"$\" into the Shiversleep chamber (Waters of Life)", on = 20142, pos = Position(33675, 32274, 11), aid = 41206 },
	{ what = "the chamber's instable vortex to the reward room (Waters of Life; a ruined stair no source names, there)", on = 20143, transform = 20122, pos = Position(33683, 32274, 10), aid = 41207 },
	{ what = "the reward room's pile of bones (Waters of Life)", place = 4285, pos = Position(33682, 32271, 11), uid = 41208 },
	{ what = "the reward room's stairs out (Waters of Life)", on = 20143, pos = Position(33682, 32273, 11), aid = 41209 },
	{ what = "the stony pond's north-west piece (Mend What's Broken)", on = 20316, pos = Position(33719, 32397, 7), aid = 41212 },
	{ what = "the stony pond's north-east piece (Mend What's Broken)", on = 20317, pos = Position(33720, 32397, 7), aid = 41212 },
	{ what = "the stony pond's south-east piece (Mend What's Broken)", on = 20318, pos = Position(33720, 32398, 7), aid = 41212 },
	{ what = "the stony pond's south-west piece (Mend What's Broken)", on = 20319, pos = Position(33719, 32398, 7), aid = 41212 },
	{ what = "the pond room's chest (Mend What's Broken)", on = 2472, pos = Position(33718, 32400, 8), uid = 41213 },
	{ what = "the pond room's stairs out (Mend What's Broken)", on = 20143, pos = Position(33720, 32399, 8), aid = 41214 },
	{ what = "the stairs among the tar into the bookcase room (Soothing Bad Dreams)", on = 20142, pos = Position(33686, 32417, 7), aid = 41215 },
	{ what = "the aqueduct's stairs up into the eerie room (Soothing Bad Dreams)", on = 20142, pos = Position(33687, 32404, 7), aid = 41216 },
	{ what = "the bookcase room's east stairs out (Soothing Bad Dreams)", on = 20142, pos = Position(33688, 32414, 7), aid = 41217 },
	{ what = "the bookcase room's west stairs (Soothing Bad Dreams; a pocket of its own)", on = 20142, pos = Position(33684, 32414, 7), aid = 41217 },
	{ what = "the eerie room's stairs out (Soothing Bad Dreams)", on = 20142, pos = Position(33687, 32397, 6), aid = 41217 },
	{ what = "the bookcase room's bookcase (Soothing Bad Dreams)", on = 2435, pos = Position(33686, 32414, 7), uid = 41218 },
	{ what = "the eerie room's pile of bones (Soothing Bad Dreams; our map has no container there)", place = 4285, pos = Position(33685, 32396, 6), uid = 41219 },
	-- The First Mate's eight messages in bottles our map lacks (lib/quests/roshamuul_firstmate.lua: the open water nearest
	-- to TibiaWiki BR's marks; "Three", "bedded" and "stones" float on our map already)
	{ what = "the message in a bottle 'green' (The First Mate)", place = 20168, pos = Position(33490, 32542, 7) },
	{ what = "the message in a bottle 'you' (The First Mate)", place = 20168, pos = Position(33493, 32531, 7) },
	{ what = "the message in a bottle 'will' (The First Mate)", place = 20168, pos = Position(33498, 32468, 7) },
	{ what = "the message in a bottle 'show' (The First Mate)", place = 20168, pos = Position(33519, 32439, 7) },
	{ what = "the message in a bottle 'where' (The First Mate)", place = 20168, pos = Position(33729, 32462, 7) },
	{ what = "the message in a bottle 'in' (The First Mate)", place = 20168, pos = Position(33699, 32508, 7) },
	{ what = "the message in a bottle 'to' (The First Mate)", place = 20168, pos = Position(33685, 32526, 7) },
	{ what = "the message in a bottle 'dig.' (The First Mate)", place = 20168, pos = Position(33575, 32564, 7) },
}

-- Startup: places the objects and sets their ids. Returns the number done and a list of problems.
function RS.setupUpperObjects()
	local done, problems = 0, {}
	for _, o in ipairs(RS.UPPER_OBJECTS) do
		local tile = Tile(o.pos)
		local item = tile and (tile:getItemById(o.place or o.on) or (o.transform and tile:getItemById(o.transform)))
		if not item and tile and o.place then
			item = Game.createItem(o.place, 1, o.pos)
		end
		if item and o.transform and item:getId() ~= o.transform then
			-- a transform to another type makes a new item: it is looked up again before its ids are set
			item:transform(o.transform)
			item = tile:getItemById(o.transform)
		end
		if not item then
			problems[#problems + 1] = string.format("%s at %s: %s", o.what, o.pos:toString(), tile and "no item " .. (o.place or o.on) or "no square")
		else
			if o.uid then
				item:setAttribute(ITEM_ATTRIBUTE_UNIQUEID, o.uid)
			end
			if o.aid then
				item:setActionId(o.aid)
			end
			done = done + 1
		end
	end
	return done, problems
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

-- The Walls of Roshamuul (Lower Roshamuul; TibiaWiki's spoiler, TibiaWiki BR's page and its 2013-2015 screenshots).
-- Each task adds to Sandomo's "destroying" tally (RS.DESTROYING).

-- one more of a task in Sandomo's tally (its storage's name in Storage.Quest.U10_30.RoshamuulQuest)
function RS.addCount(player, name)
	local key = Storage.Quest.U10_30.RoshamuulQuest[name]
	player:setStorageValue(key, math.max(0, player:getStorageValue(key)) + 1)
	RS.startLower(player)
end

-- LunarisOT (P0-G2): the Quest Log's "Roshamuul (Lower Roshamuul)" entry (catalog 061_roshamuul_lower.lua) appears with
-- the first deed Sandomo counts or the first message in a bottle
function RS.startLower(player)
	local key = Storage.Quest.U10_30.RoshamuulQuest.LowerQuestline
	if player:getStorageValue(key) < 1 then
		player:setStorageValue(key, 1)
	end
end

-- an item a "use with" aimed at (a plain Use passes a table without methods)
local function aimedItem(target)
	return type(target) == "userdata" and target:isItem()
end

-- Blowing horns: a mouthpiece (the camp's box, one a day: scripts/quests/bigfoot_burden/actions_mouthpiece.lua) used
-- with a crude horn of bone (a large pile of various bones: actions_bone.lua) makes a crude horn with mouthpiece. Blown
-- at the great wall between Guzzlemaw Valley and Upper Roshamuul ("any part of the wall": the line of strange walls at
-- y 32448-32449, x 33605-33654 on floor 7) it is used up, 100 gold. Each horn expires 24 hours after it is made
-- (items.xml; the joined horn starts its own 24 hours).
RS.HORN, RS.HORN_WITH_MOUTHPIECE, RS.MOUTHPIECE = 20055, 20056, 20057
RS.GREAT_WALL = { ids = { [19447] = true, [19498] = true }, x1 = 33605, x2 = 33654, y1 = 32448, y2 = 32449, z = 7 }

-- the mouthpiece with the horn (either way round): the horn with mouthpiece; false for anything else
function RS.assembleHorn(player, item, target)
	local pair = { [RS.HORN] = RS.MOUTHPIECE, [RS.MOUTHPIECE] = RS.HORN }
	if not aimedItem(target) or pair[item:getId()] ~= target:getId() then
		return false
	end
	local horn, mouthpiece = item, target
	if item:getId() == RS.MOUTHPIECE then
		horn, mouthpiece = target, item
	end
	if not mouthpiece:remove(1) then
		return false
	end
	horn:transform(RS.HORN_WITH_MOUTHPIECE)
	return true
end

-- the horn with mouthpiece blown at the great wall (TibiaWiki BR's screenshot: the message); false anywhere else
function RS.blowHorn(player, horn, target)
	local w = RS.GREAT_WALL
	if not aimedItem(target) or not w.ids[target:getId()] then
		return false
	end
	local p = target:getPosition()
	if p.z ~= w.z or p.x < w.x1 or p.x > w.x2 or p.y < w.y1 or p.y > w.y2 or not horn:remove(1) then
		return false
	end
	RS.addCount(player, "Roshamuul_Horns_Blown")
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "A short blow, yet the deafening sound lingers and swells. You hold your ears as the noise shatters part of the wall before you.")
	return true
end

-- Desecrating shrines: a silencer excretion used on the skull of one of the twelve maw shrines (TibiaWiki's marks, each a
-- skull 5015 on our map; two more such skulls at 33697-33699,32454 are no marked shrine): 10 gold, a guzzlemaw comes,
-- and for 10 minutes the skull is "a desecrated skull" (BR's screenshots; no object of ours looks so: the skull's name
-- says it) and takes no excretion.
RS.EXCRETION, RS.SHRINE_SKULL = 20165, 5015
RS.SHRINE_SOILED_SECONDS = 10 * 60
RS.SHRINES = {
	Position(33536, 32469, 7), Position(33568, 32453, 7), Position(33596, 32462, 7), Position(33584, 32493, 7),
	Position(33626, 32493, 7), Position(33652, 32469, 7), Position(33651, 32489, 7), Position(33630, 32509, 7),
	Position(33653, 32509, 7), Position(33681, 32522, 7), Position(33687, 32499, 7), Position(33676, 32479, 7),
}
-- shrine square ("x,y,z") -> os.time() when it takes an excretion again (twelve at most); kept through a /reload of
-- the libs (Roshamuul survives it, and so do the timers)
RS.soiledUntil = RS.soiledUntil or {}

local function squareKey(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

-- the skull clean again (addEvent: the position and the end its desecration set, as a token: a timer whose shrine was
-- soiled anew since does nothing, the later desecration has its own; L54)
local function cleanShrine(position, untilTime)
	local key = squareKey(position)
	if RS.soiledUntil[key] ~= untilTime then
		return
	end
	RS.soiledUntil[key] = nil
	local tile = Tile(position)
	local skull = tile and tile:getItemById(RS.SHRINE_SKULL)
	if skull then
		skull:removeAttribute(ITEM_ATTRIBUTE_NAME)
	end
end

-- an excretion used on a shrine's skull; false on anything else, and on a shrine still desecrated
function RS.desecrateShrine(player, excretion, target)
	if not aimedItem(target) or target:getId() ~= RS.SHRINE_SKULL then
		return false
	end
	local p = target:getPosition()
	local shrine = false
	for _, s in ipairs(RS.SHRINES) do
		shrine = shrine or s == p
	end
	local key = squareKey(p)
	if not shrine or (RS.soiledUntil[key] or 0) > os.time() or not excretion:remove(1) then
		return false
	end
	local untilTime = os.time() + RS.SHRINE_SOILED_SECONDS
	RS.soiledUntil[key] = untilTime
	target:setAttribute(ITEM_ATTRIBUTE_NAME, "desecrated skull")
	addEvent(cleanShrine, RS.SHRINE_SOILED_SECONDS * 1000, Position(p.x, p.y, p.z), untilTime)
	Game.createMonster("Guzzlemaw", p)
	RS.addCount(player, "Roshamuul_Shrines_Desecrated")
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Desecrating their altar will most likely demoralise the Frazzlemaws, making them very angry in the process.")
	return true
end

-- Silencers leave an excretion now and then while they fight (TibiaWiki: "Silencers produce it randomly when they have a
-- target"; it decays after 60 minutes, items.xml). How often is ours: 1 in 100 a think (about a second), so about one
-- in a fight of a minute and a half; never where one lies already. (creaturescripts_lower_roshamuul.lua)
RS.EXCRETION_CHANCE = 1
function RS.silencerThink(silencer)
	if not silencer:getTarget() or math.random(100) > RS.EXCRETION_CHANCE then
		return
	end
	local p = silencer:getPosition()
	local tile = Tile(p)
	if tile and not tile:getItemById(RS.EXCRETION) then
		local excretion = Game.createItem(RS.EXCRETION, 1, p)
		if excretion then
			excretion:decay() -- its 60 minutes start now (Game.createItem starts no decay)
		end
	end
end

-- The 89 excretions our map holds (`tools/mapaudit` FIND=20165 on otservbr.otbm, 2026-10-08; floors 6 and 7 of
-- Roshamuul): silencers' leavings caught in the map's snapshot. Map items of a type with a decayTo do not decay where
-- they lie (Canary disables it when it loads them, mapcache.cpp; a move starts it), and the map brings them back at
-- every start: 890 gold for nobody's fight each day. Taken away at start-up (startup_excretions.lua).
RS.MAP_EXCRETIONS = {
	Position(33571, 32363, 7), Position(33569, 32367, 7), Position(33570, 32365, 7), Position(33571, 32366, 7),
	Position(33572, 32364, 7), Position(33571, 32371, 7), Position(33574, 32373, 7), Position(33574, 32374, 7),
	Position(33576, 32374, 7), Position(33651, 32327, 7), Position(33557, 32392, 7), Position(33596, 32385, 7),
	Position(33591, 32411, 7), Position(33593, 32411, 7), Position(33544, 32444, 7), Position(33546, 32444, 7),
	Position(33559, 32444, 7), Position(33559, 32447, 7), Position(33631, 32399, 7), Position(33634, 32398, 7),
	Position(33629, 32405, 7), Position(33634, 32406, 7), Position(33635, 32406, 7), Position(33570, 32452, 7),
	Position(33584, 32488, 7), Position(33578, 32499, 7), Position(33574, 32505, 7), Position(33578, 32505, 7),
	Position(33610, 32451, 7), Position(33672, 32487, 7), Position(33677, 32486, 7), Position(33677, 32487, 7),
	Position(33668, 32491, 7), Position(33669, 32489, 7), Position(33669, 32491, 7), Position(33671, 32488, 7),
	Position(33671, 32489, 7), Position(33673, 32488, 7), Position(33678, 32491, 7), Position(33674, 32494, 7),
	Position(33675, 32492, 7), Position(33675, 32493, 7), Position(33701, 32482, 7), Position(33706, 32485, 7),
	Position(33671, 32497, 7), Position(33508, 32514, 6), Position(33508, 32516, 6), Position(33510, 32517, 6),
	Position(33510, 32518, 6), Position(33509, 32521, 6), Position(33511, 32521, 6), Position(33511, 32523, 6),
	Position(33516, 32522, 6), Position(33518, 32522, 6), Position(33541, 32527, 6), Position(33544, 32526, 6),
	Position(33548, 32525, 6), Position(33549, 32526, 6), Position(33560, 32519, 6), Position(33564, 32523, 6),
	Position(33564, 32524, 6), Position(33566, 32525, 6), Position(33567, 32526, 6), Position(33570, 32527, 6),
	Position(33541, 32528, 6), Position(33543, 32528, 6), Position(33546, 32528, 6), Position(33547, 32530, 6),
	Position(33547, 32531, 6), Position(33548, 32529, 6), Position(33548, 32531, 6), Position(33549, 32528, 6),
	Position(33550, 32528, 6), Position(33548, 32535, 7), Position(33550, 32535, 7), Position(33548, 32536, 7),
	Position(33549, 32536, 7), Position(33550, 32536, 7), Position(33550, 32539, 7), Position(33551, 32537, 7),
	Position(33566, 32530, 6), Position(33567, 32530, 6), Position(33552, 32536, 7), Position(33561, 32540, 7),
	Position(33561, 32541, 7), Position(33574, 32530, 6), Position(33566, 32547, 7), Position(33570, 32544, 7),
	Position(33635, 32513, 7),
}

-- Startup: takes the map's excretions away. Returns the number taken and a list of problems.
function RS.clearMapExcretions()
	local taken, problems = 0, {}
	for _, pos in ipairs(RS.MAP_EXCRETIONS) do
		local tile = Tile(pos)
		local excretion = tile and tile:getItemById(RS.EXCRETION)
		if excretion and excretion:remove() then
			taken = taken + 1
		elseif not excretion then
			problems[#problems + 1] = "no excretion at " .. pos:toString()
		else
			problems[#problems + 1] = "the excretion at " .. pos:toString() .. " could not be taken away"
		end
	end
	return taken, problems
end

-- Luring silencers (TibiaWiki, TibiaWiki BR): a silencer resonating chamber used on the Silencer Plateau breaks half the
-- time; else the player sounds like a silencer, 50 gold, and one of the five inactive lava holes at the plateau's west
-- end lights up. With all five lit the silencers come: four waves (8, 11, 11, 15), then 3-5 Sights of Surrender, and no
-- chamber works there for 25 minutes from then (BR), after which the lava holes go out. Five chambers that worked: the
-- achievement Luring Silence. Ours: a wave a minute (no source says), the breaking line (OTServBR's), and the raid's
-- creatures still alive at the 25 minutes leave (they have no spawn: they would stay for ever). The plateau: every
-- square of floor 5 its lava holes connect to (`tools/mapaudit` DUMPBOX, 2026-10-08).
RS.CHAMBER = 20201
RS.PLATEAU = { x1 = 33636, y1 = 32514, x2 = 33666, y2 = 32539, z = 5 }
RS.LAVA_HOLES = { Position(33638, 32525, 5), Position(33636, 32528, 5), Position(33639, 32531, 5), Position(33638, 32533, 5), Position(33639, 32534, 5) }
RS.LAVA_OFF, RS.LAVA_ON = 20238, 20237
RS.WAVES = { { name = "Silencer", min = 8, max = 8 }, { name = "Silencer", min = 11, max = 11 }, { name = "Silencer", min = 11, max = 11 }, { name = "Silencer", min = 15, max = 15 }, { name = "Sight of Surrender", min = 3, max = 5 } }
RS.WAVE_GAP_MS = 60 * 1000
RS.PLATEAU_WAIT_SECONDS = 25 * 60
-- lit: the lava holes lit (all five: the plateau rests until plateauRested); cycle: the raid's number, its timers' token.
-- Kept through a /reload of the libs (Roshamuul survives it, and so do the raid's timers).
RS.plateau = RS.plateau or { lit = 0, cycle = 0, raiders = {} }
local plateau = RS.plateau

local function onPlateau(p)
	local b = RS.PLATEAU
	return p.z == b.z and p.x >= b.x1 and p.x <= b.x2 and p.y >= b.y1 and p.y <= b.y2
end

-- a free square on the plateau a creature can stand on (thirty tries), or nil
local function plateauSquare()
	local b = RS.PLATEAU
	for _ = 1, 30 do
		local p = Position(math.random(b.x1, b.x2), math.random(b.y1, b.y2), b.z)
		local tile = Tile(p)
		if tile and tile:isWalkable(true, false, false, false, true) then
			return p
		end
	end
	return nil
end

local function raidWave(wave, cycle)
	if cycle ~= plateau.cycle then
		return
	end
	local w = RS.WAVES[wave]
	for _ = 1, math.random(w.min, w.max) do
		local p = plateauSquare()
		local monster = p and Game.createMonster(w.name, p)
		if monster then
			plateau.raiders[#plateau.raiders + 1] = monster:getId()
		end
	end
end

-- 25 minutes after the raid began: the lava holes go out, the raid's creatures still there leave, chambers work again
-- (a timer of another raid does nothing: L54)
local function plateauRested(cycle)
	if cycle ~= plateau.cycle then
		return
	end
	for _, p in ipairs(RS.LAVA_HOLES) do
		local tile = Tile(p)
		local hole = tile and tile:getItemById(RS.LAVA_ON)
		if hole then
			hole:transform(RS.LAVA_OFF)
		end
	end
	for _, id in ipairs(plateau.raiders) do
		local creature = Creature(id)
		if creature then
			creature:remove()
		end
	end
	plateau.lit, plateau.raiders = 0, {}
end

-- a chamber used (actions_resonance_chamber.lua); false off the plateau and while it rests after a raid: with all five
-- lava holes lit, until the rest's own timer has run (a rest measured with os.time() ended up to a second before that
-- timer, and a chamber in that second started a second raid)
function RS.useChamber(player, chamber)
	if not onPlateau(player:getPosition()) or plateau.lit >= #RS.LAVA_HOLES or not chamber:remove(1) then
		return false
	end
	if math.random(100) <= 50 then
		player:say("PRRRR...*crackle*", TALKTYPE_MONSTER_SAY)
		return true
	end
	player:say("PRRRROOOOOAAAAAHHHH!!!", TALKTYPE_MONSTER_SAY)
	RS.addCount(player, "Roshamuul_Silencers_Lured")
	player:addAchievementProgress("Luring Silence", 5)
	plateau.lit = plateau.lit + 1
	local tile = Tile(RS.LAVA_HOLES[plateau.lit])
	local hole = tile and tile:getItemById(RS.LAVA_OFF)
	if hole then
		hole:transform(RS.LAVA_ON)
	end
	if plateau.lit >= #RS.LAVA_HOLES then
		plateau.cycle = plateau.cycle + 1
		for wave = 1, #RS.WAVES do
			addEvent(raidWave, (wave - 1) * RS.WAVE_GAP_MS, wave, plateau.cycle)
		end
		addEvent(plateauRested, RS.PLATEAU_WAIT_SECONDS * 1000, plateau.cycle)
	end
	return true
end

-- the players who hurt a creature, each once: the damage map holds each attacker's own id, and a summon's hits count for
-- its player (while the summon lives: a summon gone before the creature died has no master to find). LunarisOT (P0-G2):
-- the island's counted kills use it too, so a shared-experience party's members who did not fight get nothing (tracker
-- finding (90): onDeathForParty gives them the kill).
function RS.hitters(creature)
	local players, seen = {}, {}
	for attackerId in pairs(creature:getDamageMap() or {}) do
		local player = Player(attackerId)
		if not player then
			local attacker = Creature(attackerId)
			local master = attacker and attacker:getMaster()
			if master and master:isPlayer() then
				player = Player(master:getId())
			end
		end
		if player and not seen[player:getId()] then
			seen[player:getId()] = true
			players[#players + 1] = player
		end
	end
	return players
end

-- a Sight of Surrender killed (creaturescripts_lower_roshamuul.lua): each player who hurt it counts it, 10 gold and a step
-- to Never Surrender (100; TibiaWiki: "Anyone participating in the fight will receive one point")
function RS.sightKilled(sight)
	for _, player in ipairs(RS.hitters(sight)) do
		RS.addCount(player, "Roshamuul_Killed_Sights")
		player:addAchievementProgress("Never Surrender", 100)
	end
end

-- Umbral creation at Eruaran (npc/eruaran.lua; TibiaWiki "Umbral Creation", rev 1098261, 2025-04-08, and
-- "Umbral Creation/Statistics", rev 875559, 2021-08-03). Create: a dream matter and 20 clusters of solace give a crude
-- piece of any kind (the katar too, since the monks came); a failure loses the clusters and keeps the dream matter (the
-- statistics: "Losing Clusters of Solace"; TibiaWiki "Dream Matter": more is needed when a piece breaks; and TibiaWiki's
-- averages for a master piece, 12.7 dream matter and 2100 clusters, fit only that). Improve: a crude piece and 75
-- clusters give its umbral piece; a failure loses the piece or the clusters. Transform: an umbral piece and 150 clusters give its
-- master piece; a failure loses the piece, or makes it crude again for half the clusters (75). The chances are the
-- statistics' (creation 121 of 191, improvement 96 of 248, transformation 23 of 292), a failure's two outcomes half each
-- (78 and 74, 141 and 128). Only pieces the Exaltation Forge has not touched (tier 0; Eruaran says so).
RS.DREAM_MATTER = 20063
RS.UMBRAL_CLUSTERS = { create = 20, improve = 75, transform = 150 }
RS.UMBRAL_CHANCE = { create = 63, improve = 39, transform = 8 } -- in 100
-- each kind's crude, umbral and master piece
RS.UMBRAL = {
	blade = { 20064, 20065, 20066 },
	slayer = { 20067, 20068, 20069 },
	axe = { 20070, 20071, 20072 },
	chopper = { 20073, 20074, 20075 },
	mace = { 20076, 20077, 20078 },
	hammer = { 20079, 20080, 20081 },
	bow = { 20082, 20083, 20084 },
	crossbow = { 20085, 20086, 20087 },
	spellbook = { 20088, 20089, 20090 },
	katar = { 50163, 50164, 50165 },
}

-- the player's first piece of that id the forge has not touched, and whether one it has touched was found
local function unfusedPiece(player, itemId)
	local found, fused = nil, false
	local function look(item)
		if item:getId() == itemId then
			if item:getTier() > 0 then
				fused = true
			elseif not found then
				found = item
			end
		end
	end
	for slot = CONST_SLOT_FIRST, CONST_SLOT_LAST do
		local item = player:getSlotItem(slot)
		if item then
			look(item)
			if item:isContainer() then
				for _, inner in ipairs(item:getItems(true)) do
					look(inner)
				end
			end
		end
	end
	return found, fused
end

-- One step at Eruaran: "create", "improve" or "transform" a kind (RS.UMBRAL's key), all in this one call (the pieces,
-- the clusters and the dream matter reach the database together, with the player's save). Returns what happened and
-- the piece's id: "materials" (too few clusters, no dream matter, no piece), "fused" (only forged pieces), "room"
-- (create: no capacity or free bag slot for the new piece; nothing taken), "success", "failed" (create: the clusters
-- gone), "lost-piece", "lost-clusters" (improve), "lost-umbral", "downgraded" (transform).
function RS.umbralStep(player, step, kind)
	local ids, clusters = RS.UMBRAL[kind], RS.UMBRAL_CLUSTERS[step]
	if not ids or not clusters or player:getItemCount(RS.CLUSTER) < clusters then
		return "materials"
	end
	if step == "create" then
		if player:getItemCount(RS.DREAM_MATTER) < 1 then
			return "materials"
		end
		local backpack = player:getSlotItem(CONST_SLOT_BACKPACK)
		if not backpack or not backpack:isContainer() or player:getFreeCapacity() < ItemType(ids[1]):getWeight() or clusterSlots(backpack) < 1 then
			return "room", ids[1]
		end
		if math.random(100) > RS.UMBRAL_CHANCE.create then
			player:removeItem(RS.CLUSTER, clusters)
			return "failed", ids[1]
		end
		-- the piece first, never onto the floor (a bag that refuses it after all: nothing taken)
		if not player:addItem(ids[1], 1, false) then
			return "room", ids[1]
		end
		player:removeItem(RS.DREAM_MATTER, 1)
		player:removeItem(RS.CLUSTER, clusters)
		return "success", ids[1]
	end
	local from = step == "improve" and 1 or 2
	local piece, fused = unfusedPiece(player, ids[from])
	if not piece then
		return fused and "fused" or "materials", ids[from]
	end
	if math.random(100) <= RS.UMBRAL_CHANCE[step] then
		player:removeItem(RS.CLUSTER, clusters)
		piece:transform(ids[from + 1])
		return "success", ids[from + 1]
	end
	local half = math.random(2) == 1
	if step == "improve" then
		if half then
			piece:remove(1)
			return "lost-piece", ids[1]
		end
		player:removeItem(RS.CLUSTER, clusters)
		return "lost-clusters", ids[1]
	end
	if half then
		piece:remove(1)
		return "lost-umbral", ids[2]
	end
	player:removeItem(RS.CLUSTER, clusters / 2)
	piece:transform(ids[1])
	return "downgraded", ids[1]
end

-- The Dream Warden addons at Eruaran (TibiaWiki "Dream Warden Outfits Quest/Spoiler", rev 975024, 2022-10-18): the mask
-- (20276) for the first, the claw (20275) for the second, the claw only after the mask. The base outfit comes from four
-- Upper Roshamuul missions (batch P0-G2, owner D-RS1). Canary cannot hold an addon without its outfit (an addon given
-- makes the outfit: Player::addOutfit), so Eruaran takes the item and keeps the addon for the player
-- (Storage.Quest.U10_30.DreamWardenOutfits); "base" (RS.dreamWardenBase, below) gives them with it. A player who has
-- the base outfit already gets the addon at once too. (Kept so by the owner, 2026-10-08.)
RS.DREAM_WARDEN = { MALE = 577, FEMALE = 578, MASK = 20276, CLAW = 20275 }

-- the player has the base outfit (staff can wear every outfit: theirs never counts)
local function hasDreamWardenBase(player)
	return not player:getGroup():getAccess() and (player:hasOutfit(RS.DREAM_WARDEN.MALE) or player:hasOutfit(RS.DREAM_WARDEN.FEMALE))
end

-- addon 1 (the mask) or 2 (the claw): kept for the player, or already on the outfit
function RS.hasDreamWardenAddon(player, addon)
	local key = Storage.Quest.U10_30.DreamWardenOutfits[addon == 1 and "Mask" or "Claw"]
	return player:getStorageValue(key) == 1 or (hasDreamWardenBase(player) and (player:hasOutfit(RS.DREAM_WARDEN.MALE, addon) or player:hasOutfit(RS.DREAM_WARDEN.FEMALE, addon)))
end

-- the mask (addon 1) or the claw (addon 2) handed in: "have", "need-mask" (the claw before the mask), "no-item", or the
-- item taken and the addon kept: "kept", or also given at once to a player who has the base outfit: "given"
function RS.dreamWardenAddon(player, addon)
	if RS.hasDreamWardenAddon(player, addon) then
		return "have"
	end
	if addon == 2 and not RS.hasDreamWardenAddon(player, 1) then
		return "need-mask"
	end
	local itemId = addon == 1 and RS.DREAM_WARDEN.MASK or RS.DREAM_WARDEN.CLAW
	if player:getItemCount(itemId) < 1 or not player:removeItem(itemId, 1) then
		return "no-item"
	end
	player:setStorageValue(Storage.Quest.U10_30.DreamWardenOutfits[addon == 1 and "Mask" or "Claw"], 1)
	if hasDreamWardenBase(player) then
		player:addOutfitAddon(RS.DREAM_WARDEN.MALE, addon)
		player:addOutfitAddon(RS.DREAM_WARDEN.FEMALE, addon)
		RS.checkDreamWarden(player)
		return "given"
	end
	return "kept"
end

-- LunarisOT (P0-G2): the base outfit (TibiaWiki "Dream Warden Outfits Quest/Spoiler"): A Cup of Tea done, Ancient
-- Dreams handed in once, Waters of Life told to Morax, Mend What's Broken reported once (the same marks as Sleepwalking's
-- and Mend's own).
function RS.dreamWardenWorthy(player)
	local K = Storage.Quest.U10_30.RoshamuulQuest
	return player:getStorageValue(K.CupOfTea) >= 2 and RS.value(player, K.AncientDreamsNext) > 0 and player:getStorageValue(K.WatersOfLife) >= 3 and RS.value(player, K.MendTimes) >= 1
end

-- the achievement Dream Warden (347): the base outfit with both addons
function RS.checkDreamWarden(player)
	if player:hasAchievement("Dream Warden") or not hasDreamWardenBase(player) or not RS.hasDreamWardenAddon(player, 1) or not RS.hasDreamWardenAddon(player, 2) then
		return false
	end
	player:addAchievement("Dream Warden")
	return true
end

-- "base": "have" (the outfit already), "unworthy" (a mission missing), or "given": both looks, with every addon Eruaran
-- kept for the player; both: Dream Warden
function RS.dreamWardenBase(player)
	if hasDreamWardenBase(player) then
		RS.checkDreamWarden(player) -- a look held from elsewhere with both addons handed in: the achievement now
		return "have"
	end
	if not RS.dreamWardenWorthy(player) then
		return "unworthy"
	end
	local K = Storage.Quest.U10_30.DreamWardenOutfits
	for _, look in ipairs({ RS.DREAM_WARDEN.MALE, RS.DREAM_WARDEN.FEMALE }) do
		player:addOutfit(look)
		for addon, key in ipairs({ K.Mask, K.Claw }) do
			if player:getStorageValue(key) == 1 then
				player:addOutfitAddon(look, addon)
			end
		end
	end
	RS.checkDreamWarden(player)
	return "given"
end
