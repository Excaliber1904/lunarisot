-- One callback for both maps, registered once. (Registering a new one on every map switch piled them up:
-- the v3.6.1 EventCallback cannot unregister, so every loadMap ran all of them.)
local updatePlayers = EventCallback("UpdatePlayersEbbFlowMap")
function updatePlayers.mapOnLoad(mapPath)
	if mapPath == SoulWarQuest.ebbAndFlow.mapsPath.empty or mapPath == SoulWarQuest.ebbAndFlow.mapsPath.inundate then
		SoulWarQuest.ebbAndFlow.updateZonePlayers()
	end
end
updatePlayers:register()

local function updateWaterPoolsSize()
	for _, pos in ipairs(SoulWarQuest.ebbAndFlow.poolPositions) do
		local tile = Tile(pos)
		if tile then
			local item = tile:getItemById(SoulWarQuest.ebbAndFlow.smallPoolId)
			if item then
				item:transform(SoulWarQuest.ebbAndFlow.MediumPoolId)
				local eventId = addEvent(function()
					local tile = Tile(pos)
					if tile then
						local item = tile:getItemById(SoulWarQuest.ebbAndFlow.MediumPoolId)
						if item then
							item:transform(SoulWarQuest.ebbAndFlow.smallPoolId)
						end
					end
				end, 40000) -- 40 seconds

				-- Store the event ID for new cleanup
				if not SoulWarQuest.ebbAndFlow.pendingEvents then
					SoulWarQuest.ebbAndFlow.pendingEvents = {}
				end
				table.insert(SoulWarQuest.ebbAndFlow.pendingEvents, eventId)
			end
		end
	end
end

-- Helper function to clear all pending events
local function clearPendingEvents()
	if SoulWarQuest.ebbAndFlow.pendingEvents then
		for _, eventId in ipairs(SoulWarQuest.ebbAndFlow.pendingEvents) do
			stopEvent(eventId)
		end
		SoulWarQuest.ebbAndFlow.pendingEvents = {}
	end
end

local function loadMapEmpty()
	-- Clean up previous events before loading a new map
	clearPendingEvents()

	local playersInZone = SoulWarQuest.ebbAndFlow.getZone():countPlayers()
	local monstersInZone = SoulWarQuest.ebbAndFlow.getZone():countMonsters()
	if playersInZone > 0 or monstersInZone > 0 then
		local creatures = SoulWarQuest.ebbAndFlow.getZone():getCreatures()
		for _, creature in ipairs(creatures) do
			local creatureMaster = creature:getMaster()
			local player = creature:getPlayer()
			if creature:isPlayer() or (creature:isMonster() and creatureMaster and creatureMaster:getPlayer()) then
				if creature:getPosition().z == 8 then
					if creature:isInBoatSpot() then
						local teleportPosition = creature:getPosition()
						teleportPosition.z = 9
						creature:teleportTo(teleportPosition)
						logger.trace("Teleporting player to down.")
					end
					if player then
						player:sendCreatureAppear()
					end
				end
			end
		end
	end

	Game.loadMap(SoulWarQuest.ebbAndFlow.mapsPath.empty)
	SoulWarQuest.ebbAndFlow.setLoadedEmptyMap(true)
	SoulWarQuest.ebbAndFlow.setActive(false)

	local eventId = addEvent(function()
		updateWaterPoolsSize()
	end, 80000) -- 80 seconds

	if not SoulWarQuest.ebbAndFlow.pendingEvents then
		SoulWarQuest.ebbAndFlow.pendingEvents = {}
	end
	table.insert(SoulWarQuest.ebbAndFlow.pendingEvents, eventId)
end

local function getDistance(pos1, pos2)
	return math.sqrt((pos1.x - pos2.x) ^ 2 + (pos1.y - pos2.y) ^ 2 + (pos1.z - pos2.z) ^ 2)
end

local function findNearestRoomPosition(playerPosition)
	local nearestPosition = nil
	local smallestDistance = nil
	for _, room in ipairs(SoulWarQuest.ebbAndFlow.centerRoomPositions) do
		local distance = getDistance(playerPosition, room.conor)
		if not smallestDistance or distance < smallestDistance then
			smallestDistance = distance
			nearestPosition = room.teleportPosition
		end
	end
	return nearestPosition
end

local function loadMapInundate()
	clearPendingEvents()

	local playersInZone = SoulWarQuest.ebbAndFlow.getZone():countPlayers()
	local monstersInZone = SoulWarQuest.ebbAndFlow.getZone():countMonsters()
	if playersInZone > 0 or monstersInZone > 0 then
		local creatures = SoulWarQuest.ebbAndFlow.getZone():getCreatures()
		for _, creature in ipairs(creatures) do
			local creatureMaster = creature:getMaster()
			local player = creature:getPlayer()
			if creature:isPlayer() or (creature:isMonster() and creatureMaster and creatureMaster:getPlayer()) then
				local creaturePosition = creature:getPosition()
				if creaturePosition.z == 9 then
					if creature:isInBoatSpot() then
						local nearestCenterPosition = findNearestRoomPosition(creaturePosition)
						creature:teleportTo(nearestCenterPosition)
						logger.trace("Teleporting player to the near center position room and updating tile.")
					else
						creature:teleportTo(SoulWarQuest.ebbAndFlow.waitPosition)
						logger.trace("Teleporting player to wait position and updating tile.")
					end
					creaturePosition:sendMagicEffect(CONST_ME_TELEPORT)
				end
				if player then
					player:sendCreatureAppear()
				end
			end
		end
	end

	Game.loadMap(SoulWarQuest.ebbAndFlow.mapsPath.inundate)
	SoulWarQuest.ebbAndFlow.setLoadedEmptyMap(false)
	SoulWarQuest.ebbAndFlow.setActive(true)
end

local loadEmptyMap = GlobalEvent("SoulWarQuest.ebbAndFlow")

function loadEmptyMap.onStartup()
	SoulWarQuest.ebbAndFlow.pendingEvents = {}

	Game.loadMap(SoulWarQuest.ebbAndFlow.mapsPath.ebbFlow)
	loadMapEmpty()
	SoulWarQuest.ebbAndFlow.updateZonePlayers()
end

loadEmptyMap:register()

local eddAndFlowInundate = GlobalEvent("eddAndFlowInundate")

function eddAndFlowInundate.onThink(interval, lastExecution)
	if SoulWarQuest.ebbAndFlow.isLoadedEmptyMap() then
		logger.trace("Map change to empty in {} minutes.", SoulWarQuest.ebbAndFlow.intervalChangeMap)
		loadMapInundate()
	elseif SoulWarQuest.ebbAndFlow.isActive() then
		logger.trace("Map change to inundate in {} minutes.", SoulWarQuest.ebbAndFlow.intervalChangeMap)
		loadMapEmpty()
	end

	return true
end

eddAndFlowInundate:interval(SoulWarQuest.ebbAndFlow.intervalChangeMap * 60 * 1000)
eddAndFlowInundate:register()

-- LunarisOT (the second quality backlog chat, 2026-10-15; finding (8) of "Findings (the quality backlog chat,
-- 2026-10-15)"): the pools' pending changes are dropped when the server shuts down, not at every save: upstream's onSave
-- ran at the hourly saves too (and at a start that saves, house rent's), and cancelled the pools' way back mid-cycle, so
-- they stayed as they were until the next map change. The event keeps its name.
local cleanupOnSave = GlobalEvent("EbbFlowCleanupOnSave")

function cleanupOnSave.onShutdown()
	clearPendingEvents()
	return true
end

cleanupOnSave:register()
