-- The Way of the Monk on Dawnport: the four Merudri shrines, "the shrine of Darkness" (one step of the eleven; the rules:
-- data-otservbr-global/lib/quests/the_way_of_the_monk.lua). Each gives 50 experience once (TibiaWiki BR); one is enough for
-- Ambassador Manop's "seeker".
-- LunarisOT (P0-B, 2026-10-05): the lit shrine goes back to the unlit one through the shared helper; the message is the
-- shared one.
local config = {
	{ pos = Position(32046, 31861, 5), storage = Storage.Quest.U14_15.TheWayOfTheMonk.DawnportFirstShrine },
	{ pos = Position(32082, 31879, 5), storage = Storage.Quest.U14_15.TheWayOfTheMonk.DawnportSecondShrine },
	{ pos = Position(32048, 31888, 6), storage = Storage.Quest.U14_15.TheWayOfTheMonk.DawnportThirdShrine },
	{ pos = Position(32067, 31915, 6), storage = Storage.Quest.U14_15.TheWayOfTheMonk.DawnportFourthShrine },
}

local Shrines = Action()
function Shrines.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	for _, shrine in ipairs(config) do
		if fromPosition == shrine.pos then
			fromPosition:sendMagicEffect(37)
			TheWayOfTheMonk.lightUp(item, Position(fromPosition.x, fromPosition.y, fromPosition.z))

			if player:getStorageValue(shrine.storage) >= 1 then
				player:sendTextMessage(MESSAGE_EVENT_ADVANCE, TheWayOfTheMonk.TEXT.order)
				return true
			end

			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format(TheWayOfTheMonk.TEXT.honour, "Darkness"))
			player:addExperience(50, true)
			player:setStorageValue(shrine.storage, 1)
		end
	end
	return true
end

for _, shrine in ipairs(config) do
	Shrines:position(shrine.pos)
end
Shrines:register()
