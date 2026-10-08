local lowerRoshamuul20122 = MoveEvent()

function lowerRoshamuul20122.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return false
	end

	if item:getId() == 20122 then
		player:teleportTo(Position(33554, 32546, 7))
		player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end

	return false
end

lowerRoshamuul20122:type("stepin")
lowerRoshamuul20122:id(20122)
lowerRoshamuul20122:register()

-- LunarisOT (P0-G): the cave ramps keep their cave for 2 minutes (lib/quests/roshamuul.lua, RS.rampDestination; it was a
-- new random cave at every step). The map's own action id 1500 on the ramp stairs (the startup table's 55000 is gone: it
-- went on the ground and the stairs, so the event ran twice a step).
local lowerRoshamuul1500 = MoveEvent()

function lowerRoshamuul1500.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return false
	end

	local cave = Roshamuul.rampDestination(position)
	if not cave or player:getPosition() ~= position then
		return true
	end
	player:teleportTo(cave)
	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

lowerRoshamuul1500:type("stepin")
lowerRoshamuul1500:aid(Roshamuul.RAMP_AID)
lowerRoshamuul1500:register()
