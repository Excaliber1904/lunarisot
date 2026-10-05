-- Thalas' teleport (uid 50135): open while all eight levers are on (TheAncientTombs.thalasOpen; TibiaOT P0-E,
-- 2026-10-05: it counted one player's own pulls).
local enterThalasTeleport = MoveEvent()

function enterThalasTeleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if not TheAncientTombs.thalasOpen() then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end

	local destination = Position(33367, 32805, 14)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	if player:getStorageValue(Storage.Quest.U7_4.TheAncientTombs.ThalasTreasure) < 1 then
		player:setStorageValue(Storage.Quest.U7_4.TheAncientTombs.ThalasTreasure, 1) -- the Quest Log: "you have pulled all 8 levers"
	end
	return true
end

enterThalasTeleport:type("stepin")
enterThalasTeleport:uid(50135)
enterThalasTeleport:register()
