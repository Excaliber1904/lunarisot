-- LunarisOT (2026-10-05): The Almanac of the Dark Orders, the wings of the Hall of Phases as zones (lib/quests/
-- almanac_hall.lua; the design 10.8). Zones by Lua, not the map's zones file (Canary shifts custom zone ids: map
-- notes 3). A separate file, so tests that load the other scripts with t.capture create no zones. When the last player
-- leaves a wing, the wing is free again (its mirrors, seal and light reset).
for w = 1, #Almanac.POS.wings do
	local area = Almanac.wingArea(w)
	local zone = Zone("almanac.wing" .. w)
	zone:addArea(area.from, area.to)
	local events = ZoneEvent(zone)
	function events.afterLeave(_zone, creature)
		if creature:getPlayer() then
			Almanac.onWingLeft(w)
		end
	end
	events:register()
end
