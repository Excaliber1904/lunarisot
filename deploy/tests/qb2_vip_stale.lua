-- The second quality backlog chat (2026-10-15, part C1; finding (9) of "Findings (the quality backlog chat,
-- 2026-10-15)"): while the accounts' reads keep failing, data/libs/systems/vip.lua keeps the last known VIP values with
-- no time limit. Decided with the code: kept, not turned into `unknown`. The VIP is stored as an end time
-- (`accounts.vip_until`), so a value kept through an outage can never give more than was bought: it runs out on its own
-- time; `unknown` (vipUntil 0) would take a paying player's experience bonus, regeneration and the engine's VIP perks
-- away while the database is in trouble. What a stale value can miss is a change made meanwhile (VIP bought or taken
-- on the website): it shows when the reads work again. This test proves those three points and the hour's warning (one
-- line). Outside the server, with LuaJIT and stubs (qb_vip_sync.lua's stand-in database). No code changed, so it passes
-- on the file before as well. Run by qb2_vip_stale.php:
--   luajit qb2_vip_stale.lua <data/libs/systems/vip.lua> <data/scripts/globalevents/tibiaot_vip_sync.lua>
local vipFile, syncFile = assert(arg[1]), assert(arg[2])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local NOW = 1760000000
local clock = NOW
os.time = function()
	return clock
end

local accounts -- id -> { vip_until, vip_days_bought, creation }
local queries, failRead, errors, warnings

local results, nextResult = {}, 1
local function newResult(rows)
	if #rows == 0 then
		return false
	end
	local id = nextResult
	nextResult = nextResult + 1
	results[id] = { rows = rows, i = 1 }
	return id
end
Result = {
	getNumber = function(id, column)
		local r = results[id]
		return tonumber(r.rows[r.i][column]) or 0
	end,
	next = function(id)
		local r = results[id]
		r.i = r.i + 1
		return r.rows[r.i] ~= nil
	end,
	free = function(id)
		results[id] = nil
	end,
}
local function accountRow(id)
	local a = accounts[id]
	return a and { id = id, vip_until = a.vip_until, vip_days_bought = a.vip_days_bought, creation = a.creation } or nil
end
db = {
	query = function()
		return true
	end,
	storeQuery = function(q)
		if not q:find("FROM `accounts`", 1, true) then
			error("the stand-in database does not know: " .. q)
		end
		queries = queries + 1
		if failRead then
			return false
		end
		local rows = {}
		local one = q:match("WHERE `id` = (%d+)$")
		if one then
			rows[1] = accountRow(tonumber(one))
		else
			for id in (q:match("WHERE `id` IN %(([%d, ]+)%)$") or ""):gmatch("%d+") do
				rows[#rows + 1] = accountRow(tonumber(id))
			end
		end
		return newResult(rows)
	end,
}

-- Canary's Lua the two files use
CONDITION_REGENERATION, CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT = 1, 2, 0
CONDITION_PARAM_SUBID, CONDITION_PARAM_TICKS, CONDITION_PARAM_HEALTHGAIN, CONDITION_PARAM_HEALTHTICKS = 1, 2, 3, 4
CONDITION_PARAM_MANAGAIN, CONDITION_PARAM_MANATICKS, CONDITION_PARAM_SKILL_CRITICAL_HIT_CHANCE = 5, 6, 7
MESSAGE_ADMINISTRATOR, MESSAGE_EVENT_ADVANCE, MESSAGE_STATUS, MESSAGE_LOGIN = 1, 2, 3, 4
PLAYERSEX_FEMALE = 0
Condition = function()
	return { setParameter = function() end }
end
configManager = {
	getBoolean = function()
		return true
	end,
}
configKeys = { FREE_PREMIUM = 1 }
table.contains = table.contains or function(t, v)
	for _, x in ipairs(t) do
		if x == v then
			return true
		end
	end
	return false
end
getFormattedTimeRemaining = function()
	return "some time"
end
logger = {
	info = function() end,
	warn = function(fmt, ...)
		warnings = warnings + 1
	end,
	error = function()
		errors = errors + 1
	end,
}

local players = {}
Game = {
	getPlayers = function()
		return players
	end,
}
local syncEvent
GlobalEvent = function(name)
	local object = { name = name }
	function object:interval() end
	function object:register()
		syncEvent = self
	end
	return object
end

Player = {}
local function newPlayer(guid, accountId, hadVip)
	local kvStore = { ["vip-system"] = hadVip or nil }
	local p = { guid = guid, accountId = accountId, messages = {}, removedOutfits = 0, removedMounts = 0, conditions = {}, loyaltyCalls = 0 }
	function p:getGuid()
		return self.guid
	end
	function p:getName()
		return "Player " .. self.guid
	end
	function p:getAccountId()
		return self.accountId
	end
	function p:kv()
		if self.broken then
			error("a broken character")
		end
		return {
			scoped = function()
				return {
					get = function(_, key)
						return kvStore[key]
					end,
					set = function(_, key, value)
						kvStore[key] = value
					end,
					remove = function(_, key)
						kvStore[key] = nil
					end,
				}
			end,
		}
	end
	function p:sendTextMessage(_, text)
		self.messages[#self.messages + 1] = text
	end
	function p:removeOutfitsForever()
		self.removedOutfits = self.removedOutfits + 1
		return 0
	end
	function p:removeMount()
		self.removedMounts = self.removedMounts + 1
	end
	function p:addMount() end
	function p:addOutfitAddon() end
	function p:getCondition(t, id, sub)
		return self.conditions[sub]
	end
	function p:addCondition()
		self.conditions[7301] = true
		self.conditions[7302] = true
	end
	function p:removeCondition(t, id, sub)
		self.conditions[sub] = nil
	end
	function p:setEngineVipUntil() end
	return setmetatable(p, { __index = Player })
end

local function reset(n, vipUntil, hadVip)
	accounts, queries, failRead, errors, warnings, clock = {}, 0, false, 0, 0, NOW
	players = {}
	for i = 1, n do
		accounts[i] = { vip_until = vipUntil, vip_days_bought = 30, creation = NOW - 100 * 86400 }
		players[i] = newPlayer(i, i, hadVip)
	end
end

local function load()
	VipPerks = nil
	dofile(vipFile)
	Loyalty = {}
	Player.updateLoyalty = function(self)
		self.loyaltyCalls = self.loyaltyCalls + 1
		self.loyaltyCreation = self:getVipAccountData().creation
	end
	dofile(syncFile)
end

local function tick()
	syncEvent.onThink(60000)
end

local function expired(p)
	for _, m in ipairs(p.messages) do
		if m:find("expired", 1, true) then
			return true
		end
	end
	return false
end


do -- an outage of two hours while the VIP still runs: kept, nothing taken, one warning after the hour
	reset(1, NOW + 5 * 3600, true)
	load()
	tick() -- (a good read first)
	local p = players[1]
	check(p:isVip(), "with a good read the account is VIP")
	failRead = true
	for minute = 1, 120 do
		clock = NOW + minute * 60
		tick()
	end
	check(p:isVip() and not expired(p) and p.removedMounts == 0, "two hours of failed reads take no VIP away (" .. tostring(p:isVip()) .. ", " .. p.removedMounts .. " mount(s) taken)")
	check(warnings == 1, "the hour of failed reads is logged once (" .. warnings .. " warning(s))")
end

do -- the VIP time ends during the outage: the kept value runs out on its own time, the VIP is taken away
	reset(1, NOW + 30 * 60, true)
	load()
	tick()
	local p = players[1]
	failRead = true
	for minute = 1, 90 do
		clock = NOW + minute * 60
		tick()
	end
	check(not p:isVip() and expired(p), "a kept value gives no more than was bought: at its end the VIP goes, outage or not (" .. tostring(p:isVip()) .. ")")
end

do -- the reads work again: a change made on the website meanwhile shows
	reset(1, NOW + 30 * 60, true)
	load()
	tick()
	local p = players[1]
	failRead = true
	accounts[1].vip_until = NOW + 40 * 86400 -- (40 days bought on the website during the outage)
	for minute = 1, 70 do
		clock = NOW + minute * 60
		tick()
	end
	check(not p:isVip(), "during the outage the purchase is not seen yet (the kept value ran out)")
	failRead = false
	clock = NOW + 71 * 60
	tick()
	check(p:isVip() and p:getVipDays() >= 39, "once the reads work again the website's 40 days show (" .. tostring(p:isVip()) .. ", " .. p:getVipDays() .. " day(s))")
end

do -- an account never read during an outage stays `unknown`: nothing given or taken
	reset(1, NOW + 30 * 86400, true)
	failRead = true
	load()
	tick()
	local p = players[1]
	check(p:getVipAccountData().unknown == true and not expired(p) and p.removedMounts == 0, "an account whose row was never read gets nothing taken (unknown)")
end

print("DONE")
