-- The quality backlog chat (2026-10-15, part C1; the quality review's (1b), lesson L01): the economy snapshot's rows
-- reach the database in their order. Canary runs db.asyncQuery's statements as tasks of a thread pool in no order
-- (databasetasks.cpp); this stand-in runs the queued statements newest first, the worst order, and checks that the
-- day's holders and items are there and the daily row counts them. Outside the server, with LuaJIT and stubs. Run by
-- qb_economy_order.php:
--   luajit qb_economy_order.lua <data/libs/systems/economy.lua>
local economyFile = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local DAY = "2026-10-15"
local W -- the stand-in database's rows
local pending -- statements db.asyncQuery queued, with their callbacks
local failWrite -- a statement pattern that fails
local errors

local function reset()
	W = { holders = {}, items = {}, daily = {} }
	pending = {}
	failWrite = nil
	errors = 0
end

local function count(t)
	local n = 0
	for _ in pairs(t or {}) do
		n = n + 1
	end
	return n
end

-- runs one write statement on the stand-in rows; false when it is the one made to fail
local function apply(q)
	if failWrite and q:find(failWrite, 1, true) then
		return false
	end
	if q:find("^CREATE TABLE") or q:find("^ALTER TABLE") then
		return true
	end
	local day = q:match("^DELETE FROM `lunaris_economy_holders` WHERE `day` = '([%d-]+)'$")
	if day then
		W.holders[day] = nil
		return true
	end
	day = q:match("^DELETE FROM `lunaris_economy_items` WHERE `day` = '([%d-]+)'$")
	if day then
		W.items[day] = nil
		return true
	end
	if q:find("^INSERT INTO `lunaris_economy_holders`") then
		for d, guid in q:gmatch("%('([%d-]+)', (%d+),") do
			W.holders[d] = W.holders[d] or {}
			W.holders[d][tonumber(guid)] = true
		end
		return true
	end
	if q:find("^REPLACE INTO `lunaris_economy_items`") then
		for d, id, total in q:gmatch("%('([%d-]+)', (%d+), (%d+)%)") do
			W.items[d] = W.items[d] or {}
			W.items[d][tonumber(id)] = tonumber(total)
		end
		return true
	end
	local older = q:match("^DELETE FROM `lunaris_economy_holders` WHERE `day` < '([%d-]+)'$")
	if older then
		for d in pairs(W.holders) do
			if d < older then
				W.holders[d] = nil
			end
		end
		return true
	end
	older = q:match("^DELETE FROM `lunaris_economy_items` WHERE `day` < '([%d-]+)'$")
	if older then
		for d in pairs(W.items) do
			if d < older then
				W.items[d] = nil
			end
		end
		return true
	end
	if q:find("^DELETE FROM `lunaris_gold_transfers`") then
		return true
	end
	if q:find("^REPLACE INTO `lunaris_economy_daily`") then
		local d, rest = q:match("VALUES %('([%d-]+)', (.*)%)$")
		local numbers = {}
		for n in rest:gmatch("[%d.]+") do
			numbers[#numbers + 1] = tonumber(n)
		end
		W.daily[d] = { holders = numbers[14] }
		return true
	end
	error("the stand-in database does not know: " .. q)
end

-- the reads: two characters with gold in the bank, 100 gold coins carried by one of them; nothing else
local results, nextResult = {}, 1
local function answer(q)
	local rows
	if q:find("SELECT `p`.`id`, `p`.`name`", 1, true) then
		rows = { { id = 1, name = "Gold One", account_id = 1, level = 100, balance = 5000 }, { id = 2, name = "Gold Two", account_id = 2, level = 100, balance = 7000 } }
	elseif q:find("SELECT `player_id`, `itemtype`, SUM(`count`) AS `n` FROM `player_items`", 1, true) then
		rows = { { player_id = 1, itemtype = 3031, n = 100 } }
	elseif q:find("SELECT `itemtype`, COUNT(*) AS `c`, SUM(`count`) AS `n` FROM `player_items`", 1, true) then
		rows = { { itemtype = 3031, c = 1, n = 100 }, { itemtype = 3357, c = 2, n = 2 } }
	end
	if not rows then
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

db = {
	query = function(q)
		return apply(q)
	end,
	storeQuery = function(q)
		return answer(q)
	end,
	asyncStoreQuery = function(q, callback)
		callback(answer(q))
	end,
	asyncQuery = function(q, callback)
		pending[#pending + 1] = { q = q, callback = callback }
	end,
	escapeString = function(s)
		return "'" .. s .. "'"
	end,
}

-- the database thread, worst case: the newest queued statement first (a callback may queue the next one)
local function drainNewestFirst()
	while #pending > 0 do
		local task = table.remove(pending)
		local ok = apply(task.q)
		if task.callback then
			task.callback(ok)
		end
	end
end

AntiBot = {
	dayOf = function(t)
		return os.date("%Y-%m-%d", t)
	end,
}
systemTime = function()
	return 0
end
ItemType = function(id)
	return {
		getId = function()
			return id
		end,
		isStackable = function()
			return id == 3031
		end,
		getName = function()
			return "item " .. id
		end,
	}
end
Game = {
	getHouses = function()
		return {}
	end,
	getPlayers = function()
		return {}
	end,
}
logger = {
	info = function() end,
	warn = function() end,
	error = function()
		errors = errors + 1
	end,
}
MESSAGE_ADMINISTRATOR = 1

reset()
dofile(economyFile)

local function holdersOk(day)
	local daily = W.daily[day]
	return count(W.holders[day]) == 2 and W.items[day] and W.items[day][3031] == 100 and W.items[day][3357] == 2 and daily and daily.holders == 2
end

do -- [order] the day's rows written, then the snapshot taken again the same day (/economy): newest statement first
	reset()
	local done = false
	Economy.snapshot(DAY, { done = function()
		done = true
	end })
	drainNewestFirst()
	check(done and holdersOk(DAY), string.format("[order] newest statement first: the day's 2 holders and 2 item rows are there and its daily row counts them (holders %d, items %d)", count(W.holders[DAY]), count(W.items[DAY])))
	Economy.snapshot(DAY, {})
	drainNewestFirst()
	check(holdersOk(DAY), string.format("[order] taken again the same day: the rows are there once more (holders %d, items %d)", count(W.holders[DAY]), count(W.items[DAY])))
end

do -- the tests' way (sync): the same rows at once
	reset()
	Economy.snapshot(DAY, { sync = true })
	check(holdersOk(DAY) and #pending == 0, "sync: the rows are there at once, nothing queued")
end

do -- [failed write] a write that fails stops the rest: no daily row for a day whose rows are not all in
	reset()
	failWrite = "REPLACE INTO `lunaris_economy_items`"
	Economy.snapshot(DAY, {})
	drainNewestFirst()
	check(W.daily[DAY] == nil and errors == 1, "[failed write] the items' write fails: no daily row, one error line (" .. errors .. ")")
end

print("DONE")
