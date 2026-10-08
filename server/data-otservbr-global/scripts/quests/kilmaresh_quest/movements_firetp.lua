-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, the second test ("Trails of Blaze"): the teleport to take is the
-- number of lit basins (lib/quests/kilmaresh.lua, Kilmaresh.Ogres; the basins are placed and flicker from
-- revenge_of_the_ogres.lua). OTServBR's version looked for basins our map lacks and its action ids were on no map item.
local basinTeleports = MoveEvent()

function basinTeleports.onStepIn(creature, item, position, fromPosition)
	return Kilmaresh.Ogres.onBasinTeleport(creature, item)
end

for actionId in pairs(Kilmaresh.Ogres.BASIN_TELEPORTS) do
	basinTeleports:aid(actionId)
end

basinTeleports:type("stepin")
basinTeleports:register()
