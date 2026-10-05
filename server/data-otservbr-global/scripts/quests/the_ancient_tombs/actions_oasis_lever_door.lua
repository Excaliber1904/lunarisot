-- Rahemos' three hats (levers, aid 12107): "Each member of your team must find the Carrot under one of the three hats in
-- order to enter the door. If you guess wrong you will lose 200 hp." (TibiaWiki). TibiaOT (P0-E2, 2026-10-05): the
-- carrot lets its finder through the door (33122,32765,14), a quest door whose key is the storage
-- TheAncientTombs.RAHEMOS_DOOR.key (its action id is set at startup, tibiaot_map_fixes.lua). OTServBR opened the door
-- for everyone, and the closing-door script then sent everyone back (it read the door's action id 12107 as the key).
local function revertCarrotAndLever(position, carrotPosition)
	local leverItem = Tile(position):getItemById(2773)
	if leverItem then
		leverItem:transform(2772)
	end

	local carrotItem = Tile(carrotPosition):getItemById(3595)
	if carrotItem then
		carrotItem:remove()
	end
end

local theAncientOasisLever = Action()
function theAncientOasisLever.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.itemid ~= 2772 then
		return true
	end

	if math.random(3) == 1 then
		local hatPosition = Position(toPosition.x - 1, toPosition.y, toPosition.z)
		hatPosition:sendMagicEffect(CONST_ME_MAGIC_GREEN)
		TheAncientTombs.RAHEMOS_DOOR.pos:sendMagicEffect(CONST_ME_MAGIC_GREEN)
		Game.createItem(3595, 1, hatPosition)

		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You found the carrot! The door is open!")
		player:setStorageValue(TheAncientTombs.RAHEMOS_DOOR.key, 1)
		item:transform(2773)
		addEvent(revertCarrotAndLever, 4 * 1000, toPosition, hatPosition)
		return true
	end

	player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You guessed wrong! Take this! Carrot changed now the Hat!")
	doAreaCombatHealth(player, COMBAT_PHYSICALDAMAGE, player:getPosition(), 0, -200, -200, CONST_ME_POFF)
	return true
end

theAncientOasisLever:aid(12107)
theAncientOasisLever:register()
