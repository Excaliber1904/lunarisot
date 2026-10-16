-- The quality backlog chat (2026-10-15, part C3; the quality review's (4), lesson L14): the minute's VIP sync reads the
-- online accounts in one query, a failed read takes no VIP away, the cache stays bounded and one bad character does not
-- stop the pass. Outside the server, with LuaJIT and stubs (a stand-in database that counts its queries). Run by
-- qb_vip_sync.php:
--   luajit qb_vip_sync.lua <data/libs/systems/vip.lua> <data/scripts/globalevents/tibiaot_vip_sync.lua>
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
local queries, failRead, errors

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
	warn = function() end,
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
	accounts, queries, failRead, errors, clock = {}, 0, false, 0, NOW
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

do -- [queries] 50 characters on 50 accounts: one query a minute, not one per account
	reset(50, NOW + 30 * 86400, true)
	load()
	tick()
	check(queries == 1, "[queries] the minute's sync reads 50 online accounts in one query (" .. queries .. ")")
	queries = 0
	clock = NOW + 60
	tick()
	check(queries == 1, "[queries] the next minute's sync: again one query for the 50 (" .. queries .. ")")
end

do -- [queries] the steady state: a login at another second, the hot paths' isVip() between ticks, ticks 59 s apart
	reset(20, NOW + 30 * 86400, true)
	load()
	tick() -- NOW: one query
	local counts = {}
	clock = NOW + 17
	queries = 0
	players[21] = newPlayer(21, 21, true)
	accounts[21] = { vip_until = NOW + 86400, vip_days_bought = 0, creation = NOW - 86400 }
	players[21]:syncVip(true) -- (the login reads its own account)
	counts.login = queries
	queries = 0
	for _, at in ipairs({ 30, 59, 70, 90, 110, 118 }) do
		clock = NOW + at
		for _, p in ipairs(players) do
			p:isVip()
		end
	end
	counts.hot = queries
	queries = 0
	clock = NOW + 60
	tick()
	clock = NOW + 119 -- (a tick 59 s after the one before: the engine runs global events at a fixed rate)
	tick()
	counts.ticks = queries
	check(counts.login == 1 and counts.hot == 0 and counts.ticks == 2, string.format("[queries] steady state: a login 1 query, the hot paths' isVip() between ticks 0, two ticks 59 s apart 2 (%d, %d, %d)", counts.login, counts.hot, counts.ticks))
end

do -- [failed read] a write that worked, then a read that fails: the account keeps its values, not "unknown"
	reset(1, NOW + 30 * 86400, true)
	load()
	tick()
	failRead = true
	players[1]:addVipDays(5, false) -- (the UPDATE works; the read right after it fails)
	check(players[1]:isVip() and not players[1]:getVipAccountData().unknown, "[failed read] after a VIP write whose read-back fails, the account keeps its VIP (not unknown)")
end

do -- the normal ways still work: VIP bought on the website reaches an online character; VIP that ran out goes
	reset(2, NOW - 1, false)
	accounts[2].vip_until = NOW + 30 * 86400
	players[1] = newPlayer(1, 1, true) -- VIP ran out, still marked
	load()
	tick()
	local granted = false
	for _, m in ipairs(players[2].messages) do
		granted = granted or m:find("granted", 1, true) ~= nil
	end
	check(granted and expired(players[1]) and players[1].removedMounts == 3, "VIP bought reaches the character; VIP that ran out is taken away")
end

do -- [failed read] the database does not answer at the next minute: nobody's VIP is taken away
	reset(5, NOW + 30 * 86400, true)
	load()
	tick()
	failRead = true
	clock = NOW + 61
	tick()
	local any = false
	for _, p in ipairs(players) do
		any = any or expired(p) or p.removedMounts > 0
	end
	check(not any, "[failed read] a failed read at the minute's sync takes no VIP away (no \"expired\", no mount removed)")
	check(players[1].loyaltyCreation == NOW - 100 * 86400, "[failed read] and loyalty still sees the account's real age (" .. tostring(players[1].loyaltyCreation) .. ")")
end

do -- [failed read] a login whose read fails (an account not read yet): nothing taken away
	reset(1, NOW + 30 * 86400, true)
	load()
	failRead = true
	players[1]:syncVip(true)
	check(not expired(players[1]) and players[1].removedMounts == 0, "[failed read] a login whose account read fails takes no VIP away")
	failRead = false
	clock = NOW + 61
	players[1]:syncVip(true)
	check(not expired(players[1]) and players[1].conditions[7301] == true, "[failed read] the next read that works: VIP as before, never taken away (its regeneration on)")
end

do -- [bounded] entries of accounts not read for an hour go
	reset(3, NOW + 30 * 86400, true)
	load()
	tick()
	-- characters 2 and 3 log out; an hour later only character 1 is online
	players = { players[1] }
	clock = NOW + 3700
	tick()
	local cache
	local fn = VipPerks.refreshAccounts
	for i = 1, 20 do
		local name, value = debug.getupvalue(fn or function() end, i)
		if name == "vipCache" then
			cache = value
		end
	end
	local n = 0
	for _ in pairs(cache or {}) do
		n = n + 1
	end
	check(cache ~= nil and n == 1, "[bounded] after an hour the cache keeps only the account still online (" .. n .. ")")
end

do -- [one bad character] a character whose sync throws does not stop the minute's pass for the others
	reset(3, NOW - 1, true) -- (all three had VIP; it ran out)
	players[1].broken = true
	load()
	local ok = pcall(tick)
	check(ok and expired(players[2]) and expired(players[3]) and errors == 1, "[one bad character] the others still get their sync, one error line (" .. errors .. ")")
end

print("DONE")
