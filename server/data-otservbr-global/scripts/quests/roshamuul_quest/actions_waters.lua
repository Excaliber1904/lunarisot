-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Waters of Life (lib/quests/roshamuul_waters.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md): the cistern's three levers, the pendulum (on a poison spine or a guardian),
-- the reward room's pile of bones, the step events of the stairway "$", the chamber's instable vortex and the reward
-- room's stairs out (their ids from lib/quests/roshamuul.lua's RS.UPPER_OBJECTS, set at startup), and the login that
-- takes a player out of the chamber or the reward room when the visit there is over.
local levers = Action()

function levers.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Waters.pullLever(player, item) ~= false
end

levers:aid(41205)
levers:register()

local pendulum = Action()

function pendulum.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Waters.usePendulum(player, target) ~= false
end

pendulum:id(20141)
pendulum:register()

local bones = Action()

function bones.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	Roshamuul.Waters.openBones(player)
	return true
end

bones:uid(41208)
bones:register()

local stairway = MoveEvent()

function stairway.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Roshamuul.Waters.enterChamber(player)
	end
	return true
end

stairway:type("stepin")
stairway:aid(41206)
stairway:register()

local vortex = MoveEvent()

function vortex.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Roshamuul.Waters.useVortex(player)
	end
	return true
end

vortex:type("stepin")
vortex:aid(41207)
vortex:register()

local stairsOut = MoveEvent()

function stairsOut.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Roshamuul.Waters.leave(player)
	end
	return true
end

stairsOut:type("stepin")
stairsOut:aid(41209)
stairsOut:register()

local login = CreatureEvent("RoshamuulWatersLogin")

-- Every login runs this, and a Lua error in any login event refuses the login (CreatureEvents::playerLogin): the
-- library is looked up and called under pcall, so a broken or missing library never keeps players out
function login.onLogin(player)
	local W = Roshamuul and Roshamuul.Waters
	if W and W.onLogin then
		local ok, err = pcall(W.onLogin, player)
		if not ok then
			logger.error("[LunarisOT] Waters of Life, the login of {}: {}", player:getName(), tostring(err))
		end
	end
	return true
end

login:register()
