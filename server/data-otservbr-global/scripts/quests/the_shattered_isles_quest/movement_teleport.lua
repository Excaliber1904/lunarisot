-- The four mushrooms to lay on the four coal basins. (The tiles used to be looked up when the script loaded, before
-- the map exists, so the sacrifice was never checked and everyone went through.)
local sacrifices = {
	{ itemId = 3723, position = Position(31918, 32598, 10) }, -- white mushroom, top left
	{ itemId = 3725, position = Position(31918, 32599, 10) }, -- brown mushroom, bottom left
	{ itemId = 3732, position = Position(31920, 32598, 10) }, -- green mushroom, top right
	{ itemId = 3728, position = Position(31920, 32599, 10) }, -- dark mushroom, bottom right
}

local teleport = MoveEvent()

function teleport.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local complete = true
	for _, sacrifice in ipairs(sacrifices) do
		local tile = Tile(sacrifice.position)
		if not (tile and tile:getItemById(sacrifice.itemId)) then
			complete = false
		end
	end

	-- LunarisOT (P0-D): the mushrooms on the basins burn at every entry, a wrong offering too (TibiaWiki's spoiler: "every
	-- time someone enter the teleport, the four mushrooms vanish"); only a complete one opened the way before
	for _, sacrifice in ipairs(sacrifices) do
		local tile = Tile(sacrifice.position)
		if tile then
			for _, mushroomId in ipairs({ 3723, 3725, 3732, 3728 }) do
				local mushroom = tile:getItemById(mushroomId)
				if mushroom then
					mushroom:getPosition():sendMagicEffect(CONST_ME_HITBYFIRE)
					mushroom:remove(1)
				end
			end
		end
	end

	if not complete then
		local failDestination = Position(31919, 32596, 10)
		player:teleportTo(failDestination)
		position:sendMagicEffect(CONST_ME_ENERGYHIT)
		failDestination:sendMagicEffect(CONST_ME_ENERGYHIT)
		return true
	end

	local successDestination = Position(31916, 32607, 10)
	player:teleportTo(successDestination)
	position:sendMagicEffect(CONST_ME_HITBYFIRE)
	successDestination:sendMagicEffect(CONST_ME_HITBYFIRE)
	return true
end

teleport:type("stepin")
teleport:aid(12585)
teleport:register()
