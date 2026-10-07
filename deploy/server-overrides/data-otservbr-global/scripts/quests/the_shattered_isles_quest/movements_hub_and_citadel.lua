-- LunarisOT (P0-D): The Shattered Isles' Teleportation Hub and the barrier of Ferumbras' Citadel (rules and sources in
-- lib/quests/the_shattered_isles.lua; truth sheet deploy/quests/truth/the-shattered-isles.md).
local SI = ShatteredIsles

local function hubEntry(list, position)
	local key = SI.hubKey(position)
	for _, entry in ipairs(list) do
		if SI.hubKey(entry.from) == key then
			return entry
		end
	end
	return nil
end

-- At start-up the hub's map teleporters keep their destinations here and lose them on the map (a teleporter moves a
-- creature before the scripts of its square run); a square that is not as expected is logged and left as it is.
local hubSetup = GlobalEvent("ShatteredIslesHubSetup")

function hubSetup.onStartup()
	for _, list in ipairs({ SI.HUB.on, SI.HUB.back }) do
		for _, entry in ipairs(list) do
			local tile = Tile(entry.from)
			local item = tile and tile:getItemByType(ITEM_TYPE_TELEPORT)
			local teleport = item and Teleport(item:getUniqueId())
			if not teleport then
				logger.warn("[LunarisOT] The Shattered Isles: no hub teleporter at {}, left as it is", entry.from:toString())
			else
				local destination = teleport:getDestination()
				if destination.x ~= 0 then
					SI.hubTo[SI.hubKey(entry.from)] = destination
					teleport:setDestination(Position(0, 0, 0))
				end
			end
		end
	end
	return true
end

hubSetup:register()

local hub = MoveEvent()

function hub.onStepIn(creature, item, position, fromPosition)
	local to = SI.hubTo[SI.hubKey(position)]
	if not to then
		return true
	end
	local player = creature:getPlayer()
	if not player then
		-- other creatures go through as the map's teleporter took them
		creature:teleportTo(to)
		return true
	end
	local back = hubEntry(SI.HUB.back, position)
	if back then
		-- the way back from an island reached the long way: from now on the hub leads there too
		player:setStorageValue(SI.ST[back.key], 1)
	else
		local on = hubEntry(SI.HUB.on, position)
		if on and player:getStorageValue(SI.ST[on.key]) ~= 1 then
			player:teleportTo(fromPosition, true)
			position:sendMagicEffect(CONST_ME_POFF)
			return true
		end
	end
	position:sendMagicEffect(CONST_ME_TELEPORT)
	player:teleportTo(to)
	to:sendMagicEffect(CONST_ME_TELEPORT)
	return true
end

hub:type("stepin")
for _, list in ipairs({ SI.HUB.on, SI.HUB.back }) do
	for _, entry in ipairs(list) do
		hub:position(entry.from)
	end
end
hub:register()

-- Ferumbras' Citadel: the electric barrier (two rows across the entrance). An attuned player may step onto the outer
-- (southern) row; the step on into the inner row uses the attuning up (so a push onto the outer row and back costs
-- nothing). Anyone else is pushed back, and the first touch is what Zoltan asks about. From the north (inside) the
-- barrier lets no one out; sideways steps within a row, and back from the inner row to the outer, pass.
local barrier = MoveEvent()

local function pushBack(player, position, fromPosition)
	player:teleportTo(fromPosition, true)
	position:sendMagicEffect(CONST_ME_ENERGYHIT)
	return true
end

function barrier.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end
	local c = SI.CITADEL
	local state = player:getStorageValue(SI.ST.FerumbrasCitadel)
	local fromBarrier = SI.isCitadelBarrier(fromPosition)
	if fromBarrier and (fromPosition.y == position.y or position.y == c.yOuter) then
		return true -- sideways, or back from the inner row to the outer
	end
	if position.y == c.yOuter then
		-- from the south
		if state == SI.CITADEL_ATTUNED then
			return true
		end
		if state < SI.CITADEL_SEEN then
			player:setStorageValue(SI.ST.FerumbrasCitadel, SI.CITADEL_SEEN)
		end
		return pushBack(player, position, fromPosition)
	end
	-- the inner row: from the outer row with the attuning (used up now); from anywhere else (inside) never
	if fromBarrier and state == SI.CITADEL_ATTUNED then
		player:setStorageValue(SI.ST.FerumbrasCitadel, SI.CITADEL_SEEN)
		position:sendMagicEffect(CONST_ME_ENERGYAREA)
		return true
	end
	return pushBack(player, position, fromPosition)
end

barrier:type("stepin")
for x = SI.CITADEL.xFrom, SI.CITADEL.xTo do
	barrier:position(Position(x, SI.CITADEL.yInner, SI.CITADEL.z))
	barrier:position(Position(x, SI.CITADEL.yOuter, SI.CITADEL.z))
end
barrier:register()

-- an item thrown onto a hub teleporter goes where the map's teleporter sent it (its destination is cleared above, so it
-- would stay and could block the square)
local hubItems = MoveEvent()

function hubItems.onAddItem(moveitem, position)
	local to = SI.hubTo[SI.hubKey(position)]
	if to and moveitem and moveitem:isItem() then
		moveitem:moveTo(to)
	end
	return true
end

hubItems:type("additem")
for _, list in ipairs({ SI.HUB.on, SI.HUB.back }) do
	for _, entry in ipairs(list) do
		hubItems:position(entry.from)
	end
end
hubItems:register()
