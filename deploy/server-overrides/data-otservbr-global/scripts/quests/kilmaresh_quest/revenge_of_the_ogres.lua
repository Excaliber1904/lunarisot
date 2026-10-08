-- LunarisOT (P0-F, 2026-10-08): The Revenge of the Ogres, the crypt's tests 4-6, its doors and the map at startup
-- (lib/quests/kilmaresh.lua, Kilmaresh.Ogres; truth sheet deploy/quests/truth/kilmaresh-quest.md). Tests 1-3 and the
-- Scorpion Grave are in movements_tpvoc/firetp/steptile.lua and actions_tumulo/tumuloerro.lua, the key in
-- actions_cagekey.lua.
local O = Kilmaresh.Ogres

-- ---------------------------------------------------------------- the map at startup
local setup = GlobalEvent("KilmareshOgresSetup")

function setup.onStartup()
	local done, problems = O.setup()
	for _, problem in ipairs(problems) do
		logger.error("[LunarisOT] The Revenge of the Ogres: {}", problem)
	end
	logger.info("[LunarisOT] The Revenge of the Ogres: {} map change(s) (the basins, the Scorpion Grave, the board's teleport, the key's box), {} problem(s)", done, #problems)
	return true
end

setup:register()

-- ---------------------------------------------------------------- the tests that keep changing
local basins = GlobalEvent("KilmareshOgresBasins")

function basins.onThink(interval)
	O.flickerBasins()
	return true
end

basins:interval(O.BASIN_SECONDS * 1000)
basins:register()

local indicators = GlobalEvent("KilmareshOgresPath")

function indicators.onThink(interval)
	O.rollIndicators()
	return true
end

indicators:interval(O.INDICATOR_SECONDS * 1000)
indicators:register()

local board = GlobalEvent("KilmareshOgresBoard")

function board.onThink(interval)
	O.rollBoard()
	return true
end

board:interval(O.BOARD_SECONDS * 1000)
board:register()

-- ---------------------------------------------------------------- the fourth test: the path's sixteen tiles
local path = MoveEvent()

function path.onStepIn(creature, item, position, fromPosition)
	return O.onPathStep(creature, position)
end

for _, y in ipairs(O.PATH_ROWS) do
	for _, x in ipairs(O.PATH_X) do
		path:position(Position(x, y, 9))
	end
end

path:type("stepin")
path:register()

-- ---------------------------------------------------------------- the fifth test: the board's four teleports
local boardTeleports = MoveEvent()

function boardTeleports.onStepIn(creature, item, position, fromPosition)
	return O.onBoardTeleport(creature, item)
end

for actionId in pairs(O.BOARD_TELEPORTS) do
	boardTeleports:aid(actionId)
end

boardTeleports:type("stepin")
boardTeleports:register()

-- ---------------------------------------------------------------- the sixth test: the sparkles and the lever
local sparkles = MoveEvent()

function sparkles.onStepIn(creature, item, position, fromPosition)
	return O.onSparkle(creature, position, fromPosition)
end

for _, pos in ipairs(O.SPARKLES) do
	sparkles:position(pos)
end

sparkles:type("stepin")
sparkles:register()

local lever = Action()

function lever.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	if item:getId() ~= 9110 and item:getId() ~= 9111 then
		return false
	end
	O.resetLabyrinth(player)
	item:transform(item:getId() == 9110 and 9111 or 9110)
	return true
end

lever:position(O.LABYRINTH_LEVER)
lever:register()

-- ---------------------------------------------------------------- the doors that open from one side
-- quest doors (their action ids are their storage keys, quest_door.lua and closing_door.lua let a player with the
-- storage through): the inside opens them and gives the storage
local openDoorIds = {}
for _, door in ipairs(QuestDoorTable) do
	openDoorIds[door.closedDoor] = door.openDoor
end

local oneSidedDoors = Action()

function oneSidedDoors.onUse(player, item, fromPosition, target, toPosition, isHotkey)
	local door = O.ONE_SIDED_DOORS[item:getActionId()]
	local openId = openDoorIds[item:getId()]
	if not door or not openId then
		-- an open door: as quest_door.lua does with it
		Creature.checkCreatureInsideDoor(player, toPosition)
		return true
	end
	if player:getStorageValue(item:getActionId()) < 1 then
		if not door.inside(player:getPosition()) then
			player:sendTextMessage(MESSAGE_EVENT_ADVANCE, "The door seems to be sealed against unwanted intruders.")
			return true
		end
		player:setStorageValue(item:getActionId(), 1)
	end
	local closedId, doorPosition = item:getId(), item:getPosition()
	item:transform(openId)
	doorPosition:sendSingleSoundEffect(SOUND_EFFECT_TYPE_ACTION_OPEN_DOOR)
	-- the engine can refuse the teleport (its rate limit): then the door closes again, as only a player stepping off an
	-- open quest door closes it (closing_door.lua)
	if not player:teleportTo(toPosition, true) then
		local opened = Tile(doorPosition) and Tile(doorPosition):getItemById(openId)
		if opened then
			opened:transform(closedId)
		end
	end
	return true
end

for actionId in pairs(O.ONE_SIDED_DOORS) do
	oneSidedDoors:aid(actionId)
end

oneSidedDoors:register()
