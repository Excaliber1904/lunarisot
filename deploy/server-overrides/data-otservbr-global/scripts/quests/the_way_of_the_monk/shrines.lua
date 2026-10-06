-- The Way of the Monk's ten shrines (the rules: data-otservbr-global/lib/quests/the_way_of_the_monk.lua).
-- LunarisOT (P0-B, 2026-10-05): a used shrine lights up for 30 seconds and goes back to the unlit shrine (as Crystal
-- Server 4.1.7's 15.11 map and items; the startup map fix sets every shrine unlit); the shrines our map had lit used to
-- stay unlit for good after their first use.

local Shrines = Action()
function Shrines.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	for index, shrine in ipairs(TheWayOfTheMonk.SHRINES) do
		if fromPosition == shrine.pos then
			fromPosition:sendMagicEffect(37)
			TheWayOfTheMonk.lightUp(item, Position(fromPosition.x, fromPosition.y, fromPosition.z))
			-- handled either way: a refusal is the shrine's own message (false would add "You cannot use this object.")
			TheWayOfTheMonk.useShrine(player, index)
			return true
		end
	end
	return true
end

for _, shrine in ipairs(TheWayOfTheMonk.SHRINES) do
	Shrines:position(shrine.pos)
end
Shrines:register()
