-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): Lardoc's container hands out gnomish pesticides while his pesticide task is
-- open and the player carries none ("Get one of the gnomish devices from the container next to me"). OTServBR gave one
-- per character for good (a flag no task reset): after the first time it said "It is empty." The messages are OTServBR's.
local dangerousDepthChest = Action()

function dangerousDepthChest.onUse(player, item)
	if player:getStorageValue(Storage.Quest.U11_50.DangerousDepths.Scouts.Diremaw) ~= 1 or player:getItemCount(27498) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "It is empty.")
		return true
	end
	if player:addItem(27498, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found gnomish pesticides.")
	end
	return true
end

dangerousDepthChest:uid(57234)
dangerousDepthChest:register()
