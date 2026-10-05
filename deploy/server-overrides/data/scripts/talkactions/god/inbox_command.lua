local inboxCommand = TalkAction("/inbox")

-- TibiaOT (A5): "add" did nothing while the Store inbox was empty (it sat inside the "inbox has items" check), "remove"
-- skipped items (it removed while walking the list), the answers were said aloud in Default chat, and a missing word
-- did nothing without a hint. Now: add works always, every matching item is removed, the answer is a private message.
local USAGE = "Usage: /inbox <player>, add, <item id> or /inbox <player>, remove, <item id>"

function inboxCommand.onSay(player, words, param)
	-- create log
	logCommand(player, words, param)

	local split = param:split(",")
	local target = split[1] and Player(split[1]:trim())
	if not target then
		player:sendCancelMessage("Player not found. " .. USAGE)
		return true
	end
	local action = split[2] and split[2]:trim():lower() or ""
	local itemId = split[3] and tonumber(split[3]:trim())
	if (action ~= "add" and action ~= "remove") or not itemId then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, USAGE)
		return true
	end

	local inbox = target:getStoreInbox()
	if not inbox then
		player:sendCancelMessage(target:getName() .. " has no Store inbox.")
		return true
	end
	if action == "add" then
		if not ItemType(itemId):getId() or ItemType(itemId):getId() == 0 then
			player:sendCancelMessage("There is no item with id " .. itemId .. ".")
			return true
		end
		if not target:addItemStoreInbox(itemId, 1, true, false) then -- (Astra 02 A-30: nil when the inbox refused it)
			player:sendCancelMessage(string.format("%s's Store inbox refused %s (%d).", target:getName(), ItemType(itemId):getName(), itemId))
			return true
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Added %s (%d) to %s's Store inbox.", ItemType(itemId):getName(), itemId, target:getName()))
	else
		local found = {}
		for i = 0, inbox:getSize() - 1 do
			local item = inbox:getItem(i)
			if item and item:getId() == itemId then
				found[#found + 1] = item
			end
		end
		for _, item in ipairs(found) do
			item:remove()
		end
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, string.format("Removed %d item(s) with id %d from %s's Store inbox.", #found, itemId, target:getName()))
	end
	player:getPosition():sendMagicEffect(CONST_ME_TUTORIALSQUARE)
	return true
end

inboxCommand:separator(" ")
inboxCommand:setDescription("[Usage]: /inbox {PlayerName},{add|remove},{itemId}")
inboxCommand:groupType("god")
inboxCommand:register()
