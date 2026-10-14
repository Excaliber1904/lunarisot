-- Dangerous Depths test helpers (P0-H1, quest lane 1, 2026-10-14; truth sheet deploy/quests/truth/dangerous-depths.md).
--   local DDT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/dd_lib.lua")
-- Every Dangerous Depths storage of a character saved, cleared and put back (the geodes' are global keys: left out); the
-- warzone bosses' cooldown rows as they are (none is not 0: a 0 written back would add a row); the bot's moves recorded
-- instead of made (teleportTo) and its square made up for a script's "where is the player" check (getPosition), so the
-- bot never stands in a warzone, a boss room or among monsters. The stubs go through bb_lib's BBT.stub (put back by
-- BBT.unstub / BBT.unstubAll on every path).
local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
local DDT = {}
DDT.K = Storage.Quest.U11_50.DangerousDepths
DDT.BOSSES = { "The Baron from Below", "The Count of the Core", "The Duke of the Depths" }
DDT.ACHIEVEMENTS = { "Buried the Baron", "His Days are Counted", "Duked It Out", "Death in the Depths", "Cobbled and Patched" }

local function collect(t, out)
	for _, v in pairs(t) do
		if type(v) == "number" then
			out[#out + 1] = v
		elseif type(v) == "table" then
			collect(v, out)
		end
	end
	return out
end

function DDT.keys()
	local all = {}
	for name, v in pairs(DDT.K) do
		if name ~= "Geodes" then
			if type(v) == "number" then
				all[#all + 1] = v
			else
				collect(v, all)
			end
		end
	end
	return all
end

function DDT.saveKeys(bot)
	local saved = {}
	for _, key in ipairs(DDT.keys()) do
		saved[key] = bot:getStorageValue(key)
	end
	-- Bigfoot's Burden's warzones (the access discount) are read too
	saved.warzoneStatus = bot:getStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus)
	return saved
end

function DDT.restoreKeys(bot, saved)
	for _, key in ipairs(DDT.keys()) do
		bot:setStorageValue(key, saved[key] == nil and -1 or saved[key])
	end
	bot:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus, saved.warzoneStatus or -1)
end

function DDT.clearKeys(bot)
	for _, key in ipairs(DDT.keys()) do
		bot:setStorageValue(key, -1)
	end
	bot:setStorageValue(Storage.Quest.U9_60.BigfootsBurden.WarzoneStatus, -1)
end

function DDT.saveCooldowns(bot)
	local saved = {}
	for _, name in ipairs(DDT.BOSSES) do
		saved[name] = { raw = bot:kv():get(Player.bossCooldownScope(name)) }
	end
	return saved
end

function DDT.restoreCooldowns(bot, saved)
	for name, value in pairs(saved) do
		if value.raw == nil then
			bot:kv():remove(Player.bossCooldownScope(name))
		else
			bot:kv():set(Player.bossCooldownScope(name), value.raw)
		end
	end
end

-- the cooldown row as it is (nil: none)
function DDT.cooldown(bot, name)
	return bot:kv():get(Player.bossCooldownScope(name))
end

function DDT.saveAchievements(bot)
	local had = {}
	for _, name in ipairs(DDT.ACHIEVEMENTS) do
		had[name] = bot:hasAchievement(name)
	end
	return had
end

function DDT.restoreAchievements(bot, had)
	for name, before in pairs(had) do
		if not before and bot:hasAchievement(name) then
			bot:removeAchievement(name)
		end
	end
end

-- the bot's moves: teleportTo records the square (DDT.moves) and moves nothing; getPosition answers DDT.at while it is set
DDT.moves = {}
DDT.at = nil

function DDT.stubMoves(bot)
	local botId = bot:getId()
	DDT.moves = {}
	BBT.stub("teleportTo", function(real)
		return function(self, pos, ...)
			if self:getId() == botId then
				DDT.moves[#DDT.moves + 1] = Position(pos.x, pos.y, pos.z)
				return true
			end
			return real(self, pos, ...)
		end
	end)
	DDT.stubPosition(bot)
end

-- getPosition only (the bot still walks to the NPCs): DDT.at while it is set
function DDT.stubPosition(bot)
	local botId = bot:getId()
	DDT.at = nil
	BBT.stub("getPosition", function(real)
		return function(self, ...)
			if DDT.at and self:getId() == botId then
				return Position(DDT.at.x, DDT.at.y, DDT.at.z)
			end
			return real(self, ...)
		end
	end)
end

function DDT.unstubMoves()
	DDT.at = nil
	BBT.unstub("teleportTo")
	BBT.unstub("getPosition")
end

-- the last square the bot was "sent" to
function DDT.lastMove()
	return DDT.moves[#DDT.moves]
end

-- a free square near `pos` (for an item the test places and removes)
function DDT.freeNear(pos)
	for _, d in ipairs({ { 2, 0 }, { -2, 0 }, { 0, 2 }, { 0, -2 }, { 1, 1 }, { -1, -1 }, { 2, 2 }, { -2, -2 } }) do
		local p = Position(pos.x + d[1], pos.y + d[2], pos.z)
		local tile = Tile(p)
		if tile and tile:getGround() and not tile:hasFlag(TILESTATE_BLOCKSOLID) and not tile:hasFlag(TILESTATE_FLOORCHANGE) and not tile:getTopCreature() then
			return p
		end
	end
	return nil
end

-- addEvent recorded instead of scheduled while fn runs (fn's timers come back as { fn, delay, args })
function DDT.withTimers(fn)
	local realAddEvent = addEvent
	local timers = {}
	addEvent = function(callback, delay, ...)
		timers[#timers + 1] = { fn = callback, delay = delay, args = { ... } }
		return 0
	end
	local ok, err = pcall(fn)
	addEvent = realAddEvent
	if not ok then
		error(err, 0)
	end
	return timers
end

return DDT
