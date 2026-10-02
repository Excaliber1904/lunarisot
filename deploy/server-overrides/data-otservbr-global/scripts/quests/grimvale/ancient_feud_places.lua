-- LunarisOT (2026-10-02): An Ancient Feud's places in the Hyaena Lairs (data-otservbr-global/lib/quests/ancient_feud.lua,
-- deploy/LION-SANCTUM-DESIGN.md). The lower sanctum's statue and mosaics: ancient_feud_sanctum.lua.

-- The three places in the Hyaena Lairs: walking into the room counts during the investigation (TibiaWiki: "walk near
-- it so you receive a message"; the rooms are TibiaWiki BR's places on our map).
for _, place in ipairs(AncientFeud.PLACES) do
	local zone = Zone("ancient-feud." .. place.key:lower())
	zone:addArea(place.from, place.to)
	local events = ZoneEvent(zone)
	function events.afterEnter(_zone, creature)
		local player = creature:getPlayer()
		if player then
			AncientFeud.onPlace(player, place)
		end
	end
	events:register()
end

-- The blood-stained pagoda is missing on our map (OTServBR's): created at startup where TibiaWiki's screenshot shows it
-- (D-AF1). A map object is never added to the .otbm file.
local startup = GlobalEvent("AncientFeudStartup")

function startup.onStartup()
	local tile = Tile(AncientFeud.POS.pagoda)
	if tile and not tile:getItemById(AncientFeud.ITEM.PAGODA) then
		Game.createItem(AncientFeud.ITEM.PAGODA, 1, AncientFeud.POS.pagoda)
	end
	return true
end

startup:register()
