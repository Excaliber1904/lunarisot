local action_water_fountain = Action()

function action_water_fountain.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if player:getStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission02) ~= 1 then
		return true
	end

	-- LunarisOT (P0-C1): ripples in the water, and the tear on the floor beneath the player (TibiaWiki, The Djinn War -
	-- Efreet Faction/Spoiler); it was made on the fountain's own square
	fromPosition:sendMagicEffect(CONST_ME_WATERSPLASH)
	Game.createItem(3233, 1, player:getPosition())
	player:setStorageValue(Storage.Quest.U7_4.DjinnWar.EfreetFaction.Mission02, 2)
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You have found a tear of daraman.")
	return true
end

action_water_fountain:aid(12105)
action_water_fountain:register()
