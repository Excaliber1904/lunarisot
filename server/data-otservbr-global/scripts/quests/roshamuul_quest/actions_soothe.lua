-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Soothing Bad Dreams (lib/quests/roshamuul_soothe.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md): the delicate pan on the Dream Sand River, the three humming sneeze blossoms,
-- dream sand on a bad dream, the stairs into the two reward rooms and out of them, the bookcase and the pile of bones
-- (their ids from lib/quests/roshamuul.lua's RS.UPPER_OBJECTS, set at startup), and the login that takes a player out of
-- a room after its time.
local pan = Action()

function pan.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Soothe.usePan(player, item, toPosition) ~= false
end

pan:id(20048)
pan:register()

local blossom = Action()

function blossom.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Soothe.useBlossom(player, item) ~= false
end

blossom:id(20132)
blossom:register()

local dreamSand = Action()

-- a "use with" on a bad dream; anything else: nothing (the engine's "You cannot use this object.")
function dreamSand.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if type(target) ~= "userdata" then
		return false
	end
	local creature = Creature(target)
	if not creature then
		return false
	end
	return Roshamuul.Soothe.soothe(player, item, creature) ~= false
end

dreamSand:id(20030)
dreamSand:register()

local function stairsInto(room, aid)
	local stairs = MoveEvent()

	function stairs.onStepIn(creature, item, position, fromPosition)
		local player = creature:getPlayer()
		if player then
			Roshamuul.Soothe.enterRoom(player, room)
		end
		return true
	end

	stairs:type("stepin")
	stairs:aid(aid)
	stairs:register()
end

stairsInto("strange", 41215)
stairsInto("eerie", 41216)

local stairsOut = MoveEvent()

function stairsOut.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Roshamuul.Soothe.leaveRoom(player)
	end
	return true
end

stairsOut:type("stepin")
stairsOut:aid(41217)
stairsOut:register()

local reward = Action()

function reward.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	Roshamuul.Soothe.openReward(player, item)
	return true
end

reward:uid(41218, 41219)
reward:register()

local login = CreatureEvent("RoshamuulSootheLogin")

-- Every login runs this, and a Lua error in any login event refuses the login (CreatureEvents::playerLogin): the
-- library is looked up and called under pcall
function login.onLogin(player)
	local S = Roshamuul and Roshamuul.Soothe
	if S and S.onLogin then
		local ok, err = pcall(S.onLogin, player)
		if not ok then
			logger.error("[LunarisOT] Soothing Bad Dreams, the login of {}: {}", player:getName(), tostring(err))
		end
	end
	return true
end

login:register()
