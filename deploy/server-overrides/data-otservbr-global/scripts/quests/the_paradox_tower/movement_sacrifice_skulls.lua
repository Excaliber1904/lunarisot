local positions = {
	{ x = 32563, y = 31957, z = 1 },
	{ x = 32565, y = 31957, z = 1 },
	{ x = 32567, y = 31957, z = 1 },
	{ x = 32569, y = 31957, z = 1 },
}

local sacrificeSkulls = MoveEvent()

function sacrificeSkulls.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	for i = 1, #positions do
		local tile = Tile(positions[i])
		if not tile or not tile:getItemById(3114) then
			return true
		end
	end

	-- (it used an undefined global as the key, which the engine refuses, and showed a Krailos quest text)
	if player:getStorageValue(Storage.Quest.U7_24.TheParadoxTower.FirstParadoxAcess) < 1 then
		player:setStorageValue(Storage.Quest.U7_24.TheParadoxTower.FirstParadoxAcess, 1)
	end

	for i = 1, #positions do
		local skull = Tile(positions[i]):getItemById(3114)
		if skull then
			-- (a made item starts no decay by itself: the poison field goes, as every one; lesson L60, finding (108))
			local field = Game.createItem(105, 1, positions[i])
			if field then
				field:decay()
			end
			skull:remove(1)
		end
	end

	player:teleportTo({ x = 32479, y = 31923, z = 7 })
	return true
end

sacrificeSkulls:uid(25012)
sacrificeSkulls:register()
