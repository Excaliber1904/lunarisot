-- LunarisOT (P0-G): fine gravel for the Giant Traverse's mortar (lib/quests/roshamuul.lua: ten fill an empty bucket,
-- the count kept per character in a storage; the stone comes back a minute after the pick)
local lowerRoshamuulGravel = Action()
function lowerRoshamuulGravel.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.gatherGravel(player, item)
end

lowerRoshamuulGravel:id(20133)
lowerRoshamuulGravel:register()
