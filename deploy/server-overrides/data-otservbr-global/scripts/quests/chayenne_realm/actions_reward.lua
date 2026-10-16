local chayenneReward = Action()
function chayenneReward.onUse(player, item, fromPosition, itemEx, toPosition)
	if player:getStorageValue(Storage.ChayenneReward) < 1 then
		local backpack = player:addItem(5949, 1)
		backpack:addItem(16244, 1)
		backpack:addItem(3659, 1)
		-- (LunarisOT, the second quality backlog chat, 2026-10-15; finding (108), lesson L60: an enchanted dracoyle statue
		-- loses its charge after days, TibiaWiki "Dracoyle Statue (Enchanted)"; a made item starts no decay)
		local statue = backpack:addItem(9034, 1)
		if statue then
			statue:decay()
		end
		backpack:addItem(3027, 1)
		backpack:addItem(5882, 1)
		backpack:addItem(5791, 1)
		backpack:addItem(2995, 1)
		backpack:addItem(6570, 1)
		player:setStorageValue(Storage.ChayenneReward, 1)
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a beach backpack.")
	else
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You already got your reward.")
	end
	return true
end

chayenneReward:aid(55023)
chayenneReward:register()
