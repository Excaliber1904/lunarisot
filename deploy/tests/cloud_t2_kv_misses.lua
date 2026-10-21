-- Cloud T2 (2026-10-17; finding T2-01 of deploy/reviews/cloud/t2/FINDINGS.md): keys that our code leaves missing in
-- Canary's key-value store are read on hot paths. Canary keeps no "missing" in memory (KVStore::get: a key not in
-- memory is loaded with a SELECT on kv_store, and only a found value is kept, kv.cpp; a removed key stays in memory as
-- removed), so each read of such a key is a query on the game thread:
--   the daily reward streak: the engine's food regeneration reads it every second for every fed player
--     (ConditionRegeneration::executeCondition, condition.cpp), and so does the Resting Area tick; a character that
--     never claimed a daily reward has none (login.lua sets it only when startStreakLevel > 0, which is 0);
--   "store-inbox-allowance": every 2 s for every character whose Store inbox never weighed anything
--     (Player.syncStoreInboxCapacity, data/libs/functions/player.lua, from tibiaot_store_inbox_weight.lua);
--   "account.vip-system": every minute for every character that was never VIP (Player.syncVip, vip.lua);
--   "monk-basic-atk-bonus": at every basic attack of a monk with no attack shrine (combat.cpp), the key left unset by
--     TheWayOfTheMonk.syncAttackBonus (the_way_of_the_monk.lua).
-- The stand-in key-value store below follows KVStore::get, and counts the loads that found nothing. Checks whose text
-- starts with "[fault]" fail on the files before the fix; the others pass on both. Outside the server, with LuaJIT:
--   luajit cloud_t2_kv_misses.lua <login.lua> <data/libs/functions/player.lua> <data/libs/systems/vip.lua>
--     <data-otservbr-global/lib/quests/the_way_of_the_monk.lua>
local loginFile, playerFile, vipFile, monkFile = assert(arg[1]), assert(arg[2]), assert(arg[3]), assert(arg[4])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local function readFile(path)
	local handle = assert(io.open(path, "r"))
	local text = handle:read("*a")
	handle:close()
	return text
end

-- ------------------------------------------------------------------------------- the key-value store, as Canary's
local REMOVED = {}
local KVS = { rows = {}, memory = {}, misses = 0, loads = 0 }
function KVS.reset()
	KVS.rows, KVS.memory, KVS.misses, KVS.loads = {}, {}, 0, 0
end
function KVS.get(key)
	local v = KVS.memory[key]
	if v ~= nil then
		if v == REMOVED then
			return nil
		end
		return v
	end
	KVS.loads = KVS.loads + 1 -- SELECT ... FROM `kv_store` WHERE `key_name` = ...
	local row = KVS.rows[key]
	if row == nil then
		KVS.misses = KVS.misses + 1 -- nothing found: nothing kept, the next read asks again
		return nil
	end
	KVS.memory[key] = row
	return row
end
function KVS.set(key, value)
	KVS.memory[key] = value
end
function KVS.remove(key)
	KVS.memory[key] = REMOVED
end
-- a scoped KV (player:kv(), kv:scoped(name))
local function scope(prefix)
	local s = {}
	function s:get(key)
		return KVS.get(prefix .. "." .. key)
	end
	function s:set(key, value)
		KVS.set(prefix .. "." .. key, value)
		return true
	end
	function s:remove(key)
		KVS.remove(prefix .. "." .. key)
		return true
	end
	function s:scoped(name)
		return scope(prefix .. "." .. name)
	end
	return s
end

-- ------------------------------------------------------------------------------------------------ the engine's stubs
local logs = {}
logger = {
	info = function() end,
	warn = function() end,
	debug = function() end,
	error = function(fmt, ...)
		local args, i = { ... }, 0
		logs[#logs + 1] = (tostring(fmt):gsub("{}", function()
			i = i + 1
			return tostring(args[i])
		end))
	end,
}
local registered = {}
local function eventClass()
	return function(name)
		local object = { name = name }
		setmetatable(object, {
			__index = function()
				return function()
					return true
				end
			end,
		})
		object.register = function(self)
			registered[self.name] = self
			return true
		end
		return object
	end
end
CreatureEvent, GlobalEvent, EventCallback = eventClass(), eventClass(), eventClass()
configKeys = setmetatable({}, { __index = function(_, k) return k end })
configManager = {
	getBoolean = function() return true end,
	getNumber = function() return 0 end, -- startStreakLevel: Canary's default, ours too
	getString = function() return "" end,
}
SERVER_NAME = "LunarisOT"
MESSAGE_LOGIN, MESSAGE_FAILURE, MESSAGE_BOOSTED_CREATURE, MESSAGE_EVENT_ADVANCE, MESSAGE_ADMINISTRATOR = 1, 2, 3, 4, 5
GROUP_TYPE_GAMEMASTER, PLAYERSEX_FEMALE = 4, 0
CONDITION_REGENERATION, CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT = 1, 2, 0
SCHEDULE_EXP_RATE, SCHEDULE_SPAWN_RATE, SCHEDULE_LOOT_RATE, SCHEDULE_BOSS_LOOT_RATE, SCHEDULE_SKILL_RATE = 100, 100, 100, 100, 100
Game = {
	getBoostedCreature = function() return "Rat" end,
	getBoostedBoss = function() return "Ferumbras" end,
}
local accountRow = { vip_until = 0 }
db = {
	query = function() return true end,
	storeQuery = function(q)
		if q:find("FROM `accounts` WHERE `id` IN", 1, true) then
			return 1
		end
		return false
	end,
	escapeString = function(s) return "'" .. tostring(s) .. "'" end,
}
Result = {
	getNumber = function(_, column)
		if column == "id" then
			return 42
		end
		return accountRow[column] or 0
	end,
	next = function() return false end,
	free = function() end,
}
function addEvent() return 1 end
function stopEvent() end
function table.contains(t, value)
	for _, v in pairs(t) do
		if v == value then
			return true
		end
	end
	return false
