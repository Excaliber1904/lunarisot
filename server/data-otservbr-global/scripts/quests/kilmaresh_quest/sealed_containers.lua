-- LunarisOT (P0-F, 2026-10-08): the Kilmaresh Quest's containers put on the map at startup (the Aspiring Oracle's
-- sarcophagus, Wanted's ornate case; Kilmaresh.SEALED in lib/quests/kilmaresh.lua) take nothing. Their Actions never
-- open them, so an item dropped into one could never be taken out, and the next start-up puts them there anew, empty.
-- The map refuses a throw onto their squares (they block), but a Browse Field window shows them as items, and a drop onto
-- a container item in a window goes into it (Container::queryDestination): such a move is refused here. (Every item move
-- passes here: a few lookups, and nothing at all should the quest's lib be missing.)
local function isSealed(thing)
	local kilmaresh = rawget(_G, "Kilmaresh")
	return kilmaresh ~= nil and kilmaresh.SEALED ~= nil and thing ~= nil and thing.isItem ~= nil and thing:isItem() and kilmaresh.SEALED[thing:getActionId()] == true
end

local sealed = EventCallback("KilmareshSealedContainers")

function sealed.playerOnMoveItem(player, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	local refuse = isSealed(toCylinder)
	if not refuse and toPosition.x == CONTAINER_POSITION and toPosition.y >= 0x40 and toCylinder and toCylinder.isContainer and toCylinder:isContainer() then
		refuse = isSealed(toCylinder:getItem(toPosition.z))
	end
	if refuse then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	return true
end

sealed:register()
