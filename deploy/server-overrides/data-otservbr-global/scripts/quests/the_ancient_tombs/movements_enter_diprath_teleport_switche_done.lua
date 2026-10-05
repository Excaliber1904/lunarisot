-- Dipthrah's lever teleport (uid 50137): open while all eleven levers face right (TheAncientTombs.dipthrahOpen; TibiaOT
-- P0-E, 2026-10-05: it counted one player's own pulls; P0-E2: eleven, not seven). Passing it is remembered
-- (DiprathSwitchesGlobalStorage 7): his room (movements_enter_diprath_room.lua) lies past the door riddle.
local enterDiprathTeleport = MoveEvent()

function enterDiprathTeleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if not TheAncientTombs.dipthrahOpen() then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
		return true
	end

	local destination = Position(33083, 32568, 14)
	player:teleportTo(destination)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	player:setStorageValue(Storage.Quest.U7_4.TheAncientTombs.DiprathSwitchesGlobalStorage, 7)
	if player:getStorageValue(Storage.Quest.U7_4.TheAncientTombs.DiphtrahsTreasure) < 2 then
		player:setStorageValue(Storage.Quest.U7_4.TheAncientTombs.DiphtrahsTreasure, 2) -- the Quest Log: "walk through the right doors"
	end
	return true
end

enterDiprathTeleport:type("stepin")
enterDiprathTeleport:uid(50137)
enterDiprathTeleport:register()
