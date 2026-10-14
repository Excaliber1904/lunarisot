local function revertAid(position)
	local mushroom = Tile(position):getItemById(15704)
	if mushroom then
		mushroom:removeAttribute(ITEM_ATTRIBUTE_ACTIONID)
	end
end

local bigfootMushroom = Action()
function bigfootMushroom.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item:hasAttribute(ITEM_ATTRIBUTE_ACTIONID) then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have to wait to extract spores from this mushroom.")
		return true
	end

	local spore = Game.createItem(math.random(15705, 15708), 1, toPosition)
	if spore then
		spore:decay()
		item:setActionId(100)
		-- LunarisOT (P0-H1): "You must wait 2 minutes to be able to use a mushroom again" (TibiaWiki's spoiler; it was 2-4)
		addEvent(revertAid, 2 * 60 * 1000, toPosition)
	end
	return true
end

bigfootMushroom:id(15704)
bigfootMushroom:register()
