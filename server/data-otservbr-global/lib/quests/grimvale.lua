-- TibiaOT: the Grimvale moon calendar (real Tibia, TibiaWiki "Grimvale Mini World Change"): the full moon lasts from
-- the server save of the 12th to the server save of the 15th of every month, and reaches its apex on the 13th, when
-- Feroxa comes. Canary had it on the 13th only. Days count from server save to server save, so a restart on the
-- 15th before the save is still full moon. The event calendar (data/json/eventscheduler/events.json) shows it.
GrimvaleMoon = {
	firstDay = 12,
	lastDay = 14,
	apexDay = 13,
	-- surface creatures of the village area (TibiaWiki: bandits and badgers, were-creatures at full moon)
	surfaceNormal = { "bandit", "badger", "blue butterfly", "yellow butterfly" },
	surfaceFullMoon = { "werebadger", "wereboar", "werebear" },
}

-- day of the month of the server-save day that contains `time` (default now)
function GrimvaleMoon.day(time)
	time = time or os.time()
	local hour, minute = configManager.getString(configKeys.GLOBAL_SERVER_SAVE_TIME):match("^(%d+):(%d+)")
	local saveMinutes = (tonumber(hour) or 6) * 60 + (tonumber(minute) or 0)
	local now = os.date("*t", time)
	if now.hour * 60 + now.min < saveMinutes then
		-- LunarisOT (the Lua fixes chat, 2026-10-16; finding (205)): the day before by the calendar, taken at its noon.
		-- time - 24 h missed it on the night after a 23-hour day (00:00-01:00 EDT on 15 March 2027 gave the 13th).
		now = os.date("*t", os.time({ year = now.year, month = now.month, day = now.day - 1, hour = 12 }))
	end
	return now.day
end

function GrimvaleMoon.isFull(time)
	local day = GrimvaleMoon.day(time)
	return day >= GrimvaleMoon.firstDay and day <= GrimvaleMoon.lastDay
end

function GrimvaleMoon.isApex(time)
	return GrimvaleMoon.day(time) == GrimvaleMoon.apexDay
end

local oldpos = {}

local config = {
	position = { fromPosition = Position(33415, 31522, 11), toPosition = Position(33445, 31554, 11) },
}

local function teleportPlayer(playerId, pos)
	local player = Player(playerId)
	if player and player:getName() ~= nil then
		player:teleportTo(pos)
	end
end

local function loadMap()
	Game.loadMap(DATA_DIRECTORY .. "/world/world_changes/full_moon/final.otbm")
end

local function final()
	local specs, spec = Game.getSpectators(Position(33430, 31537, 11), false, false, 18, 18, 18, 18)
	for i = 1, #specs do
		spec = specs[i]
		if spec:isPlayer() then
			spec:teleportTo(Position(33419, 31539, 10))
		end
	end
	local teleport = Tile(Position(33430, 31537, 11)):getItemById(1949)
	if teleport and teleport:isTeleport() then
		teleport:transform(22761)
		teleport:setDestination(Position(33419, 31539, 10))
		teleport:setActionId(12450)
	end
	if spec then
		spec:say("You are the contenders. This is your only chance to break the Curse of The Full Moon. Make it count!", TALKTYPE_MONSTER_SAY, false, nil, Position(33419, 31539, 10))
	end
	-- one Feroxa per full moon (a "removeFeroxa" timer used to add another one every 5 minutes until the restart)
	Game.createMonster("Feroxa", Position(33380, 31537, 11), true, true)
end

function removeItems()
	for x = config.position.fromPosition.x, config.position.toPosition.x do
		for y = config.position.fromPosition.y, config.position.toPosition.y do
			for z = config.position.fromPosition.z, config.position.toPosition.z do
				local tile = Tile(Position(x, y, z))
				if not tile then
					break
				end
				local items = tile:getItems()
				if items then
					for i = 1, #items do
						items[i]:remove()
					end
				end
				local ground = tile:getGround()
				if ground then
					ground:remove()
				end
			end
		end
	end
end

function grimvaleSpectators()
	local specs, spec = Game.getSpectators(Position(33430, 31537, 11), false, false, 18, 18, 18, 18)
	for i = 1, #specs do
		spec = specs[i]
		if spec and spec:isPlayer() then
			oldpos = spec:getPosition()
		end
		addEvent(teleportPlayer, 1, 60 * 1000, spec:getId(), oldpos)
	end
	if Game.getStorageValue(GlobalStorage.Feroxa.Active) == 2 then
		addEvent(removeItems, 15 * 60 * 1000)
		addEvent(loadMap, 15 * 60 * 1000)
		addEvent(Game.broadcastMessage, 15 * 60 * 1000, "The full moon is completely exposed: Feroxa awaits!", MESSAGE_EVENT_ADVANCE)
		addEvent(final, 30 * 60 * 1000)
		Game.setStorageValue(GlobalStorage.Feroxa.Active, 3)
		return true
	end
	Game.setStorageValue(GlobalStorage.Feroxa.Active, 2)
	addEvent(grimvaleSpectators, 15 * 60 * 1000)
	addEvent(Game.broadcastMessage, 15 * 60 * 1000, "Half of the current full moon is visible now, there are still a lot of clouds in front of it.", MESSAGE_EVENT_ADVANCE)
end
