-- LunarisOT (2026-10): Child of Destiny on the Isle of Destiny (lib/quests/child_of_destiny.lua,
-- deploy/quests/isle-of-destiny.md): the 16 cellar chests (by their unique ids, which beat the knight chests' aid 2000),
-- the festival's chests and boxes, Kurt's chest and Yandur's healing rune (an action id set at startup: some stand on
-- squares players can walk on, where a position action would refuse every item they use), the Gate of Initiates, and
-- at startup the two things our map lacks: Kurt's chest and the hole into the sorcerer dungeon (D-IoD15).
local COD = ChildOfDestiny

-- ---------------------------------------------------------------------------------------------- the cellar chests

local cellar = Action()

function cellar.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return COD.onCellarChest(player, item)
end

for uid in pairs(COD.CHESTS) do
	cellar:uid(uid)
end
cellar:register()

-- ------------------------------------------------- the festival's chests and boxes, Kurt's chest, Yandur's rune

local places = Action()

function places.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return COD.onPlace(player, item)
end

places:aid(COD.AID)
places:register()

-- they stay where they are for everyone: not moved, picked up or turned (Canary refuses a move or turn when any
-- callback says no; IMMOVABLE_ACTION_ID does the same in Player:onMoveItem and PlayerOnRotateItemBaseEvent)
local keepMove = EventCallback("ChildOfDestinyKeepPlacesMove")

function keepMove.playerOnMoveItem(player, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	if item:getActionId() == COD.AID then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	return true
end

keepMove:register()

local keepTurn = EventCallback("ChildOfDestinyKeepPlacesTurn")

function keepTurn.playerOnRotateItem(player, item, position)
	if item:getActionId() == COD.AID then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	return true
end

keepTurn:register()

-- ------------------------------------------------------------------------------------------ the Gate of Initiates

local gate = MoveEvent()

function gate.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		COD.onGate(player, position, fromPosition)
	end
	return true
end

gate:type("stepin")
for _, pos in ipairs(COD.POS.gate) do
	gate:position(pos)
end
gate:register()

-- --------------------------------------------------------------------------------------------------- at startup

local startup = GlobalEvent("ChildOfDestinyStartup")

function startup.onStartup()
	COD.startup()
	return true
end

startup:register()
