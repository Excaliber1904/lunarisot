-- LunarisOT (P0-G): chalk. Lower Roshamuul's caves: the Giant Traverse's mortar (lib/quests/roshamuul.lua: ten spots
-- fill an empty bucket, a spot back after 2 minutes). Four squares near The Secret Library's Order of the Falcon
-- entrance: one use fills an empty bucket with fine chalk (28468, used at the entrance: the_order_of_the_falcon/
-- actions_entrance.lua), as before; they count nothing for Roshamuul. Chalk anywhere else has no use.
local fineChalk = {
	Position(33199, 31762, 4),
	Position(33199, 31761, 4),
	Position(33200, 31761, 4),
	Position(33200, 31760, 4),
}

local lowerRoshamuulChalk = Action()
function lowerRoshamuulChalk.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local position = item:getPosition()
	for _, fine in ipairs(fineChalk) do
		if position == fine then
			local bucket = player:getItemById(2873, true, 0)
			if not bucket then
				fromPosition:sendMagicEffect(CONST_ME_POFF)
				return true
			end
			bucket:transform(28468)
			item:transform(20136)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You fill some of the fine chalk into a bucket.")
			return true
		end
	end
	return Roshamuul.gatherChalk(player, item)
end

lowerRoshamuulChalk:id(20125)
lowerRoshamuulChalk:register()
