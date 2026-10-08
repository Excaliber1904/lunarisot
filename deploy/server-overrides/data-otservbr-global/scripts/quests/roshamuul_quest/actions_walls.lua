-- LunarisOT (P0-G): the Walls of Roshamuul's items (lib/quests/roshamuul.lua): the mouthpiece and the crude horn of bone
-- put together, the horn with mouthpiece blown at the great wall, a silencer excretion on a maw shrine's skull
local hornParts = Action()
function hornParts.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.assembleHorn(player, item, target)
end
hornParts:id(Roshamuul.HORN, Roshamuul.MOUTHPIECE)
hornParts:register()

local horn = Action()
function horn.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.blowHorn(player, item, target)
end
horn:id(Roshamuul.HORN_WITH_MOUTHPIECE)
horn:register()

local excretion = Action()
function excretion.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.desecrateShrine(player, item, target)
end
excretion:id(Roshamuul.EXCRETION)
excretion:register()