end
_G.OnExerciseTraining, _G.NextUseStaminaTime, _G.NextUseXpStamina, _G.NextUseConcoctionTime = {}, {}, {}, {}
DailyReward = { init = function() end }
QuestTrackerServerConfig = { loginLoadDelay = 1, initialSyncWindow = 1 }
function GetDailyRewardLastServerSave() return 0 end
function TibiaOTEventsLoginLines() return {} end
Condition = function()
	local c = {}
	return setmetatable(c, { __index = function() return function() return true end end })
end
Position = function(x, y, z) return { x = x, y = y, z = z } end
local function vivify()
	return setmetatable({}, { __index = function(t, k) local v = vivify() rawset(t, k, v) return v end })
end
Storage = vivify()

-- a player: its own KV ("player.<guid>"), the methods these files call, and any other method answering nil
Player = {}
local function newPlayer(o)
	o = o or {}
	local p = { guid = o.guid or 1, monk = o.monk, storages = o.storages or {}, inboxWeight = o.inboxWeight or 0, capacity = 40000, messages = {}, outfitsAdded = 0 }
	local methods = {}
	function methods:kv() return scope("player." .. self.guid) end
	function methods:getGuid() return self.guid end
	function methods:getId() return 268435456 + self.guid end
	function methods:getAccountId() return 42 end
	function methods:getName() return "KV Tester" end
	function methods:getLastLoginSaved() return 1760000000 end
	function methods:getVocation()
		return { getPromotion = function() return nil end, getDemotion = function() return nil end, getId = function() return 1 end }
	end
	function methods:isPremium() return true end
	function methods:isPromoted() return false end
	function methods:getRewardList() return {} end
	function methods:getGroup() return { getId = function() return 1 end, getAccess = function() return false end } end
	function methods:getOutfit() return { lookType = 128 } end
	function methods:getSex() return 1 end
	function methods:getStorageValue(key) return self.storages[key] or -1 end
	function methods:setStorageValue(key, value) self.storages[key] = value end
	function methods:getStoreInbox()
		local player = self
		return { getWeight = function() return player.inboxWeight end }
	end
	function methods:getCapacity() return self.capacity end
	function methods:setCapacity(c) self.capacity = c end
	function methods:sendTextMessage(_, text) self.messages[#self.messages + 1] = text end
	function methods:getCondition() return nil end
	function methods:addCondition() return true end
	function methods:removeCondition() return true end
	function methods:addOutfitAddon() self.outfitsAdded = self.outfitsAdded + 1 end
	function methods:addMount() end
	function methods:removeMount() end
	function methods:removeOutfitsForever() return 0 end
	function methods:updateEngineVip() end
	function methods:getVipDays() return 0 end
	function methods:inBossFight() return nil end
	function methods:getFinalBonusStamina() return 1 end
	function methods:getPremiumDays() return 365 end
	setmetatable(p, {
		__index = function(_, key)
			if methods[key] then
				return methods[key]
			end
			local fromPlayer = rawget(Player, key)
			if fromPlayer then
				return fromPlayer
			end
			return function() return nil end
		end,
	})
	return p
end

-- ------------------------------------------------------------------------------------------------------- the files
local loaded = {}
local function load(path, name)
	local fn, err = loadfile(path)
	local ok = fn ~= nil
	if ok then
		ok, err = pcall(fn)
	end
	loaded[name] = ok
	check(ok, name .. " loads (" .. tostring(err) .. ")")
	return ok
end
load(vipFile, "vip.lua")
load(monkFile, "the_way_of_the_monk.lua")
-- Player.syncStoreInboxCapacity alone (data/libs/functions/player.lua needs much more of the engine to load whole)
do
	local src = readFile(playerFile)
	local key = src:match("\n(local STORE_INBOX_ALLOWANCE_KEY = [^\n]+)\n")
	local fn = src:match("\n(function Player%.syncStoreInboxCapacity%(self, reserve%)\n.-\nend)\n")
	local chunk = key and fn and loadstring(key .. "\n" .. fn)
	loaded.player = chunk ~= nil and pcall(chunk)
	check(loaded.player, "Player.syncStoreInboxCapacity is in data/libs/functions/player.lua and loads")
end
load(loginFile, "login.lua")
local onLogin = registered.PlayerLoginGlobal and registered.PlayerLoginGlobal.onLogin

-- ------------------------------------------------------------------------------------------------------ the checks
-- 1. the streak: a character that never claimed a daily reward logs in, then eats and stands 60 s
if onLogin then
	KVS.reset()
	local p = newPlayer({ guid = 1 })
	local ok, result = pcall(onLogin, p)
	check(ok and result ~= false, "the login goes through (" .. tostring(result) .. ")")
	local before = KVS.misses
	for _ = 1, 60 do
		local streak = KVS.get("player.1.daily-reward.streak") -- condition.cpp, every second for a fed player
		assert(streak == nil or streak == 0)
	end
	check(KVS.misses - before == 0, "[fault] after the login, 60 s of food regeneration read the missing streak from the database 0 times (" .. (KVS.misses - before) .. ")")
	check((KVS.get("player.1.daily-reward.streak") or 0) == 0, "the streak still reads 0")

	-- a character with a streak keeps it
	KVS.reset()
	KVS.rows["player.2.daily-reward.streak"] = 5
	pcall(onLogin, newPlayer({ guid = 2 }))
	check(KVS.get("player.2.daily-reward.streak") == 5, "a streak of 5 stays 5 after the login")
end

-- 2. the Store inbox's allowance: an inbox that never weighed anything, the 2 s tick for a minute
if loaded.player then
	KVS.reset()
	local p = newPlayer({ guid = 3 })
	for _ = 1, 30 do
		p:syncStoreInboxCapacity()
	end
	check(KVS.misses <= 1, "[fault] 30 ticks of the Store inbox's weight read the missing allowance from the database at most once (" .. KVS.misses .. ")")
	check(p.capacity == 40000, "an empty inbox changes no capacity (" .. p.capacity .. ")")
	-- an inbox that weighs 1250 (12.5 oz) gets 1300 more capacity, once
	p.inboxWeight = 1250
	p:syncStoreInboxCapacity()
	p:syncStoreInboxCapacity()
	check(p.capacity == 41300, "an inbox of 12.5 oz adds 13 oz of capacity, once (" .. p.capacity .. ")")
	p.inboxWeight = 0
	p:syncStoreInboxCapacity()
	check(p.capacity == 40000, "emptied again, the capacity is back (" .. p.capacity .. ")")
end

-- 3. VIP: a character that was never VIP, the minute's sync for ten minutes
if loaded["vip.lua"] and Player.syncVip then
	KVS.reset()
	accountRow.vip_until = 0
	local p = newPlayer({ guid = 4 })
	for _ = 1, 10 do
		p:syncVip(false)
	end
	check(KVS.misses <= 1, "[fault] ten minutes of the VIP sync read the missing VIP flag from the database at most once (" .. KVS.misses .. ")")
	check(p.outfitsAdded == 0 and #p.messages == 0, "a character that is not VIP gets nothing and no message")
	-- the website sells VIP: the next sync gives it
	accountRow.vip_until = os.time() + 86400
	p:syncVip(true)
	check(p.outfitsAdded > 0 and KVS.get("player.4.account.vip-system") == true, "VIP bought on the website is given at the next sync")
	accountRow.vip_until = 0
end

-- 4. the monk's basic-attack bonus: a monk with no attack shrine logs in, then fights (100 basic attacks)
if loaded["the_way_of_the_monk.lua"] and TheWayOfTheMonk and TheWayOfTheMonk.syncAttackBonus then
	local T = TheWayOfTheMonk
	T.isMonk = function(player) return player.monk end
	KVS.reset()
	local p = newPlayer({ guid = 5, monk = true })
	T.syncAttackBonus(p)
	local before = KVS.misses
	for _ = 1, 100 do
		KVS.get("player.5.monk-basic-atk-bonus") -- combat.cpp, at every basic attack
	end
	check(KVS.misses - before == 0, "[fault] 100 basic attacks of a monk with no attack shrine read the missing bonus from the database 0 times (" .. (KVS.misses - before) .. ")")
	check((KVS.get("player.5.monk-basic-atk-bonus") or 0) == 0, "the bonus still reads 0 (no damage changes: 1.0 + 0.05 * 0)")
	-- a monk with a stored bonus of 3 keeps what the shrines give
	KVS.reset()
	KVS.rows["player.6.monk-basic-atk-bonus"] = 3
	local q = newPlayer({ guid = 6, monk = true })
	local wanted = T.attackShrines(q)
	T.syncAttackBonus(q)
	check(KVS.get("player.6.monk-basic-atk-bonus") == wanted, "a stored bonus follows the shrines (" .. tostring(wanted) .. ")")
	-- not a monk: nothing written
	KVS.reset()
	T.syncAttackBonus(newPlayer({ guid = 7, monk = false }))
	check(KVS.memory["player.7.monk-basic-atk-bonus"] == nil, "a character that is not a monk gets no key")
end

check(#logs == 0, "no error was logged (" .. table.concat(logs, " | ") .. ")")
print("DONE")
