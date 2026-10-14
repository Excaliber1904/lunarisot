-- LunarisOT (P0-F, quest lane 2, 2026-10-14): the Kilmaresh Quest's Nykri River shortcuts. With every mission of the
-- quest done, a player uses a small boat near Issavi and comes out on the bridge beside its partner: the Nykri Delta
-- and the Ruins of Nuur, the south of Issavi and the Salt Caves, both ways (TibiaWiki "Kilmaresh Quest/Spoiler",
-- "Shortcuts": "After completing all missions of the quest you'll be allowed to use the two shortcuts near Issavi to the
-- hunting grounds"; TibiaQA 25926: "you can simply use the boat from one point to another", "you can use them both
-- ways", and its 2023 note "you need to complete ALL mission"; TibiaWiki BR's "Nykri River Shortcuts" names six, without
-- A Shark in Need: all seven here, as the English spoiler and TibiaQA). Our map lacks two pieces of CipSoft's: the
-- rope bridge from the bank to the boat south of Issavi, and at the Salt Caves end the boat and its bridge (CipSoft's
-- 15.11 minimap and satellite view in the client's assets show them): put there at startup, where the Ruins of Nuur's
-- bridge, run on under its boat on our map, also ends as CipSoft's does. Every part and sail of the four boats takes the
-- action id at startup, so only the boats themselves answer (their squares are water, but an Action by square would
-- also take anything else used there).
-- Truth sheet deploy/quests/truth/kilmaresh-quest.md.
local SC = {}
Kilmaresh.Shortcuts = SC

SC.AID = 57524 -- every part and sail of the four boats
-- the small boat's parts and sails (items.xml "small boat" 1755-1764, "small sail" 1765-1766)
SC.BOAT_ITEMS = {}
for id = 1755, 1766 do
	SC.BOAT_ITEMS[id] = true
end

-- the four boats: their squares, the bridge square beside each, where a player comes out from the partner boat (no
-- source names that square: TibiaWiki BR's arrivals are 33784,31684, by the Ruins of Nuur's bridge, and 33917,31655, the
-- Salt Caves' bridge itself), and the partner
SC.BOATS = {
	delta = { -- the Nykri Delta (TibiaWiki 33809,31506; BR 33809,31504)
		squares = { Position(33809, 31506, 7), Position(33810, 31506, 7), Position(33811, 31506, 7), Position(33812, 31506, 7) },
		bridge = Position(33809, 31505, 7),
		partner = "nuur",
	},
	nuur = { -- the Ruins of Nuur
		squares = { Position(33782, 31682, 7), Position(33783, 31682, 7), Position(33784, 31682, 7), Position(33785, 31682, 7) },
		bridge = Position(33783, 31683, 7),
		partner = "delta",
	},
	issavi = { -- south of Issavi (TibiaWiki 33891,31568; BR 33890,31566)
		squares = { Position(33891, 31568, 7), Position(33892, 31568, 7), Position(33893, 31568, 7), Position(33894, 31568, 7) },
		bridge = Position(33891, 31567, 7),
		partner = "salt",
	},
	salt = { -- the Salt Caves (placed at startup)
		squares = { Position(33916, 31653, 7), Position(33916, 31654, 7), Position(33916, 31655, 7), Position(33916, 31656, 7) },
		bridge = Position(33917, 31655, 7),
		partner = "issavi",
	},
}

-- What startup puts on our map, as CipSoft's map has it (the client's minimap: the bridges' colour 129 at 33891,31567 and
-- 33917,31655 where ours has water's edge; its satellite view: the boat at 33916,31653-31656, matched part by part on the
-- client's own sprites). A rope bridge runs north-south as 6210 (its north lip) / 6209 / 6211 (its south lip), east-west
-- as 6214 (east lip) / 6212 / 6213 (west lip), as the Nykri Delta's does on our map. `ground` swaps a square's ground
-- (`was`: the one our map has there) and takes away the water's edge in `clear`; `items` are put on the square unless
-- there already, `clear` first. `blocks`: the piece closes a square players could stand on (listed in StartupItems).
SC.MAP = {
	-- south of Issavi: the bridge from the bank down to the boat's bow
	{ pos = Position(33891, 31566, 7), items = { 6210 } },
	{ pos = Position(33891, 31567, 7), ground = 6209, was = 30705, clear = { 4635 } },
	{ pos = Position(33891, 31568, 7), items = { 6211 } },
	-- the Ruins of Nuur: our map's bridge ran on under the boat (a square to walk into the boat); CipSoft's is water there
	-- (its minimap: colour 51), with the bridge's north lip under the boat
	{ pos = Position(33783, 31682, 7), ground = 4597, was = 6209, items = { 6210 }, blocks = true },
	-- the Salt Caves: the boat, bow to the north, sail on its second square; the bridge from its third square east to the bank
	{ pos = Position(33916, 31653, 7), items = { 1755 }, clear = { 30976 } },
	{ pos = Position(33916, 31654, 7), items = { 1757, 1765 } },
	{ pos = Position(33916, 31655, 7), items = { 6213, 1758 } },
	{ pos = Position(33916, 31656, 7), items = { 1759 } },
	{ pos = Position(33917, 31655, 7), ground = 6212, was = 30701, clear = { 6642 } },
	{ pos = Position(33918, 31655, 7), items = { 6214 } },
}
-- Squares where an item a startup script puts there blocks: tools/quest-audit (harness.lua) reads this list as it reads
-- the startup tables, deploy/tests/startup_items_block.lua checks each entry blocks on the running server (only the
-- Ruins of Nuur's boat square, water again: nobody steps into that boat). rawget: the harness answers an unknown global
-- with a stand-in, which it never dumps.
StartupItems = rawget(_G, "StartupItems") or {}
for i = #StartupItems, 1, -1 do -- (a reload of this file replaces its own entries)
	if StartupItems[i].by == "Kilmaresh.Shortcuts.MAP" then
		table.remove(StartupItems, i)
	end
end
for _, piece in ipairs(SC.MAP) do
	if piece.blocks then
		StartupItems[#StartupItems + 1] = { itemId = piece.ground, itemPos = piece.pos, by = "Kilmaresh.Shortcuts.MAP" }
	end
end

-- every mission of the quest done (A Shark in Need included; the first five as the achievement Sun and Sea counts them)
function SC.open(player)
	return Kilmaresh.Regalia.firstFive(player) and Kilmaresh.Oracle.step(player) >= Kilmaresh.Oracle.DONE and Kilmaresh.Wanted.step(player) >= Kilmaresh.Wanted.DONE
end

-- the boat a square belongs to, or nil
function SC.boatAt(pos)
	for _, boat in pairs(SC.BOATS) do
		for _, square in ipairs(boat.squares) do
			if square == pos then
				return boat
			end
		end
	end
	return nil
end

-- a part of one of the four boats used: with every mission done, the player comes out on the bridge beside the partner
-- boat. False (the engine's "You cannot use this object.") on any other boat, or before every mission is done (no
-- source gives other words). Real Tibia's boats are protection zones (TibiaQA 25926: "All of the boats are protection
-- zone"), which a player who attacked another cannot step on to; ours are not (the map), so the boat refuses such a
-- player with the engine's own words. A teleport the engine refuses (its guard against more than 30 teleports in 10
-- seconds, which boating back and forth reaches) is "Sorry, not possible." and no log line: a player can repeat it.
function SC.onUse(player, item)
	local boat = SC.boatAt(item:getPosition())
	if not boat or not SC.open(player) then
		return false
	end
	if player:isPzLocked() then
		player:sendCancelMessage(RETURNVALUE_PLAYERISPZLOCKED)
		return true
	end
	local to = SC.BOATS[boat.partner].bridge
	if not player:teleportTo(to) then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return true
	end
	to:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

-- the map at startup: the pieces in SC.MAP (each square checked first: one not as expected is left as it is and listed),
-- then the action id on every part and sail of the four boats. Returns the number of changes and a list of problems.
function SC.setup()
	local done, problems = 0, {}
	local function problem(text, pos)
		problems[#problems + 1] = string.format("%s at %s", text, pos:toString())
	end

	for _, piece in ipairs(SC.MAP) do
		local tile = Tile(piece.pos)
		local ground = tile and tile:getGround()
		if not ground then
			problem("no square", piece.pos)
		elseif piece.ground and ground:getId() ~= piece.ground and ground:getId() ~= piece.was then
			problem(string.format("ground %d, not %d", ground:getId(), piece.was), piece.pos)
		else
			if piece.ground and ground:getId() ~= piece.ground then
				-- (Item:transform answers true whatever happened: the square's ground is read again)
				ground:transform(piece.ground)
				local now = tile:getGround()
				if now and now:getId() == piece.ground then
					done = done + 1
				else
					problem(string.format("ground %d could not become %d", piece.was, piece.ground), piece.pos)
				end
			end
			for _, id in ipairs(piece.clear or {}) do
				local item = tile:getItemById(id)
				if item then
					if item:remove() then
						done = done + 1
					else
						problem(string.format("item %d could not be taken away", id), piece.pos)
					end
				end
			end
			for _, id in ipairs(piece.items or {}) do
				if not tile:getItemById(id) then
					if Game.createItem(id, 1, piece.pos) then
						done = done + 1
					else
						problem(string.format("item %d could not be placed", id), piece.pos)
					end
				end
			end
		end
	end

	for _, boat in pairs(SC.BOATS) do
		for _, pos in ipairs(boat.squares) do
			local tile = Tile(pos)
			local found = false
			for _, item in ipairs(tile and tile:getItems() or {}) do
				if SC.BOAT_ITEMS[item:getId()] then
					found = true
					if item:getActionId() ~= SC.AID then
						item:setActionId(SC.AID)
						done = done + 1
					end
				end
			end
			if not found then
				problem("no part of the boat", pos)
			end
		end
	end
	return done, problems
end
