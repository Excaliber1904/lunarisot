-- Cloud T2 (2026-10-17; finding T2-08 of deploy/reviews/cloud/t2/FINDINGS.md): the login event PlayerLoginGlobal
-- (data/scripts/creaturescripts/player/login.lua) loads the tracked quest missions with player:loadTrackedMissions(false)
-- outside the pcall that guards its other library calls (lesson L70). That load builds each tracked mission's text from
-- our Quest Log catalog (its description functions), and a Lua error in any login event refuses the login
-- (CreatureEvents::playerLogin); the tracker is kept in the player's keys, so every later login too. The stand-ins of
-- cloud_t2_kv_misses.lua; the tracker throws. Checks whose text starts with "[fault]" fail on the file before the fix;
-- the others pass on both. Outside the server, with LuaJIT:
--   luajit cloud_t2_login_tracker.lua <data/scripts/creaturescripts/player/login.lua>
local loginFile = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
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

-- ------------------------------------------------------------------------------------------------------ the checks
local fn, err = loadfile(loginFile)
local ok = fn ~= nil
if ok then
	ok, err = pcall(fn)
end
check(ok, "login.lua loads (" .. tostring(err) .. ")")
local onLogin = registered.PlayerLoginGlobal and registered.PlayerLoginGlobal.onLogin
if not check(onLogin ~= nil, "PlayerLoginGlobal is registered") then
	print("DONE")
	return
end

-- a tracker that works: the login goes through, the tracker loaded (as before)
do
	local p = newPlayer({ guid = 1 })
	local loads = 0
	Player.loadTrackedMissions = function() loads = loads + 1 end
	local fine, result = pcall(onLogin, p)
	check(fine and result ~= false and loads == 1, "with a working tracker the login goes through and loads it once (" .. tostring(result) .. ")")
end
-- a tracked mission whose text raises an error (a description function of the catalog)
do
	logs = {}
	local p = newPlayer({ guid = 2 })
	Player.loadTrackedMissions = function() error("attempt to index a nil value (a mission's description)") end
	local fine, result = pcall(onLogin, p)
	check(fine and result ~= false, "[fault] a tracked mission's text that raises an error refuses no login (" .. tostring(fine and result or result) .. ")")
	check(#logs == 1 and logs[1]:find("tracked quest missions", 1, true) ~= nil, "[fault] the error is logged once, with what was left undone (" .. table.concat(logs, " | ") .. ")")
end
Player.loadTrackedMissions = nil
print("DONE")
