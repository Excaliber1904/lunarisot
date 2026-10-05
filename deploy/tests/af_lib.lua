-- An Ancient Feud tests (af1-af8, deploy/LION-SANCTUM-DESIGN.md): shared helpers, loaded with
--   local AFT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/af_lib.lua")
-- The test bot never stays in a hunting area: places are visited within one server tick (teleport, act, check,
-- teleport back) and the NPCs that stand among monsters are moved for the talk next to the bot and back.
local AF = AncientFeud
local AFT = {}

-- GrimvaleQuest.Started: AF.setStage sets it since The Curse Spreads (the Quest Log shows the Grimvale Quest by it)
AFT.KEYS = { AF.STORAGE.Questline, AF.STORAGE.PoolOfBlood, AF.STORAGE.Stonepile, AF.STORAGE.Pagoda, AF.STORAGE.Skull, AF.STORAGE.RhargusDemand, AF.STORAGE.Kills, AF.STORAGE.BossDoor, AF.STORAGE.Stump, AF.DOOR, AF.SHORTCUT, Storage.Quest.U10_80.GrimvaleQuest.Started }

-- every item a test may give the bot (quest items, food, tools)
AFT.ITEMS = { 33917, 33931, 33939, 33940, 33941, 33942, 33946, 33916, 33930, 31489, 4839, 33947, 12310, 9691, 34017, 34016, 33948, 34078, 21389, 34077, 34080, 34217, 34218, 34100, 34101, 34102, 34103, 3469, 3471, 3462, 5908, 9594, 3291 }

--- Quest storages back to "never started".
function AFT.reset(bot)
	for _, key in ipairs(AFT.KEYS) do
		bot:setStorageValue(key, -1)
	end
end

