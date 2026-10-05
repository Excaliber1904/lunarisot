-- Ashmunrah's teleport to the treasure room (uid 50138): with all six levers turned right it takes one player and the
-- levers go back, so the next member of the team pulls them again ("This must be done for each member of your team
-- once", TibiaWiki; TheAncientTombs.ashmunrahOpen/ashmunrahPassed). TibiaOT P0-E2, 2026-10-05: P0-E kept each player's
-- own pulls; OTServBR let five pulls through and locked a pulled lever for 20 minutes.
local enterAshmunrahTeleport = MoveEvent()

function enterAshmunrahTeleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if not TheAncientTombs.ashmunrahOpen() then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end

	TheAncientTombs.ashmunrahPassed()
	local destination = Position(33198, 32885, 11)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

enterAshmunrahTeleport:type("stepin")
enterAshmunrahTeleport:uid(50138)
enterAshmunrahTeleport:register()
