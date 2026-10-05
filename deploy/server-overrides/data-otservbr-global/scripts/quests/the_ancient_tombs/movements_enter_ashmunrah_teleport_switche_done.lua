-- Ashmunrah's teleport to the treasure room (uid 50138): for a player who has pulled all six levers once
-- (TheAncientTombs.ashmunrahDone; TibiaOT P0-E, 2026-10-05: five pulls were enough, and a pulled lever stayed locked
-- for 20 minutes, so the team's next player could not pull it).
local enterAshmunrahTeleport = MoveEvent()

function enterAshmunrahTeleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if not TheAncientTombs.ashmunrahDone(player) then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end

	local destination = Position(33198, 32885, 11)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

enterAshmunrahTeleport:type("stepin")
enterAshmunrahTeleport:uid(50138)
enterAshmunrahTeleport:register()
