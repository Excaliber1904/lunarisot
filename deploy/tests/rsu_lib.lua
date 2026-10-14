-- Upper Roshamuul's test helpers (P0-G2, quest lane 1, 2026-10-08; truth sheet deploy/quests/truth/roshamuul-quest.md):
--   local RSU = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/rsu_lib.lua")
-- RSU.KEYS (every P0-G2 storage), RSU.saveKeys / restoreKeys (a key the bot did not have is removed again, never set:
-- L16's and the reward wall chat's traps), RSU.saveItems / restoreItems (counts of quest items, the bank untouched),
-- RSU.withDice (math.random answers a face for the one call), RSU.catchEvents (the libraries' addEvent timers caught to
-- run them at once), RSU.quietSpot (a protection-zone square with no NPC near, for QW's bring mode), RSU.mission (a Quest
-- Log mission's name and text as the client gets them).
local RSU = {}

RSU.K = Storage.Quest.U10_30.RoshamuulQuest
RSU.KEYS = {}
for _, name in ipairs({ "Questline", "LowerQuestline", "AncientDreams", "AncientDreamsNext", "NebuliserNext", "CupOfTea", "TeaFinds", "WatersOfLife", "WatersLevers", "NotAfraid", "TerrorsleepKills", "NotAfraidNext", "RetchedBeginning", "RetchingHorrorKills", "RetchedNext", "FaceYourFears", "ChokingFearKills", "FearsNext", "MendWhatsBroken", "MendFreed", "MendFreedTotal", "MendTimes", "MendNext", "SoothingBadDreams", "BadDreamsSoothed", "SoothingNext", "SongBlossoms", "PanNext", "ButterflyKilled", "FirstMateBottles", "FirstMate" }) do
	RSU.KEYS[name] = RSU.K[name]
end

-- every key's value (-1 = never set)
function RSU.saveKeys(bot)
	local saved = {}
	for name, key in pairs(RSU.KEYS) do
		saved[name] = bot:getStorageValue(key)
	end
	return saved
end

function RSU.restoreKeys(bot, saved)
	for name, key in pairs(RSU.KEYS) do
		bot:setStorageValue(key, saved[name] == nil and -1 or saved[name])
	end
end

-- the clears every test starts from: no Upper Roshamuul state at all
function RSU.clearKeys(bot)
	for _, key in pairs(RSU.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

RSU.ITEMS = { 20138, 20139, 20047, 20049, 20030, 20129, 20131, 20062, 20094, 20190, 20189, 20210, 20141, 20048, 20050, 20140, 20029 }

function RSU.saveItems(bot, ids)
	local saved = {}
	for _, id in ipairs(ids or RSU.ITEMS) do
		saved[id] = bot:getItemCount(id)
	end
	return saved
end

-- each item back to its count: what the test added is removed, what it took is given back
function RSU.restoreItems(bot, saved)
	local log = {}
	for id, count in pairs(saved) do
		local now = bot:getItemCount(id)
		if now > count then
			bot:removeItem(id, now - count)
			log[#log + 1] = string.format("%d -%d", id, now - count)
		elseif now < count then
			bot:addItem(id, count - now)
			log[#log + 1] = string.format("%d +%d", id, count - now)
		end
	end
	return table.concat(log, ", ")
end

-- runs fn while math.random answers `face` to a call with these arguments (math.random(100) and (1, 100) by default),
-- every other call forwarded unchanged (`...`: an explicit nil breaks math.random(n) in other scripts); always put back
function RSU.withDice(face, fn, args)
	local real = math.random
	math.random = function(...)
		local n, a, b = select("#", ...), ...
		if (args and a == args[1] and b == args[2]) or (not args and ((n == 1 and a == 100) or (n == 2 and a == 1 and b == 100))) then
			return face
		end
		return real(...)
	end
	local ok, err = pcall(fn)
	math.random = real
	if not ok then
		error(err, 0)
	end
end

-- runs fn while addEvent keeps the timers of one library (its file name in the function's source) instead of scheduling
-- them; returns them as { fn, delay, args... } (other scripts' timers go through)
function RSU.catchEvents(sourcePart, fn)
	local real = addEvent
	local caught = {}
	addEvent = function(callback, delay, ...)
		local info = type(callback) == "function" and debug.getinfo(callback, "S")
		if info and info.source and info.source:find(sourcePart, 1, true) then
			caught[#caught + 1] = { callback = callback, delay = delay, args = { ... }, n = select("#", ...) }
			return 0
		end
		return real(callback, delay, ...)
	end
	local ok, err = pcall(fn)
	addEvent = real
	if not ok then
		error(err, 0)
	end
	return caught
end

function RSU.runCaught(event)
	return event.callback(unpack(event.args, 1, event.n))
end

-- a walkable protection-zone square near `center` with no NPC within 8 squares (dj_lib.lua's DJ.quietSpot), never a
-- house's (a house refuses a teleport of a player it has not invited, silently: quest lane 2's lesson L69)
function RSU.quietSpot(center)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:getHouse() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
						local npcNear = false
						for _, c in ipairs(Game.getSpectators(pos, false, false, 9, 9, 9, 9)) do
							if c:isNpc() and c:getPosition():getDistance(pos) <= 8 then
								npcNear = true
							end
						end
						if not npcNear then
							return pos
						end
					end
				end
			end
		end
	end
	return nil
end

-- the mission (its name in the quest's catalog module, or its index there) as the client gets it: name, text (nil, nil
-- when not shown). By name, so a mission added before it in the catalog does not move a test's check.
function RSU.mission(bot, questName, mission)
	local questId = Game.getQuestIdByName(questName)
	local quest = questId and Game.getQuest(questId)
	if not quest or not bot:questIsStarted(questId) then
		return nil, nil
	end
	local index = mission
	if type(mission) == "string" then
		index = nil
		for i = 1, #quest.missions do
			if quest.missions[i].name == mission then
				index = i
			end
		end
	end
	if not index or not bot:missionIsStarted(questId, index) then
		return nil, nil
	end
	return bot:getMissionName(questId, index), bot:getMissionDescription(questId, index)
end

return RSU
