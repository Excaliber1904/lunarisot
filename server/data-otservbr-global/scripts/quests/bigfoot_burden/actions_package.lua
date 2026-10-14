-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the gnomish crystal package holds one of the seven lonely crystals at
-- random (TibiaWiki's spoiler: "you obtain a random crystal (when you open the package) which has a defined counterpart";
-- the crystals 15801, 15803-15808). OTServBR always gave 15801.
local LONELY = { 15801, 15803, 15804, 15805, 15806, 15807, 15808 }

local bigfootPackage = Action()
function bigfootPackage.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	item:transform(LONELY[math.random(#LONELY)])
	return true
end

bigfootPackage:id(15802)
bigfootPackage:register()
