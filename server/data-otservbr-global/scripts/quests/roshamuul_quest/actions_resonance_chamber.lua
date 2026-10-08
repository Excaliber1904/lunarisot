-- LunarisOT (P0-G): a silencer resonating chamber used on the Silencer Plateau (lib/quests/roshamuul.lua,
-- RS.useChamber: half of them work, each one that works lights one of the five lava holes, all five bring the silencers'
-- raid; the plateau rests 25 minutes from then). OTServBR's script broke 70% of them, started a raid at the first one
-- that worked and refused while any monster was on the plateau.
local lowerRoshamuulChamber = Action()
function lowerRoshamuulChamber.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.useChamber(player, item)
end

lowerRoshamuulChamber:id(Roshamuul.CHAMBER)
lowerRoshamuulChamber:register()
