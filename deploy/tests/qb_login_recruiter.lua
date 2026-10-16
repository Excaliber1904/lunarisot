-- The quality backlog chat (2026-10-15, part C5; the quality review's (6)): the login's recruiter outfit block frees its
-- database result and reads the account by the player's own id. Its block of data/scripts/creaturescripts/player/
-- login.lua (from "-- Send Recruiter Outfit" to the next "-- TibiaOT: a year") runs outside the server, with LuaJIT and
-- stubs that count the results still open. Run by qb_login_recruiter.php:
--   luajit qb_login_recruiter.lua <data/scripts/creaturescripts/player/login.lua>
local file = assert(arg[1])

local function check(ok, what)
	print((ok and "PASS " or "FAIL ") .. what)
	return ok
end

local handle = assert(io.open(file, "r"))
local src = handle:read("*a")
handle:close()
local block = src:match("(%-%- Send Recruiter Outfit.-)\n%s*%-%- TibiaOT: a year")
if not check(block ~= nil, "the recruiter block is in the file") then
	print("DONE")
	return
end
local run = assert(loadstring("local player = ...\n" .. block))

local open, queries, nameLookups, failQuery, recruiter = 0, {}, 0, false, 0
Result = {
	getNumber = function()
		return recruiter
	end,
	free = function()
		open = open - 1
	end,
}
db = {
	storeQuery = function(q)
		queries[#queries + 1] = q
		if failQuery then
			return false
		end
		open = open + 1
		return 1
	end,
}
Game = {
	getPlayerAccountId = function()
		nameLookups = nameLookups + 1
		return 42
	end,
}
getPlayerName = function()
	return "Login Tester"
end

local function newPlayer()
	local p = { outfits = {} }
	function p:getAccountId()
		return 42
	end
	function p:getSex()
		return 1
	end
	function p:hasOutfit(id, addon)
		return self.outfits[id .. ":" .. addon] == true
	end
	function p:addOutfit(id)
		self.outfits[id .. ":0"] = true
	end
	function p:addOutfitAddon(id, addon)
		self.outfits[id .. ":" .. addon] = true
	end
	return p
end

do
	recruiter = 4
	local p = newPlayer()
	run(p)
	check(p.outfits["746:0"] and p.outfits["746:1"] and not p.outfits["746:2"], "a recruiter of 4 gets the outfit and its first addon (as before)")
	check(open == 0, "[leak] the login frees its result (" .. open .. " left open)")
	check(nameLookups == 0 and queries[1] == "SELECT `recruiter` FROM `accounts` WHERE `id` = 42", "[lookup] the account by the player's own id, no lookup by name (" .. tostring(queries[1]) .. ")")
end

do
	failQuery, open = true, 0
	local ok = pcall(run, newPlayer())
	check(ok and open == 0, "a failed read: no error, nothing given")
end

print("DONE")
