local config = {
	[4226] = { premium = true, destination = Position(32243, 32598, 8) },
	[4227] = { destination = Position(32624, 31855, 11) },
	[4228] = { division = "upper", destination = Position(32228, 32596, 8) },
	[4229] = { destination = Position(32237, 32605, 8) },
	[4230] = { division = "upper", destination = Position(32243, 32619, 9) },
	[4231] = { destination = Position(32237, 32605, 9) },
	[4232] = { division = "upper", destination = Position(32240, 32620, 10) },
	[4233] = { destination = Position(32237, 32605, 10) },
	[4234] = { division = "middle", destination = Position(32227, 32598, 11) },
	[4235] = { destination = Position(32237, 32605, 11) },
	[4236] = { division = "middle", destination = Position(32238, 32622, 12) },
	[4237] = { destination = Position(32237, 32605, 12) },
	[4238] = { division = "lower", destination = Position(32244, 32619, 13) },
	[4239] = { destination = Position(32237, 32605, 13) },
	[4240] = { division = "lower", destination = Position(32244, 32588, 14) },
	[4241] = { destination = Position(32237, 32605, 14) },
	[4242] = { division = "lower", destination = Position(32224, 32606, 15) },
	[4243] = { destination = Position(32237, 32605, 15) },
}

-- The teleports from the shaft into each division check its level range (TibiaWiki: Upper Spike 25-49, Middle Spike
-- 50-79, Lower Spike 80+; the task scripts put Upper on floors 8-10, Middle on 11-12, Lower on 13-15). The level
-- fields were never read, so anyone could enter any division.
local divisions = {
	upper = { name = "Upper Spike", min = 25, max = 49 },
	middle = { name = "Middle Spike", min = 50, max = 79 },
	lower = { name = "Lower Spike", min = 80 },
}

local spikeTeleport = MoveEvent()

function spikeTeleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local targetPortal = config[item.actionid]
	if not targetPortal then
		return true
	end

	if targetPortal.premium then
		if not player:isPremium() then
			local toPosition = Position(32624, 31855, 11)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only premium accounts can use this teleporter.")
			player:teleportTo(toPosition)
			position:sendMagicEffect(CONST_ME_TELEPORT)
			toPosition:sendMagicEffect(CONST_ME_TELEPORT)
			return true
		end
	end

	local division = targetPortal.division and divisions[targetPortal.division]
	if division and (player:getLevel() < division.min or (division.max and player:getLevel() > division.max)) then
		local range = division.max and (division.min .. " to " .. division.max) or (division.min .. " or higher")
		player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "Only adventurers of level " .. range .. " may enter the " .. division.name .. ".")
		player:teleportTo(fromPosition, true)
		return true
	end

	player:teleportTo(targetPortal.destination)
	position:sendMagicEffect(CONST_ME_TELEPORT)
	targetPortal.destination:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

spikeTeleport:type("stepin")

for index, value in pairs(config) do
	spikeTeleport:aid(index)
end

spikeTeleport:register()
