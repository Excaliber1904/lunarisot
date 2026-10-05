-- TibiaOT: keep the map real-Tibia. OTServBR's custom add-on map (config.lua toggleMapCustom) puts two
-- magic forcefields inside the Thais temple that send players to its off-map areas (the "Event Room" hub
-- at 1054,1040 and another area at 1116,1094), where they can get stranded. TibiaOT disables the custom
-- map; this removes the portals anyway if it is ever turned back on.
-- Each removal checks position, item id and destination first, so a future map update can't make this
-- remove something else.

local CUSTOM_PORTALS = {
	{ pos = Position(32373, 32236, 7), itemId = 1949, dest = Position(1054, 1040, 7) },
	{ pos = Position(32365, 32236, 7), itemId = 1949, dest = Position(1116, 1094, 7) },
}

-- LunarisOT (2026-10-05, NPC looks follow-up, owner's pick): map objects as TibiaWiki shows them. An Ancient Feud's
-- talking skull ("a Skull") is the animated column 33999 on TibiaWiki; our map has its still twin 33998 beside the two
-- invisible skull NPCs. Each swap checks position and item id first.
local LOOK_FIXES = {
	{ pos = Position(33164, 32493, 11), from = 33998, to = 33999 },
}

-- LunarisOT (2026-10-05, P0-E): In Service of Yalahar's reward room (Palimuth's chests, 32776,31204-31210,7) as CipSoft's
-- 15.x map has it. Update 15.00 lengthened the room by two squares for the Monk's prize, the fourth chest (Yalahari
-- Footwraps, unique id 30091 in in_service_of_yalahar/actions_reward.lua); OTServBR's map is older, so that chest was
-- missing (audit item Q2-027). Each square is set from its old items ("from") to the 15.11 layout ("to": ground first,
-- then the items in map order), copied from Crystal Server 4.1.7's map (zimbadev/crystalserver, GPL-2.0, its 15.11
-- world.otbm) and checked against TibiaWiki (north to south: armor, leg piece, mask, footwraps). A square whose items
-- are neither "from" nor "to" is left alone and logged, so a later map change is never overwritten.
local YALAHAR_REWARD_ROOM = {
	{ pos = Position(32775, 31209, 7), from = { 4515, 1356, 8403 }, to = { 4515, 1356 } },
	{ pos = Position(32775, 31210, 7), from = { 4515, 5009 }, to = { 4515, 5009, 2024 } },
	{ pos = Position(32775, 31211, 7), from = { 4515, 6218 }, to = { 4515, 5009 } },
	{ pos = Position(32775, 31212, 7), from = { 4515, 6218 }, to = { 4515, 5009 } },
	{ pos = Position(32776, 31209, 7), from = { 926, 8837 }, to = { 926 } },
	{ pos = Position(32776, 31210, 7), from = { 931, 1357 }, to = { 926, 2472 }, uid = 30091 },
	{ pos = Position(32776, 31211, 7), from = { 4515, 6218 }, to = { 926, 8837 } },
	{ pos = Position(32776, 31212, 7), from = { 4515, 21935 }, to = { 931, 1357 } },
	{ pos = Position(32777, 31210, 7), from = { 4515, 1357 }, to = { 923 } },
	{ pos = Position(32777, 31211, 7), from = { 4515 }, to = { 923 } },
	{ pos = Position(32777, 31212, 7), from = { 4515, 6218 }, to = { 925, 1357 } },
	{ pos = Position(32778, 31210, 7), from = { 931, 1357 }, to = { 923 } },
	{ pos = Position(32778, 31211, 7), from = { 4521, 21935 }, to = { 923 } },
	{ pos = Position(32778, 31212, 7), from = { 4515 }, to = { 925, 1357 } },
	{ pos = Position(32779, 31210, 7), from = { 925, 1357 }, to = { 923 } },
	{ pos = Position(32779, 31211, 7), from = { 4518 }, to = { 923 } },
	{ pos = Position(32779, 31212, 7), from = { 4523, 6218 }, to = { 925, 1357 } },
	{ pos = Position(32780, 31210, 7), from = { 925, 5010 }, to = { 923, 1356 } },
	{ pos = Position(32780, 31211, 7), from = { 4515, 1356 }, to = { 923, 1356 } },
	{ pos = Position(32780, 31212, 7), from = { 4517, 1356, 8400 }, to = { 925, 5010, 8400 } },
	{ pos = Position(32781, 31210, 7), from = { 935 }, to = { 923 } },
	{ pos = Position(32781, 31211, 7), from = { 926 }, to = { 923 } },
	{ pos = Position(32781, 31212, 7), from = { 926 }, to = { 935 } },
}

