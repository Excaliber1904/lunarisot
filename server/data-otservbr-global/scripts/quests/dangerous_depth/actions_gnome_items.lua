-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): Gnomus' stacks hand out their tool while the task is open and the player
-- carries none ("There are some trignometres lying around next to that device behind me. Take one", "Take one from the
-- stack here next to me"). OTServBR gave one per task for good (a flag set when the task was taken): a lost tool could
-- never be replaced and the task never finished. The messages are OTServBR's.
local K = Storage.Quest.U11_50.DangerousDepths.Gnomes

-- the unique id: the task's state key, the tool, the messages
local STACKS = {
	[57235] = { state = K.Charting, tool = 27308, found = "You have found a gnome charts.", none = "You can not use this item again." },
	[57236] = { state = K.Measurements, tool = 27307, found = "You have found a gnome trignometre.", none = "It is empty." },
}

local dangerousDepthItems = Action()

function dangerousDepthItems.onUse(player, item)
	local stack = STACKS[item.uid]
	if not stack then
		return false
	end
	if player:getStorageValue(stack.state) ~= 1 or player:getItemCount(stack.tool) > 0 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, stack.none)
		return true
	end
	if player:addItem(stack.tool, 1) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, stack.found)
	end
	return true
end

dangerousDepthItems:uid(57235, 57236)
dangerousDepthItems:register()
