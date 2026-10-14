-- LunarisOT (P0-H1, quest lane 1, 2026-10-14): each platform's target chain carries a token (`chains[x]`): a step off
-- ends it, a step back on starts a new one and the old one stops (a step off and back on within 4 s used to run two
-- chains, targets twice as often, one more per re-step); the global `thingpos` is local; the step-out checks a player.
-- The chain used the platform's x as a global storage key; a Lua table is enough (nothing else reads it).
local chains = {}

local function clearTarget(position)
	local tile = Tile(position)
	if tile then
		local thing = tile:getTopVisibleThing()
		if thing and table.contains({ 15710, 15711 }, thing.itemid) then
			thing:remove()
		end
	end
end

local function doCreateDummy(cid, position, platformX, token)
	clearTarget(position)
	if chains[platformX] ~= token or not Player(cid) then
		return true
	end

	position:sendMagicEffect(CONST_ME_POFF)
	Game.createItem(math.random(15710, 15711), 1, position)
	addEvent(doCreateDummy, 4 * 1000, cid, position, platformX, token)
end

local shootingPos = {
	{ x = 32751, y = 31789, z = 10 },
	{ x = 32753, y = 31789, z = 10 },
	{ x = 32755, y = 31789, z = 10 },
}

local taskShooting = MoveEvent()
function taskShooting.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	if player:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.QuestLine) ~= 13 then
		player:teleportTo(fromPosition)
		return true
	end

	local targetPosition = Position(position.x, position.y - 5, position.z)
	clearTarget(targetPosition)
	local token = (chains[position.x] or 0) + 1
	chains[position.x] = token
	position:sendMagicEffect(CONST_ME_POFF)
	doCreateDummy(player:getId(), targetPosition, position.x, token)
	return true
end

for a = 1, #shootingPos do
	taskShooting:position(shootingPos[a])
end
taskShooting:register()

taskShooting = MoveEvent()
function taskShooting.onStepOut(creature, item, position, fromPosition)
	if not creature:isPlayer() then
		return true
	end

	-- the chain stops: a later step on starts a new token (kept as a number so a step back never reuses an old one)
	chains[fromPosition.x] = (chains[fromPosition.x] or 0) + 1
	clearTarget(Position(position.x, position.y - 5, position.z))
	return true
end

for b = 1, #shootingPos do
	taskShooting:position(shootingPos[b])
end
taskShooting:register()
