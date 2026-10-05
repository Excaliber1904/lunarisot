local movements_enter_diprath_room = MoveEvent()

function movements_enter_diprath_room.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local destination = Position(33092, 32590, 15)

	-- TibiaOT (P0-E, 2026-10-05): both the lever teleport and the door riddle are needed ("and" let either one through);
	-- P0-E2: the riddle is walked through its eight right doors (movements_dipthrah_riddle_doors.lua sets Diprath_sign1-8)
	if player:getStorageValue(Storage.Quest.U7_4.TheAncientTombs.DiprathSwitchesGlobalStorage) < 7 or player:getStorageValue(Storage.Quest.U7_4.TheAncientTombs.Diprath_sign8) ~= 1 then
		player:teleportTo(fromPosition, true)
		fromPosition:sendMagicEffect(CONST_ME_TELEPORT)
	else
		player:teleportTo(destination)
		destination:sendMagicEffect(CONST_ME_TELEPORT)
		-- TibiaOT (P0-E, 2026-10-05): the mission's last Quest Log step ("... and received ...") now comes with the
		-- helmet piece from the sarcophagus (quest_system1.lua), not on the way to the pharaoh
	end

	return true
end

movements_enter_diprath_room:type("stepin")
movements_enter_diprath_room:uid(40083)
movements_enter_diprath_room:register()
