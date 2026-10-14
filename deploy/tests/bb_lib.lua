-- Bigfoot's Burden test helpers (P0-H1, quest lane 1, 2026-10-14; truth sheet deploy/quests/truth/bigfoots-burden.md).
--   local BBT = dofile(os.getenv("TIBIAOT_TEST_DIR") .. "/bb_lib.lua")
-- Every Bigfoot's Burden storage of a character saved, cleared and put back; Player methods stubbed and put back safely
-- (BBT.stub, BBT.unstub, BBT.unstubAll, BBT.stubTimer); the messages and "says" of one character recorded
-- (Player.sendTextMessage, Player.say: stubs for that character only, forwarding every argument, put back by BBT.unlisten
-- on every path); the quest's Quest Log entry; walking onto a square that teleports.
local BBT = {}
BBT.K = Storage.Quest.U9_60.BigfootsBurden

-- every number in the storage block (Versperoth's are global keys: left out)
function BBT.keys()
	local keys = {}
	for name, key in pairs(BBT.K) do
		if type(key) == "number" then
			keys[name] = key
		end
	end
	return keys
end

function BBT.saveKeys(bot)
	local saved = {}
	for name, key in pairs(BBT.keys()) do
		saved[name] = bot:getStorageValue(key)
	end
	return saved
end

function BBT.restoreKeys(bot, saved)
	for name, key in pairs(BBT.keys()) do
		bot:setStorageValue(key, saved[name] == nil and -1 or saved[name])
	end
end

function BBT.clearKeys(bot)
	for _, key in pairs(BBT.keys()) do
		bot:setStorageValue(key, -1)
	end
end

function BBT.saveItems(bot, ids)
	local saved = {}
	for _, id in ipairs(ids) do
		saved[id] = bot:getItemCount(id)
	end
	return saved
end

-- each item back to its count: what the test added is removed, what it took is given back
function BBT.restoreItems(bot, saved)
	local log = {}
	for id, count in pairs(saved) do
		local now = bot:getItemCount(id)
		if now > count then
			bot:removeItem(id, now - count, -1, true)
			log[#log + 1] = string.format("%d -%d", id, now - count)
		elseif now < count then
			bot:addItem(id, count - now)
			log[#log + 1] = string.format("%d +%d", id, count - now)
		end
	end
	return table.concat(log, ", ")
end

-- money: the bags and the bank, as before the test
function BBT.saveMoney(bot)
	return { bags = bot:getMoney(), bank = bot:getBankBalance() }
end

function BBT.restoreMoney(bot, saved)
	local bags = bot:getMoney()
	if bags > saved.bags then
		bot:removeMoney(bags - saved.bags)
	elseif bags < saved.bags then
		bot:addMoney(saved.bags - bags)
	end
	bot:setBankBalance(saved.bank)
end

-- Player methods stubbed for a test: BBT.stub(name, make) puts make(real) in Player[name], BBT.unstub(name) puts the
-- original back. The original is saved once, in a global (a test file is dofile'd again on every run: a module-local copy
-- could save an earlier run's stub as the "original"), and put back only while a stub is in place: an unstub with no stub
-- does nothing (bb1 once ran its put-back twice and took Player.getLevel off the server: every login failed, L06). `raw`
-- is Player's own field (nil when the method is inherited, e.g. say from Creature: putting nil back restores that).
LunarisTestStubs = LunarisTestStubs or { saved = {}, gen = 0 }
local STUBS = LunarisTestStubs

function BBT.stub(name, make)
	local saved = STUBS.saved[name]
	if not saved then
		saved = { raw = rawget(Player, name), real = Player[name] }
		STUBS.saved[name] = saved
	end
	rawset(Player, name, make(saved.real))
end

function BBT.unstub(name)
	local saved = STUBS.saved[name]
	if saved then
		rawset(Player, name, saved.raw)
		STUBS.saved[name] = nil
	end
end

function BBT.unstubAll()
	for name in pairs(STUBS.saved) do
		BBT.unstub(name)
	end
end

-- a test stopped by an error must not leave its stubs in place for the whole server session: a timer puts them back,
-- only if no later run started (a run's timer firing during the next run took that run's stubs away, L62)
function BBT.stubTimer(ms)
	STUBS.gen = STUBS.gen + 1
	local gen = STUBS.gen
	addEvent(function()
		if STUBS.gen == gen then
			BBT.unstubAll()
		end
	end, ms or 30 * 60 * 1000)
end

-- the character's text messages and says, in order: { kind = "text" | "say", text = ... }
BBT.heard = {}

function BBT.listen(bot)
	BBT.unlisten()
	local botId = bot:getId()
	BBT.heard = {}
	BBT.stub("sendTextMessage", function(real)
		return function(self, ...)
			pcall(function(...)
				if self:getId() == botId then
					BBT.heard[#BBT.heard + 1] = { kind = "text", text = tostring(select(2, ...)) }
				end
			end, ...)
			return real(self, ...)
		end
	end)
	BBT.stub("say", function(real)
		return function(self, ...)
			pcall(function(...)
				if self:getId() == botId then
					BBT.heard[#BBT.heard + 1] = { kind = "say", text = tostring(select(1, ...)) }
				end
			end, ...)
			return real(self, ...)
		end
	end)
end

function BBT.unlisten()
	BBT.unstub("sendTextMessage")
	BBT.unstub("say")
end

-- did the character hear (text or say) a line starting with `prefix` since index `from`?
function BBT.heardText(prefix, from)
	for i = from or 1, #BBT.heard do
		local h = BBT.heard[i]
		if h.text:sub(1, #prefix) == prefix then
			return true, i
		end
	end
	return false
end

-- the quest's id in the Quest Log catalog
function BBT.questId(name)
	for id, quest in pairs(Quests) do
		if quest.name == name then
			return id
		end
	end
	return nil
end

-- the text the Quest Log shows for a mission (by its index in the catalog's list)
function BBT.mission(bot, questName, index)
	local id = BBT.questId(questName)
	if not id then
		return nil
	end
	return bot:getMissionName(id, index), bot:getMissionDescription(id, index)
end

-- walks onto `pos` from the square beside it in direction `dir` (a step-in that teleports again is refused to a
-- teleport: the bot steps on, as a player walks)
function BBT.stepOnto(bot, pos, dir)
	local from = Position(pos.x, pos.y, pos.z)
	if dir == DIRECTION_NORTH then
		from.y = from.y + 1
	elseif dir == DIRECTION_SOUTH then
		from.y = from.y - 1
	elseif dir == DIRECTION_EAST then
		from.x = from.x - 1
	else
		from.x = from.x + 1
	end
	bot:teleportTo(from)
	if bot:getPosition() ~= from then
		return false
	end
	bot:move(dir)
	return true
end

return BBT
