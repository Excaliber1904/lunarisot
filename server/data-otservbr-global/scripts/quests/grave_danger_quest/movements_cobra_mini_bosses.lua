-- The Cobra Bastion's fire walls in its basement (Grave Danger Quest). LunarisOT (P0-F, quest lane 2, 2026-10-14; truth
-- sheet deploy/quests/truth/grave-danger-quest.md): no map item carried this action id, so the walls did nothing; their
-- squares take it at startup (below). TibiaWiki's spoiler: "Defeating Custodian also allows you to walk through the
-- flames east of his room, but only once. If you go back to his room, you'll have to kill it again": each of his deaths
-- gives a pass (GraveDanger.CustodianPass, creaturescripts_boss_kill.lua) that the flames use up; CustodianKilled stays
-- set for good (Quaid's den and Scarlett's room read it). OTServBR sent a player without the kill back and then through
-- anyway (the second teleport stood outside the check).
local FIRE_AID = 36568
-- the flames east of the custodian's room (crossed from the west), and the burning wall across the corridor's north end
-- (crossed from the north or the south); one burning wall item a square takes the id
local FIRE_WALLS = { 32021, 5061, 5062, 5063, 5064, 5065, 5066, 5067 }
local FLAMES_X, NORTH_WALL_Y = 33386, 32692
local FIRE_SQUARES = {}
for y = 32822, 32828 do
	FIRE_SQUARES[#FIRE_SQUARES + 1] = Position(FLAMES_X, y, 8)
end
for x = 33388, 33393 do
	FIRE_SQUARES[#FIRE_SQUARES + 1] = Position(x, NORTH_WALL_Y, 8)
end

-- a move off the fire: a teleport, or a step when the engine's teleport guard refuses one (more than 30 teleports of a
-- creature in 10 seconds): bouncing on the flames never leaves anyone standing on them
local function leave(player, position, direction)
	if not player:teleportTo(position) then
		player:move(direction)
	end
end

local FireWall = MoveEvent()

function FireWall.onStepIn(creature, item, position, fromPosition)
	local player = creature:getPlayer()
	if not player then
		return true
	end

	local GD = Storage.Quest.U12_20.GraveDanger
	if position.x == FLAMES_X then
		if fromPosition.x > FLAMES_X then -- from the east: back into his room, always
			leave(player, Position(position.x - 2, position.y, position.z), DIRECTION_WEST)
		elseif fromPosition.x < FLAMES_X and player:getStorageValue(GD.CustodianPass) >= 1 then
			player:setStorageValue(GD.FireWall, 1)
			player:setStorageValue(GD.CustodianPass, 0) -- (once a kill)
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "You pass the fire without taking any damage. It's now or never...")
			leave(player, Position(position.x + 2, position.y, position.z), DIRECTION_EAST)
		else -- (without a pass, and whoever is on the flames some other way: into his room)
			leave(player, Position(position.x - 1, position.y, position.z), DIRECTION_WEST)
		end
	else
		if fromPosition.y > NORTH_WALL_Y then -- from the south: through
			leave(player, Position(position.x, position.y - 2, position.z), DIRECTION_NORTH)
		elseif fromPosition.y < NORTH_WALL_Y and player:getStorageValue(GD.FireWall) >= 1 then
			leave(player, Position(position.x, position.y + 2, position.z), DIRECTION_SOUTH)
		else -- (before the custodian's flames, and whoever is on the wall some other way: back north)
			leave(player, Position(position.x, position.y - 1, position.z), DIRECTION_NORTH)
		end
	end
	player:getPosition():sendMagicEffect(CONST_ME_HITBYFIRE)

	return true
end

FireWall:aid(FIRE_AID)
FireWall:register()

local fireWallsStartup = GlobalEvent("GraveDangerFireWallsStartup")

function fireWallsStartup.onStartup()
	local set, missing = 0, {}
	for _, pos in ipairs(FIRE_SQUARES) do
		local tile = Tile(pos)
		local wall = nil
		for _, id in ipairs(FIRE_WALLS) do
			wall = wall or (tile and tile:getItemById(id))
		end
		if wall then
			wall:setActionId(FIRE_AID)
			set = set + 1
		else
			missing[#missing + 1] = pos:toString()
		end
	end
	if #missing > 0 then
		logger.warn("[Grave Danger] the Cobra Bastion's fire walls: no burning wall at {}", table.concat(missing, ", "))
	end
	logger.info("[Grave Danger] the Cobra Bastion's fire walls: {} of {} squares ready", set, #FIRE_SQUARES)
	return true
end

fireWallsStartup:register()
