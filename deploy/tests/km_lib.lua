-- Kilmaresh Quest test helpers (P0-F, quest lane 2, 2026-10-08; truth sheet deploy/quests/truth/kilmaresh-quest.md).
--   local KM = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/km_lib.lua")
-- KM.quietSpot(center): a free protection-zone square away from NPCs (for qw_lib's bring mode).
-- KM.freeNear(center, radius): the nearest free square a player can stand on.
-- KM.stepOnto(bot, target): onto `target` by one step from a free square beside it, as a player walks (a teleport straight
--   onto a square whose step-in teleports again is refused as recursive). Returns true when the step was taken.
-- KM.listen(bot) / KM.stopListening(): the bot's server messages (sendTextMessage) in a list, put back on every path.
-- KM.saveStorages(bot, keys) / KM.restoreStorages(bot, saved): storages by key, -1 included.
-- KM.captured(objects, kind, method, value): among a script's captured objects (t.capture), the one of `kind` that
--   called method(value) at load (any value when nil).
-- KM.questLog(bot, catalog, name): one Quest Log mission by its name (the catalog's order may change).
-- KM.onUse(t, handler, player, item[, target[, toPosition]]): an Action's onUse with the arguments the engine gives it
--   (a plain use: no target; "use with": only for items the client can use with something; lesson L66).
local KM = {}
KM.LISTEN_FALLBACK = 30 * 60 * 1000 -- (ms) KM.listen's last resort; a test's finish stops listening long before

function KM.quietSpot(center)
	for radius = 0, 12 do
		for dx = -radius, radius do
			for dy = -radius, radius do
				if math.max(math.abs(dx), math.abs(dy)) == radius then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and tile:hasFlag(TILESTATE_PROTECTIONZONE) and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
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

-- KM.freeNear(center, radius): the nearest free square a player can stand on (no wall, stairs, teleport or creature)
function KM.freeNear(center, radius)
	for r = 0, radius do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(math.abs(dx), math.abs(dy)) == r then
					local pos = Position(center.x + dx, center.y + dy, center.z)
					local tile = Tile(pos)
					if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
						return pos
					end
				end
			end
		end
	end
	return nil
end

local STEPS = {
	{ 0, 1, DIRECTION_NORTH },
	{ 0, -1, DIRECTION_SOUTH },
	{ 1, 0, DIRECTION_WEST },
	{ -1, 0, DIRECTION_EAST },
}

function KM.stepOnto(bot, target, only)
	for _, d in ipairs(STEPS) do
		if not only or only == d[3] then
			local from = Position(target.x + d[1], target.y + d[2], target.z)
			local tile = Tile(from)
			if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:hasFlag(TILESTATE_TELEPORT) and not tile:getTopCreature() then
				bot:teleportTo(from)
				if bot:getPosition() == from then
					bot:move(d[3])
					return true
				end
			end
		end
	end
	return false
end

local listening = nil

function KM.listen(bot)
	KM.stopListening()
	local botId, heard = bot:getId(), {}
	local real = rawget(Player, "sendTextMessage")
	local method = Player.sendTextMessage
	rawset(Player, "sendTextMessage", function(self, ...)
		local ok, isBot = pcall(function()
			return self:getId() == botId
		end)
		if ok and isBot then
			local args = { ... }
			heard[#heard + 1] = tostring(args[2])
		end
		return method(self, ...)
	end)
	listening = { real = real, heard = heard }
	-- a last-resort fallback, should a test die without its finish (which stops listening first): longer than any test.
	-- (It was 120 s: km2_fafnar's statue check comes about 120 s in and lost its message when a run was slower, L62.)
	addEvent(function()
		if listening and listening.heard == heard then
			KM.stopListening()
		end
	end, KM.LISTEN_FALLBACK)
	return heard
end

function KM.stopListening()
	if listening then
		rawset(Player, "sendTextMessage", listening.real)
		listening = nil
	end
end

-- KM.onUse: a plain use gets the engine's stand-in for "no target" (Lua::pushThing of nothing: a table whose uid,
-- itemid, actionid and type are 0). A target is passed only for an item whose appearance has the multiuse flag: the
-- client offers "use with" for no other item, and Canary's Game::playerUseItemEx refuses it, so a handler that waits
-- for a target from such an item never runs in the game (the Aspiring Oracle's wine, lesson L66); calling it so is a
-- failed check. Returns the handler's answer, or false after a Lua error (logged).
function KM.onUse(t, handler, player, item, target, toPosition)
	if not handler or type(handler.onUse) ~= "function" then
		t.log("KM.onUse: no onUse handler")
		return false
	end
	if target == nil then
		target = { uid = 0, itemid = 0, actionid = 0, type = 0 }
	else
		local itemType = item and ItemType(item:getId())
		if not (itemType and itemType:isMultiUse()) then
			t.check(false, string.format("item %s used with something: the client cannot (no multiuse flag)", tostring(item and item:getId())))
			return false
		end
	end
	local fromPosition = player:getPosition()
	local ok, result = pcall(handler.onUse, player, item, fromPosition, target, toPosition or fromPosition, false)
	if not ok then
		t.log("onUse: " .. tostring(result))
		return false
	end
	return result
end

function KM.saveStorages(bot, keys)
	local saved = {}
	for _, key in ipairs(keys) do
		saved[#saved + 1] = { key, bot:getStorageValue(key) }
	end
	return saved
end

function KM.restoreStorages(bot, saved)
	for _, kv in ipairs(saved) do
		bot:setStorageValue(kv[1], kv[2])
	end
end

-- KM.questLog(bot, catalog, name): one mission of a Quest Log catalog module (dofile of lib/core/quests/catalog/<file>)
-- as the client gets it: its text (nil before the quest starts), completed or not, the mission's catalog entry
function KM.questLog(bot, catalog, name)
	local questId = Game.getQuestIdByName(catalog.name)
	for index, mission in ipairs(catalog.missions) do
		if mission.name == name then
			if not questId or not bot:questIsStarted(questId) then
				return nil, false, mission
			end
			return bot:getMissionDescription(questId, index), bot:missionIsCompleted(questId, index), mission
		end
	end
	return nil, false, nil
end

function KM.captured(objects, kind, method, value)
	for _, o in ipairs(objects) do
		if o.kind == kind then
			for _, call in ipairs(o.calls) do
				if call[1] == method and (value == nil or call[2] == value) then
					return o
				end
			end
		end
	end
	return nil
end

return KM
