local movements_enter_mahrdis_room = MoveEvent()

function movements_enter_mahrdis_room.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local destination = Position(33190, 32947, 15)
	-- the coal basin's step (1) lets the player in, again after dying in there
	if player:getStorageValue(Storage.Quest.U7_4.TheAncientTombs.MahrdisTreasure) < 1 then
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

movements_enter_mahrdis_room:type("stepin")
movements_enter_mahrdis_room:uid(40084)
movements_enter_mahrdis_room:register()
