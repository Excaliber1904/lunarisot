local adventurersGuild = MoveEvent()

function adventurersGuild.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local townId = player:getStorageValue(Storage.Quest.U9_80.AdventurersGuild.Stone)
	local destination = townId ~= -1 and Town(townId):getTemplePosition() or player:getTown():getTemplePosition()

	player:setStorageValue(Storage.Quest.U9_80.AdventurersGuild.Stone, -1)
	player:teleportTo(destination)
	position:sendMagicEffect(CONST_ME_TELEPORT)
	destination:sendMagicEffect(CONST_ME_TELEPORT)
	-- LunarisOT (P0-C2): sent to the hometown's temple (not back where the player came from), it works as a temple
	-- teleport: Rashid does not take a scarab cheese carried that way (lib/quests/the_travelling_trader.lua)
	if townId == -1 and TravellingTrader then
		TravellingTrader.spoilCarriedCheese(player)
	end
	return true
end

adventurersGuild:type("stepin")
adventurersGuild:aid(4253)
adventurersGuild:register()
