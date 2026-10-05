-- In Service of Yalahar: Palimuth's reward room, one prize per character (questline 53 -> 54). North to south as
-- TibiaWiki shows the room: armor, leg piece, mask, footwraps (the fourth chest, 15.00's Monk prize, is put on the map
-- by tibiaot_map_fixes.lua). TibiaOT (P0-E, 2026-10-05): the find message comes before the storage changes, so the
-- player reads it before "Your questlog has been updated." as in CipSoft's game.
local REWARDS = {
	[3088] = { itemId = 8862, text = "You have found a yalahari armor." },
	[3090] = { itemId = 8863, text = "You have found a yalahari leg piece." },
	[3089] = { itemId = 8864, text = "You have found a yalahari mask." },
	[30091] = { itemId = 50289, text = "You have found a pair of yalahari footwraps." },
}

local inServiceYalaharReward = Action()
function inServiceYalaharReward.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local reward = REWARDS[item.uid]
	if not reward then
		return true
	end
	if player:getStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Questline) ~= 53 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The chest is empty.")
		return true
	end
	player:addItem(reward.itemId, 1)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, reward.text)
	player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Questline, 54)
	player:setStorageValue(Storage.Quest.U8_4.InServiceOfYalahar.Mission10, 5) -- the Quest Log's "Mission 10: The Final Battle" done
	return true
end

inServiceYalaharReward:uid(3088, 3089, 3090, 30091)
inServiceYalaharReward:register()
