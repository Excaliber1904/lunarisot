-- LunarisOT (2026-10-05): The Almanac of the Dark Orders at startup, and the guards that keep its objects in place
-- (data-otservbr-global/lib/quests/almanac.lua; the design deploy/quests/almanac-of-the-dark-orders.md 7.4, 10.4).

-- the action ids on the real map's objects (the shrine, Antaly's scroll, Antirra's bookcase, the four fires),
-- Suhayla's telescope, and the crypt's names and look texts (a map file cannot carry them)
local startup = GlobalEvent("AlmanacStartup")

function startup.onStartup()
	local set = Almanac.startup()
	logger.info("[Almanac] {} map objects set{}", set, #Almanac.missing > 0 and string.format(", %d missing", #Almanac.missing) or "")
	return true
end

startup:register()

-- every map object of the quest stays where it is for everyone: not moved, picked up or turned (Canary refuses a move
-- or turn when any callback says no; Child of Destiny does the same). A standing mirror of a wing turns the quest's
-- way instead (the client's "Rotate" does what "Use" does).
local keepMove = EventCallback("AlmanacKeepObjectsMove")

function keepMove.playerOnMoveItem(player, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	if Almanac.isGuarded(item) then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	return true
end

keepMove:register()

local keepTurn = EventCallback("AlmanacKeepObjectsTurn")

function keepTurn.playerOnRotateItem(player, item, position)
	if item:getActionId() == Almanac.AID.MIRROR then
		if Almanac.onMirror then
			Almanac.onMirror(player, item)
		end
		return false
	end
	if Almanac.isGuarded(item) then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	return true
end

keepTurn:register()
