-- The tombs' invisible mazes (aid 12101 on the floor squares that are not part of the way: Omruc's maze north of his
-- room and the one on Ashmunrah's floor): they act as invisible walls. TibiaOT (P0-E2, 2026-10-05): OTServBR moved the
-- player back with a teleport effect, which drew the walls for everyone, and let anything be thrown onto them; a wall
-- now just refuses the step ("Sorry, not possible.") and any item, so the way is found as TibiaWiki describes (walk or
-- lay coins along it).
local MAZE_AID = 12101

local peninsulaTombMaze = MoveEvent()

function peninsulaTombMaze.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	player:teleportTo(fromPosition, true)
	player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
	return true
end

peninsulaTombMaze:type("stepin")
peninsulaTombMaze:aid(MAZE_AID)
peninsulaTombMaze:register()

local mazeItems = EventCallback("TibiaOTTombMazeItems")

function mazeItems.playerOnMoveItem(player, item, count, fromPosition, toPosition, fromCylinder, toCylinder)
	if toPosition.x == CONTAINER_POSITION then
		return true
	end
	local tile = Tile(toPosition)
	local ground = tile and tile:getGround()
	if ground and ground:getActionId() == MAZE_AID then
		player:sendCancelMessage(RETURNVALUE_NOTPOSSIBLE)
		return false
	end
	return true
end

mazeItems:register()
