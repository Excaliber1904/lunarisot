-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, the Scorpion Grave's left side (placed at startup by
-- revenge_of_the_ogres.lua; lib/quests/kilmaresh.lua): its message, and Saideh's mission moves on. OTServBR's version
-- checked Alyxo's tortoise and its unique id was on no map item.
local O = Kilmaresh.Ogres
local graveLeft = Action()

function graveLeft.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item:getId() ~= O.GRAVE_LEFT.id then
		return false
	end
	-- the grave's own message first: setting the storage sends "Your questlog has been updated."
	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, O.GRAVE_MESSAGE)
	if player:getStorageValue(O.S.Mission) == O.MISSION_ACCEPTED then
		player:setStorageValue(O.S.Mission, O.MISSION_GRAVE)
	end
	return true
end

graveLeft:position(O.GRAVE_LEFT.pos)
graveLeft:register()
