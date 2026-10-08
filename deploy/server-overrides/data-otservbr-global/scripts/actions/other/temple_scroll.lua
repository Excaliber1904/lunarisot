local templeScroll = Action()

function templeScroll.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	-- LunarisOT (the reward wall chat, 2026-10-08; owner D98 (2)): a daily reward's item is gone 7 days after its claim
	if DailyReward and DailyReward.removeIfExpired and DailyReward.removeIfExpired(player, item) then
		return true
	end
	-- LunarisOT (the reward wall chat, 2026-10-08; TibiaWiki "Temple Teleport Scroll"): it can't be used in a no-logout
	-- zone, nor with a logout block or a protection zone block. It could from any protection zone whatever the blocks,
	-- and in a no-logout boss room or arena out of a fight; every premium player now gets one a week (day 5). It is used
	-- up only by a teleport: on the temple square itself, or when the engine refused the teleport, it was gone for nothing.
	local tile = player:getTile()
	local town = player:getTown()
	local temple = town and town:getTemplePosition()
	local refusal
	if not tile or tile:hasFlag(TILESTATE_NOLOGOUT) then
		refusal = "You can't use this here."
	elseif player:isPzLocked() or player:getCondition(CONDITION_INFIGHT, CONDITIONID_DEFAULT) then
		refusal = "You can't use this when you're in a fight."
	elseif not temple or not player:teleportTo(temple) then
		refusal = "You can't use this here."
	end
	if refusal then
		player:sendCancelMessage(refusal)
		fromPosition:sendMagicEffect(CONST_ME_POFF)
		return true
	end
	fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	item:remove()
	-- LunarisOT (P0-C2): Rashid does not take a scarab cheese carried by a temple teleport scroll (TibiaWiki, The
	-- Travelling Trader Quest; lib/quests/the_travelling_trader.lua)
	if TravellingTrader then
		TravellingTrader.spoilCarriedCheese(player)
	end
	return true
end

templeScroll:id(25718)
templeScroll:register()