--- How many of each test item the bot holds (so the test can give back exactly what it took and take what it gave).
--- `items`: the ids to watch (default AFT.ITEMS, An Ancient Feud's); the snapshot remembers them for restoreItems.
function AFT.snapshot(bot, items)
	local snap = { _ids = items or AFT.ITEMS }
	for _, id in ipairs(snap._ids) do
		snap[id] = bot:getItemCount(id)
	end
	return snap
end

--- Removes what the test added and gives back what it took (items the bot held before keep their count).
function AFT.restoreItems(bot, snap)
	local fixed = {}
	for _, id in ipairs(snap._ids or AFT.ITEMS) do
		local now, before = bot:getItemCount(id), snap[id] or 0
		if now > before then
			bot:removeItem(id, now - before)
			fixed[#fixed + 1] = string.format("-%d %d", now - before, id)
		elseif now < before then
			bot:addItem(id, before - now)
			fixed[#fixed + 1] = string.format("+%d %d", before - now, id)
		end
	end
	return table.concat(fixed, ", ")
end

--- Teleports the bot to `pos`, runs fn(bot) and brings it back to `home` in the same server tick (monsters around
--- quest places get no turn). Returns fn's results.
function AFT.visit(bot, pos, home, fn)
	bot:addHealth(bot:getMaxHealth())
	bot:teleportTo(pos)
	local ok, a, b, c = pcall(fn, bot)
	bot:teleportTo(home)
	bot:addHealth(bot:getMaxHealth())
	if not ok then
		error(a)
	end
	return a, b, c
end

--- Records the text messages the server sends the bot (Player.sendTextMessage) until stop() is called.
function AFT.captureMessages(bot)
	local botId = bot:getId()
	local messages = {}
	local real = Player.sendTextMessage
	Player.sendTextMessage = function(self, messageType, text, ...)
		if self:getId() == botId then
			messages[#messages + 1] = tostring(text)
		end
		return real(self, messageType, text, ...)
	end
	return {
		messages = messages,
		clear = function()
			for i = #messages, 1, -1 do
				messages[i] = nil
			end
		end,
		stop = function()
			Player.sendTextMessage = real
		end,
	}
end

--- Records what the bot says itself (player:say: the net's "You have caught a cave rat.").
function AFT.captureSay(bot)
	local botId = bot:getId()
	local said = {}
	local own = rawget(Player, "say")
	local real = Player.say
	Player.say = function(self, text, ...)
		if self:getId() == botId then
			said[#said + 1] = tostring(text)
		end
		return real(self, text, ...)
	end
	return {
		said = said,
		clear = function()
			for i = #said, 1, -1 do
				said[i] = nil
			end
		end,
		stop = function()
			rawset(Player, "say", own)
		end,
	}
end

local function free(pos)
	local tile = Tile(pos)
	return tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() and not tile:hasFlag(TILESTATE_TELEPORT)
end

--- `count` free squares in a row (west to east) near `center`, at least two squares from it.
function AFT.freeRow(center, count)
	for dy = -4, 4 do
		for dx = -6, 6 - count do
			if math.abs(dy) >= 2 or math.abs(dx) >= 2 then
				local ok = true
				for i = 0, count - 1 do
					ok = ok and free(Position(center.x + dx + i, center.y + dy, center.z))
				end
				if ok then
					local row = {}
					for i = 0, count - 1 do
						row[#row + 1] = Position(center.x + dx + i, center.y + dy, center.z)
					end
					return row
				end
			end
		end
	end
	return nil
end

--- The NPCs called `name` standing within `range` squares of `pos` (e.g. both talking skulls).
function AFT.npcsNear(pos, name, range)
	local found = {}
	for _, creature in ipairs(Game.getSpectators(pos, false, false, range, range, range, range)) do
		if creature:isNpc() and creature:getName() == name then
			found[#found + 1] = creature
		end
	end
	return found
end

--- Moves NPCs to the given squares; returns a function that puts them back where they were.
function AFT.moveNpcs(npcs, squares)
	local back = {}
	for i, npc in ipairs(npcs) do
		back[#back + 1] = { id = npc:getId(), pos = npc:getPosition() }
		npc:teleportTo(squares[i])
	end
	return function()
		for _, b in ipairs(back) do
			local npc = Npc(b.id)
			if npc then
				npc:teleportTo(b.pos)
			end
		end
	end
end

--- The quest's action handlers as the server registered them (t.capture loads the script without registering):
--- byId[itemId] and byPos["x,y,z"] give the handler table (its onUse/onStepIn).
function AFT.handlers(t, path)
	local byId, byPos = {}, {}
	for _, object in ipairs(t.capture(path)) do
		for _, call in ipairs(object.calls) do
			if call[1] == "id" or call[1] == "aid" then
				for i = 2, #call do
					byId[call[i]] = object
				end
			elseif call[1] == "position" then
				local p = call[2]
				byPos[string.format("%d,%d,%d", p.x, p.y, p.z)] = object
			end
		end
	end
	return byId, byPos
end

AFT.ITEMS_SCRIPT = "data-otservbr-global/scripts/quests/grimvale/ancient_feud_items.lua"

--- The quest tracker keeps a mission once a quest storage started it, also after the storage is reset (GOD auto-tracks
--- new quests): removes the quest (the Grimvale Quest unless named) from the player's tracked missions and known quests
--- (data/libs/functions/quests.lua, kv scope "quest-tracker"). Returns how many entries it removed.
function AFT.forgetTracker(player, questName)
	local questId = Game.getQuestIdByName(questName or "Grimvale Quest")
	if not questId then
		return 0
	end
	local removed = 0
	local tracked = PlayerTrackedMissionsData and PlayerTrackedMissionsData[player:getId()] or {}
	local keep = {}
	for _, mission in ipairs(tracked) do
		if tonumber(mission.questId) == questId then
			removed = removed + 1
		else
			keep[#keep + 1] = mission
		end
	end
	if PlayerTrackedMissionsData then
		PlayerTrackedMissionsData[player:getId()] = keep
	end
	player:saveTrackedMissions()
	local kv = player:kv():scoped("quest-tracker")
	local known, list = kv:get("known-quests"), {}
	if type(known) == "table" then
		for _, key in ipairs(known) do
			if tostring(key):match("^(%d+):") == tostring(questId) then
				removed = removed + 1
			else
				list[#list + 1] = tostring(key)
			end
		end
		kv:set("known-quests", list)
	end
	return removed
end

return AFT
