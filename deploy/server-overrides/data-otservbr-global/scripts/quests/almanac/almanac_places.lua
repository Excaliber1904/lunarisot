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

-- every way in and out of the crypt is a "magic field" with a step-in script by action id (not a teleport: map notes 6)
local ways = MoveEvent()

function ways.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Almanac.onWay(player, item)
	end
	return true
end

ways:type("stepin")
for aid in pairs(Almanac.WAYS) do
	ways:aid(aid)
end
ways:register()

-- the wings' seals: open, they let the team through and stay open until the wing resets (Canary's closing door would
-- push back whoever lacks storage 41109 and close it behind each player: an action id's move event comes first)
local sealIn = MoveEvent()

function sealIn.onStepIn(creature, item, position, fromPosition)
	return true
end

sealIn:type("stepin")
sealIn:aid(Almanac.AID.SEAL)
sealIn:register()

local sealOut = MoveEvent()

function sealOut.onStepOut(creature, item, position, fromPosition)
	return true
end

sealOut:type("stepout")
sealOut:aid(Almanac.AID.SEAL)
sealOut:register()

-- the Door of Phases: in only for those who walked the moon's road; it closes behind the last one
local doorIn = MoveEvent()

function doorIn.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	return Almanac.onDoorStepIn(player, item, position, fromPosition)
end

doorIn:type("stepin")
doorIn:aid(Almanac.AID.DOOR)
doorIn:register()

local doorOut = MoveEvent()

function doorOut.onStepOut(creature, item, position, fromPosition)
	return Almanac.onDoorStepOut(creature, item, position)
end

doorOut:type("stepout")
doorOut:aid(Almanac.AID.DOOR)
doorOut:register()

-- a player who logs in inside a wing that no longer holds their team goes to the vestibule
-- (the quality backlog chat, 2026-10-15; finding (121), lesson L70: a Lua error in any login event refuses the login,
-- so the library is looked up when the event runs and called under pcall, and its first error is logged)
local login = CreatureEvent("AlmanacWingLogin")
local loginErrorLogged = false

function login.onLogin(player)
	local onLoginPlace = Almanac and Almanac.onLoginPlace
	if onLoginPlace then
		local ok, err = pcall(onLoginPlace, player)
		if not ok and not loginErrorLogged then
			loginErrorLogged = true
			logger.error("[Almanac] the login of {}: {} (later errors of this login event are not logged until the next start)", player:getName(), tostring(err))
		end
	end
	return true
end

login:register()