-- the ids on a tile, sorted (ground included), to compare with a fix's "from" and "to"
local function sortedIds(tile)
	local ids = {}
	local ground = tile:getGround()
	if ground then
		ids[#ids + 1] = ground:getId()
	end
	for _, item in ipairs(tile:getItems() or {}) do
		ids[#ids + 1] = item:getId()
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

local function sortedList(list)
	local copy = { unpack(list) }
	table.sort(copy)
	return table.concat(copy, ",")
end

-- returns "set", "done" or "skipped"
local function setTileItems(fix)
	local tile = Tile(fix.pos)
	if not tile or not tile:getGround() then
		return "skipped"
	end
	local now = sortedIds(tile)
	if now == sortedList(fix.to) then
		return "done"
	end
	if now ~= sortedList(fix.from) then
		return "skipped"
	end
	local ground = tile:getGround()
	if ground:getId() ~= fix.to[1] then
		ground:transform(fix.to[1])
	end
	for _, item in ipairs(tile:getItems() or {}) do
		item:remove()
	end
	for i = 2, #fix.to do
		local item = Game.createItem(fix.to[i], 1, fix.pos)
		if item and fix.uid and fix.to[i] == 2472 then
			item:setAttribute(ITEM_ATTRIBUTE_UNIQUEID, fix.uid)
		end
	end
	return "set"
end

-- The Ancient Tombs (P0-E, 2026-10-05): each pharaoh's treasure room lies beside his own tomb and its exit goes to that
-- tomb's entrance (TibiaWiki spoiler, revision of 2024-12-28: Vashresamun's room at 33144,32665,15 holds his Left
-- Horn), but five of the seven sarcophagi held another pharaoh's piece, matched to a shuffled forcefield script
-- (the_ancient_tombs/movements_tomb_teleport.lua, fixed). Each quest sarcophagus (quest_system1, aid 2000, its unique
-- id the storage) gets its own pharaoh's piece; only one holding exactly one helmet piece is changed.
local TOMB_SARCOPHAGI = {
	{ pos = Position(33186, 33010, 14), uid = 50953, piece = 3228 }, -- Omruc: helmet adornment
	{ pos = Position(33349, 32825, 14), uid = 50951, piece = 3223 }, -- Thalas: gem holder
	{ pos = Position(33126, 32589, 15), uid = 50952, piece = 3226 }, -- Dipthrah: damaged helmet
	{ pos = Position(33174, 32932, 15), uid = 50950, piece = 3222 }, -- Mahrdis: helmet ornament
	{ pos = Position(33145, 32663, 15), uid = 50949, piece = 3225 }, -- Vashresamun: left horn
	{ pos = Position(33182, 32712, 14), uid = 50954, piece = 3224 }, -- Morguthis: right horn
	{ pos = Position(33041, 32772, 14), uid = 50955, piece = 3227 }, -- Rahemos: helmet piece
}

local function fixSarcophagus(fix)
	local tile = Tile(fix.pos)
	local sarcophagus
	for _, item in ipairs(tile and tile:getItems() or {}) do
		if item:getUniqueId() == fix.uid then
			sarcophagus = item
		end
	end
	local inside = sarcophagus and sarcophagus:isContainer() and Container(sarcophagus.uid):getItems() or {}
	if #inside ~= 1 or inside[1]:getId() < 3222 or inside[1]:getId() > 3228 then
		return "skipped"
	end
	if inside[1]:getId() == fix.piece then
		return "done"
	end
	inside[1]:transform(fix.piece)
	return "set"
end

local mapFixes = GlobalEvent("TibiaOTMapFixes")

function mapFixes.onStartup()
	local removed = 0
	for _, portal in ipairs(CUSTOM_PORTALS) do
		local tile = Tile(portal.pos)
		local item = tile and tile:getItemById(portal.itemId)
		local teleport = item and Teleport(item:getUniqueId())
		if teleport and teleport:getDestination() == portal.dest then
			item:remove()
			removed = removed + 1
		end
	end
	if removed > 0 then
		logger.info("[TibiaOT] Map fixes: removed {} custom portal(s) from the Thais temple", removed)
	else
		logger.info("[TibiaOT] Map fixes: Thais temple has no custom portals (custom map disabled)")
	end
	local swapped = 0
	for _, fix in ipairs(LOOK_FIXES) do
		local tile = Tile(fix.pos)
		local item = tile and tile:getItemById(fix.from)
		if item then
			item:transform(fix.to)
			swapped = swapped + 1
		end
	end
	logger.info("[TibiaOT] Map fixes: {} of {} map look(s) set as TibiaWiki shows them", swapped, #LOOK_FIXES)
	local count = { set = 0, done = 0, skipped = 0 }
	for _, fix in ipairs(YALAHAR_REWARD_ROOM) do
		local result = setTileItems(fix)
		count[result] = count[result] + 1
		if result == "skipped" then
			logger.warn("[TibiaOT] Map fixes: Yalahar reward room square {} has other items than expected, left as it is", fix.pos:toString())
		end
	end
	logger.info("[TibiaOT] Map fixes: Yalahar reward room {} square(s) set to the 15.11 layout ({} already were)", count.set, count.done)
	local tombs = { set = 0, done = 0, skipped = 0 }
	for _, fix in ipairs(TOMB_SARCOPHAGI) do
		local result = fixSarcophagus(fix)
		tombs[result] = tombs[result] + 1
		if result == "skipped" then
			logger.warn("[TibiaOT] Map fixes: the Ancient Tombs sarcophagus {} (unique id {}) is not as expected, left as it is", fix.pos:toString(), fix.uid)
		end
	end
	logger.info("[TibiaOT] Map fixes: Ancient Tombs {} sarcophagus piece(s) set to their own pharaoh ({} already were)", tombs.set, tombs.done)
	return true
end

mapFixes:register()

-- Safety net: normal players who log in inside OTServBR's off-map custom areas (x and y below 5000;
-- the real map is around 31000-34000) are sent to their home temple. Staff can still go there.
local rescueLogin = CreatureEvent("TibiaOTOffMapRescue")

function rescueLogin.onLogin(player)
	local pos = player:getPosition()
	if pos.x < 5000 and pos.y < 5000 and player:getGroup():getId() < GROUP_TYPE_GAMEMASTER then
		local temple = player:getTown():getTemplePosition()
		player:teleportTo(temple)
		temple:sendMagicEffect(CONST_ME_TELEPORT)
		logger.info("[TibiaOT] Moved {} from off-map area {},{},{} to the {} temple", player:getName(), pos.x, pos.y, pos.z, player:getTown():getName())
	end
	return true
end

rescueLogin:register()
