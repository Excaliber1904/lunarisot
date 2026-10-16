-- The quality backlog chat (2026-10-15, part A; engine chat J's finding (45), lesson L05): house rent's logic outside the
-- server, with LuaJIT and stubs. A small stand-in database runs the statements of tibiaot_house_upkeep.lua (the file
-- before the fix and after it), and the key-value store keeps what it last saved, so a "crash" puts back what reached
-- the database and loses the rest, as Canary does between hourly saves. Run by qb_house_rent.php:
--   luajit qb_house_rent.lua <tibiaot_house_upkeep.lua>
local upkeepFile = assert(arg[1], "usage: luajit qb_house_rent.lua <tibiaot_house_upkeep.lua>")

local DAY = 86400
local NOW = 1760000000
local RENT = 5000

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for k, v in pairs(value) do
		out[k] = copy(v)
	end
	return out
end

-- the world of one scenario ------------------------------------------------------------------------------------------
local W

local function newWorld()
	W = {
		players = {}, -- guid -> { lastlogin, balance, account }
		accounts = {}, -- id -> { vip_until }
		rent = nil, -- lunaris_house_rent: house id -> row (nil until the file creates the table)
		kvMem = {}, -- scope -> key -> value (what the server holds)
		kvSaved = {}, -- what the last save wrote
		houses = {},
		online = {},
		fail = {}, -- statement kinds that fail: ownerRead, charge, rentRead
		afterCharge = nil, -- a second writer between a charge and the next statement
		logs = {},
		events = {},
		saves = 0,
		statements = 0,
	}
end

local function addPlayer(guid, balance, lastLogin, vipUntil)
	W.players[guid] = { lastlogin = lastLogin, balance = balance, account = guid }
	W.accounts[guid] = { vip_until = vipUntil or 0 }
end

local houseMeta = {}
houseMeta.__index = houseMeta
function houseMeta:getId()
	return self.id
end
function houseMeta:getOwnerGuid()
	return self.owner
end
function houseMeta:setHouseOwner(guid)
	self.owner = guid
	return true
end
function houseMeta:getRent()
	return self.rentGold
end
function houseMeta:getName()
	return self.name
end
function houseMeta:getItems()
	return self.items or {}
end

local function addHouse(id, owner)
	local house = setmetatable({ id = id, owner = owner, rentGold = RENT, name = "House " .. id }, houseMeta)
	W.houses[#W.houses + 1] = house
	return house
end

-- the stand-in database ------------------------------------------------------------------------------------------------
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
	getString = function(id, column)
		local r = results[id]
		return tostring(r.rows[r.i][column] or "")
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

local function playerRow(guid)
	local p = W.players[guid]
	if not p then
		return nil
	end
	local a = W.accounts[p.account]
	return { name = "Owner " .. guid, lastlogin = p.lastlogin, balance = p.balance, vip_until = a and a.vip_until or 0 }
end

local unknown = {}

db = {
	query = function(q)
		W.statements = W.statements + 1
		if q:find("^CREATE TABLE IF NOT EXISTS `lunaris_house_rent`") then
			W.rent = W.rent or {}
			return true
		end
		if q:find("^ALTER TABLE `lunaris_house_rent` ADD COLUMN IF NOT EXISTS `warned_at`") then
			return true
		end
		-- the file before the fix: the charge alone
		local amount, guid, least = q:match("^UPDATE `players` SET `balance` = `balance` %- (%d+) WHERE `id` = (%d+) AND `balance` >= (%d+)$")
		if amount then
			if W.fail.charge then
				return false
			end
			local p = W.players[tonumber(guid)]
			if p and p.balance >= tonumber(least) then
				p.balance = p.balance - tonumber(amount)
			end
			if W.afterCharge then
				W.afterCharge()
			end
			return true
		end
		-- the fix: the charge and "paid until" in one statement
		local rent, paidUntil, houseId, owner, now, least2 = q:match("^UPDATE `lunaris_house_rent` `r` JOIN `players` `p` ON `p`.`id` = `r`.`owner` SET `p`.`balance` = `p`.`balance` %- (%d+), `r`.`paid_until` = (%d+), `r`.`warnings` = 0 WHERE `r`.`house_id` = (%d+) AND `r`.`owner` = (%d+) AND `r`.`paid_until` <= (%d+) AND `p`.`balance` >= (%d+)$")
		if rent then
			if W.fail.charge then
				return false
			end
			local row = W.rent and W.rent[tonumber(houseId)]
			local p = W.players[tonumber(owner)]
			if row and p and row.owner == tonumber(owner) and row.paid_until <= tonumber(now) and p.balance >= tonumber(least2) then
				p.balance = p.balance - tonumber(rent)
				row.paid_until = tonumber(paidUntil)
				row.warnings = 0
			end
			if W.afterCharge then
				W.afterCharge()
			end
			return true
		end
		local h, o, pu, w = q:match("^INSERT INTO `lunaris_house_rent` %(`house_id`, `owner`, `paid_until`, `warnings`, `warned_at`%) VALUES %((%d+), (%d+), (%d+), (%d+), 0%) ON DUPLICATE KEY UPDATE")
		if h then
			if W.fail.rentWrite then
				return false
			end
			h, o, pu, w = tonumber(h), tonumber(o), tonumber(pu), tonumber(w)
			local row = W.rent[h]
			if not row then
				W.rent[h] = { owner = o, paid_until = pu, warnings = w, warned_at = 0 }
			elseif row.owner ~= o then
				row.owner, row.paid_until, row.warnings, row.warned_at = o, pu, w, 0
			end
			return true
		end
		local del = q:match("^DELETE FROM `lunaris_house_rent` WHERE `house_id` = (%d+)$")
		if del then
			if W.fail.rentWrite then
				return false
			end
			W.rent[tonumber(del)] = nil
			return true
		end
		local nw, nat, wh, wo, ww, wat = q:match("^UPDATE `lunaris_house_rent` SET `warnings` = (%d+), `warned_at` = (%d+) WHERE `house_id` = (%d+) AND `owner` = (%d+) AND `warnings` = (%d+) AND `warned_at` = (%d+)$")
		if nw then
			if W.fail.rentWrite then
				return false
			end
			local row = W.rent[tonumber(wh)]
			if row and row.owner == tonumber(wo) and row.warnings == tonumber(ww) and row.warned_at == tonumber(wat) then
				row.warnings, row.warned_at = tonumber(nw), tonumber(nat)
			end
			return true
		end
		unknown[#unknown + 1] = q
		return false
	end,
	storeQuery = function(q)
		W.statements = W.statements + 1
		local guid = q:match("FROM `players` `p` .*WHERE `p`.`id` = (%d+)$")
		if guid then
			if W.fail.ownerRead then
				return false
			end
			local row = playerRow(tonumber(guid))
			-- (the file before the fix joins accounts: no account, no row)
			return newResult(row and { row } or {})
		end
		local counted = q:match("^SELECT COUNT%(%*%) AS `n` FROM `players` WHERE `id` = (%d+)$")
		if counted then
			if W.fail.ownerRead then
				return false
			end
			return newResult({ { n = W.players[tonumber(counted)] and 1 or 0 } })
		end
		if q:find("^SELECT 0 AS `house_id`") then
			if W.fail.rentRead or not W.rent then
				return false
			end
			local rows = { { house_id = 0, owner = 0, paid_until = 0, warnings = 0, warned_at = 0 } }
			for id, row in pairs(W.rent) do
				rows[#rows + 1] = { house_id = id, owner = row.owner, paid_until = row.paid_until, warnings = row.warnings, warned_at = row.warned_at or 0 }
			end
			return newResult(rows)
		end
		local th, tw = q:match("^SELECT `warnings`, `warned_at` FROM `lunaris_house_rent` WHERE `house_id` = (%d+) AND `owner` = (%d+)$")
		if th then
			if W.fail.rentRead then
				return false
			end
			local row = W.rent[tonumber(th)]
			return newResult((row and row.owner == tonumber(tw)) and { { warnings = row.warnings, warned_at = row.warned_at or 0 } } or {})
		end
		if q:find("^SELECT COUNT%(%*%) AS `n` FROM `tile_store`$") then
			return newResult({ { n = W.tileStore or 0 } })
		end
		local rh, ro = q:match("^SELECT `paid_until` FROM `lunaris_house_rent` WHERE `house_id` = (%d+) AND `owner` = (%d+)$")
		if rh then
			if W.fail.rentRead then
				return false
			end
			local row = W.rent[tonumber(rh)]
			return newResult((row and row.owner == tonumber(ro)) and { { paid_until = row.paid_until } } or {})
		end
		unknown[#unknown + 1] = q
		return false
	end,
	escapeString = function(s)
		return "'" .. s .. "'"
	end,
}

-- the key-value store: the server's copy, and what its last save wrote ---------------------------------------------------
kv = {
	scoped = function(scope)
		return {
			get = function(_, key)
				local s = W.kvMem[scope]
				return s and copy(s[key]) or nil
			end,
			set = function(_, key, value)
				W.kvMem[scope] = W.kvMem[scope] or {}
				W.kvMem[scope][key] = copy(value)
			end,
			remove = function(_, key)
				if W.kvMem[scope] then
					W.kvMem[scope][key] = nil
				end
			end,
		}
	end,
}

local function save()
	W.kvSaved = copy(W.kvMem)
	W.saves = W.saves + 1
end

-- a crash: the database keeps what it has, the key-value store goes back to its last save
local function crash()
	W.kvMem = copy(W.kvSaved)
end

-- the rest of Canary's Lua ---------------------------------------------------------------------------------------------
Game = {
	getHouses = function()
		return W.houses
	end,
}
Player = function(guid)
	return W.online[guid]
end
configManager = {
	getNumber = function(key)
		return key == "HOUSE_LOSE_AFTER_INACTIVITY" and 7 or 0
	end,
}
configKeys = { HOUSE_LOSE_AFTER_INACTIVITY = "HOUSE_LOSE_AFTER_INACTIVITY" }
VipPerks = { enabled = true, houseDays = 10 }
MESSAGE_EVENT_ADVANCE = 19
FormatNumber = function(n)
	return tostring(n)
end
logger = {
	info = function(fmt, ...)
		W.logs[#W.logs + 1] = { "info", fmt }
	end,
	error = function(fmt, ...)
		W.logs[#W.logs + 1] = { "error", fmt }
	end,
	warn = function(fmt, ...)
		W.logs[#W.logs + 1] = { "warn", fmt }
	end,
}
local registered = {}
local function eventObject(name)
	local object = { name = name }
	function object:register()
		registered[name] = self
		return true
	end
	return object
end
GlobalEvent = eventObject
CreatureEvent = eventObject
addEvent = function(fn, delay, ...)
	W.events[#W.events + 1] = { fn = fn, delay = delay, args = { ... } }
	return #W.events
end
saveServer = function()
	save()
	return true
end
os.time = function()
	return W.now or NOW
end

-- loads the file under test into the world built so far (as the server loads it at a start)
local function load()
	registered = {}
	dofile(upkeepFile)
	return TibiaOTHouseUpkeep
end

-- the rent state, from the table where the file keeps it (after the fix) or the key-value store (before)
local function stateOf(houseId)
	local row = W.rent and W.rent[houseId]
	if row then
		return { owner = row.owner, paidUntil = row.paid_until, warnings = row.warnings }
	end
	local s = W.kvMem["tibiaot-house-rent"]
	return s and s[tostring(houseId)] or nil
end

-- a state written the way the file before the fix wrote it (the fix carries it over)
local function seedOld(houseId, state)
	W.kvMem["tibiaot-house-rent"] = W.kvMem["tibiaot-house-rent"] or {}
	W.kvMem["tibiaot-house-rent"][tostring(houseId)] = copy(state)
end

local function notices(guid)
	local s = W.kvMem["tibiaot-house-notices"]
	return s and s[tostring(guid)] or {}
end

local function errorLogs()
	local n = 0
	for _, entry in ipairs(W.logs) do
		if entry[1] == "error" then
			n = n + 1
		end
	end
	return n
end

-- a world with one owned house whose rent is due (the state as the file before the fix kept it)
local function dueWorld(balance, warnings)
	newWorld()
	addPlayer(101, balance, NOW - DAY)
	local house = addHouse(1, 101)
	seedOld(1, { owner = 101, paidUntil = NOW - 1, warnings = warnings or 0 })
	save()
	return house
end

-- the scenarios ----------------------------------------------------------------------------------------------------------
do -- a new owner: the first week is paid, nothing taken
	newWorld()
	addPlayer(101, 100000, NOW - DAY)
	addHouse(1, 101)
	local U = load()
	local stats = U.run()
	local s = stateOf(1)
	check(s and s.owner == 101 and s.paidUntil == NOW + 7 * DAY and s.warnings == 0 and W.players[101].balance == 100000 and stats.charged == 0, "new owner: a paid week starts, nothing is taken")
end

do -- due and paid
	dueWorld(100000)
	local U = load()
	local stats = U.run()
	local s = stateOf(1)
	check(W.players[101].balance == 100000 - RENT and s.paidUntil == NOW + 7 * DAY and s.warnings == 0 and stats.charged == 1, "due and paid: one rent taken from the bank, paid for 7 more days")
end

do -- due and short: a warning, the house stays, the text the player sees
	local house = dueWorld(RENT - 1)
	local U = load()
	local stats = U.run()
	local s = stateOf(1)
	local text = notices(101)[1]
	check(house:getOwnerGuid() == 101 and s.warnings == 1 and s.paidUntil == NOW - 1 and W.players[101].balance == RENT - 1 and stats.warned == 1, "due and short: warning 1, nothing taken, the house stays")
	check(text == 'The weekly rent of 5000 gold for your house "House 1" is due and your bank account does not cover it. Deposit the money: it is taken at the next server save. After 7 more server saves without payment you lose the house.', "due and short: the owner's notice (" .. tostring(text) .. ")")
end

do -- the 7th warning given, still short: the house is lost
	local house = dueWorld(0, 7)
	local U = load()
	local stats = U.run()
	local text = notices(101)[1]
	check(house:getOwnerGuid() == 0 and stateOf(1) == nil and stats.lost == 1, "8th start without the rent: the house is lost, its state removed")
	check(text == 'You have lost your house "House 1" because its rent was not paid. Its items are in your depot.', "lost: the owner's notice (" .. tostring(text) .. ")")
end

do -- inactivity: 7 days for everyone, 10 with VIP
	newWorld()
	addPlayer(101, 100000, NOW - 8 * DAY)
	addPlayer(102, 100000, NOW - 8 * DAY, NOW + DAY)
	addPlayer(103, 100000, NOW - 11 * DAY, NOW + DAY)
	local a, b, c = addHouse(1, 101), addHouse(2, 102), addHouse(3, 103)
	local U = load()
	U.run()
	check(a:getOwnerGuid() == 0 and (notices(101)[1] or ""):find("did not log in for 7 days", 1, true) ~= nil, "inactivity: 8 days without a login loses the house, with a notice")
	check(b:getOwnerGuid() == 102 and c:getOwnerGuid() == 0 and (notices(103)[1] or ""):find("did not log in for 10 days", 1, true) ~= nil, "inactivity with VIP: kept at 8 days, lost at 11")
end

do -- a character that no longer exists frees its house
	newWorld()
	local house = addHouse(1, 404)
	local U = load()
	local stats = U.run()
	check(house:getOwnerGuid() == 0 and stats.lost == 1, "owner gone: the house is freed")
end

do -- [failed read] the owner's row could not be read: the house stays as it is, one error line
	local house = dueWorld(100000)
	W.fail.ownerRead = true
	local U = load()
	U.run()
	check(house:getOwnerGuid() == 101 and W.players[101].balance == 100000 and errorLogs() == 1, "[failed read] a failed read of the owner leaves the house and the bank as they are, one error line (owner " .. house:getOwnerGuid() .. ", errors " .. errorLogs() .. ")")
end

do -- [failed charge] the charge statement fails: nothing changes, no warning
	local house = dueWorld(100000)
	W.fail.charge = true
	local U = load()
	U.run()
	local s = stateOf(1)
	check(house:getOwnerGuid() == 101 and W.players[101].balance == 100000 and s and s.warnings == 0 and #notices(101) == 0, "a failed charge changes nothing and warns nobody")
end

do -- [crash] a crash after a start that charged: the next start charges nothing
	dueWorld(100000)
	local U = load()
	U.run()
	crash()
	W.now = NOW + 60
	U = load()
	U.run()
	W.now = nil
	check(W.players[101].balance == 100000 - RENT, "[crash] a crash after the start that charged: the next start charges nothing (balance " .. W.players[101].balance .. ", once is " .. (100000 - RENT) .. ")")
end

do -- [race] the website adds to the balance between the charge and the next statement
	local house = dueWorld(100000)
	W.afterCharge = function()
		W.afterCharge = nil
		W.players[101].balance = W.players[101].balance + 777
	end
	local U = load()
	local stats = U.run()
	local s = stateOf(1)
	check(stats.charged == 1 and stats.warned == 0 and #notices(101) == 0 and s.paidUntil == NOW + 7 * DAY and W.players[101].balance == 100000 - RENT + 777 and house:getOwnerGuid() == 101, "[race] a deposit landing after the charge: charged once, no warning, the deposit kept (balance " .. W.players[101].balance .. ", warnings " .. stats.warned .. ")")
end

do -- [carry-over] the old state is carried over once; again after a crash brought it back, nothing changes
	newWorld()
	addPlayer(101, 100000, NOW - DAY)
	addHouse(1, 101)
	seedOld(1, { owner = 101, paidUntil = NOW + 3 * DAY, warnings = 2 })
	save()
	local U = load()
	U.run()
	local s = W.rent and W.rent[1]
	local kvLeft = W.kvMem["tibiaot-house-rent"] and W.kvMem["tibiaot-house-rent"]["1"]
	check(s ~= nil and s.owner == 101 and s.paid_until == NOW + 3 * DAY and s.warnings == 2 and kvLeft == nil, "[carry-over] the key-value state moves to the table and leaves the key-value store")
	-- the database row changes (a warning given at a later start), then a crash brings the old key-value state back
	if s then
		s.warnings = 3
	end
	crash()
	U = load()
	U.run()
	s = W.rent and W.rent[1] or {}
	check(s.paid_until == NOW + 3 * DAY and s.warnings == 3 and W.players[101].balance == 100000 and (W.kvMem["tibiaot-house-rent"] or {})["1"] == nil, "[carry-over] run again with the old state back: the table keeps its own, nothing charged")
end

do -- [houses not loaded] rent rows but no house with an owner: nothing is removed
	newWorld()
	addHouse(1, 0)
	W.rent = { [1] = { owner = 101, paid_until = NOW + DAY, warnings = 0 } }
	local U = load()
	U.run()
	check(W.rent[1] ~= nil and errorLogs() == 1, "[houses not loaded] no owner loaded while the rent table has rows: no row is removed, one error line")
end

do -- [save] a start that freed a house saves the server within the start (its floor reaches the database only then)
	newWorld()
	addPlayer(101, 100000, NOW - 8 * DAY)
	addHouse(1, 101)
	load()
	local savesBefore = W.saves
	registered.TibiaOTHouseUpkeep.onStartup()
	check(#W.events == 0 and W.saves == savesBefore + 1, "[save] a start that freed a house saves the server before the start ends, nothing left for later (" .. #W.events .. " event(s), " .. (W.saves - savesBefore) .. " save(s))")
end

do -- [save] a start that warned an owner saves too (the notice reaches the database with the warning)
	dueWorld(0)
	load()
	local savesBefore = W.saves
	registered.TibiaOTHouseUpkeep.onStartup()
	check(W.saves == savesBefore + 1 and #notices(101) == 1, "[save] a start that warned an owner saves the server within the start")
end

do -- a start that only charged saves nothing (the table has it)
	dueWorld(100000)
	load()
	local savesBefore = W.saves
	registered.TibiaOTHouseUpkeep.onStartup()
	check(#W.events == 0 and W.saves == savesBefore, "a start that only charged rent saves nothing")
end

do -- [save guard] the house items' table has rows but no house holds an item (their load failed): no save
	newWorld()
	addPlayer(101, 100000, NOW - 8 * DAY)
	addHouse(1, 101)
	W.tileStore = 12
	load()
	local savesBefore = W.saves
	registered.TibiaOTHouseUpkeep.onStartup()
	check(W.saves == savesBefore and errorLogs() == 1, "[save guard] house items stored but none in the game: no save after the pass, one error line")
	-- the same with the items there (on the house that is lost): the save runs
	newWorld()
	addPlayer(101, 100000, NOW - 8 * DAY)
	local house = addHouse(1, 101)
	house.items = { {}, {} }
	W.tileStore = 2
	load()
	savesBefore = W.saves
	registered.TibiaOTHouseUpkeep.onStartup()
	check(W.saves == savesBefore + 1, "[save guard] house items stored and in the game (on the house that is lost): the save runs")
end

do -- [warn once a day] a second start within hours gives no second warning; the next day's does
	dueWorld(0)
	local U = load()
	U.run()
	W.now = NOW + 3600
	U = load()
	U.run()
	local s = stateOf(1)
	check(s.warnings == 1 and #notices(101) == 1, "[warn once a day] a start an hour later: still one warning, one notice (" .. s.warnings .. ", " .. #notices(101) .. ")")
	W.now = NOW + 21 * 3600
	U = load()
	U.run()
	s = stateOf(1)
	W.now = nil
	check(s.warnings == 2 and #notices(101) == 2, "[warn once a day] the next day's start: the second warning (" .. s.warnings .. ")")
end

do -- [carry-over checked] a key-value state that is no table, or out of range, is held to what the old file could write
	newWorld()
	addPlayer(101, 100000, NOW - DAY)
	addPlayer(102, 100000, NOW - DAY)
	addHouse(1, 101)
	addHouse(2, 102)
	seedOld(1, "garbage")
	seedOld(2, { owner = 102, paidUntil = NOW + 400 * DAY, warnings = 300 })
	save()
	local U = load()
	local ok = pcall(U.run)
	local a, b = W.rent and W.rent[1], W.rent and W.rent[2]
	check(ok and a and a.paid_until == NOW + 7 * DAY and b and b.paid_until == NOW + 7 * DAY and b.warnings == 7 and (W.kvMem["tibiaot-house-rent"] or {})["1"] == nil and (W.kvMem["tibiaot-house-rent"] or {})["2"] == nil, "[carry-over checked] a state that is no table starts a paid week; one out of range is held to a week and 7 warnings; both leave the key-value store")
end

do -- [only houses] a test's pass looks at its own houses only
	newWorld()
	addPlayer(101, 100000, NOW - 8 * DAY)
	addPlayer(102, 100000, NOW - 8 * DAY)
	local a, b = addHouse(1, 101), addHouse(2, 102)
	local U = load()
	U.run(nil, { [2] = true })
	check(a:getOwnerGuid() == 101 and b:getOwnerGuid() == 0, "[only houses] run(now, { [2] = true }) frees house 2 only")
end

do -- the notices reach the owner at the login
	local house = dueWorld(0)
	local U = load()
	U.run()
	local sent = {}
	local player = {
		getGuid = function()
			return 101
		end,
		sendTextMessage = function(_, _, text)
			sent[#sent + 1] = text
		end,
	}
	registered.TibiaOTHouseNotices.onLogin(player)
	check(#sent == 1 and sent[1]:find("is due", 1, true) ~= nil and #notices(101) == 0 and house:getOwnerGuid() == 101, "the login shows the queued notice once")
end

check(#unknown == 0, "the stand-in database knew every statement (" .. #unknown .. " unknown" .. (unknown[1] and (": " .. unknown[1]) or "") .. ")")
print("DONE")
