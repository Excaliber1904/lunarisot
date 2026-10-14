local positions = {
	{ x = 33831, y = 32138, z = 14 },
	{ x = 34021, y = 32037, z = 14 },
	{ x = 33784, y = 32205, z = 14 },
	{ x = 33921, y = 32402, z = 14 },
	{ x = 33829, y = 32187, z = 14 },
	{ x = 33982, y = 32234, z = 14 },
}

local energyEntrance = MoveEvent()

function energyEntrance.onStepIn(creature, item, position, fromPosition, toPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): "You need 15 points to be granted access to the Warzones (10 if you have
	-- already defeated the bosses of the Bigfoot's Burden Quest: Warzones 1, 2 and Warzone 3)" (TibiaWiki's spoiler): the
	-- bosses beaten (DangerousDepths.accessCost), not the war hero trades it read
	local function enough(faction)
		return DangerousDepths.points(player, faction) >= DangerousDepths.accessCost(player)
	end

	if player:getPosition() == Position(33831, 32138, 14) then
		if enough("scouts") then
			player:teleportTo(Position(34023, 32037, 14))
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You can not use this portal yet.")
			player:teleportTo(Position(fromPosition.x, fromPosition.y + 1, fromPosition.z))
		end
	elseif player:getPosition() == Position(34021, 32037, 14) then
		player:teleportTo(Position(33831, 32141, 14))
	elseif player:getPosition() == Position(33784, 32205, 14) then
		if enough("dwarves") then
			player:teleportTo(Position(33921, 32401, 14))
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You can not use this portal yet.")
			player:teleportTo(Position(fromPosition.x - 1, fromPosition.y, fromPosition.z))
		end
	elseif player:getPosition() == Position(33921, 32402, 14) then
		player:teleportTo(Position(33782, 32205, 14))
	elseif player:getPosition() == Position(33829, 32187, 14) then
		if enough("gnomes") then
			player:teleportTo(Position(33982, 32236, 14))
		else
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You can not use this portal yet.")
			player:teleportTo(Position(fromPosition.x, fromPosition.y - 1, fromPosition.z))
		end
	elseif player:getPosition() == Position(33982, 32234, 14) then
		player:teleportTo(Position(33829, 32186, 14))
	end

	player:getPosition():sendMagicEffect(CONST_ME_TELEPORT)

	return true
end

for index, value in pairs(positions) do
	energyEntrance:position(value)
end

energyEntrance:register()
