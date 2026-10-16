-- The Lua fixes chat (2026-10-16, part B3; engine chat M's finding (182)): the Economy trade log
-- (data/libs/systems/economy.lua, Economy.logTrade, called by eventcallbacks/player/tibiaot_trade_log.lua when both
-- players have accepted) wrote its rows at the accept, before the engine moves the items. A move that then fails (no
-- room, no capacity) left rows for a trade that never happened, and two players could make such rows at will. Now what
-- each side gives is taken at the accept, and the rows are written after the transfer (a 0 ms event), only for a trade
-- whose coins moved. The stand-ins: players whose carried coins a "transfer" changes, items with coins in them, the
-- event queue and the database's inserts. Outside the server, with LuaJIT. Run by lf_trade_log.php:
--   luajit lf_trade_log.lua <data/libs/systems/economy.lua>
local economyFile = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local rows, events
local function reset()
	rows, events = {}, {}
end
reset()

Result = {
	getNumber = function()
		return 0
	end,
	getString = function()
		return ""
	end,
	free = function() end,
}
db = {
	query = function()
		return true
	end,
	storeQuery = function()
		return false
	end,
	asyncStoreQuery = function() end,
	escapeString = function(s)
		return "'" .. tostring(s):gsub("'", "''") .. "'"
	end,
	asyncQuery = function(q)
		local created, kind, fromId, fromAccount, fromIp, toId, toAccount, toIp, amount, note = q:match("^INSERT INTO `lunaris_gold_transfers` %(.-%) VALUES %((%d+), '(.-)', (%d+), (%d+), (%d+), (%d+), (%d+), (%d+), (%d+), '(.*)'%)$")
		assert(created, "the stand-in database does not know: " .. q)
		rows[#rows + 1] = { kind = kind, from = tonumber(fromId), fromAccount = tonumber(fromAccount), fromIp = tonumber(fromIp), to = tonumber(toId), toAccount = tonumber(toAccount), toIp = tonumber(toIp), amount = tonumber(amount), note = note }
	end,
}
addEvent = function(fn, delay, ...)
	events[#events + 1] = { fn = fn, delay = delay, args = { ... } }
	return #events
end
logger = { info = function() end, warn = function() end, error = function() end }
configManager = { getString = function() return "06:00:00" end, getNumber = function() return 0 end }
configKeys = setmetatable({}, { __index = function(_, k) return k end })
AntiBot = { dayOf = function() return "2026-10-16" end }
Game = { getPlayers = function() return {} end }

local NAMES = { [3386] = { "dragon scale mail", "dragon scale mails", "a" }, [2854] = { "backpack", "backpacks", "a" }, [3043] = { "crystal coin", "crystal coins", "a" }, [3035] = { "platinum coin", "platinum coins", "a" } }
ItemType = function(id)
	local n = NAMES[id] or { "item", "items", "an" }
	return {
		getName = function() return n[1] end,
		getPluralName = function() return n[2] end,
		getArticle = function() return n[3] end,
		isStackable = function() return id == 3043 or id == 3035 end,
	}
end

-- items: { id, count, inside = { items } }
local function item(id, count, inside)
	return {
		getId = function() return id end,
		getCount = function() return count or 1 end,
		isContainer = function() return inside ~= nil end,
		getItems = function() return inside or {} end,
	}
end

-- a stand-in player is a userdata, as the engine's (Economy.logTransfer asks type(to) == "userdata"); its state is a
-- table the test changes (st.money: the coins it carries)
local online = {}
local state = setmetatable({}, { __mode = "k" })
local methods = {
	getId = function(self) return state[self].id end,
	getGuid = function(self) return state[self].guid end,
	getAccountId = function(self) return state[self].account end,
	getIp = function(self) return state[self].ip end,
	getMoney = function(self) return state[self].money end,
}
local function player(id, guid, account, ip, money)
	local p = newproxy(true)
	getmetatable(p).__index = methods
	local st = { id = id, guid = guid, account = account, ip = ip, money = money }
	state[p] = st
	online[id] = p
	return p, st
end
Player = function(id)
	return online[id]
end

dofile(economyFile)

local function runEvents()
	local list = events
	events = {}
	for _, e in ipairs(list) do
		e.fn(unpack(e.args))
	end
end

local function trade(label, a, b, item1, item2, transfer, wanted)
	reset()
	local ok, err = pcall(Economy.logTrade, a, b, item1, item2)
	if not ok then
		return check(false, label .. ": an error: " .. tostring(err))
	end
	if transfer then
		transfer()
	end
	runEvents()
	return wanted(rows)
end

local backpack = item(2854, 1, { item(3043, 100), item(3043, 50) }) -- 1.5kk
local armor = item(3386, 1)
local hundredCc = item(3043, 100) -- 1kk
local fiftyCc = item(3043, 50) -- 500k

local A, B, SA, SB
local function fresh()
	online = {}
	A, SA = player(268435457, 101, 501, 16777343, 2000000)
	B, SB = player(268435458, 102, 502, 33554687, 300)
end

-- a trade that happened: the coins moved
fresh()
trade("done", A, B, backpack, armor, function()
	SA.money = SA.money - 1500000
	SB.money = SB.money + 1500000
end, function(r)
	return check(#r == 1 and r[1].kind == "trade" and r[1].from == 101 and r[1].to == 102 and r[1].fromAccount == 501 and r[1].toAccount == 502 and r[1].fromIp == 16777343 and r[1].toIp == 33554687 and r[1].amount == 1500000 and r[1].note == "for a dragon scale mail",
		"a trade that happened (a backpack of 150 crystal coins for an armor): one row, who, whom, accounts, IPs, 1.5kk, \"for a dragon scale mail\" (" .. #r .. " rows" .. (r[1] and (", " .. r[1].note) or "") .. ")")
end)

-- the transfer failed (no room, no capacity): nothing moved
fresh()
trade("[outcome] failed", A, B, backpack, armor, nil, function(r)
	return check(#r == 0, "[outcome] a trade whose transfer failed (nothing moved) writes no row (" .. #r .. " rows)")
end)

-- two players make rows at will: gold against something that cannot fit, five times
fresh()
local made = 0
for _ = 1, 5 do
	reset()
	Economy.logTrade(A, B, backpack, armor)
	runEvents()
	made = made + #rows
end
check(made == 0, "[outcome] gold against something that cannot fit, accepted five times: no rows (" .. made .. ")")

-- gold both ways
fresh()
SB.money = 1000000
trade("both ways", A, B, backpack, hundredCc, function()
	SA.money = SA.money - 1500000 + 1000000
	SB.money = SB.money - 1000000 + 1500000
end, function(r)
	return check(#r == 2 and r[1].from == 101 and r[1].amount == 1500000 and r[1].note == "for 100 crystal coins" and r[2].from == 102 and r[2].to == 101 and r[2].amount == 1000000 and r[2].note == "for a backpack (2 items)",
		"gold both ways (1.5kk for 1kk): two rows (" .. #r .. ")")
end)

-- one player logged out in that moment: the other one's coins tell
fresh()
trade("one gone", A, B, backpack, armor, function()
	SB.money = SB.money + 1500000
	online[SA.id] = nil
end, function(r)
	return check(#r == 1 and r[1].note == "for a dragon scale mail", "one player gone before the check, the other's coins moved: logged as done (" .. #r .. " rows)")
end)

-- both gone: logged, and the row says it was not checked
fresh()
trade("[outcome] both gone", A, B, backpack, armor, function()
	online = {}
end, function(r)
	return check(#r == 1 and r[1].note == "for a dragon scale mail (outcome not checked)", "[outcome] both players gone before the check: logged, \"(outcome not checked)\" (" .. (r[1] and r[1].note or "no row") .. ")")
end)

-- gold for as much gold: the coins cannot tell
fresh()
SB.money = 1000000
trade("[outcome] same gold", A, B, hundredCc, hundredCc, nil, function(r)
	return check(#r == 2 and r[1].note == "for 100 crystal coins (outcome not checked)" and r[2].note == "for 100 crystal coins (outcome not checked)", "[outcome] 1kk for 1kk: both rows, \"(outcome not checked)\" (" .. #r .. " rows)")
end)

-- another change of coins in that moment (A also paid an NPC 300): not "done", not "failed"
fresh()
online[SB.id] = nil
trade("[outcome] another change", A, B, backpack, armor, function()
	SA.money = SA.money - 300
end, function(r)
	return check(#r == 1 and r[1].note == "for a dragon scale mail (outcome not checked)", "[outcome] another change of coins in that moment: logged, \"(outcome not checked)\" (" .. #r .. " rows)")
end)

-- below the line and no gold: nothing, and no event
fresh()
reset()
Economy.logTrade(A, B, fiftyCc, armor)
Economy.logTrade(A, B, armor, armor)
runEvents()
check(#rows == 0 and #events == 0, "500k, or no gold: no row, nothing waits (" .. #rows .. ")")

-- the bank transfer's row as before
fresh()
reset()
check(Economy.logTransfer("bank", A, B, 1500000) == true and #rows == 1 and rows[1].kind == "bank" and rows[1].from == 101 and rows[1].to == 102 and rows[1].toAccount == 502 and rows[1].amount == 1500000 and rows[1].note == "", "a bank transfer of 1.5kk: its row as before")
reset()
check(Economy.logTransfer("bank", A, B, 999999) == false and #rows == 0, "a bank transfer below 1kk: no row")

print("DONE")
