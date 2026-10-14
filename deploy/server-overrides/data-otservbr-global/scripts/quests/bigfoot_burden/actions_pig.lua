-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): the little pig counts its own meals (BigfootsBurden.PIG_FEEDINGS on the
-- item), as TibiaWiki's spoiler tells it: "Little Pig disappears after 1 hour, if it will happen you have to buy a next
-- one from NPC Gnomally and process the feeding again" (OTServBR's count stayed with the player: a new pig, or none,
-- still reported three meals). The player's MushroomCount follows the last pig fed, for the Quest Log.
local bigfootPig = Action()
function bigfootPig.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if type(target) ~= "userdata" or not target:isItem() or target.itemid ~= 15830 then
		return false
	end

	if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.MissionMushroomDigger) ~= 1 then
		return false
	end

	local fed = tonumber(item:getCustomAttribute(BigfootsBurden.PIG_FEEDINGS)) or 0
	if fed >= 3 then
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The little pig is stuffed and you better return it home.")
		return true
	end

	fed = fed + 1
	item:setCustomAttribute(BigfootsBurden.PIG_FEEDINGS, fed)
	-- a pig from Gnomally's shop: its hour starts at its first meal (a bought item starts no decay; the task's pig is
	-- already decaying, and its hour is not restarted)
	if (item:getAttribute(ITEM_ATTRIBUTE_DECAYSTATE) or 0) == 0 then
		item:decay()
	end
	player:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.MushroomCount, fed)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The little pig happily eats the truffles.")
	target:transform(15701)
	toPosition:sendMagicEffect(CONST_ME_GROUNDSHAKER)
	return true
end

bigfootPig:id(15828)
bigfootPig:register()
