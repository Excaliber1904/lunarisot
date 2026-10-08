-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, the third test ("Mummies in the Dark"): a teleport works while
-- a mummy stands on its black stripe behind the glass (lib/quests/kilmaresh.lua, Kilmaresh.Ogres). OTServBR's version
-- compared an item with a number and its action ids were on no map item.
local mummyTeleports = MoveEvent()

function mummyTeleports.onStepIn(creature, item, position, fromPosition)
	return Kilmaresh.Ogres.onMummyTeleport(creature, item)
end

for actionId in pairs(Kilmaresh.Ogres.MUMMY_TELEPORTS) do
	mummyTeleports:aid(actionId)
end

mummyTeleports:type("stepin")
mummyTeleports:register()
