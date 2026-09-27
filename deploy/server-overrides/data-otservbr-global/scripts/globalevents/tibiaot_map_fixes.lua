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
