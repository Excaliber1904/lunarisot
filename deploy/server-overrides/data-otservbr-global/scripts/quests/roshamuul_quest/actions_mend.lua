-- LunarisOT (P0-G2, quest lane 1, 2026-10-08): Mend What's Broken (lib/quests/roshamuul_mend.lua; truth sheet
-- deploy/quests/truth/roshamuul-quest.md): the glimmering plants, a broken dream used on a half-buried face's mouth, the
-- pond (by its action id: other ponds of the same ids lie elsewhere), the room's chest and stairs (their ids from
-- lib/quests/roshamuul.lua's RS.UPPER_OBJECTS, set at startup), the login that takes a player out of the room after its
-- minute, and a shimmying butterfly's death (the Dream Butterfly's curse).
local plants = Action()

function plants.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Mend.useObject(player, item) ~= false
end

plants:id(20099, 20100, 20101, 20102, 20103, 20104, 20105, 20106, 20107, 20108)
plants:register()

local brokenDream = Action()

-- a "use with" on a mouth; a plain use or another target: nothing (the engine's "You cannot use this object.")
function brokenDream.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if type(target) ~= "userdata" or Creature(target) then
		return false
	end
	local mouth = false
	for _, id in ipairs(Roshamuul.Mend.MOUTHS) do
		mouth = mouth or target:getId() == id
	end
	if not mouth then
		return false
	end
	return Roshamuul.Mend.useFace(player, item, target) ~= false
end

brokenDream:id(20029)
brokenDream:register()

local pond = Action()

function pond.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	return Roshamuul.Mend.usePond(player) ~= false
end

pond:aid(41212)
pond:register()

local chest = Action()

function chest.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	Roshamuul.Mend.openChest(player)
	return true
end

chest:uid(41213)
chest:register()

local stairs = MoveEvent()

function stairs.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if player then
		Roshamuul.Mend.leaveRoom(player)
	end
	return true
end

stairs:type("stepin")
stairs:aid(41214)
stairs:register()

local login = CreatureEvent("RoshamuulMendLogin")

-- Every login runs this, and a Lua error in any login event refuses the login (CreatureEvents::playerLogin): the
-- library is looked up and called under pcall
function login.onLogin(player)
	local D = Roshamuul and Roshamuul.Mend
	if D and D.onLogin then
		local ok, err = pcall(D.onLogin, player)
		if not ok then
			logger.error("[LunarisOT] Mend What's Broken, the login of {}: {}", player:getName(), tostring(err))
		end
	end
	return true
end

login:register()

local butterflyDeath = CreatureEvent("RoshamuulButterflyDeath")

function butterflyDeath.onDeath(creature, corpse, killer, mostDamageKiller, unjustified, mostDamageUnjustified)
	Roshamuul.Mend.butterflyKilled(creature)
	return true
end

butterflyDeath:register()
