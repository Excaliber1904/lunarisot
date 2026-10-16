-- The Lua fixes chat (2026-10-16; the quality backlog chat's (1), the quality review's (15), lesson L17): the Store's name
-- change (data/libs/gamestore/purchases.lua, processNameChangePurchase) checked whether the new name was taken with
-- Game.getNormalizedPlayerName(name, true), which loads an offline player of that name, so for every free name the
-- engine logged "IOLoginData::loadPlayer - Result is nullptr" as an [error]. Now it asks the players table (a COUNT, so a
-- failed query is not taken for a free name). The stand-ins: the module's one require, the engine calls it makes, a
-- players table. Outside the server, with LuaJIT. Run by lf_store_name_check.php:
--   luajit lf_store_name_check.lua <data/libs/gamestore/purchases.lua>
local purchasesFile = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

package.preload["gamestore.senders"] = function()
	return { sendStorePurchaseSuccessful = function() end, sendRequestPurchaseData = function() end, sendUpdatedStoreBalances = function() end }
end
string.trim = string.trim or function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

local names = { ["old name"] = true, ["taken name"] = true } -- the players table (its collation ignores case)
local loads, queries, failQueries = 0, 0, false
Game = {
	getNormalizedPlayerName = function(name, loadOffline)
		loads = loads + 1 -- the engine loads an offline player here: an [error] line for a free name
		return names[name:lower()] and name or nil
	end,
}
db = {
	escapeString = function(s) return "'" .. tostring(s):gsub("'", "''") .. "'" end,
	storeQuery = function(q)
		queries = queries + 1
		if failQueries then
			return false
		end
		local name = q:match("WHERE `name` = '(.-)'")
		return { n = (name and names[name:lower()]) and 1 or 0 }
	end,
}
Result = { getNumber = function(r, column) return r[column] end, free = function() end }
Tile = function() return { hasFlag = function() return true end } end
TILESTATE_PROTECTIONZONE = 1
addPlayerEvent = function() end
GameStore = {
	ClientOfferTypes = { CLIENT_STORE_OFFER_NAMECHANGE = 1 },
	canChangeToName = function() return { ability = true } end,
	reserveOldName = function() end,
}

local purchases = dofile(purchasesFile)

local function rename(newName)
	local p = { renamedTo = nil, paid = 0 }
	function p:getPosition() return {} end
	function p:kv() return { get = function() return nil end } end
	function p:makeCoinTransaction() self.paid = self.paid + 1 return true end
	function p:getId() return 1 end
	function p:getName() return "Old Name" end
	function p:getGuid() return 1 end
	function p:changeName(name) self.renamedTo = name end
	loads, queries = 0, 0
	local ok, err = pcall(purchases.processNameChangePurchase, p, { name = "Name Change", price = 250 }, 1, newName)
	return p, ok, type(err) == "table" and err.message or err
end

local p, ok, msg = rename("Free Name")
check(ok and p.renamedTo == "Free Name" and p.paid == 1, "a free name: renamed and paid (" .. tostring(p.renamedTo) .. ")")
check(loads == 0, "[log] a free name loads no offline player (no \"Result is nullptr\" [error]) (" .. loads .. " loads)")

p, ok, msg = rename("taken NAME")
check(not ok and msg == "A character with this name already exists. Please pick another one." and p.renamedTo == nil and p.paid == 0, "a taken name, in other letters' case: refused with the words as before, nothing paid (" .. tostring(msg) .. ")")

failQueries = true
p, ok, msg = rename("Another Name")
failQueries = false
check(not ok and p.renamedTo == nil and p.paid == 0, "[log] the database does not answer: no rename, nothing paid (" .. tostring(msg) .. ")")

print("DONE")
