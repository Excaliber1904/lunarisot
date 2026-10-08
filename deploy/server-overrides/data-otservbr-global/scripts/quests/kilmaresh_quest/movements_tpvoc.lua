-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, the first test ("What is your vocation?"): the four teleports
-- under the weapons on display (lib/quests/kilmaresh.lua, Kilmaresh.Ogres). OTServBR's version used an undefined
-- table and its action ids were on no map item; startup/tables/item.lua sets them now.
local vocationTeleports = MoveEvent()

function vocationTeleports.onStepIn(creature, item, position, fromPosition)
	return Kilmaresh.Ogres.onVocationTeleport(creature, item)
end

for actionId in pairs(Kilmaresh.Ogres.VOCATION_TELEPORTS) do
	vocationTeleports:aid(actionId)
end

vocationTeleports:type("stepin")
vocationTeleports:register()
