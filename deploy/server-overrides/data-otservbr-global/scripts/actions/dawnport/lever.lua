local positions = {
	{ x = 32106, y = 31903, z = 7 },
	{ x = 32106, y = 31904, z = 7 },
	{ x = 32105, y = 31903, z = 7 },
	{ x = 32105, y = 31904, z = 7 },
}

-- water (4598) <-> bridge (5769)
local WATER, BRIDGE = 4598, 5769

-- LunarisOT (P0-A2 Dawnport start, 2026-10-05): the bridge is one for everybody, so the levers read its state from the
-- map. They used each player's own storage (Storage.Dawnport.Lever): a second player's pull "built" a bridge that was
-- already there and did nothing, and the bridge's state depended on who pulled last.
local function bridgeBuilt()
	for i = 1, #positions do
		local tile = Tile(positions[i])
		if tile and tile:getItemById(BRIDGE) then
			return true
		end
	end
	return false
end

local lever = Action()

function lever.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item.itemid ~= 9125 then
		return true
	end

	if not bridgeBuilt() then
		for i = 1, #positions do
			local tile = Tile(positions[i])
			local createBridge = tile and tile:getItemById(WATER)
			if createBridge then
				createBridge:transform(BRIDGE)
			end
		end
		player:say("<squeaak>", TALKTYPE_MONSTER_SAY, false, player, { x = 32107, y = 31904, z = 7 })
	else
		for i = 1, #positions do
			local tile = Tile(positions[i])
			if tile then
				-- whoever stands on the bridge is moved to the bank first
				local creature = tile:getTopCreature()
				if creature then
					local to = Position(toPosition.x + 1, toPosition.y, toPosition.z)
					local query = Tile(to):queryAdd(creature, bit.bor(FLAG_IGNOREBLOCKCREATURE, FLAG_PATHFINDING))
					if query ~= RETURNVALUE_NOERROR then
						to = Position(toPosition.x, toPosition.y + 1, toPosition.z)
						query = Tile(to):queryAdd(creature, bit.bor(FLAG_IGNOREBLOCKCREATURE, FLAG_PATHFINDING))
					end
					if query ~= RETURNVALUE_NOERROR then
						to = Position(toPosition.x, toPosition.y - 1, toPosition.z)
						query = Tile(to):queryAdd(creature, bit.bor(FLAG_IGNOREBLOCKCREATURE, FLAG_PATHFINDING))
					end
					if query ~= RETURNVALUE_NOERROR then
						to = Position(toPosition.x - 1, toPosition.y, toPosition.z)
					end
					creature:teleportTo(to, true)
				end
				local removeBridge = tile:getItemById(BRIDGE)
				if removeBridge then
					removeBridge:transform(WATER)
				end
			end
		end
		player:say("<crrk>", TALKTYPE_MONSTER_SAY, false, player, { x = 32107, y = 31904, z = 7 })
	end
	item:transform(21290)
	addEvent(function(pos)
		local tile = Tile(pos)
		if tile then
			local item = tile:getItemById(21290)
			if item then
				item:transform(9125)
			end
		end
	end, 8 * 1000, item:getPosition())
	return true
end

lever:aid(30001)
lever:register()
